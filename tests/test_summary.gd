extends GutTest
## Weekly and monthly summaries.

const H := preload("res://tests/helpers.gd")


func test_a_week_summary_follows_days_7_14_21_and_28() -> void:
	var sim := Simulation.new(H.content_data(), 2)
	var summary_days: Array[int] = []
	while not sim.campaign_over:
		var day := sim.calendar.day
		sim.end_day()
		for notice: Dictionary in sim.take_notices():
			if notice["type"] == "week_summary":
				summary_days.append(day)
				assert_eq(notice["summary"]["week"], summary_days.size())
	assert_eq(PackedInt32Array(summary_days), PackedInt32Array([7, 14, 21, 28]))


func test_the_month_summary_comes_after_day_28_and_ends_the_game() -> void:
	# Nobody at the counter, so nobody hands in their papers in a month of doing nothing.
	var sim := Simulation.new(H.content_data(H.QUIET), 2)
	H.end_days(sim, 27)
	sim.take_notices()
	assert_false(sim.campaign_over)
	sim.end_day()
	assert_true(sim.campaign_over)
	var types: Array[String] = []
	for notice: Dictionary in sim.take_notices():
		types.append(str(notice["type"]))
	assert_eq(PackedStringArray(types), PackedStringArray(["week_summary", "month_summary"]))
	assert_false(sim.end_day()["ok"], "no day after the last")


func test_week_summary_has_every_figure_the_brief_lists() -> void:
	var sim := Simulation.new(H.content_data(), 2)
	var summary := sim.week_summary(1)
	for key: String in ["completed", "quota", "failed", "expired", "walked_out", "injuries", "deaths", "complaints", "desk_earnings", "desk_spending"]:
		assert_true(summary.has(key), key)
	assert_eq(summary["quota"], 3)


func test_month_summary_counts_weeks_the_quota_was_met() -> void:
	var data := H.custom_data(
		[H.quest("q1"), H.quest("q2"), H.quest("q3")],
		[H.adventurer("a1", "Cleric", "D"), H.adventurer("a2", "Cleric", "D"), H.adventurer("a3", "Cleric", "D")],
		{"intake.min_slips_per_day": 3, "intake.max_slips_per_day": 3})
	var sim := Simulation.new(data, 1)
	var party_ids: Array[int] = []
	for i: int in range(3):
		var quest_id := "q%d" % (i + 1)
		var adventurer_id := "a%d" % (i + 1)
		H.post(sim, quest_id, "D")
		H.force_margin(sim, quest_id, [adventurer_id], 20)
		party_ids.append(int(sim.dispatch(quest_id, [adventurer_id])["party_id"]))
	H.end_days_until(sim, 4)
	for party_id: int in party_ids:
		sim.debrief(party_id)
	H.end_days(sim, 30)
	var month := sim.month_summary()
	assert_eq(month["weeks_quota_met"], 1)
	assert_eq(month["totals"]["completed"], 3)
	assert_eq(month["totals"]["desk_earnings"], 120)


func test_rating_accuracy_compares_ratings_with_true_ranks_of_debriefed_quests() -> void:
	var data := H.custom_data(
		[H.quest("q1", {"true_rank": "D"}), H.quest("q2", {"true_rank": "C"}), H.quest("q3", {"true_rank": "E"})],
		[H.adventurer("a1", "Cleric", "D"), H.adventurer("a2", "Cleric", "D")],
		{"intake.min_slips_per_day": 3, "intake.max_slips_per_day": 3})
	var sim := Simulation.new(data, 1)
	H.post(sim, "q1", "D")
	H.post(sim, "q2", "E")
	H.post(sim, "q3", "F")
	H.force_margin(sim, "q1", ["a1"], 20)
	var party1 := int(sim.dispatch("q1", ["a1"])["party_id"])
	H.force_margin(sim, "q2", ["a2"], 20)
	var party2 := int(sim.dispatch("q2", ["a2"])["party_id"])
	H.end_days_until(sim, 4)
	sim.debrief(party1)
	sim.debrief(party2)
	var accuracy: Dictionary = sim.month_summary()["rating_accuracy"]
	assert_eq(accuracy["rated"], 2, "q3 was never debriefed, so it does not count")
	assert_eq(accuracy["exact"], 1, "q1 rated D, truly D")
	assert_eq(accuracy["within_one"], 1, "q2 rated E, truly C, is two ranks off")
	assert_eq(accuracy["percent_exact"], 50)
