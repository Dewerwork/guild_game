extends PanelContainer
## The tracking book: every party away, when it left, when it is expected
## back, and whether it is Away, Overdue, or Missing. An overdue party can be
## marked missing, and a missing party marked dead.

signal mark_missing_requested(party_id: int)
signal mark_dead_requested(party_id: int)

const UiKit := preload("res://ui/ui_kit.gd")

const WIDTHS := [0, 0, 52, 68, 64, 116]
const RATIOS := [1.3, 1.0, 0.0, 0.0, 0.0, 0.0]

var _scroll: ScrollContainer
var _list: VBoxContainer
## Party id -> its row, for stamping.
var _rows: Dictionary = {}


func _init() -> void:
	add_theme_stylebox_override("panel", UiKit.style(UiKit.PANEL, UiKit.PANEL_BORDER, 8))
	var column := UiKit.vbox(6)
	add_child(column)
	column.add_child(UiKit.heading("Tracking book"))
	var header := _row()
	for text: String in ["Party", "Quest", "Left", "Expected", "Status", ""]:
		header.add_child(UiKit.label(text, UiKit.TEXT_FAINT, UiKit.SMALL_SIZE))
	_size_cells(header)
	column.add_child(header)
	_scroll = UiKit.scroll_list(4)
	_list = _scroll.get_child(0)
	column.add_child(_scroll)


func show_view(view: Dictionary) -> void:
	UiKit.clear(_list)
	_rows.clear()
	var can_stamp: bool = int(view["slots_left"]) > 0 and not view["month_over"]
	var parties: Array = view["tracking"]
	if parties.is_empty():
		_list.add_child(UiKit.wrapped("No parties are away.", UiKit.TEXT_FAINT))
	for party: Dictionary in parties:
		var party_id := int(party["id"])
		var status := str(party["status"])
		var row := _row()
		row.add_child(UiKit.label(", ".join(PackedStringArray(party["members"]))))
		row.add_child(UiKit.label(str(party["quest_title"])))
		row.add_child(UiKit.label("Day %d" % party["left_day"]))
		row.add_child(UiKit.label("Day %d" % party["expected_return_day"]))
		var status_color := UiKit.TEXT
		if status == "Overdue":
			status_color = UiKit.WARN
		elif status == "Missing":
			status_color = UiKit.DANGER
		row.add_child(UiKit.label(status, status_color))

		if status == "Overdue":
			var missing := UiKit.button("Mark missing", "Missing_%d" % party_id)
			missing.disabled = not can_stamp
			missing.pressed.connect(func() -> void: mark_missing_requested.emit(party_id))
			row.add_child(missing)
		elif status == "Missing":
			var dead := UiKit.button("Mark dead", "Dead_%d" % party_id)
			dead.disabled = not can_stamp
			dead.pressed.connect(func() -> void: mark_dead_requested.emit(party_id))
			row.add_child(dead)
		else:
			row.add_child(Control.new())
		_size_cells(row)
		_rows[party_id] = row
		_list.add_child(row)


## A party's row, for stamping, or null if it is not shown.
func row_for(party_id: int) -> Control:
	return _rows.get(party_id)


func _row() -> HBoxContainer:
	var row := UiKit.hbox(10)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	return row


## Two wrapping text columns that share the spare width, then narrow fixed ones.
func _size_cells(row: HBoxContainer) -> void:
	for i: int in range(row.get_child_count()):
		var cell := row.get_child(i) as Control
		if int(WIDTHS[i]) == 0:
			var text_cell := cell as Label
			text_cell.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			text_cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			text_cell.size_flags_stretch_ratio = float(RATIOS[i])
		else:
			cell.custom_minimum_size = Vector2(float(WIDTHS[i]), 0)
			cell.size_flags_vertical = Control.SIZE_SHRINK_CENTER
