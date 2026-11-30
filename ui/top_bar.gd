extends PanelContainer
## Day and week, time slots left, desk budget, purse, the week's quota, and End Day.

signal end_day_pressed
signal month_summary_pressed

const UiKit := preload("res://ui/ui_kit.gd")

var _day: Label
var _slot_pips: HBoxContainer
var _slots: Label
var _budget: Label
var _purse: Label
var _quota: Label
var _message: Label
var _end_day: Button
var _month_summary: Button


func _init() -> void:
	add_theme_stylebox_override("panel", UiKit.style(UiKit.PANEL, UiKit.PANEL_BORDER, 8))
	var row := UiKit.hbox(22)
	add_child(row)

	_day = UiKit.label("", UiKit.TEXT, UiKit.HEADING_SIZE)
	row.add_child(_day)

	var slot_box := UiKit.hbox(6)
	_slots = UiKit.label("")
	slot_box.add_child(_slots)
	_slot_pips = UiKit.hbox(3)
	_slot_pips.alignment = BoxContainer.ALIGNMENT_CENTER
	slot_box.add_child(_slot_pips)
	row.add_child(slot_box)

	_budget = UiKit.label("")
	row.add_child(_budget)
	_purse = UiKit.label("")
	row.add_child(_purse)
	_quota = UiKit.label("")
	row.add_child(_quota)

	_message = UiKit.label("", UiKit.WARN)
	_message.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_message.clip_text = true
	row.add_child(_message)

	_month_summary = UiKit.button("Month summary", "MonthSummary")
	_month_summary.visible = false
	_month_summary.pressed.connect(func() -> void: month_summary_pressed.emit())
	row.add_child(_month_summary)

	_end_day = UiKit.button("End Day", "EndDay")
	_end_day.custom_minimum_size = Vector2(110, 0)
	_end_day.pressed.connect(func() -> void: end_day_pressed.emit())
	row.add_child(_end_day)


func show_view(view: Dictionary) -> void:
	_day.text = "Day %d of %d  ·  Week %d" % [view["day"], view["days_in_month"], view["week"]]
	var left := int(view["slots_left"])
	var total := int(view["slots_per_day"])
	_slots.text = "Time slots %d/%d" % [left, total]
	UiKit.clear(_slot_pips)
	for i: int in range(total):
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(9, 16)
		pip.color = UiKit.TEXT if i < left else UiKit.PANEL_BORDER
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_slot_pips.add_child(pip)
	_budget.text = "Desk budget %d c" % view["desk_budget"]
	_purse.text = "Purse %d c" % view["purse"]
	_quota.text = "This week %d of %d quests" % [view["completed_this_week"], view["quota"]]
	_end_day.disabled = view["month_over"]
	_month_summary.visible = view["month_over"]
	if view["month_over"]:
		_message.text = "The month is over."


## Shows a short message, such as why an action was refused. "" clears it.
func show_message(text: String) -> void:
	_message.text = text
