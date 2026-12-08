class_name ReturnTrouble
extends RefCounted
## Trouble on the way home (quest resolution Q5: RET-1 to RET-5, SKL-8, RD-6).
## With it on, before the road home is walked, something may follow the
## party: the chance (RET-2) comes from the length of the road, how far the
## road outranks the job, how the work went, whether the party carries
## something worth taking, and its Stealth. What follows (RET-3) is drawn
## from data/return_trouble.json, by the quest's own tags, the road's own
## encounters when the road outranks the job (RD-6), and bandits when the
## party carries something; it becomes one more hidden hazard of the road
## home, seen or not, pushed past or turned back from, like any other (RET-4).
##
## The encounter, as the road home keeps it ("encounter", 5.2): {} when
## nothing followed, or {"tag", "from": FROM_QUEST, FROM_ROAD, FROM_LOOT or
## FROM_THREAT,
## "line" (what the party says of it at the debrief)}.

const FROM_QUEST := "quest"
const FROM_ROAD := "road"
const FROM_LOOT := "loot"
const FROM_THREAT := "threat"
## What return_trouble.json may hold.
const FIELDS: Array[String] = ["about", "draft", "quest_tags", "road", "carrying", "threats"]


## True when something can follow a party home: Q5's switch, which needs
## hidden hazards (Q4's) on as well, since what follows is one.
static func on(tuning: Tuning) -> bool:
	return Hazards.on(tuning) and bool(tuning.value("resolution.return"))


## RET-2: the chance in 100 that something follows the party home, from
## return.encounter_base; return.encounter_per_day for each day of the
## slip's distance; return.encounter_per_road_rank_above for each rank the
## road's danger is above the quest's true rank; the work's tier
## (return.encounter_by_tier); return.encounter_carrying when the party
## carries what it went to fetch or notable loot; and Stealth, through the
## field skills whose encounters effect names a tuning number (SKL-8), pooled
## from the members with a say. Held from 0 to return.encounter_max.
## Returns {"chance": int, "carrying": bool, "notable": bool}.
static func chance(ctx: Dictionary, road: Dictionary, state: Dictionary, main_tier: Dictionary) -> Dictionary:
	var data: GameData = ctx["data"]
	var tuning := data.tuning
	var quest: Quest = ctx["quest"]
	var value := tuning.get_float("return.encounter_base") \
		+ tuning.get_float("return.encounter_per_day") * float(quest.distance_days) \
		+ tuning.get_float("return.encounter_per_road_rank_above") \
			* float(maxi(0, int(road.get("danger_rank", 0)) - quest.true_rank)) \
		+ tier_term(str(main_tier["id"]), tuning)
	var notable := notable_loot(ctx, state, main_tier)
	var carrying := notable or (quest.retrieve and bool(main_tier.get("completed", false)))
	if carrying:
		value += tuning.get_float("return.encounter_carrying")
	value += FieldSkills.amount("encounters", FieldSkills.pools(Resolver._with_a_say(ctx, state), data), data)
	return {
		"chance": clampi(SimMath.round_half_up(value), 0, tuning.get_int("return.encounter_max")),
		"carrying": carrying,
		"notable": notable,
	}


## What the work's tier adds to the chance: return.encounter_by_tier's value
## for it, or, for a tier it does not name, the value of the nearest tier
## above it that it does (a tier worse than Retreat is chased as a Retreat).
static func tier_term(tier_id: String, tuning: Tuning) -> float:
	var by_tier: Dictionary = tuning.value("return.encounter_by_tier")
	var value := 0.0
	for tier: Dictionary in tuning.tiers():
		if by_tier.has(str(tier["id"])):
			value = float(by_tier[str(tier["id"])])
		if str(tier["id"]) == tier_id:
			break
	return value


## B21: whether the loot the work's tier brings is notable, worth
## return.notable_loot_value or more at its full value. Rolled as the debrief
## will roll it (Loot.roll, with its own seed), without Deception's extra
## piece, which comes after the rest.
static func notable_loot(ctx: Dictionary, state: Dictionary, main_tier: Dictionary) -> bool:
	var data: GameData = ctx["data"]
	var alive := 0
	for member_id: Variant in state["fates"]:
		if str(state["fates"][member_id]) != Outcome.FATE_DEAD:
			alive += 1
	var worth := 0
	for item_id: String in Loot.roll(ctx["quest"], main_tier, alive, data,
			"%d|loot:%d" % [int(ctx["seed"]), int(ctx["party_id"])]):
		worth += int(data.item_def(item_id).get("value", 0))
	return worth >= data.tuning.get_int("return.notable_loot_value")


## RET-3 and RD-6: everything that could follow the party home, each
## {"tag", "weight", "line", "from"}: what each of the quest's own tags (its
## visible tags and hidden hazards) can bring, the road's own encounters when
## its danger is above the quest's true rank, bandits when carrying, and
## RET-5's hook: the threats table's entries for each threat raising the
## road (its "source" among the road's "threats", Roads.raised_by).
static func candidates(quest: Quest, road: Dictionary, carrying: bool, data: GameData) -> Array[Dictionary]:
	var table: Dictionary = data.return_trouble
	var out: Array[Dictionary] = []
	var by_tag: Dictionary = table.get("quest_tags", {})
	var seen: Array[String] = []
	for tag: String in quest.visible_tags + quest.hidden_hazards:
		if seen.has(tag):
			continue
		seen.append(tag)
		for entry: Dictionary in by_tag.get(tag, []):
			out.append(_option(entry, str(entry["line"]), FROM_QUEST))
	if int(road.get("danger_rank", 0)) > quest.true_rank:
		var lines: Dictionary = table.get("road", {})
		for entry: Dictionary in road.get("encounters", []):
			out.append(_option(entry, str(lines.get(str(entry["tag"]), "")), FROM_ROAD))
	if carrying:
		for entry: Dictionary in table.get("carrying", []):
			out.append(_option(entry, str(entry["line"]), FROM_LOOT))
	var threats: Array = road.get("threats", [])
	if not threats.is_empty():
		for entry: Dictionary in table.get("threats", []):
			if threats.has(str(entry.get("source", ""))):
				out.append(_option(entry, str(entry["line"]), FROM_THREAT))
	return out


## Before the road home (RET-2, RET-3): draws, from the party's own generator
## ("%d|encounter:%d"), whether something follows and then what, both always
## drawn, so a change to the chance moves no other draw. Writes
## state["encounter"], which LayerFit.hazards_of adds to the road home's
## hidden hazards. Returns {"chance", "carrying", "encounter"}.
static func follow(ctx: Dictionary, road: Dictionary, state: Dictionary, main_tier: Dictionary) -> Dictionary:
	var data: GameData = ctx["data"]
	var odds := chance(ctx, road, state, main_tier)
	var options := candidates(ctx["quest"], road, bool(odds["carrying"]), data)
	var total := 0
	for option: Dictionary in options:
		total += int(option["weight"])
	var rng := Resolver._generator(ctx, "encounter")
	var draw := rng.randi_range(1, 100)
	var which := rng.randi_range(1, maxi(1, total))
	var forced: Dictionary = ctx.get("layer_rolls", {})
	var happens := bool(forced["encounter"]) if forced.has("encounter") else draw <= int(odds["chance"])
	var encounter := {}
	if happens and total > 0:
		for option: Dictionary in options:
			which -= int(option["weight"])
			if which <= 0:
				encounter = {"tag": option["tag"], "from": option["from"], "line": option["line"]}
				break
	state["encounter"] = encounter
	return {"chance": odds["chance"], "carrying": odds["carrying"], "encounter": encounter}


static func _option(entry: Dictionary, line: String, from: String) -> Dictionary:
	return {"tag": str(entry["tag"]), "weight": int(entry["weight"]), "line": line, "from": from}


## Problems with data/return_trouble.json and the return tuning, in plain
## words for whoever wrote them: every tag known, every weight above 0, every
## line written, a road line for every tag a road can bring, and a known tier
## for each of return.encounter_by_tier's.
static func validate(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	var table := data.return_trouble
	for field: Variant in table:
		if not FIELDS.has(str(field)):
			problems.append("return_trouble.json has an unknown field, %s." % field)
	var by_tag: Variant = table.get("quest_tags", {})
	if not by_tag is Dictionary:
		problems.append("return_trouble.json's quest_tags must map a tag to a list.")
	else:
		for tag: Variant in by_tag:
			if not data.tags.has(str(tag)):
				problems.append("return_trouble.json's quest_tags names unknown tag %s." % tag)
			problems.append_array(_entry_problems("quest_tags." + str(tag), by_tag[tag], data))
	var lines: Variant = table.get("road", {})
	if not lines is Dictionary:
		problems.append("return_trouble.json's road must map a tag to a line.")
	else:
		for tag: Variant in lines:
			if not data.tags.has(str(tag)) or str(lines[tag]).strip_edges().is_empty():
				problems.append("return_trouble.json's road line for %s needs a known tag and some words." % tag)
		for road: Dictionary in data.roads:
			for entry: Variant in road.get("encounters", []):
				if entry is Dictionary and not (lines as Dictionary).has(str((entry as Dictionary).get("tag", ""))):
					problems.append("Road %s can bring %s home, and return_trouble.json's road has no line for it." % [
						road.get("id", "?"), entry.get("tag", "")])
	for field: String in ["carrying", "threats"]:
		problems.append_array(_entry_problems(field, table.get(field, []), data, field == "threats"))
	var by_tier: Variant = data.tuning.value("return.encounter_by_tier")
	if not by_tier is Dictionary:
		problems.append("Tuning's return.encounter_by_tier must map a tier to a number.")
	else:
		var tier_ids: Array[String] = []
		for tier: Dictionary in data.tuning.tiers():
			tier_ids.append(str(tier["id"]))
		for tier_id: Variant in by_tier:
			if not tier_ids.has(str(tier_id)) or not (by_tier[tier_id] is float or by_tier[tier_id] is int):
				problems.append("Tuning's return.encounter_by_tier names %s, which is not a tier with a number." % tier_id)
	return problems


static func _entry_problems(label: String, entries: Variant, data: GameData, may_be_empty: bool = false) -> Array[String]:
	var problems: Array[String] = []
	if not entries is Array or ((entries as Array).is_empty() and not may_be_empty):
		problems.append("return_trouble.json's %s must be a list of {tag, weight, line}." % label)
		return problems
	for entry: Variant in entries:
		if not entry is Dictionary:
			problems.append("return_trouble.json's %s has an entry that is not {tag, weight, line}." % label)
			continue
		var one: Dictionary = entry
		if not data.tags.has(str(one.get("tag", ""))):
			problems.append("return_trouble.json's %s brings unknown tag %s." % [label, one.get("tag", "")])
		if not (one.get("weight") is float or one.get("weight") is int) or int(one.get("weight", 0)) <= 0:
			problems.append("return_trouble.json's %s %s needs a weight above 0." % [label, one.get("tag", "")])
		if str(one.get("line", "")).strip_edges().is_empty():
			problems.append("return_trouble.json's %s %s has no line." % [label, one.get("tag", "")])
		if label == "threats" and str(one.get("source", "")).strip_edges().is_empty():
			problems.append("return_trouble.json's threats %s names no source (the threat raising the road)." % one.get("tag", ""))
	return problems
