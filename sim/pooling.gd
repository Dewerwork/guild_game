class_name Pooling
extends RefCounted
## How a party's field skills and attributes add up (quest resolution POL-2):
## the highest member's value plus half of everyone else's added together,
## rounded toward zero, and held between a floor and a ceiling. One expert
## counts for more than one helper, but helpers count, and someone below zero
## drags the party down. The same sum serves field skills (held between
## pool.min and pool.max) and attribute modifiers (held at attributes.term_cap
## either way).


## True when field skills and attributes count on quests: quest resolution
## Q3's switch, which needs the three layers (Q2's) on as well.
static func on(tuning: Tuning) -> bool:
	return Resolver.layers_on(tuning) and bool(tuning.value("resolution.pooling"))


## POL-2: the highest plus half the sum of the rest, rounded toward zero,
## held between low and high. 0 for nobody.
static func pool(values: Array[int], low: int, high: int) -> int:
	if values.is_empty():
		return 0
	var highest := values[0]
	var total := 0
	for value: int in values:
		highest = maxi(highest, value)
		total += value
	# Twice the sum, halved once, so the rounding is the whole sum's: integer
	# division rounds toward zero.
	var doubled := 2 * highest + (total - highest)
	return clampi(doubled / 2, low, high)


## A party's pooled rating in a field skill, each member's lowered by their
## conditions (FieldSkills.for_quest), held between pool.min and pool.max.
static func field(members: Array[Adventurer], skill_name: String, data: GameData) -> int:
	var values: Array[int] = []
	for adventurer: Adventurer in members:
		values.append(FieldSkills.for_quest(adventurer, skill_name, data))
	return pool(values, data.tuning.get_int("pool.min"), data.tuning.get_int("pool.max"))


## A party's pooled modifier in an attribute (ATR-2), held at
## attributes.term_cap either way. Members the attribute does not apply to
## (attribute_of gives "") are left out.
static func attribute(members: Array[Adventurer], attribute_of: Callable, tuning: Tuning) -> int:
	var values: Array[int] = []
	for adventurer: Adventurer in members:
		var attribute_name := str(attribute_of.call(adventurer))
		if not attribute_name.is_empty():
			values.append(Attributes.modifier(adventurer.attribute(attribute_name, tuning)))
	var cap := tuning.get_int("attributes.term_cap")
	return pool(values, -cap, cap)
