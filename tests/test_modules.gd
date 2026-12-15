extends GutTest
## The module map (tests/modules.json) places every file, so that a change to
## any of them runs the tests it should; and the selection that reads it
## (tools/test_selection.gd) picks what it says it does. tools/run_tests.gd
## runs only what the selection picks, so a file the map leaves out would
## run every test, and a test it leaves out would never run on its own.
##
## When this fails for a new file or test, add it to the module it belongs to
## in tests/modules.json: a test to the module's "tests", anything else to
## its "sources". A new tuning section goes in the "tuning" of the modules
## whose tests depend on it.

const Selection := preload("res://tools/test_selection.gd")
## Every folder whose files must have a place in the map.
const PLACED: Array[String] = ["sim", "ui", "tools", "data", "art", "tests", "tests_slow"]
## Folders scanned only to check that every glob matches a file.
const ALSO_SCANNED: Array[String] = ["docs", "addons"]

var _project: Dictionary


func before_all() -> void:
	_project = Selection.load_project()


func test_the_map_reads() -> void:
	var modules: Dictionary = _project["map"].get("modules", {})
	assert_gt(modules.size(), 10, "tests/modules.json reads, with its modules")
	for name: String in modules:
		var module: Dictionary = modules[name]
		assert_false(str(module.get("about", "")).is_empty(), "module %s says what it is about" % name)
		assert_false((module.get("tests", []) as Array).is_empty(), "module %s has tests" % name)
		assert_false((module.get("sources", []) as Array).is_empty() and (module.get("catch_all", []) as Array).is_empty(),
			"module %s has sources" % name)


func test_every_test_script_is_in_a_module() -> void:
	var listed := {}
	for test: String in _every_listed_test():
		listed[test] = true
	var left_out: Array[String] = []
	for test: String in _project["tests"]:
		if not listed.has(test):
			left_out.append(test)
	assert_eq(left_out, [] as Array[String], "add these to a module's tests in tests/modules.json")


func test_every_test_a_module_lists_exists() -> void:
	var missing: Array[String] = []
	for test: String in _every_listed_test():
		if not (_project["tests"] as Array[String]).has(test):
			missing.append(test)
	assert_eq(missing, [] as Array[String], "tests/modules.json lists tests that are not there")


func test_every_file_has_a_place_in_the_map() -> void:
	var homeless: Array[String] = []
	for path: String in _files(PLACED):
		if Selection.home_of(_project, path).is_empty():
			homeless.append(path)
	assert_eq(homeless, [] as Array[String],
		"add these to a module's sources in tests/modules.json (or to ignore, if no test can be touched by them)")


func test_every_glob_in_the_map_matches_a_file() -> void:
	var files := _files(PLACED + ALSO_SCANNED)
	var globs: Array[String] = []
	var map: Dictionary = _project["map"]
	for list: String in ["ignore", "run_everything", "hubs", "tuning_files"]:
		for glob: String in map.get(list, []):
			globs.append(glob)
	for name: String in map["modules"]:
		for key: String in ["sources", "catch_all"]:
			for glob: String in map["modules"][name].get(key, []):
				globs.append(glob)
	var unmatched: Array[String] = []
	for glob: String in globs:
		if glob == "tests/test_times.json":
			continue
		if not files.any(func(path: String) -> bool: return path.match(glob)):
			unmatched.append(glob)
	assert_eq(unmatched, [] as Array[String], "these globs in tests/modules.json match no file")


func test_every_tuning_section_is_some_modules() -> void:
	var claimed := {}
	for name: String in _project["map"]["modules"]:
		for section: String in _project["map"]["modules"][name].get("tuning", []):
			claimed[section] = true
	for file: String in _project["map"]["tuning_files"]:
		var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://" + file))
		var unclaimed: Array[String] = []
		for section: String in doc:
			if not claimed.has(section):
				unclaimed.append(section)
		assert_eq(unclaimed, [] as Array[String], "add these sections of %s to a module's tuning" % file)


func test_a_file_in_one_module_runs_that_module_and_the_whole_game_checks() -> void:
	var picked := Selection.select(_project, [{"path": "sim/repute.gd"}])
	assert_false(picked["everything"], "a file the map places does not run everything")
	for name: String in ["town", "golden", "guards", "slow"]:
		assert_has(picked["modules"], name, "sim/repute.gd picks %s" % name)
	assert_does_not_have(picked["modules"], "ui_talk", "nor the talk view")
	assert_has(picked["tests"], "tests/test_repute.gd", "its own test")
	assert_does_not_have(Selection.tests_of(_project, picked, false), "tests_slow/test_golden_year_at_scale.gd",
		"the slow test only with --slow")
	assert_has(Selection.tests_of(_project, picked, true), "tests_slow/test_golden_year_at_scale.gd", "and with it")


func test_a_test_script_runs_itself_and_the_tests_that_use_it() -> void:
	var picked := Selection.select(_project, [{"path": "tests/test_conditions.gd"}])
	assert_has(picked["tests"], "tests/test_conditions.gd", "itself")
	assert_has(picked["tests"], "tests/test_hiding.gd", "a test that preloads it")
	assert_does_not_have(picked["tests"], "tests/test_repute.gd", "not an unrelated test")


func test_the_shared_helpers_run_everything() -> void:
	assert_true(Selection.select(_project, [{"path": "tests/helpers.gd"}])["everything"])


func test_docs_run_only_the_tests_that_read_them() -> void:
	var picked := Selection.select(_project, [{"path": "docs/design/town-build-brief.md"}])
	assert_false(picked["everything"])
	assert_eq(Selection.tests_of(_project, picked, true), [] as Array[String], "a build brief touches no test")
	picked = Selection.select(_project, [{"path": "docs/cast/bram_oxley.md"}])
	assert_has(picked["tests"], "tests/test_cast_data.gd", "the cast's sheets are read by a test")


func test_a_file_the_map_does_not_know_runs_everything() -> void:
	var picked := Selection.select(_project, [{"path": "sim/no_such_rule.gd"}])
	assert_true(picked["everything"])
	assert_string_contains(str(picked["notes"]), "sim/no_such_rule.gd")


func test_a_hub_runs_the_modules_its_changed_lines_name() -> void:
	var diff := "@@ -10,0 +11 @@ func _evening() -> void:\n+\tDowntime.go_out(self)\n"
	var picked := Selection.select(_project, [{"path": "sim/simulation.gd", "diff": diff}])
	assert_false(picked["everything"])
	assert_has(picked["modules"], "town", "Downtime is the town's")
	assert_has(picked["modules"], "golden", "and the golden master always")
	assert_does_not_have(picked["modules"], "infirmary")
	picked = Selection.select(_project, [{"path": "sim/simulation.gd", "diff": "@@ -10,0 +11 @@\n+\tvar x := 1\n"}])
	assert_true(picked["everything"], "lines that name no module run everything")
	assert_true(Selection.select(_project, [{"path": "sim/simulation.gd", "diff": ""}])["everything"],
		"and so does a hub whose diff shows no line")


func test_a_hub_is_read_for_its_code_not_its_comments() -> void:
	var diff := "@@ -10,0 +11,2 @@\n+## Downtime: what the town does of an evening.\n+\n"
	var picked := Selection.select(_project, [{"path": "sim/simulation.gd", "diff": diff}])
	assert_false(picked["everything"], "comments and blank lines alone do not run everything")
	assert_does_not_have(picked["modules"], "town", "nor what a comment names")
	assert_has(picked["modules"], "guards", "the checks that read the code still run")
	diff = "@@ -10,0 +11 @@\n+\tGossip.spread(self)  # then the Infirmary\n"
	picked = Selection.select(_project, [{"path": "sim/simulation.gd", "diff": diff}])
	assert_has(picked["modules"], "town", "Gossip is the town's")
	assert_does_not_have(picked["modules"], "infirmary", "a comment after the code names nothing")
	assert_eq(Selection.code_part("\tvar mark := \"#%d\" % n  # the number"), "\tvar mark := \"#%d\" % n  ",
		"a # inside a string is not a comment")


## The function a changed line sits in is read from the script, not from the
## name git writes after "@@", which for a function added whole is the one
## above it.
func test_a_hub_line_counts_with_the_function_it_sits_in() -> void:
	var before := "func _downtime_evening() -> void:\n\tvar n := 2\n"
	var after := before + "\n\n## The new one.\nfunc _infirmary_night() -> void:\n\tvar n := 4\n"
	var added := "@@ -2,0 +3,5 @@ func _downtime_evening() -> void:\n+\n+\n+## The new one.\n+func _infirmary_night() -> void:\n+\tvar n := 4\n"
	assert_eq(Selection.changed_code(added, before, after),
		["func _infirmary_night() -> void:", "var n := 4"] as Array[String], "the new function, not the one above it")
	var picked := Selection.select(_project, [{"path": "sim/simulation.gd", "diff": added, "old_text": before, "new_text": after}])
	assert_has(picked["modules"], "infirmary")
	assert_does_not_have(picked["modules"], "town", "git's name for the chunk is not read")
	var removed := "@@ -2 +1,0 @@ func _somewhere_else() -> void:\n-\tvar n := 2\n"
	assert_eq(Selection.changed_code(removed, before, "func _downtime_evening() -> void:\n"),
		["var n := 2", "func _downtime_evening() -> void:"] as Array[String], "a removed line, in the function it was in")
	assert_eq(Selection.changed_code("@@ -0,0 +1 @@\n+const LIMIT := 3\n", "", "const LIMIT := 3\n"),
		["const LIMIT := 3"] as Array[String], "a line outside every function")
	var nested := "func _evening() -> void:\n\tif true:\n\t\tvar n := 2\n"
	assert_eq(Selection.changed_code("@@ -3 +3 @@\n-\t\tvar n := 1\n+\t\tvar n := 2\n", nested.replace("2", "1"), nested),
		["var n := 1", "func _evening() -> void:", "var n := 2"] as Array[String], "a line in a block, in its function")


func test_a_tuning_change_runs_the_modules_of_its_sections() -> void:
	var before := FileAccess.get_file_as_string("res://tests/fixtures/tuning_brief.json")
	var doc: Dictionary = JSON.parse_string(before)
	doc["town"]["a_new_number"] = 3
	var picked := Selection.select(_project, [{"path": "tests/fixtures/tuning_brief.json",
		"old_text": before, "new_text": JSON.stringify(doc)}])
	assert_false(picked["everything"])
	assert_has(picked["modules"], "town")
	assert_does_not_have(picked["modules"], "ui_talk")
	assert_has(picked["tests"], "tests/test_data.gd", "the two tuning files keep the same keys")
	assert_eq(Selection.changed_sections(JSON.parse_string(before), doc), ["town"] as Array[String])


func test_words_are_matched_piece_by_piece() -> void:
	assert_eq(Selection.to_snake("KinVisits"), "kin_visits")
	assert_eq(Selection.to_snake("HTTPServer"), "http_server")
	assert_true(Selection.keyword_in("kin_visit", PackedStringArray(["notify", "kin", "visits"])), "a plural counts")
	assert_false(Selection.keyword_in("kin", PackedStringArray(["kind", "for"])), "part of a word does not")
	assert_true(Selection.covers("data/cast/*", "data/cast/bram_oxley.json"), "a path cut short covers what it begins")
	assert_true(Selection.covers("sim", "sim/gossip.gd"), "a folder covers its files")
	assert_false(Selection.covers("sim/gossip.gd", "sim/gossip_words.gd"), "a file covers only itself")
	assert_eq(Selection.mentions_in("const A := preload(\"res://tools/golden.gd\")\nvar b := \"res://data/cast/%s.json\""),
		["tools/golden.gd", "data/cast/*"] as Array[String])


func _every_listed_test() -> Array[String]:
	var out: Array[String] = []
	for name: String in _project["map"]["modules"]:
		for test: String in _project["map"]["modules"][name].get("tests", []):
			var path := test if test.contains("/") else "tests/" + test
			if not out.has(path):
				out.append(path)
	return out


## Every file in these folders, and the files at the top of the project.
func _files(folders: Array[String]) -> Array[String]:
	var out: Array[String] = []
	for folder: String in folders:
		out.append_array(Selection.files_under("res://", folder))
	var top := DirAccess.open("res://")
	top.include_hidden = true
	for file: String in top.get_files():
		out.append(file)
	return out
