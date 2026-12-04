extends PanelContainer
## The F3 debug overlay: true ranks, fit scores, rolls, and fates, for tuning.
## The only place a hidden value ever reaches the screen.

const UiKit := preload("res://ui/ui_kit.gd")
const DebugText := preload("res://ui/debug_text.gd")

var _text: Label


func _init() -> void:
	visible = false
	var backing := UiKit.style(Color(0.05, 0.05, 0.08, 0.93), UiKit.WARN, 10)
	add_theme_stylebox_override("panel", backing)
	anchor_left = 0.5
	anchor_right = 1.0
	anchor_top = 0.0
	anchor_bottom = 1.0
	offset_left = 0
	offset_right = -8
	offset_top = 70
	offset_bottom = -8
	# The debug overlay is a tool, not a paper: it may scroll.
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_text = UiKit.wrapped("", UiKit.WARN, UiKit.SMALL_SIZE)
	_text.name = "DebugText"
	scroll.add_child(_text)


## focus_id: the person whose file is open, whose memories and chosen
## lines are shown first, or "".
func show_debug(debug: Dictionary, focus_id: String = "") -> void:
	_text.text = DebugText.overlay_text(debug, focus_id)
