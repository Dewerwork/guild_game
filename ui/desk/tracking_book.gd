extends "res://ui/modal.gd"
## The tracking book, opened from the desk (DSK-2): every party away, when it
## left, when it is expected back, and whether it is Away, Overdue, or
## Missing. An overdue party can be marked missing, and a missing party marked
## dead; both are stamped, in red, inside the open book. Anyone can be sent
## after a party for news or to bring them home; what they find is written in.
##
## Each party gets a ruled entry: who went and their status, then the quest,
## the day they left, and the day they are expected, then any news. Anyone
## sitting an exam with the visiting examiner is entered too, at the quarry,
## with the day they are back.

signal mark_missing_requested(party_id: int)
signal mark_dead_requested(party_id: int)
signal search_requested(party_id: int)

## Party id -> its entry, for stamping.
var _rows: Dictionary = {}
var campaign_over: bool = false


func _init() -> void:
	super(760.0)


## Opens the book on the parties away now.
func open_book(view: Dictionary) -> void:
	show_view(view)
	open()


## Writes the book from the view: on opening, and again while it is open.
func show_view(view: Dictionary) -> void:
	clear_sheet()
	_rows.clear()
	var title := add_heading("Tracking book")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var can_stamp: bool = int(view["slots_left"]) > 0 and not view["campaign_over"]
	var parties: Array = view["tracking"]
	var away: Array = view["examiner"]["away"]
	if parties.is_empty() and away.is_empty():
		body.add_child(UiKit.wrapped("No parties are away.", UiKit.INK_FAINT))
	campaign_over = view["campaign_over"]
	for party: Dictionary in parties:
		var entry := _entry(party, can_stamp)
		_rows[int(party["id"])] = entry
		body.add_child(entry)
	for candidate: Dictionary in away:
		body.add_child(_quarry_entry(candidate))
	var done := UiKit.button("Close", "CloseTrackingBook")
	done.custom_minimum_size = Vector2(100, 0)
	done.pressed.connect(close)
	add_buttons([done])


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
	var what := "“%s”" % party["quest_title"]
	match str(party.get("kind", "quest")):
		"news":
			what = "News run after the party on “%s”" % party["quest_title"]
		"rescue":
			what = "Rescue for the party on “%s”" % party["quest_title"]
	bottom.add_child(UiKit.wrapped("%s  ·  left day %d  ·  expected day %d" % [
		what, party["left_day"], party["expected_return_day"]], UiKit.INK_FAINT, 14))
	if status == "Overdue" and not party.get("can_mark_dead", false):
		var missing := UiKit.stamp_button("Mark missing", "Missing_%d" % party_id)
		missing.disabled = not can_stamp
		missing.size_flags_vertical = Control.SIZE_SHRINK_END
		missing.pressed.connect(func() -> void: mark_missing_requested.emit(party_id))
		bottom.add_child(missing)
	elif party.get("can_mark_dead", status == "Missing"):
		var dead := UiKit.stamp_button("Mark dead", "Dead_%d" % party_id)
		dead.disabled = not can_stamp
		dead.size_flags_vertical = Control.SIZE_SHRINK_END
		dead.pressed.connect(func() -> void: mark_dead_requested.emit(party_id))
		bottom.add_child(dead)

	var news := str(party.get("news", ""))
	var searching: bool = party.get("searching", false)
	var note := news
	if searching:
		note = "Someone has gone after them." if news.is_empty() else "%s Someone has gone after them." % news
	if not note.is_empty():
		lines.add_child(UiKit.wrapped(note, UiKit.INK_WARN, 13))
	if str(party.get("kind", "quest")) == "quest" and not searching and not campaign_over:
		top.add_child(UiKit.spacer())
		var after := UiKit.button("Send after them", "Search_%d" % party_id)
		after.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		after.add_theme_font_size_override("font_size", 13)
		after.tooltip_text = "Send a runner for news, or a rescue to bring them home. The order is stamped."
		after.pressed.connect(func() -> void: search_requested.emit(party_id))
		top.add_child(after)
	return entry


## Someone away with the examiner: their name, "At the quarry", the exam, and
## when they are back.
func _quarry_entry(candidate: Dictionary) -> Control:
	var entry := PanelContainer.new()
	entry.name = "Quarry_%s" % candidate["id"]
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
	top.add_child(UiKit.title(str(candidate["name"]), UiKit.INK, 15))
	var status := UiKit.label("At the quarry", UiKit.INK_FAINT)
	status.add_theme_font_override("font", UiKit.HEADING_FONT)
	status.add_theme_font_size_override("font_size", 18)
	top.add_child(status)
	lines.add_child(UiKit.wrapped("%s, the %s exam  ·  back day %d" % [candidate["exam"], candidate["rank"],
		candidate["return_day"]], UiKit.INK_FAINT, 14))
	return entry
