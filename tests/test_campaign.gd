extends GutTest
## The campaign: months roll over until the last one ends.

const H := preload("res://tests/helpers.gd")


func _campaign(months: int, quest_list: Array = [], adventurer_list: Array = [], overrides: Dictionary = {}) -> Simulation:
	var all := {"calendar.months_in_campaign": months}
	all.merge(overrides, true)
	if quest_list.is_empty():
		quest_list = [H.quest("q1"), H.quest("q2")]
	if adventurer_list.is_empty():
		adventurer_list = [H.adventurer("a1", "Cleric", "D", {"hints": ["One.", "Two."]})]
	return Simulation.new(H.custom_data(quest_list, adventurer_list, all), 1)


func test_the_calendar_counts_months_weeks_and_days() -> void:
	var calendar := Calendar.new(H.brief_tuning({"calendar.months_in_campaign": 3}))
	calendar.day = 29
	assert_eq(calendar.month(), 2)
	assert_eq(calendar.day_of_month(), 1)
	assert_eq(calendar.week(), 5)
	assert_eq(calendar.week_of_month(), 1)
	assert_eq(calendar.day_of_week(), 1)
	assert_eq(calendar.month_of_week(5), 2)
	calendar.day = 56
	assert_true(calendar.is_month_end())
	assert_true(calendar.is_week_end())
	assert_false(calendar.is_campaign_end())
	calendar.day = 84
	assert_true(calendar.is_campaign_end())


func test_a_campaign_with_no_end_never_ends() -> void:
	var calendar := Calendar.new(H.brief_tuning({"calendar.months_in_campaign": 0}))
	calendar.day = 28 * 50
	assert_false(calendar.is_campaign_end())


func test_months_roll_over_with_a_summary_each_and_one_for_the_campaign() -> void:
	var sim := _campaign(2)
	var types: Array[String] = []
	while not sim.campaign_over:
		sim.end_day()
		for notice: Dictionary in sim.take_notices():
			types.append(str(notice["type"]))
			if notice["type"] == "month_summary":
				assert_eq((notice["summary"]["weeks"] as Array).size(), 4, "four weeks in each month's summary")
	assert_eq(sim.calendar.day, 56)
	assert_eq(types.count("week_summary"), 8)
	assert_eq(types.count("month_summary"), 2)
	assert_eq(types[-1], "campaign_summary")
	var campaign := sim.campaign_summary()
	assert_eq((campaign["months"] as Array).size(), 2)
	assert_eq(campaign["weeks"], 8)


func test_week_summaries_say_which_month_they_belong_to() -> void:
	var sim := _campaign(2)
	H.end_days(sim, 35)
	var week := sim.week_summary(5)
	assert_eq(week["month"], 2)
	assert_eq(week["week_of_month"], 1)


func test_a_quest_can_come_in_again_the_next_month_under_a_new_id() -> void:
	var sim := _campaign(2, [H.quest("q1")], [], {"intake.min_slips_per_day": 1, "intake.max_slips_per_day": 1})
	assert_true(sim.intake.has("q1"), "q1 arrives on day 1")
	sim.reject_quest("q1")
	H.end_days(sim, 27)
	assert_true(sim.intake.is_empty(), "only once in month 1")
	sim.end_day()
	assert_eq(sim.calendar.month(), 2)
	assert_true(sim.intake.has("q1-m2"), "back again in month 2")
	var quest: Quest = sim.quests["q1-m2"]
	assert_eq(quest.def_id, "q1")
	assert_eq((sim.quests["q1"] as Quest).status, Quest.Status.REJECTED, "the first run is kept")
	assert_has(sim.day_log, "Month 2 begins.")


func test_a_quest_still_in_play_is_not_dealt_again() -> void:
	var sim := _campaign(2, [H.quest("q1", {"deadline_days": null})], [], {"intake.min_slips_per_day": 1, "intake.max_slips_per_day": 1})
	H.post(sim, "q1", "D")
	H.end_days(sim, 28)
	assert_eq(sim.calendar.month(), 2)
	assert_false(sim.quests.has("q1-m2"), "still on the board, so it does not come in twice")
	assert_true(sim.board.has("q1"))


func test_stories_can_be_told_again_each_month() -> void:
	var sim := _campaign(2)
	var adventurer := sim.find_adventurer("a1")
	adventurer.heard_hints.assign([0, 1])
	H.end_days(sim, 27)
	assert_eq(adventurer.heard_hints.size(), 2)
	sim.end_day()
	assert_true(adventurer.heard_hints.is_empty())


func test_each_month_rates_only_the_quests_debriefed_in_it() -> void:
	var sim := _campaign(2, [H.quest("q1"), H.quest("q2")], [H.adventurer("a1", "Cleric", "D")])
	H.post(sim, "q1", "D")
	H.force_margin(sim, "q1", ["a1"], 20)
	var party_id := int(sim.dispatch("q1", ["a1"])["party_id"])
	H.end_days_until(sim, 4)
	sim.debrief(party_id)
	assert_eq(sim.month_summary(1)["rating_accuracy"]["rated"], 1)
	H.end_days_until(sim, 29)
	assert_eq(sim.month_summary(2)["rating_accuracy"]["rated"], 0)
	assert_eq(sim.month_summary()["month"], 2, "no month number means this month")


func test_a_campaign_replays_exactly_across_months() -> void:
	var RandomPlayer := load("res://tools/random_player.gd")
	var data := H.content_data({"calendar.months_in_campaign": 2})
	var sim := Simulation.new(data, 21)
	RandomPlayer.new(21).play_campaign(sim)
	assert_true(sim.campaign_over)
	assert_eq(sim.calendar.day, 56)
	var replay := Simulation.new(H.content_data({"calendar.months_in_campaign": 2}), 21)
	for action: Dictionary in sim.action_log:
		replay.apply_action(action)
	assert_eq(JSON.stringify(replay.snapshot()), JSON.stringify(sim.snapshot()))
