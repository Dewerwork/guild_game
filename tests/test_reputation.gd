extends GutTest
## The clerk's reputation (design 3, build brief section 8): each person's
## view of the clerk, what learning of the clerk's doings moves, and the words
## that show it.

const H := preload("res://tests/helpers.gd")
const C := preload("res://tests/test_conditions.gd")
const Golden := preload("res://tools/golden.gd")
const ON := {"gossip.enabled": true}


func _sim(overrides: Dictionary = {}) -> Simulation:
	var all := ON.duplicate()
	all.merge(overrides, true)
	var people: Array = []
	for i: int in range(1, 7):
		people.append(H.adventurer("a%d" % i, ["Fighter", "Cleric", "Rogue", "Monk", "Ranger", "Wizard"][i - 1], "D"))
	return H.quiet_sim({}, people, all)


## The clerk broke (or kept) a promise to this person.
func _promise(sim: Simulation, person_id: String, kept: bool = false) -> Dictionary:
	return sim.events.find(sim._write_event("promise_kept" if kept else "promise_broken", 2,
		{person_id: "promised", EventLog.CLERK: "promised_them"}, {"words": "to see to it"}))


## The listener is told of it by the teller, as at a table.
func _hear(sim: Simulation, teller: String, listener: String, event: Dictionary) -> void:
	sim.beliefs.tell(teller, listener, event, sim.calendar.day, {}, {})
	Gossip._take_in(sim, sim.find_adventurer(listener), event, {})


func _view(sim: Simulation, person_id: String) -> int:
	return Reputation.of(sim, sim.find_adventurer(person_id))


func _spirits(sim: Simulation, person_id: String) -> Array:
	var person := sim.find_adventurer(person_id)
	return [person.trust, person.loyalty]


## How far their trust and loyalty have moved since `before` (_spirits).
func _moved(sim: Simulation, person_id: String, before: Array) -> Array:
	var now := _spirits(sim, person_id)
	return [int(now[0]) - int(before[0]), int(now[1]) - int(before[1])]


## A chat with this person, open, and its context.
func _chat(sim: Simulation, person_id: String) -> HallTalk:
	sim.find_adventurer(person_id).patience_left = 50
	sim.talk(person_id)
	return HallTalk.new(sim, sim.find_adventurer(person_id), sim.conversations["adventurer:" + person_id])


func _said(sim: Simulation, person_id: String) -> String:
	return Debrief.minutes(sim.conversation_view("adventurer:" + person_id).get("transcript", []))


# --- The view --------------------------------------------------------------------


func test_whom_it_happened_to_counts_it_as_their_own_and_it_fades() -> void:
	var sim := _sim()
	var before := _spirits(sim, "a1")
	_promise(sim, "a1")
	assert_eq(_view(sim, "a1"), -8, "a broken promise, their own")
	assert_eq(_spirits(sim, "a1"), before, "the promise's own reactions move them; the view moves nothing")
	assert_eq(_view(sim, "a2"), 0, "nobody else knows of it")
	H.end_days(sim, 30)
	var faded := _view(sim, "a1")
	assert_true(faded < 0 and faded > -8, "a month on it counts for less (%d)" % faded)


func test_the_view_is_capped() -> void:
	var sim := _sim()
	for i: int in range(8):
		_promise(sim, "a1")
	assert_eq(_view(sim, "a1"), -sim.tuning.get_int("reputation.cap"))


func test_learning_of_it_moves_trust_and_loyalty_once() -> void:
	var sim := _sim()
	var event := _promise(sim, "a1")
	var before := _spirits(sim, "a2")
	_hear(sim, "a1", "a2", event)
	assert_eq(_moved(sim, "a2", before), [-3, -2], "trust by the others value, loyalty by half of it, rounded")
	assert_eq(_view(sim, "a2"), -3)
	_hear(sim, "a3", "a2", event)
	assert_eq(_moved(sim, "a2", before), [-3, -2], "once per person and event")
	assert_eq(_view(sim, "a2"), -3, "hearing it twice is not two broken promises")


## With reputation.heard_by_closeness, news of someone they hardly know
## counts in their views by the share closeness left of it (Memory,
## "counts_percent"): a stranger's at half, a friend's in full. The town's
## view of the guild (Repute) reads it the same way. What learning of it
## moves in trust and loyalty is as before.
func test_a_strangers_news_counts_half_in_the_view() -> void:
	for on: bool in [false, true]:
		var sim := _sim({"reputation.heard_by_closeness": on})
		var a2 := sim.find_adventurer("a2")
		var a3 := sim.find_adventurer("a3")
		a2.relations["a1"]["liking"] = 0
		a3.relations["a1"]["liking"] = 4 * sim.tuning.get_int("relations.liking_per_chemistry")
		var event := _promise(sim, "a1")
		var before := _spirits(sim, "a2")
		_hear(sim, "a4", "a2", event)
		_hear(sim, "a4", "a3", event)
		var heard: Dictionary = a2.memories[a2.memories.size() - 1]
		assert_eq(int(heard.get("counts_percent", 100)), 50 if on else 100, "closeness halves a stranger's news")
		assert_eq(_view(sim, "a2"), -2 if on else -3, "half of a broken promise's -3, rounded away from nought")
		assert_false((a3.memories[a3.memories.size() - 1] as Dictionary).has("counts_percent"), "a friend's is not cut")
		assert_eq(_view(sim, "a3"), -3)
		assert_eq(_moved(sim, "a2", before), [-3, -2], "trust and loyalty move as before")
	var townsperson := Townsperson.new()
	townsperson.memories.append({"event": 1, "strength": 40, "floor": 0, "half_life": 10, "learned": 0})
	townsperson.memories.append({"event": 2, "strength": 20, "floor": 0, "half_life": 10, "learned": 0, "counts_percent": 50})
	townsperson.guild_memories.append({"at": 0, "amount": -4})
	townsperson.guild_memories.append({"at": 1, "amount": -4})
	assert_eq(Repute.worked_out(townsperson, 0, 50), -6, "the town's view of the guild reads it the same way")


func test_nothing_moves_with_gossip_off() -> void:
	var sim := _sim({"gossip.enabled": false})
	var event := _promise(sim, "a1")
	var before := _spirits(sim, "a2")
	_hear(sim, "a1", "a2", event)
	assert_eq(_moved(sim, "a2", before), [0, 0])


func test_a_false_rumour_moves_the_view_and_correcting_it_moves_it_back() -> void:
	var sim := _sim()
	var lie := sim.beliefs.add_unreal(sim.calendar.day, "promise_broken", {"a1": "promised", EventLog.CLERK: "promised_them"},
		{"words": "to see to it"}, 0, 3)
	var talk := _chat(sim, "a2")
	var before := _spirits(sim, "a2")
	_hear(sim, "a3", "a2", lie)
	assert_eq(_view(sim, "a2"), -3, "counted as believed")
	assert_eq(_moved(sim, "a2", before), [-3, -2])
	var result := Quash.correct(talk, int(lie["id"]), "warm")
	assert_true(result["worked"])
	assert_eq(_view(sim, "a2"), 0, "set right, it counts for nothing")
	assert_eq(_moved(sim, "a2", before), [0, 0], "and what it moved is taken back")


func test_disbelieving_news_takes_back_what_it_moved_in_feelings() -> void:
	var sim := _sim({"gossip.feelings_percent": 100})
	var listener := sim.find_adventurer("a2")
	listener.temperament_overrides["empathy"] = 80
	var liking := int(listener.relations["a1"]["liking"])
	var event := sim.events.find(sim._write_event("hurt", 2, {"a1": "hurt"}, {"condition": "Hurt"}))
	_hear(sim, "a3", "a2", event)
	assert_eq(int(listener.relations["a1"]["liking"]), liking + 2, "felt for whoever was hurt")
	Quash.disbelieve(sim, listener, int(event["id"]))
	assert_eq(int(listener.relations["a1"]["liking"]), liking, "no longer believed, no longer felt")


func test_a_staff_members_view_is_how_far_their_trust_has_moved() -> void:
	var sim := _sim()
	var member: Staff = sim.staff.values()[0]
	assert_eq(Reputation.of(sim, member), 0)
	member.trust += 7
	assert_eq(Reputation.of(sim, member), 7)


func test_the_average_is_over_the_roster_and_the_staff() -> void:
	var sim := _sim()
	_promise(sim, "a1")
	var count := 6 + sim.staff.size()
	assert_almost_eq(Reputation.average(sim), -8.0 / float(count), 0.001)


# --- What the clerk did ---------------------------------------------------------


func test_sitting_with_someone_in_a_bed_counts_and_is_seen() -> void:
	var sim := _sim()
	C.give(sim, "a1", "battle_shock")
	sim._admit(sim.find_adventurer("a1"), "desk")
	sim._admit(sim.find_adventurer("a2"), "desk")
	var before := _spirits(sim, "a2")
	assert_true(sim.sit_with("a1")["ok"])
	var sat := sim.events.of_type("sat_with")
	assert_eq(sat.size(), 1)
	assert_eq(sat[0]["people"], {"a1": "kept_company", EventLog.CLERK: "sat_with_them"})
	assert_eq(sat[0]["witnesses"], ["a2"])
	assert_eq(_view(sim, "a1"), 3)
	assert_eq(_view(sim, "a2"), 1)
	assert_eq(_moved(sim, "a2", before), [1, 1], "seeing it is learning of it")


func test_sitting_with_someone_out_of_bed_is_no_event() -> void:
	var sim := _sim()
	C.give(sim, "a1", "battle_shock")
	assert_true(sim.sit_with("a1")["ok"])
	assert_eq(sim.events.of_type("sat_with").size(), 0)


func test_a_job_gone_badly_on_the_clerks_signature_is_written_for_each_signed_fit() -> void:
	var sim := _sim()
	var party := Party.new()
	party.quest_id = "q1"
	party.member_ids.assign(["a1", "a2", "a3"])
	party.overruled_ids.assign(["a1"])
	Overrules.settle(sim, party, {"result": "failed"})
	var written := sim.events.of_type("overrule_went_badly")
	assert_eq(written.size(), 1)
	assert_eq(written[0]["people"], {"a1": "signed_fit", EventLog.CLERK: "signed_them_fit"})
	assert_eq(written[0]["witnesses"], ["a2", "a3"])
	assert_eq(_view(sim, "a1"), -6)
	assert_eq(_view(sim, "a2"), -2)


func test_a_job_that_cost_a_life_is_marked_on_its_return() -> void:
	var sim := _sim()
	var quest := Quest.new()
	quest.true_rank = 3
	quest.player_rating = 3
	var party := Party.new()
	party.member_ids.assign(["a1", "a2"])
	party.fates = {"a1": Outcome.FATE_NONE, "a2": Outcome.FATE_NONE}
	assert_eq(TripEvents._losses(party, quest), "none")
	party.fates["a2"] = Outcome.FATE_DEAD
	assert_eq(TripEvents._losses(party, quest), "deaths")
	quest.player_rating = 2
	assert_eq(TripEvents._losses(party, quest), "deaths_underrated", "posted below its true rank")
	quest.player_rating = 0
	assert_eq(TripEvents._losses(party, quest), "deaths", "never rated is not rated low")


# --- Words ------------------------------------------------------------------------


func test_the_greeting_follows_the_view() -> void:
	var warm := _sim()
	for i: int in range(3):
		_promise(warm, "a1", true)
	assert_eq(Reputation.band(warm, warm.find_adventurer("a1")), "warm")
	var said := str(_chat(warm, "a1").bank_line("greeting").get("text", ""))
	assert_true(["Clerk! Good to see you.", "There you are. Morning, clerk.", "Ah, clerk. Just the person."].any(
		func(text: String) -> bool: return said.contains(text)), said)
	var cold := _sim()
	_promise(cold, "a1")
	_promise(cold, "a1")
	assert_eq(Reputation.band(cold, cold.find_adventurer("a1")), "cold")
	said = str(_chat(cold, "a1").bank_line("greeting").get("text", ""))
	assert_true(["Oh. It's you.", "What is it, clerk?", "Make it quick."].any(
		func(text: String) -> bool: return said.contains(text)), said)


func test_the_cold_will_not_say_what_the_talk_is() -> void:
	var sim := _sim()
	_promise(sim, "a1")
	_promise(sim, "a1")
	_chat(sim, "a1")
	assert_true(sim.ask("adventurer:a1", "talk", "warm")["ok"])
	var said := _said(sim, "a1")
	assert_true(["Nothing I'd tell the desk.", "You'll hear it soon enough. Not from me.", "Ask someone who trusts you."].any(
		func(text: String) -> bool: return said.contains(text)), said)


func test_news_of_the_clerk_is_said_to_its_face_by_the_trusting_or_the_undisciplined() -> void:
	var sim := _sim()
	var event := _promise(sim, "a1")
	_hear(sim, "a1", "a2", event)
	var teller := sim.find_adventurer("a2")
	var told := func() -> bool:
		return Gossip.tellable(sim, teller, null, 50.0).any(
			func(entry: Dictionary) -> bool: return int(entry["memory"]["event"]) == int(event["id"]))
	assert_false(told.call(), "kept from the clerk")
	teller.trust = sim.tuning.get_int("reputation.say_trust_at")
	assert_true(told.call(), "trusting enough to say it")
	teller.trust = 40
	teller.temperament_overrides["discipline"] = sim.tuning.get_int("temperament.undisciplined_at") - 1
	assert_true(told.call(), "or not one to hold their tongue")


# --- Kept and worked out again ----------------------------------------------------


func test_the_kept_view_is_what_the_journal_and_beliefs_give() -> void:
	var campaign: Dictionary = Golden.CAMPAIGNS[0]
	var actions: Array = Golden.play(campaign).action_log.duplicate(true)
	var sim := Simulation.new(Golden.data_for(campaign), int(campaign["sim_seed"]))
	var checked := 0
	var counted := 0
	for action: Dictionary in actions:
		sim.apply_action(action)
		if str(action["action"]) != "end_day" or sim.calendar.day % 10 != 0:
			continue
		for person: Person in People.everyone(sim):
			assert_eq(person.clerk_memories, Reputation.clerk_memories_of(sim, person), "%s on day %d" % [person.id, sim.calendar.day])
			var view := Reputation.of(sim, person)
			if person is Adventurer:
				assert_eq(view, Reputation.worked_out(person, sim.calendar.day, sim.tuning.get_int("reputation.cap")))
			if view != 0:
				counted += 1
			checked += 1
	assert_gt(checked, 0)
	assert_gt(counted, 0, "someone holds a view of the clerk, so this guards something")
	var loaded := Simulation.from_save(sim.data, sim.snapshot())
	for i: int in range(sim.adventurers.size()):
		assert_eq(loaded.adventurers[i].clerk_memories, sim.adventurers[i].clerk_memories, "built again after a load")
		assert_eq(Reputation.of(loaded, loaded.adventurers[i]), Reputation.of(sim, sim.adventurers[i]))
