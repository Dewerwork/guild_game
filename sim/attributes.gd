class_name Attributes
extends RefCounted
## What the six attributes do. Each counts only above attributes.baseline, and
## a sheet without attributes scores the baseline, so it changes nothing.
##
##   Strength      more loot: the party's best adds a percent per point to the shares
##   Dexterity     traps: fit per point on a quest with traps, shown or hidden
##   Constitution  healing: at attributes.hardy_at or more, injuries heal a day faster
##   Intelligence  magic: fit per point on a quest with arcane, shown or hidden, from
##                 the best among members who rate at least 1 in arcane
##   Wisdom        hidden hazards: a percent per point off every hidden hazard
##   Charisma      strangers: those who do not know them warm to them (see Chemistry)

const NAMES: Array[String] = ["strength", "dexterity", "constitution", "intelligence", "wisdom", "charisma"]


## The highest score in the party, or the baseline.
static func best(members: Array[Adventurer], attribute_name: String, tuning: Tuning, needs_skill: String = "") -> int:
	var top := tuning.get_int("attributes.baseline")
	for adventurer: Adventurer in members:
		if not needs_skill.is_empty() and adventurer.skill(needs_skill) < 1:
			continue
		top = maxi(top, adventurer.attribute(attribute_name, tuning))
	return top


static func _above(score: int, tuning: Tuning) -> int:
	return maxi(0, score - tuning.get_int("attributes.baseline"))


## Extra percent on the shares from the party's best Strength.
static func loot_percent(members: Array[Adventurer], tuning: Tuning) -> float:
	return float(_above(best(members, "strength", tuning), tuning)) * tuning.get_float("attributes.loot_percent_per_strength")


## Fit from Dexterity on traps work and Intelligence on arcane work, each capped.
static func fit_bonus(members: Array[Adventurer], tags: Array, tuning: Tuning) -> float:
	var cap := tuning.get_float("attributes.max_fit")
	var per := tuning.get_float("attributes.fit_per_point")
	var total := 0.0
	if tags.has("traps"):
		total += minf(cap, float(_above(best(members, "dexterity", tuning), tuning)) * per)
	if tags.has("arcane"):
		total += minf(cap, float(_above(best(members, "intelligence", tuning, "arcane"), tuning)) * per)
	return total


## Percent off every hidden hazard from the party's best Wisdom, capped.
static func wisdom_relief(members: Array[Adventurer], tuning: Tuning) -> int:
	var percent := float(_above(best(members, "wisdom", tuning), tuning)) * tuning.get_float("attributes.hazard_relief_per_wisdom")
	return mini(tuning.get_int("attributes.max_wisdom_relief"), floori(percent))


static func is_hardy(adventurer: Adventurer, tuning: Tuning) -> bool:
	return adventurer.attribute("constitution", tuning) >= tuning.get_int("attributes.hardy_at")


## How much a stranger warms to someone, from that someone's Charisma.
static func charisma_pull(adventurer: Adventurer, tuning: Tuning) -> float:
	var score := adventurer.attribute("charisma", tuning) - tuning.get_int("attributes.baseline")
	return float(score) * tuning.get_float("attributes.charisma_per_point")
