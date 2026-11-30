extends PanelContainer
## The tracking book: every party away, when it left, when it is expected
## back, and whether it is Away, Overdue, or Missing. An overdue party can be
## marked missing, and a missing party marked dead.
##
## Each party gets a ruled entry of two lines: who went and their status, then
## the quest, the day they left, and the day they are expected.

signal mark_missing_requested(party_id: int)
signal mark_dead_requested(party_id: int)

const UiKit := preload("res://ui/ui_kit.gd")
const UiArt := preload("res://ui/art/ui_art.gd")

var _scroll: ScrollContainer
var _list: VBoxContainer
## Party id -> its entry, for stamping.
var _rows: Dictionary = {}


func _init() -> void:
	add_theme_stylebox_override("panel", UiArt.nine_patch(UiArt.ledger(), 8, Vector4(24, 14, 24, 18)))
	var column := UiKit.vbox(4)
	add_child(column)
	var title := UiKit.heading("Tracking book")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var double_rule := UiKit.rule()
	double_rule.color = Color(UiKit.STAMP_RED, 0.55)
	double_rule.custom_minimum_size = Vector2(0, 2)
	column.add_child(double_rule)
	_scroll = UiKit.scroll_list(0)
	_list = _scroll.get_child(0)
	column.add_child(_scroll)


func show_view(view: Dictionary) -> void:
	UiKit.clear(_list)
	_rows.clear()
	var can_stamp: bool = int(view["slots_left"]) > 0 and not view["campaign_over"]
	var parties: Array = view["tracking"]
	if parties.is_empty():
		var none := UiKit.wrapped("No parties are away.", UiKit.INK_FAINT)
		none.custom_minimum_size = Vector2(0, 30)
		_list.add_child(none)
	for party: Dictionary in parties:
		var entry := _entry(party, can_stamp)
		_rows[int(party["id"])] = entry
		_list.add_child(entry)


## A party's entry, for stamping, or null if it is not shown.
func row_for(party_id: int) -> Control:
	return _rows.get(party_id)


func _entry(party: Dictionary, can_stamp: bool) -> Control:
	var party_id := int(party["id"])
	var status := str(party["status"])
	var entry := PanelContainer.new()
	var ruled := StyleBoxFlat.new()
	ruled.bg_color = Color(0, 0, 0, 0)
	ruled.border_color = UiKit.RULE
	ruled.border_width_bottom = 1
	ruled.content_margin_top = 6
	ruled.content_margin_bottom = 6
	entry.add_theme_stylebox_override("panel", ruled)
	var lines := UiKit.vbox(1)
	entry.add_child(lines)

	var top := UiKit.hbox(10)
	lines.add_child(top)
	top.add_child(UiKit.title(", ".join(PackedStringArray(party["members"])), UiKit.INK, 15))
	var status_color := UiKit.INK_FAINT
	if status == "Overdue":
		status_color = UiKit.INK_WARN
	elif status == "Missing":
		status_color = UiKit.INK_DANGER
	var status_label := UiKit.label(status, status_color)
	status_label.add_theme_font_override("font", UiKit.HEADING_FONT)
	status_label.add_theme_font_size_override("font_size", 18)
	status_label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top.add_child(status_label)

	var bottom := UiKit.hbox(10)
	lines.add_child(bottom)
	bottom.add_child(UiKit.wrapped("“%s”  ·  left day %d  ·  expected day %d" % [
		party["quest_title"], party["left_day"], party["expected_return_day"]], UiKit.INK_FAINT, 14))
	if status == "Overdue":
		var missing := UiKit.stamp_button("Mark missing", "Missing_%d" % party_id)
		missing.disabled = not can_stamp
		missing.size_flags_vertical = Control.SIZE_SHRINK_END
		missing.pressed.connect(func() -> void: mark_missing_requested.emit(party_id))
		bottom.add_child(missing)
	elif status == "Missing":
		var dead := UiKit.stamp_button("Mark dead", "Dead_%d" % party_id)
		dead.disabled = not can_stamp
		dead.size_flags_vertical = Control.SIZE_SHRINK_END
		dead.pressed.connect(func() -> void: mark_dead_requested.emit(party_id))
		bottom.add_child(dead)
	return entry
