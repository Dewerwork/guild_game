extends "res://ui/modal.gd"
## The adventurer file: name, class, claimed rank, tested rank once tested,
## condition, past quests in words, and the player's own notes. Talk is free;
## a rank test is stamped and paid from the desk budget.

signal talk_requested(adventurer_id: String)
signal rank_test_requested(adventurer_id: String)
signal file_closed(adventurer_id: String, notes: String)

var adventurer_id: String = ""
var _notes: TextEdit
var _speech_box: PanelContainer
var _speech: Label
var _error: Label


func _init() -> void:
	super(620.0)


func open_file(adventurer: Dictionary, view: Dictionary) -> void:
	UiKit.clear(body)
	adventurer_id = str(adventurer["id"])
	body.add_child(UiKit.heading("Adventurer file"))

	var sheet := UiKit.paper(12)
	var sheet_column := UiKit.vbox(4)
	sheet.add_child(sheet_column)
	sheet_column.add_child(UiKit.label(str(adventurer["name"]), UiKit.INK, UiKit.HEADING_SIZE))
	sheet_column.add_child(UiKit.label("Class: %s" % adventurer["class"], UiKit.INK))
	sheet_column.add_child(UiKit.label("Claimed rank: %s" % adventurer["claimed_rank"], UiKit.INK))
	if adventurer.has("tested_rank"):
		sheet_column.add_child(UiKit.label("Tested rank: %s" % adventurer["tested_rank"], UiKit.INK_DANGER))
	else:
		sheet_column.add_child(UiKit.label("Tested rank: not tested", UiKit.INK_FAINT))
	var condition := str(adventurer["condition"])
	var condition_text := "Condition: %s" % condition
	if adventurer["waiting_debrief"]:
		condition_text += ", back and waiting for a debrief"
	sheet_column.add_child(UiKit.label(condition_text, UiKit.condition_color(condition, true) if condition != "Healthy" else UiKit.INK))

	sheet_column.add_child(UiKit.label("Past quests", UiKit.INK_FAINT, UiKit.SMALL_SIZE))
	var history: Array = adventurer["history"]
	if history.is_empty():
		sheet_column.add_child(UiKit.label("None yet.", UiKit.INK_FAINT))
	for entry: Dictionary in history:
		sheet_column.add_child(UiKit.wrapped("Day %d  ·  %s  ·  %s, came back %s" % [
			entry["day"], entry["quest"], entry["outcome"], entry["condition"]], UiKit.INK))
	body.add_child(sheet)

	_speech_box = UiKit.panel(UiKit.ROW, UiKit.PANEL_BORDER, 10)
	_speech = UiKit.wrapped("", UiKit.TEXT)
	_speech.name = "Speech"
	_speech_box.add_child(_speech)
	_speech_box.visible = false
	body.add_child(_speech_box)

	body.add_child(UiKit.label("Your notes", UiKit.TEXT_FAINT, UiKit.SMALL_SIZE))
	_notes = TextEdit.new()
	_notes.name = "Notes"
	_notes.text = str(adventurer["notes"])
	_notes.placeholder_text = "Anything you want to remember about them. Notes last for this session."
	_notes.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_notes.custom_minimum_size = Vector2(0, 84)
	body.add_child(_notes)

	_error = UiKit.wrapped("", UiKit.DANGER)
	body.add_child(_error)

	var buttons := UiKit.hbox(10)
	var talk := UiKit.button("Talk", "Talk")
	talk.disabled = view["month_over"]
	talk.pressed.connect(func() -> void: talk_requested.emit(adventurer_id))
	buttons.add_child(talk)
	var cost := int(view["rank_test_cost"])
	var test := UiKit.button("Rank test (%d c)" % cost, "RankTest")
	test.disabled = adventurer.has("tested_rank") or int(view["slots_left"]) <= 0 \
		or int(view["desk_budget"]) < cost or view["month_over"]
	test.pressed.connect(func() -> void: rank_test_requested.emit(adventurer_id))
	buttons.add_child(test)
	buttons.add_child(UiKit.spacer())
	var done := UiKit.button("Close", "CloseFile")
	done.custom_minimum_size = Vector2(100, 0)
	done.pressed.connect(close_file)
	buttons.add_child(done)
	body.add_child(buttons)
	open()


func show_speech(line: String, injury_line: String) -> void:
	var text := "\"%s\"" % line
	if not injury_line.is_empty():
		text += "\n\"%s\"" % injury_line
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
