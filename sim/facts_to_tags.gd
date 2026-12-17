class_name FactsToTags
extends RefCounted
## Facts, the two books and missing lines (dispatch puzzle K5 and K5a;
## brief 10; redesign 5). The client never hides a tag: they give facts,
## and the clerk turns them into slip lines with the bestiary, the book of
## perils (Books), the map and fixed rules.
##
## A quest record may carry facts:
##
##   {"creature": a bestiary id | null, "count": "one" | "pair" | "few" |
##    "pack" | "many", "want": "force" | "bargain",
##    "peril": a book of perils id | null, "runs": "spot" | "through" |
##    "everywhere",
##    "signs": [the creature's sign ids the client gives],
##    "folk_name": the name the client uses for it, if it is a folk name,
##    "described": the opener once clients stop naming creatures,
##    "wrong_creature": the id a client names wrongly, if they do,
##    "more": the answer to "What does it look like?",
##    "more_signs": [the sign ids that answer gives]}
##
## With the switch on (interview.facts, with the puzzle), the books drive
## the lines: each of the creature's tags is a line at its level, a count
## above its usual group adding (Books.count_adds), and each of the peril's
## at its level, how far it runs adding (Books.runs_adds), never above
## skills.max_level, and shown blank, for the clerk to write. Where the
## creature and the peril both call for a tag, it is one line, the higher
## level and books.peril_stack_adds more (K-28). A tag the quest had only
## because of the creature the client wrongly named is not a line. Other
## lines stay as Puzzle.default_lines builds them. With the books learning
## (books.learning, K5a) each line takes its counting and stake from the
## entry; without, as K5 had it, the quest's own line's.
##
## A blank line of the facts' shows as an empty line, its stake printed. The
## clerk writes a tag and a level on it (write_line, free); the slip accepts
## whatever is written, the cover and the gauge count it, and the party
## still meets the truth. After the debrief the slip shows the true line
## (Beats.found). A hidden hazard's blank line and a road's are no line the
## client told of, and are not on the slip at all (K-61).
##
## Up to interview.name_creature_until_day a client names the creature
## (client_text); after it they only describe it (facts.described). Where
## the signs given fit another creature too, "What does it look like?" is
## asked at the intake and the client gives more (facts.more).
##
## The words are data/reports/puzzle.json's "facts".

## The facts' counts, fewest first (Books.COUNTS).
const COUNTS: Array[String] = ["one", "pair", "few", "pack", "many"]
## What the client wants done: force, or a bargain where the creature takes one.
const WANTS: Array[String] = ["force", "bargain"]
const FIELDS: Array[String] = ["creature", "count", "want", "peril", "runs", "signs", "folk_name", "described",
	"wrong_creature", "more", "more_signs", "draft"]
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
	if not facts is Dictionary:
		return {}
	# A peril counts only with the books learning (K-51): facts naming only a peril are none before.
	var creature: Variant = (facts as Dictionary).get("creature")
	if not Books.on(data.tuning) and (not creature is String or (creature as String).is_empty()):
		return {}
	return facts


## A creature's lines by the bestiary: [{"tag", "level", "count",
## "stake"}], each of its tags at its level, plus what the count adds
## (Books.count_adds), up to the top level. want is "force" or "bargain".
static func creature_lines(creature_id: String, count: String, data: GameData, want: String = "force") -> Array[Dictionary]:
	var def := data.creature_def(creature_id)
	return _lines_of(Books.calls(def, Books.BESTIARY, "by_" + want), Books.count_adds(def, count, data.tuning), data)


## A peril's lines by the book of perils, how far it runs adding
## (Books.runs_adds), up to the top level.
static func peril_lines(peril_id: String, runs: String, data: GameData) -> Array[Dictionary]:
	var def := data.peril_def(peril_id)
	return _lines_of(Books.calls(def, Books.PERILS), Books.runs_adds(runs, data.tuning), data)


static func _lines_of(calls: Array, adds: int, data: GameData) -> Array[Dictionary]:
	var top := data.tuning.get_int("skills.max_level")
	var out: Array[Dictionary] = []
	for entry: Variant in calls:
		if entry is Dictionary:
			out.append({"tag": str(entry["tag"]), "level": mini(top, int(entry.get("level", 0)) + adds),
				"count": str(entry.get("count", "best")), "stake": str(entry.get("stake", "blood"))})
	return out


## The lines the facts give, creature and peril together: where both call
## for a tag, one line at the higher level plus books.peril_stack_adds, up
## to the top level, counted and staked as the creature's (K-28). The
## peril counts only with the books learning (K-51).
static func fact_lines(facts: Dictionary, data: GameData) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var creature: Variant = facts.get("creature")
	if creature is String and not (creature as String).is_empty():
		out = creature_lines(str(creature), str(facts.get("count", "one")), data, str(facts.get("want", "force")))
	var peril: Variant = facts.get("peril")
	if peril is String and not (peril as String).is_empty() and Books.on(data.tuning):
		var top := data.tuning.get_int("skills.max_level")
		var stack := data.tuning.get_int("books.peril_stack_adds") if data.tuning.has("books.peril_stack_adds") else 0
		for entry: Dictionary in peril_lines(str(peril), str(facts.get("runs", "spot")), data):
			var same: Array = out.filter(func(each: Dictionary) -> bool: return str(each["tag"]) == str(entry["tag"]))
			if same.is_empty():
				out.append(entry)
			else:
				same[0]["level"] = mini(top, maxi(int(same[0]["level"]), int(entry["level"])) + stack)
				same[0]["both"] = true
	return out


## The default lines with the facts laid over them (Puzzle.default_lines):
## the client's lines first, a visible tag the facts call for made the
## facts' blank line, then the facts' other lines, then the lines nobody
## told the clerk of (a hidden hazard's, a road's), blank and not on the
## slip, so the clerk's lines and their places never hang on those (K-61).
## A hidden hazard the facts call for gives way to the facts' line.
static func with_facts(quest: Quest, lines: Array[Dictionary], data: GameData) -> Array[Dictionary]:
	var facts := of(quest, data)
	if facts.is_empty():
		return lines
	var own := fact_lines(facts, data)
	if own.is_empty():
		return lines
	var by_tag := {}
	for entry: Dictionary in own:
		by_tag[str(entry["tag"])] = entry
	var mistaken: Array[String] = []
	for entry: Dictionary in creature_lines(str(facts.get("wrong_creature", "")), "one", data):
		if not by_tag.has(str(entry["tag"])):
			mistaken.append(str(entry["tag"]))
	var tuning := data.tuning
	var entry_rules := Books.on(tuning)
	var out: Array[Dictionary] = []
	var untold: Array[Dictionary] = []
	var met := {}
	for each: Dictionary in lines:
		var tag := str(each["tag"])
		var main := str(each["layer"]) == LayerFit.MAIN
		if main and mistaken.has(tag):
			continue
		if str(each["shown"]) == Puzzle.BLANK:
			if not (main and by_tag.has(tag)):
				untold.append(each)
			continue
		if main and by_tag.has(tag) and not met.has(tag):
			var entry: Dictionary = by_tag[tag]
			each["level"] = int(entry["level"])
			each["shown"] = Puzzle.BLANK
			if entry_rules:
				each["rule"] = Books.rule_of(str(entry["count"]), tuning)
				each["stake"] = str(entry["stake"])
			met[tag] = true
		out.append(each)
	for entry: Dictionary in own:
		if not met.has(str(entry["tag"])):
			var rule := Books.rule_of(str(entry["count"]), tuning) if entry_rules else str(tuning.value("puzzle.rule"))
			var stake := str(entry["stake"]) if entry_rules else str(tuning.value("puzzle.other_stake"))
			out.append(Puzzle.line(str(entry["tag"]), int(entry["level"]), rule, stake, LayerFit.MAIN, Puzzle.BLANK))
	out.append_array(untold)
	return out


## The tags of the slip's lines the clerk is to write (the facts' own, at
## the work), or none with the switch off or no facts. Every other blank
## line is one nobody told the clerk of, and is not on the slip.
static func to_write(quest: Quest, data: GameData) -> Array[String]:
	var out: Array[String] = []
	var facts := of(quest, data)
	if facts.is_empty():
		return out
	for entry: Dictionary in fact_lines(facts, data):
		out.append(str(entry["tag"]))
	return out


## True when a slip line is one the clerk is to write (to_write's tags).
static func writable(line: Dictionary, tags: Array[String]) -> bool:
	return str(line["shown"]) == Puzzle.BLANK and str(line["layer"]) == LayerFit.MAIN and tags.has(str(line["tag"]))


## The slip's tags in the tags' own words (slip_tags).
static func slip_labels(quest: Quest, data: GameData) -> Array[String]:
	var out: Array[String] = []
	for tag: String in slip_tags(quest, data):
		out.append(data.tag_label(tag))
	return out


## The tags a view may list for the quest (its visible tags), less the
## creature's, the peril's and those of the creature the client wrongly
## named: the clerk writes those lines.
static func slip_tags(quest: Quest, data: GameData) -> Array[String]:
	var facts := of(quest, data)
	var out: Array[String] = quest.visible_tags.duplicate()
	if facts.is_empty():
		return out
	var given := fact_lines(facts, data)
	given.append_array(creature_lines(str(facts.get("wrong_creature", "")), "one", data))
	for entry: Dictionary in given:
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
	var tags := to_write(quest, data)
	var out: Array = []
	for i: int in range(lines.size()):
		var each: Dictionary = lines[i]
		var written: Variant = quest.written_lines.get(str(i))
		if writable(each, tags) and written is Dictionary:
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
	if index < 0 or index >= lines.size() or not writable(lines[index], to_write(quest, sim.data)) or Beats.found(quest, sim.data):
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


## The rules that turn facts into lines, in words: the count rule, then the
## map's (the tables the roads' own lines are drawn from, K-7):
## region.terrain_tags, a terrain met for region.tag_min_cells cells, at
## the level of the road's danger (skills.rank_levels).
static func map_rules(data: GameData) -> Array[String]:
	var words := _words(data)
	var tuning := data.tuning
	var out: Array[String] = [str(words.get("count_rule", "")).format({"pack": tuning.get_int("books.pack_adds"),
		"many": tuning.get_int("books.many_adds")})]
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


## The tuning and every quest's facts (the books' own records are
## Books.validate's). Returns the problems found.
static func validate(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	var tuning := data.tuning
	if not tuning.value("interview.facts") is bool:
		problems.append("Tuning interview.facts should be true or false.")
	if tuning.get_int("interview.name_creature_until_day") < 0:
		problems.append("Tuning interview.name_creature_until_day should be 0 or more.")
	for quest: Dictionary in data.quests:
		if quest.has("facts"):
			problems.append_array(_validate_facts("Quest %s" % quest.get("id", "?"), quest, data))
	return problems


## One quest's facts: known fields; a creature in the bestiary, or null; a
## known count and want, and a bargain only with a creature that takes
## one; a peril in the book of perils, or null, and how far it runs; at
## least a creature or a peril; signs and more_signs the creature's own; a
## folk name the creature has; a wrong creature in the bestiary and not the
## creature; an opener for after the day clients stop naming creatures; and
## where the signs fit another creature, more to tell them apart. A quest
## with its own puzzle block writes the creature's lines there instead.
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
	if str(facts.get("described", "")).is_empty():
		problems.append("%s's facts need described: the opener once clients stop naming creatures." % label)
	var creature: Variant = facts.get("creature")
	var peril: Variant = facts.get("peril")
	if creature == null and peril == null:
		problems.append("%s's facts name neither a creature nor a peril." % label)
	var def := {}
	if creature != null:
		def = data.creature_def(str(creature))
		if def.is_empty():
			problems.append("%s's facts name %s, who is not in the bestiary." % [label, creature])
		if not COUNTS.has(str(facts.get("count", ""))):
			problems.append("%s's facts give count %s; it is one of %s." % [label, facts.get("count", ""), ", ".join(COUNTS)])
		var want := str(facts.get("want", "force"))
		if not WANTS.has(want):
			problems.append("%s's facts want %s; it is one of %s." % [label, want, ", ".join(WANTS)])
		elif want == "bargain" and not def.is_empty() and not (def.get("calls_for", {}) as Dictionary).has("by_bargain"):
			problems.append("%s's client wants a bargain, and the bestiary gives %s no way by bargain." % [label, creature])
		var folk: Variant = facts.get("folk_name")
		if folk != null and not (def.get("folk_names", []) as Array).has(folk):
			problems.append("%s's client calls it %s, which is not among the bestiary's folk names for %s." % [label, folk, creature])
	if peril != null:
		if data.peril_def(str(peril)).is_empty():
			problems.append("%s's facts name %s, which is not in the book of perils." % [label, peril])
		if not Books.RUNS.has(str(facts.get("runs", ""))):
			problems.append("%s's facts say it runs %s; it is one of %s." % [label, facts.get("runs", ""), ", ".join(Books.RUNS)])
	var own_signs: Array = (def.get("signs", []) as Array).duplicate()
	own_signs.append_array(data.peril_def(str(peril)).get("signs", []) if peril != null else [])
	for field: String in ["signs", "more_signs"]:
		var signs: Variant = facts.get(field, [])
		if not signs is Array:
			problems.append("%s's facts' %s should be a list." % [label, field])
			continue
		for sign: Variant in signs:
			if not own_signs.has(sign):
				problems.append("%s's facts give the sign %s, which neither its creature nor its peril gives." % [label, sign])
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
