extends "res://ui/paper/paper.gd"
## The rune sheet in the reading kit (desk build brief DS5; dispatch puzzle
## K3, brief 8): a small paper beside the glass. It names the piece on the
## mat and what the glass has shown of it, lists what the piece could still
## be (the row's "sheet", Reading.candidates) and holds the call's rows:
## skill, boost, grants and mark. Where the sheet leaves only one thing in a
## row, the call names it already.
##
## It goes up and down with its kit and keeps the call's picks meanwhile
## (DR-30): it is never put down on its own, nor moved about the desk.

## The whole card named: {"skill", "boost", "grants", "mark", "level"}.
signal call_made(card: Dictionary)
## A pick was made: the book of enchantments turns to its line (DS7;
## enchantments-book-requirements 3.1), a block of
## Simulation.enchantments_view(): the skill's cell in the grid ("grid" for
## no skill), the impact rune for a count, the mark among the curses.
signal looked_up(block: String)

## What the call names so far: skill id ("" for none), boost, grants, and
## the mark's index in the sheet's marks; null or -1 where nothing is picked.
var guess := {"skill": null, "boost": -1, "grants": -1, "mark": -1}
var _row: Dictionary = {}
var _picked: int = -1


func _init() -> void:
	super("runes")
	name = "RuneSheet"
	outside_puts_down = false


## Shows the sheet for the piece on the mat (its armoury row, {} for none),
## with the rune picked in the glass (-1 for none).
func show_for(row: Dictionary, picked: int) -> void:
	_row = row
	_picked = picked
	_draw_sheet()
	open()
	# It lies in its kit, not slid in from the edge of the picture.
	if _slide != null and _slide.is_valid():
		_slide.kill()
	position = _place


## A new piece on the mat: the call starts again.
func forget() -> void:
	guess = {"skill": null, "boost": -1, "grants": -1, "mark": -1}


## It goes down with its kit, never on its own.
func put_away() -> void:
	pass


func _gui_input(event: InputEvent) -> void:
	# Lying in its kit, it is not moved about.
	if event is InputEventMouseButton or event is InputEventMouseMotion:
		accept_event()


func _draw_sheet() -> void:
	clear()
	add_heading("The rune sheet")
	if _row.is_empty():
		add_text("Lay an unread piece on the mat, then swing the glass over it to read it.", "faint")
		return
	add_block(UiKit.hand(str(_row["name"]), PRINT_SIZE + 2))
	add_text(str(_row.get("card", "")), "faint")
	if not _row.has("reading"):
		add_text("Swing the glass over it to read it. The first time each day, that takes a time slot.", "faint")
		return
	var reading: Dictionary = _row["reading"]
	var headings: Dictionary = reading.get("headings", {})
	add_text(slot_words(reading, _picked), "faint")
	var sheet: Dictionary = reading["sheet"]
	_preset(sheet)
	var skill_choices: Array = []
	for skill: Variant in sheet["skills"]:
		skill_choices.append([str((sheet["skill_names"] as Dictionary).get(skill, skill)), skill])
	_choice_row(str(headings.get("skill", "")), "Skill", skill_choices, "skill",
		func(skill: Variant) -> String: return "grid" if str(skill).is_empty() else "skill_" + str(skill))
	_choice_row(str(headings.get("boost", "")), "Boost", (sheet["boost"] as Array).map(func(n: int) -> Array: return ["+%d" % n, n]), "boost",
		func(_n: Variant) -> String: return "rune_boost")
	_choice_row(str(headings.get("grants", "")), "Grants", (sheet["grants"] as Array).map(func(n: int) -> Array: return [str(n), n]), "grants",
		func(_n: Variant) -> String: return "rune_grant")
	var marks: Array = []
	for i: int in (sheet["marks"] as Array).size():
		marks.append([str(sheet["mark_names"][i]), i])
	_choice_row(str(headings.get("mark", "")), "Mark", marks, "mark", func(i: Variant) -> String:
		return mark_block(str(((sheet["marks"] as Array)[int(i)] as Dictionary).get("kind", ""))))
	var call := UiKit.button("Make the call", "MakeCall")
	call.disabled = guess["skill"] == null or int(guess["boost"]) < 0 or int(guess["grants"]) < 0 or int(guess["mark"]) < 0
	call.pressed.connect(func() -> void:
		var mark: Dictionary = (sheet["marks"] as Array)[int(guess["mark"])]
		call_made.emit({"skill": str(guess["skill"]), "boost": int(guess["boost"]), "grants": int(guess["grants"]),
			"mark": str(mark["kind"]), "level": int(mark["level"])}))
	add_buttons([call])


## Where the sheet leaves only one thing in a row, the call names it.
func _preset(sheet: Dictionary) -> void:
	if (sheet["skills"] as Array).size() == 1:
		guess["skill"] = str(sheet["skills"][0])
	elif guess["skill"] != null and not (sheet["skills"] as Array).has(guess["skill"]):
		guess["skill"] = null
	for key: String in ["boost", "grants"]:
		if (sheet[key] as Array).size() == 1:
			guess[key] = int(sheet[key][0])
		elif not (sheet[key] as Array).has(guess[key]):
			guess[key] = -1
	if (sheet["marks"] as Array).size() == 1:
		guess["mark"] = 0
	elif int(guess["mark"]) >= (sheet["marks"] as Array).size():
		guess["mark"] = -1


func _choice_row(heading: String, node_name: String, choices: Array, key: String, block_of: Callable) -> void:
	# The heading goes over the page with its row.
	add_text(heading, "faint").set_meta(Page.KEEP_WITH_NEXT, true)
	var row := HFlowContainer.new()
	row.name = "Choose%s" % node_name
	row.add_theme_constant_override("h_separation", 4)
	for choice: Array in choices:
		var value: Variant = choice[1]
		var box := UiKit.button(str(choice[0]), "%s_%s" % [node_name, str(value) if str(value) != "" else "none"])
		UiKit.rank_box(box, guess[key] != null and guess[key] == value)
		box.pressed.connect(func() -> void:
			guess[key] = value
			_draw_sheet()
			looked_up.emit(str(block_of.call(value))))
		row.add_child(box)
	add_block(row)


## The book of enchantments' block for a mark on the sheet: the curse's
## own entry, or the mark runes' heading for no mark.
static func mark_block(kind: String) -> String:
	return "mark" if kind.is_empty() else "curse_" + kind


## What is known of the rune picked in the glass: what lit it, or what was
## tried on it.
static func slot_words(reading: Dictionary, picked: int) -> String:
	var slot := picked_slot(reading, picked)
	if slot.is_empty():
		return "Drag a jar onto a rune in the glass, or pick a rune and then a jar."
	if bool(slot["burnt"]):
		return "Burnt out%s." % (": it was %s" % slot["rune_name"] if bool(slot["lit"]) else "")
	if bool(slot["lit"]):
		return "Lit: %s. Working it again strains it." % slot["rune_name"]
	var said: Array[String] = []
	for aspect: Variant in slot["not"]:
		said.append("%s did nothing" % reagent_name(reading, str(aspect)))
	for aspect: Variant in slot["flared"]:
		said.append("%s flared" % reagent_name(reading, str(aspect)))
	return "Not read yet." if said.is_empty() else "Tried here: %s." % ", ".join(PackedStringArray(said))


static func picked_slot(reading: Dictionary, picked: int) -> Dictionary:
	for slot: Dictionary in reading.get("slots", []):
		if int(slot["position"]) == picked:
			return slot
	return {}


static func reagent_name(reading: Dictionary, aspect: String) -> String:
	for reagent: Dictionary in reading.get("tray", []):
		if str(reagent["aspect"]) == aspect:
			return str(reagent["name"])
	return aspect
