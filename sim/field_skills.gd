class_name FieldSkills
extends RefCounted
## The ten field skills a sheet scores, and what they do on a quest.
##
## With pooling on (quest resolution Q3, Pooling.on), the party pools each
## field skill (POL-2) in every layer, and data/field_skills.json says what
## each does (SKL-1): the tags it supports in which layers (FIT-7), the gaps
## it softens (FIT-8), the hidden hazards it discovers and the tuning key for
## what a pooled point of it adds to the chance (discover_points, with
## hazards on: Hazards), the attributes a condition lowers it through
## (POL-4), and its own effects.
## Each effect names the tuning key that says how much a pooled point does:
##   road_fit_per_point     fit on the road out and home (Survival, SKL-3)
##   speed                  less of each day on the road (Athletics, TIM-1)
##   friction               less dislike between members (Persuasion, SKL-5)
##   loot                   the chance of one more piece of loot (Deception, SKL-6)
##   morale_per_road_layer  morale for each road layer done (Lore, SKL-7)
##   encounters             the chance that something follows the party home
##                          (Stealth, SKL-8: ReturnTrouble)
## and two are read by later stages: herbs and medicine.
##
## With pooling off, the rules before it stand: someone rated
## field_skills.expert_at or more prepares the party for hidden hazards on the
## tags in TAGS, which then cost field_skills.relief_percent less. Either
## way, an expert in Medicine gets the party's injuries healed a day sooner.

## Field skill -> the tags whose hidden hazards it prepares the party for,
## with pooling off.
const TAGS := {
	"locks_and_devices": ["traps"],
	"survival": ["wilderness"],
	"animal_handling": ["beasts"],
	"lore": ["arcane", "undead"],
	"persuasion": ["negotiation"],
	"deception": ["negotiation"],
	"athletics": ["heavy_combat"],
	"perception": ["flying"],
}
## Every field skill a sheet scores.
const ALL: Array[String] = [
	"athletics", "animal_handling", "locks_and_devices", "survival", "medicine",
	"perception", "persuasion", "stealth", "lore", "deception",
]
## Effects whose value names the tuning number for a pooled point.
const AMOUNTS: Array[String] = ["road_fit_per_point", "speed", "friction", "loot", "morale_per_road_layer",
	"encounters"]
## Effects that are on or off, for later stages.
const FLAGS: Array[String] = ["herbs", "medicine"]
## A softening skill pooled this high cuts a gap by fit.gap_softened_percent;
## pooled at SOFTEN_MORE_AT, by fit.gap_softened_percent_at_3.
const SOFTEN_FROM := 2
const SOFTEN_MORE_AT := 3
## discovers may name this instead of a tag: every hidden hazard.
const ANY := "any"


## A field skill's rating on the sheet, and any gained by training (R5), up to 3.
static func rating(adventurer: Adventurer, skill_name: String) -> int:
	var scores: Variant = adventurer.sheet.get("field_skills", {})
	var base := int((scores as Dictionary).get(skill_name, 0)) if scores is Dictionary else 0
	return mini(3, base + int(adventurer.trained_skills.get(skill_name, 0)))


## A member's rating on a quest (POL-4): their rating, less what their
## conditions take off it through the attributes the skill's lowered_by
## names (half of the worst of them, rounded toward zero, for each
## condition: a broken leg's Dexterity −3 takes a point off Athletics), held
## between sheet.field_min and 3.
static func for_quest(adventurer: Adventurer, skill_name: String, data: GameData) -> int:
	var total := rating(adventurer, skill_name)
	var through: Array = (data.field_skills.get(skill_name, {}) as Dictionary).get("lowered_by", [])
	for cond: Dictionary in adventurer.conditions:
		var worst := 0
		for attribute_name: Variant in through:
			worst = mini(worst, Conditions.attribute_of(cond, str(attribute_name)) / 2)
		total += worst
	return clampi(total, data.tuning.get_int("sheet.field_min"), 3)


## The party's pooled rating in every field skill: {skill: rating}.
static func pools(members: Array[Adventurer], data: GameData) -> Dictionary:
	var out := {}
	for skill_name: String in ALL:
		out[skill_name] = Pooling.field(members, skill_name, data)
	return out


## FIT-7: for each of tags that some field skill supports in this layer, the
## best pooled rating among those skills, at most fit.field_bonus_cap:
## {tag: bonus}. Fit adds it to the party's best quest skill in a tag they
## cover, never taking it below 1.
static func cover_bonus(layer: String, tags: Array, pools: Dictionary, data: GameData) -> Dictionary:
	var out := {}
	var cap := data.tuning.get_int("fit.field_bonus_cap")
	for skill_name: String in ALL:
		for entry: Variant in def_of(skill_name, data).get("supports", []):
			var tag := str((entry as Dictionary).get("tag", ""))
			if not tags.has(tag) or not ((entry as Dictionary).get("layers", []) as Array).has(layer):
				continue
			var bonus := mini(cap, int(pools.get(skill_name, 0)))
			out[tag] = maxi(int(out[tag]), bonus) if out.has(tag) else bonus
	return out


## FIT-8: for each of tags, the percent a gap there is softened by, from the
## best pool among the skills that soften it: {tag: percent}, 0 where none.
static func softened(tags: Array, pools: Dictionary, data: GameData) -> Dictionary:
	var out := {}
	for tag: Variant in tags:
		var best := 0
		for skill_name: String in ALL:
			if (def_of(skill_name, data).get("softens", []) as Array).has(str(tag)):
				best = maxi(best, int(pools.get(skill_name, 0)))
		var percent := 0
		if best >= SOFTEN_MORE_AT:
			percent = data.tuning.get_int("fit.gap_softened_percent_at_3")
		elif best >= SOFTEN_FROM:
			percent = data.tuning.get_int("fit.gap_softened_percent")
		out[str(tag)] = percent
	return out


## What one of AMOUNTS comes to for these pools: each skill with that effect,
## its pooled rating times the tuning number it names, added up.
static func amount(effect: String, pools: Dictionary, data: GameData) -> float:
	var total := 0.0
	for skill_name: String in ALL:
		var key: Variant = def_of(skill_name, data).get(effect)
		if key is String:
			total += float(pools.get(skill_name, 0)) * data.tuning.get_float(str(key))
	return total


## The best pooled rating among the skills with an effect (0 for none), for
## the steps an effect has at a rating: Persuasion steadying morale at 2,
## Deception's better loot at 3.
static func best_with(effect: String, pools: Dictionary, data: GameData) -> int:
	var best := 0
	var found := false
	for skill_name: String in ALL:
		if def_of(skill_name, data).has(effect):
			best = maxi(best, int(pools.get(skill_name, 0))) if found else int(pools.get(skill_name, 0))
			found = true
	return best


## The members a skill's effect is owed to, for the debrief (Q9): everyone
## rated at least 1 when the pool is above 0, everyone rated below 0 when it
## is below.
static func who(members: Array[Adventurer], skill_name: String, pool_value: int, data: GameData) -> Array[String]:
	var out: Array[String] = []
	for adventurer: Adventurer in members:
		var own := for_quest(adventurer, skill_name, data)
		if (pool_value > 0 and own >= 1) or (pool_value < 0 and own < 0):
			out.append(adventurer.id)
	return out


## What the field skills did in a layer, for the debrief (Q9): one note for
## each tag a skill added to or took from ("covered"), each gap one softened
## ("softened"), and on the road Survival's fit ("road") and Athletics' pace
## ("speed"): [{"skill", "who": [ids], "did", "tag"}]. members: those on their
## feet. covered: the tags someone among them covers.
static func notes(layer: String, members: Array[Adventurer], tags: Array, covered: Array, pools: Dictionary,
		data: GameData) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var bonus := cover_bonus(layer, tags, pools, data)
	var soft := softened(tags, pools, data)
	for tag: Variant in tags:
		if covered.has(tag) and int(bonus.get(tag, 0)) != 0:
			var skill_name := _best_for(tag, "supports", layer, pools, data)
			out.append({"skill": skill_name, "who": who(members, skill_name, int(pools[skill_name]), data), "did": "covered",
				"tag": str(tag)})
		elif not covered.has(tag) and int(soft.get(tag, 0)) > 0:
			var skill_name := _best_for(tag, "softens", layer, pools, data)
			out.append({"skill": skill_name, "who": who(members, skill_name, int(pools[skill_name]), data), "did": "softened",
				"tag": str(tag)})
	if layer != LayerFit.MAIN:
		for pair: Array in [["road_fit_per_point", "road"], ["speed", "speed"]]:
			for skill_name: String in ALL:
				if def_of(skill_name, data).has(pair[0]) and int(pools.get(skill_name, 0)) != 0:
					out.append({"skill": skill_name, "who": who(members, skill_name, int(pools[skill_name]), data),
						"did": pair[1], "tag": ""})
	return out


## The skill with the best pool among those that support (in this layer) or
## soften a tag.
static func _best_for(tag: Variant, field: String, layer: String, pools: Dictionary, data: GameData) -> String:
	var best := ""
	for skill_name: String in ALL:
		var counts := false
		for entry: Variant in def_of(skill_name, data).get(field, []):
			if field == "softens":
				counts = counts or str(entry) == str(tag)
			elif entry is Dictionary:
				counts = counts or (str((entry as Dictionary).get("tag", "")) == str(tag)
					and ((entry as Dictionary).get("layers", []) as Array).has(layer))
		if counts and (best.is_empty() or int(pools.get(skill_name, 0)) > int(pools.get(best, 0))):
			best = skill_name
	return best


## A skill that discovers hazards names, in discover_points, a tuning number
## (points for each pooled point) or a list of three (points at a pooled 1, 2
## and 3); one that discovers none names nothing.
static func _discover_problems(label: String, def: Dictionary, data: GameData) -> Array[String]:
	var problems: Array[String] = []
	var discovers: Array = def.get("discovers", [])
	if not def.has("discover_points"):
		if not discovers.is_empty():
			problems.append("Field skill %s discovers hazards but has no discover_points." % label)
		return problems
	if discovers.is_empty():
		problems.append("Field skill %s has discover_points but discovers nothing." % label)
	var key: Variant = def["discover_points"]
	var value: Variant = data.tuning.value(str(key)) if key is String and data.tuning.has(str(key)) else null
	var number := value is int or value is float
	var steps := value is Array and (value as Array).size() == 3 \
		and (value as Array).all(func(step: Variant) -> bool: return step is int or step is float)
	if not number and not steps:
		problems.append("Field skill %s's discover_points should name a number or a list of three in tuning, not %s."
			% [label, key])
	return problems


static func def_of(skill_name: String, data: GameData) -> Dictionary:
	var def: Variant = data.field_skills.get(skill_name, {})
	return def if def is Dictionary else {}


## Tag -> percent relief on hidden hazards, from the party's experts. With
## pooling on there is none: field skills cover and soften instead (B12).
static func relief(members: Array[Adventurer], tuning: Tuning) -> Dictionary:
	var out := {}
	if Pooling.on(tuning):
		return out
	var expert := tuning.get_int("field_skills.expert_at")
	for adventurer: Adventurer in members:
		for skill_name: String in TAGS:
			if rating(adventurer, skill_name) < expert:
				continue
			for tag: String in TAGS[skill_name]:
				out[tag] = tuning.get_int("field_skills.relief_percent")
	return out


## True if anyone in the party is an expert in Medicine.
static func has_medic(members: Array[Adventurer], tuning: Tuning) -> bool:
	for adventurer: Adventurer in members:
		if rating(adventurer, "medicine") >= tuning.get_int("field_skills.expert_at"):
			return true
	return false


## Problems with data/field_skills.json and with the field skills on the
## sheets: every skill once, every tag known, every layer one of the three,
## every amount a number in tuning, every rating from sheet.field_min to 3.
static func validate(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	var fields: Array[String] = ["supports", "softens", "discovers", "discover_points", "lowered_by"]
	fields.append_array(AMOUNTS)
	fields.append_array(FLAGS)
	var layers: Array[String] = [LayerFit.TRAVEL, LayerFit.MAIN, LayerFit.RETURN]
	for skill_name: String in ALL:
		if not data.field_skills.has(skill_name):
			problems.append("Field skill %s is missing from field_skills.json." % skill_name)
	for skill_name: Variant in data.field_skills:
		var label := str(skill_name)
		if not ALL.has(label):
			problems.append("field_skills.json has %s, which no sheet scores." % label)
			continue
		var def: Variant = data.field_skills[skill_name]
		if not def is Dictionary:
			problems.append("Field skill %s is not an object." % label)
			continue
		for field: Variant in def:
			if not fields.has(str(field)):
				problems.append("Field skill %s has an unknown field, %s." % [label, field])
		for entry: Variant in (def as Dictionary).get("supports", []):
			if not entry is Dictionary:
				problems.append("Field skill %s supports something that is not {tag, layers}." % label)
				continue
			if not data.tags.has(str((entry as Dictionary).get("tag", ""))):
				problems.append("Field skill %s supports unknown tag %s." % [label, entry.get("tag", "")])
			var named: Variant = (entry as Dictionary).get("layers", [])
			if not named is Array or (named as Array).is_empty():
				problems.append("Field skill %s supports %s in no layer." % [label, entry.get("tag", "")])
				continue
			for layer: Variant in named:
				if not layers.has(str(layer)):
					problems.append("Field skill %s names layer %s; it must be travel, main or return." % [label, layer])
		for field: String in ["softens", "discovers"]:
			for tag: Variant in (def as Dictionary).get(field, []):
				if not data.tags.has(str(tag)) and not (field == "discovers" and str(tag) == ANY):
					problems.append("Field skill %s %s unknown tag %s." % [label, field, tag])
		for attribute_name: Variant in (def as Dictionary).get("lowered_by", []):
			if not Attributes.NAMES.has(str(attribute_name)):
				problems.append("Field skill %s is lowered by unknown attribute %s." % [label, attribute_name])
		for effect: String in AMOUNTS:
			if (def as Dictionary).has(effect):
				var key: Variant = def[effect]
				if not key is String or not data.tuning.has(str(key)) or not data.tuning.value(str(key)) is float \
						and not data.tuning.value(str(key)) is int:
					problems.append("Field skill %s's %s should name a number in tuning, not %s." % [label, effect, key])
		for effect: String in FLAGS:
			if (def as Dictionary).has(effect) and not def[effect] is bool:
				problems.append("Field skill %s's %s should be true or false." % [label, effect])
		problems.append_array(_discover_problems(label, def, data))
	var lowest := data.tuning.get_int("sheet.field_min")
	for sheet: Dictionary in data.adventurers:
		var scores: Variant = sheet.get("field_skills", {})
		if not scores is Dictionary:
			problems.append("Adventurer %s's field_skills is not an object." % sheet.get("id", "?"))
			continue
		for skill_name: Variant in scores:
			if not ALL.has(str(skill_name)):
				problems.append("Adventurer %s rates unknown field skill %s." % [sheet.get("id", "?"), skill_name])
			elif float(scores[skill_name]) != float(int(scores[skill_name])) or int(scores[skill_name]) < lowest \
					or int(scores[skill_name]) > 3:
				problems.append("Adventurer %s rates %s %s, outside %d to 3." % [sheet.get("id", "?"), skill_name,
					scores[skill_name], lowest])
	return problems
