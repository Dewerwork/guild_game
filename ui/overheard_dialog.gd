extends "res://ui/modal.gd"
## Something overheard in the hall: a short exchange between two people,
## shown as a transcript with recall on each line, like a chat. Reading it is
## free. Reads only conversation_view() and recall().

signal recall_requested(key: String, line_index: int)

const ConversationView := preload("res://ui/conversation_view.gd")

var chat: ConversationView
var key: String = ""


func _init() -> void:
	super(560.0)


func show_exchange(view: Dictionary) -> void:
	clear_sheet()
	key = str(view.get("key", ""))
	add_heading(str(view.get("heading", "Overheard")))
	# The exchange is the sheet's middle; its own transcript does the scrolling.
	var parts := add_columns([{"scroll": false}], false)
	chat = ConversationView.new(300.0)
	chat.name = "OverheardChat"
	chat.fade_seconds = 0.0
	chat.recall_requested.connect(func(line_index: int) -> void: recall_requested.emit(key, line_index))
	parts[0].add_child(chat)
	chat.show_conversation(view)
	var close_button := UiKit.button("Close", "CloseOverheard")
	close_button.pressed.connect(close)
	add_buttons([close_button])
	open()
