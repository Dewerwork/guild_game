extends RefCounted
## Plays the campaign by choosing random legal actions, the way a careless
## clerk might. Used by the headless month script and by tests.
##
## It has its own random number generator, so the simulation's generator only
## ever drives the simulation. It never uses Godot's global random functions.

## The chat topics that pass on, start or quash a rumour (HallTalk), and how
## often a chat raises one when there are any.
const GOSSIP_TOPICS: Array[String] = ["pass", "invent", "deny", "correct", "drop"]
const GOSSIP_CHANCE := 0.1

var rng := RandomNumberGenerator.new()
## Called with the simulation as each day's play is done, just before the
## day ends, so a tool can read what was said (tools/transcript_dump.gd).
## Takes no rolls of the player's own.
var on_day_end: Callable = Callable()


func _init(player_seed: int) -> void:
	rng.seed = player_seed


func play_campaign(sim: Simulation) -> void:
	while not sim.campaign_over:
		play_day(sim)


## Takes a random handful of legal actions, then ends the day. The player
## asks for the view dozens of times a day, so the simulation keeps it while
## the player plays (cache_views), as it does for the screen: every action
## tells it the game has changed. Half a campaign's time went on building
## the same view again. The setting is put back after, for a test that
## changes the game directly.
func play_day(sim: Simulation) -> void:
	var was_kept := sim.cache_views
	sim.cache_views = true
	sim.changed()  # a view kept before now may be out of date
	_play_day(sim)
	sim.cache_views = was_kept


func _play_day(sim: Simulation) -> void:
	for party: Dictionary in sim.view()["waiting_debrief"]:
		if _slots(sim) > 0 and rng.randf() < 0.9:
			if sim.debrief(int(party["id"]))["ok"]:
				_debrief_talk(sim, int(party["id"]))

	for offer: Dictionary in sim.view()["loot_offers"]:
		if rng.randf() < 0.5 and int(sim.view()["desk_budget"]) >= int(offer["price"]):
			sim.buy_loot(int(offer["party_id"]))

	for trader: Dictionary in sim.view()["traders"]:
		var roll := rng.randf()
		if roll < 0.45 and _slots(sim) > 0:
			_trade(sim, trader)
		elif roll < 0.6:
			sim.send_trader_away(str(trader["id"]))

	for client: Dictionary in sim.view()["desk"]:
		var roll := rng.randf()
		if roll < 0.15:
			sim.reject_quest(str(client["id"]))
		elif roll < 0.9 and _slots(sim) > 0:
			_interview(sim, str(client["id"]))

	# Once a week the last slip comes down and goes straight back up, last on
	# the board as before, so the board's order never changes (L4). No roll.
	var board: Array = sim.view()["board"]
	if not board.is_empty() and int(sim.view()["day_of_month"]) % 7 == 0:
		var last := str(board[board.size() - 1]["id"])
		if sim.take_down(last)["ok"]:
			sim.pin_quest(last)

	# Whatever lies on the desk or the counter is carried away: loot to the
	# Cellar, fitted limbs to Sister Thole's table, the rest to the Armoury
	# (L6, R3). No roll.
	for row: Dictionary in sim.armoury_view():
		if row["in_store"] and str(row["room"]) in ["desk", "counter"]:
			var kind := str(row["kind"])
			sim.move_item(int(row["uid"]), "cellar" if kind == "loot" else ("infirmary" if kind == "limb" else "armoury"))
	_rooms(sim)

	for applicant: Dictionary in sim.view()["applicants"]:
		var roll := rng.randf()
		if roll < 0.1:
			sim.turn_away_applicant(str(applicant["id"]))
		elif roll < 0.85 and _slots(sim) > 0:
			_sign_up(sim, str(applicant["id"]))

	for request: Dictionary in sim.view()["requests"]:
		_answer_request(sim, str(request["id"]))

	# Anyone come about a death is told plainly, gently, or with the burying
	# paid for, at random, or now and then left to wait all day.
	for visit: Dictionary in sim.view().get("kin", []):
		var kin_key := Simulation.kin_key(str(visit["id"]))
		var answers: Array = sim.conversation_view(kin_key)["choices"]
		if not answers.is_empty() and rng.randf() < 0.85:
			sim.choose(kin_key, str(answers[rng.randi_range(0, answers.size() - 1)]["id"]))

	# A plot's visitor (P6) is heard out now and then, a choice at random at
	# each step: let go, or someone sent after them. Left alone, they walk
	# out at the day's end. There are none without plots.
	for visitor: Dictionary in sim.view().get("visitors", []):
		if rng.randf() >= 0.7:
			continue
		for step: int in range(12):
			var offered: Array = sim.conversation_view(str(visitor["key"])).get("choices", [])
			if offered.is_empty():
				break
			sim.choose(str(visitor["key"]), str(offered[rng.randi_range(0, offered.size() - 1)]["id"]))

	# Anyone wanting a word gets an answer, picked at random.
	for story: Dictionary in sim.view()["stories"]:
		var key := Simulation.story_key(str(story["id"]))
		var offered: Array = sim.conversation_view(key)["choices"]
		if not offered.is_empty() and rng.randf() < 0.9:
			sim.choose(key, str(offered[rng.randi_range(0, offered.size() - 1)]["id"]))

	for party: Dictionary in sim.view()["tracking"]:
		if _slots(sim) == 0:
			break
		if party["kind"] == "quest" and party["status"] != "Away" and not party["searching"] and rng.randf() < 0.3:
			_search(sim, int(party["id"]))
		elif party["status"] == "Overdue" and rng.randf() < 0.3:
			sim.mark_missing(int(party["id"]))
		elif party["can_mark_dead"] and rng.randf() < 0.3:
			sim.mark_dead(int(party["id"]))

	for overheard: Dictionary in sim.view()["overheard"]:
		if rng.randf() < 0.5:
			sim.overhear(int(overheard["day"]), int(overheard["index"]))
	_plots(sim)

	_hall_talk(sim)

	# Now and then, update someone's file: a re-rating near their claim, or
	# filing them in another class.
	if rng.randf() < 0.1:
		var hall_now: Array = sim.view()["hall"]
		if not hall_now.is_empty():
			var picked: Dictionary = hall_now[rng.randi_range(0, hall_now.size() - 1)]
			if rng.randf() < 0.8:
				var claimed := sim.data.rank_value(str(picked["claimed_rank"]))
				var rating := clampi(claimed + rng.randi_range(-1, 1), 1, sim.data.ranks.size())
				sim.set_file(str(picked["id"]), "rank", sim.data.rank_letter(rating))
			else:
				var classes: Array = sim.view()["classes"]
				sim.set_file(str(picked["id"]), "class", str(classes[rng.randi_range(0, classes.size() - 1)]))

	_infirmary(sim)
	_exam(sim)
	_examiner(sim)

	for quest: Dictionary in sim.view()["board"]:
		if _slots(sim, "dispatch") == 0:
			break
		if rng.randf() > 0.6:
			continue
		var available: Array[String] = []
		for adventurer: Dictionary in sim.view()["hall"]:
			# Anyone training at a focus is left to train (R5).
			if adventurer["available"] and (adventurer.get("training", {}) as Dictionary).is_empty():
				available.append(str(adventurer["id"]))
		if available.is_empty():
			break
		_shuffle(available)
		var max_size := mini(sim.tuning.get_int("party.max_size"), available.size())
		var size := rng.randi_range(sim.tuning.get_int("party.min_size"), max_size)
		_send(sim, str(quest["id"]), available.slice(0, size), _kit(sim, size))

	# On a plot's finale night (P7), dusk brings the night: played a choice at
	# random at each step, most nights to the end; what is left is played out
	# at the day's end. There is none without plots.
	var dusk: Dictionary = sim.view().get("dusk", {})
	if not dusk.is_empty():
		for step: int in range(120):
			var offered: Array = sim.conversation_view(str(dusk["key"])).get("choices", [])
			if offered.is_empty():
				break
			sim.choose(str(dusk["key"]), str(offered[rng.randi_range(0, offered.size() - 1)]["id"]))

	if on_day_end.is_valid():
		on_day_end.call(sim)
	sim.end_day()


## Now and then, a chat with someone in the hall. A player that talks more
## (tools/curious_player.gd) has its own.
func _hall_talk(sim: Simulation) -> void:
	if rng.randf() < 0.3:
		var hall: Array = sim.view()["hall"]
		if not hall.is_empty():
			var adventurer_id := str(hall[rng.randi_range(0, hall.size() - 1)]["id"])
			sim.talk(adventurer_id)
			_chat(sim, Simulation.chat_key(adventurer_id))


## Now and then, the infirmary: someone assessed (sometimes for a hurt of the
## mind), a treatment picked from their file, a signature over Sister Thole's
## advice, a bed freed, a sit and a talk, or a limb fitted. A careless clerk
## also tries fitting whatever the armoury holds, and sending home someone
## who is not in a bed.
func _infirmary(sim: Simulation) -> void:
	var hall: Array = sim.view()["hall"]
	if hall.is_empty():
		return
	var id := str(hall[rng.randi_range(0, hall.size() - 1)]["id"])
	if _slots(sim) > 0 and rng.randf() < 0.12:
		sim.assess(id, "mind" if rng.randf() < 0.2 else "")
	var file := sim.adventurer_view(sim.find_adventurer(id))
	var conditions: Array = file["conditions"]
	if _slots(sim) > 0 and not conditions.is_empty() and rng.randf() < 0.3:
		var cond: Dictionary = conditions[rng.randi_range(0, conditions.size() - 1)]
		var options: Array = cond["treatments"]
		if not options.is_empty():
			sim.treat(id, int(cond["uid"]), str(options[rng.randi_range(0, options.size() - 1)]))
	file = sim.adventurer_view(sim.find_adventurer(id))
	if file["held"] and _slots(sim) > 0 and rng.randf() < 0.3:
		sim.sign_fit(id)
	var beds: Array = sim.view()["infirmary"]["beds"]
	if not beds.is_empty() and rng.randf() < 0.15:
		sim.discharge(str(beds[rng.randi_range(0, beds.size() - 1)]["id"]))
	elif rng.randf() < 0.05:
		sim.discharge(id)
	if rng.randf() < 0.2:
		sim.sit_with(id)
	for entry: Dictionary in sim.view()["armoury"]:
		if entry["in_store"] and (entry["kind"] == "limb" or rng.randf() < 0.05):
			sim.fit_limb(id, int(entry["uid"]))
			break


## Now and then, an exam: someone sent to sit their next rank, played with
## random moves, or left for whoever runs it to finish at the end of the day.
func _exam(sim: Simulation) -> void:
	if _slots(sim) == 0 or rng.randf() > 0.12:
		return
	var hall: Array = sim.view()["hall"]
	if hall.is_empty():
		return
	var picked: Dictionary = hall[rng.randi_range(0, hall.size() - 1)]
	var on_file := sim.data.rank_value(str(picked["rank_on_file"])) if not str(picked["rank_on_file"]).is_empty() else 1
	var rank := clampi(on_file + (1 if picked["examined"] else 0) + rng.randi_range(-1, 0), 1, sim.data.ranks.size())
	var result := sim.order_exam(str(picked["id"]), sim.data.rank_letter(rank))
	if result["ok"]:
		_play_exam(sim, int(result["run"]["id"]))


## The visiting examiner: someone put forward while nominations are open, now
## and then a result argued, and a careless clerk's petition or nomination
## when there is nothing to petition or nominate for.
func _examiner(sim: Simulation) -> void:
	var examiner: Dictionary = sim.view()["examiner"]
	var hall: Array = sim.view()["hall"]
	if not hall.is_empty() and _slots(sim) > 0:
		var picked: Dictionary = hall[rng.randi_range(0, hall.size() - 1)]
		var on_file := sim.data.rank_value(str(picked["rank_on_file"])) if not str(picked["rank_on_file"]).is_empty() else 1
		var letter := sim.data.rank_letter(clampi(on_file + 1, sim.data.rank_value("C"), sim.data.rank_value("A")))
		if examiner.get("open", false) and rng.randf() < 0.3:
			sim.nominate(str(picked["id"]), letter)
		elif rng.randf() < 0.03:
			sim.nominate(str(picked["id"]), letter)
		if rng.randf() < 0.02:
			sim.petition(str(picked["id"]))
	for result: Dictionary in examiner.get("results", []):
		if not result["argued"] and rng.randf() < 0.1:
			sim.argue_result(int(result["run_id"]))
	if rng.randf() < 0.02:
		sim.argue_result(0)


## Plays an exam with random moves: mostly carry on, now and then push or
## call it, and sometimes walk away and let it be finished tonight.
func _play_exam(sim: Simulation, run_id: int) -> void:
	for i: int in range(20):
		if rng.randf() < 0.1:
			return
		var run: Dictionary = sim.run_view(sim.find_run(run_id))
		if (run["moves"] as Array).is_empty():
			return
		var ids: Array[String] = []
		for move: Dictionary in run["moves"]:
			ids.append(str(move["id"]))
		var roll := rng.randf()
		var move := "hold"
		if roll < 0.08:
			move = "call"
		elif roll < 0.3 and ids.has("push"):
			move = "push"
		# A careful clerk calls a bout the candidate has just lost a round of (R8).
		var lost_bout := false
		for entry: Dictionary in run["log"]:
			if entry.has("won"):
				lost_bout = str(entry.get("part", "")) == "The Bout" and not bool(entry["won"])
		if lost_bout and ids.has("call") and rng.randf() < 0.4:
			move = "call"
		sim.test_move(run_id, move)


## Talks a while: answers what is on their mind, if anything, with a reply
## or nothing; raises a few topics on offer in a random approach, now and
## then sees to their kit or carries their pay, and usually says goodbye.
## Now and then, where there are any, it passes on news, starts a rumour or
## quashes one instead (the gossip topics, drawn for apart so that a chat
## with none on offer plays as it always did).
func _chat(sim: Simulation, key: String) -> void:
	# What was on their mind (OnMind), or a question for the clerk
	# (Questions): a reply or an answer, or nothing, picked at random.
	var opened := sim.conversation_view(key)
	var replies: Array = (opened.get("choices", []) as Array).filter(func(c: Dictionary) -> bool:
		return str(c["id"]).begins_with("reply:") or str(c["id"]).begins_with("answer:") or str(c["id"]) in ["say_nothing", "no_answer"])
	if not replies.is_empty():
		sim.choose(key, str(replies[rng.randi_range(0, replies.size() - 1)]["id"]))
	for i: int in range(rng.randi_range(0, 4)):
		var view := sim.conversation_view(key)
		if view.is_empty() or view["ended"]:
			return
		var topics: Array = (view["choices"] as Array).filter(func(c: Dictionary) -> bool:
			return c.get("topic", false) and not GOSSIP_TOPICS.has(str(c["id"]).get_slice(":", 0)))
		var gossip: Array = (view["choices"] as Array).filter(func(c: Dictionary) -> bool:
			return c.get("topic", false) and GOSSIP_TOPICS.has(str(c["id"]).get_slice(":", 0)))
		var approaches: Array = view.get("approaches", [])
		if topics.is_empty() or approaches.is_empty():
			break
		var topic_id := ""
		if not gossip.is_empty() and rng.randf() < GOSSIP_CHANCE:
			# A kind first (pass, invent, deny...), then one of that kind, so
			# a long list of news does not crowd out the rest.
			var kinds: Array = []
			for choice: Dictionary in gossip:
				if not kinds.has(str(choice["id"]).get_slice(":", 0)):
					kinds.append(str(choice["id"]).get_slice(":", 0))
			var kind: String = kinds[rng.randi_range(0, kinds.size() - 1)]
			var of_kind := gossip.filter(func(c: Dictionary) -> bool: return str(c["id"]).get_slice(":", 0) == kind)
			var chosen: Dictionary = of_kind[rng.randi_range(0, of_kind.size() - 1)]
			topic_id = _invention(chosen["picks"]) if chosen.has("picks") else str(chosen["id"])
		if topic_id.is_empty():
			topic_id = str(topics[rng.randi_range(0, topics.size() - 1)]["id"])
		sim.ask(key, topic_id, str(approaches[rng.randi_range(0, approaches.size() - 1)]["id"]))
	for choice_id: String in ["see_to_kit", "carry_pay", "goodbye"]:
		if rng.randf() < 0.6 and _open(sim, key):
			sim.choose(key, choice_id)


## A rumour to start, from the invent choice's picks: about whom, which
## template, and with whom or on which job. "" if nothing fits.
func _invention(picks: Dictionary) -> String:
	var about: Array = picks["about"]
	if about.is_empty():
		return ""
	var about_id := str(about[rng.randi_range(0, about.size() - 1)]["id"])
	var people: Array = (picks["people"] as Array).filter(func(p: Dictionary) -> bool: return p["id"] != about_id)
	var quests: Array = (picks["quests"] as Dictionary).get(about_id, [])
	var templates: Array = (picks["templates"] as Array).filter(func(t: Dictionary) -> bool:
		return (t["needs"] != "person" or not people.is_empty()) and (t["needs"] != "quest" or not quests.is_empty()))
	var template: Dictionary = templates[rng.randi_range(0, templates.size() - 1)]
	var with := ""
	if template["needs"] == "person":
		with = str(people[rng.randi_range(0, people.size() - 1)]["id"])
	elif template["needs"] == "quest":
		with = str(quests[rng.randi_range(0, quests.size() - 1)]["id"])
	return "invent:%s:%s:%s" % [template["id"], about_id, with]


## Sees a client, asks a few questions, rates the job near their own estimate,
## haggles a little, shakes on the fee and posts. The client may walk out first.
func _interview(sim: Simulation, quest_id: String) -> void:
	var key := Simulation.intake_key(quest_id)
	sim.see_client(quest_id)
	# A plot client's own questions, up to three, in a random tone (plot P4
	# brief, 8.4). Anyone else has none, and nothing is drawn.
	for i: int in range(3):
		var questions := _choice_ids(sim, key).filter(func(id: String) -> bool: return id.begins_with("slip:"))
		if questions.is_empty():
			break
		var tones: Array = sim.data.talk_approaches.get("order", [])
		sim.ask(key, str(questions[rng.randi_range(0, questions.size() - 1)]), str(tones[rng.randi_range(0, tones.size() - 1)]))
	for choice_id: String in ["ask_hands", "ask_tried", "ask_else"]:
		if rng.randf() < 0.4:
			sim.choose(key, choice_id)
	if not _open(sim, key):
		return
	var form: Dictionary = sim.conversation_view(key)["form"]
	var claimed := sim.data.rank_value(str(form["claimed_rank"]))
	var rating := clampi(claimed + rng.randi_range(-1, 1), 1, sim.data.ranks.size())
	sim.set_form(quest_id, "rating", sim.data.rank_letter(rating))
	sim.set_form(quest_id, "party_size", rng.randi_range(sim.tuning.get_int("party.min_size"), sim.tuning.get_int("party.max_size")))
	if not _open(sim, key):
		return
	sim.choose(key, "talk_fee")
	for i: int in range(rng.randi_range(0, 3)):
		if _open(sim, key) and int(sim.conversation_view(key)["form"]["agreed_reward"]) == 0:
			sim.choose(key, "haggle_big" if rng.randf() < 0.3 else "haggle_small")
	if _open(sim, key) and int(sim.conversation_view(key)["form"]["agreed_reward"]) == 0:
		sim.choose(key, "accept_fee")
	if _open(sim, key) and _slots(sim) > 0:
		# Posted, the slip goes straight up on the board (SIM-6).
		if sim.post_quest(quest_id)["ok"]:
			sim.pin_quest(quest_id)


## After a debrief: asks a handful of questions, then buys the haul outright,
## haggles for some or all of it, or lets it go, and files the debrief, or now
## and then leaves it open until the day is out.
func _debrief_talk(sim: Simulation, party_id: int) -> void:
	var key := Simulation.debrief_key(party_id)
	if sim.conversation_view(key).is_empty():
		return
	for i: int in range(rng.randi_range(0, 6)):
		var asks := _choice_ids(sim, key).filter(func(id: String) -> bool:
			return id.begins_with("ask_") or id.begins_with("plot_ask_") or id.begins_with("back_") \
				or id == "about_job" or id == "about_party")
		if asks.is_empty():
			break
		sim.choose(key, str(asks[rng.randi_range(0, asks.size() - 1)]))
	var roll := rng.randf()
	if roll < 0.2:
		sim.buy_loot(party_id)
	elif roll < 0.8:
		_haggle_loot(sim, party_id)
	roll = rng.randf()
	if roll < 0.45:
		sim.end_debrief(party_id)
	elif roll < 0.9:
		_to_hub(sim, key)
		if _choice_ids(sim, key).has("goodbye"):
			sim.choose(key, "goodbye")


## Haggles for a debriefed party's loot: ticks a lot, perhaps asks where it
## came from, has them name a price, makes a case and strikes the bar each
## round, then shakes on it or turns it down.
func _haggle_loot(sim: Simulation, party_id: int) -> void:
	var key := Simulation.debrief_key(party_id)
	_to_hub(sim, key)
	if not _choice_ids(sim, key).has("about_loot"):
		return
	sim.choose(key, "about_loot")
	var loot: Array = sim.conversation_view(key)["sheet"]["loot"]
	if loot.size() > 1 and rng.randf() < 0.5:
		var picks: Array[int] = []
		for row: Dictionary in loot:
			if rng.randf() < 0.6:
				picks.append(int(row["index"]))
		if picks.is_empty():
			picks.append(0)
		sim.pick_loot(party_id, picks)
	if rng.randf() < 0.4 and _choice_ids(sim, key).has("ask_loot"):
		sim.choose(key, "ask_loot")
	if not _choice_ids(sim, key).has("talk_price"):
		return
	sim.choose(key, "talk_price")
	_bargain(sim, key)
	var offered := _choice_ids(sim, key)
	if offered.has("accept_price") and rng.randf() < 0.65:
		sim.choose(key, "accept_price")
	elif offered.has("decline_price"):
		sim.choose(key, "decline_price")


## Plays out a haggle that has opened in a conversation: a case each round,
## chosen at random, and a strike somewhere on the bar.
func _bargain(sim: Simulation, key: String) -> void:
	for i: int in range(8):
		var view := sim.conversation_view(key)
		var haggle: Dictionary = view["sheet"]["bargain"] if view.has("sheet") else view["bill"]["bargain"]
		match str(haggle.get("phase", "")):
			"argue":
				var cases := _choice_ids(sim, key).filter(func(id: String) -> bool: return id.begins_with("arg_"))
				if cases.is_empty():
					return
				sim.choose(key, str(cases[rng.randi_range(0, cases.size() - 1)]))
			"strike":
				sim.haggle_strike(key, rng.randi_range(0, Bargain.BAR))
			_:
				return


## Back to a debrief's first questions, from wherever it is.
func _to_hub(sim: Simulation, key: String) -> void:
	for back: String in ["back_job", "back_party", "back_loot"]:
		if _choice_ids(sim, key).has(back):
			sim.choose(key, back)


func _choice_ids(sim: Simulation, key: String) -> Array:
	var view := sim.conversation_view(key)
	if view.is_empty() or view["ended"]:
		return []
	return (view["choices"] as Array).map(func(choice: Dictionary) -> String: return str(choice["id"]))


## Signs a bill: buys a thing or two the desk can afford and sells a thing or two.
func _trade(sim: Simulation, trader: Dictionary) -> void:
	var budget := int(sim.view()["desk_budget"])
	var sells: Array[int] = []
	# With reading on (K3), the reagents are kept for the glass.
	var keep_reagents := Reading.on(sim.tuning)
	for want: Dictionary in trader["wants"]:
		if keep_reagents and str(want.get("kind", "")) == "reagent":
			continue
		if rng.randf() < 0.5:
			sells.append(int(want["uid"]))
			budget += int(want["offer"])
	var buys: Array[int] = []
	for good: Dictionary in trader["stock"]:
		if rng.randf() < 0.3 and int(good["price"]) <= budget:
			buys.append(int(good["uid"]))
			budget -= int(good["price"])
	if buys.is_empty() and sells.is_empty():
		return
	# Now and then, haggle over the bill first.
	if rng.randf() < 0.4 and sim.set_bill(str(trader["id"]), buys, sells)["ok"]:
		var key := Simulation.trade_key(str(trader["id"]))
		if _choice_ids(sim, key).has("talk_price"):
			sim.choose(key, "talk_price")
			_bargain(sim, key)
			var offered := _choice_ids(sim, key)
			if offered.has("accept_price") and rng.randf() < 0.7:
				sim.choose(key, "accept_price")
			elif offered.has("decline_price"):
				sim.choose(key, "decline_price")
	sim.trade(str(trader["id"]), buys, sells)


## Sends a runner for news, or a small rescue, after a party in the tracking book.
func _search(sim: Simulation, party_id: int) -> void:
	var available: Array[String] = []
	for adventurer: Dictionary in sim.view()["hall"]:
		if adventurer["available"]:
			available.append(str(adventurer["id"]))
	if available.is_empty():
		return
	_shuffle(available)
	if rng.randf() < 0.5:
		sim.send_search(party_id, "news", available.slice(0, 1))
	else:
		sim.send_search(party_id, "rescue", available.slice(0, rng.randi_range(1, mini(3, available.size()))))


## The rooms (R3), with no roll: a look in on one room a day, in turn;
## every fifth day someone from the hall sent to the yard; and two more beds
## bought once the desk can spare it, after the first week.
func _rooms(sim: Simulation) -> void:
	var day := int(sim.view()["day"])
	sim.look_in(["yard", "magic", "infirmary", "testing"][day % 4])
	if day % 5 == 2 and _slots(sim) > 1:
		for row: Dictionary in sim.view()["hall"]:
			if row["available"] and str(row["room"]) == "hall":
				sim.send_to_room(str(row["id"]), "yard", "day", "")
				break
	if day > 7 and _slots(sim) > 1 and not sim.fixtures_bought.has("two_more_beds") and int(sim.view()["desk_budget"]) >= 90:
		sim.buy_fixture("two_more_beds")
	_tests(sim, day)
	_training(sim, day)
	_drills(sim, day)
	_magic(sim, day)
	_temple(sim)
	_read(sim)
	_bench(sim)
	_write_lines(sim)
	_knowledge(sim, day)
	_automatic_rooms(sim, day)
	_bouts(sim, day)
	_staff_talk(sim, day)
	_living(sim)


## Your room (L7): now and then the week's room and board is paid early;
## now and then a furnishing a tradesperson brings is bought from the
## purse, and anything bought is carried up to the room.
func _living(sim: Simulation) -> void:
	if not bool(sim.tuning.value("living.enabled")):
		return
	var living: Dictionary = sim.view()["living"]
	if int(living["due"]) > 0 and int(living["purse"]) >= int(living["due"]) and rng.randf() < 0.3:
		sim.pay_living()
	for trader: Dictionary in sim.view()["traders"]:
		for row: Dictionary in trader.get("furnishings", []):
			if bool(row["affordable"]) and rng.randf() < 0.3:
				sim.buy_furnishing(str(trader["id"]), str(row["id"]))
				break
	for row: Dictionary in sim.view()["furnishings"]:
		if str(row["room"]) == "desk" and rng.randf() < 0.5:
			sim.move_item(int(row["uid"]), "own_room")


## The D bout (R8): every tenth day someone martial and free sits the D exam,
## so the Yardmaster fights it, and the clerk may call it.
func _bouts(sim: Simulation, day: int) -> void:
	if day % 10 != 5 or _slots(sim) <= 1:
		return
	for row: Dictionary in sim.view()["hall"]:
		if not row["available"] or not ClassRoles.is_martial(str(row["class"]), false):
			continue
		var booked := sim.order_exam(str(row["id"]), "D")
		if booked["ok"]:
			_play_exam(sim, int(booked["run"]["id"]))
			return


## The staff (R8): whoever has a scene waiting is heard, the clerk answering
## at random; now and then someone is talked to for nothing in particular,
## and asked what they can be asked.
func _staff_talk(sim: Simulation, day: int) -> void:
	for member: Staff in sim.staff.values():
		var waiting := not member.scene.is_empty()
		if not waiting and (day % 6 != 3 or rng.randf() > 0.3):
			continue
		var out := sim.talk_staff(member.id)
		if not out["ok"]:
			continue
		var key := Simulation.staff_key(member.id)
		for i: int in range(6):
			var view := sim.conversation_view(key)
			if view.is_empty() or bool(view["ended"]):
				break
			var ids: Array = (view["choices"] as Array).map(func(choice: Dictionary) -> String: return str(choice["id"]))
			var scene := ids.filter(func(id: String) -> bool: return id.begins_with("scene_"))
			var asks := ids.filter(func(id: String) -> bool: return id.begins_with("ask_"))
			if not scene.is_empty():
				sim.choose(key, str(scene[rng.randi_range(0, scene.size() - 1)]))
			elif not asks.is_empty() and rng.randf() < 0.5:
				sim.choose(key, str(asks[0]))
			else:
				sim.choose(key, "goodbye")


## The temple (dispatch puzzle K2): with enchantments on, a cursed piece in
## store has its curse lifted on one day in four, when the desk can pay and
## still keep 100 copper. Nothing is drawn with the switch off.
func _temple(sim: Simulation) -> void:
	if not Enchant.on(sim.tuning):
		return
	for row: Dictionary in sim.view()["armoury"]:
		if row["in_store"] and bool(row.get("cursed", false)) and row.has("lift_cost"):
			if rng.randf() < 0.25 and int(sim.view()["desk_budget"]) >= int(row["lift_cost"]) + 100:
				sim.lift_curse(int(row["uid"]))
			return


## Reading at the desk (dispatch puzzle K3): with reading on, on about one
## day in three when a segment can be spared, an unread piece in store goes
## under the glass. A few runes are tried at random with reagents not yet
## tried on them; then, when the sheet leaves one card, or on a coin, the
## call names a card the sheet allows. Nothing is drawn with the switch off.
func _read(sim: Simulation) -> void:
	if not Reading.on(sim.tuning):
		return
	var unread: Array = (sim.view()["armoury"] as Array).filter(func(row: Dictionary) -> bool:
		return row["in_store"] and bool(row.get("unread", false)))
	if unread.is_empty() or rng.randf() > 0.35 or _slots(sim, "read_item") <= 1:
		return
	var uid := int(unread[rng.randi_range(0, unread.size() - 1)]["uid"])
	if not sim.read_item(uid, "open", [])["ok"]:
		return
	for i: int in 5:
		var glass := _under_glass(sim, uid)
		if glass.is_empty():
			return
		var slots: Array = (glass["slots"] as Array).filter(func(slot: Dictionary) -> bool:
			return not bool(slot["lit"]) and not bool(slot["burnt"]))
		if slots.is_empty():
			break
		var slot: Dictionary = slots[rng.randi_range(0, slots.size() - 1)]
		var tried: Array = (slot["not"] as Array) + (slot["flared"] as Array)
		var tray: Array = (glass["tray"] as Array).filter(func(reagent: Dictionary) -> bool:
			return int(reagent["count"]) > 0 and not tried.has(reagent["aspect"]))
		if tray.is_empty():
			continue
		var reagent: Dictionary = tray[rng.randi_range(0, tray.size() - 1)]
		sim.read_item(uid, "test", [int(slot["position"]), str(reagent["aspect"])])
	var glass := _under_glass(sim, uid)
	if glass.is_empty():
		return
	var sheet: Dictionary = glass["sheet"]
	var settled := true
	for key: String in ["skills", "boost", "grants", "marks"]:
		settled = settled and (sheet[key] as Array).size() == 1
	if not settled and rng.randf() < 0.75:
		return
	var mark: Dictionary = _any(sheet["marks"])
	sim.read_item(uid, "call", [{"skill": str(_any(sheet["skills"])), "boost": int(_any(sheet["boost"])),
		"grants": int(_any(sheet["grants"])), "mark": str(mark["kind"]), "level": int(mark["level"])}])


## The alchemy bench (dispatch puzzle K10): with the bench on, on about one
## day in three, a kind of material in the stores is worked twice over by a
## process it suits (dry for one that wants it, two of the kind for one that
## takes two), and each recipe the stocks then answer is made, on a coin.
## Nothing is drawn with the switch off.
func _bench(sim: Simulation) -> void:
	if not Alchemy.on(sim.tuning) or rng.randf() > 0.35:
		return
	for i: int in 2:
		var bench := sim.bench_view()
		var kinds: Array = bench["materials"]
		if kinds.is_empty():
			break
		var kind: Dictionary = kinds[rng.randi_range(0, kinds.size() - 1)]
		var uids: Array = kind["uids"]
		var fits: Array = (bench["processes"] as Array).filter(func(process: Dictionary) -> bool:
			return (bool(kind["dry"]) or not bool(process["dry"])) and uids.size() >= int(process["takes"]))
		if fits.is_empty():
			continue
		var process: Dictionary = fits[rng.randi_range(0, fits.size() - 1)]
		sim.use_bench("process", [str(process["id"]), uids.slice(0, int(process["takes"]))])
	for recipe: Dictionary in sim.bench_view()["recipes"]:
		var now: Array = (sim.bench_view()["recipes"] as Array).filter(func(each: Dictionary) -> bool:
			return each["id"] == recipe["id"])
		if bool(now[0]["ready"]) and rng.randf() < 0.5:
			sim.use_bench("make", [str(recipe["id"])])


## With the facts on (K5): now and then, a guess on each empty line of a
## slip on the board, a tag and a level from the slip's short form.
func _write_lines(sim: Simulation) -> void:
	if not FactsToTags.on(sim.tuning):
		return
	for slip: Dictionary in sim.view()["board"]:
		var puzzle: Dictionary = slip.get("puzzle", {})
		if not puzzle.has("write") or rng.randf() > 0.5:
			continue
		var tags: Array = puzzle["write"]["tags"]
		for line: Dictionary in puzzle["lines"]:
			if bool(line.get("empty", false)):
				sim.write_line(str(slip["id"]), int(line["index"]), str(tags[rng.randi_range(0, tags.size() - 1)]["id"]),
					rng.randi_range(1, int(puzzle["write"]["top"])))


## With what the clerk knows on (K6): now and then someone free is sent to
## a trial of a skill not yet proven, a claim before a blank; now and then
## someone in the hall is read again with a stone the desk may use.
func _knowledge(sim: Simulation, day: int) -> void:
	if not SheetKnowledge.on(sim.tuning):
		return
	if day % 4 == 3 and int(sim.view()["desk_budget"]) >= 40:
		for row: Dictionary in sim.view()["hall"]:
			var options := sim.trial_options(str(row["id"]))
			if not row["available"] or options.is_empty():
				continue
			var pick: Dictionary = options[rng.randi_range(0, mini(options.size(), 4) - 1)]
			sim.send_to_room(str(row["id"]), str(pick["room"]), "trial", str(pick["skill"]))
			break
	if day % 9 == 5:
		for row: Dictionary in sim.view()["hall"]:
			for stone: Dictionary in sim.file_view(str(row["id"])).get("stone_options", []):
				if bool(stone["ready"]) and rng.randf() < 0.5:
					sim.read_stone(str(row["id"]), str(stone["id"]))
					return
			return


## The glass's view of a piece under it today, or {} once it is read or gone.
func _under_glass(sim: Simulation, uid: int) -> Dictionary:
	for row: Dictionary in sim.view()["armoury"]:
		if int(row["uid"]) == uid:
			return row.get("reading", {})
	return {}


func _any(choices: Array) -> Variant:
	return choices[rng.randi_range(0, choices.size() - 1)]


## The Magic Room (R7): on two days in five, when the desk can pay and the
## room has a booking, someone free sits a reading, the Circle cast a few
## times; anything magical in store not yet appraised (and not waiting to
## be read at the desk, K3) is
## carried to the circle and appraised, when the desk can spare it; and once
## a month the desk's share of the wards is set again, somewhere between
## nothing extra and paying in full.
func _magic(sim: Simulation, day: int) -> void:
	if not bool(sim.tuning.value("magic.enabled")):
		return
	if day % 28 == 10:
		sim.set_ward_share([5, 10, 15, 20][rng.randi_range(0, 3)])
	if _slots(sim) > 1 and int(sim.view()["desk_budget"]) >= 30:
		for row: Dictionary in sim.view()["armoury"]:
			if row["in_store"] and bool(row.get("magical", false)) and not bool(row.get("appraised", false)) \
					and not bool(row.get("unread", false)):
				if str(row["room"]) == "magic_room" or sim.move_item(int(row["uid"]), "magic_room")["ok"]:
					sim.appraise(int(row["uid"]))
				break
	if rng.randf() > 0.4 or _slots(sim) <= 1 or int(sim.view()["desk_budget"]) < 25 or sim.bookings_left("magic") <= 0:
		return
	var free: Array = (sim.view()["hall"] as Array).filter(func(row: Dictionary) -> bool:
		return row["available"] and (row.get("training", {}) as Dictionary).is_empty())
	if free.is_empty():
		return
	var id := str(free[rng.randi_range(0, free.size() - 1)]["id"])
	var options := sim.reading_options(id)
	var which := str(options[rng.randi_range(0, options.size() - 1)]["id"])
	var booked := sim.send_to_room(id, "magic", "reading", which)
	if not booked["ok"]:
		return
	var run_id := int(booked["run"]["id"])
	for i: int in range(rng.randi_range(1, 4)):
		var moves: Array = sim.run_view(sim.find_run(run_id)).get("moves", [])
		if moves.is_empty():
			break
		var move: Dictionary = moves[rng.randi_range(0, moves.size() - 1)]
		if str(move["id"]) == "call" and rng.randf() < 0.7:
			continue
		sim.test_move(run_id, str(move["id"]))


## Drills (R6): every third day a few free people drill together, played a
## beat or two with now and then a twist and left to Jory; every eighth day
## a free party sits the party exam; now and then the clerk watches supper.
func _drills(sim: Simulation, day: int) -> void:
	var groups: Array = sim.view()["hall_groups"]
	if rng.randf() < 0.4:
		for group: Array in groups:
			if group.size() >= 2:
				sim.watch_supper(group)
				break
	if _slots(sim) <= 1:
		return
	var free: Array[String] = []
	for row: Dictionary in sim.view()["hall"]:
		if row["available"] and (row.get("training", {}) as Dictionary).is_empty():
			free.append(str(row["id"]))
	if free.size() < 2:
		return
	_shuffle(free)
	if day % 8 == 6:
		sim.order_party_exam(free.slice(0, mini(3, free.size())))
		return
	if day % 3 != 0:
		return
	var options := sim.drill_options().filter(func(row: Dictionary) -> bool: return row["id"] != "party_exam")
	if options.is_empty():
		return
	var pick := str(options[rng.randi_range(0, options.size() - 1)]["id"])
	var ordered := sim.order_drill(pick, free.slice(0, rng.randi_range(2, mini(4, free.size()))))
	if not ordered["ok"]:
		return
	var run_id := int(ordered["run"]["id"])
	for i: int in range(rng.randi_range(0, 3)):
		var moves: Array = sim.run_view(sim.find_run(run_id)).get("moves", [])
		if moves.is_empty():
			break
		var move: Dictionary = moves[rng.randi_range(0, moves.size() - 1)]
		if str(move["id"]) == "call" and rng.randf() < 0.7:
			continue
		sim.test_move(run_id, str(move["id"]), str(move.get("arg", "")))


## With the rooms running themselves (K8): every fourth day someone free is
## sent to train a skill picked from their file; now and then, when the desk
## can pay and still keep 100 copper, someone the temple would help is sent
## there. Nothing is drawn with the switch off.
func _automatic_rooms(sim: Simulation, day: int) -> void:
	if not Infirmary.on(sim.tuning):
		return
	if day % 4 == 1:
		for row: Dictionary in sim.view()["hall"]:
			var options := sim.train_options(str(row["id"]))
			if not options.is_empty():
				sim.train(str(row["id"]), str(options[rng.randi_range(0, options.size() - 1)]["skill"]))
				break
	var temple: Dictionary = (sim.view()["infirmary"] as Dictionary).get("temple_heal", {})
	var people: Dictionary = temple.get("people", {})
	for id: Variant in people:
		if str(people[id]).is_empty() and rng.randf() < 0.2 and int(sim.view()["desk_budget"]) >= int(temple["cost"]) + 100:
			sim.temple_heal(str(id))
			return


## Training (R5): every fourth day someone free is sent to train at a focus
## that suits them, now and then with a sparring partner, and is then left
## out of parties while the focus runs.
func _training(sim: Simulation, day: int) -> void:
	if day % 4 != 2 or _slots(sim) <= 1:
		return
	var free: Array = (sim.view()["hall"] as Array).filter(func(row: Dictionary) -> bool: return row["available"])
	if free.is_empty():
		return
	var id := str(free[rng.randi_range(0, free.size() - 1)]["id"])
	var options := sim.training_options(id)
	if options.is_empty():
		return
	var focus := str(options[rng.randi_range(0, options.size() - 1)]["focus"])
	# A caster now and then trains with Mirabel instead (R7), at no class focus.
	if sim.training_rooms(id).has("magic") and not focus.begins_with("class:") and rng.randf() < 0.5:
		sim.send_to_room(id, "magic", "train", focus)
		return
	var partner := ""
	if free.size() > 1 and rng.randf() < 0.5:
		var other := str(free[rng.randi_range(0, free.size() - 1)]["id"])
		if other != id:
			partner = other
	sim.send_to_room(id, "yard", "train", focus if partner.is_empty() else "%s|%s" % [focus, partner])


## Attribute tests (R4): every third day someone free sits a test that suits
## them, played a few steps and stopped, or left to the proctor overnight;
## anyone with a report not yet told is told it, one way or another.
func _tests(sim: Simulation, day: int) -> void:
	for row: Dictionary in sim.view()["hall"]:
		var adventurer := sim.find_adventurer(str(row["id"]))
		if adventurer != null and adventurer.untold_run != 0 and rng.randf() < 0.6:
			sim.tell_reading(adventurer.id, Simulation.TELLINGS[rng.randi_range(0, Simulation.TELLINGS.size() - 1)])
	if day % 3 != 1 or _slots(sim) <= 1 or int(sim.view()["desk_budget"]) < 40:
		return
	for row: Dictionary in sim.view()["hall"]:
		if not row["available"]:
			continue
		var formats := sim.tests_for(str(row["id"]))
		if formats.is_empty():
			return
		var pick: Dictionary = formats[rng.randi_range(0, formats.size() - 1)]
		var booked := sim.send_to_room(str(row["id"]), str(pick["room"]), "test", str(pick["id"]))
		if booked["ok"] and str(booked["run"]["venue"]) == "guild" and rng.randf() < 0.7:
			var run_id := int(booked["run"]["id"])
			for i: int in range(rng.randi_range(1, 5)):
				var moves: Array = sim.run_view(sim.find_run(run_id)).get("moves", [])
				if moves.is_empty():
					break
				var move: Dictionary = moves[rng.randi_range(0, moves.size() - 1)]
				sim.test_move(run_id, str(move["id"]), str(move.get("arg", "")))
			if sim.find_run(run_id).is_open() and rng.randf() < 0.5:
				sim.test_move(run_id, "call")
		return


## Only once a plot has put something in front of the clerk, so a game
## without plots plays as it did: a stranger's line at the counter end of
## the hall heard now and then, and now and then a request of the guild's
## own written to a place from the case notes and pinned up, to be sent as
## any slip on the board is (plot P3 brief, 8.7 and 10.2).
func _plots(sim: Simulation) -> void:
	for line: Dictionary in sim.view().get("passing", []):
		if rng.randf() < 0.8:
			sim.hear_passing(int(line["index"]))
	var form: Dictionary = sim.view().get("custom", {})
	var places: Array = form.get("places", [])
	var jobs: Array = form.get("jobs", [])
	if not jobs.is_empty() and rng.randf() < 0.05:
		var job: Dictionary = jobs[rng.randi_range(0, jobs.size() - 1)]
		var types: Array = job["types"]
		var recon := sim.write_request(str(job["quest_id"]), str(types[rng.randi_range(0, types.size() - 1)]["type"]))
		if recon["ok"]:
			sim.pin_quest(str(recon["quest_id"]))
	if places.is_empty() or rng.randf() >= 0.1:
		return
	var place := str(places[rng.randi_range(0, places.size() - 1)]["place"])
	var written := sim.write_request(place, Causes.KINDS[rng.randi_range(0, Causes.KINDS.size() - 1)])
	if written["ok"]:
		sim.pin_quest(str(written["quest_id"]))


## Offers the job, and sends the party if everyone agrees (L5).
func _send(sim: Simulation, quest_id: String, member_ids: Array, kit_uids: Array) -> void:
	var offered := sim.offer(quest_id, member_ids, kit_uids)
	if offered["ok"] and offered["all_agree"]:
		# A party that argues for its own route gets it half the time (regional map M2).
		if not (offered.get("route", {}) as Dictionary).is_empty() and rng.randf() < 0.5:
			sim.plan_route(quest_id, [], [], true)
		sim.dispatch(quest_id, member_ids, kit_uids)
		# A note on the clerk's map for one job in five (regional map M4),
		# from the job's id, so the other draws go as they did.
		var mark := absi(quest_id.hash())
		if bool(sim.view().get("map_kept", false)) and mark % 5 == 0:
			sim.note_on_map(20 + mark % 24, 20 + (mark / 24) % 24, "Sent a party out past here")
		# And for one in seven, a marker raised or struck by hand (M5).
		if bool(sim.view().get("map_kept", false)) and mark % 7 == 3:
			for marker: Dictionary in sim.region_map_view().get("markers", []):
				if int(marker["id"]) >= 0:
					sim.mark_on_map(int(marker["id"]), "raise" if mark % 2 == 0 else "strike")
					break


## A random handful of armoury items for a party of `size`.
func _kit(sim: Simulation, size: int) -> Array[int]:
	var out: Array[int] = []
	for entry: Dictionary in sim.view()["armoury"]:
		if out.size() >= size:
			break
		if entry["in_store"] and not ["limb", "reagent"].has(entry["kind"]) \
				and (entry["kind"] != "loot" or bool(entry.get("lendable", false))) and rng.randf() < 0.4:
			out.append(int(entry["uid"]))
	return out


## Sees an applicant, asks a few questions,
## files them in their own class or now and then another, rates them near
## their claim, and signs them. They may walk out first.
func _sign_up(sim: Simulation, adventurer_id: String) -> void:
	var key := Simulation.sign_up_key(adventurer_id)
	sim.see_applicant(adventurer_id)
	for choice_id: String in ["ask_experience", "ask_motivation", "ask_limits"]:
		if rng.randf() < 0.4 and _open(sim, key):
			sim.choose(key, choice_id)
	if not _open(sim, key):
		return
	if _slots(sim) > 1 and rng.randf() < 0.15:
		var mark := sim.order_exam(adventurer_id, "F")
		if mark["ok"]:
			_play_exam(sim, int(mark["run"]["id"]))
	if not _open(sim, key):
		return
	var form: Dictionary = sim.conversation_view(key)["form"]
	var classes: Array = form["classes"]
	var cls := str(form["claimed_class"])
	if rng.randf() < 0.2:
		cls = str(classes[rng.randi_range(0, classes.size() - 1)])
	sim.set_sign_up(adventurer_id, "class", cls)
	var claimed := sim.data.rank_value(str(form["claimed_rank"]))
	var rating := clampi(claimed + rng.randi_range(-1, 1), 1, sim.data.ranks.size())
	sim.set_sign_up(adventurer_id, "rating", sim.data.rank_letter(rating))
	if _open(sim, key) and rating < claimed and rng.randf() < 0.5:
		sim.choose(key, "explain_rating")
	if _open(sim, key) and _slots(sim) > 0:
		sim.sign_up(adventurer_id)


## Answers someone asking for work: now and then not at all, otherwise yes
## (and sends them, if there is a slot), no with a reason, or a curt no.
func _answer_request(sim: Simulation, adventurer_id: String) -> void:
	var key := Simulation.request_key(adventurer_id)
	var roll := rng.randf()
	if roll < 0.15 or not _open(sim, key):
		return
	var offered: Array[String] = []
	for choice: Dictionary in sim.conversation_view(key)["choices"]:
		offered.append(str(choice["id"]))
	if roll < 0.5 and offered.has("grant"):
		var result := sim.choose(key, "grant")
		if result.has("dispatch_quest") and _slots(sim, "dispatch") > 0:
			_send(sim, str(result["dispatch_quest"]), [adventurer_id], [])
	elif roll < 0.85 and offered.has("refuse_reason"):
		sim.choose(key, "refuse_reason")
	elif roll < 0.95 and offered.has("refuse_curt"):
		sim.choose(key, "refuse_curt")
	elif not offered.is_empty():
		# A promise, a farewell's choices, or whatever else is on offer.
		sim.choose(key, offered[rng.randi_range(0, offered.size() - 1)])


func _open(sim: Simulation, key: String) -> bool:
	var talk := sim.conversation_view(key)
	return not talk.is_empty() and not talk["ended"]


## The slots left for an action today: with the day in segments (K7) a free
## action has as many as it likes and a dispatch has the segments left.
func _slots(sim: Simulation, action := "") -> int:
	return Segments.left_for(sim.view(), action)


## Fisher-Yates shuffle with this player's own generator.
func _shuffle(items: Array[String]) -> void:
	for i: int in range(items.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var held := items[i]
		items[i] = items[j]
		items[j] = held
