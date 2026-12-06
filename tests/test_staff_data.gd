extends GutTest
## The staff records in data/staff: every one loads and validates, each of
## the five works in the room the Guild Staff doc gives them, and each agrees
## with their sheet in docs/staff (R8): at a glance, temperament, attributes,
## field skills, fighting skills, regard, what moves them, and their arc.

const H := preload("res://tests/helpers.gd")

var data: GameData


func before_all() -> void:
	data = H.content_data()


func test_every_staff_record_loads_and_validates() -> void:
	var ids: Array[String] = []
	for record: Dictionary in data.staff_defs:
		ids.append(str(record["id"]))
		var member := Staff.from_def(record)
		assert_false(member.name.is_empty(), "%s has a name" % record["id"])
		assert_false(member.line("signature").is_empty(), "%s signs their reports" % record["id"])
	ids.sort()
	assert_eq_deep(ids, ["hugh_tallis", "jory_brask", "margery_thole", "mirabel_lune", "thava_sorn"])
	assert_eq_deep(Staff.validate(data), [] as Array[String])


func test_every_record_has_every_voice_line_staff_need() -> void:
	for record: Dictionary in data.staff_defs:
		var voice: Dictionary = record["voice"]
		for key: String in Staff.VOICE_KEYS:
			assert_true(voice.has(key) and not (voice[key] as Array).is_empty(), "%s has a %s line" % [record["id"], key])


func test_each_works_in_their_own_room() -> void:
	var rooms := {"mirabel_lune": "magic", "hugh_tallis": "testing", "jory_brask": "yard", "margery_thole": "infirmary",
		"thava_sorn": "away"}
	for id: String in rooms:
		assert_eq(str(data.staff_def(id)["room"]), rooms[id], id)


func test_mirabel_lune_keeps_the_magic_room() -> void:
	var record := data.staff_def("mirabel_lune")
	assert_eq(record["name"], "Magister Mirabel Lune")
	assert_eq(record["signs_as"], "M. Lune")
	assert_eq(int(record["age"]), 168)
	assert_eq(int((record["proctor_skills"] as Dictionary)["font"]), 3)
	assert_eq(int((record["proctor_skills"] as Dictionary)["training_other_casters"]), 1)
	# Her four rules came with rooms stage 7.
	var rules: Array = (record["bias"] as Array).map(func(rule: Dictionary) -> String: return str(rule["rule"]))
	assert_eq_deep(rules, ["borrowed_power", "untutored_blood", "collegium", "folk_working"])
	var sim := Simulation.new(data, 3)
	var mirabel: Staff = sim.staff["mirabel_lune"]
	assert_eq(mirabel.room, "magic")
	assert_eq(mirabel.loyalty, 75)
	assert_eq(mirabel.trust, 50)
	assert_eq(mirabel.line("signature"), "M. Lune, Warden. Read, not guessed.")
	var listed: Array = sim.debug_view()["staff"].map(func(row: Dictionary) -> String: return str(row.get("name", "")))
	assert_true(listed.has("Magister Mirabel Lune"), "she shows in F3's staff list: %s" % str(listed))


const STAFF: Array[String] = ["margery_thole", "jory_brask", "hugh_tallis", "mirabel_lune", "thava_sorn"]
const SKILLS := {"Medicine": "medicine", "Perception": "perception", "Lore": "lore", "Persuasion": "persuasion",
	"Animal handling": "animal_handling", "Survival": "survival", "Deception": "deception", "Athletics": "athletics",
	"Locks and devices": "locks_and_devices", "Stealth": "stealth"}


func test_no_dashes_in_the_staff_sheets() -> void:
	for id: String in STAFF:
		for path: String in ["res://data/staff/%s.json" % id, "res://docs/staff/%s.md" % id]:
			var text := FileAccess.get_file_as_string(path)
			assert_false(text.is_empty(), "%s exists" % path)
			assert_false(text.contains("\u2014") or text.contains("\u2013"), "%s has no em or en dashes" % path)


func test_each_sheet_agrees_with_its_record() -> void:
	for id: String in STAFF:
		var record := data.staff_def(id)
		var path := "res://docs/staff/%s.md" % id
		var glance := _table(path, "At a glance")
		assert_eq(glance.get("People", []), [str(record["people"])], "%s: people" % id)
		assert_eq(glance.get("Age", []), [str(int(record["age"]))], "%s: age" % id)
		assert_eq(glance.get("Post", []), [str(record["post"])], "%s: post" % id)
		for key: String in ["loyalty", "morale", "trust", "liking"]:
			var words: Array = glance.get("Starting %s" % key, [""])
			assert_eq(_lead(str(words[0])), int(record["start"][key]), "%s: starting %s" % [id, key])
		var temperament := _table(path, "Temperament")
		for trait_name: Variant in record["temperament"]:
			assert_eq(_lead(str(temperament[str(trait_name).capitalize()][0])), int(record["temperament"][trait_name]),
				"%s: %s" % [id, trait_name])
		assert_eq(temperament.size(), (record["temperament"] as Dictionary).size())
		var attributes := _table(path, "Attributes")
		for attribute: Variant in record["attributes"]:
			assert_eq(_lead(str(attributes[str(attribute).capitalize()][0])), int(record["attributes"][attribute]),
				"%s: %s" % [id, attribute])
		var skills := _table(path, "Field skills")
		assert_eq(skills.size(), 10, "%s rates every field skill" % id)
		for skill_name: Variant in skills:
			assert_eq(int(record["field_skills"][SKILLS[skill_name]]), _lead(str(skills[skill_name][0])), "%s: %s" % [id, skill_name])
		var regard := _table(path, "Regard for the cast")
		assert_eq(regard.size(), 12, "%s regards all twelve" % id)
		for person: Variant in regard:
			var cast_id := str(person).to_lower().replace(" ", "_")
			assert_eq(int(record["regard"][cast_id]), _lead(str(regard[person][0])), "%s: regard for %s" % [id, person])
		var staff_regard := _table(path, "Regard for the staff")
		assert_eq(staff_regard.size(), 4, "%s regards the other four" % id)
		assert_eq((record["staff_regard"] as Dictionary).size(), 4)
		var moves := _table(path, "What moves %s" % ("her" if id in ["margery_thole", "mirabel_lune", "thava_sorn"] else "him"))
		var rows: Array = record["what_moves"]
		assert_eq(moves.size(), rows.size(), "%s: every row of what moves them" % id)
		for row: Dictionary in rows:
			var cells: Array = moves.get(str(row["event"]), [])
			assert_false(cells.is_empty(), "%s: the row \"%s\" is on the sheet" % [id, row["event"]])
			if cells.is_empty() or row.has("trust_words"):
				continue
			var move: Dictionary = record["moves"].get(str(row["move"]), {})
			for i: int in range(3):
				var key: String = ["loyalty", "morale", "trust"][i]
				assert_eq(int(move.get(key, 0)), _lead(str(cells[i])), "%s: %s, %s" % [id, row["event"], key])
		var arc := _numbered(path, "Story arc")
		var titles: Array = (record["arc"] as Array).map(func(beat: Dictionary) -> String: return str(beat["title"]))
		for beat_title: String in arc:
			assert_true(titles.has(beat_title), "%s: the beat \"%s\" is in the record" % [id, beat_title])


func test_jory_and_thava_still_fight() -> void:
	assert_eq(int(data.staff_def("jory_brask")["fighting"]["skills"]["heavy_combat"]), 3)
	assert_eq(int(data.staff_def("thava_sorn")["fighting"]["skills"]["flying"]), 3)
	assert_false(data.staff_def("hugh_tallis").has("fighting"))
	assert_eq(int(data.staff_def("mirabel_lune")["arcane"]["rating"]), 3)


## Row label -> the other cells, from the table under the heading.
func _table(path: String, heading: String) -> Dictionary:
	var out := {}
	var inside := false
	for line: String in FileAccess.get_file_as_string(path).split("\n"):
		if line.begins_with("#"):
			if inside:
				break
			inside = line.trim_prefix("#").trim_prefix("#").trim_prefix("#").strip_edges() == heading
			continue
		if not inside or not line.begins_with("|"):
			continue
		var cells: Array = Array(line.strip_edges().trim_prefix("|").trim_suffix("|").split("|")).map(
			func(cell: String) -> String: return cell.strip_edges())
		if str(cells[0]).begins_with("---") or str(cells[0]) in ["Field", "Trait", "Attribute", "Skill", "With", "Event"]:
			continue
		out[str(cells[0])] = cells.slice(1)
	return out


## The bold titles of a numbered list under the heading.
func _numbered(path: String, heading: String) -> Array[String]:
	var out: Array[String] = []
	var inside := false
	for line: String in FileAccess.get_file_as_string(path).split("\n"):
		if line.begins_with("#"):
			if inside:
				break
			inside = line.trim_prefix("#").trim_prefix("#").strip_edges() == heading
			continue
		if inside and line.begins_with("1. **"):
			out.append(line.trim_prefix("1. **").get_slice("**", 0).trim_suffix("."))
	return out


## The number a cell starts with, with the sheet's minus sign; 0 if empty.
func _lead(cell: String) -> int:
	var text := cell.replace("\u2212", "-").strip_edges()
	var digits := ""
	for i: int in range(text.length()):
		var c := text[i]
		if (c == "-" or c == "+") and digits.is_empty():
			digits += c
		elif c >= "0" and c <= "9":
			digits += c
		else:
			break
	return int(digits) if digits.length() > 0 and digits != "-" and digits != "+" else 0

