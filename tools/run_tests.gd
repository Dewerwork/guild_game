extends SceneTree
## Runs the tests a change touches, spread over several Godot processes.
## Run it from the project folder:
##
##   godot --headless -s tools/run_tests.gd --path .
##
## With no options it runs the tests that the branch's changes touch: every
## file changed since the branch left the default branch (origin/HEAD, or
## main), committed or not, and untracked files. Which tests a change picks
## is decided by tests/modules.json and tools/test_selection.gd.
##
##   --list               Say what would run, and why, without running it.
##   --since=REF          Compare with REF instead (--since=HEAD: uncommitted
##                        work only; --since=HEAD~3: the last three commits too).
##   --module=a,b         Run these modules of tests/modules.json.
##   --file=test_x.gd,..  Run these scripts (a name in tests/, or a path).
##   --all                Run every script in tests/.
##   --slow               Also run the slow tests (tests_slow/) that are touched,
##                        or all of them with --all.
##   --jobs=N             Processes at once. Default: the processor count, up to 8.
##   --record-times       Keep each script's time in tests/test_times.json, which
##                        is how the scripts are shared out between processes.
##   --import             Import the project first (it does so by itself when a
##                        script's class is new to Godot, or a file is added).
##
## Read the summary at the end: it lists every failing test, and every script
## that was meant to run and did not (a script that does not parse stops GUT
## at that point). Each process's output is in tests/results/shard_N.log.
## Exit code 0: every test ran and passed, or nothing was touched; 1: a test
## failed or a script did not run; 2: the options or git were wrong.

const Selection := preload("res://tools/test_selection.gd")

const TIMES := "res://tests/test_times.json"
const RESULTS := "res://tests/results"
const HOOK := "res://tools/gut_timing_hook.gd"
const GUT := "res://addons/gut/gut_cmdln.gd"
const CLASS_CACHE := "res://.godot/global_script_class_cache.cfg"
## Tried in order when no --since is given.
const DEFAULT_BASES: Array[String] = ["origin/HEAD", "origin/main", "main", "origin/master", "master"]
const MAX_DEFAULT_JOBS := 8
## Files Godot imports before a script can load them.
const IMPORTED: Array[String] = ["png", "jpg", "jpeg", "webp", "svg", "ttf", "otf", "woff", "woff2", "wav", "ogg", "mp3"]
## How often to say what is still running.
const HEARTBEAT_MSEC := 60000

var _dir := ""


func _init() -> void:
	_dir = ProjectSettings.globalize_path("res://")
	quit(_main(OS.get_cmdline_user_args()))


func _main(args: PackedStringArray) -> int:
	var options := _parse(args)
	if options.has("error"):
		printerr(options["error"])
		printerr("Options: --list --since=REF --module=a,b --file=test_x.gd --all --slow --jobs=N --record-times --import")
		return 2
	var project := Selection.load_project()
	var slow: bool = options["slow"]
	var tests: Array[String] = []
	var reasons := {}
	var import := bool(options["import"])
	if options["all"]:
		tests = Selection.all_tests(project, slow)
		print("Every test%s: %d scripts." % [", the slow one too" if slow else "", tests.size()])
	elif not (options["modules"] as Array[String]).is_empty() or not (options["files"] as Array[String]).is_empty():
		var unknown := Selection.unknown_modules(project, options["modules"])
		if not unknown.is_empty():
			printerr("No such module: %s. Modules: %s" % [", ".join(unknown), ", ".join(project["map"]["modules"].keys())])
			return 2
		tests = Selection.module_tests(project, options["modules"])
		for name: String in options["files"]:
			var path := _test_path(project, name)
			if path.is_empty():
				printerr("No such test script: %s" % name)
				return 2
			if not tests.has(path):
				tests.append(path)
		tests.sort()
		print("Asked for: %s." % _count(tests.size(), "script", "scripts"))
	else:
		var changed := _changes(project["map"], options["since"])
		if changed.has("error"):
			printerr(changed["error"])
			return 2
		var changes: Array = changed["changes"]
		print("Comparing with %s, with uncommitted and untracked files." % changed["base_text"])
		if changes.is_empty():
			print("Nothing has changed, so there is nothing to test.")
			return 0
		var paths := PackedStringArray()
		for change: Dictionary in changes:
			paths.append(change["path"] + (" (deleted)" if change["deleted"] else ""))
			import = import or (bool(change["added"]) and _needs_import(change["path"]))
		print("%s changed: %s" % [_count(paths.size(), "file", "files"), _shortened(paths, 12)])
		var selection := Selection.select(project, changes)
		reasons = selection["tests"]
		tests = Selection.tests_of(project, selection, slow)
		for note: String in selection["notes"]:
			print("Running every test: %s." % note)
		if not bool(selection["everything"]):
			print("Modules: %s." % (", ".join(selection["modules"]) if not (selection["modules"] as Array).is_empty() else "none"))
		if not slow:
			var held := PackedStringArray()
			for path: String in Selection.tests_of(project, selection, true):
				if Selection.is_slow(path):
					held.append(path)
			# The year at scale changes with almost any change to the game, so
			# it is for a refactor and a build plan's last pull request (CLAUDE.md).
			if not held.is_empty():
				print("Also touched: %s. Add --slow for a refactor, or with a build plan's last pull request." % ", ".join(held))
	if tests.is_empty():
		print("No test covers these changes, so there is nothing to run.")
		return 0
	var times := _load_times()
	var jobs := clampi(int(options["jobs"]), 1, tests.size())
	var shards := _shards(tests, times, jobs)
	var estimate := "%s, about %s in one process" % [_count(tests.size(), "script", "scripts"), _clock(_sum(tests, times))]
	if jobs > 1:
		estimate += ", %s in %d" % [_clock(_longest(shards, times)), jobs]
	print(estimate + ".")
	if options["list"]:
		for path: String in tests:
			var why: Array = reasons.get(path, [])
			var first: String = why[0] if not why.is_empty() else "asked for" if reasons.is_empty() else "every test is running"
			print("  %-48s %s%s" % [path, first, " (and %d more)" % (why.size() - 1) if why.size() > 1 else ""])
		return 0
	if import or _class_cache_is_stale(project):
		print("Importing the project first, so Godot knows every new script and file.")
		var output: Array = []
		OS.execute(OS.get_executable_path(), ["--headless", "--path", _dir, "--import"], output, true)
	return _run(shards, bool(options["record_times"]))


# --- Options -----------------------------------------------------------------


func _parse(args: PackedStringArray) -> Dictionary:
	var options := {
		"list": false, "all": false, "slow": false, "record_times": false, "import": false, "since": "",
		"modules": [] as Array[String], "files": [] as Array[String],
		"jobs": mini(OS.get_processor_count(), MAX_DEFAULT_JOBS),
	}
	for arg: String in args:
		if arg in ["--list", "--all", "--slow", "--import"]:
			options[arg.trim_prefix("--")] = true
		elif arg == "--record-times":
			options["record_times"] = true
		elif arg.begins_with("--since="):
			options["since"] = arg.trim_prefix("--since=")
		elif arg.begins_with("--module="):
			for name: String in arg.trim_prefix("--module=").split(",", false):
				(options["modules"] as Array[String]).append(name.strip_edges())
		elif arg.begins_with("--file="):
			for name: String in arg.trim_prefix("--file=").split(",", false):
				(options["files"] as Array[String]).append(name.strip_edges())
		elif arg.begins_with("--jobs=") and arg.trim_prefix("--jobs=").is_valid_int() and int(arg.trim_prefix("--jobs=")) > 0:
			options["jobs"] = int(arg.trim_prefix("--jobs="))
		else:
			return {"error": "Not an option: %s" % arg}
	return options


## A test script by name: "test_x.gd", "test_x", "x" or a path.
func _test_path(project: Dictionary, name: String) -> String:
	var tests: Array[String] = project["tests"]
	var bare := name.trim_prefix("res://").trim_suffix(".gd")
	for candidate: String in [bare, "tests/" + bare, "tests/test_" + bare]:
		if tests.has(candidate + ".gd"):
			return candidate + ".gd"
	return ""


# --- What changed --------------------------------------------------------------


## The changed files since the base: {"changes": Array, "base_text": String}
## or {"error": String}. Each change is as Selection.select takes it, with
## "added" for a file git did not have at the base.
func _changes(map: Dictionary, since: String) -> Dictionary:
	if _git(["rev-parse", "--is-inside-work-tree"]).strip_edges() != "true":
		return {"error": "This is not a git checkout, so the change cannot be worked out: use --all, --module or --file."}
	var base := ""
	var base_text := ""
	if not since.is_empty():
		base = _commit(since)
		if base.is_empty():
			return {"error": "git does not know %s." % since}
		base_text = since
	else:
		var branch := _default_branch()
		if branch.is_empty():
			return {"error": "No default branch found (tried %s, and asking origin): pass --since=REF." % ", ".join(DEFAULT_BASES)}
		base = _git(["merge-base", "HEAD", branch]).strip_edges()
		if base.is_empty():
			return {"error": "HEAD and %s have no commit in common: pass --since=REF." % branch}
		base_text = "%s (where this branch left it, %s)" % [branch, base.substr(0, 7)]
	var changes: Array[Dictionary] = []
	var seen := {}
	for line: String in _git(["diff", "--name-status", "--no-renames", base]).split("\n", false):
		var parts := line.split("\t")
		if parts.size() < 2:
			continue
		var path := parts[parts.size() - 1]
		seen[path] = true
		changes.append(_change(map, base, path, parts[0].begins_with("D"), parts[0].begins_with("A")))
	for path: String in _git(["ls-files", "--others", "--exclude-standard"]).split("\n", false):
		if not seen.has(path):
			changes.append(_change(map, base, path, false, true))
	return {"changes": changes, "base_text": base_text}


## A change as Selection.select takes it, with "added" for a file git did
## not have at the base, and what Selection needs beyond the path: a hub's
## diff, and a hub's or a tuning file's text before and after.
func _change(map: Dictionary, base: String, path: String, deleted: bool, added: bool) -> Dictionary:
	var change := {"path": path, "deleted": deleted, "added": added}
	var hub := (map.get("hubs", []) as Array).has(path)
	if hub:
		change["diff"] = _git(["diff", "-U0", base, "--", path])
	if hub or (map.get("tuning_files", []) as Array).has(path):
		change["old_text"] = "" if added else _git(["show", "%s:%s" % [base, path]])
		change["new_text"] = "" if deleted else FileAccess.get_file_as_string("res://" + path)
	return change


func _default_branch() -> String:
	for candidate: String in DEFAULT_BASES:
		if not _commit(candidate).is_empty():
			return candidate
	# A fresh clone may not know origin/HEAD: ask origin once.
	for line: String in _git(["ls-remote", "--symref", "origin", "HEAD"]).split("\n", false):
		if line.begins_with("ref: refs/heads/"):
			var branch := "origin/" + line.trim_prefix("ref: refs/heads/").split("\t")[0]
			if not _commit(branch).is_empty():
				return branch
	return ""


func _commit(ref: String) -> String:
	return _git(["rev-parse", "--verify", "--quiet", ref + "^{commit}"]).strip_edges()


func _git(args: Array) -> String:
	var output: Array = []
	var code := OS.execute("git", PackedStringArray(["-C", _dir] + args), output, false)
	return str(output[0]) if code == 0 and not output.is_empty() else ""


## Whether a class some script declares is not yet in Godot's class cache,
## or is there with another path: then the tests cannot see it until the
## project is imported again.
func _class_cache_is_stale(project: Dictionary) -> bool:
	if not FileAccess.file_exists(CLASS_CACHE):
		return true
	var cache := FileAccess.get_file_as_string(CLASS_CACHE)
	for path: String in project["classes"]:
		if not cache.contains("&\"%s\"" % project["classes"][path]) or not cache.contains("\"res://%s\"" % path):
			return true
	return false


## Whether a new file is a picture, font or sound Godot has not imported yet.
func _needs_import(path: String) -> bool:
	return path.get_extension().to_lower() in IMPORTED and not FileAccess.file_exists("res://%s.import" % path)


# --- Sharing out and running ----------------------------------------------------


func _load_times() -> Dictionary:
	var doc: Variant = JSON.parse_string(FileAccess.get_file_as_string(TIMES)) if FileAccess.file_exists(TIMES) else null
	return doc.get("seconds", {}) if doc is Dictionary else {}


## A script's time from tests/test_times.json, or the median of the known
## times for a script never timed.
func _time_of(path: String, times: Dictionary) -> float:
	if times.has(path):
		return float(times[path])
	if times.is_empty():
		return 5.0
	var all: Array = times.values()
	all.sort()
	return float(all[all.size() / 2])


## Longest first, each onto the process with least to do so far.
func _shards(tests: Array[String], times: Dictionary, jobs: int) -> Array:
	var order := tests.duplicate()
	order.sort_custom(func(a: String, b: String) -> bool: return _time_of(a, times) > _time_of(b, times))
	var shards: Array = []
	var loads: Array[float] = []
	for i: int in jobs:
		shards.append([] as Array[String])
		loads.append(0.0)
	for path: String in order:
		var least := loads.find(loads.min())
		(shards[least] as Array[String]).append(path)
		loads[least] += _time_of(path, times)
	return shards.filter(func(shard: Array) -> bool: return not shard.is_empty())


func _run(shards: Array, record_times: bool) -> int:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(RESULTS))
	for file: String in DirAccess.get_files_at(RESULTS):
		if file.begins_with("shard_"):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(RESULTS.path_join(file)))
	var started := Time.get_ticks_msec()
	var running: Array[Dictionary] = []
	for i: int in shards.size():
		running.append(_start(i + 1, shards[i]))
	print("Running in %s. The output goes to %s/shard_N.log." % [_count(running.size(), "process", "processes"), RESULTS.trim_prefix("res://")])
	var last_word := started
	var left := running.size()
	while left > 0:
		OS.delay_msec(100)
		left = 0
		for shard: Dictionary in running:
			if shard["done"]:
				continue
			_drain(shard)
			if OS.is_process_running(int(shard["pid"])):
				left += 1
				continue
			_drain(shard)
			shard["done"] = true
			shard["exit"] = OS.get_process_exit_code(int(shard["pid"]))
			shard["seconds"] = (Time.get_ticks_msec() - started) / 1000.0
			_finish(shard)
		if left > 0 and Time.get_ticks_msec() - last_word >= HEARTBEAT_MSEC:
			last_word = Time.get_ticks_msec()
			var still := "still running" if running.size() == 1 else "%d of %d still running" % [left, running.size()]
			print("  ... %s, %s so far." % [still, _clock((last_word - started) / 1000.0)])
	return _report(running, (Time.get_ticks_msec() - started) / 1000.0, record_times)


func _start(number: int, tests: Array[String]) -> Dictionary:
	var base := ProjectSettings.globalize_path(RESULTS.path_join("shard_%d" % number))
	var listed := PackedStringArray()
	for path: String in tests:
		listed.append("res://" + path)
	var args := PackedStringArray([
		"--headless", "--path", _dir, "-s", GUT,
		"-gconfig=", "-gtest=" + ",".join(listed), "-gexit", "-gignore_pause", "-gdisable_colors", "-glog=1",
		"-gjunit_xml_file=" + base + ".xml", "-gpre_run_script=" + HOOK,
	])
	# No -d: with the debugger on and no terminal, a script error stops GUT
	# before it reports, and the process still exits 0.
	var process: Dictionary = OS.execute_with_pipe(OS.get_executable_path(), args, false)
	return {
		"number": number, "tests": tests, "base": base, "pid": int(process.get("pid", -1)),
		"stdio": process.get("stdio"), "stderr": process.get("stderr"),
		"out": FileAccess.open(base + ".log", FileAccess.WRITE),
		"done": process.is_empty(), "exit": -1, "seconds": 0.0,
	}


## Moves what a process has written so far into its log, so its pipes never
## fill up and stop it.
func _drain(shard: Dictionary) -> void:
	var log_file: FileAccess = shard["out"]
	for key: String in ["stdio", "stderr"]:
		var pipe: FileAccess = shard[key]
		if pipe == null:
			continue
		while true:
			var chunk := pipe.get_buffer(65536)
			if chunk.is_empty():
				break
			if log_file != null:
				log_file.store_buffer(chunk)


func _finish(shard: Dictionary) -> void:
	if shard["out"] != null:
		(shard["out"] as FileAccess).close()
	var results := _read_results(shard)
	shard["results"] = results
	var failing: int = (results["failing"] as Array).size()
	print("  process %d done after %s: %d of %s, %s." % [shard["number"], _clock(shard["seconds"]),
		(results["scripts"] as Array).size(), _count((shard["tests"] as Array).size(), "script", "scripts"),
		"%d failing" % failing if failing > 0 else "all passing" if (results["missing"] as Array).is_empty() else "some did not run"])


## What a process's JUnit file says: scripts run, tests by status, failures
## with their messages; and the scripts it was given that it did not run.
func _read_results(shard: Dictionary) -> Dictionary:
	var out := {"scripts": [] as Array[String], "tests": 0, "passing": 0, "failing": [] as Array[String],
		"other": [] as Array[String], "times": {}, "missing": [] as Array[String], "xml": true}
	var xml := XMLParser.new()
	if xml.open(str(shard["base"]) + ".xml") != OK:
		out["xml"] = false
	else:
		var script := ""
		var test := ""
		var status := ""
		var in_failure := false
		while xml.read() == OK:
			var kind := xml.get_node_type()
			if kind == XMLParser.NODE_ELEMENT:
				var tag := xml.get_node_name()
				if tag == "testsuite":
					script = xml.get_named_attribute_value_safe("name")
					(out["scripts"] as Array[String]).append(script)
				elif tag == "testcase":
					test = xml.get_named_attribute_value_safe("name")
					status = xml.get_named_attribute_value_safe("status")
					out["tests"] = int(out["tests"]) + 1
					if status == "pass":
						out["passing"] = int(out["passing"]) + 1
					elif status != "fail":
						(out["other"] as Array[String]).append("%s: %s (%s)" % [script, test, status])
				elif tag == "failure":
					in_failure = true
					(out["failing"] as Array[String]).append("%s: %s" % [script, test])
			elif kind == XMLParser.NODE_ELEMENT_END and xml.get_node_name() == "failure":
				in_failure = false
			elif in_failure and (kind == XMLParser.NODE_CDATA or kind == XMLParser.NODE_TEXT):
				# XMLParser gives a CDATA section's text as its node name.
				var text := xml.get_node_name() if kind == XMLParser.NODE_CDATA else xml.get_node_data()
				if not text.strip_edges().is_empty():
					var failures: Array[String] = out["failing"]
					failures[failures.size() - 1] += "\n" + _indented(text.strip_edges(), 6)
	var timed: Variant = JSON.parse_string(FileAccess.get_file_as_string(str(shard["base"]) + ".xml.times.json"))
	if timed is Dictionary:
		out["times"] = timed
	for path: String in shard["tests"]:
		if not (out["scripts"] as Array[String]).has(path):
			(out["missing"] as Array[String]).append(path)
	return out


func _report(shards: Array[Dictionary], seconds: float, record_times: bool) -> int:
	var scripts := 0
	var tests := 0
	var passing := 0
	var failing: Array[String] = []
	var other: Array[String] = []
	var missing: Array[String] = []
	var times := {}
	var problems: Array[String] = []
	for shard: Dictionary in shards:
		var results: Dictionary = shard.get("results", {})
		if results.is_empty():
			problems.append("Process %d could not be started." % shard["number"])
			continue
		scripts += (results["scripts"] as Array).size()
		tests += int(results["tests"])
		passing += int(results["passing"])
		failing.append_array(results["failing"])
		other.append_array(results["other"])
		times.merge(results["times"], true)
		var log_path := "%s/shard_%d.log" % [RESULTS.trim_prefix("res://"), shard["number"]]
		if not bool(results["xml"]):
			problems.append("Process %d ended (exit code %d) without its results: see %s." % [shard["number"], shard["exit"], log_path])
		var log_text := FileAccess.get_file_as_string(str(shard["base"]) + ".log")
		for path: String in results["missing"]:
			missing.append("%s: %s (see %s)" % [path, _why_missing(log_text, path), log_path])
	var test_seconds := 0.0
	for path: String in times:
		test_seconds += float(times[path])
	print("")
	print("Totals")
	print("------")
	print("Scripts        %6d" % scripts)
	print("Tests          %6d" % tests)
	print("Passing Tests  %6d" % passing)
	print("Failing Tests  %6d" % failing.size())
	if not other.is_empty():
		print("Pending/risky  %6d" % other.size())
	print("Time           %s (%s of test time in %s)" % [_clock(seconds), _clock(test_seconds), _count(shards.size(), "process", "processes")])
	var slowest: Array = times.keys()
	slowest.sort_custom(func(a: String, b: String) -> bool: return float(times[a]) > float(times[b]))
	var named := PackedStringArray()
	for path: String in slowest.slice(0, 5):
		named.append("%s %s" % [path.get_file(), _clock(float(times[path]))])
	if not named.is_empty():
		print("Slowest        %s" % ", ".join(named))
	for line: String in other:
		print("  pending or risky: %s" % line)
	if not failing.is_empty():
		print("")
		for line: String in failing:
			print("FAILED %s" % line)
	for line: String in missing:
		print("DID NOT RUN %s" % line)
	for line: String in problems:
		print("PROBLEM %s" % line)
	if record_times:
		_record_times(times)
	print("")
	if failing.is_empty() and missing.is_empty() and problems.is_empty() and tests > 0:
		print("---- All %d tests passed ----" % tests)
		return 0
	if tests == 0 and problems.is_empty() and missing.is_empty():
		print("---- No tests ran ----")
		return 1
	print("---- %d failing, %s did not run, %s ----" % [failing.size(), _count(missing.size(), "script", "scripts"), _count(problems.size(), "problem", "problems")])
	return 1


## Why GUT left a script out, from its log: the parse error if there is one.
## A script that does not parse is skipped with only a warning, and the run
## otherwise passes.
func _why_missing(log_text: String, path: String) -> String:
	var lines := log_text.split("\n")
	var at := "GDScript::reload (res://%s:" % path
	for i: int in lines.size():
		if lines[i].contains(at) and i > 0:
			var line := lines[i].substr(lines[i].find(at) + at.length()).trim_suffix(")")
			return "%s (line %s)" % [lines[i - 1].strip_edges().trim_prefix("SCRIPT ERROR: "), line]
	return "GUT did not run it"


func _record_times(times: Dictionary) -> void:
	var all := _load_times()
	for path: String in times:
		all[path] = snappedf(float(times[path]), 0.1)
	var keys: Array = all.keys()
	keys.sort()
	var sorted := {}
	for key: String in keys:
		sorted[key] = all[key]
	var doc := {
		"about": "Seconds each test script took, written by tools/run_tests.gd --record-times. Used only to share scripts out between processes.",
		"seconds": sorted,
	}
	var file := FileAccess.open(TIMES, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(doc, "  ", false) + "\n")
		print("Kept the times of %s in %s." % [_count(times.size(), "script", "scripts"), TIMES.trim_prefix("res://")])


# --- Words -----------------------------------------------------------------------


func _sum(tests: Array[String], times: Dictionary) -> float:
	var total := 0.0
	for path: String in tests:
		total += _time_of(path, times)
	return total


func _longest(shards: Array, times: Dictionary) -> float:
	var most := 0.0
	for shard: Array in shards:
		var total := 0.0
		for path: String in shard:
			total += _time_of(path, times)
		most = maxf(most, total)
	return most


func _clock(seconds: float) -> String:
	if seconds < 60.0:
		return "%ds" % roundi(seconds)
	return "%dm%02ds" % [int(seconds) / 60, int(seconds) % 60]


func _count(n: int, one: String, many: String) -> String:
	return "%d %s" % [n, one if n == 1 else many]


func _shortened(items: PackedStringArray, most: int) -> String:
	if items.size() <= most:
		return ", ".join(items)
	return ", ".join(items.slice(0, most)) + " and %d more" % (items.size() - most)


func _indented(text: String, spaces: int) -> String:
	var pad := " ".repeat(spaces)
	return pad + text.replace("\n", "\n" + pad)
