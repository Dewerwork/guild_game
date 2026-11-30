extends GutTest
## Farewell visits (REL-18): someone with a strong bond comes to say goodbye
## before leaving, and the clerk can see them off, ask them to stay, or
## promise something that fits.

const H := preload("res://tests/helpers.gd")


## a, whose loyalty has run out, and b. With a strong bond a comes to the
## desk the morning after the week's end instead of leaving.
func _sim(a_fields: Dictionary = {}, overrides: Dictionary = {}) -> Simulation:
	var a := {"name": "Linna Kesh", "loyalty": 10, "trust": 70, "liking": 50, "temperament": {"sociability": 20}}
	a.merge(a_fields, true)
	var all := {"loyalty.leave_at": 15}
	all.merge(overrides, true)
	return H.with_voice(H.quiet_sim({}, [
		H.adventurer("a", "Wizard", "D", a),
		H.adventurer("b", "Cleric", "D", {"name": "Corvin Ashby", "temperament": {"sociability": 20}}),
		H.adventurer("c", "Rogue", "D", {"name": "Hal Dray", "temperament": {"sociability": 20}}),
	], all))


func _events(sim: Simulation, type: String) -> Array:
	return sim.events.events.filter(func(e: Dictionary) -> bool: return e["type"] == type)


func _choice_ids(sim: Simulation, id: String) -> Array:
	return (sim.conversation_view(Simulation.request_key(id))["choices"] as Array).map(func(c: Dictionary) -> String: return str(c["id"]))


func _said(sim: Simulation, id: String) -> Array:
	return (sim.conversation_view(Simulation.request_key(id))["transcript"] as Array).map(func(l: Dictionary) -> String: return str(l["text"]))


func test_a_strong_bond_brings_them_to_the_desk_instead_of_a_silent_leaving() -> void:
	var sim := _sim()
	H.end_days(sim, 7)
	assert_true(sim.find_adventurer("a").on_roster, "not gone at the week's end")
	assert_eq(sim.view()["requests"].size(), 1)
	var request: Dictionary = sim.view()["requests"][0]
	assert_eq(request["id"], "a")
	assert_eq(request["kind"], "farewell")
	assert_eq(sim.calendar.day, 8)
	var said := _said(sim, "a")
	assert_true(str(said[0]).contains("done here") or str(said[0]).contains("leaving the guild"), str(said))
	assert_eq(_choice_ids(sim, "a"), ["let_go", "ask_stay", "promise"])
	var choices: Array = sim.conversation_view(Simulation.request_key("a"))["choices"]
	assert_eq(choices[2]["text"], "I'll have work for you before day 22. That's a promise.")

	var weak := _sim({"trust": 40, "liking": 40})
	H.end_days(weak, 7)
	assert_false(weak.find_adventurer("a").on_roster, "with a weak bond they just go")
	assert_eq(weak.view()["requests"].size(), 0)


func test_letting_them_go_well() -> void:
	var sim := _sim()
	H.end_days(sim, 7)
	var result := sim.choose(Simulation.request_key("a"), "let_go")
	assert_true(result["ok"])
	var a := sim.find_adventurer("a")
	assert_false(a.on_roster)
	assert_eq(a.place, Adventurer.Place.LEFT)
	assert_true(_said(sim, "a")[-1] == "Goodbye." , "their own goodbye line: %s" % str(_said(sim, "a")))
	var farewell := _events(sim, "farewell")
	assert_eq(farewell.size(), 1)
	assert_eq(farewell[0]["people"], {"a": "leaving", "clerk": "heard"})
	assert_eq(farewell[0]["facts"]["reason"], "loyalty")
	assert_false(farewell[0]["facts"]["stayed"])
	assert_eq(farewell[0]["facts"]["answer"], "let_go")
	assert_true(sim.knowledge.knows_event(int(farewell[0]["id"])))
	var departures := sim.take_notices().filter(func(n: Dictionary) -> bool: return n["type"] == "departure")
	assert_eq(departures.size(), 1)
	assert_eq(departures[0]["reason"], "loyalty")


func test_asking_them_to_stay_is_a_roll() -> void:
	var sure := _sim({}, {"farewell.appeal_percent": 100})
	H.end_days(sure, 7)
	sure.choose(Simulation.request_key("a"), "ask_stay")
	var a := sure.find_adventurer("a")
	assert_true(a.on_roster)
	assert_eq(a.loyalty, 30, "farewell.stay_loyalty")
	assert_true(str(_said(sure, "a")[-1]).contains("stay"), str(_said(sure, "a")))
	assert_true(_events(sure, "farewell")[0]["facts"]["stayed"])
	assert_eq(_events(sure, "farewell")[0]["facts"]["answer"], "ask_stay")
	H.end_days(sure, 7)
	assert_true(a.on_roster, "and not back next week")

	var hopeless := _sim({}, {"farewell.appeal_percent": 0})
	H.end_days(hopeless, 7)
	hopeless.choose(Simulation.request_key("a"), "ask_stay")
	assert_false(hopeless.find_adventurer("a").on_roster)
	assert_true(str(_said(hopeless, "a")[-1]).contains("No") or str(_said(hopeless, "a")[-1]).contains("kind of you"), str(_said(hopeless, "a")))


func test_a_promise_of_work_can_keep_them() -> void:
	var sure := _sim({}, {"farewell.promise_percent": 100})
	H.end_days(sure, 7)
	sure.choose(Simulation.request_key("a"), "promise")
	var a := sure.find_adventurer("a")
	assert_true(a.on_roster)
	assert_eq(a.promises.size(), 1)
	assert_eq(a.promises[0]["kind"], "work_soon")
	assert_eq(_events(sure, "farewell")[0]["facts"]["answer"], "promise")
	var hopeless := _sim({}, {"farewell.promise_percent": 0})
	H.end_days(hopeless, 7)
	hopeless.choose(Simulation.request_key("a"), "promise")
	assert_false(hopeless.find_adventurer("a").on_roster)
	assert_eq(hopeless.find_adventurer("a").promises, [], "no promise to someone who has gone")


func test_grief_brings_a_promise_of_rest() -> void:
	var sim := _sim({"loyalty": 80}, {"grief.leave_percent": 100, "farewell.promise_percent": 100})
	sim.relations.pair_of("a", "b")["romance"] = "couple"
	sim.find_adventurer("a").relations["b"]["liking"] = 60
	H.post(sim, "q1", "D", 2)
	H.force_margin(sim, "q1", ["b", "c"], 20)
	var party_id := int(sim.dispatch("q1", ["b", "c"])["party_id"])
	var party := sim.find_party(party_id)
	party.fates["b"] = Outcome.FATE_DEAD
	sim.find_adventurer("b").alive = false
	H.end_days_until(sim, party.return_day)
	sim.debrief(party_id)
	assert_true(Grief.is_grieving(sim.find_adventurer("a"), sim.calendar.day))
	H.end_days_until(sim, 8)
	var request: Dictionary = sim.view()["requests"][0]
	assert_eq(request["kind"], "farewell")
	assert_eq(request["about"], "Corvin Ashby")
	assert_true(str(_said(sim, "a")[0]).contains("Corvin Ashby"), str(_said(sim, "a")))
	assert_has(_choice_ids(sim, "a"), "promise")
	sim.choose(Simulation.request_key("a"), "promise")
	var a := sim.find_adventurer("a")
	assert_true(a.on_roster)
	assert_eq(a.promises[0]["kind"], "rest")
	assert_false(a.grieving_bereaved, "settled: they will not roll to leave again over this")
	assert_eq(_events(sim, "farewell")[0]["facts"]["reason"], "grief")


func test_following_someone_cannot_be_talked_round() -> void:
	var sim := _sim({"loyalty": 80})
	sim.relations.pair_of("a", "b")["romance"] = "married"
	sim.find_adventurer("b").loyalty = 10
	H.end_days(sim, 7)
	assert_false(sim.find_adventurer("b").on_roster, "b, with a weak bond, just goes")
	assert_true(sim.find_adventurer("a").on_roster, "a comes to say goodbye first")
	assert_eq(sim.view()["requests"][0]["kind"], "farewell")
	assert_eq(sim.view()["requests"][0]["about"], "Corvin Ashby")
	assert_eq(_choice_ids(sim, "a"), ["let_go"])
	sim.choose(Simulation.request_key("a"), "let_go")
	assert_false(sim.find_adventurer("a").on_roster)
	var departures := sim.take_notices().filter(func(n: Dictionary) -> bool: return n["type"] == "departure")
	assert_eq(departures.size(), 2)
	assert_eq(departures[1]["reason"], "follows")
	assert_eq(departures[1]["follows"], "Corvin Ashby")


func test_ignored_all_day_they_go_as_they_meant_to() -> void:
	var sim := _sim()
	H.end_days(sim, 7)
	assert_eq(sim.view()["requests"].size(), 1)
	sim.end_day()
	var a := sim.find_adventurer("a")
	assert_false(a.on_roster)
	assert_eq(_events(sim, "farewell")[0]["facts"]["answer"], "ignored")
	assert_eq(_events(sim, "asked_for_work").size(), 0, "not a request for work")


func test_retiring_brings_a_goodbye_that_can_only_be_heard() -> void:
	var sim := _sim({"loyalty": 80})
	sim.relations.pair_of("a", "b")["romance"] = "married"
	Romance.retire(sim, sim.find_adventurer("a"), sim.find_adventurer("b"))
	assert_true(sim.farewells_pending.has("a"))
	sim.end_day()
	assert_eq(sim.view()["requests"][0]["kind"], "farewell")
	assert_eq(_choice_ids(sim, "a"), ["let_go"])
	assert_true(str(_said(sim, "a")[0]).contains("hung up my kit") or str(_said(sim, "a")[0]).contains("off the roster"), str(_said(sim, "a")))
	sim.choose(Simulation.request_key("a"), "let_go")
	var a := sim.find_adventurer("a")
	assert_true(a.retired)
	assert_eq(a.place, Adventurer.Place.IN_TOWN, "still about the hall")
	assert_eq(_events(sim, "farewell")[0]["facts"]["reason"], "retired")


func test_a_farewell_replays_the_same() -> void:
	var first := _sim({}, {"farewell.appeal_percent": 50})
	H.end_days(first, 7)
	first.choose(Simulation.request_key("a"), "ask_stay")
	H.end_days(first, 2)
	var replay := Simulation.new(first.data, first.rng_seed)
	for action: Dictionary in first.action_log:
		replay.apply_action(action)
	assert_eq(JSON.stringify(replay.snapshot()), JSON.stringify(first.snapshot()))
