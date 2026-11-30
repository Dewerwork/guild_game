extends PanelContainer
## A plain list of what happened today.

const UiKit := preload("res://ui/ui_kit.gd")

var _heading: Label
var _scroll: ScrollContainer
var _list: VBoxContainer


func _init() -> void:
	add_theme_stylebox_override("panel", UiKit.style(UiKit.PANEL, UiKit.PANEL_BORDER, 8))
	var column := UiKit.vbox(6)
	add_child(column)
	_heading = UiKit.heading("Day log")
	column.add_child(_heading)
	_scroll = UiKit.scroll_list(3)
	_list = _scroll.get_child(0)
	column.add_child(_scroll)


func show_view(view: Dictionary) -> void:
	_heading.text = "Day log  ·  Day %d" % view["day"]
	UiKit.clear(_list)
	var lines: Array = view["log"]
	if lines.is_empty():
		_list.add_child(UiKit.wrapped("Nothing yet today.", UiKit.TEXT_FAINT))
	for line: Variant in lines:
		_list.add_child(UiKit.wrapped(str(line), UiKit.TEXT))
	_scroll_to_end.call_deferred()


func _scroll_to_end() -> void:
	_scroll.scroll_vertical = int(_scroll.get_v_scroll_bar().max_value)
