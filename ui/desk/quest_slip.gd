extends RefCounted
## A posted quest's slip (L4; BRD-5, BRD-7): the title, its tags, the fee and
## when it is due, the player's rating stamped in red in its corner, and what
## a debrief has shown about it. The whole slip, with what the client said,
## is its hover text. The board view pins it to the cork; the desk lays it in
## the slip tray; a hand holds it.

const UiKit := preload("res://ui/ui_kit.gd")

const SIZE := Vector2(210, 128)


## The slip as paper, SIZE big. `grey` draws a lapsed slip (BRD-11).
static func make(slip: Dictionary, today: int, grey: bool = false) -> PanelContainer:
	var note := PanelContainer.new()
	note.name = "Slip_%s" % slip["id"]
	var paper := UiKit.paper_style(0, Color(0.78, 0.76, 0.72) if grey else UiKit.PAPER)
	paper.content_margin_left = 8
	paper.content_margin_right = 6
	paper.content_margin_top = 9
	paper.content_margin_bottom = 5
	paper.shadow_color = Color(0, 0, 0, 0.35)
	paper.shadow_size = 3
	paper.shadow_offset = Vector2(1, 2)
	note.add_theme_stylebox_override("panel", paper)
	note.custom_minimum_size = SIZE
	note.size = SIZE
	note.tooltip_text = tooltip(slip, today)
	var column := UiKit.vbox(0)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note.add_child(column)
	var ink := UiKit.INK_FAINT if grey else UiKit.INK
	var title := UiKit.wrapped(str(slip["title"]), ink, 14)
	title.add_theme_font_override("font", UiKit.bold_font())
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(title)
	var tags := UiKit.wrapped(", ".join(PackedStringArray(slip["visible_tags"])), UiKit.INK_FAINT, 12)
	tags.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(tags)
	var fee := UiKit.wrapped("%d copper  ·  %s" % [slip["reward"], due_short(slip, today)], UiKit.INK_FAINT, 12)
	fee.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(fee)
	var filler := Control.new()
	filler.size_flags_vertical = Control.SIZE_EXPAND_FILL
	filler.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(filler)
	var bottom := UiKit.hbox(6)
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(bottom)
	bottom.add_child(rating_stamp(str(slip["rating"])))
	# What a debrief has shown about the quest, in short.
	var hazards: Array = slip.get("hidden_hazards", [])
	if slip.has("true_rank") or not hazards.is_empty():
		var known := "Really %s" % slip["true_rank"] if slip.has("true_rank") else "Hazard"
		if slip.has("true_rank") and not hazards.is_empty():
			known += ", + hazard"
		var known_label := UiKit.wrapped(known, UiKit.INK_WARN, 12)
		known_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		known_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bottom.add_child(known_label)
	if grey:
		var lapsed := UiKit.label("Lapsed", UiKit.INK_FAINT, 12)
		lapsed.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bottom.add_child(lapsed)
	return note


## The whole slip, as its hover text says it.
static func tooltip(slip: Dictionary, today: int) -> String:
	var tip := PackedStringArray([str(slip["title"]), "Your rating: %s" % slip["rating"]])
	tip.append_array(PackedStringArray(UiKit.slip_facts(slip, today)))
	tip.append_array(PackedStringArray(UiKit.note_lines(slip["notes"])))
	var truth := UiKit.known_truth(slip)
	if not truth.is_empty():
		tip.append(truth)
	if int(slip["attempts"]) > 0:
		tip.append("Sent out %d time%s before." % [slip["attempts"], "" if int(slip["attempts"]) == 1 else "s"])
	return "\n".join(tip)


## The rating the player gave, as a small stamp in red ink.
static func rating_stamp(rating: String) -> Control:
	var box := PanelContainer.new()
	box.name = "RatingStamp"
	var ring := StyleBoxFlat.new()
	ring.bg_color = Color(0, 0, 0, 0)
	ring.border_color = UiKit.STAMP_RED
	ring.set_border_width_all(2)
	ring.set_corner_radius_all(3)
	ring.content_margin_left = 5
	ring.content_margin_right = 5
	ring.content_margin_top = -2
	ring.content_margin_bottom = 0
	box.add_theme_stylebox_override("panel", ring)
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var letter := UiKit.heading(rating, UiKit.STAMP_RED)
	letter.add_theme_font_size_override("font_size", UiKit.fs(17))
	letter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(letter)
	return box


static func due_short(slip: Dictionary, today: int) -> String:
	if slip["deadline_day"] == null:
		return "no deadline"
	var left := int(slip["deadline_day"]) - today
	if left <= 0:
		return "due today"
	return "due day %d (%d left)" % [slip["deadline_day"], left]
