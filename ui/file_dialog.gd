extends "res://ui/modal.gd"
## The adventurer file: name, class, claimed rank, tested rank once tested,
## condition, past quests in words, and the player's own notes, with a chat
## beside it. Talk is free; a rank test is stamped and paid from the desk budget.

signal talk_requested(adventurer_id: String)
signal choice_requested(key: String, choice_id: String)
signal rank_test_requested(adventurer_id: String)
signal file_closed(adventurer_id: String, notes: String)

const ConversationView := preload("res://ui/conversation_view.gd")

var adventurer_id: String = ""
var chat: ConversationView
var _talk: Button
var _notes: TextEdit
var _error: Label
var _month_over: bool = false


func _init() -> void:
	super(1000.0)


func open_file(adventurer: Dictionary, view: Dictionary) -> void:
	UiKit.clear(body)
	adventurer_id = str(adventurer["id"])
	_month_over = view["month_over"]
	body.add_child(UiKit.heading("Adventurer file"))

	var columns := UiKit.hbox(14)
	body.add_child(columns)
	var left := UiKit.vbox(10)
	left.custom_minimum_size = Vector2(440, 0)
	columns.add_child(left)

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
	left.add_child(sheet)

	left.add_child(UiKit.label("Your notes", UiKit.TEXT_FAINT, UiKit.SMALL_SIZE))
	_notes = TextEdit.new()
	_notes.name = "Notes"
	_notes.text = str(adventurer["notes"])
	_notes.placeholder_text = "Anything you want to remember about them. Notes last for this session."
	_notes.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_notes.custom_minimum_size = Vector2(0, 84)
	_notes.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(_notes)

	var right := UiKit.vbox(8)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(right)
	right.add_child(UiKit.label("Talk", UiKit.TEXT_FAINT, UiKit.SMALL_SIZE))
	chat = ConversationView.new(220.0)
	chat.name = "Chat"
	chat.choice_pressed.connect(func(choice_id: String) -> void:
		choice_requested.emit(Simulation.chat_key(adventurer_id), choice_id))
	chat.visible = false
	right.add_child(chat)
	_talk = UiKit.button("Talk", "Talk")
	_talk.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_talk.disabled = _month_over
	_talk.pressed.connect(func() -> void: talk_requested.emit(adventurer_id))
	right.add_child(_talk)

	_error = UiKit.wrapped("", UiKit.DANGER)
	body.add_child(_error)

	var buttons := UiKit.hbox(10)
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


## Shows the chat. While it is open, Talk waits; once it has ended, Talk starts another.
func show_chat(view: Dictionary) -> void:
	if chat == null or view.is_empty():
		return
	chat.visible = true
	chat.show_conversation(view)
	_talk.text = "Talk again" if view["ended"] else "Talk"
	_talk.visible = view["ended"]
	_talk.disabled = _month_over


func show_error(text: String) -> void:
	_error.text = text


func notes_text() -> String:
	return _notes.text if _notes != null else ""


## Closes the file and hands back the notes so they can be kept.
func close_file() -> void:
	var notes := notes_text()
	var closing_id := adventurer_id
	close()
	chat = null
	file_closed.emit(closing_id, notes)
