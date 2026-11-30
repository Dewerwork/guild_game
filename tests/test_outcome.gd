extends GutTest
## Tier boundaries, the outcome spread, and what each tier does to a party.

const H := preload("res://tests/helpers.gd")

var tuning: Tuning


func before_all() -> void:
	tuning = H.brief_tuning()


func test_tier_boundaries() -> void:
	# fit, roll, margin, tier
	var cases := [
		[65, 25, 40, "triumph"],
		[65, 26, 39, "clean_success"],
		[65, 51, 14, "costly_success"],
		[65, 65, 0, "costly_success"],
		[65, 66, -1, "retreat"],
		[65, 90, -25, "retreat"],
		[65, 91, -26, "bad_failure"],
		[20, 85, -65, "disaster"],
		[20, 86, -66, "wipe_out"],
	]
	for row: Array in cases:
		var margin := Outcome.margin(row[0], row[1])
		assert_eq(margin, row[2], "margin for fit %d, roll %d" % [row[0], row[1]])
		assert_eq(Outcome.tier_for_margin(margin, tuning)["id"], row[3], "tier for margin %d" % margin)


func test_outcome_spread_over_every_roll() -> void:
	# fit, any success, retreat, bad failure, disaster, wipe-out
	var rows := [
		[85, 85, 15, 0, 0, 0],
		[65, 65, 25, 10, 0, 0],
		[50, 50, 25, 20, 5, 0],
		[35, 35, 25, 20, 20, 0],
		[20, 20, 25, 20, 20, 15],
	]
	for row: Array in rows:
		var counts := {"success": 0, "retreat": 0, "bad_failure": 0, "disaster": 0, "wipe_out": 0}
		for roll: int in range(tuning.get_int("roll.min"), tuning.get_int("roll.max") + 1):
			var tier := Outcome.tier_for_margin(Outcome.margin(row[0], roll), tuning)
			var key: String = "success" if tier["completed"] else str(tier["id"])
			counts[key] += 1
		var label := "fit %d" % row[0]
		assert_eq(counts["success"], row[1], label + ": any success")
		assert_eq(counts["retreat"], row[2], label + ": retreat")
		assert_eq(counts["bad_failure"], row[3], label + ": bad failure")
		assert_eq(counts["disaster"], row[4], label + ": disaster")
		assert_eq(counts["wipe_out"], row[5], label + ": wipe-out")


func test_successes_harm_nobody_or_hurt_exactly_one() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var ids: Array[String] = ["a", "b", "c"]
	for tier_id: String in ["triumph", "clean_success"]:
		var fates := Outcome.roll_harm(ids, Outcome.tier_by_id(tier_id, tuning), rng)
		assert_eq(_count(fates, Outcome.FATE_NONE), 3, tier_id + " harms nobody")
	for tier_id: String in ["costly_success", "retreat"]:
		for i: int in range(20):
			var fates := Outcome.roll_harm(ids, Outcome.tier_by_id(tier_id, tuning), rng)
			assert_eq(_count(fates, Outcome.FATE_HURT), 1, tier_id + " hurts exactly one")
			assert_eq(_count(fates, Outcome.FATE_NONE), 2, tier_id + " leaves the rest alone")


func test_bad_failure_badly_hurts_everyone_or_kills_one() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var ids: Array[String] = ["a", "b", "c"]
	var tier := Outcome.tier_by_id("bad_failure", tuning)
	var runs_with_a_death := 0
	for i: int in range(400):
		var fates := Outcome.roll_harm(ids, tier, rng)
		var deaths := _count(fates, Outcome.FATE_DEAD)
		assert_true(deaths <= 1, "at most one dies")
		assert_eq(_count(fates, Outcome.FATE_BADLY_HURT), 3 - deaths, "everyone else is badly hurt")
		runs_with_a_death += deaths
	# 25% of 400 is 100. Allow a wide band for chance.
	assert_between(runs_with_a_death, 60, 140, "about a quarter of bad failures kill one member")

	var never := tuning.with_overrides({"tiers.4.death_chance_percent": 0})
	var always := tuning.with_overrides({"tiers.4.death_chance_percent": 100})
	assert_eq(_count(Outcome.roll_harm(ids, Outcome.tier_by_id("bad_failure", never), rng), Outcome.FATE_DEAD), 0)
	assert_eq(_count(Outcome.roll_harm(ids, Outcome.tier_by_id("bad_failure", always), rng), Outcome.FATE_DEAD), 1)


func test_disaster_kills_half_rounded_up_and_badly_hurts_the_rest() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var tier := Outcome.tier_by_id("disaster", tuning)
	var expected_deaths := {1: 1, 2: 1, 3: 2, 4: 2}
	for size: int in expected_deaths:
		var ids: Array[String] = []
		for i: int in range(size):
			ids.append("m%d" % i)
		var fates := Outcome.roll_harm(ids, tier, rng)
		assert_eq(_count(fates, Outcome.FATE_DEAD), expected_deaths[size], "%d members" % size)
		assert_eq(_count(fates, Outcome.FATE_BADLY_HURT), size - int(expected_deaths[size]), "%d members" % size)


func test_wipe_out_kills_everyone() -> void:
	var rng := RandomNumberGenerator.new()
	var ids: Array[String] = ["a", "b"]
	var fates := Outcome.roll_harm(ids, Outcome.tier_by_id("wipe_out", tuning), rng)
	assert_eq(_count(fates, Outcome.FATE_DEAD), 2)


func _count(fates: Dictionary, fate: String) -> int:
	var total := 0
	for member_id: Variant in fates:
		if fates[member_id] == fate:
			total += 1
	return total
