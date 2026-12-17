extends GutTest
## The screen reaches the game only through an allowed list (architecture
## 2.1, rule 3): the player's actions (Simulation.ACTIONS), the views and
## keys Simulation lists for the screen, and the F3 overlay's two. It never
## holds a real adventurer, member of staff, quest or party, so it cannot
## read what no view shows.
##
## It also keeps hover short (UX-F2): no tooltip written in the screen's code
## is longer than 40 characters or runs over a line, and UiKit.tip() cuts
## whatever is made up as the game runs to the same.

const NoIds := preload("res://tests/test_no_content_ids.gd")
const UiKit := preload("res://ui/ui_kit.gd")

## Other things of Simulation's the screen may touch, and why.
const ALSO := {
	"new": "Main makes the game",
	"cache_views": "Main turns the view cache on",
	"snapshot": "Main saves the campaign: the whole state, as plain data it never reads",
	"from_save": "Main continues a saved campaign",
	"data": "Main loads a save onto the content the game is running",
}
## Methods the screen calls by name, with call(), and whose they are.
const CALLED_BY_NAME := {
	"look_in": "the action, called by a room view on the simulation it was handed",
	"drop_folder": "a screen method on the desk, not the simulation's",
	"is_writing": "a screen method on a Blank (ui/paper/blank.gd), asked of whatever has the keyboard; not the simulation's",
	"page_of": "a screen method on a Page (the question sheet's body), asked which page a block is on; not the simulation's",
	"turn_to": "a screen method on a Paper, looked for to find the paper a page is in; not the simulation's",
	"add_block": "a screen method on a Paper, called on the paper a report is written on; not the simulation's",
}
## Hover names a thing and nothing more (UX-F2, build brief 6.6).
const TIP_LENGTH := 40
## The simulation's other classes the screen may name, what of them, and why.
const OTHER_CLASSES := {
	"GameData": [["load_default"], "Main loads the content and checks it at the start"],
	"Rooms": [["NAMES", "where_words"], "the rooms' names, and where someone is in words, which are words, not state"],
	"Downtime": [["OUT"], "the word for the room of someone out in town for the day, not state"],
	"Chemistry": [["pair_key"], "the F3 overlay reads pairs from debug_view"],
	"SaveFile": [["PATH", "fingerprint", "pack", "unpack", "missing", "write", "read"], "Main writes and reads the save file"],
	"Segments": [["left_for"], "how many more times an action can be stamped today, read from the view: a number, not state"],
	"PlotContent": [["LOOT_PREFIX"], "the item art knows a piece a plot's band brings back by its id's prefix: a word, not state"],
	"Reading": [["stock_test_shelf"], "with --reading-test, Main stocks the new campaign it makes, before play, to try the glass on"],
}

var _code: Array = []
var _strings: Array = []


func before_all() -> void:
	var reader: GutTest = NoIds.new()
	reader._read_dir("res://ui")
	_code = reader._code
	_strings = reader._strings
	reader.free()


func _allowed() -> Dictionary:
	var out := {}
	for list: Array in [Simulation.ACTIONS, Simulation.SCREEN_VIEWS, Simulation.SCREEN_KEYS, Simulation.SCREEN_DEBUG, ALSO.keys()]:
		for name: Variant in list:
			out[str(name)] = true
	return out


func _at(entry: Array) -> String:
	return "%s:%d" % [str(entry[0]).trim_prefix("res://"), int(entry[1])]


func _sim_classes() -> Array[String]:
	var out: Array[String] = []
	var pattern := RegEx.new()
	pattern.compile("(?m)^class_name\\s+(\\w+)")
	for file_name: String in DirAccess.get_files_at("res://sim"):
		if file_name.ends_with(".gd"):
			var found := pattern.search(FileAccess.get_file_as_string("res://sim".path_join(file_name)))
			if found != null:
				out.append(found.get_string(1))
	return out


func test_every_use_of_the_simulation_is_an_action_or_a_listed_view() -> void:
	assert_gt(_code.size(), 5000, "the screen's code was read")
	var allowed := _allowed()
	var use := RegEx.new()
	use.compile("\\b(?:sim|simulation|Simulation)\\.(\\w+)")
	var found: Array[String] = []
	var seen := {}
	for entry: Array in _code:
		for hit: RegExMatch in use.search_all(str(entry[2])):
			var name := hit.get_string(1)
			seen[name] = true
			if not allowed.has(name) and name != "call" and name != "has_method":
				found.append("%s uses %s" % [_at(entry), name])
	assert_eq(found, [] as Array[String], "the screen reads views and takes actions; add a view, do not reach in")
	assert_true(seen.has("view") and seen.has("end_day"), "the scan sees real uses")


func test_whatever_is_called_by_name_is_known() -> void:
	var by_name := RegEx.new()
	by_name.compile("\\.(?:call|call_deferred|has_method)\\(\\s*$")
	var found: Array[String] = []
	for i: int in range(_strings.size()):
		var entry: Array = _strings[i]
		var name := str(entry[2])
		if CALLED_BY_NAME.has(name) or not name.is_valid_identifier():
			continue
		# A string that is the first argument of call() or has_method().
		var line := FileAccess.get_file_as_string(str(entry[0])).split("\n")[int(entry[1]) - 1]
		if line.contains(".call(\"%s\"" % name) or line.contains(".has_method(\"%s\"" % name) \
				or line.contains("Callable(sim, \"%s\"" % name):
			found.append("%s calls %s by name" % [_at(entry), name])
	assert_eq(found, [] as Array[String], "list it in CALLED_BY_NAME with whose it is")
	assert_has(Simulation.ACTIONS, "look_in")


func test_the_screen_names_no_other_class_of_the_simulation() -> void:
	var found: Array[String] = []
	for cls: String in _sim_classes():
		if cls == "Simulation":
			continue
		var use := RegEx.new()
		use.compile("\\b%s\\b(?:\\.(\\w+))?" % cls)
		for entry: Array in _code:
			for hit: RegExMatch in use.search_all(str(entry[2])):
				var member := hit.get_string(1)
				if not OTHER_CLASSES.has(cls) or (not member.is_empty() and not (OTHER_CLASSES[cls][0] as Array).has(member)):
					found.append("%s names %s%s" % [_at(entry), cls, "" if member.is_empty() else "." + member])
	assert_eq(found, [] as Array[String], "the screen holds views, never the game's own objects")


func test_only_main_holds_the_simulation() -> void:
	var holds := RegEx.new()
	holds.compile(":\\s*Simulation\\b|Simulation\\.new\\(")
	var found: Array[String] = []
	for entry: Array in _code:
		if holds.search(str(entry[2])) != null and not str(entry[0]).ends_with("ui/main.gd"):
			found.append(_at(entry))
	assert_eq(found, [] as Array[String])


## Every string written in the screen's code on a line that sets a tooltip:
## the whole of it, or the pieces of one put together there. A tooltip handed
## whole to UiKit.tip() is left out: tip() cuts it, whatever it is made of.
func _tooltip_literals() -> Array:
	var sets := RegEx.new()
	sets.compile("\\btooltip_text\\s*=(?!=)")
	var cut := RegEx.new()
	cut.compile("\\btooltip_text\\s*=\\s*(?:UiKit\\.)?tip\\(")
	var lines := {}
	for entry: Array in _code:
		if sets.search(str(entry[2])) != null and cut.search(str(entry[2])) == null:
			lines["%s:%d" % [entry[0], int(entry[1])]] = true
	var out: Array = []
	for entry: Array in _strings:
		if lines.has("%s:%d" % [entry[0], int(entry[1])]):
			out.append(entry)
	return out


func test_no_tooltip_in_the_code_is_longer_than_a_short_line() -> void:
	var literals := _tooltip_literals()
	assert_gt(literals.size(), 20, "the scan sees the tooltips the code sets")
	var found: Array[String] = []
	for entry: Array in literals:
		var raw := str(entry[2])
		if raw.contains("\\n"):
			found.append("%s runs over a line: %s" % [_at(entry), raw])
		# As it reads on screen: an escaped character is one character.
		var shown := raw.c_unescape()
		if shown.length() > TIP_LENGTH:
			found.append("%s is %d characters: %s" % [_at(entry), shown.length(), raw])
	assert_eq(found, [] as Array[String],
		"hover names a thing in one line of at most %d characters; the rest goes on a paper, or through UiKit.tip()" % TIP_LENGTH)


func test_tip_cuts_hover_text_to_one_short_line() -> void:
	assert_eq(UiKit.tip("The day book"), "The day book", "a short name is left alone")
	assert_eq(UiKit.tip(""), "")
	var exact := "x".repeat(TIP_LENGTH)
	assert_eq(UiKit.tip(exact), exact, "%d characters fit" % TIP_LENGTH)
	var cut := UiKit.tip("x".repeat(TIP_LENGTH + 1))
	assert_eq(cut.length(), TIP_LENGTH, "one more is cut to fit")
	assert_true(cut.ends_with("\u2026"), "and ends in an ellipsis")
	assert_eq(UiKit.tip("Jory Brask\nYard master\nWould like a word"), "Jory Brask", "only the first line")
	assert_eq(UiKit.tip("  Jory Brask  \n"), "Jory Brask")
	for text: String in ["The Training Yard, where Jory Brask keeps the weapon rack and the board",
			"A long first line that runs on and on past the end\nand a second", "word " .repeat(30),
			"x".repeat(39) + " y", "\n\nNothing on the first line"]:
		var tip := UiKit.tip(text)
		assert_lte(tip.length(), TIP_LENGTH, "at most %d characters: %s" % [TIP_LENGTH, tip])
		assert_false(tip.contains("\n"), "one line: %s" % tip)
