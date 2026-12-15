extends RefCounted
## A clerk who does as the guide says: each day of the tutorial week they do
## whatever the lesson on offer asks, then spend the candles that are left on
## the stamped work in front of them, and end the day. No rolls of their own,
## so the same campaign always plays the same way. The week's tests and
## tools/soak.gd --tutorial play with this clerk.
##
## It knows no lesson by name: it reads what the lesson on offer is done by
## (Lessons.CONDITIONS) and does that.

## The most steps in one day, so a lesson that cannot be done never hangs it.
const MAX_STEPS := 120

## The answer given to the guide's first question.
var mode: String = "full"
## Every lesson this clerk tried to do, by its id, for the tests to read.
var tried: Dictionary = {}
## Asked before each step with the simulation: true stops the clerk where
## they stand, the day unended (tools/screenshot.gd stops at a lesson so).
var stop_when: Callable
var stopped: bool = false


func _init(wanted_mode: String = "full") -> void:
	mode = wanted_mode


## Plays the days of the tutorial week that are left.
func play_week(sim: Simulation) -> void:
	while sim.onboarding != null and sim.onboarding.active and not sim.campaign_over and not stopped:
		play_day(sim)


## One day: the lessons first, then the work, then the bell.
func play_day(sim: Simulation) -> void:
	play_until_bell(sim)
	if not stopped:
		sim.end_day()


## Everything in a day but ending it.
func play_until_bell(sim: Simulation) -> void:
	var ob: Onboarding = sim.onboarding
	for step: int in range(MAX_STEPS):
		if ob == null or not ob.active:
			break
		hear_guide(sim)
		if stop_when.is_valid() and stop_when.call(sim):
			stopped = true
			return
		var lesson := Lessons.offered(ob)
		var before := _marks(sim)
		if not lesson.is_empty():
			tried[str(lesson["id"])] = true
			if _ends_day(lesson.get("done_when", {})):
				_do_early(sim)
				return
			follow(sim, lesson.get("scripted", lesson.get("done_when", {})))
		if _marks(sim) == before:
			_do_early(sim)
		if _marks(sim) == before:
			work(sim)
		if _marks(sim) == before:
			break


## What changes whenever this clerk has got anywhere: a candle spent, a lesson
## settled, or the desk's work moved on.
func _marks(sim: Simulation) -> Array:
	var settled := 0
	for lesson_id: String in sim.onboarding.lesson_state:
		if Lessons.is_settled(sim.onboarding, lesson_id):
			settled += 1
	return [sim.calendar.slots_left, sim.onboarding.stamps, settled, Lessons.offered(sim.onboarding).get("id", ""),
		sim.intake.size(), sim.board.size(), sim.applicants.size(), sim.requests.size()]


## Before the bell: whatever today's waiting lessons would ask is done
## unasked, so being sent to bed early loses none of them.
func _do_early(sim: Simulation) -> void:
	var ob: Onboarding = sim.onboarding
	for record: Dictionary in Lessons.records(sim.data):
		if Lessons.state_of(ob, str(record["id"])) != Lessons.WAITING or _ends_day(record.get("done_when", {})):
			continue
		if Lessons._is_due(record, sim.calendar.day) and Lessons._after_settled(ob, record) \
				and Lessons.holds(ob, record.get("trigger", {})):
			tried[str(record["id"])] = true
			follow(sim, record.get("scripted", record.get("done_when", {})))


func _ends_day(condition: Variant) -> bool:
	return condition is Dictionary and str(condition.get("kind", "")) == "day_ended"


# --- Doing what a lesson asks ----------------------------------------------------------


## Does whatever would make the condition hold. True if it did something.
func follow(sim: Simulation, condition: Variant) -> bool:
	if not condition is Dictionary:
		return false
	var ob: Onboarding = sim.onboarding
	var kind := str(condition.get("kind", ""))
	var arg: Variant = condition.get("arg", "")
	var before := sim.action_log.size() + ob.seen.size()
	match kind:
		"any_of", "all_of":
			for part: Variant in arg:
				if follow(sim, part) and kind == "any_of":
					return true
		"mode_chosen":
			_answer_guide(sim)
		"seen":
			sim.noticed(str(arg))
		"recalled":
			sim.noticed("recall")
		"talked":
			_talk_to(sim, ob.role(str(arg)), 1, "")
		"asked_twice":
			_talk_to(sim, ob.role(str(arg)), 2, "")
		"asked_about_job":
			_talk_to(sim, ob.role(str(arg)), 1, "work")
		"asked_talk":
			_ask_anyone(sim, "talk")
		"corrected":
			_correct_anyone(sim)
		"exam_run":
			_run_exam(sim, ob.role(str(arg)))
		"noted":
			var hall: Array = sim.view()["hall"]
			if not hall.is_empty():
				sim.set_notes(str(hall[0]["id"]), "Met on my first day.")
		"client_detail":
			_ask_client(sim, str(arg))
		"posted":
			_take_job(sim, str(arg), false)
		"on_board":
			_take_job(sim, str(arg), true)
		"overheard":
			var heard: Array = sim.view()["overheard"]
			if not heard.is_empty():
				sim.overhear(int(heard[0]["day"]), int(heard[0]["index"]))
		"looked_in":
			sim.look_in(str(arg))
		"refused_request":
			var asker := ob.role(str(arg))
			if asker != null:
				_refuse(sim, asker.id)
		"quarrel_settled":
			_settle_quarrel(sim)
		"party_debriefed":
			for party: Party in sim.parties:
				if party.quest_id == str(arg) and party.state == Party.State.WAITING_DEBRIEF:
					_debrief(sim, party.id, 1)
		"debrief_over":
			for party: Party in sim.parties:
				if (ob.party_of(str(arg)) == party or party.quest_id == str(arg)) and not party.is_search():
					if party.state == Party.State.WAITING_DEBRIEF:
						_debrief(sim, party.id, 1)
					if party.state == Party.State.DEBRIEFED:
						sim.end_debrief(party.id)
		"not":
			# Nobody left waiting: each party home is heard.
			if arg is Dictionary and str((arg as Dictionary).get("kind", "")) == "debriefs_waiting":
				for party: Dictionary in sim.view()["waiting_debrief"]:
					_debrief(sim, int(party["id"]), 1)
			# Nothing left lying about: all of it carried to the stores.
			if arg is Dictionary and str((arg as Dictionary).get("kind", "")) == "things_loose":
				for row: Dictionary in sim.armoury_view():
					if row["in_store"] and str(row["room"]) in ["desk", "counter"]:
						sim.move_item(int(row["uid"]), "cellar" if str(row["kind"]) == "loot" else "armoury")
		"action":
			_act(sim, condition)
	return sim.action_log.size() + ob.seen.size() > before


func _act(sim: Simulation, condition: Dictionary) -> void:
	var ob: Onboarding = sim.onboarding
	var quest_id := str(condition.get("quest", ""))
	var party: Party = null
	for key: String in ["party", "debrief"]:
		if condition.has(key):
			party = ob.party_of(str(condition[key]))
	var who: Adventurer = ob.role(str(condition["who"])) if condition.has("who") else null
	match str(condition.get("arg", "")):
		"post_quest":
			_take_job(sim, quest_id, false)
		"dispatch":
			if quest_id.is_empty():
				_send_any(sim)
			else:
				_take_job(sim, quest_id, true)
				_send(sim, quest_id, true)
		"offer":
			_take_job(sim, quest_id, true)
			_send(sim, quest_id, false)
		"sign_up":
			if not sim.applicants.is_empty():
				_sign(sim, sim.applicants[0])
		"debrief":
			if party != null:
				sim.debrief(party.id)
		"choose":
			if party != null:
				_ask_party(sim, party.id, int(condition.get("count", 1)))
		"buy_loot":
			if party != null:
				sim.buy_loot(party.id)
		"end_debrief":
			if party != null:
				sim.end_debrief(party.id)
		"trade":
			_trade(sim)
		"appraise":
			_appraise(sim)
		"move_item":
			for row: Dictionary in sim.armoury_view():
				if row["in_store"]:
					var to := "cellar" if str(row["room"]) != "cellar" else "armoury"
					if sim.move_item(int(row["uid"]), to)["ok"]:
						break
		"order_exam":
			_order_exam(sim)
		"send_search":
			_send_runner(sim)
		"send_to_room":
			_train(sim)
		"train":
			_train_skill(sim)
		"temple_heal":
			# Only when the card offers it: the desk may not have the fee.
			var temple: Dictionary = (sim.view()["infirmary"] as Dictionary).get("temple_heal", {})
			if who != null and str((temple.get("people", {}) as Dictionary).get(who.id, "no")).is_empty():
				sim.temple_heal(who.id)
		"assess":
			if who != null:
				sim.assess(who.id, "")
		"treat":
			if who != null:
				_treat(sim, who.id)


## A scene of the guide's that is waiting (the morning's, or the story's) is
## heard, and answered with its first choice.
func hear_guide(sim: Simulation) -> void:
	var ob: Onboarding = sim.onboarding
	var member: Staff = ob.guide()
	if member == null or member.gone or member.scene.is_empty() or ob.mode.is_empty():
		return
	if not sim.talk_staff(member.id)["ok"]:
		return
	var key := Simulation.staff_key(member.id)
	var scene := _choices(sim, key).filter(func(id: String) -> bool: return id.begins_with("scene_"))
	if not scene.is_empty():
		sim.choose(key, str(scene[0]))
	if _open(sim, key) and _choices(sim, key).has("goodbye"):
		sim.choose(key, "goodbye")


## The guide's first question, answered with this clerk's mode: the choices
## come in the order of Onboarding.MODES.
func _answer_guide(sim: Simulation) -> void:
	var member: Staff = sim.onboarding.guide()
	if member == null or not sim.talk_staff(member.id)["ok"]:
		return
	var key := Simulation.staff_key(member.id)
	var scene := _choices(sim, key).filter(func(id: String) -> bool: return id.begins_with("scene_"))
	var index := Onboarding.MODES.find(mode)
	if index >= 0 and index < scene.size():
		sim.choose(key, str(scene[index]))
	if _open(sim, key) and _choices(sim, key).has("goodbye"):
		sim.choose(key, "goodbye")


## A word with someone: at the counter if they have come to sign, in the
## hall otherwise, with so many questions (on a topic, if one is named).
func _talk_to(sim: Simulation, person: Adventurer, questions: int, topic: String) -> void:
	if person == null:
		return
	if sim.applicants.has(person.id):
		var desk := Simulation.sign_up_key(person.id)
		sim.see_applicant(person.id)
		var asks := _choices(sim, desk).filter(func(id: String) -> bool: return id.begins_with("ask_"))
		if not asks.is_empty():
			sim.choose(desk, str(asks[0]))
		return
	if not sim.talk(person.id)["ok"]:
		return
	var key := Simulation.chat_key(person.id)
	for i: int in range(questions):
		if not _ask(sim, key, topic):
			break


## Asks the next question not yet asked in a chat, the first on a topic if
## one is named. False if there was nothing to ask.
func _ask(sim: Simulation, key: String, topic: String) -> bool:
	var view := sim.conversation_view(key)
	if view.is_empty() or view["ended"]:
		return false
	var approaches: Array = view.get("approaches", [])
	if approaches.is_empty():
		return false
	for choice: Dictionary in view["choices"]:
		var id := str(choice["id"])
		if not choice.get("topic", false) or choice.has("picks"):
			continue
		if not topic.is_empty() and id.get_slice(":", 0) != topic:
			continue
		if sim.ask(key, id, str(approaches[0]["id"]))["ok"]:
			return true
	return false


## Sets a rumour right with whoever has one wrong: asks them what the talk
## is until the file's correction is on offer, then makes it.
func _correct_anyone(sim: Simulation) -> void:
	for row: Dictionary in sim.view()["hall"]:
		var key := Simulation.chat_key(str(row["id"]))
		if not sim.talk(str(row["id"]))["ok"]:
			continue
		for _i: int in range(4):
			if _ask(sim, key, "correct"):
				return
			if not _ask(sim, key, "talk"):
				break


## Asks anyone at home a question on a topic.
func _ask_anyone(sim: Simulation, topic: String) -> void:
	for row: Dictionary in sim.view()["hall"]:
		if sim.talk(str(row["id"]))["ok"] and _ask(sim, Simulation.chat_key(str(row["id"])), topic):
			return


## Asks a client the one thing their record says is worth asking.
func _ask_client(sim: Simulation, quest_id: String) -> void:
	if not sim.intake.has(quest_id):
		return
	var key := Simulation.intake_key(quest_id)
	sim.see_client(quest_id)
	var detail: Dictionary = sim.onboarding.block_of(quest_id).get("detail", {})
	var topic := str(detail.get("topic", ""))
	if _choices(sim, key).has(topic):
		sim.choose(key, topic)


## Sees a client and posts their job; with pinned, the slip goes up too.
func _take_job(sim: Simulation, quest_id: String, pinned: bool) -> void:
	if sim.intake.has(quest_id):
		_ask_client(sim, quest_id)
		var key := Simulation.intake_key(quest_id)
		var quest_in: Quest = sim.quests[quest_id]
		if _open(sim, key):
			var form: Dictionary = sim.conversation_view(key)["form"]
			sim.set_form(quest_id, "rating", str(form["claimed_rank"]))
			sim.set_form(quest_id, "party_size", maxi(quest_in.party_size, sim.tuning.get_int("party.min_size")))
		if _open(sim, key) and _choices(sim, key).has("talk_fee"):
			sim.choose(key, "talk_fee")
		if _open(sim, key) and _choices(sim, key).has("accept_fee"):
			sim.choose(key, "accept_fee")
		sim.post_quest(quest_id)
	var quest: Quest = sim.quests.get(quest_id)
	if pinned and quest != null and quest.status == Quest.Status.POSTED and not sim.board.has(quest_id):
		sim.pin_quest(quest_id)


## Offers a slip on the board to as many as it asks for, trying those at
## home in turn until all agree, and with going sends them.
func _send(sim: Simulation, quest_id: String, going: bool) -> bool:
	# The slip the guide left up as a lesson in saying no is left alone.
	if not sim.board.has(quest_id) or quest_id == str(sim.onboarding.start().get("slip_w", "")):
		return false
	var quest: Quest = sim.quests[quest_id]
	# Those whose rank on file is the slip's or better, the lowest first, so
	# the best are kept for more; then those one rank short.
	var fit: Array[Adventurer] = []
	for row: Dictionary in sim.view()["hall"]:
		var person := sim.find_adventurer(str(row["id"]))
		if row["available"] and not sim.requests.has(person.id) and person.rank_on_file >= quest.player_rating - 1:
			fit.append(person)
	fit.sort_custom(func(a: Adventurer, b: Adventurer) -> bool:
		var short_a := a.rank_on_file < quest.player_rating
		var short_b := b.rank_on_file < quest.player_rating
		if short_a != short_b:
			return short_b
		return a.rank_on_file < b.rank_on_file or (a.rank_on_file == b.rank_on_file and a.id < b.id))
	var free: Array[String] = []
	for person: Adventurer in fit:
		free.append(person.id)
	var size := clampi(maxi(maxi(quest.party_size, quest.recommended_party_size), sim.tuning.get_int("party.min_size")), 1, sim.tuning.get_int("party.max_size"))
	if free.size() < size:
		return false
	for first: int in range(free.size()):
		var members: Array[String] = []
		for i: int in range(size):
			members.append(free[(first + i) % free.size()])
		var offered := sim.offer(quest_id, members, [])
		if offered["ok"] and offered["all_agree"]:
			return not going or bool(sim.dispatch(quest_id, members, [])["ok"])
		if not going and offered["ok"]:
			return true
	return false


## With the day in segments (K7) dispatches are all the day is short of, so
## the clerk sends only the slips the guide's note offers (Onboarding.
## spare_slips()), keeping people at home for the lessons still to come.
func _send_any(sim: Simulation) -> bool:
	var slips: Array = sim.onboarding.spare_slips() if Segments.on(sim.tuning) else sim.board.duplicate()
	for quest_id: String in slips:
		if _send(sim, quest_id, true):
			return true
	return false


## Signs an applicant as they claim to be.
func _sign(sim: Simulation, adventurer_id: String) -> void:
	var key := Simulation.sign_up_key(adventurer_id)
	sim.see_applicant(adventurer_id)
	if not _open(sim, key):
		return
	var form: Dictionary = sim.conversation_view(key)["form"]
	sim.set_sign_up(adventurer_id, "class", str(form["claimed_class"]))
	sim.set_sign_up(adventurer_id, "rating", str(form["claimed_rank"]))
	if _open(sim, key):
		sim.sign_up(adventurer_id)


## Hears a party out, with so many questions, and files it.
func _debrief(sim: Simulation, party_id: int, questions: int) -> void:
	if sim.debrief(party_id)["ok"]:
		_ask_party(sim, party_id, questions)
		sim.end_debrief(party_id)


func _ask_party(sim: Simulation, party_id: int, questions: int) -> void:
	var key := Simulation.debrief_key(party_id)
	for i: int in range(questions):
		var asks := _choices(sim, key).filter(func(id: String) -> bool:
			return id.begins_with("ask_") or id == "about_job" or id == "about_party")
		if asks.is_empty():
			asks = _choices(sim, key).filter(func(id: String) -> bool: return id.begins_with("back_"))
		if asks.is_empty():
			return
		sim.choose(key, str(asks[0]))


## Sells the visiting trader the first thing they want, or buys the first
## thing the desk can pay for.
func _trade(sim: Simulation) -> void:
	for trader: Dictionary in sim.view()["traders"]:
		var id := str(trader["id"])
		for want: Dictionary in trader["wants"]:
			if sim.trade(id, [], [int(want["uid"])])["ok"]:
				return
		for good: Dictionary in trader["stock"]:
			if int(good["price"]) <= int(sim.view()["desk_budget"]) and sim.trade(id, [int(good["uid"])], [])["ok"]:
				return


## The clerk's own exam for someone free at home: the lowest rank's, which
## anyone may sit.
func _order_exam(sim: Simulation) -> void:
	for row: Dictionary in sim.view()["hall"]:
		if row["available"] and sim.order_exam(str(row["id"]), sim.data.rank_letter(1))["ok"]:
			return


## The clerk's own exam for this person, ordered if none is open, then
## played round by round to its end.
func _run_exam(sim: Simulation, who: Adventurer) -> void:
	if who == null:
		return
	var run_id := -1
	for run: TestRun in sim.runs:
		if run.is_open() and who.id in run.candidates:
			run_id = run.id
	if run_id < 0:
		var ordered := sim.order_exam(who.id, sim.data.rank_letter(1))
		if not ordered["ok"]:
			return
		run_id = int(ordered["run"]["id"])
	for _i: int in range(40):
		var moved := sim.test_move(run_id, "hold")
		if not moved["ok"] or moved.has("report"):
			return


## Something in store carried to the circle and looked at.
func _appraise(sim: Simulation) -> void:
	for row: Dictionary in sim.armoury_view():
		if not row["in_store"] or bool(row.get("appraised", false)):
			continue
		if str(row["room"]) != "magic_room" and not sim.move_item(int(row["uid"]), "magic_room")["ok"]:
			continue
		if sim.appraise(int(row["uid"]))["ok"]:
			return


## A runner after the first party that is late: whoever at home has been
## signed longest and will go.
func _send_runner(sim: Simulation) -> void:
	var hall: Array = (sim.view()["hall"] as Array).duplicate()
	hall.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["signed_day"]) < int(b["signed_day"]) or (int(a["signed_day"]) == int(b["signed_day"]) and str(a["id"]) < str(b["id"])))
	for row: Dictionary in sim.view()["tracking"]:
		if row["kind"] != "quest" or row["status"] == "Away" or row["searching"]:
			continue
		for person: Dictionary in hall:
			if person["available"] and sim.send_search(int(row["id"]), "news", [str(person["id"])])["ok"]:
				return


## Someone free sent to the yard for the day.
func _train(sim: Simulation) -> void:
	for row: Dictionary in sim.view()["hall"]:
		if not row["available"]:
			continue
		for option: Dictionary in sim.training_options(str(row["id"])):
			if sim.send_to_room(str(row["id"]), "yard", "train", str(option["focus"]))["ok"]:
				return


## With the rooms running themselves (K8), someone free sent to train the
## first skill whose room will have them.
func _train_skill(sim: Simulation) -> void:
	for row: Dictionary in sim.view()["hall"]:
		if row["available"] and _train_one(sim, str(row["id"])):
			return


func _train_one(sim: Simulation, adventurer_id: String) -> bool:
	for option: Dictionary in sim.train_options(adventurer_id):
		if sim.train(adventurer_id, str(option["skill"]))["ok"]:
			return true
	return false


func _treat(sim: Simulation, adventurer_id: String) -> void:
	var file := sim.adventurer_view(sim.find_adventurer(adventurer_id))
	for cond: Dictionary in file["conditions"]:
		for treatment: Variant in cond["treatments"]:
			if sim.treat(adventurer_id, int(cond["uid"]), str(treatment))["ok"]:
				return


func _refuse(sim: Simulation, adventurer_id: String) -> void:
	var key := Simulation.request_key(adventurer_id)
	for choice_id: String in _choices(sim, key):
		if choice_id.begins_with("refuse"):
			sim.choose(key, choice_id)
			return


## The two who fell out: the clerk listens at the tables, then asks one of
## them, and failing that the other, to patch it up.
func _settle_quarrel(sim: Simulation) -> void:
	for heard: Dictionary in sim.view()["overheard"]:
		sim.overhear(int(heard["day"]), int(heard["index"]))
	for side: String in ["quarrel_a", "quarrel_b"]:
		var person: Adventurer = sim.onboarding.role(side)
		if person == null or not sim.talk(person.id)["ok"]:
			continue
		if _ask(sim, Simulation.chat_key(person.id), "patch") and sim.onboarding.quarrel_settled():
			return


# --- The stamped work ------------------------------------------------------------------


## One piece of the work the desk has waiting, most pressing first. True if
## a stamp went on it. With the day in segments (K7) only a dispatch needs
## one left, and the free work goes on after the last.
func work(sim: Simulation) -> bool:
	if sim.calendar.slots_left <= 0 and not Segments.on(sim.tuning):
		return false
	var ob: Onboarding = sim.onboarding
	var before := ob.stamps
	for party: Dictionary in sim.view()["waiting_debrief"]:
		_debrief(sim, int(party["id"]), 1)
		if ob.stamps > before:
			return true
	for adventurer_id: String in sim.requests.duplicate():
		_answer(sim, adventurer_id)
		if ob.stamps > before:
			return true
	# A sealed slip left on the desk goes up on the board, which is free.
	for quest_id: String in sim.desk_slips.duplicate():
		sim.pin_quest(quest_id)
	if _send_any(sim) and ob.stamps > before:
		return true
	# Her own jobs before the filler the guard brings in.
	var waiting: Array = sim.intake.duplicate()
	waiting.sort_custom(func(a: String, b: String) -> bool:
		return not bool(ob.block_of(a).get("fallback", false)) and bool(ob.block_of(b).get("fallback", false)))
	for quest_id: String in waiting:
		_take_job(sim, quest_id, true)
		if ob.stamps > before:
			return true
	for adventurer_id: String in sim.applicants.duplicate():
		_sign(sim, adventurer_id)
		if ob.stamps > before:
			return true
	# A trade is free with the day in segments: one bill a visit is enough.
	if not Segments.on(sim.tuning) or sim.traders.any(func(trader: Market.Trader) -> bool:
			return trader.visiting and trader.bills == 0):
		_trade(sim)
	return ob.stamps > before


## Says yes to whoever is asking, and does what was promised: the order they
## asked for, or the job.
func _answer(sim: Simulation, adventurer_id: String) -> void:
	var key := Simulation.request_key(adventurer_id)
	match str(sim.request_kinds.get(adventurer_id, "")):
		"train":
			for option: Dictionary in sim.training_options(adventurer_id):
				if sim.send_to_room(adventurer_id, "yard", "train", str(option["focus"]))["ok"]:
					return
			# With the rooms running themselves there is no focus: a skill.
			if _train_one(sim, adventurer_id):
				return
		"unwell":
			if sim.assess(adventurer_id, "")["ok"]:
				return
	if not _open(sim, key):
		return
	var offered := _choices(sim, key)
	if offered.has("grant"):
		var result := sim.choose(key, "grant")
		if result.has("dispatch_quest"):
			sim.offer(str(result["dispatch_quest"]), [adventurer_id], [])
			sim.dispatch(str(result["dispatch_quest"]), [adventurer_id], [])
	elif not offered.is_empty():
		sim.choose(key, str(offered[0]))


func _open(sim: Simulation, key: String) -> bool:
	var talk := sim.conversation_view(key)
	return not talk.is_empty() and not talk["ended"]


func _choices(sim: Simulation, key: String) -> Array:
	var view := sim.conversation_view(key)
	if view.is_empty() or view["ended"]:
		return []
	return (view["choices"] as Array).map(func(choice: Dictionary) -> String: return str(choice["id"]))
