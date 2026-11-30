class_name GameData
extends RefCounted
## All content and numbers, loaded from the JSON files in data/.

const DATA_DIR := "res://data"
## Each conversation graph the game runs, by name, and the file it lives in.
const DIALOG_FILES := {
	"quest_intake": "res://data/dialog/quest_intake.json",
	"adventurer_talk": "res://data/dialog/adventurer_talk.json",
}

## Rank letters from weakest to strongest. A rank's number is its position + 1.
var ranks: Array[String] = []
## Demand tag ids, such as "heavy_combat".
var tags: Array[String] = []
## Tag id -> label shown on screen, such as "Heavy combat".
var tag_labels: Dictionary = {}
## Tag id -> the line a debriefing party uses when that tag was a hidden hazard.
var hazard_lines: Dictionary = {}
## Tag id -> Array of rumours a client may pass on about it, when the quest has none of its own.
var rumour_lines: Dictionary = {}
## Class name -> Array[String] of the tags it covers.
var classes: Dictionary = {}
var quests: Array[Dictionary] = []
var adventurers: Array[Dictionary] = []
## What an injured adventurer may say when you talk: {"hurt": [...], "badly_hurt": [...]}.
var injury_lines: Dictionary = {}
var tuning: Tuning = Tuning.new()
## Graph name -> DialogScript, one for each entry in DIALOG_FILES.
var dialogs: Dictionary = {}

var _quests_by_id: Dictionary = {}


static func load_default() -> GameData:
	return load_files(
		DATA_DIR.path_join("classes.json"),
		DATA_DIR.path_join("quests.json"),
		DATA_DIR.path_join("adventurers.json"),
		DATA_DIR.path_join("tuning.json"))


static func load_files(classes_path: String, quests_path: String, adventurers_path: String, tuning_path: String) -> GameData:
	var classes_doc: Variant = read_json(classes_path)
	var quests_doc: Variant = read_json(quests_path)
	var adventurers_doc: Variant = read_json(adventurers_path)
	var data := from_parts(
		classes_doc if classes_doc is Dictionary else {},
		_list_in(quests_doc, "quests", quests_path),
		_list_in(adventurers_doc, "adventurers", adventurers_path),
		Tuning.from_file(tuning_path))
	if adventurers_doc is Dictionary:
		data.injury_lines = (adventurers_doc as Dictionary).get("injury_lines", {})
	return data


## Builds data from already-parsed parts. Tests use this to supply their own quests.
## Without dialogs, the game's own graphs are loaded.
static func from_parts(classes_doc: Dictionary, quest_list: Array, adventurer_list: Array, tuning_value: Tuning,
		dialog_graphs: Dictionary = {}) -> GameData:
	var data := GameData.new()
	data.ranks.assign(classes_doc.get("ranks", []))
	var tag_doc: Dictionary = classes_doc.get("tags", {})
	for tag: String in tag_doc:
		data.tags.append(tag)
		var info: Dictionary = tag_doc[tag]
		data.tag_labels[tag] = str(info.get("label", tag))
		data.hazard_lines[tag] = str(info.get("hazard_line", ""))
		var rumours: Variant = info.get("rumours", [])
		data.rumour_lines[tag] = rumours if rumours is Array else []
	var class_doc: Dictionary = classes_doc.get("classes", {})
	for cls: String in class_doc:
		var covered: Array[String] = []
		covered.assign(class_doc[cls])
		data.classes[cls] = covered
	for quest: Variant in quest_list:
		data.quests.append(quest)
		data._quests_by_id[str(quest["id"])] = quest
	for adventurer: Variant in adventurer_list:
		data.adventurers.append(adventurer)
	data.tuning = tuning_value
	data.dialogs = dialog_graphs if not dialog_graphs.is_empty() else load_dialogs()
	return data


static func load_dialogs() -> Dictionary:
	var out := {}
	for graph_name: String in DIALOG_FILES:
		out[graph_name] = DialogScript.from_file(DIALOG_FILES[graph_name])
	return out


## The SPEC of the context that runs each graph, for validation.
static func dialog_spec(graph_name: String) -> Dictionary:
	match graph_name:
		"quest_intake":
			return Interview.SPEC
		"adventurer_talk":
			return AdventurerChat.SPEC
	return {}


static func read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		push_error("Data file not found: %s" % path)
		return null
	var json := JSON.new()
	var error := json.parse(FileAccess.get_file_as_string(path))
	if error != OK:
		push_error("%s, line %d: %s" % [path, json.get_error_line(), json.get_error_message()])
		return null
	return json.data


static func _list_in(doc: Variant, key: String, path: String) -> Array:
	if doc is Dictionary and (doc as Dictionary).get(key) is Array:
		return doc[key]
	push_error("%s should hold an object with a \"%s\" list." % [path, key])
	return []


func rank_value(letter: String) -> int:
	var index := ranks.find(letter)
	if index < 0:
		push_error("Unknown rank: %s" % letter)
		return 0
	return index + 1


func rank_letter(value: int) -> String:
	if value < 1 or value > ranks.size():
		push_error("Rank number out of range: %d" % value)
		return "?"
	return ranks[value - 1]


func class_covers(cls: String, tag: String) -> bool:
	return classes.has(cls) and (classes[cls] as Array).has(tag)


func quest_def(id: String) -> Dictionary:
	return _quests_by_id.get(id, {})


func tag_label(tag: String) -> String:
	return str(tag_labels.get(tag, tag))


## Checks that every file refers only to ranks, tags, and classes that exist,
## and that every field the simulation reads is present. Returns the problems found.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if ranks.is_empty():
		problems.append("classes.json lists no ranks.")
	if tags.is_empty():
		problems.append("classes.json lists no tags.")
	for cls: String in classes:
		for tag: String in classes[cls]:
			if not tags.has(tag):
				problems.append("Class %s covers unknown tag %s." % [cls, tag])
	var quest_fields := ["id", "title", "client_text", "claimed_rank", "true_rank", "visible_tags",
		"hidden_hazards", "party_size", "distance_days", "work_days", "reward", "deadline_days"]
	var seen_ids: Dictionary = {}
	for quest: Dictionary in quests:
		var label := str(quest.get("id", "?"))
		for field: String in quest_fields:
			if not quest.has(field):
				problems.append("Quest %s is missing %s." % [label, field])
		if seen_ids.has(label):
			problems.append("Quest id %s is used twice." % label)
		seen_ids[label] = true
		for field: String in ["claimed_rank", "true_rank"]:
			if not ranks.has(str(quest.get(field, ""))):
				problems.append("Quest %s has an unknown %s." % [label, field])
		for field: String in ["visible_tags", "hidden_hazards"]:
			for tag: Variant in quest.get(field, []):
				if not tags.has(str(tag)):
					problems.append("Quest %s lists unknown tag %s in %s." % [label, tag, field])
		for tag: Variant in quest.get("hidden_hazards", []):
			if (quest.get("visible_tags", []) as Array).has(tag):
				problems.append("Quest %s lists %s as both visible and hidden." % [label, tag])
		var client: Variant = quest.get("client")
		if not client is Dictionary or str((client as Dictionary).get("name", "")).is_empty() \
				or str((client as Dictionary).get("about", "")).is_empty():
			problems.append("Quest %s needs a client with a name and an about." % label)
		var rumours: Variant = quest.get("rumours", {})
		if not rumours is Dictionary:
			problems.append("Quest %s: rumours must be an object of tag -> line." % label)
		else:
			for tag: Variant in rumours:
				if not tags.has(str(tag)):
					problems.append("Quest %s has a rumour about unknown tag %s." % [label, tag])
				elif (quest.get("visible_tags", []) as Array).has(tag):
					problems.append("Quest %s has a rumour about %s, which the slip already shows." % [label, tag])
	for tag: String in tags:
		if (rumour_lines.get(tag, []) as Array).is_empty():
			problems.append("classes.json has no rumours for %s." % tag)
	for key: String in ["hurt", "badly_hurt"]:
		if (injury_lines.get(key, []) as Array).is_empty():
			problems.append("adventurers.json has no injury_lines for %s." % key)
	var adventurer_fields := ["id", "name", "class", "true_rank", "claimed_rank", "greetings", "goodbyes", "hints"]
	for adventurer: Dictionary in adventurers:
		var label := str(adventurer.get("id", "?"))
		for field: String in adventurer_fields:
			if not adventurer.has(field):
				problems.append("Adventurer %s is missing %s." % [label, field])
		if not classes.has(str(adventurer.get("class", ""))):
			problems.append("Adventurer %s has an unknown class." % label)
		for field: String in ["claimed_rank", "true_rank"]:
			if not ranks.has(str(adventurer.get(field, ""))):
				problems.append("Adventurer %s has an unknown %s." % [label, field])
	for graph_name: String in DIALOG_FILES:
		if not dialogs.has(graph_name):
			problems.append("The %s conversation is not loaded." % graph_name)
			continue
		problems.append_array((dialogs[graph_name] as DialogScript).validate(dialog_spec(graph_name), tuning))
	return problems
