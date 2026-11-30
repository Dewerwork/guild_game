extends "res://ui/modal.gd"
## The adventurer file: their likeness, name, class, claimed rank, tested rank
## once tested, condition, past quests in words, and the player's own notes.
## Talk is free; a rank test is stamped and paid from the desk budget.

signal talk_requested(adventurer_id: String)
signal rank_test_requested(adventurer_id: String)
signal file_closed(adventurer_id: String, notes: String)

const Figures := preload("res://ui/art/figures.gd")
const Pixel := preload("res://ui/art/pixel.gd")

var adventurer_id: String = ""
var _notes: TextEdit
var _speech_box: PanelContainer
var _speech: Label
var _error: Label


func _init() -> void:
	super(640.0)


func open_file(adventurer: Dictionary, view: Dictionary) -> void:
	UiKit.clear(body)
	adventurer_id = str(adventurer["id"])
	add_heading("Adventurer file")

	var top := UiKit.hbox(18)
	body.add_child(top)
	top.add_child(_portrait(adventurer))

	var sheet_column := UiKit.vbox(3)
	sheet_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sheet_column)
	var name_label := UiKit.title(str(adventurer["name"]), UiKit.INK, 22)
	sheet_column.add_child(name_label)
	sheet_column.add_child(UiKit.label("Class: %s" % adventurer["class"], UiKit.INK))
	sheet_column.add_child(UiKit.label("Claimed rank: %s" % adventurer["claimed_rank"], UiKit.INK))
	if adventurer.has("tested_rank"):
		var tested := UiKit.label("Tested rank: %s" % adventurer["tested_rank"], UiKit.STAMP_RED)
		tested.add_theme_font_override("font", UiKit.bold_font())
		sheet_column.add_child(tested)
	else:
		sheet_column.add_child(UiKit.label("Tested rank: not tested", UiKit.INK_FAINT))
	var condition := str(adventurer["condition"])
	var condition_text := "Condition: %s" % condition
	if adventurer["waiting_debrief"]:
		condition_text += ", back and waiting for a debrief"
	sheet_column.add_child(UiKit.wrapped(condition_text,
		UiKit.condition_color(condition) if condition != "Healthy" else UiKit.INK))

	sheet_column.add_child(UiKit.rule())
	var past := UiKit.label("Past quests", UiKit.INK_FAINT, UiKit.SMALL_SIZE)
	past.add_theme_font_override("font", UiKit.bold_font())
	sheet_column.add_child(past)
	var history: Array = adventurer["history"]
	if history.is_empty():
		sheet_column.add_child(UiKit.label("None yet.", UiKit.INK_FAINT))
	for entry: Dictionary in history:
		sheet_column.add_child(UiKit.wrapped("Day %d  ·  %s  ·  %s, came back %s" % [
			entry["day"], entry["quest"], entry["outcome"], entry["condition"]], UiKit.INK, 14))

	_speech_box = PanelContainer.new()
	var bubble := UiKit.style(Color(1, 1, 1, 0.45), Color(UiKit.INK, 0.6), 10)
	bubble.set_border_width_all(2)
	bubble.set_corner_radius_all(10)
	_speech_box.add_theme_stylebox_override("panel", bubble)
	_speech = UiKit.wrapped("", UiKit.INK)
	_speech.name = "Speech"
	_speech_box.add_child(_speech)
	_speech_box.visible = false
	body.add_child(_speech_box)

	var notes_label := UiKit.label("Your notes", UiKit.INK_FAINT, UiKit.SMALL_SIZE)
	notes_label.add_theme_font_override("font", UiKit.bold_font())
	body.add_child(notes_label)
	_notes = TextEdit.new()
	_notes.name = "Notes"
	_notes.text = str(adventurer["notes"])
	_notes.placeholder_text = "Anything you want to remember about them. Notes last for this session."
	_notes.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_notes.custom_minimum_size = Vector2(0, 78)
	body.add_child(_notes)

	_error = UiKit.wrapped("", UiKit.INK_DANGER)
	body.add_child(_error)

	var talk := UiKit.button("Talk", "Talk")
	talk.disabled = view["month_over"]
	talk.pressed.connect(func() -> void: talk_requested.emit(adventurer_id))
	var cost := int(view["rank_test_cost"])
	var test := UiKit.stamp_button("Rank test (%d c)" % cost, "RankTest")
	test.disabled = adventurer.has("tested_rank") or int(view["slots_left"]) <= 0 \
		or int(view["desk_budget"]) < cost or view["month_over"]
	test.pressed.connect(func() -> void: rank_test_requested.emit(adventurer_id))
	var done := UiKit.button("Close", "CloseFile")
	done.custom_minimum_size = Vector2(100, 0)
	done.pressed.connect(close_file)
	var row := add_buttons([done])
	row.add_child(talk)
	row.move_child(talk, 0)
	row.add_child(test)
	row.move_child(test, 1)
	open()


## Their likeness, drawn large in a little frame, as if clipped to the file.
func _portrait(adventurer: Dictionary) -> Control:
	var frame := PanelContainer.new()
	var box := UiKit.style(Color(0.776, 0.690, 0.537), Color(UiKit.INK, 0.55), 6)
	box.set_border_width_all(2)
	frame.add_theme_stylebox_override("panel", box)
	frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var id := str(adventurer["id"])
	var image := Figures.image(str(adventurer["class"]), Figures.look_for(id), str(adventurer["condition"]))
	frame.add_child(UiKit.picture(Pixel.texture(Pixel.scaled(image, 4))))
	return frame


func show_speech(line: String, injury_line: String) -> void:
	var text := "“%s”" % line
	if not injury_line.is_empty():
		text += "\n“%s”" % injury_line
	_speech.text = text
	_speech_box.visible = true


func show_error(text: String) -> void:
	_error.text = text


func notes_text() -> String:
	return _notes.text if _notes != null else ""


## Closes the file and hands back the notes so they can be kept.
func close_file() -> void:
	var notes := notes_text()
	var closing_id := adventurer_id
	close()
	file_closed.emit(closing_id, notes)
