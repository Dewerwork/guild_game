extends GutTest
## How long parties are away, from the brief's duration example:
## a quest with a distance of 2 and 4 work days.

const H := preload("res://tests/helpers.gd")

# tier, work days, days away
const TABLE := [
	["triumph", 3, 7],
	["clean_success", 4, 8],
	["costly_success", 6, 11],
	["retreat", 2, 7],
]

var tuning: Tuning


func before_all() -> void:
	tuning = H.brief_tuning()


func test_expected_return_is_8_days_after_dispatch() -> void:
	assert_eq(Outcome.expected_return_day(10, 2, 4), 18)


func test_work_days_and_days_away_by_tier() -> void:
	var rng := RandomNumberGenerator.new()
	var ids: Array[String] = ["a", "b"]
	for row: Array in TABLE:
		var tier := Outcome.tier_by_id(row[0], tuning)
		var work := Outcome.work_days(4, tier, tuning)
		assert_eq(work, row[1], "%s work days" % row[0])
		var fates := Outcome.roll_harm(ids, tier, rng)
		var anyone_hurt := fates.values().has(Outcome.FATE_HURT)
		assert_eq(Outcome.days_away(2, work, anyone_hurt, tier, tuning), row[2], "%s days away" % row[0])


func test_days_away_in_the_simulation_match_the_table() -> void:
	for row: Array in TABLE:
		var sim := H.single_quest_sim(
			{"distance_days": 2, "work_days": 4, "visible_tags": ["undead"]},
			[H.adventurer("a1", "Cleric", "D"), H.adventurer("a2", "Fighter", "D")])
		var tier := Outcome.tier_by_id(row[0], tuning)
		var party_id := H.post_and_dispatch(sim, ["a1", "a2"], int(tier["min_margin"]))
		var party := sim.find_party(party_id)
		assert_eq(party.tier["id"], row[0])
		assert_eq(party.expected_return_day - party.depart_day, 8, "%s expected return" % row[0])
		assert_eq(party.return_day - party.depart_day, row[2], "%s actual days away" % row[0])


func test_work_days_never_drop_below_one() -> void:
	assert_eq(Outcome.work_days(1, Outcome.tier_by_id("retreat", tuning), tuning), 1)
	assert_eq(Outcome.work_days(3, Outcome.tier_by_id("retreat", tuning), tuning), 2, "1.5 rounds up to 2")


func test_disaster_survivors_return_seven_days_late_plus_one_for_injury() -> void:
	var tier := Outcome.tier_by_id("disaster", tuning)
	assert_eq(Outcome.days_away(2, 4, true, tier, tuning), 2 + 4 + 2 + 7 + 1)


func test_a_member_sent_out_hurt_adds_a_day_even_on_a_clean_success() -> void:
	var sim := H.single_quest_sim(
		{"distance_days": 1, "work_days": 1},
		[H.adventurer("a1", "Cleric", "D")])
	sim.find_adventurer("a1").injure(Adventurer.Condition.HURT, tuning, "", 0, sim.knowledge)
	var party_id := H.post_and_dispatch(sim, ["a1"], 20)
	var party := sim.find_party(party_id)
	assert_eq(party.tier["id"], "clean_success")
	assert_eq(party.return_day - party.depart_day, 4, "2 travel + 1 work + 1 for coming back hurt")
