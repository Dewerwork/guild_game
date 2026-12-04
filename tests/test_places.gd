extends GutTest
## Places (TWN-3): one record per file in data/places/, checked by
## Places.validate with a plain message for each kind of mistake; the home
## town; and every one-record-per-file folder names its files by their ids.

const H := preload("res://tests/helpers.gd")


func _place(id: String, fields: Dictionary = {}) -> Dictionary:
	var out := {"id": id, "name": id.capitalize(), "kind": "district", "in": "", "home": false, "meets": 3, "about": "A place."}
	out.merge(fields, true)
	return out


func _problems(places: Array) -> Array[String]:
	return Places.validate(H.custom_data([], [], {}, {"places": places}))


func test_the_real_places_are_valid_and_thornwick_is_home() -> void:
	var data := GameData.load_default()
	assert_eq(Places.validate(data), [] as Array[String])
	assert_eq(str(data.home_place().get("id", "")), "thornwick")
	assert_eq(str(data.place_def("thornwick")["name"]), "Thornwick")
	var in_town := 0
	for place: Dictionary in data.places:
		if str(place["in"]) == "thornwick":
			in_town += 1
		assert_true(Places.lies_in(data, str(place["id"]), "thornwick"), "%s is in Thornwick" % place["id"])
	assert_eq(in_town, 12, "the twelve places of the town design")
	assert_false(Places.lies_in(data, "nowhere", "thornwick"))


func test_a_good_town_with_a_district_passes() -> void:
	assert_eq(_problems([_place("town", {"kind": "town", "home": true}), _place("docks", {"in": "town"})]),
		[] as Array[String])


func test_each_mistake_has_its_own_message() -> void:
	var town := _place("town", {"kind": "town", "home": true})
	var missing := _place("bare")
	missing.erase("about")
	assert_has(_problems([town, missing]), "Place bare is missing about.")
	assert_has(_problems([town, _place("odd", {"colour": "red"})]), "Place odd has an unknown field, colour.")
	assert_has(_problems([town, _place("town")]), "Place id town is used twice.")
	assert_has(_problems([town, _place("blank", {"name": ""})]), "Place blank needs a name.")
	assert_has(_problems([town, _place("moon", {"kind": "moon"})]),
		"Place moon is of kind moon; a place is one of town, district, building, wild.")
	assert_has(_problems([town, _place("lost", {"in": "nowhere"})]), "Place lost is in nowhere, which is not a place.")
	assert_has(_problems([town, _place("a", {"in": "b"}), _place("b", {"in": "a"})]), "Place a lies inside itself, by way of b.")
	assert_has(_problems([town, _place("maybe", {"home": "yes"})]), "Place maybe: home must be true or false.")
	for meets: Variant in [1, 7, 2.5, "four"]:
		assert_has(_problems([town, _place("table", {"meets": meets})]), "Place table: meets is a table size, a whole number from 2 to 6.")


func test_exactly_one_place_is_home() -> void:
	assert_has(_problems([_place("a"), _place("b")]), "Exactly one place must be home, the town the guild stands in; 0 are.")
	assert_has(_problems([_place("a", {"home": true}), _place("b", {"home": true})]),
		"Exactly one place must be home, the town the guild stands in; 2 are (a, b).")
	assert_eq(_problems([]), [] as Array[String], "no places at all is fine")
	assert_true(H.custom_data([], [], {}, {"places": []}).home_place().is_empty(), "no home without places")


func test_every_record_folder_names_its_files_by_their_ids() -> void:
	var data := GameData.load_default()
	for folder: String in ["quests", "cast", "staff", "places", "townsfolk"]:
		assert_true(data.record_files.has(folder), "%s was read from disk" % folder)
	assert_eq(data.record_files["quests"].size(), 48)
	assert_eq(data._validate_record_files(), [] as Array[String])


func test_a_file_not_named_by_its_id_is_reported() -> void:
	var dir := "user://test_places_records"
	DirAccess.make_dir_recursive_absolute(dir)
	var file := FileAccess.open(dir.path_join("wrong_name.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify({"id": "right_name"}))
	file.close()
	var data := H.custom_data([], [])
	var files: Array = []
	assert_eq(GameData.read_records(dir, files).size(), 1)
	data.record_files["places"] = files
	assert_eq(data._validate_record_files(),
		["data/places/wrong_name.json holds right_name; name each file by the id inside it (right_name.json)."] as Array[String])
	DirAccess.remove_absolute(dir.path_join("wrong_name.json"))
	DirAccess.remove_absolute(dir)


func test_a_missing_folder_reads_as_empty() -> void:
	var files: Array = []
	assert_eq(GameData.read_records("res://data/no_such_folder", files), [])
	assert_eq(files, [])
