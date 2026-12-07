class_name Outcome
extends RefCounted
## Turns a fit score and a roll into an outcome tier, then works out how long
## the party is away and what happens to each member.

const FATE_NONE := "none"
const FATE_HURT := "hurt"
const FATE_BADLY_HURT := "badly_hurt"
const FATE_DEAD := "dead"
## What a tier's "harm" can be (roll_harm).
const HARMS: Array[String] = ["none", "one_hurt", "one_badly_hurt", "one_badly_hurt_rest_hurt", "all_badly_hurt",
	"some_die", "all_die"]


static func margin(fit: int, roll: int) -> int:
	return fit - roll


## The first tier, best first, whose min_margin the margin reaches. The last
## tier has a null min_margin and catches everything below.
static func tier_for_margin(value: int, tuning: Tuning) -> Dictionary:
	return tier_in(tuning.tiers(), value)


## The same, in any table of tiers laid out like the main one (tiers_travel).
static func tier_in(tiers: Array, value: int) -> Dictionary:
	for tier: Dictionary in tiers:
		var min_margin: Variant = tier["min_margin"]
		if min_margin == null or value >= int(min_margin):
			return tier
	return tiers[tiers.size() - 1]


## A roll of 100 drops the tier one place (FIT-9), after the margin picked it,
## when roll.max_drops_tier is on: a party can be as ready as it likes and
## still have the worst luck. The last tier stays where it is. Only roll.max
## itself: a roll past it, which only a test can force, is its margin alone.
static func tier_after_roll(tiers: Array, value: int, roll: int, tuning: Tuning) -> Dictionary:
	var tier := tier_in(tiers, value)
	if roll != tuning.get_int("roll.max") or not bool(tuning.value("roll.max_drops_tier")):
		return tier
	var index := tiers.find(tier)
	return tiers[mini(index + 1, tiers.size() - 1)]


static func tier_by_id(id: String, tuning: Tuning) -> Dictionary:
	for tier: Dictionary in tuning.tiers():
		if tier["id"] == id:
			return tier
	push_error("Unknown tier: %s" % id)
	return {}


## Work days after the tier's multiplier, rounded up, never below the minimum.
static func work_days(base_work_days: int, tier: Dictionary, tuning: Tuning) -> int:
	var scaled := float(base_work_days) * float(tier["work_multiplier"])
	return maxi(tuning.get_int("duration.min_work_days"), SimMath.round_up(scaled))


## The only return date the player sees: there and back plus the slip's work days.
static func expected_return_day(dispatch_day: int, distance_days: int, base_work_days: int) -> int:
	return dispatch_day + 2 * distance_days + base_work_days


## Real days away: there, the work, and back, plus any lateness from the tier
## and an extra day if anyone comes back hurt.
static func days_away(distance_days: int, actual_work_days: int, anyone_injured: bool, tier: Dictionary, tuning: Tuning) -> int:
	var days := 2 * distance_days + actual_work_days + int(tier["late_days"])
	if anyone_injured:
		days += tuning.get_int("duration.injury_extra_days")
	return days


## Decides what the tier does to each member. Returns member id -> FATE_*.
## weights, optional: member id -> how likely they are to be the one hurt
## when the tier hurts one member (100 is usual; a worn-out member weighs more).
static func roll_harm(member_ids: Array[String], tier: Dictionary, rng: RandomNumberGenerator,
		weights: Dictionary = {}) -> Dictionary:
	var fates: Dictionary = {}
	for member_id: String in member_ids:
		fates[member_id] = FATE_NONE
	var count := member_ids.size()
	if count == 0:
		return fates
	match str(tier["harm"]):
		"none":
			pass
		"one_hurt":
			fates[_pick_one(member_ids, rng, weights)] = FATE_HURT
		"one_badly_hurt":
			fates[_pick_one(member_ids, rng, weights)] = FATE_BADLY_HURT
		"one_badly_hurt_rest_hurt":
			for member_id: String in member_ids:
				fates[member_id] = FATE_HURT
			fates[_pick_one(member_ids, rng, weights)] = FATE_BADLY_HURT
		"all_badly_hurt":
			for member_id: String in member_ids:
				fates[member_id] = FATE_BADLY_HURT
			if rng.randi_range(1, 100) <= int(tier["death_chance_percent"]):
				fates[member_ids[rng.randi_range(0, count - 1)]] = FATE_DEAD
		"some_die":
			var deaths := SimMath.round_up(float(count) * float(tier["death_fraction"]))
			var pool := member_ids.duplicate()
			for i: int in range(mini(deaths, count)):
				var index := rng.randi_range(0, pool.size() - 1)
				fates[pool[index]] = FATE_DEAD
				pool.remove_at(index)
			for member_id: String in pool:
				fates[member_id] = FATE_BADLY_HURT
		"all_die":
			for member_id: String in member_ids:
				fates[member_id] = FATE_DEAD
		_:
			push_error("Unknown harm type: %s" % tier["harm"])
	return fates


## One member, by weight. With no weights, or all equal, every member is as
## likely as the next, drawn exactly as before weights existed. Either way it
## takes one draw from the generator, so the rolls after it do not move.
static func _pick_one(member_ids: Array[String], rng: RandomNumberGenerator, weights: Dictionary) -> String:
	var count := member_ids.size()
	var even := true
	var total := 0
	for member_id: String in member_ids:
		var weight := int(weights.get(member_id, 100))
		total += weight
		if weight != int(weights.get(member_ids[0], 100)):
			even = false
	if even or total <= 0:
		return member_ids[rng.randi_range(0, count - 1)]
	var draw := rng.randi_range(1, total)
	for member_id: String in member_ids:
		draw -= int(weights.get(member_id, 100))
		if draw <= 0:
			return member_id
	return member_ids[count - 1]
