class_name PuzzleView
extends RefCounted
## What the screen shows of the dispatch puzzle (K1; brief 6.5; redesign 2):
## a slip's lines, the cover of the people at the counter as the clerk's
## files have them, and the skills on a file. Each is empty with the puzzle
## off, so the views are what they were.
##
## Only what the clerk can read: each line at the level the slip asks
## (Puzzle.as_asked, the client's estimate), never its truth; a blank line
## (a hidden hazard, a road's own trouble) is not on the slip at all, nor is
## there a sign of how many there are. With the facts on (K5), a blank line
## of the facts' (FactsToTags.to_write) is an empty line, its stake and rule
## printed and never its tag or level, for the clerk to write on, and a line
## the clerk wrote shows as written (K-61); a line whose level the client did not give
## shows "?" and never its level, nor how short anyone is of it. No chance
## and no roll is shown anywhere. Once a party has debriefed the job with
## the beats on (K4), the slip shows it as they found it: every line, at its
## true level (Beats.as_known), under its own heading.
## The words are data/reports/puzzle.json's.


## The slip's lines and party limits, for Simulation.quest_view to merge:
## {"puzzle": {"lines": [{"tag", "level" (-1 when not given), "rule",
## "stake", "text"}], "party_min", "party_max", "party_text", "heading" (only
## as the party found it)}}. With the facts on (K5), an empty line is {"empty":
## true, "index", "tag": "", "level": -1, "rule", "stake", "text"}, a line
## the clerk wrote has "written", its "index" and "tag_id", for write_line,
## and "write" holds the short form's choices: {"tags": [{"id", "label"}],
## "top"} (none once the party has found it).
static func slip(quest: Quest, data: GameData) -> Dictionary:
	if not Puzzle.on(data.tuning):
		return {}
	var block := Puzzle.of(quest, data)
	var words := _words(data)
	var lines: Array[Dictionary] = []
	var known := Beats.as_known(quest, block["tags"], data)
	var to_write := FactsToTags.to_write(quest, data)
	for i: int in range(known.size()):
		var row := _row(known[i], i, data, words, to_write)
		if not row.is_empty():
			lines.append(row)
	var out := {"lines": lines, "party_min": int(block["party_min"]), "party_max": int(block["party_max"]),
		"party_text": str(words.get("party", "")).format({"least": block["party_min"], "most": block["party_max"]})}
	if Beats.found(quest, data):
		out["heading"] = str(words.get("found", ""))
	elif FactsToTags.on(data.tuning):
		out["write"] = {"tags": data.tags.map(func(tag: String) -> Dictionary: return {"id": tag, "label": data.tag_label(tag)}),
			"top": data.tuning.get_int("skills.max_level")}
	return {"puzzle": out}


## The cover of a slip's lines by the people at the counter, as the clerk's
## files have them (Cover.of, known), for the dispatch form: {"lines": [the
## slip's line with "state" ("covered", "short", "nobody" or "unknown"),
## "short", "unproven", "cover" (the state in words) and, with a kit (K2),
## "items" (the names of the pieces the line uses)], "gauge": {"short",
## "unproven", "empty", "text"}}. An empty line (K5) is the slip's, with
## state "empty", and is not counted; a line the clerk wrote is covered as
## written. hurt: the members on file as hurt, who count a level lower
## (K8, Infirmary.hurt_ids); the gauge's words name them. Empty with the
## puzzle off or for a quest not posted.
static func cover(quest: Quest, members: Array[Adventurer], data: GameData, kit: Array[Dictionary] = [],
		hurt: Array = []) -> Dictionary:
	if quest == null or not Puzzle.on(data.tuning):
		return {}
	var words := _words(data)
	var cover_words: Dictionary = words.get("cover", {})
	var known := Beats.as_known(quest, Puzzle.of(quest, data)["tags"], data)
	var covered: Array[Dictionary] = []
	var lines: Array[Dictionary] = []
	var empty := 0
	var to_write := FactsToTags.to_write(quest, data)
	for i: int in range(known.size()):
		var row := _row(known[i], i, data, words, to_write)
		if row.is_empty():
			continue
		if bool(row.get("empty", false)):
			row.merge({"state": "empty", "short": 0, "unproven": false, "cover": str(cover_words.get("empty", ""))})
			lines.append(row)
			empty += 1
			continue
		var each := Cover.line_cover(known[i], members, data, true, [], kit, hurt)
		covered.append(each)
		var hidden := str(each["shown"]) == Puzzle.LEVEL_HIDDEN
		var state := "covered"
		if bool(each["gap"]):
			state = "nobody"
		elif hidden:
			state = "unknown"
		elif int(each["short"]) > 0:
			state = "short"
		row["state"] = state
		row["short"] = int(each["short"]) if state == "short" else 0
		row["unproven"] = bool(each["unproven"]) and state != "nobody"
		row["cover"] = str(cover_words.get(state, state)).format({"short": row["short"]}) \
			+ (str(cover_words.get("unproven", "?")) if bool(row["unproven"]) else "")
		if each.has("items"):
			row["items"] = (each["items"] as Array).map(func(item_id: Variant) -> String:
				return str(data.item_def(str(item_id)).get("name", item_id)))
			row["cover"] += str(cover_words.get("with", " with {items}")).format(
				{"items": ", ".join(PackedStringArray(row["items"])).to_lower()})
		lines.append(row)
	var gauge := Cover.gauge(covered)
	gauge["empty"] = empty
	var gauge_words: Dictionary = words.get("gauge", {})
	var parts: Array[String] = []
	if members.is_empty():
		parts.append(str(gauge_words.get("nobody", "")))
	else:
		parts.append(str(gauge_words.get("covered" if int(gauge["short"]) == 0 else "short", "")).format(gauge))
		if int(gauge["unproven"]) > 0:
			parts.append(str(gauge_words.get("unproven", "")).format(gauge))
	if empty > 0:
		parts.append(str(gauge_words.get("empty_one" if empty == 1 else "empty", "")).format(gauge))
	if not hurt.is_empty():
		var names: Array[String] = []
		for adventurer: Adventurer in members:
			if hurt.has(adventurer.id):
				names.append(HallTalk.short_name(adventurer.name))
		parts.append(str(Infirmary.words_of(data).get("hurt_gauge", "")).format({"names": " and ".join(PackedStringArray(names))}))
	return {"lines": lines, "gauge": {"short": int(gauge["short"]), "unproven": int(gauge["unproven"]), "empty": empty,
		"text": " ".join(parts)}}


## cover() for the people at the counter, by id, with the armoury's pieces
## ticked for them (Simulation.cover_view): those the desk has read (K3).
static func at_counter(sim: Simulation, quest_id: String, member_ids: Array[String], kit_uids: Array[int] = []) -> Dictionary:
	var members: Array[Adventurer] = []
	for member_id: String in member_ids:
		var adventurer := sim.find_adventurer(member_id)
		if adventurer != null:
			members.append(adventurer)
	return cover(sim.quests.get(quest_id), members, sim.data, Enchant.known_only(Enchant.kit_of_uids(sim, kit_uids)),
		Infirmary.hurt_ids(members, sim.knowledge, sim.tuning))


## A file's skills for Simulation.adventurer_view to merge: {"skills":
## [{"tag", "skills": [{"name", "state" ("proven", "claimed" or "blank"),
## "level" (-1 when blank), and with sheet.knowledge on "since" (K6: the day
## and the way a proven one was proven, or "")}]}]}, a row for each tag, its three skills in the
## table's order: the clerk's view (skill_knowledge), never the truth.
static func file(adventurer: Adventurer, data: GameData) -> Dictionary:
	if not Puzzle.on(data.tuning):
		return {}
	var rows: Array[Dictionary] = []
	var tags: Array[String] = []
	for skill_id: String in data.skill_order:
		var tag := Skills.tag_of(data, skill_id)
		if not tags.has(tag):
			tags.append(tag)
	for tag: String in tags:
		var skills: Array[Dictionary] = []
		for skill_id: String in Skills.for_tag(data, tag):
			var known: Variant = adventurer.skill_knowledge.get(skill_id)
			var row := {"name": str(Skills.def_of(data, skill_id).get("name", skill_id)),
				"state": Skills.state_of(adventurer, skill_id),
				"level": int((known as Dictionary)["level"]) if known is Dictionary else -1}
			# With what the clerk knows on (K6), how and when a proven one was proven.
			if SheetKnowledge.on(data.tuning):
				row["since"] = SheetKnowledge.since_words(known, data)
			skills.append(row)
		rows.append({"tag": data.tag_label(tag), "skills": skills})
	return {"skills": rows, "skills_heading": str(_words(data).get("skills", ""))}


## A line's row on the slip: the line in words, with "written" and its
## "index" where the clerk wrote it; with the facts on (K5) a blank line of
## the facts' (to_write, FactsToTags.writable) is an empty one, its rule and
## stake printed, never its tag or level; any other blank line has no row ({}).
static func _row(line: Dictionary, index: int, data: GameData, words: Dictionary, to_write: Array[String]) -> Dictionary:
	if str(line["shown"]) == Puzzle.BLANK:
		if not FactsToTags.writable(line, to_write):
			return {}
		var rule := str((words.get("rules", {}) as Dictionary).get(str(line["rule"]), line["rule"]))
		var stake := str((words.get("stakes", {}) as Dictionary).get(str(line["stake"]), line["stake"]))
		return {"empty": true, "index": index, "tag": "", "level": -1, "rule": rule, "stake": stake,
			"text": str((words.get("facts", {}) as Dictionary).get("empty_line", "")).format({"rule": rule, "stake": stake})}
	var row := _line_view(line, data, words)
	if bool(line.get(FactsToTags.WRITTEN, false)):
		row["written"] = true
		row["index"] = index
		row["tag_id"] = str(line["tag"])
	return row


## One line in words, from the clerk's side: its tag's name, its level (-1
## and "?" when the client did not give it), its rule and its stake.
static func _line_view(line: Dictionary, data: GameData, words: Dictionary) -> Dictionary:
	var hidden := str(line["shown"]) == Puzzle.LEVEL_HIDDEN
	var tag := data.tag_label(str(line["tag"]))
	var rule := str((words.get("rules", {}) as Dictionary).get(str(line["rule"]), line["rule"]))
	var stake := str((words.get("stakes", {}) as Dictionary).get(str(line["stake"]), line["stake"]))
	var level := str(words.get("level_hidden", "?")) if hidden else str(line["level"])
	return {"tag": tag, "level": -1 if hidden else int(line["level"]), "rule": rule, "stake": stake,
		"text": str(words.get("line", "{tag} {level}, {rule}, for {stake}")).format(
			{"tag": tag, "level": level, "rule": rule, "stake": stake})}


static func _words(data: GameData) -> Dictionary:
	return data.reports.get("puzzle", {})
