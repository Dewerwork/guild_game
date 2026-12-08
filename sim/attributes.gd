class_name Attributes
extends RefCounted
## What the six attributes do. A sheet without a score has
## attributes.default_score.
##
## With pooling on (quest resolution Q3, Pooling.on), each member's modifier,
## (score - 10) / 2 rounded toward zero, is pooled like a field skill (ATR-2):
## Constitution and Wisdom on the road out and home (ATR-3), and in the work
## each visible tag's own attribute (ATR-4, the tag's "attribute" in
## classes.json, or each member's casting attribute for one that says
## "casting"). Each pooled term adds that much fit, at most
## attributes.term_cap either way, and a layer's attributes at most
## attributes.layer_cap. A low Constitution makes someone likelier to be the
## one hurt (ATR-6, Resolver.harm_weights). That replaces the fit below
## (fit_bonus, B11).
##
## The rest count only above attributes.baseline:
##   Strength      more loot: the party's best adds a percent per point to the shares
##   Dexterity     traps: fit per point on a quest with traps, shown or hidden (pooling off)
##   Constitution  healing: at attributes.hardy_at or more, injuries heal a day faster
##   Intelligence  magic: fit per point on a quest with arcane, shown or hidden, from
##                 the best among members who rate at least 1 in arcane (pooling off)
##   Wisdom        hidden hazards: a percent per point off every hidden hazard
##   Charisma      strangers: those who do not know them warm to them (see Chemistry)

## What a tag's "attribute" says for each member's own casting attribute.
const CASTING := "casting"
## The attributes that count on the road out and home (ATR-3): endurance,
## and finding the way.
const ROAD: Array[String] = ["constitution", "wisdom"]
const NAMES: Array[String] = ["strength", "dexterity", "constitution", "intelligence", "wisdom", "charisma"]


## A score's modifier (ATR-2): (score - 10) / 2, rounded toward zero, so 16
## is +3, 9 is 0 and 8 is -1.
static func modifier(score: int) -> int:
	return (score - 10) / 2


## The attribute a member brings to a tag in the work (ATR-4): the tag's own,
## or for "casting" their true class's casting attribute ("" for a class that
## does not cast, who is left out of the pool).
static func for_tag(adventurer: Adventurer, tag: String, data: GameData) -> String:
	var linked := str(data.tag_attributes.get(tag, ""))
	if linked == CASTING:
		return str(data.casting_attributes.get(adventurer.class_best, ""))
	return linked


## A layer's attribute fit (ATR-3 to ATR-5) from the members who can pull
## their weight: on the road, pooled Constitution and Wisdom; in the work, for
## each visible tag, its attribute pooled. Each term is held at
## attributes.term_cap, the total at attributes.layer_cap.
static func layer_fit(layer: String, members: Array[Adventurer], tags: Array, data: GameData) -> float:
	var tuning := data.tuning
	var total := 0
	if layer == LayerFit.MAIN:
		for tag: Variant in tags:
			total += Pooling.attribute(members, func(adventurer: Adventurer) -> String:
				return for_tag(adventurer, str(tag), data), tuning)
	else:
		for attribute_name: String in ROAD:
			total += Pooling.attribute(members, func(_adventurer: Adventurer) -> String: return attribute_name, tuning)
	var cap := tuning.get_int("attributes.layer_cap")
	return float(clampi(total, -cap, cap))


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


## Problems with the attributes classes.json links to tags and classes.
static func validate(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	for tag: Variant in data.tag_attributes:
		var linked := str(data.tag_attributes[tag])
		if not linked.is_empty() and linked != CASTING and not NAMES.has(linked):
			problems.append("Tag %s brings unknown attribute %s." % [tag, linked])
	for cls: Variant in data.casting_attributes:
		if not data.classes.has(str(cls)):
			problems.append("Class %s casts, but there is no such class." % cls)
		if not NAMES.has(str(data.casting_attributes[cls])):
			problems.append("Class %s casts with unknown attribute %s." % [cls, data.casting_attributes[cls]])
	return problems
