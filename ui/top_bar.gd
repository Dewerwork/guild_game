extends PanelContainer
## Day and week, time slots left (one candle each), desk budget, purse, the
## week's quota, the visiting examiner's days while a visit is announced, and
## End Day. An Exam button shows while an exam in the guild is open today. It
## sits on the ceiling beam over the hall.

signal end_day_pressed
signal month_summary_pressed
signal armoury_pressed
signal infirmary_pressed
signal exam_pressed(run_id: int)

const UiKit := preload("res://ui/ui_kit.gd")
const UiArt := preload("res://ui/art/ui_art.gd")

var _day: Label
var _slot_pips: HBoxContainer
var _slots: Label
var _budget: Label
var _purse: Label
var _quota: Label
var _message: Label
var _end_day: Button
var _month_summary: Button
var _armoury: Button
var _infirmary: Button
var _examiner: Label
var _exam: Button
var _open_run: int = 0


func _init() -> void:
	var bare := StyleBoxEmpty.new()
	bare.content_margin_left = 14
	bare.content_margin_right = 10
	bare.content_margin_top = 3
	bare.content_margin_bottom = 3
	add_theme_stylebox_override("panel", bare)
	custom_minimum_size = Vector2(0, 40)
	var row := UiKit.hbox(9)
	add_child(row)

	_day = UiKit.heading("", UiKit.TEXT)
	_day.add_theme_font_size_override("font_size", 17)
	row.add_child(_item("calendar", _day))

	var slot_box := UiKit.hbox(8)
	slot_box.tooltip_text = "Time slots left today. Each stamp uses one."
	slot_box.mouse_filter = Control.MOUSE_FILTER_STOP
	_slot_pips = UiKit.hbox(1)
	_slot_pips.alignment = BoxContainer.ALIGNMENT_CENTER
	_slot_pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot_box.add_child(_slot_pips)
	_slots = _text("")
	slot_box.add_child(_slots)
	row.add_child(slot_box)

	_budget = _text("")
	row.add_child(_item("chest", _budget))
	_purse = _text("")
	row.add_child(_item("purse", _purse))
	_quota = _text("")
	row.add_child(_item("quota", _quota))

	# Two short lines, so the bar keeps room for its buttons.
	_examiner = _text("", UiKit.TEXT_FAINT)
	_examiner.add_theme_font_size_override("font_size", UiKit.SMALL_SIZE)
	_examiner.add_theme_constant_override("line_spacing", -3)
	_examiner.name = "Examiner"
	_examiner.mouse_filter = Control.MOUSE_FILTER_STOP
	_examiner.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_examiner)

	_message = _text("", UiKit.WARN)
	_message.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_message.clip_text = true
	row.add_child(_message)

	_exam = UiKit.button("Exam", "OpenExam")
	_exam.theme_type_variation = "BrassButton"
	_exam.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_exam.tooltip_text = "Go back to an exam in the guild that is still open today."
	_exam.visible = false
	_exam.pressed.connect(func() -> void: exam_pressed.emit(_open_run))
	row.add_child(_exam)

	_armoury = UiKit.button("Armoury", "Armoury")
	_armoury.theme_type_variation = "BrassButton"
	_armoury.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_armoury.tooltip_text = "What the guild owns: gear to lend, consumables, and loot to sell."
	_armoury.pressed.connect(func() -> void: armoury_pressed.emit())
	row.add_child(_armoury)

	_infirmary = UiKit.button("Infirmary", "Infirmary")
	_infirmary.theme_type_variation = "BrassButton"
	_infirmary.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_infirmary.tooltip_text = "Sister Thole's four beds: assessments, treatments, and who she is keeping back."
	_infirmary.pressed.connect(func() -> void: infirmary_pressed.emit())
	row.add_child(_infirmary)

	_month_summary = UiKit.button("Month summary", "MonthSummary")
	_month_summary.theme_type_variation = "BrassButton"
	_month_summary.visible = false
	_month_summary.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_month_summary.pressed.connect(func() -> void: month_summary_pressed.emit())
	row.add_child(_month_summary)

	_end_day = UiKit.button("End Day", "EndDay")
	_end_day.theme_type_variation = "BrassButton"
	_end_day.icon = UiArt.icon("moon")
	_end_day.custom_minimum_size = Vector2(0, 30)
	_end_day.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_end_day.tooltip_text = "Close the desk for the night. Tomorrow brings new slips."
	_end_day.pressed.connect(func() -> void: end_day_pressed.emit())
	row.add_child(_end_day)


func _text(text: String, color: Color = UiKit.TEXT) -> Label:
	var out := UiKit.label(text, color)
	out.add_theme_font_override("font", UiKit.bold_font())
	out.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	out.add_theme_constant_override("shadow_offset_y", 1)
	return out


func _item(icon_name: String, text: Label) -> Control:
	var box := UiKit.hbox(5)
	var icon := UiKit.picture(UiArt.icon(icon_name))
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.add_child(icon)
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.add_child(text)
	return box


func show_view(view: Dictionary) -> void:
	_day.text = "Month %d  ·  Day %d of %d  ·  Week %d" % [
		view["month"], view["day_of_month"], view["days_in_month"], view["week_of_month"]]
	var left := int(view["slots_left"])
	var total := int(view["slots_per_day"])
	_slots.text = "%d/%d" % [left, total]
	UiKit.clear(_slot_pips)
	for i: int in range(total):
		var candle := UiKit.picture(UiArt.candle(i < left))
		_slot_pips.add_child(candle)
	_budget.text = "Desk %d c" % view["desk_budget"]
	_budget.get_parent().tooltip_text = "Desk budget: guild fees come in here; exams and back pay go out."
	_purse.text = "Purse %d c" % view["purse"]
	_purse.get_parent().tooltip_text = "Your own purse: your commission on completed quests."
	_quota.text = "%d of %d this week" % [view["completed_this_week"], view["quota"]]
	_quota.get_parent().tooltip_text = "Quests completed this week, against the quota."
	var examiner: Dictionary = view["examiner"]
	_examiner.visible = examiner["announced"]
	if examiner["announced"]:
		_examiner.text = "Examiner:\ndays %d to %d" % [examiner["start_day_of_month"], examiner["end_day_of_month"]]
		var visit_month := (int(examiner["start_day"]) - 1) / int(view["days_in_month"]) + 1
		if visit_month != int(view["month"]):
			_examiner.text = "Examiner, month %d:\ndays %d to %d" % [visit_month, examiner["start_day_of_month"],
				examiner["end_day_of_month"]]
		_examiner.tooltip_text = "%s visits on days %d to %d. %s" % [examiner["name"], examiner["start_day"],
			examiner["end_day"], "Nominations close on day %d." % examiner["close_day"] if examiner["open"] else "Nominations are closed."]
	var open_runs: Array = view["open_runs"]
	_open_run = int(open_runs[0]["id"]) if not open_runs.is_empty() else 0
	_exam.visible = _open_run > 0 and not view["campaign_over"]
	_end_day.disabled = view["campaign_over"]
	# Once the campaign is over, the summary takes End Day's place.
	_end_day.visible = not view["campaign_over"]
	_month_summary.visible = view["campaign_over"]
	if view["campaign_over"]:
		_message.text = "The campaign is over."


## Shows a short message, such as why an action was refused. "" clears it.
func show_message(text: String) -> void:
	_message.text = text
