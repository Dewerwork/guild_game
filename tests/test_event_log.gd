extends GutTest
## The event log: each thing that happens is written once, as it really
## happened, with who was there and in what part, and never changed after.

const H := preload("res://tests/helpers.gd")
const RandomPlayer := preload("res://tools/random_player.gd")


func _of_type(sim: Simulation, type: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for event: Dictionary in sim.events.events:
		if event["type"] == type:
			out.append(event)
	return out


func _last(sim: Simulation, type: String) -> Dictionary:
	var found := _of_type(sim, type)
	return found[found.size() - 1] if not found.is_empty() else {}


func _remembers(adventurer: Adventurer, event: Dictionary) -> bool:
	return adventurer.memories.any(func(m: Dictionary) -> bool: return int(m["event"]) == int(event["id"]))


func test_signing_writes_signed_on_and_any_filing_away_from_the_claim() -> void:
	var sim := H.quiet_sim({}, [H.applicant("ap", "Fighter", "D", 1)])
	H.sign(sim, "ap", "Monk", "E")
	var signed := _last(sim, "signed_on")
	assert_eq_deep(signed["people"], {"ap": "signed", "clerk": "signed_them"})
	assert_eq(signed["size"], 2)
	assert_true(sim.knowledge.knows_event(int(signed["id"])))
	var filed := _of_type(sim, "filed")
	assert_eq(filed.size(), 2, "one for the class, one for the rank")
	assert_eq(filed[0]["facts"]["field"], "class")
	assert_eq(filed[0]["facts"]["direction"], "away")
	assert_eq(filed[0]["size"], 2, "filed away from their claimed class")
	assert_eq(filed[1]["facts"]["field"], "rank")
	assert_eq(filed[1]["facts"]["direction"], "below")
	assert_eq(filed[1]["size"], 1)
	assert_true(_remembers(sim.find_adventurer("ap"), signed))


func test_signing_as_claimed_writes_no_filing() -> void:
	var sim := H.quiet_sim({}, [H.applicant("ap", "Fighter", "D", 1)])
	H.sign(sim, "ap", "Fighter", "D")
	assert_eq(_of_type(sim, "filed").size(), 0)


func test_turning_away_and_walking_out_are_written() -> void:
	var sim := H.quiet_sim({}, [H.applicant("ap", "Fighter", "D", 1), H.applicant("tired", "Rogue", "E", 1)],
		{"sign_up.overnight_patience_loss": 100})
	sim.turn_away_applicant("ap")
	var away := _last(sim, "turned_away")
	assert_eq_deep(away["people"], {"ap": "turned_away", "clerk": "turned_them_away"})
	sim.end_day()
	var walked := _last(sim, "turned_away")
	assert_eq_deep(walked["people"], {"tired": "walked_out"})
	assert_eq(walked["facts"]["how"], "tired_of_waiting")


func test_changing_the_file_writes_filed_every_time() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D")])
	# The starting roster is certified (D7), and a certified rank is not re-rated (D6).
	sim.find_adventurer("a1").certified_rank = 0
	sim.set_file("a1", "rank", "E")
	sim.set_file("a1", "class", "Monk")
	sim.set_file("a1", "class", "Fighter")
	var filed := _of_type(sim, "filed")
	assert_eq(filed.size(), 3)
	assert_eq(filed[0]["facts"]["direction"], "below")
	assert_eq(filed[1]["facts"]["direction"], "away")
	assert_eq(filed[2]["facts"]["direction"], "back")
	sim.set_file("a1", "class", "Fighter")
	assert_eq(_of_type(sim, "filed").size(), 3, "no change, nothing written")


func test_dispatch_writes_sent_out_and_the_party_remembers_setting_out() -> void:
	var sim := H.quiet_sim({"visible_tags": ["undead"]}, [
		H.adventurer("a1", "Cleric", "D", {"dreads": ["undead"]}), H.adventurer("a2", "Fighter", "D")])
	H.post(sim, "q1", "D", 2)
	H.force_margin(sim, "q1", ["a1", "a2"], 20)
	H.send(sim, "q1", ["a1", "a2"])
	var sent := _last(sim, "sent_out")
	assert_eq_deep(sent["people"], {"a1": "member", "a2": "member", "clerk": "sent_them"})
	assert_eq_deep(sent["facts"]["dread_for"], ["a1"])
	assert_eq_deep(sent["facts"]["tags"], ["undead"])
	assert_eq(sent["quest"], "q1")
	assert_true(_remembers(sim.find_adventurer("a1"), sent), "formed at the desk, before they left")


func test_a_debrief_writes_the_return_and_each_injury() -> void:
	var sim := H.quiet_sim({"true_rank": "C"}, [H.adventurer("a1", "Cleric", "D"), H.adventurer("a2", "Fighter", "D")])
	H.post(sim, "q1", "D", 2)
	H.force_margin(sim, "q1", ["a1", "a2"], 5)
	var party_id := int(H.send(sim, "q1", ["a1", "a2"])["party_id"])
	var party := sim.find_party(party_id)
	H.end_days_until(sim, party.return_day)
	sim.debrief(party_id)
	var back := _last(sim, "quest_returned")
	assert_eq_deep(back["people"], {"a1": "member", "a2": "member", "clerk": "debriefed"})
	assert_eq(back["facts"]["tier"], "costly_success")
	assert_eq(back["facts"]["posted_rank"], "D")
	assert_eq(back["facts"]["true_rank"], "C")
	assert_true(back["facts"]["completed"])
	assert_gt(int(back["facts"]["share"]), 0)
	assert_eq(back["size"], 3, "a costly success is size 3")
	var hurt := _last(sim, "hurt")
	var hurt_id := ""
	for id: Variant in hurt["people"]:
		if hurt["people"][id] == "hurt":
			hurt_id = str(id)
	assert_true(party.fates[hurt_id] == Outcome.FATE_HURT)
	assert_eq(hurt["facts"]["condition"], "Hurt")
	assert_eq(hurt["people"].size(), 2, "the one hurt, and the other who saw it")
	assert_true(sim.knowledge.knows_event(int(hurt["id"])))


func test_a_death_is_seen_by_the_party_and_heard_of_by_the_hall() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D"), H.adventurer("a2", "Fighter", "D"),
		H.adventurer("home", "Rogue", "D")])
	H.post(sim, "q1", "D", 2)
	H.force_margin(sim, "q1", ["a1", "a2"], 20)
	var party_id := int(H.send(sim, "q1", ["a1", "a2"])["party_id"])
	var party := sim.find_party(party_id)
	party.fates["a1"] = Outcome.FATE_DEAD
	sim.find_adventurer("a1").alive = false
	H.end_days_until(sim, party.return_day)
	sim.debrief(party_id)
	var died := _last(sim, "died")
	assert_eq_deep(died["people"], {"a1": "died", "a2": "saw", "home": "in_hall"})
	assert_eq(died["size"], 5)
	assert_true(_remembers(sim.find_adventurer("a2"), died))
	assert_true(_remembers(sim.find_adventurer("home"), died))
	assert_false(_remembers(sim.find_adventurer("a1"), died), "the dead form no memory")
	assert_false(_last(sim, "quest_returned")["people"].has("a1"), "only survivors come back")


func test_a_dread_met_as_a_hidden_hazard_is_not_known_to_the_clerk() -> void:
	var sim := H.quiet_sim({"visible_tags": ["wilderness"], "hidden_hazards": ["undead"]}, [
		H.adventurer("a1", "Cleric", "D", {"dreads": ["undead"]})])
	var party_id := H.post_and_dispatch(sim, ["a1"], 20)
	H.end_days_until(sim, sim.find_party(party_id).return_day)
	sim.debrief(party_id)
	var faced := _last(sim, "found_dread")
	assert_eq_deep(faced["people"], {"a1": "faced"})
	assert_eq(faced["facts"]["tag"], "undead")
	assert_false(sim.knowledge.knows_event(int(faced["id"])))


func test_pressing_on_and_a_talent_taking_the_blow_are_written() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D"), H.adventurer("a2", "Cleric", "D")])
	H.post(sim, "q1", "D", 2)
	H.force_margin(sim, "q1", ["a1", "a2"], 20)
	var party_id := int(H.send(sim, "q1", ["a1", "a2"])["party_id"])
	var party := sim.find_party(party_id)
	party.pressed_on_by = "a1"
	party.spared.append({"holder": "a1", "spared": "a2", "life": true})
	H.end_days_until(sim, party.return_day)
	sim.debrief(party_id)
	assert_eq_deep(_last(sim, "pressed_on")["people"], {"a1": "pressed_on", "a2": "member"})
	var blow := _last(sim, "took_the_blow")
	assert_eq_deep(blow["people"], {"a1": "shielded", "a2": "spared"})
	assert_eq(blow["size"], 4, "a life saved")
	assert_false(sim.knowledge.knows_event(int(blow["id"])), "the report never says so")


func test_hurts_and_deaths_blame_whoever_pressed_on_when_it_went_badly() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D"), H.adventurer("a2", "Cleric", "D"),
		H.adventurer("a3", "Rogue", "D")])
	H.post(sim, "q1", "D", 2)
	H.force_margin(sim, "q1", ["a1", "a2", "a3"], 20)
	var party_id := int(H.send(sim, "q1", ["a1", "a2", "a3"])["party_id"])
	var party := sim.find_party(party_id)
	party.pressed_on_by = "a1"
	party.fates["a2"] = Outcome.FATE_HURT
	party.fates["a3"] = Outcome.FATE_DEAD
	sim.find_adventurer("a3").alive = false
	H.end_days_until(sim, party.return_day)
	sim.debrief(party_id)
	assert_eq(_last(sim, "pressed_on")["facts"]["went_badly"], true)
	assert_eq(_last(sim, "hurt")["facts"]["blame"], "a1")
	assert_eq(_last(sim, "died")["facts"]["blame"], "a1")


func test_nobody_is_blamed_when_nobody_pressed_on_or_it_went_well() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D"), H.adventurer("a2", "Cleric", "D")])
	H.post(sim, "q1", "D", 2)
	H.force_margin(sim, "q1", ["a1", "a2"], 20)
	var party_id := int(H.send(sim, "q1", ["a1", "a2"])["party_id"])
	var party := sim.find_party(party_id)
	party.fates["a2"] = Outcome.FATE_HURT
	H.end_days_until(sim, party.return_day)
	sim.debrief(party_id)
	assert_false((_last(sim, "hurt")["facts"] as Dictionary).has("blame"), "nobody pressed on")


func test_shield_wall_records_whom_it_spared() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D", {"talents": ["shield_wall"]}),
		H.adventurer("a2", "Cleric", "D")])
	var quest: Quest = sim.quests["q1"]
	var party := Party.new()
	party.member_ids.assign(["a1", "a2"])
	party.talents = Talents.combine([sim.find_adventurer("a1"), sim.find_adventurer("a2")], sim.data)
	party.tier = {"harm": "one_hurt", "returns": true}
	party.fates = {"a1": Outcome.FATE_NONE, "a2": Outcome.FATE_HURT}
	Resolver.apply_harm_talents(party.fates, party.spared, party.member_ids, party.talents, party.tier, quest)
	assert_eq(party.fates["a1"], Outcome.FATE_HURT)
	assert_eq_deep(party.spared, [{"holder": "a1", "spared": "a2", "life": false}])


func test_a_request_left_unanswered_is_written_as_ignored() -> void:
	var sim := H.single_quest_sim({}, [H.adventurer("a1", "Fighter", "D", {"temperament": {"ambition": 50}})],
		{"trade.visit_chance_percent": 0, "work_requests.chance_percent": 100})
	assert_true(sim.requests.has("a1"))
	sim.end_day()
	var asked := _last(sim, "asked_for_work")
	assert_eq_deep(asked["people"], {"a1": "asked", "clerk": "answered"})
	assert_eq(asked["facts"]["answer"], "ignored")
	assert_eq(asked["size"], 2)


func test_marking_a_party_and_its_walking_back_in_are_written_and_remembered_on_return() -> void:
	var sim := H.quiet_sim({"distance_days": 3}, [H.adventurer("a1", "Fighter", "D"), H.adventurer("home", "Cleric", "D")])
	var party_id := H.post_and_dispatch(sim, ["a1"], 20)
	var party := sim.find_party(party_id)
	party.return_day = 20
	H.end_days_until(sim, party.expected_return_day + 1)
	assert_true(sim.mark_missing(party_id)["ok"])
	assert_true(sim.mark_dead(party_id)["ok"])
	var marked := _last(sim, "marked_dead")
	assert_eq_deep(marked["people"], {"a1": "marked_dead", "clerk": "marked_them", "home": "in_hall"})
	var a1 := sim.find_adventurer("a1")
	assert_eq(a1.pending_memories.size(), 2, "missing and marked dead, waiting until they are back")
	assert_false(_remembers(a1, marked))
	assert_true(_remembers(sim.find_adventurer("home"), marked))
	H.end_days_until(sim, 20)
	assert_true(_remembers(a1, marked), "formed on the day they walked in")
	assert_eq(a1.pending_memories.size(), 0)
	var back := _last(sim, "came_back")
	assert_eq_deep(back["people"], {"a1": "came_back", "clerk": "took_them_back", "home": "in_hall"})
	assert_eq(back["size"], 5)


func test_an_exam_and_leaving_the_guild_are_written() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D", {"loyalty": 5}), H.adventurer("a2", "Cleric", "D")],
		{"loyalty.leave_at": 10})
	var run_id := int(sim.order_exam("a2", "D")["run"]["id"])
	while sim.find_run(run_id).is_open():
		sim.test_move(run_id, "hold")
	assert_eq_deep(_last(sim, "sat_exam")["people"], {"a2": "sat", "clerk": "ordered_exam"})
	H.end_days(sim, 7)
	var left := _last(sim, "left_guild")
	assert_eq_deep(left["people"], {"a1": "left", "a2": "in_hall"})
	assert_eq(left["facts"]["reason"], "loyalty")


func test_a_story_beat_is_written_as_a_scene() -> void:
	var beat := {"id": "news", "title": "News from home", "when": {"days_signed_at_least": 1},
		"opening": [{"speaker": "self", "text": "A letter."}]}
	var sim := H.single_quest_sim({}, [H.adventurer("a1", "Fighter", "D", {"arc": [beat]})], {"stories.max_per_day": 2})
	H.end_days(sim, 2)
	var scene := _last(sim, "story_scene")
	assert_eq_deep(scene["people"], {"a1": "told", "clerk": "heard"})
	assert_eq(scene["facts"]["beat"], "news")


func test_events_are_never_changed_after_they_are_written() -> void:
	var sim := Simulation.new(H.content_data(), 5)
	var player := RandomPlayer.new(5)
	for i: int in range(14):
		player.play_day(sim)
	var early: Array = sim.events.snapshot()["events"]
	assert_gt(early.size(), 20, "plenty happened")
	while not sim.campaign_over:
		player.play_day(sim)
	assert_gt(sim.events.events.size(), early.size())
	assert_eq_deep((sim.events.snapshot()["events"] as Array).slice(0, early.size()), early)


func test_every_event_written_in_a_campaign_is_a_known_type_with_known_parts() -> void:
	var sim := Simulation.new(H.content_data(), 8)
	RandomPlayer.new(8).play_campaign(sim)
	var seen := {}
	for event: Dictionary in sim.events.events:
		var type := str(event["type"])
		seen[type] = true
		assert_true(EventLog.TYPES.has(type), "known type %s" % type)
		for id: Variant in event["people"]:
			assert_has(EventLog.TYPES[type], event["people"][id], "%s: %s's part" % [type, id])
	for type: String in ["signed_on", "sent_out", "quest_returned", "hurt"]:
		assert_true(seen.has(type), "a campaign writes %s" % type)
