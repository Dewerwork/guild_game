extends "res://ui/modal.gd"
## The adventurer file: their likeness, name, the class and rank on file
## (with what they claimed), tested rank once tested, condition, pay earned,
## past quests in words, and the player's own notes, which start with what
## they said at sign-up. A chat sits beside it. Talk is free; a rank test is
## stamped and paid from the desk budget.
##
## If they have come to the counter, what they want sits above the chat, with
## what you can do about it: send them, offer them something off the board,
## say no and why, or talk.

signal talk_requested(adventurer_id: String)
signal approve_requested(adventurer_id: String, quest_id: String)
signal offer_requested(adventurer_id: String, quest_id: String)
signal refuse_requested(adventurer_id: String)
signal choice_requested(key: String, choice_id: String)
signal rank_test_requested(adventurer_id: String)
signal file_closed(adventurer_id: String, notes: String)

const ConversationView := preload("res://ui/conversation_view.gd")
const Figures := preload("res://ui/art/figures.gd")
const Pixel := preload("res://ui/art/pixel.gd")

var adventurer_id: String = ""
var chat: ConversationView
var _talk: Button
var _notes: TextEdit
var _error: Label
var _answer: Label
var _campaign_over: bool = false

const REQUEST_HEADS := {
	"slip": "At the counter, with a slip off the board",
	"work": "At the counter, asking for work",
	"accepted": "Said yes, and waiting to be sent",
	"talk": "At the counter, wanting to talk",
	"leaving": "At the counter, handing in their papers",
}


func _init() -> void:
	super(1040.0)


func open_file(adventurer: Dictionary, view: Dictionary) -> void:
	UiKit.clear(body)
	adventurer_id = str(adventurer["id"])
	_campaign_over = view["campaign_over"]
	add_heading("Adventurer file")

	var columns := UiKit.hbox(22)
	body.add_child(columns)
	var left := UiKit.vbox(8)
	left.custom_minimum_size = Vector2(540, 0)
	columns.add_child(left)

	var top := UiKit.hbox(18)
	left.add_child(top)
	top.add_child(_portrait(adventurer))

	var sheet_column := UiKit.vbox(3)
	sheet_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sheet_column)
	var name_label := UiKit.title(str(adventurer["name"]), UiKit.INK, 22)
	sheet_column.add_child(name_label)
	var class_text := "Class on file: %s" % adventurer["class"]
	if adventurer["claimed_class"] != adventurer["class"]:
		class_text += " (says %s)" % adventurer["claimed_class"]
	sheet_column.add_child(UiKit.label(class_text, UiKit.INK))
	var rank_text := "Claimed rank: %s" % adventurer["claimed_rank"]
	if not str(adventurer["rank_on_file"]).is_empty() and adventurer["rank_on_file"] != adventurer["claimed_rank"]:
		rank_text = "Rank on file: %s (claimed %s)" % [adventurer["rank_on_file"], adventurer["claimed_rank"]]
	sheet_column.add_child(UiKit.label(rank_text, UiKit.INK))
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
	var signed := int(adventurer["signed_day"])
	var facts := "%s, aged %d" % [adventurer["people"], adventurer["age"]] if int(adventurer["age"]) > 0 else ""
	if signed > 0:
		facts += ("  ·  " if not facts.is_empty() else "") + "signed on day %d" % signed
	facts += ("  ·  " if not facts.is_empty() else "") + "earned %d copper" % adventurer["earned"]
	sheet_column.add_child(UiKit.wrapped(facts, UiKit.INK_FAINT, UiKit.SMALL_SIZE))
	if not str(adventurer["description"]).is_empty():
		sheet_column.add_child(UiKit.wrapped(str(adventurer["description"]), UiKit.INK_FAINT, UiKit.SMALL_SIZE))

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

	left.add_child(_caption("Your notes"))
	_notes = TextEdit.new()
	_notes.name = "Notes"
	_notes.text = str(adventurer["notes"])
	_notes.placeholder_text = "Anything you want to remember about them. Notes last for this session."
	_notes.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_notes.custom_minimum_size = Vector2(0, 78)
	_notes.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(_notes)

	var right := UiKit.vbox(8)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(right)
	_answer = null
	if adventurer.has("request"):
		right.add_child(_request_box(adventurer["request"], view))
	right.add_child(_caption("Talk"))
	# A request at the counter takes room from the chat, so the file still fits on screen.
	chat = ConversationView.new(110.0 if adventurer.has("request") else 240.0)
	chat.name = "Chat"
	chat.choice_pressed.connect(func(choice_id: String) -> void:
		choice_requested.emit(Simulation.chat_key(adventurer_id), choice_id))
	chat.visible = false
	right.add_child(chat)
	_talk = UiKit.button("Talk", "Talk")
	_talk.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_talk.disabled = _campaign_over
	_talk.pressed.connect(func() -> void: talk_requested.emit(adventurer_id))
	right.add_child(_talk)

	_error = UiKit.wrapped("", UiKit.INK_DANGER)
	body.add_child(_error)

	var cost := int(view["rank_test_cost"])
	var test := UiKit.stamp_button("Rank test (%d c)" % cost, "RankTest")
	test.disabled = adventurer.has("tested_rank") or int(view["slots_left"]) <= 0 \
		or int(view["desk_budget"]) < cost or view["campaign_over"]
	test.pressed.connect(func() -> void: rank_test_requested.emit(adventurer_id))
	var done := UiKit.button("Close", "CloseFile")
	done.custom_minimum_size = Vector2(100, 0)
	done.pressed.connect(close_file)
	var row := add_buttons([done])
	row.add_child(test)
	row.move_child(test, 0)
	open()


## What they came to the counter about, and what you can do.
func _request_box(request: Dictionary, view: Dictionary) -> Control:
	var who := str(request["adventurer_id"])
	var kind := str(request["kind"])
	var box := PanelContainer.new()
	var style := UiKit.style(Color(1, 1, 1, 0.3), Color(UiKit.STAMP_RED, 0.5), 10)
	box.add_theme_stylebox_override("panel", style)
	var column := UiKit.vbox(5)
	box.add_child(column)
	column.add_child(_caption(str(REQUEST_HEADS.get(kind, "At the counter"))))
	column.add_child(UiKit.wrapped(UiKit.speech(str(request["text"])), UiKit.INK, 14))
	var can_stamp: bool = int(view["slots_left"]) > 0 and not view["campaign_over"]
	var actions := UiKit.hbox(6)
	actions.add_child(UiKit.spacer())
	match kind:
		"slip", "accepted":
			var title := str(request["quest_title"])
			if not request["on_board"]:
				column.add_child(UiKit.wrapped("“%s” is no longer on the board." % title, UiKit.INK_FAINT, 13))
			var send := UiKit.button("Send them on “%s”" % title, "Approve")
			send.disabled = not can_stamp or not request["on_board"]
			send.tooltip_text = "Opens the dispatch form with them ticked."
			var quest_id := str(request["quest_id"])
			send.pressed.connect(func() -> void: approve_requested.emit(who, quest_id))
			actions.add_child(_refuse_button(who, "Say no, and why"))
			actions.add_child(send)
		"work":
			var board: Array = view["board"]
			if board.is_empty():
				column.add_child(UiKit.wrapped("The board is empty.", UiKit.INK_FAINT, 13))
			var offers: VBoxContainer = column
			if board.size() > 3:
				var scroll := UiKit.scroll_list(2)
				scroll.custom_minimum_size = Vector2(0, 104)
				column.add_child(scroll)
				offers = scroll.get_child(0)
			for slip: Dictionary in board:
				var offer := UiKit.button("Offer “%s”, rated %s" % [slip["title"], slip["rating"]], "Offer_%s" % slip["id"])
				offer.alignment = HORIZONTAL_ALIGNMENT_LEFT
				offer.disabled = view["campaign_over"]
				var quest_id := str(slip["id"])
				offer.pressed.connect(func() -> void: offer_requested.emit(who, quest_id))
				offers.add_child(offer)
			actions.add_child(_refuse_button(who, "Nothing today, and why"))
		"talk":
			column.add_child(UiKit.wrapped("Talk to them, and hear them out.", UiKit.INK_FAINT, 13))
			actions.add_child(_refuse_button(who, "Not now"))
		"leaving":
			column.add_child(UiKit.wrapped("Talk to them, and you might change their mind. Once.", UiKit.INK_FAINT, 13))
			actions.add_child(_refuse_button(who, "Let them go"))
	column.add_child(actions)
	_answer = UiKit.wrapped("", UiKit.INK, 14)
	_answer.visible = false
	column.add_child(_answer)
	return box


func _refuse_button(who: String, text: String) -> Button:
	var refuse := UiKit.button(text, "RefuseRequest")
	refuse.disabled = _campaign_over
	refuse.pressed.connect(func() -> void: refuse_requested.emit(who))
	return refuse


## Shows what they said back to an offer, under their request.
func show_answer(text: String) -> void:
	if _answer != null:
		_answer.text = UiKit.speech(text) if not text.is_empty() else ""
		_answer.visible = not text.is_empty()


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


func _caption(text: String) -> Label:
	var out := UiKit.label(text, UiKit.INK_FAINT, UiKit.SMALL_SIZE)
	out.add_theme_font_override("font", UiKit.bold_font())
	return out


## Shows the chat. While it is open, Talk waits; once it has ended, Talk starts another.
func show_chat(view: Dictionary) -> void:
	if chat == null or view.is_empty():
		return
	chat.visible = true
	chat.show_conversation(view)
	_talk.text = "Talk again" if view["ended"] else "Talk"
	_talk.visible = view["ended"]
	_talk.disabled = _campaign_over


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
