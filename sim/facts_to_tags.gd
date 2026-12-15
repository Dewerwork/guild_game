class_name FactsToTags
extends RefCounted
## Facts, the bestiary and missing lines (dispatch puzzle K5; brief 10;
## redesign 5). The client never hides a tag: they give facts, and the clerk
## turns them into slip lines with the bestiary, the map and a fixed rule.
##
## A quest record may carry facts:
##
##   {"creature": id | null, "count": "one" | "few" | "pack" | "many",
##    "signs": [the creature's signs the client gives],
##    "described": the opener once clients stop naming creatures,
##    "wrong_creature": the id a client names wrongly, if they do,
##    "more": the answer to "What does it look like?",
##    "more_signs": [the signs that answer gives]}
##
## With the switch on (interview.facts, with the puzzle), the bestiary
## drives the lines: each of the creature's tags is a line at the
## creature's level, a pack or many adding its pack_adds, never above
## skills.max_level, and shown blank, for the clerk to write. A tag the
## quest had only because of the creature the client wrongly named is not a
## line. Other lines stay as Puzzle.default_lines builds them.
##
## A blank line shows as an empty line, its stake printed. The clerk writes a
## tag and a level on it (write_line, free); the slip accepts whatever is
## written, the cover and the gauge count it, and the party still meets the
## truth. After the debrief the slip shows the true line (Beats.found).
##
## Up to interview.name_creature_until_day a client names the creature
## (client_text); after it they only describe it (facts.described). Where
## the signs given fit another creature too, "What does it look like?" is
## asked at the intake and the client gives more (facts.more).
##
## The words are data/reports/puzzle.json's "facts".

const COUNTS: Array[String] = ["one", "few", "pack", "many"]
## The counts that add a creature's pack_adds to each of its lines.
const PACK_COUNTS: Array[String] = ["pack", "many"]
const FIELDS: Array[String] = ["creature", "count", "signs", "described", "wrong_creature", "more", "more_signs", "draft"]
const CREATURE_FIELDS: Array[String] = ["id", "name", "signs", "tags", "pack_adds", "draft"]
## A slip line the clerk wrote on an empty one.
const WRITTEN := "written"


## True when clients give facts and the clerk writes the missing lines.
static func on(tuning: Tuning) -> bool:
	return bool(tuning.value("interview.facts")) and Puzzle.on(tuning)


## The facts of the record a quest was made from, or {} with the switch off,
## for a plot slip, or for a record with none.
static func of(quest: Quest, data: GameData) -> Dictionary:
	if quest == null or not on(data.tuning) or Quest.is_plot_def(quest.def_id):
		return {}
	var facts: Variant = data.quest_def(quest.def_id).get("facts")
	return facts if facts is Dictionary else {}


## A creature's lines by the bestiary: [{"tag", "level"}], each of its tags
## at its level, plus its pack_adds for a pack or many, up to the top level.
static func creature_lines(creature_id: String, count: String, data: GameData) -> Array[Dictionary]:
	var def := data.creature_def(creature_id)
	var adds := int(def.get("pack_adds", 0)) if PACK_COUNTS.has(count) else 0
	var top := data.tuning.get_int("skills.max_level")
	var out: Array[Dictionary] = []
	for entry: Variant in def.get("tags", []):
		if entry is Dictionary:
			out.append({"tag": str(entry["tag"]), "level": mini(top, int(entry.get("level", 0)) + adds)})
	return out


## The default lines with the facts laid over them (Puzzle.default_lines).
static func with_facts(quest: Quest, lines: Array[Dictionary], data: GameData) -> Array[Dictionary]:
	var facts := of(quest, data)
	var creature: Variant = facts.get("creature")
	if not creature is String or (creature as String).is_empty():
		return lines
	var own := creature_lines(str(creature), str(facts.get("count", "one")), data)
	var levels := {}
	for entry: Dictionary in own:
		levels[str(entry["tag"])] = int(entry["level"])
	var mistaken: Array[String] = []
	for entry: Dictionary in creature_lines(str(facts.get("wrong_creature", "")), "one", data):
		if not levels.has(str(entry["tag"])):
			mistaken.append(str(entry["tag"]))
	var out: Array[Dictionary] = []
	var met := {}
	for each: Dictionary in lines:
		var tag := str(each["tag"])
		if str(each["layer"]) == LayerFit.MAIN and mistaken.has(tag):
			continue
		if str(each["layer"]) == LayerFit.MAIN and levels.has(tag) and not met.has(tag):
			each["level"] = int(levels[tag])
			each["shown"] = Puzzle.BLANK
			met[tag] = true
		out.append(each)
	var tuning := data.tuning
	for entry: Dictionary in own:
		if not met.has(str(entry["tag"])):
			out.append(Puzzle.line(str(entry["tag"]), int(entry["level"]), str(tuning.value("puzzle.rule")),
				str(tuning.value("puzzle.other_stake")), LayerFit.MAIN, Puzzle.BLANK))
	return out


## The tags a view may list for the quest (its visible tags), less the
## creature's and those of the creature the client wrongly named: the
## clerk writes those lines.
static func slip_tags(quest: Quest, data: GameData) -> Array[String]:
	var facts := of(quest, data)
	var out: Array[String] = quest.visible_tags.duplicate()
	if facts.is_empty():
		return out
	for creature: String in [str(facts.get("creature", "")), str(facts.get("wrong_creature", ""))]:
		for entry: Dictionary in creature_lines(creature, "one", data):
			out.erase(str(entry["tag"]))
	return out


## What the client opens with: client_text, or once clients stop naming
## creatures (after interview.name_creature_until_day), the facts'
## described. def is the quest record; day the day it came in.
static func opener(def: Dictionary, data: GameData, day: int) -> String:
	var facts: Variant = def.get("facts")
	if on(data.tuning) and facts is Dictionary and not str(facts.get("described", "")).is_empty() \
			and day > data.tuning.get_int("interview.name_creature_until_day"):
		return str(facts["described"])
	return str(def["client_text"])


## The other creatures that every sign the client gave fits.
static func look_alikes(creature_id: String, signs: Array, data: GameData) -> Array[String]:
	var out: Array[String] = []
	if signs.is_empty():
		return out
	for def: Dictionary in data.bestiary:
		var other := str(def.get("id", ""))
		if other != creature_id and signs.all(func(sign: Variant) -> bool: return (def.get("signs", []) as Array).has(sign)):
			out.append(other)
	return out


## What the client says when asked what it looks like (facts.more), or ""
## where the signs they gave fit no other creature.
static func more_signs(quest: Quest, data: GameData) -> String:
	var facts := of(quest, data)
	if facts.is_empty() or look_alikes(str(facts.get("creature", "")), facts.get("signs", []), data).is_empty():
		return ""
	return str(facts.get("more", ""))


## The lines with what the clerk wrote laid over the empty ones: a blank
## line written on is the written tag at the written level, shown in full
## and marked written. lines is Puzzle.of's, in its order.
static func written_in(quest: Quest, lines: Array, data: GameData) -> Array:
	if quest == null or quest.written_lines.is_empty() or not on(data.tuning):
		return lines
	var out: Array = []
	for i: int in range(lines.size()):
		var each: Dictionary = lines[i]
		var written: Variant = quest.written_lines.get(str(i))
		if str(each["shown"]) == Puzzle.BLANK and written is Dictionary:
			each = each.duplicate()
			each["tag"] = str(written["tag"])
			each["level"] = int(written["level"])
			each["shown"] = "full"
			each[WRITTEN] = true
			each.erase(Puzzle.ASKED)
		out.append(each)
	return out


## The clerk writes a tag and a level on an empty line of a slip at the desk
## or on the board, or clears it with tag "". Free, and no segment spent.
static func write_line(sim: Simulation, quest_id: String, index: int, tag: String, level: int) -> Dictionary:
	sim._record("write_line", [quest_id, index, tag, level])
	if sim.campaign_over:
		return sim._refuse(Simulation.CAMPAIGN_OVER)
	if not on(sim.tuning):
		return sim._refuse("There are no empty lines to write on.")
	var quest: Quest = sim.quests.get(quest_id)
	if quest == null or not [Quest.Status.IN_TRAY, Quest.Status.POSTED].has(quest.status):
		return sim._refuse("That slip is not at the desk or on the board.")
	var lines: Array = Puzzle.of(quest, sim.data)["tags"]
	if index < 0 or index >= lines.size() or str(lines[index]["shown"]) != Puzzle.BLANK or Beats.found(quest, sim.data):
		return sim._refuse("That line is not an empty one.")
	if tag.is_empty():
		quest.written_lines.erase(str(index))
		return sim._done({"quest_id": quest_id, "index": index})
	if not sim.data.tags.has(tag):
		return sim._refuse("There is no such tag.")
	if level < 1 or level > sim.tuning.get_int("skills.max_level"):
		return sim._refuse("A line's level is from 1 to %d." % sim.tuning.get_int("skills.max_level"))
	quest.written_lines[str(index)] = {"tag": tag, "level": level}
	return sim._done({"quest_id": quest_id, "index": index})


## The bestiary for the tracking book, with the rules that turn facts into
## lines: {"bestiary": {"entries": [{"id", "name", "signs", "lines" (in
## words), "pack" (in words, or ""), "look_alikes" (names)}], "rules":
## [words]}}. Empty with the switch off.
static func views(sim: Simulation) -> Dictionary:
	if not on(sim.tuning):
		return {}
	var data := sim.data
	var words := _words(data)
	var entries: Array[Dictionary] = []
	for def: Dictionary in data.bestiary:
		var id := str(def.get("id", ""))
		var alike: Array[String] = []
		for other: Dictionary in data.bestiary:
			if str(other.get("id", "")) != id and (def.get("signs", []) as Array).any(
					func(sign: Variant) -> bool: return (other.get("signs", []) as Array).has(sign)):
				alike.append(str(other.get("name", "")))
		var lines: Array[String] = []
		for entry: Dictionary in creature_lines(id, "one", data):
			lines.append("%s %d" % [data.tag_label(str(entry["tag"])), int(entry["level"])])
		var adds := int(def.get("pack_adds", 0))
		entries.append({"id": id, "name": str(def.get("name", id)), "signs": (def.get("signs", []) as Array).duplicate(),
			"lines": lines, "look_alikes": alike,
			"pack": str(words.get("pack", "")).format({"adds": adds}) if adds > 0 else str(words.get("no_pack", ""))})
	return {"bestiary": {"entries": entries, "rules": map_rules(data), "heading": str(words.get("heading", ""))}}


## The rules that turn facts into lines, in words: the count rule, then the
## map's (the tables the roads' own lines are drawn from, K-7):
## region.terrain_tags, a terrain met for region.tag_min_cells cells, at
## the level of the road's danger (skills.rank_levels).
static func map_rules(data: GameData) -> Array[String]:
	var words := _words(data)
	var tuning := data.tuning
	var out: Array[String] = [str(words.get("count_rule", ""))]
	var by_tag := {}
	var terrain_tags: Dictionary = tuning.value("region.terrain_tags") if tuning.has("region.terrain_tags") else {}
	var names: Dictionary = words.get("terrains", {})
	for terrain: String in terrain_tags:
		for tag: Variant in terrain_tags[terrain]:
			if not by_tag.has(str(tag)):
				by_tag[str(tag)] = []
			(by_tag[str(tag)] as Array).append(str(names.get(terrain, terrain.replace("_", " "))))
	for tag: String in by_tag:
		var places: Array = by_tag[tag]
		var listed := ", ".join(PackedStringArray(places.slice(0, places.size() - 1)))
		listed = "%s or %s" % [listed, places.back()] if places.size() > 1 else str(places[0])
		out.append(str(words.get("terrain_rule", "")).format({"terrains": listed, "tag": data.tag_label(tag),
			"cells": tuning.get_int("region.tag_min_cells") if tuning.has("region.tag_min_cells") else 1}))
	var levels: Array[String] = []
	for letter: String in data.ranks:
		var level := Skills.rank_level(data, letter)
		if level > 0 and letter != "S":
			levels.append("%s %d" % [letter, level])
	out.append(str(words.get("danger_rule", "")).format({"levels": ", ".join(PackedStringArray(levels))}))
	return out


static func _words(data: GameData) -> Dictionary:
	return (data.reports.get("puzzle", {}) as Dictionary).get("facts", {})


# ---------------------------------------------------------------------------
# Checks


## The tuning, the bestiary and every quest's facts. Returns the problems found.
static func validate(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	var tuning := data.tuning
	if not tuning.value("interview.facts") is bool:
		problems.append("Tuning interview.facts should be true or false.")
	if tuning.get_int("interview.name_creature_until_day") < 0:
		problems.append("Tuning interview.name_creature_until_day should be 0 or more.")
	var seen := {}
	var top := tuning.get_int("skills.max_level")
	for def: Dictionary in data.bestiary:
		var label := "Bestiary entry %s" % def.get("id", "?")
		if seen.has(str(def.get("id", ""))):
			problems.append("%s is written twice." % label)
		seen[str(def.get("id", ""))] = true
		for field: Variant in def:
			if not CREATURE_FIELDS.has(str(field)):
				problems.append("%s has an unknown field, %s." % [label, field])
		if str(def.get("name", "")).is_empty():
			problems.append("%s has no name." % label)
		if not def.get("signs") is Array or (def["signs"] as Array).is_empty() \
				or not (def["signs"] as Array).all(func(sign: Variant) -> bool: return sign is String and not (sign as String).is_empty()):
			problems.append("%s needs signs: a list of short phrases." % label)
		if not def.get("tags") is Array or (def["tags"] as Array).is_empty():
			problems.append("%s needs tags: [{\"tag\", \"level\"}]." % label)
		else:
			for entry: Variant in def["tags"]:
				if not entry is Dictionary or not data.tags.has(str((entry as Dictionary).get("tag", ""))):
					problems.append("%s names an unknown tag: %s." % [label, entry])
				elif int(entry.get("level", 0)) < 1 or int(entry.get("level", 0)) > top:
					problems.append("%s has %s at level %d, outside 1 to %d." % [label, entry["tag"], int(entry.get("level", 0)), top])
		if int(def.get("pack_adds", 0)) < 0:
			problems.append("%s has pack_adds below 0." % label)
	for quest: Dictionary in data.quests:
		if quest.has("facts"):
			problems.append_array(_validate_facts("Quest %s" % quest.get("id", "?"), quest, data))
	return problems


## One quest's facts: known fields; a creature in the bestiary, or null; a
## known count; signs and more_signs the creature's own; a wrong creature
## in the bestiary and not the creature; an opener for after the day
## clients stop naming creatures; and where the signs fit another creature,
## more to tell them apart. A quest with its own puzzle block writes the
## creature's lines there instead.
static func _validate_facts(label: String, quest: Dictionary, data: GameData) -> Array[String]:
	var facts: Variant = quest["facts"]
	if not facts is Dictionary:
		return ["%s's facts should be an object." % label]
	var problems: Array[String] = []
	for field: Variant in facts:
		if not FIELDS.has(str(field)):
			problems.append("%s's facts have an unknown field, %s." % [label, field])
	if quest.has("puzzle"):
		problems.append("%s has both facts and its own puzzle; write the creature's lines in the puzzle." % label)
	if not COUNTS.has(str(facts.get("count", ""))):
		problems.append("%s's facts give count %s; it is one of %s." % [label, facts.get("count", ""), ", ".join(COUNTS)])
	if str(facts.get("described", "")).is_empty():
		problems.append("%s's facts need described: the opener once clients stop naming creatures." % label)
	var creature: Variant = facts.get("creature")
	var own_signs: Array = []
	if creature != null:
		var def := data.creature_def(str(creature))
		if def.is_empty():
			problems.append("%s's facts name %s, who is not in the bestiary." % [label, creature])
		own_signs = def.get("signs", [])
	for field: String in ["signs", "more_signs"]:
		var signs: Variant = facts.get(field, [])
		if not signs is Array:
			problems.append("%s's facts' %s should be a list." % [label, field])
			continue
		for sign: Variant in signs:
			if not own_signs.has(sign):
				problems.append("%s's facts give the sign \"%s\", which the bestiary does not give %s." % [label, sign, creature])
	var wrong: Variant = facts.get("wrong_creature")
	if wrong != null and (data.creature_def(str(wrong)).is_empty() or str(wrong) == str(creature)):
		problems.append("%s's facts name a wrong creature, %s, that is not another one in the bestiary." % [label, wrong])
	if creature != null and facts.get("signs") is Array:
		var alike := look_alikes(str(creature), facts["signs"], data)
		if not alike.is_empty():
			if str(facts.get("more", "")).is_empty():
				problems.append("%s's signs fit %s too; give more, to tell them apart." % [label, ", ".join(alike)])
			var more: Array = facts.get("more_signs", []) if facts.get("more_signs") is Array else []
			for other: String in alike:
				var other_signs: Array = data.creature_def(other).get("signs", [])
				if more.all(func(sign: Variant) -> bool: return other_signs.has(sign)):
					problems.append("%s's more_signs do not tell it from %s." % [label, other])
	return problems
