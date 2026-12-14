class_name PuzzleView
extends RefCounted
## What the screen shows of the dispatch puzzle (K1; brief 6.5; redesign 2):
## a slip's lines, the cover of the people at the counter as the clerk's
## files have them, and the skills on a file. Each is empty with the puzzle
## off, so the views are what they were.
##
## Only what the clerk can read: each line at the level the slip asks
## (Puzzle.as_asked, the client's estimate), never its truth; a blank line
## (a hidden hazard, a road's own trouble) is not on the slip at all, and how
## a missing line shows is K5's; a line whose level the client did not give
## shows "?" and never its level, nor how short anyone is of it. No chance
## and no roll is shown anywhere. Once a party has debriefed the job with
## the beats on (K4), the slip shows it as they found it: every line, at its
## true level (Beats.as_known), under its own heading.
## The words are data/reports/puzzle.json's.


## The slip's lines and party limits, for Simulation.quest_view to merge:
## {"puzzle": {"lines": [{"tag", "level" (-1 when not given), "rule",
## "stake", "text"}], "party_min", "party_max", "party_text", "heading" (only
## as the party found it)}}.
static func slip(quest: Quest, data: GameData) -> Dictionary:
	if not Puzzle.on(data.tuning):
		return {}
	var block := Puzzle.of(quest, data)
	var words := _words(data)
	var lines: Array[Dictionary] = []
	for line: Dictionary in Beats.as_known(quest, block["tags"], data):
		if str(line["shown"]) != Puzzle.BLANK:
			lines.append(_line_view(line, data, words))
	var out := {"lines": lines, "party_min": int(block["party_min"]), "party_max": int(block["party_max"]),
		"party_text": str(words.get("party", "")).format({"least": block["party_min"], "most": block["party_max"]})}
	if Beats.found(quest, data):
		out["heading"] = str(words.get("found", ""))
	return {"puzzle": out}


## The cover of a slip's lines by the people at the counter, as the clerk's
## files have them (Cover.of, known), for the dispatch form: {"lines": [the
## slip's line with "state" ("covered", "short", "nobody" or "unknown"),
## "short", "unproven", "cover" (the state in words) and, with a kit (K2),
## "items" (the names of the pieces the line uses)], "gauge": {"short",
## "unproven", "text"}}. Empty with the puzzle off or for a quest not posted.
static func cover(quest: Quest, members: Array[Adventurer], data: GameData, kit: Array[Dictionary] = []) -> Dictionary:
	if quest == null or not Puzzle.on(data.tuning):
		return {}
	var words := _words(data)
	var cover_words: Dictionary = words.get("cover", {})
	var shown: Array[Dictionary] = []
	for line: Dictionary in Beats.as_known(quest, Puzzle.of(quest, data)["tags"], data):
		if str(line["shown"]) != Puzzle.BLANK:
			shown.append(line)
	var covered := Cover.of(shown, members, data, true, [], kit)
	var lines: Array[Dictionary] = []
	for each: Dictionary in covered:
		var row := _line_view(each, data, words)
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
	var gauge_words: Dictionary = words.get("gauge", {})
	var parts: Array[String] = []
	if members.is_empty():
		parts.append(str(gauge_words.get("nobody", "")))
	else:
		parts.append(str(gauge_words.get("covered" if int(gauge["short"]) == 0 else "short", "")).format(gauge))
		if int(gauge["unproven"]) > 0:
			parts.append(str(gauge_words.get("unproven", "")).format(gauge))
	return {"lines": lines, "gauge": {"short": int(gauge["short"]), "unproven": int(gauge["unproven"]),
		"text": " ".join(parts)}}


## cover() for the people at the counter, by id, with the armoury's pieces
## ticked for them (Simulation.cover_view): those the desk has read (K3).
static func at_counter(sim: Simulation, quest_id: String, member_ids: Array[String], kit_uids: Array[int] = []) -> Dictionary:
	var members: Array[Adventurer] = []
	for member_id: String in member_ids:
		var adventurer := sim.find_adventurer(member_id)
		if adventurer != null:
			members.append(adventurer)
	return cover(sim.quests.get(quest_id), members, sim.data, Enchant.known_only(Enchant.kit_of_uids(sim, kit_uids)))


## A file's skills for Simulation.adventurer_view to merge: {"skills":
## [{"tag", "skills": [{"name", "state" ("proven", "claimed" or "blank"),
## "level" (-1 when blank)}]}]}, a row for each tag, its three skills in the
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
			skills.append({"name": str(Skills.def_of(data, skill_id).get("name", skill_id)),
				"state": Skills.state_of(adventurer, skill_id),
				"level": int((known as Dictionary)["level"]) if known is Dictionary else -1})
		rows.append({"tag": data.tag_label(tag), "skills": skills})
	return {"skills": rows, "skills_heading": str(_words(data).get("skills", ""))}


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
