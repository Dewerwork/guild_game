extends PanelContainer
## The tracking book: every party away, when it left, when it is expected
## back, and whether it is Away, Overdue, or Missing.

const UiKit := preload("res://ui/ui_kit.gd")

var _scroll: ScrollContainer
var _list: VBoxContainer


func _init() -> void:
	add_theme_stylebox_override("panel", UiKit.style(UiKit.PANEL, UiKit.PANEL_BORDER, 8))
	var column := UiKit.vbox(6)
	add_child(column)
	column.add_child(UiKit.heading("Tracking book"))
	column.add_child(_row(["Party", "Quest", "Left", "Expected", "Status"], UiKit.TEXT_FAINT, true))
	_scroll = UiKit.scroll_list(4)
	_list = _scroll.get_child(0)
	column.add_child(_scroll)


func show_view(view: Dictionary) -> void:
	UiKit.clear(_list)
	var parties: Array = view["tracking"]
	if parties.is_empty():
		_list.add_child(UiKit.wrapped("No parties are away.", UiKit.TEXT_FAINT))
	for party: Dictionary in parties:
		var status := str(party["status"])
		var cells := [
			", ".join(PackedStringArray(party["members"])),
			str(party["quest_title"]),
			"Day %d" % party["left_day"],
			"Day %d" % party["expected_return_day"],
			status,
		]
		var row := _row(cells, UiKit.TEXT, false)
		var status_color := UiKit.TEXT
		if status == "Overdue":
			status_color = UiKit.WARN
		elif status == "Missing":
			status_color = UiKit.DANGER
		(row.get_child(4) as Label).add_theme_color_override("font_color", status_color)
		_list.add_child(row)


## One line of the book: two wrapping text columns, then three narrow ones.
func _row(cells: Array, color: Color, header: bool) -> HBoxContainer:
	var row := UiKit.hbox(10)
	var widths := [0, 0, 56, 72, 70]
	var ratios := [1.3, 1.0, 0.0, 0.0, 0.0]
	for i: int in range(cells.size()):
		var cell := UiKit.label(str(cells[i]), color, UiKit.SMALL_SIZE if header else 0)
		if int(widths[i]) == 0:
			cell.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cell.size_flags_stretch_ratio = float(ratios[i])
		else:
			cell.custom_minimum_size = Vector2(float(widths[i]), 0)
		row.add_child(cell)
	return row
