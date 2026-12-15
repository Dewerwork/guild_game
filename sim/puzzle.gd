class_name Puzzle
extends RefCounted
## A quest's slip lines (dispatch puzzle K1; brief 4.2 and 6.4; redesign 2
## and 2.2). Each line is a tag the party must cover at a level, by a
## counting rule, with a stake printed beside it and the layer of the trip
## where it bites:
##
##   {"tag", "level", "rule": "best" | "sum" | "everyone",
##    "stake": "time" | "reward" | "blood" | "job",
##    "layer": "travel" | "main" | "return", "shown": "full" | "level_hidden" | "blank"}
##
## A default line may also carry "asked": the level the slip prints, when the
## client's estimate of the job is not its truth. "level" is what the party
## truly meets; the clerk's side reads the lines as_asked.
##
## A quest record may carry its own block as "puzzle", and a plot slip as
## "truth.puzzle": {"tags": [line, ...], "party_min", "party_max"}. A quest
## with neither is given one, built from the loaded Quest, so the 48 quests
## and The Drive's slips, two shapes of record, give one shape of line. The
## default is never written to a file, and the same quest gives the same
## block every time.
##
## The tags the road adds on the way out and home are not slip lines: the
## resolver draws them from the road the party walks (route_lines), and the
## clerk's guess at a road is the map's, in words (regional map M2).

const LAYERS: Array[String] = ["travel", "main", "return"]
const RULES: Array[String] = ["best", "sum", "everyone"]
const STAKES: Array[String] = ["time", "reward", "blood", "job"]
const SHOWN: Array[String] = ["full", "level_hidden", "blank"]
const JOB := "job"
const BLANK := "blank"
const LEVEL_HIDDEN := "level_hidden"
## The level a line asks on the slip, where it is not the line's true level.
const ASKED := "asked"


## True when dispatch is the matching puzzle (K1's switch).
static func on(tuning: Tuning) -> bool:
	return bool(tuning.value("resolution.puzzle"))


## The quest's block: {"tags": [line, ...] in layer order, "party_min",
## "party_max", "written": true when it is the record's own}.
static func of(quest: Quest, data: GameData) -> Dictionary:
	var record := _record(quest, data)
	var block: Variant = record["puzzle"]
	var lines: Array[Dictionary] = []
	var written := block is Dictionary and (block as Dictionary).get("tags") is Array
	if written:
		for line: Variant in block["tags"]:
			if line is Dictionary:
				lines.append(_line_of(line as Dictionary))
	else:
		lines = default_lines(quest, data)
	var party_min := data.tuning.get_int("party.min_size")
	var party_max := data.tuning.get_int("party.max_size")
	for source: Variant in [record["limits"], block if written else {}]:
		if source is Dictionary and (source as Dictionary).has("party_min"):
			party_min = int(source["party_min"])
		if source is Dictionary and (source as Dictionary).has("party_max"):
			party_max = int(source["party_max"])
	return {"tags": in_layer_order(lines), "party_min": party_min, "party_max": party_max, "written": written}


## The fewest a party sent on this quest may be (K-4): the slip's own
## party_min with the puzzle on, party.min_size otherwise.
static func least(quest: Quest, data: GameData) -> int:
	if quest == null or not on(data.tuning):
		return data.tuning.get_int("party.min_size")
	return int(of(quest, data)["party_min"])


## The most a party sent on this quest may be (K-4): the slip's own
## party_max with the puzzle on, party.max_size otherwise.
static func most(quest: Quest, data: GameData) -> int:
	if quest == null or not on(data.tuning):
		return data.tuning.get_int("party.max_size")
	return int(of(quest, data)["party_max"])


## The default lines (brief 6.4): each visible tag at the level of the
## quest's true rank (skills.rank_levels), the first the job's stake and the
## rest the hidden stake's; each hidden hazard at the work, and each hazard
## on the road in its own layer, the same level, a blank line. The rule is
## puzzle.rule. A quest with no visible tag stakes the job on its first line.
## The slip asks each line at the level of the client's estimate of the rank
## (asked_rank; decided after K1): where that is not the true level, the line
## carries it as "asked", and the party still meets the true level. With
## facts (K5), the creature's lines are the bestiary's, blank for the clerk
## to write (FactsToTags.with_facts).
static func default_lines(quest: Quest, data: GameData) -> Array[Dictionary]:
	var tuning := data.tuning
	var level := Skills.rank_level(data, data.rank_letter(quest.true_rank))
	var asked := Skills.rank_level(data, data.rank_letter(asked_rank(quest)))
	var rule := str(tuning.value("puzzle.rule"))
	var out: Array[Dictionary] = []
	for tag: String in quest.visible_tags:
		var stake := str(tuning.value("puzzle.first_stake" if out.is_empty() else "puzzle.other_stake"))
		out.append(line(tag, level, rule, stake, LayerFit.MAIN))
	var hidden := str(tuning.value("puzzle.hidden_stake"))
	for tag: String in quest.hidden_hazards:
		if not quest.visible_tags.has(tag):
			out.append(line(tag, level, rule, hidden, LayerFit.MAIN, BLANK))
	# With layers off the road's hazards are already among the hidden ones (Quest.from_def).
	if Resolver.layers_on(tuning):
		for entry: Dictionary in quest.road_hazards:
			out.append(line(str(entry["tag"]), level, rule, hidden, str(entry["layer"]), BLANK))
	out = FactsToTags.with_facts(quest, out, data)
	if not out.is_empty() and not out.any(func(each: Dictionary) -> bool: return str(each["stake"]) == JOB):
		out[0]["stake"] = JOB
	if asked != level:
		for each: Dictionary in out:
			each[ASKED] = asked
	return out


## The rank a default line asks at: the client's estimate (claimed_rank),
## or the true rank once a debrief has told the clerk it. A quest with no
## estimate asks at its true rank.
static func asked_rank(quest: Quest) -> int:
	if quest.told.has("rank") or quest.claimed_rank < 1:
		return quest.true_rank
	return quest.claimed_rank


## The lines as the slip asks them, for the clerk's side (the slip, the
## dispatch form's cover, what the clerk saw at dispatch): copies, each at
## its asked level where it has one.
static func as_asked(lines: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for each: Dictionary in lines:
		var copy := each.duplicate()
		if copy.has(ASKED):
			copy["level"] = int(copy[ASKED])
			copy.erase(ASKED)
		out.append(copy)
	return out


## The lines the road adds to a layer (K-7): each of the road's tags that
## way, at the level of its danger rank, by puzzle.rule, staking
## puzzle.route_stake. road is Roads.for_quest's or Roads.from_trip's; on
## the way home, Roads.home_of it. None for a quest with no road.
static func route_lines(layer: String, road: Dictionary, data: GameData) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if road.is_empty() or layer == LayerFit.MAIN:
		return out
	var tags: Array = road.get("tags_out" if layer == LayerFit.TRAVEL else "tags_back", [])
	var level := Skills.rank_level(data, data.rank_letter(int(road.get("danger_rank", 1))))
	for tag: Variant in tags:
		var entry := line(str(tag), level, str(data.tuning.value("puzzle.rule")), str(data.tuning.value("puzzle.route_stake")),
			layer, BLANK)
		entry["route"] = true
		out.append(entry)
	return out


## One line.
static func line(tag: String, level: int, rule: String, stake: String, layer: String, shown: String = "full") -> Dictionary:
	return {"tag": tag, "level": level, "rule": rule, "stake": stake, "layer": layer, "shown": shown}


## The lines of one layer, in the block's order.
static func in_layer(lines: Array, layer: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for each: Dictionary in lines:
		if str(each["layer"]) == layer:
			out.append(each)
	return out


## The lines sorted by layer (travel, main, return), each layer in the order given.
static func in_layer_order(lines: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for layer: String in LAYERS:
		out.append_array(in_layer(lines, layer))
	return out


## A written line with its defaults filled in: the rule "best", the layer
## "main", shown "full".
static func _line_of(written: Dictionary) -> Dictionary:
	return line(str(written.get("tag", "")), int(written.get("level", 0)), str(written.get("rule", "best")),
		str(written.get("stake", "")), str(written.get("layer", LayerFit.MAIN)), str(written.get("shown", "full")))


## What the record a quest was made from says of its puzzle: {"puzzle": its
## own block or null, "limits": where its party limits are written}. A plot
## slip's are in its truth (K-4); a quest file has none, as its party_size is
## only what the client suggests; a request of the guild's own has no record.
static func _record(quest: Quest, data: GameData) -> Dictionary:
	if Quest.is_plot_def(quest.def_id):
		var truth: Dictionary = PlotDesk.slip_for(data, quest.def_id).get("truth", {})
		return {"puzzle": truth.get("puzzle"), "limits": truth}
	return {"puzzle": data.quest_def(quest.def_id).get("puzzle"), "limits": {}}


## Checks every quest record's own block (a plot slip's is checked with the
## plot, PlotChecks). Returns the problems found.
static func validate(data: GameData) -> Array[String]:
	var problems := _validate_tuning(data.tuning)
	for def: Dictionary in data.quests:
		if def.has("puzzle"):
			problems.append_array(validate_block("Quest %s" % def.get("id", "?"), def["puzzle"], data))
	return problems


## The puzzle section's names: a known rule and stakes, and tiers that are
## in their tables (the road's in tiers_travel, the rest in tiers).
static func _validate_tuning(tuning: Tuning) -> Array[String]:
	var problems: Array[String] = []
	if not RULES.has(str(tuning.value("puzzle.rule"))):
		problems.append("Tuning puzzle.rule is %s; it should be one of %s." % [tuning.value("puzzle.rule"), ", ".join(RULES)])
	for key: String in ["first_stake", "other_stake", "hidden_stake", "route_stake"]:
		if not STAKES.has(str(tuning.value("puzzle." + key))):
			problems.append("Tuning puzzle.%s is %s; it should be one of %s." % [key, tuning.value("puzzle." + key),
				", ".join(STAKES)])
	for key: String in ["tier_covered", "tier_costly", "tier_job", "tier_death", "tier_road_clear", "tier_road_costly",
			"tier_road_job", "tier_road_death"]:
		var table: Array = tuning.get_list("tiers_travel") if key.begins_with("tier_road") else tuning.tiers()
		var tier_id := str(tuning.value("puzzle." + key))
		if not table.any(func(tier: Variant) -> bool: return tier is Dictionary and str(tier.get("id", "")) == tier_id):
			problems.append("Tuning puzzle.%s is %s, which is not in %s." % [key, tier_id,
				"tiers_travel" if key.begins_with("tier_road") else "tiers"])
	return problems


## One block: a list of lines, each a known tag at a level the scale has,
## with a known rule, stake, layer and way of showing; at least one line
## that stakes the job; party limits from 1 up, the least no more than the
## most. label names the record in the problems.
static func validate_block(label: String, block: Variant, data: GameData) -> Array[String]:
	var problems: Array[String] = []
	if not block is Dictionary or not (block as Dictionary).get("tags") is Array:
		return ["%s's puzzle should be {\"tags\": [...]}." % label]
	var top := data.tuning.get_int("skills.max_level")
	var job := false
	for written: Variant in block["tags"]:
		if not written is Dictionary:
			problems.append("%s's puzzle has a line that is not an object." % label)
			continue
		var each := _line_of(written as Dictionary)
		var at := "%s's puzzle line %s" % [label, each["tag"]]
		if not data.tags.has(str(each["tag"])):
			problems.append("%s's puzzle names an unknown tag: %s." % [label, each["tag"]])
		if int(each["level"]) < 0 or int(each["level"]) > top:
			problems.append("%s has level %d, outside 0 to %d." % [at, int(each["level"]), top])
		for field: String in ["rule", "stake", "layer", "shown"]:
			var allowed: Array = {"rule": RULES, "stake": STAKES, "layer": LAYERS, "shown": SHOWN}[field]
			if not allowed.has(str(each[field])):
				problems.append("%s has %s %s; it should be one of %s." % [at, field, each[field],
					", ".join(PackedStringArray(allowed))])
		job = job or str(each["stake"]) == JOB
	if not job:
		problems.append("%s's puzzle stakes the job on no line." % label)
	var least := int((block as Dictionary).get("party_min", data.tuning.get_int("party.min_size")))
	var most := int((block as Dictionary).get("party_max", maxi(least, data.tuning.get_int("party.max_size"))))
	if least < 1 or most < least:
		problems.append("%s's puzzle has party_min %d and party_max %d." % [label, least, most])
	return problems
