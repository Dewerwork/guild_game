class_name Cover
extends RefCounted
## A party's cover of a slip's lines (dispatch puzzle K1; brief 6.1;
## redesign 2 and 2.1). A member covers a tag with the best of their skills
## that map to it; a badly hurt member counts 0. Each line counts its
## members by its rule: "best", the best member's level; "sum", every
## member's added; "everyone", the lowest member's, so all must meet it.
## Items add to cover from K2.
##
## Each line's cover adds to the line:
##   "reached": the level the rule counts, "short": levels below the line's
##   (a gap counts as shortfall.gap_levels), "gap": true when nobody has a
##   skill that maps to the tag at all, "unproven": true when the level
##   reached rests on a skill the clerk has only been told of, and "by": the
##   members whose levels were counted.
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
## trip so far, who count 0 as the badly hurt at home do.
static func of(lines: Array, members: Array[Adventurer], data: GameData, known: bool,
		down: Array = []) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for each: Dictionary in lines:
		out.append(line_cover(each, members, data, known, down))
	return out


## One line, covered.
static func line_cover(line: Dictionary, members: Array[Adventurer], data: GameData, known: bool,
		down: Array = []) -> Dictionary:
	var out := line.duplicate()
	var tag := str(line["tag"])
	var levels: Array[int] = []
	var claimed: Array[bool] = []
	for adventurer: Adventurer in members:
		var level := {"level": 0, "unproven": false} if down.has(adventurer.id) \
			else member_level(adventurer, tag, data, known)
		levels.append(int(level["level"]))
		claimed.append(bool(level["unproven"]))
	var reached := 0
	var by: Array[String] = []
	var unproven := false
	match str(line["rule"]):
		SUM:
			for i: int in levels.size():
				reached += levels[i]
				if levels[i] > 0:
					by.append(members[i].id)
					unproven = unproven or claimed[i]
		EVERYONE:
			reached = levels.min() if not levels.is_empty() else 0
			for i: int in levels.size():
				by.append(members[i].id)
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
				unproven = claimed[best]
	var wanted := int(line["level"])
	var gap := wanted > 0 and not levels.any(func(level: int) -> bool: return level > 0)
	out["reached"] = reached
	out["gap"] = gap
	out["short"] = data.tuning.get_int("shortfall.gap_levels") if gap else maxi(0, wanted - reached)
	out["unproven"] = unproven and wanted > 0
	out["by"] = by
	return out


## A member's level for a tag: {"level", "unproven"}. From the truth, their
## best skill that maps to it; from the clerk's knowledge, the best the clerk
## has on file, proven or claimed, with unproven true when it is a claim.
## Badly hurt, 0.
static func member_level(adventurer: Adventurer, tag: String, data: GameData, known: bool) -> Dictionary:
	if adventurer.condition == Adventurer.Condition.BADLY_HURT:
		return {"level": 0, "unproven": false}
	if not known:
		return {"level": Skills.best_for_tag(adventurer, tag, data), "unproven": false}
	var best := 0
	var unproven := false
	for skill_id: String in Skills.for_tag(data, tag):
		var entry: Variant = adventurer.skill_knowledge.get(skill_id)
		if not entry is Dictionary:
			continue
		var level := int(entry["level"])
		var claim := str(entry["state"]) != Skills.PROVEN
		if level > best or (level == best and unproven and not claim):
			best = level
			unproven = claim
	return {"level": best, "unproven": unproven and best > 0}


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
