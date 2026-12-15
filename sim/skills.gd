class_name Skills
extends RefCounted
## The dispatch puzzle's skills (docs/design/dispatch-puzzle-build-brief.md,
## K0; redesign 2.1, 4, 9 and 15). Three skills cover each quest tag, and
## each is an unordered pair of aspects (data/skills.json, data/aspects.json).
## Classes grant some of them (classes.json, "grants"); any can be learned.
##
## An adventurer has two records of their skills. skill_levels is the truth:
## skill id -> level, from 0 to skills.max_level, on the same scale as a
## tag's level, which follows rank (skills.rank_levels: F 1 up to A and S 6).
## skill_knowledge is the clerk's view: skill id -> {"state", "level", "day",
## "by"}. A skill with no entry there is blank: the clerk has nothing on it.
##
## Nothing in play reads either until resolution.puzzle (K1). Until then the
## fit reads the tag ratings in Adventurer.skills, which nothing here changes.

const PROVEN := "proven"
const CLAIMED := "claimed"
## The states a skill on the clerk's sheet can be in. A blank skill has no entry.
const STATES: Array[String] = [PROVEN, CLAIMED]
## How the clerk came to know a skill: an appraisal stone, the yard master's
## bout, the guild card after a job, a room trial, training in a room (K8),
## or the adventurer's word.
const BY: Array[String] = ["stone", "bout", "card", "trial", "training", "claim"]
## bout, the guild card after a job, a room trial, or the adventurer's word:
## their claim, or a claim they owned up was too high (a confession, K9).
const BY: Array[String] = ["stone", "bout", "card", "trial", "claim", "confession"]
## The ways the guild sees a skill for itself, which prove it.
const SEEN_BY: Array[String] = ["stone", "bout", "card", "trial"]


## The skill's record in data/skills.json, or {} if there is none.
static func def_of(data: GameData, skill_id: String) -> Dictionary:
	return data.skills.get(skill_id, {})


## The tag a skill covers, or "" if it is not a skill.
static func tag_of(data: GameData, skill_id: String) -> String:
	return str(def_of(data, skill_id).get("tag", ""))


## The skills that cover a tag, in the table's order.
static func for_tag(data: GameData, tag: String) -> Array[String]:
	var out: Array[String] = []
	for skill_id: String in data.skill_order:
		if tag_of(data, skill_id) == tag:
			out.append(skill_id)
	return out


## A skill's cell in the grid: its two aspects, in alphabetical order, joined
## by "+" ("body+fire" for Weapons; "body+body" for Climbing).
static func cell_of(def: Dictionary) -> String:
	var pair: Array = (def.get("aspects", []) as Array).map(func(aspect: Variant) -> String: return str(aspect))
	pair.sort()
	return "+".join(PackedStringArray(pair))


## Their true level in a skill: 0 if they lack it.
static func level(adventurer: Adventurer, skill_id: String) -> int:
	return int(adventurer.skill_levels.get(skill_id, 0))


## Their best true level among the skills that cover a tag (redesign 2.1).
static func best_for_tag(adventurer: Adventurer, tag: String, data: GameData) -> int:
	var best := 0
	for skill_id: String in for_tag(data, tag):
		best = maxi(best, level(adventurer, skill_id))
	return best


## The skill they would cover a tag with: their best for it, the first in the
## table on a tie; "" if they have none of its skills.
static func best_skill_for_tag(adventurer: Adventurer, tag: String, data: GameData) -> String:
	var best := ""
	for skill_id: String in for_tag(data, tag):
		if level(adventurer, skill_id) > level(adventurer, best):
			best = skill_id
	return best


## The level a tag asks of a quest at this rank, and the level someone of
## this rank has in their best skill (skills.rank_levels; K-1).
static func rank_level(data: GameData, rank_letter: String) -> int:
	var table: Variant = data.tuning.value("skills.rank_levels")
	return int((table as Dictionary).get(rank_letter, 0)) if table is Dictionary else 0


## What someone of this class has at this rank (K-17): every skill the class
## grants, the one it grants highest (the first listed, on a tie) at the
## rank's level and the rest one below it, never below what the class grants
## and never above skills.max_level.
static func levels_for_class(data: GameData, cls: String, rank_letter: String) -> Dictionary:
	var grants: Array = data.class_grants.get(cls, [])
	var at_rank := rank_level(data, rank_letter)
	var top := data.tuning.get_int("skills.max_level")
	var lead := -1
	for i: int in grants.size():
		if lead < 0 or int(grants[i]["level"]) > int(grants[lead]["level"]):
			lead = i
	var out := {}
	for i: int in grants.size():
		var grant: Dictionary = grants[i]
		var wanted := at_rank if i == lead else at_rank - 1
		out[str(grant["skill"])] = mini(maxi(int(grant["level"]), wanted), top)
	return out


## A sheet's true skill levels: the skill_levels its writer gave, or, if
## they gave none, what its true class has at its true rank (K-17).
static func true_levels(def: Dictionary, data: GameData) -> Dictionary:
	var written: Variant = def.get("skill_levels")
	if written is Dictionary:
		var out := {}
		for skill_id: Variant in written:
			out[str(skill_id)] = int(written[skill_id])
		return out
	return levels_for_class(data, str(def.get("class_best", "")), str(def.get("true_rank", "")))


## What they say they can do when they sign up (K-18): the sheet's own
## skills_claimed if it has them; otherwise, if they give their true class
## and rank, the truth; otherwise what the class they give has at the rank
## they give, so a misfiled or misranked sheet claims what its file says it
## is and the claim gives nothing away.
static func claimed_levels(def: Dictionary, truth: Dictionary, data: GameData) -> Dictionary:
	var written: Variant = def.get("skills_claimed")
	if written is Dictionary:
		var out := {}
		for skill_id: Variant in written:
			out[str(skill_id)] = int(written[skill_id])
		return out
	var cls := str(def.get("class_claimed", ""))
	var rank_letter := str(def.get("claimed_rank", ""))
	if cls == str(def.get("class_best", "")) and rank_letter == str(def.get("true_rank", "")):
		return truth.duplicate()
	return levels_for_class(data, cls, rank_letter)


## One entry on the clerk's view of a skill.
static func entry(state: String, skill_level: int, day: int, by: String) -> Dictionary:
	return {"state": state, "level": skill_level, "day": day, "by": by}


## The clerk's view of a sheet's skills when they first come to the desk:
## each skill they claim (claimed_levels), claimed on the day they come; and
## each skill the sheet's skills_proven names, which the guild has seen or
## has the proof of when they come (K-3: a card from another guild, or the
## starting six's work before day 1), proven at its true level on that day.
## A skill they neither claim nor have proven is blank.
static func first_knowledge(def: Dictionary, truth: Dictionary, data: GameData) -> Dictionary:
	var out := {}
	var day := int(def.get("arrives_day", 0))
	var claims := claimed_levels(def, truth, data)
	for skill_id: String in claims:
		if int(claims[skill_id]) > 0:
			out[skill_id] = entry(CLAIMED, int(claims[skill_id]), day, "claim")
	var proven: Variant = def.get("skills_proven", {})
	if proven is Dictionary:
		for skill_id: Variant in proven:
			out[str(skill_id)] = entry(PROVEN, int(truth.get(str(skill_id), 0)), day, str(proven[skill_id]))
	return out


## The state of a skill on the clerk's view: proven, claimed, or "blank".
static func state_of(adventurer: Adventurer, skill_id: String) -> String:
	var known: Variant = adventurer.skill_knowledge.get(skill_id)
	return str((known as Dictionary).get("state", "")) if known is Dictionary else "blank"


## One level more in a skill, in their class or out of it, up to
## skills.max_level (redesign 2.1: time is the only cost). Returns false if
## it is not a skill or is as high as it goes. The clerk's view is left as it
## is: whatever trains them says what the clerk learns (K8).
static func raise(adventurer: Adventurer, skill_id: String, data: GameData) -> bool:
	if def_of(data, skill_id).is_empty() or level(adventurer, skill_id) >= data.tuning.get_int("skills.max_level"):
		return false
	adventurer.skill_levels[skill_id] = level(adventurer, skill_id) + 1
	return true


## What a rank gained gives in skills, with the dispatch puzzle on (K1;
## K0 left it open): their lead skill (their highest, the first in the
## table on a tie) rises to the new rank's level if it is below it, so their
## best stays near their rank (K-1); and each tag their milestone raises
## (milestone_effects' "skills", which raise the old tag ratings) raises
## their best skill for that tag one level, or gives them the first of the
## tag's skills at 1 if they have none. effects: the rank's milestone, or {}.
## The clerk's view is left as it is: a rank is not a proof of a skill.
static func rank_up(adventurer: Adventurer, effects: Dictionary, data: GameData) -> void:
	var lead := ""
	for skill_id: String in data.skill_order:
		if level(adventurer, skill_id) > level(adventurer, lead):
			lead = skill_id
	var at_rank := mini(rank_level(data, data.rank_letter(adventurer.true_rank)), data.tuning.get_int("skills.max_level"))
	if not lead.is_empty() and level(adventurer, lead) < at_rank:
		adventurer.skill_levels[lead] = at_rank
	var raised: Array = []
	if effects.get("skills") is Dictionary:
		raised.append_array((effects["skills"] as Dictionary).keys())
	var filed: Variant = effects.get("when_filed", {})
	if filed is Dictionary and str((filed as Dictionary).get("class", "")) == adventurer.adventurer_class \
			and (filed as Dictionary).get("skills") is Dictionary:
		raised.append_array((filed["skills"] as Dictionary).keys())
	for tag: Variant in raised:
		var best := best_skill_for_tag(adventurer, str(tag), data)
		if best.is_empty() and not for_tag(data, str(tag)).is_empty():
			best = for_tag(data, str(tag))[0]
		if not best.is_empty():
			raise(adventurer, best, data)


## Checks the skill table, the aspects, the classes' grants and every sheet's
## skills. Returns the problems found.
static func validate(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	for aspect_id: String in data.aspects:
		var opposite := str((data.aspects[aspect_id] as Dictionary).get("opposite", ""))
		if not data.aspects.has(opposite):
			problems.append("Aspect %s has an unknown opposite: %s." % [aspect_id, opposite])
		elif str((data.aspects[opposite] as Dictionary).get("opposite", "")) != aspect_id:
			problems.append("Aspect %s's opposite is %s, but %s's is not %s." % [aspect_id, opposite, opposite, aspect_id])
	var cells := {}
	var listed := {}
	for skill_id: String in data.skill_order:
		if listed.has(skill_id):
			problems.append("data/skills.json lists %s twice." % skill_id)
			continue
		listed[skill_id] = true
		var def := def_of(data, skill_id)
		if str(def.get("name", "")).is_empty():
			problems.append("Skill %s has no name." % skill_id)
		if not data.tags.has(str(def.get("tag", ""))):
			problems.append("Skill %s covers an unknown tag: %s." % [skill_id, def.get("tag", "")])
		var pair: Variant = def.get("aspects", [])
		if not pair is Array or (pair as Array).size() != 2:
			problems.append("Skill %s should name two aspects." % skill_id)
			continue
		for aspect: Variant in pair:
			if not data.aspects.has(str(aspect)):
				problems.append("Skill %s names an unknown aspect: %s." % [skill_id, aspect])
		var cell := cell_of(def)
		if cells.has(cell):
			problems.append("Skills %s and %s are both %s; each pair of aspects is one skill." % [cells[cell], skill_id, cell])
		cells[cell] = skill_id
	for tag: String in data.tags:
		if not data.skill_order.is_empty() and for_tag(data, tag).is_empty():
			problems.append("No skill covers the tag %s." % tag)
	problems.append_array(_validate_grants(data))
	for sheet: Dictionary in data.adventurers:
		problems.append_array(validate_sheet("Adventurer %s" % sheet.get("id", "?"), sheet, data))
	return problems


## The classes' grants: every class grants something, each grant is a known
## skill at a level the scale has, covering one of the class's own tags.
static func _validate_grants(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	if data.skill_order.is_empty():
		return problems
	var top := data.tuning.get_int("skills.max_level")
	for cls: String in data.classes:
		if (data.class_grants.get(cls, []) as Array).is_empty():
			problems.append("Class %s grants no skills." % cls)
	for cls: String in data.class_grants:
		if not data.classes.has(cls):
			problems.append("classes.json grants skills to an unknown class: %s." % cls)
			continue
		var seen := {}
		for grant: Variant in data.class_grants[cls]:
			var skill_id := str((grant as Dictionary).get("skill", "")) if grant is Dictionary else ""
			var grant_level := int((grant as Dictionary).get("level", 0)) if grant is Dictionary else 0
			if def_of(data, skill_id).is_empty():
				problems.append("Class %s grants an unknown skill: %s." % [cls, skill_id])
				continue
			if seen.has(skill_id):
				problems.append("Class %s grants %s twice." % [cls, skill_id])
			seen[skill_id] = true
			if grant_level < 1 or grant_level > top:
				problems.append("Class %s grants %s at %d, outside 1 to %d." % [cls, skill_id, grant_level, top])
			if not (data.classes[cls] as Array).has(tag_of(data, skill_id)):
				problems.append("Class %s grants %s, which covers %s, not one of its tags." % [cls, skill_id, tag_of(data, skill_id)])
	return problems


## One sheet's skills: skill_levels and skills_claimed name known skills at
## levels the scale has, and skills_proven names known skills and how the
## guild saw them. label names the sheet in the problems.
static func validate_sheet(label: String, sheet: Dictionary, data: GameData) -> Array[String]:
	var problems: Array[String] = []
	var top := data.tuning.get_int("skills.max_level")
	for field: String in ["skill_levels", "skills_claimed"]:
		if not sheet.has(field):
			continue
		if not sheet[field] is Dictionary:
			problems.append("%s's %s should be an object of skill -> level." % [label, field])
			continue
		for skill_id: Variant in sheet[field]:
			if def_of(data, str(skill_id)).is_empty():
				problems.append("%s's %s names an unknown skill: %s." % [label, field, skill_id])
			elif int(sheet[field][skill_id]) < 0 or int(sheet[field][skill_id]) > top:
				problems.append("%s's %s has %s outside 0 to %d." % [label, field, skill_id, top])
	var proven: Variant = sheet.get("skills_proven", {})
	if not proven is Dictionary:
		problems.append("%s's skills_proven should be an object of skill -> how the guild saw it." % label)
		return problems
	for skill_id: Variant in proven:
		if def_of(data, str(skill_id)).is_empty():
			problems.append("%s's skills_proven names an unknown skill: %s." % [label, skill_id])
		if not SEEN_BY.has(str(proven[skill_id])):
			problems.append("%s's skills_proven says %s was seen by %s; it should be one of stone, bout, card or trial." % [
				label, skill_id, proven[skill_id]])
	return problems
