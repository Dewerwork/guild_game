class_name Cover
extends RefCounted
## A party's cover of a slip's lines (dispatch puzzle K1; brief 6.1;
## redesign 2 and 2.1). A member covers a tag with the best of their skills
## that map to it; a badly hurt member counts 0, and with rooms.automatic
## (K8) a member sent out hurt counts cover.hurt_penalty lower in every
## skill (Infirmary.hurt_ids). Each line counts its
## members by its rule: "best", the best member's level; "sum", every
## member's added; "everyone", the lowest member's, so all must meet it.
## Items add to cover from K2 (Enchant).
##
## Each line's cover adds to the line:
##   "reached": the level the rule counts, "short": levels below the line's
##   (a gap counts as shortfall.gap_levels), "gap": true when nobody has a
##   skill that maps to the tag at all, "unproven": true when the level
##   reached rests on a skill the clerk has only been told of, "by": the
##   members whose levels were counted, and "skills": the skill each of them
##   was counted in, in the same order (the debrief's beats and the guild
##   card read it, K4).
##
## Two ways to count: from the truth (the resolver's, at dispatch) and from
## what the clerk knows (the gauge on the form): a proven skill at its
## level, a claimed one at the level claimed, a blank one not at all. A
## blank line, which the clerk cannot read, is not counted on the gauge.

const BEST := "best"
const SUM := "sum"
const EVERYONE := "everyone"


## Every line, covered by these members: from the truth when known is false,
## from the clerk's knowledge when true. down: the members badly hurt on the
## trip so far, who count 0 as the badly hurt at home do. kit: the party's
## items as enchantments (Enchant), used on each line as best helps it.
## hurt: the members sent out hurt, who count cover.hurt_penalty lower.
static func of(lines: Array, members: Array[Adventurer], data: GameData, known: bool,
		down: Array = [], kit: Array[Dictionary] = [], hurt: Array = []) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for each: Dictionary in lines:
		out.append(line_cover(each, members, data, known, down, kit, hurt))
	return out


## One line, covered. With a kit, a Tithe takes its due first, then every way
## of using the items on the tag's skills is counted and the best kept: the
## fewest levels short, then the highest level reached, then a level that is
## not on someone's word alone, then the fewest items; the items it used are
## the line's "items".
static func line_cover(line: Dictionary, members: Array[Adventurer], data: GameData, known: bool,
		down: Array = [], kit: Array[Dictionary] = [], hurt: Array = []) -> Dictionary:
	var skills := Skills.for_tag(data, str(line["tag"]))
	var levels: Array[Dictionary] = []
	var helpless: Array[bool] = []
	var penalty := data.tuning.get_int("cover.hurt_penalty") if not hurt.is_empty() else 0
	for adventurer: Adventurer in members:
		var out_of_it := down.has(adventurer.id) or adventurer.condition == Adventurer.Condition.BADLY_HURT
		helpless.append(out_of_it)
		levels.append(skill_levels(adventurer, skills, data, known, out_of_it, penalty if hurt.has(adventurer.id) else 0))
	if kit.is_empty():
		return _counted(line, members, levels, data)
	Enchant.tithe(levels, kit, skills, data)
	var best := {}
	for way: Dictionary in Enchant.ways(levels, kit, skills, helpless, data):
		var counted := _counted(line, members, way["levels"], data)
		counted["items"] = way["items"]
		if best.is_empty() or _better(counted, best):
			best = counted
	if (best["items"] as Array).is_empty():
		best.erase("items")
	return best


## Whether one count of a line beats another: fewer levels short, then more
## reached, then proven over a claim, then fewer items.
static func _better(a: Dictionary, b: Dictionary) -> bool:
	if int(a["short"]) != int(b["short"]):
		return int(a["short"]) < int(b["short"])
	if int(a["reached"]) != int(b["reached"]):
		return int(a["reached"]) > int(b["reached"])
	if bool(a["unproven"]) != bool(b["unproven"]):
		return not bool(a["unproven"])
	return (a["items"] as Array).size() < (b["items"] as Array).size()


## A line counted from each member's levels in its tag's skills: their best
## level for the tag (a proven skill before a claimed one at the same level),
## counted by the line's rule.
static func _counted(line: Dictionary, members: Array[Adventurer], skill_levels_of: Array[Dictionary],
		data: GameData) -> Dictionary:
	var out := line.duplicate()
	var levels: Array[int] = []
	var claimed: Array[bool] = []
	var used: Array[String] = []
	for member: Dictionary in skill_levels_of:
		var best := 0
		var unproven := false
		var best_skill := ""
		for skill_id: Variant in member:
			var level := int(member[skill_id]["level"])
			var claim := bool(member[skill_id]["unproven"])
			if level > best or (level == best and unproven and not claim):
				best = level
				unproven = claim
				best_skill = str(skill_id)
		levels.append(best)
		claimed.append(unproven and best > 0)
		used.append(best_skill)
	var reached := 0
	var by: Array[String] = []
	var skills: Array[String] = []
	var unproven := false
	match str(line["rule"]):
		SUM:
			for i: int in levels.size():
				reached += levels[i]
				if levels[i] > 0:
					by.append(members[i].id)
					skills.append(used[i])
					unproven = unproven or claimed[i]
		EVERYONE:
			reached = levels.min() if not levels.is_empty() else 0
			for i: int in levels.size():
				by.append(members[i].id)
				skills.append(used[i])
				unproven = unproven or claimed[i]
		_:
			var best := -1
			for i: int in levels.size():
				# The best, a proven skill before a claimed one at the same level.
				if best < 0 or levels[i] > levels[best] or (levels[i] == levels[best] and claimed[best] and not claimed[i]):
					best = i
			if best >= 0 and levels[best] > 0:
				reached = levels[best]
				by.append(members[best].id)
				skills.append(used[best])
				unproven = claimed[best]
	var wanted := int(line["level"])
	var gap := wanted > 0 and not levels.any(func(level: int) -> bool: return level > 0)
	out["reached"] = reached
	out["gap"] = gap
	out["short"] = data.tuning.get_int("shortfall.gap_levels") if gap else maxi(0, wanted - reached)
	out["unproven"] = unproven and wanted > 0
	out["by"] = by
	out["skills"] = skills
	return out


## A member's levels in some skills: skill id -> {"level", "unproven"}. From
## the truth, their true level; from the clerk's knowledge, what is on file
## (a claim unproven, a blank skill 0). Nothing at all for one who counts 0;
## less levels off each for one sent out hurt (K8), down to 0.
static func skill_levels(adventurer: Adventurer, skills: Array[String], data: GameData, known: bool,
		counts_nothing: bool = false, less: int = 0) -> Dictionary:
	var out := {}
	for skill_id: String in skills:
		var level := 0
		var claim := false
		if counts_nothing:
			pass
		elif not known:
			level = Skills.level(adventurer, skill_id)
		else:
			var entry: Variant = adventurer.skill_knowledge.get(skill_id)
			if entry is Dictionary:
				level = int(entry["level"])
				claim = str(entry["state"]) != Skills.PROVEN
		out[skill_id] = {"level": maxi(0, level - less), "unproven": claim}
	return out


## The gauge (redesign 2): the levels short across the lines the clerk can
## read, a gap counting as shortfall.gap_levels; how many rest on an
## unproven claim; how many lines are missing (blank); and how many give no
## level, so that nobody can say how short of them a party is, unless it is
## a gap. lines are of()'s.
static func gauge(covered: Array[Dictionary]) -> Dictionary:
	var short := 0
	var unproven := 0
	var missing := 0
	var unknown := 0
	for each: Dictionary in covered:
		var shown := str(each.get("shown", "full"))
		if shown == Puzzle.BLANK:
			missing += 1
			continue
		if shown == Puzzle.LEVEL_HIDDEN and not bool(each["gap"]):
			unknown += 1
			continue
		short += int(each["short"])
		if bool(each["unproven"]):
			unproven += 1
	return {"short": short, "unproven": unproven, "missing": missing, "unknown": unknown}
