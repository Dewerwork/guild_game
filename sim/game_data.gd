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
## Item id -> its definition from items.json: gear to lend, consumables to hand
## out, and loot parties bring back.
var items: Dictionary = {}
## Item category id -> label, such as "hides" -> "Hides and horn".
var item_categories: Dictionary = {}
## Tag id -> Array of loot item ids a party may bring back from a quest with that tag.
var loot_tables: Dictionary = {}
## Item ids the guild's armoury holds on day 1.
var starting_armoury: Array[String] = []
## The tradespeople who visit the desk, as written in traders.json.
var traders: Array[Dictionary] = []
## What adventurers say when they come to the counter: {"asks": {...}, "answers": {...}}.
var request_lines: Dictionary = {}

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
## Without dialogs, the game's own graphs are loaded. Without extras, the
## game's own items, traders, and request lines are loaded; extras may hold
## "items", "traders" and "requests" documents to use instead.
static func from_parts(classes_doc: Dictionary, quest_list: Array, adventurer_list: Array, tuning_value: Tuning,
		dialog_graphs: Dictionary = {}, extras: Dictionary = {}) -> GameData:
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
	data._load_items(extras.get("items", read_json(DATA_DIR.path_join("items.json"))))
	var traders_doc: Variant = extras.get("traders", read_json(DATA_DIR.path_join("traders.json")))
	if traders_doc is Dictionary and (traders_doc as Dictionary).get("traders") is Array:
		for trader: Variant in traders_doc["traders"]:
			data.traders.append(trader)
	var requests_doc: Variant = extras.get("requests", read_json(DATA_DIR.path_join("requests.json")))
	data.request_lines = requests_doc if requests_doc is Dictionary else {}
	return data


func _load_items(doc: Variant) -> void:
	if not doc is Dictionary:
		return
	for item: Variant in (doc as Dictionary).get("items", []):
		items[str(item["id"])] = item
	item_categories = (doc as Dictionary).get("categories", {})
	var tables: Variant = (doc as Dictionary).get("loot", {})
	if tables is Dictionary:
		for tag: Variant in tables:
			var ids: Array[String] = []
			ids.assign(tables[tag])
			loot_tables[str(tag)] = ids
	starting_armoury.assign((doc as Dictionary).get("starting_armoury", []))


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


func _validate_items() -> Array[String]:
	var problems: Array[String] = []
	if items.is_empty():
		problems.append("items.json lists no items.")
	var item_fields := ["id", "name", "kind", "category", "value", "helps", "bonus", "soak", "description"]
	for id: String in items:
		var item: Dictionary = items[id]
		for field: String in item_fields:
			if not item.has(field):
				problems.append("Item %s is missing %s." % [id, field])
		if not ["gear", "consumable", "loot"].has(str(item.get("kind", ""))):
			problems.append("Item %s has an unknown kind." % id)
		if not item_categories.has(str(item.get("category", ""))):
			problems.append("Item %s has an unknown category." % id)
		if int(item.get("value", 0)) <= 0:
			problems.append("Item %s needs a value above 0." % id)
		for tag: Variant in item.get("helps", []):
			if not tags.has(str(tag)):
				problems.append("Item %s helps with unknown tag %s." % [id, tag])
	for tag: String in tags:
		var table: Array = loot_tables.get(tag, [])
		if table.is_empty():
			problems.append("items.json has no loot for %s." % tag)
		for item_id: String in table:
			if str(item_def(item_id).get("kind", "")) != "loot":
				problems.append("Loot for %s lists %s, which is not a loot item." % [tag, item_id])
	for item_id: String in starting_armoury:
		if not items.has(item_id) or str(item_def(item_id)["kind"]) == "loot":
			problems.append("The starting armoury lists %s, which is not gear or a consumable." % item_id)
	return problems


func _validate_traders() -> Array[String]:
	var problems: Array[String] = []
	if traders.is_empty():
		problems.append("traders.json lists no traders.")
	for trader: Dictionary in traders:
		var label := str(trader.get("id", "?"))
		for field: String in ["id", "name", "trade", "standing", "buys", "sells", "greetings"]:
			if not trader.has(field):
				problems.append("Trader %s is missing %s." % [label, field])
		for category: Variant in trader.get("buys", {}):
			if not item_categories.has(str(category)):
				problems.append("Trader %s buys unknown category %s." % [label, category])
		for entry: Variant in trader.get("sells", []):
			var item_id := str((entry as Dictionary).get("item", ""))
			if not items.has(item_id) or str(item_def(item_id)["kind"]) == "loot":
				problems.append("Trader %s sells %s, which is not gear or a consumable." % [label, item_id])
		for attitude: String in Market.ATTITUDES:
			if ((trader.get("greetings", {}) as Dictionary).get(attitude, []) as Array).is_empty():
				problems.append("Trader %s has no %s greetings." % [label, attitude])
	return problems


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


func item_def(id: String) -> Dictionary:
	return items.get(id, {})


func item_name(id: String) -> String:
	return str(item_def(id).get("name", id))


func trader_def(id: String) -> Dictionary:
	for trader: Dictionary in traders:
		if str(trader["id"]) == id:
			return trader
	return {}


## The lines adventurers use at the counter: section "asks" or "answers", then the key.
func request_line_list(section: String, key: String) -> Array:
	return (request_lines.get(section, {}) as Dictionary).get(key, [])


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
		for field: String in ["morale", "loyalty"]:
			if adventurer.has(field) and (int(adventurer[field]) < 0 or int(adventurer[field]) > 100):
				problems.append("Adventurer %s has a %s outside 0 to 100." % [label, field])
	problems.append_array(_validate_items())
	problems.append_array(_validate_traders())
	for section: String in ["asks", "answers"]:
		var keys: Array = ["slip", "work", "talk", "quit", "left"] if section == "asks" \
			else ["accept", "beneath", "beyond", "refused_kind", "refused_sore", "talk_brushed_off", "let_go"]
		for key: String in keys:
			if request_line_list(section, key).is_empty():
				problems.append("requests.json has no %s lines for %s." % [section, key])
	for graph_name: String in DIALOG_FILES:
		if not dialogs.has(graph_name):
			problems.append("The %s conversation is not loaded." % graph_name)
			continue
		problems.append_array((dialogs[graph_name] as DialogScript).validate(dialog_spec(graph_name), tuning))
	return problems
