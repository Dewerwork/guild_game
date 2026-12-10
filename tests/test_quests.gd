extends GutTest
## The quest lifecycle: slips arriving, posting, rejecting, deadlines, and expiry.

const H := preload("res://tests/helpers.gd")


func test_one_or_two_slips_arrive_each_morning() -> void:
	var sim := Simulation.new(H.content_data(), 5)
	var arrived := sim.quests.size()
	assert_between(arrived, 1, 2, "day 1")
	for day: int in range(2, 15):
		sim.end_day()
		var new_arrivals := sim.quests.size() - arrived
		arrived = sim.quests.size()
		assert_between(new_arrivals, 1, 2, "day %d" % day)


func test_posting_costs_a_slot_and_rejecting_is_free() -> void:
	var data := H.custom_data([H.quest("q1"), H.quest("q2")], [], {"intake.min_slips_per_day": 2, "intake.max_slips_per_day": 2})
	var sim := Simulation.new(data, 1)
	assert_true(H.post(sim, "q1", "E")["ok"])
	assert_eq(sim.calendar.slots_left, 7)
	assert_eq(sim.view()["desk_slips"][0]["rating"], "E", "the slip shows the player's own rating")
	assert_true(sim.reject_quest("q2")["ok"])
	assert_eq(sim.calendar.slots_left, 7)
	assert_eq((sim.quests["q2"] as Quest).status, Quest.Status.REJECTED)
	assert_eq(sim.view()["desk"].size(), 0)


func test_a_rating_must_be_a_rank_letter() -> void:
	var sim := H.single_quest_sim({}, [])
	sim.see_client("q1")
	assert_false(sim.set_form("q1", "rating", "Z")["ok"])
	assert_false(sim.post_quest("q1")["ok"], "the form has no rank")
	assert_eq(sim.calendar.slots_left, 8)


func test_a_slip_left_in_the_tray_expires_on_its_deadline() -> void:
	var sim := H.single_quest_sim({"deadline_days": 2}, [])
	assert_eq((sim.quests["q1"] as Quest).deadline_day(), 3)
	H.end_days_until(sim, 3)
	assert_eq(sim.view()["desk"].size(), 1, "still there on its deadline day")
	sim.end_day()
	assert_eq(sim.view()["desk"].size(), 0, "gone the morning after")
	assert_eq((sim.quests["q1"] as Quest).status, Quest.Status.EXPIRED)
	assert_eq(sim.week_summary(1)["expired"], 1)


func test_a_posted_quest_expires_on_its_deadline() -> void:
	var sim := H.single_quest_sim({"deadline_days": 2}, [])
	H.post(sim, "q1", "D")
	H.end_days_until(sim, 4)
	assert_eq(sim.view()["board"].size(), 0)
	assert_eq((sim.quests["q1"] as Quest).status, Quest.Status.EXPIRED)


func test_a_success_arriving_on_its_deadline_day_still_pays() -> void:
	var sim := H.single_quest_sim({"deadline_days": 3}, [H.adventurer("a1", "Cleric", "D")])
	var party_id := H.post_and_dispatch(sim, ["a1"], 20)
	assert_eq(sim.find_party(party_id).return_day, 4)
	H.end_days_until(sim, 4)
	assert_eq(sim.debrief(party_id)["report"]["result"], "completed")


func test_a_failed_quest_returns_to_the_board_if_its_deadline_has_not_passed() -> void:
	var sim := H.single_quest_sim({"deadline_days": 20}, [H.adventurer("a1", "Cleric", "D")])
	var party_id := H.post_and_dispatch(sim, ["a1"], -10)
	H.end_days_until(sim, sim.find_party(party_id).return_day)
	assert_eq(sim.view()["board"].size(), 0, "not back before the debrief")
	sim.debrief(party_id)
	assert_eq(sim.view()["board"].size(), 1, "back on the board after the debrief")
	assert_eq(sim.view()["board"][0]["rating"], "D", "keeps the player's rating")
	assert_eq(sim.week_summary(1)["failed"], 1)


func test_a_failed_quest_past_its_deadline_does_not_return() -> void:
	var sim := H.single_quest_sim({"deadline_days": 3}, [H.adventurer("a1", "Cleric", "D")])
	var party_id := H.post_and_dispatch(sim, ["a1"], -10)
	H.end_days_until(sim, sim.find_party(party_id).return_day)
	assert_true(sim.calendar.day > 4, "returns after the deadline day")
	assert_eq(sim.debrief(party_id)["report"]["result"], "failed")
	assert_eq(sim.view()["board"].size(), 0)
	assert_eq((sim.quests["q1"] as Quest).status, Quest.Status.FAILED)


func test_a_debrief_reveals_the_true_rank_and_hidden_hazard() -> void:
	var sim := H.single_quest_sim(
		{"claimed_rank": "E", "true_rank": "D", "visible_tags": ["beasts"], "hidden_hazards": ["undead"], "deadline_days": 20},
		[H.adventurer("a1", "Fighter", "D")])
	var party_id := H.post_and_dispatch(sim, ["a1"], -10)
	H.end_days_until(sim, sim.find_party(party_id).return_day)
	var report: Dictionary = sim.debrief(party_id)["report"]
	assert_false(report.has("true_rank"), "the paperwork alone says nothing of the truth")
	assert_false(sim.view()["board"][0].has("true_rank"), "nor does the board, until they are asked")
	H.ask(sim, party_id, ["ask_rank", "ask_hazards"])
	var sheet: Dictionary = sim.conversation_view(Simulation.debrief_key(party_id))["sheet"]
	assert_eq(sheet["true_rank"], "D")
	assert_eq(PackedStringArray(sheet["hidden_hazards"]), PackedStringArray(["Undead"]))
	assert_string_contains(H.said(sim, party_id), "D-rank")
	assert_string_contains(H.said(sim, party_id), "the dead were walking")
	var slip: Dictionary = sim.view()["board"][0]
	assert_eq(slip["true_rank"], "D", "the board now knows")
	assert_eq(PackedStringArray(slip["hidden_hazards"]), PackedStringArray(["Undead"]))


func test_every_quest_file_has_where_why_and_when_and_all_are_valid() -> void:
	var data := GameData.load_default()
	assert_eq(data.quests.size(), 48)
	for quest: Dictionary in data.quests:
		for field: String in ["place", "cause", "season"]:
			assert_true(quest.has(field), "%s has %s" % [quest["id"], field])
		assert_false(quest.has("threat"), "%s has no threat: threats are plots now (NAM-3)" % quest["id"])
		assert_true(["desperate", "urgent", "ordinary", "brisk"].has(str(quest.get("patience", ""))),
			"%s names its client's patience (INT-8; PB85)" % quest["id"])
	assert_eq(Quest.validate(data), [] as Array[String])


func test_a_quests_place_season_and_cause_are_checked_and_threat_is_retired() -> void:
	var odd := H.quest("q9", {"client": {"name": "A client", "about": "from the mill"}, "place": "moon",
		"season": "monsoon", "cause": "drought", "threat": "the_waking", "colour": "red", "plot": "barrow_rising"})
	var problems := Quest.validate(H.custom_data([odd], []))
	assert_has(problems, "Quest q9 is set at moon, which is not a place.")
	assert_has(problems, "Quest q9 has season monsoon; a season is one of spring, summer, autumn, winter, or \"\" for any.")
	assert_has(problems, "Quest q9 names a cause, drought, but there are no causes yet: leave it \"\".")
	assert_has(problems, "Quest q9 has a threat field, which is retired; take it out. Quests made from plots are given their plot, beat and slip by the game.")
	assert_has(problems, "Quest q9 names a plot; plot, beat and slip are set by the game on quests made from plot slips, and never written in a quest file.")
	assert_has(problems, "Quest q9 has an unknown field, colour.")
	var calm := H.quest("q7", {"client": {"name": "A client", "about": "from the mill"}, "patience": "calm"})
	assert_has(Quest.validate(H.custom_data([calm], [])),
		"Quest q7: patience is \"calm\"; it is desperate, urgent, ordinary or brisk.", "a patience word is one of the four (INT-8)")
	var good := H.quest("q8", {"client": {"name": "A client", "about": "from the mill"}, "place": "thornwick",
		"season": "autumn", "cause": ""})
	assert_eq(Quest.validate(H.custom_data([good], [])), [] as Array[String])
