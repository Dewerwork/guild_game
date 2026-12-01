extends GutTest
## The staff records in data/staff: every one loads and validates, and each
## of the five works in the room the Guild Staff doc gives them.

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
	assert_eq_deep(ids, ["hester_lune", "hugh_tallis", "jory_brask", "margery_thole", "thava_sorn"])
	assert_eq_deep(Staff.validate(data), [] as Array[String])


func test_every_record_has_every_voice_line_staff_need() -> void:
	for record: Dictionary in data.staff_defs:
		var voice: Dictionary = record["voice"]
		for key: String in Staff.VOICE_KEYS:
			assert_true(voice.has(key) and not (voice[key] as Array).is_empty(), "%s has a %s line" % [record["id"], key])


func test_each_works_in_their_own_room() -> void:
	var rooms := {"hester_lune": "magic", "hugh_tallis": "testing", "jory_brask": "yard", "margery_thole": "infirmary",
		"thava_sorn": "away"}
	for id: String in rooms:
		assert_eq(str(data.staff_def(id)["room"]), rooms[id], id)


func test_hester_lune_keeps_the_magic_room() -> void:
	var record := data.staff_def("hester_lune")
	assert_eq(record["name"], "Magister Hester Lune")
	assert_eq(record["signs_as"], "H. Lune")
	assert_eq(int(record["age"]), 168)
	assert_eq(int((record["proctor_skills"] as Dictionary)["font"]), 3)
	assert_eq(int((record["proctor_skills"] as Dictionary)["training_other_casters"]), 1)
	# Her four rules came with rooms stage 7.
	var rules: Array = (record["bias"] as Array).map(func(rule: Dictionary) -> String: return str(rule["rule"]))
	assert_eq_deep(rules, ["borrowed_power", "untutored_blood", "collegium", "folk_working"])
	var sim := Simulation.new(data, 3)
	var hester: Staff = sim.staff["hester_lune"]
	assert_eq(hester.room, "magic")
	assert_eq(hester.loyalty, 75)
	assert_eq(hester.trust, 50)
	assert_eq(hester.line("signature"), "H. Lune, Warden. Read, not guessed.")
	var listed: Array = sim.debug_view()["staff"].map(func(row: Dictionary) -> String: return str(row.get("name", "")))
	assert_true(listed.has("Magister Hester Lune"), "she shows in F3's staff list: %s" % str(listed))
