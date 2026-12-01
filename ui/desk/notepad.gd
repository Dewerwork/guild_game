extends Control
## The clerk's notepad (CTR-3, CTR-5): the clerk's side of every conversation
## at the counter, lying on the left of the desk while someone is there.
##
## Page one holds what the clerk can say: topics under their headings,
## "Others...", the Warm, Businesslike and Pressing tabs for how to ask, and
## the numbered choices, which keys 1 to 9 pick. Page two is the whole
## transcript, scrolling. What the other person says shows in speech bubbles
## in the hall; the notepad is the clerk's record of it.
##
## Clicking one of their lines, on page two or in a bubble, recalls what the
## clerk knows about it, on a small paper beside the notepad. The note can
## show with the pad put away, for talk overheard at a table.
##
## The logic is the conversation view's; the notepad lays it out in two
## pages. Rooms use it unchanged (CTR-11, CTR-12).

signal choice_pressed(choice_id: String)
signal approach_changed(approach: String)
signal recall_requested(line_index: int)

const UiKit := preload("res://ui/ui_kit.gd")
const ConversationView := preload("res://ui/conversation_view.gd")
const HallScene := preload("res://ui/hall_scene.gd")

## Where the notepad lies on the desk.
## It stops short of the front strip, where the stamp rack lies.
const RECT := Rect2(16, HallScene.HEIGHT + 8, 360, 720 - 84 - HallScene.HEIGHT - 8)
const PAGE_HEIGHT := 250.0

var conversation: ConversationView
## The conversation on the pad, by its key.
var key: String = ""
## How the clerk raises topics: "warm", "businesslike" or "pressing". It
## stays chosen between conversations.
var approach: String = "warm":
	set(value):
		approach = value
		if conversation != null:
			conversation.approach = value

var pad: PanelContainer
var _title: Label
var _page_one: Button
var _page_two: Button


func _init() -> void:
	name = "Notepad"
	position = RECT.position
	size = RECT.size
	custom_minimum_size = RECT.size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad = PanelContainer.new()
	pad.name = "Pad"
	pad.size = RECT.size
	pad.custom_minimum_size = RECT.size
	pad.mouse_filter = Control.MOUSE_FILTER_STOP
	pad.visible = false
	var paper := UiKit.paper_style(0, Color(0.965, 0.945, 0.878))
	paper.content_margin_left = 12
	paper.content_margin_right = 12
	paper.content_margin_top = 16
	paper.content_margin_bottom = 10
	paper.set_border_width_all(1)
	paper.border_width_top = 8
	paper.border_color = Color(0.36, 0.22, 0.14)
	paper.shadow_color = Color(0, 0, 0, 0.35)
	paper.shadow_size = 6
	paper.shadow_offset = Vector2(2, 3)
	pad.add_theme_stylebox_override("panel", paper)
	add_child(pad)

	var column := UiKit.vbox(6)
	pad.add_child(column)
	var top := UiKit.hbox(6)
	column.add_child(top)
	_title = UiKit.label("", UiKit.INK, 14)
	_title.name = "NotepadTitle"
	_title.add_theme_font_override("font", UiKit.bold_font())
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.clip_text = false
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top.add_child(_title)
	_page_one = _tab("Say", "PageOne", 1)
	top.add_child(_page_one)
	_page_two = _tab("Said", "PageTwo", 2)
	top.add_child(_page_two)

	conversation = ConversationView.new(PAGE_HEIGHT, PAGE_HEIGHT, true)
	conversation.name = "Conversation"
	conversation.size_flags_vertical = Control.SIZE_EXPAND_FILL
	conversation.choice_pressed.connect(func(choice_id: String) -> void: choice_pressed.emit(choice_id))
	conversation.approach_changed.connect(func(chosen: String) -> void:
		approach = chosen
		approach_changed.emit(chosen))
	conversation.recall_requested.connect(func(line_index: int) -> void: recall_requested.emit(line_index))
	column.add_child(conversation)

	# The recall note lies beside the pad, on the desk.
	var note := conversation.recall_note
	note.position = Vector2(RECT.size.x + 8, 20)
	note.custom_minimum_size = Vector2(300, 0)
	add_child(note)
	_set_page(1)


## Opens the pad for a conversation: `title` names who is at the counter.
func open_for(title: String, view: Dictionary) -> void:
	_title.text = title
	key = str(view.get("key", ""))
	conversation.approach = approach
	pad.visible = true
	_set_page(1)
	show_conversation(view)


## Shows the conversation as it now stands.
func show_conversation(view: Dictionary) -> void:
	key = str(view.get("key", key))
	conversation.show_conversation(view)
	_set_page(conversation.page())


func show_recall(entries: Array) -> void:
	conversation.show_recall(entries)
	_place_note.call_deferred()


func is_recall_open() -> bool:
	return conversation.is_recall_open()


func close() -> void:
	pad.visible = false
	conversation.close_recall()
	key = ""


func is_open() -> bool:
	return pad.visible


## Shows page one (what to say) or page two (everything said).
func show_page(page: int) -> void:
	_set_page(page)


func _set_page(page: int) -> void:
	conversation.show_page(page)
	UiKit.rank_box(_page_one, page == 1)
	UiKit.rank_box(_page_two, page == 2)


func _tab(text: String, node_name: String, page: int) -> Button:
	var tab := UiKit.button(text, node_name)
	tab.focus_mode = Control.FOCUS_NONE
	tab.tooltip_text = "What you can say" if page == 1 else "Everything said so far"
	tab.pressed.connect(func() -> void: _set_page(page))
	return tab


## The note sits beside the pad, wholly on the desk: it rises if it is tall.
func _place_note() -> void:
	var note := conversation.recall_note
	note.reset_size()
	var tall := note.get_combined_minimum_size().y
	note.position.y = clampf(20.0, -RECT.position.y + 16.0, 720.0 - 16.0 - RECT.position.y - tall)
