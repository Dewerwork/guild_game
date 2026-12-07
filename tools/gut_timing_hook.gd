extends GutHookScript
## Times each test script from its start to the next one's, before_all and
## after_all included, for tools/run_tests.gd: GUT's own times are only the
## sum of a script's tests, and some scripts do most of their work in
## before_all (test_tallies.gd plays its campaigns there). Run by GUT as the
## pre-run hook (-gpre_run_script); writes {"tests/test_x.gd": seconds} next
## to the JUnit file (-gjunit_xml_file=PATH), as PATH.times.json.

var _times := {}
var _current := ""
var _started_usec := 0


func run() -> Variant:
	gut.start_script.connect(_on_start_script)
	gut.end_script.connect(_on_end_script)
	gut.end_run.connect(_on_end_run)
	return null


func _on_start_script(collected: Variant) -> void:
	# A script GUT skips never ends, so a start also ends the one before.
	_on_end_script()
	_current = str(collected.path).trim_prefix("res://")
	_started_usec = Time.get_ticks_usec()


func _on_end_script() -> void:
	if _current.is_empty():
		return
	_times[_current] = float(_times.get(_current, 0.0)) + (Time.get_ticks_usec() - _started_usec) / 1000000.0
	_current = ""


func _on_end_run() -> void:
	_on_end_script()
	var out := _times_path()
	if out.is_empty():
		return
	var file := FileAccess.open(out, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(_times, "  ", true))


func _times_path() -> String:
	for arg: String in OS.get_cmdline_args():
		if arg.begins_with("-gjunit_xml_file="):
			return arg.trim_prefix("-gjunit_xml_file=") + ".times.json"
	return ""
