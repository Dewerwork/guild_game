extends GutTest
## No content id in code (game-scope 5.2): nothing in sim/ or ui/ names a
## particular adventurer, member of staff, quest, place or townsperson, by id
## or by name, in a string or in the name of a variable or function. The few
## conditions, treatments, talents, drills, twists and test formats the rules
## do rely on are listed, with why, in sim/content_hooks.gd, and nowhere else.
## Comments may say who a rule was written for; tests and tools are free to
## name anyone.

const DIRS: Array[String] = ["res://sim", "res://ui"]
## Words in code that only happen to match a content id.
const SAME_WORDS := {
	"panel": "Godot's name for a panel's style, in the screen's code; also a test format",
	"wall": "a spot in the clerk's room; also a test format",
	"washstand": "a shape the item art can paint; also a furnishing",
	"mentor": "a kind of relationship; also the talent, which is a listed hook",
	"paper": "a report's paper; also a test format, which is a listed hook",
	"rest": "a promise and an order of rest; also the treatment, which is a listed hook",
}
## Names that are also ordinary words in code.
const COMMON_NAMES := {
	"Kit": "gear is kit",
	"Sister": "a title anyone may have",
	"Magister": "a title anyone may have",
}
## Identifiers that still carry a name, each with why and until when.
const NAMED_IDENTIFIERS := {
	"hester_purse": "saved state and a tuning key (wards.hester_purse); renamed with the save format in phase 2",
}

var _data: GameData
## [file, line number, text] for every string in the code, and [file, line
## number, code with strings and comments blanked] for every line.
var _strings: Array = []
var _code: Array = []


func before_all() -> void:
	_data = GameData.load_default()
	for dir: String in DIRS:
		_read_dir(dir)


func _read_dir(dir: String) -> void:
	for file_name: String in DirAccess.get_files_at(dir):
		if file_name.ends_with(".gd"):
			_read_file(dir.path_join(file_name))
	for sub: String in DirAccess.get_directories_at(dir):
		_read_dir(dir.path_join(sub))


## Splits each line into its strings and its code, leaving out comments.
func _read_file(path: String) -> void:
	var number := 0
	for line: String in FileAccess.get_file_as_string(path).split("\n"):
		number += 1
		var code := ""
		var text := ""
		var quote := ""
		var i := 0
		while i < line.length():
			var c := line[i]
			if quote.is_empty():
				if c == "#":
					break
				if c == "\"" or c == "'":
					quote = c
					text = ""
				else:
					code += c
			elif c == "\\":
				text += line.substr(i, 2)
				i += 1
			elif c == quote:
				quote = ""
				_strings.append([path, number, text])
				code += " "
			else:
				text += c
			i += 1
		_code.append([path, number, code])


## Every id of the kinds code must never name.
func _people_and_places() -> Dictionary:
	var ids := {}
	for adventurer: Dictionary in _data.adventurers:
		ids[str(adventurer["id"])] = "adventurer"
	for record: Dictionary in _data.staff_defs:
		ids[str(record["id"])] = "member of staff"
		var returning: Variant = record.get("returning", {})
		if returning is Dictionary and (returning as Dictionary).has("id"):
			ids[str(returning["id"])] = "adventurer"
	for quest: Dictionary in _data.quests:
		ids[str(quest["id"])] = "quest"
	for place: Dictionary in _data.places:
		ids[str(place["id"])] = "place"
	for person: Dictionary in _data.townsfolk:
		ids[str(person["id"])] = "townsperson"
	return ids


## Every name code must never write: whole names, and the single names
## people go by.
func _names() -> Dictionary:
	var names := {}
	for adventurer: Dictionary in _data.adventurers:
		names[str(adventurer["name"])] = true
		names[str(adventurer["name"]).get_slice(" ", 0)] = true
	for record: Dictionary in _data.staff_defs:
		for field: String in ["name", "short_name", "called", "signs_as"]:
			if record.has(field):
				names[str(record[field])] = true
		for word: String in str(record["name"]).split(" "):
			names[word] = true
		var returning: Variant = record.get("returning", {})
		if returning is Dictionary and (returning as Dictionary).has("name"):
			names[str(returning["name"])] = true
	for quest: Dictionary in _data.quests:
		names[str((quest.get("client", {}) as Dictionary).get("name", ""))] = true
	for place: Dictionary in _data.places:
		names[str(place["name"])] = true
	for person: Dictionary in _data.townsfolk:
		names[str(person["name"])] = true
	names.erase("")
	for common: String in COMMON_NAMES:
		names.erase(common)
	return names


func _hook_kinds() -> Dictionary:
	return {"conditions": _data.conditions, "treatments": _data.treatments, "talents": _data.talents,
		"drills": _data.drills, "twists": _data.drill_twists, "tests": _data.tests, "fixtures": _data.fixtures,
		"items": _data.items, "furnishings": _data.furnishings, "exams": _ids_of(_data.exams), "traders": _ids_of(_data.traders)}


func _ids_of(records: Array) -> Dictionary:
	var out := {}
	for record: Dictionary in records:
		out[str(record.get("id", ""))] = true
	out.erase("")
	return out


func _at(entry: Array) -> String:
	return "%s:%d" % [str(entry[0]).trim_prefix("res://"), int(entry[1])]


func test_the_code_was_read() -> void:
	assert_gt(_strings.size(), 5000, "strings found in sim/ and ui/")
	assert_gt(_people_and_places().size(), 70)


func test_no_string_is_the_id_of_a_person_a_quest_or_a_place() -> void:
	var ids := _people_and_places()
	var found: Array[String] = []
	for entry: Array in _strings:
		if ids.has(entry[2]):
			found.append("%s names the %s %s" % [_at(entry), ids[entry[2]], entry[2]])
	assert_eq(found, [] as Array[String], "find them by post, flag or tag, or move the rule onto their record")


func test_no_string_writes_a_persons_or_a_places_name() -> void:
	var names := _names()
	var word := RegEx.new()
	var found: Array[String] = []
	for entry: Array in _strings:
		var text := str(entry[2])
		for written: String in names:
			if not text.contains(written):
				continue
			word.compile("(^|[^A-Za-z])%s($|[^A-Za-z])" % written.replace(".", "\\."))
			if word.search(text) != null:
				found.append("%s writes \"%s\"" % [_at(entry), written])
	assert_eq(found, [] as Array[String], "take the name from their record")


func test_every_other_content_id_in_code_is_a_listed_hook() -> void:
	var kinds := _hook_kinds()
	var found: Array[String] = []
	var used := {}
	for entry: Array in _strings:
		var text := str(entry[2])
		if str(entry[0]).ends_with("sim/content_hooks.gd"):
			continue
		for kind: String in kinds:
			if not (kinds[kind] as Dictionary).has(text):
				continue
			if (ContentHooks.HOOKS.get(kind, {}) as Dictionary).has(text):
				used["%s %s" % [kind, text]] = true
			elif not SAME_WORDS.has(text):
				found.append("%s names the %s %s" % [_at(entry), kind.trim_suffix("s"), text])
	assert_eq(found, [] as Array[String], "give the record a flag the rule can ask for, or list it in sim/content_hooks.gd with why")
	var unused: Array[String] = []
	for kind: String in ContentHooks.HOOKS:
		for id: String in ContentHooks.HOOKS[kind]:
			if not used.has("%s %s" % [kind, id]):
				unused.append("%s %s" % [kind, id])
	assert_eq(unused, [] as Array[String], "listed in sim/content_hooks.gd but no longer used in code: take them off the list")
	assert_eq(ContentHooks.validate(_data), [] as Array[String])


func test_no_identifier_is_named_after_someone() -> void:
	var parts := {}
	for record: Dictionary in _data.staff_defs:
		for word: String in str(record["id"]).split("_"):
			parts[word] = true
	for adventurer: Dictionary in _data.adventurers:
		if int(adventurer.get("arrives_day", 0)) > 0:
			for word: String in str(adventurer["id"]).split("_"):
				parts[word] = true
	for common: String in COMMON_NAMES:
		parts.erase(common.to_lower())
	var identifier := RegEx.new()
	identifier.compile("[A-Za-z_][A-Za-z0-9_]*")
	var found := {}
	for entry: Array in _code:
		for hit: RegExMatch in identifier.search_all(str(entry[2])):
			var name := hit.get_string()
			if NAMED_IDENTIFIERS.has(name):
				continue
			for part: String in name.to_lower().split("_", false):
				if parts.has(part) and not found.has(name):
					found[name] = _at(entry)
	var listed: Array[String] = []
	for name: String in found:
		listed.append("%s at %s" % [name, found[name]])
	assert_eq(listed, [] as Array[String], "name it for the post or the job, not the person")


func test_no_staff_move_is_fired_by_name_from_code() -> void:
	var found: Array[String] = []
	for entry: Array in _code:
		if str(entry[0]).begins_with("res://sim") and (str(entry[2]).contains(".move( )") or str(entry[2]).contains(".add_count( )")):
			found.append(_at(entry))
	assert_eq(found, [] as Array[String], "tell the staff what happened (StaffReactions); their record decides the move")
