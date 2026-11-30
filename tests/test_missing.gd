extends GutTest
## The tracking book: overdue parties, missing, dead, and complaints.

const H := preload("res://tests/helpers.gd")


func _wiped_party_sim() -> Array:
	var sim := H.single_quest_sim({}, [H.adventurer("a1", "Rogue", "F"), H.adventurer("a2", "Wizard", "F")])
	var party_id := H.post_and_dispatch(sim, ["a1", "a2"], -70)
	return [sim, party_id]


func test_a_party_is_overdue_once_the_day_is_past_its_expected_return() -> void:
	var pair := _wiped_party_sim()
	var sim: Simulation = pair[0]
	var expected := int(sim.view()["tracking"][0]["expected_return_day"])
	assert_eq(expected, 4)
	H.end_days_until(sim, expected)
	assert_eq(sim.view()["tracking"][0]["status"], "Away")
	sim.end_day()
	assert_eq(sim.view()["tracking"][0]["status"], "Overdue")


func test_missing_needs_overdue_and_dead_needs_missing() -> void:
	var pair := _wiped_party_sim()
	var sim: Simulation = pair[0]
	var party_id: int = pair[1]
	assert_false(sim.mark_missing(party_id)["ok"], "not overdue yet")
	assert_false(sim.mark_dead(party_id)["ok"], "not missing yet")
	H.end_days_until(sim, 5)
	assert_false(sim.mark_dead(party_id)["ok"], "overdue but not missing")
	assert_true(sim.mark_missing(party_id)["ok"])
	assert_eq(sim.view()["tracking"][0]["status"], "Missing")
	assert_eq(sim.calendar.slots_left, 7, "marking missing is stamped")
	assert_true(sim.mark_dead(party_id)["ok"])
	assert_eq(sim.calendar.slots_left, 6, "marking dead is stamped")
	assert_eq(sim.view()["tracking"].size(), 0, "a dead party leaves the tracking book")


func test_complaints_come_each_day_a_party_is_more_than_three_days_overdue() -> void:
	var pair := _wiped_party_sim()
	var sim: Simulation = pair[0]
	# Expected back on day 4. More than 3 days overdue from day 8.
	H.end_days_until(sim, 8)
	assert_eq(sim.week_summary(1)["complaints"], 0, "none in week 1")
	H.end_days_until(sim, 15)
	assert_eq(sim.week_summary(2)["complaints"], 7, "one for each of days 8 to 14")


func test_marking_missing_stops_complaints() -> void:
	var pair := _wiped_party_sim()
	var sim: Simulation = pair[0]
	var party_id: int = pair[1]
	H.end_days_until(sim, 10)
	sim.mark_missing(party_id)
	H.end_days_until(sim, 15)
	assert_eq(sim.week_summary(2)["complaints"], 2, "days 8 and 9 only")


func test_a_missing_party_that_returns_is_debriefed_as_normal() -> void:
	var sim := H.single_quest_sim({}, [H.adventurer("a1", "Rogue", "F")])
	var party_id := H.post_and_dispatch(sim, ["a1"], -50)
	var party := sim.find_party(party_id)
	assert_eq(party.tier["id"], "disaster")
	assert_false(party.returns, "a lone member of a disaster dies, so nobody returns")

	var sim2 := H.single_quest_sim({}, [H.adventurer("a1", "Rogue", "F"), H.adventurer("a2", "Wizard", "F")])
	var party_id2 := H.post_and_dispatch(sim2, ["a1", "a2"], -50)
	var party2 := sim2.find_party(party_id2)
	H.end_days_until(sim2, party2.expected_return_day + 1)
	assert_true(sim2.mark_missing(party_id2)["ok"])
	H.end_days_until(sim2, party2.return_day)
	assert_eq(sim2.view()["waiting_debrief"].size(), 1)
	assert_eq(sim2.money.desk_budget, 200, "no back pay for a party only marked missing")
	assert_true(sim2.debrief(party_id2)["ok"])
