extends PanelContainer
## A notepad listing what happened today.

const UiKit := preload("res://ui/ui_kit.gd")
const UiArt := preload("res://ui/art/ui_art.gd")

var _heading: Label
var _scroll: ScrollContainer
var _list: VBoxContainer


func _init() -> void:
	add_theme_stylebox_override("panel", UiArt.nine_patch(UiArt.notepad(), 7, Vector4(14, 26, 12, 12), true))
	var column := UiKit.vbox(4)
	add_child(column)
	_heading = UiKit.heading("Day log")
	column.add_child(_heading)
	_scroll = UiKit.paper_scroll(0)
	_list = _scroll.get_child(0)
	column.add_child(_scroll)


func show_view(view: Dictionary) -> void:
	_heading.text = "Day %d" % view["day"]
	UiKit.clear(_list)
	var lines: Array = view["log"]
	if lines.is_empty():
		_list.add_child(_line("Nothing yet today.", UiKit.INK_FAINT))
	for line: Variant in lines:
		_list.add_child(_line(str(line), UiKit.INK))
	_scroll_to_end.call_deferred()


func _line(text: String, color: Color) -> Control:
	var holder := PanelContainer.new()
	var ruled := StyleBoxFlat.new()
	ruled.bg_color = Color(0, 0, 0, 0)
	ruled.border_color = Color(0.53, 0.65, 0.78, 0.45)
	ruled.border_width_bottom = 1
	ruled.content_margin_top = 3
	ruled.content_margin_bottom = 3
	holder.add_theme_stylebox_override("panel", ruled)
	holder.add_child(UiKit.wrapped(text, color, 14))
	return holder


func _scroll_to_end() -> void:
	_scroll.scroll_vertical = int(_scroll.get_v_scroll_bar().max_value)
