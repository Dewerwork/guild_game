extends RefCounted
## Which tests a change touches, from the module map in tests/modules.json.
## Used by tools/run_tests.gd and checked by tests/test_modules.gd. It reads
## files and does no git itself: the runner hands it the changed files.
##
## A change picks tests in these ways (the reasons are kept, for --list):
##  - The modules whose sources match the changed file, with their tests.
##  - Tests that name the file's path, or name a helper or tool that does
##    (preload("res://...") and the like), followed back to the tests.
##  - Tests that name the file's class_name, and tests/test_<its name>.gd.
##  - A hub (tests/modules.json "hubs") is too central to map whole: each
##    changed line of code, and the first line of the function it sits in,
##    is split into words, and the modules whose keywords or classes appear
##    are picked. Comments count for nothing.
##  - A tuning file: the sections whose numbers changed pick the modules that
##    list them under "tuning".
##  - A file the map does not place, a hub whose lines name no module, or a
##    tuning section no module lists runs every test, and says why.
##
## Paths here are from the project folder, without "res://" (as git gives
## them): "sim/gossip.gd", "tests/test_gossip.gd".

const MAP := "res://tests/modules.json"
## Folders whose scripts can name other files for a test: tests, the slow
## tests and the tools they use. The game's own scripts are reached through
## the modules instead, since everything reaches Simulation.
const MENTION_ROOTS: Array[String] = ["tests", "tests_slow", "tools"]
## Folders whose scripts may declare a class_name a test can name.
const CLASS_ROOTS: Array[String] = ["sim", "ui", "tools"]
## Where test scripts live.
const TEST_ROOTS: Array[String] = ["tests", "tests_slow"]
## Never scanned: GUT's exported results.
const SKIP_DIRS: Array[String] = ["tests/results"]


## Everything the selection reads about the project, read once:
## map: tests/modules.json. tests: every test script. mentions: for each
## script under MENTION_ROOTS, the paths it names. code: each test's text
## without comment lines. classes: each script's class_name.
static func load_project(root: String = "res://", map_path: String = MAP) -> Dictionary:
	var map: Variant = JSON.parse_string(FileAccess.get_file_as_string(map_path))
	var project := {
		"root": root,
		"map": map if map is Dictionary else {},
		"tests": [] as Array[String],
		"mentions": {},
		"code": {},
		"classes": {},
	}
	for top: String in MENTION_ROOTS:
		for path: String in files_under(root, top, ".gd"):
			var code := code_of(FileAccess.get_file_as_string(root.path_join(path)))
			project["mentions"][path] = mentions_in(code)
			if TEST_ROOTS.has(top) and path.get_file().begins_with("test_"):
				(project["tests"] as Array[String]).append(path)
				project["code"][path] = code
	for top: String in CLASS_ROOTS:
		for path: String in files_under(root, top, ".gd"):
			var name := class_name_in(FileAccess.get_file_as_string(root.path_join(path)))
			if not name.is_empty():
				project["classes"][path] = name
	(project["tests"] as Array[String]).sort()
	return project


## Every test script, with the slow ones only when asked.
static func all_tests(project: Dictionary, slow: bool) -> Array[String]:
	var out: Array[String] = []
	for path: String in project["tests"]:
		if slow or not is_slow(path):
			out.append(path)
	return out


## A slow test: one in tests_slow/, run only with --slow.
static func is_slow(path: String) -> bool:
	return path.begins_with("tests_slow/")


## The tests of the named modules. Unknown names are left out; the runner
## checks names first with unknown_modules.
static func module_tests(project: Dictionary, names: Array[String]) -> Array[String]:
	var out: Array[String] = []
	var modules: Dictionary = project["map"].get("modules", {})
	for name: String in names:
		if not modules.has(name):
			continue
		for test: String in _tests_of(modules[name]):
			if not out.has(test):
				out.append(test)
	out.sort()
	return out


static func unknown_modules(project: Dictionary, names: Array[String]) -> Array[String]:
	var modules: Dictionary = project["map"].get("modules", {})
	var out: Array[String] = []
	for name: String in names:
		if not modules.has(name):
			out.append(name)
	return out


## The tests a set of changes touches.
## Each change: {"path": String, "deleted": bool, "diff": String (git diff
## -U0 of a hub), "old_text": String and "new_text": String (a hub's script
## or a tuning file's JSON, before and after)}.
## Returns {"everything": bool, "tests": {test path: Array[String] reasons},
## "modules": Array[String] picked, "notes": Array[String]}.
static func select(project: Dictionary, changes: Array) -> Dictionary:
	var out := {"everything": false, "tests": {}, "modules": [] as Array[String], "notes": [] as Array[String]}
	var map: Dictionary = project["map"]
	for change: Dictionary in changes:
		var path: String = change["path"]
		if _matches_any(path, map.get("tuning_files", [])):
			_select_tuning(project, change, out)
		elif _matches_any(path, map.get("ignore", [])):
			_add_mentioning(project, path, out)
		elif _matches_any(path, map.get("run_everything", [])):
			_everything(out, "%s changed, and a change to it can reach any test" % path)
		elif _matches_any(path, map.get("hubs", [])):
			_select_hub(project, change, out)
		else:
			_select_file(project, change, out)
	return out


## Where the map places a file, in words, or "" if nowhere: a module's
## sources (not its catch-alls), one of the map's lists, being a test, or a test, helper
## or tool that names this very file. tests/test_modules.gd wants a place
## for every file.
static func home_of(project: Dictionary, path: String) -> String:
	var map: Dictionary = project["map"]
	for list: String in ["ignore", "run_everything", "hubs", "tuning_files"]:
		if _matches_any(path, map.get(list, [])):
			return "listed in %s" % list
	var modules: Dictionary = map.get("modules", {})
	for name: String in modules:
		if _matches_any(path, modules[name].get("sources", [])):
			return "module %s" % name
	if _is_test_path(path):
		return "a test"
	for script: String in project["mentions"]:
		for named: String in project["mentions"][script]:
			if covers(named, path) and not _is_folder_of(named, path):
				return "named by %s" % script
	return ""


## The tests in out, in order, or every test if out says everything.
static func tests_of(project: Dictionary, selection: Dictionary, slow: bool) -> Array[String]:
	if bool(selection["everything"]):
		return all_tests(project, slow)
	var out: Array[String] = []
	var known: Array[String] = project["tests"]
	for path: String in selection["tests"]:
		if (slow or not is_slow(path)) and known.has(path):
			out.append(path)
	out.sort()
	return out


# --- The rules ----------------------------------------------------------------


static func _select_file(project: Dictionary, change: Dictionary, out: Dictionary) -> void:
	var path: String = change["path"]
	var homes := _add_modules_of(project, path, out)
	var reached := 0
	if project["code"].has(path) or _is_test_path(path):
		if not bool(change.get("deleted", false)):
			_add(out, path, "it changed")
			reached += 1
	reached += _add_mentioning(project, path, out)
	var name: String = project["classes"].get(path, "")
	if not name.is_empty():
		reached += _add_naming(project, name, out, path)
	var namesake := "tests/test_%s.gd" % path.get_file().get_basename()
	if namesake != path and project["code"].has(namesake):
		_add(out, namesake, "named after %s" % path)
		reached += 1
	if homes == 0 and reached == 0:
		_everything(out, "%s is in no module of tests/modules.json: add it to one" % path)


static func _select_hub(project: Dictionary, change: Dictionary, out: Dictionary) -> void:
	var path: String = change["path"]
	_add_modules_of(project, path, out)
	_add_mentioning(project, path, out)
	var diff := str(change.get("diff", ""))
	if not diff.begins_with("@@") and not diff.contains("\n@@"):
		_everything(out, "%s changed, and git's diff of it shows no line: pass --module=... to narrow it" % path)
		return
	var code := changed_code(diff, str(change.get("old_text", "")), str(change.get("new_text", "")))
	if code.is_empty():
		return  # comments and blank lines: the tests that cover or name it are enough
	var words := words_in(code)
	var found := 0
	var modules: Dictionary = project["map"].get("modules", {})
	for name: String in modules:
		var module: Dictionary = modules[name]
		var hit := _first_keyword_hit(keywords_of(project, module), words)
		if hit.is_empty():
			continue
		found += 1
		_add_module(out, name, module, "%s: a changed line says \"%s\"" % [path, hit])
	if found == 0:
		_everything(out, "%s changed in lines no module's keywords name: pass --module=... to narrow it" % path)


static func _select_tuning(project: Dictionary, change: Dictionary, out: Dictionary) -> void:
	var path: String = change["path"]
	_add_mentioning(project, path, out, false)
	if project["code"].has("tests/test_data.gd"):
		_add(out, "tests/test_data.gd", "%s changed: the two tuning files keep the same keys" % path)
	var golden: Dictionary = project["map"].get("modules", {}).get("golden", {})
	if path.begins_with("tests/") and not golden.is_empty():
		_add_module(out, "golden", golden, "%s changed: the golden master plays on it" % path)
	var old_doc: Variant = JSON.parse_string(str(change.get("old_text", "")))
	var new_doc: Variant = JSON.parse_string(str(change.get("new_text", "")))
	if not new_doc is Dictionary and not bool(change.get("deleted", false)):
		_everything(out, "%s does not read as JSON" % path)
		return
	var sections := changed_sections(old_doc if old_doc is Dictionary else {}, new_doc if new_doc is Dictionary else {})
	var modules: Dictionary = project["map"].get("modules", {})
	for section: String in sections:
		var claimed := false
		for name: String in modules:
			if (modules[name].get("tuning", []) as Array).has(section):
				claimed = true
				_add_module(out, name, modules[name], "%s: the %s section changed" % [path, section])
		if not claimed:
			_everything(out, "%s: no module lists the tuning section %s" % [path, section])


## The top-level sections whose content differs between two tuning files.
static func changed_sections(old_doc: Dictionary, new_doc: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for key: String in new_doc:
		if not old_doc.has(key) or JSON.stringify(old_doc[key], "", true) != JSON.stringify(new_doc[key], "", true):
			out.append(key)
	for key: String in old_doc:
		if not new_doc.has(key):
			out.append(key)
	return out


# --- Reading the code -----------------------------------------------------------


## A script without its comment lines, so that what a comment names is not
## taken for a use.
static func code_of(text: String) -> String:
	var lines := PackedStringArray()
	for line: String in text.split("\n"):
		if not line.strip_edges().begins_with("#"):
			lines.append(line)
	return "\n".join(lines)


## The paths a script names in "res://..." strings. A path cut short by a
## format ("res://data/cast/%s.json") names everything it begins: kept with
## a closing "*".
static func mentions_in(code: String) -> Array[String]:
	var out: Array[String] = []
	var regex := RegEx.create_from_string("\"res://([^\"]*)\"")
	for found: RegExMatch in regex.search_all(code):
		var named := found.get_string(1)
		var cut := named.find("%")
		if cut >= 0:
			named = named.substr(0, cut) + "*"
		named = named.trim_suffix("/")
		if named.is_empty() or named == "*" or out.has(named):
			continue
		out.append(named)
	return out


## Whether a path a script names covers a file: the file itself, a folder
## it is in, or (ending "*") a beginning it shares.
static func covers(named: String, path: String) -> bool:
	if named.ends_with("*"):
		return path.begins_with(named.trim_suffix("*"))
	return path == named or path.begins_with(named + "/")


static func class_name_in(text: String) -> String:
	var regex := RegEx.create_from_string("(?m)^class_name\\s+([A-Za-z_][A-Za-z0-9_]*)")
	var found := regex.search(text)
	return found.get_string(1) if found != null else ""


## The code a change to a script touches, from git's diff of it (-U0) and the
## script's text before and after: each changed line that holds code, without
## its comment, and the first line of the function it sits in, read from the
## text the line comes from (a removed line from the text before). Comments
## and blank lines give nothing. The name git writes after a chunk's "@@" is
## not used: for a function added whole, it is the function above it. With
## no texts, the changed lines alone.
static func changed_code(diff: String, old_text: String, new_text: String) -> Array[String]:
	var texts := {"-": old_text.split("\n"), "+": new_text.split("\n")}
	var functions := {}
	var at := {"-": -1, "+": -1}
	var chunk := RegEx.create_from_string("^@@ -(\\d+)(?:,\\d+)? \\+(\\d+)(?:,\\d+)? @@")
	var out: Array[String] = []
	var seen := {}
	for line: String in diff.split("\n"):
		var found := chunk.search(line)
		if found != null:
			at["-"] = int(found.get_string(1))
			at["+"] = int(found.get_string(2))
			continue
		var side := line.left(1)
		# Before the first chunk come the diff's own headers ("--- a/...").
		if not at.has(side) or int(at[side]) < 0:
			continue
		var number: int = at[side]
		at[side] = number + 1
		var code := code_part(line.substr(1)).strip_edges()
		if code.is_empty():
			continue
		if not functions.has(side):
			functions[side] = functions_of(texts[side])
		var lines: PackedStringArray = functions[side]
		var function := lines[number - 1] if number >= 1 and number <= lines.size() else ""
		for text: String in [code, function]:
			if not text.is_empty() and not seen.has(text):
				seen[text] = true
				out.append(text)
	return out


## For each line of a script, the first line of the function it sits in, or
## "" outside any function. A line at the left edge that holds code starts a
## function (func, static func) or something that is not one (var, const,
## class_name and the like); the lines after it belong to it.
static func functions_of(lines: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	out.resize(lines.size())
	var current := ""
	for index: int in lines.size():
		var line := lines[index]
		if not line.is_empty() and line[0] != "\t" and line[0] != " ":
			var code := code_part(line).strip_edges()
			if not code.is_empty():
				current = code if code.begins_with("func ") or code.begins_with("static func ") else ""
		out[index] = current
	return out


## A line of GDScript without its comment: the text before the first "#"
## that is not inside a string.
static func code_part(line: String) -> String:
	if not line.contains("#"):
		return line
	var quote := ""
	var index := 0
	while index < line.length():
		var ch := line[index]
		if quote.is_empty():
			if ch == "#":
				return line.substr(0, index)
			if ch == "\"" or ch == "'":
				quote = ch
		elif ch == "\\":
			index += 1  # the next character is escaped
		elif ch == quote:
			quote = ""
		index += 1
	return line


## The words of some code, each in snake_case pieces: "KinVisits.notify_kin"
## gives ["kin", "visits"] and ["notify", "kin"].
static func words_in(code: Array[String]) -> Array[PackedStringArray]:
	var out: Array[PackedStringArray] = []
	var seen := {}
	var regex := RegEx.create_from_string("[A-Za-z_][A-Za-z0-9_]*")
	for found: RegExMatch in regex.search_all("\n".join(PackedStringArray(code))):
		var snake := to_snake(found.get_string())
		if seen.has(snake):
			continue
		seen[snake] = true
		var pieces := PackedStringArray()
		for piece: String in snake.split("_", false):
			pieces.append(piece)
		if not pieces.is_empty():
			out.append(pieces)
	return out


## "KinVisits" -> "kin_visits", "HTTPServer" -> "http_server";
## "_town_evening" stays as it is.
static func to_snake(word: String) -> String:
	var out := ""
	for i: int in word.length():
		var ch := word[i]
		if i > 0 and _is_upper(ch):
			var before := word[i - 1]
			var after := word[i + 1] if i + 1 < word.length() else ""
			if _is_lower(before) or before.is_valid_int() or (_is_upper(before) and _is_lower(after)):
				out += "_"
		out += ch.to_lower()
	return out


static func _is_upper(ch: String) -> bool:
	return not ch.is_empty() and ch != ch.to_lower()


static func _is_lower(ch: String) -> bool:
	return not ch.is_empty() and ch != ch.to_upper()


## A module's keywords: those it lists, and its sources' class names in
## snake_case.
static func keywords_of(project: Dictionary, module: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for word: String in module.get("keywords", []):
		out.append(word)
	for path: String in project["classes"]:
		if _matches_any(path, module.get("sources", [])):
			var word := to_snake(project["classes"][path])
			if not out.has(word):
				out.append(word)
	return out


## Whether a keyword's pieces ("kin_visit") come one after another among a
## word's pieces, the last perhaps with a plural "s" or "es".
static func keyword_in(keyword: String, pieces: PackedStringArray) -> bool:
	var wanted := keyword.split("_", false)
	if wanted.is_empty() or wanted.size() > pieces.size():
		return false
	var last := wanted.size() - 1
	for start: int in pieces.size() - last:
		var ok := true
		for j: int in last:
			if pieces[start + j] != wanted[j]:
				ok = false
				break
		if not ok:
			continue
		var end := pieces[start + last]
		if end == wanted[last] or end == wanted[last] + "s" or end == wanted[last] + "es":
			return true
	return false


# --- Files and the map ------------------------------------------------------------


## Every file under a folder of the project, by its path from the project
## folder, ending with suffix (all files when it is ""). Skips SKIP_DIRS.
static func files_under(root: String, folder: String, suffix: String = "") -> Array[String]:
	var out: Array[String] = []
	if SKIP_DIRS.has(folder):
		return out
	var dir := DirAccess.open(root.path_join(folder))
	if dir == null:
		return out
	for file: String in dir.get_files():
		if suffix.is_empty() or file.ends_with(suffix):
			out.append(folder.path_join(file))
	for sub: String in dir.get_directories():
		if not sub.begins_with("."):
			out.append_array(files_under(root, folder.path_join(sub), suffix))
	return out


## Whether path matches one of the globs (Godot's String.match: "*" may
## cross folders).
static func _matches_any(path: String, globs: Array) -> bool:
	for glob: String in globs:
		if path.match(glob):
			return true
	return false


static func _is_test_path(path: String) -> bool:
	for top: String in TEST_ROOTS:
		if path.begins_with(top + "/") and path.get_file().begins_with("test_") and path.ends_with(".gd"):
			return true
	return false


## The paths of a module's tests: a bare file name is in tests/.
static func _tests_of(module: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for test: String in module.get("tests", []):
		out.append(test if test.contains("/") else "tests/" + test)
	return out


static func _add(out: Dictionary, test: String, reason: String) -> void:
	var reasons: Array = out["tests"].get(test, [])
	if not reasons.has(reason):
		reasons.append(reason)
	out["tests"][test] = reasons


static func _add_module(out: Dictionary, name: String, module: Dictionary, reason: String) -> void:
	if not (out["modules"] as Array[String]).has(name):
		(out["modules"] as Array[String]).append(name)
	for test: String in _tests_of(module):
		_add(out, test, "module %s (%s)" % [name, reason])


## Adds the tests of every module whose sources or catch-alls match path.
## Returns how many of them have it among their sources, its real place.
static func _add_modules_of(project: Dictionary, path: String, out: Dictionary) -> int:
	var homes := 0
	var modules: Dictionary = project["map"].get("modules", {})
	for name: String in modules:
		var module: Dictionary = modules[name]
		if _matches_any(path, module.get("sources", [])):
			_add_module(out, name, module, "%s is one of its sources" % path)
			homes += 1
		elif _matches_any(path, module.get("catch_all", [])):
			_add_module(out, name, module, "it covers %s" % path)
	return homes


## Adds the tests that name path, directly or through the helpers and tools
## that name it. follow false: only tests that name it themselves.
## Returns how many tests name this file in particular: a test that scans
## the whole folder it is in (test_declaration_loops.gd reads all of sim/)
## does not count, so a file only such tests reach is still unplaced.
static func _add_mentioning(project: Dictionary, path: String, out: Dictionary, follow: bool = true) -> int:
	var particular := 0
	var seen := {path: true}
	var queue: Array[String] = [path]
	var by_name := {path: true}
	while not queue.is_empty():
		var target: String = queue.pop_front()
		for script: String in project["mentions"]:
			if seen.has(script):
				continue
			for named: String in project["mentions"][script]:
				if not covers(named, target):
					continue
				# A script that reads a whole folder reads the changed file
				# only when it is in that folder, not a file that names it.
				if target != path and _is_folder_of(named, target):
					continue
				seen[script] = true
				var named_it := by_name.has(target) and not _is_folder_of(named, target)
				if named_it:
					by_name[script] = true
				if project["code"].has(script):
					_add(out, script, "names %s" % (path if target == path else "%s, which names %s" % [target, path]))
					if named_it:
						particular += 1
				if follow:
					queue.append(script)
				break
	return particular


## Whether a named path is a whole folder that target is in.
static func _is_folder_of(named: String, target: String) -> bool:
	return not named.ends_with("*") and named != target


## Adds the tests that name a class as a whole word. Returns how many.
static func _add_naming(project: Dictionary, name: String, out: Dictionary, path: String) -> int:
	var added := 0
	var regex := RegEx.create_from_string("\\b%s\\b" % name)
	for test: String in project["code"]:
		if regex.search(project["code"][test]) != null:
			_add(out, test, "names %s (%s)" % [name, path])
			added += 1
	return added


static func _first_keyword_hit(keywords: Array[String], words: Array[PackedStringArray]) -> String:
	for keyword: String in keywords:
		for pieces: PackedStringArray in words:
			if keyword_in(keyword, pieces):
				return "_".join(pieces)
	return ""


static func _everything(out: Dictionary, why: String) -> void:
	out["everything"] = true
	if not (out["notes"] as Array[String]).has(why):
		(out["notes"] as Array[String]).append(why)
