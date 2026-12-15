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


## A party the desk marked dead can come home after all, with its dead. The
## desk saw those deaths the day it marked them: the debrief adds none, and
## none on a later day, though the Journal has them dying only now. A
## refactor that looked the desk's deaths up in the Journal counted them
## again (2 December 2026); only the campaign at scale had caught it, and
## with the rooms running themselves (K8) its 56 days no longer bring it.
func test_a_party_marked_dead_that_comes_home_with_its_dead_counts_them_once() -> void:
	var sim := H.single_quest_sim({}, [H.adventurer("a1", "Rogue", "F"), H.adventurer("a2", "Wizard", "F")])
	var party_id := H.post_and_dispatch(sim, ["a1", "a2"], -50)
	var party := sim.find_party(party_id)
	assert_true(party.returns, "someone comes home")
	var dead: Array = party.member_ids.filter(func(id: String) -> bool: return party.fates[id] == Outcome.FATE_DEAD)
	assert_gt(dead.size(), 0, "with their dead")
	H.end_days_until(sim, party.expected_return_day + 1)
	assert_true(party.return_day > sim.calendar.day, "still out when marked")
	assert_true(sim.mark_missing(party_id)["ok"])
	assert_true(sim.mark_dead(party_id)["ok"])
	var marked_on := sim.calendar.day
	var seen := sim.deaths_seen.duplicate(true)
	for id: String in dead:
		assert_eq(seen.filter(func(death: Dictionary) -> bool: return death["id"] == id).size(), 1, "%s seen as marked" % id)
	var deaths := _week_deaths(sim)

	H.end_days_until(sim, party.return_day)
	assert_eq(sim.view()["waiting_debrief"].size(), 1, "the party came home")
	assert_true(sim.debrief(party_id)["ok"])
	H.end_days(sim, 1)
	assert_eq(sim.deaths_seen, seen, "no death seen again")
	for death: Dictionary in sim.deaths_seen:
		assert_eq(int(death["day"]), marked_on, "seen the day it was marked")
	assert_eq(_week_deaths(sim), deaths, "the weeks count no death again")
	for id: String in dead:
		var types: Array = sim.events.with(id, "died").map(func(event: Dictionary) -> String: return str(event["type"]))
		assert_eq(types, ["died"], "the Journal has %s dying at the debrief" % id)
		assert_eq(sim.events.with(id, "marked_dead").size(), 1, "and marked dead before it")


func _week_deaths(sim: Simulation) -> int:
	var total := 0
	for week: WeekStats in sim.weeks:
		total += week.deaths
	return total
