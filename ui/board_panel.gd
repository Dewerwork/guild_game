extends VBoxContainer
## The quest board: a note pinned to the cork for each posted quest, with the
## player's own rating stamped in its corner. Hover over a note for the whole
## slip; Dispatch opens the dispatch form.

signal dispatch_requested(quest_id: String)

const UiKit := preload("res://ui/ui_kit.gd")
const UiArt := preload("res://ui/art/ui_art.gd")

const COLUMNS := 2
## Height of the plaque the heading sits on, and the gap down to the cork.
const PLAQUE_HEIGHT := 30
const CORK_GAP := 6

var _heading: Label
var _scroll: ScrollContainer
var _grid: GridContainer
var _empty: Label


func _init() -> void:
	add_theme_constant_override("separation", 0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_heading = UiKit.heading("Quest board", UiKit.TEXT)
	_heading.add_theme_font_size_override("font_size", 19)
	_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_heading.custom_minimum_size = Vector2(0, PLAQUE_HEIGHT)
	add_child(_heading)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, CORK_GAP)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(gap)

	var cork := MarginContainer.new()
	cork.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side: String in ["left", "right", "top", "bottom"]:
		cork.add_theme_constant_override("margin_" + side, 6)
	cork.add_theme_constant_override("margin_top", 1)
	cork.add_theme_constant_override("margin_bottom", 3)
	add_child(cork)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cork.add_child(_scroll)
	var column := UiKit.vbox(0)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(column)
	# Room above the first row for its pins.
	var pin_room := Control.new()
	pin_room.custom_minimum_size = Vector2(0, 7)
	pin_room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(pin_room)
	_grid = GridContainer.new()
	_grid.columns = COLUMNS
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 7)
	column.add_child(_grid)
	_empty = UiKit.wrapped("Nothing is posted.\nSee a client at the front desk and post their quest.", UiKit.INK)
	_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var card := UiKit.paper(10)
	card.add_child(_empty)
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card.custom_minimum_size = Vector2(250, 0)
	var holder := CenterContainer.new()
	holder.name = "EmptyBoard"
	holder.custom_minimum_size = Vector2(0, 150)
	holder.add_child(card)
	column.add_child(holder)


func show_view(view: Dictionary) -> void:
	var posted: Array = view["board"]
	var can_stamp: bool = int(view["slots_left"]) > 0 and not view["campaign_over"]
	_heading.text = "Quest board  ·  %d posted" % posted.size() if not posted.is_empty() else "Quest board"
	UiKit.clear(_grid)
	for slip: Dictionary in posted:
		_grid.add_child(_note(slip, view, can_stamp))
	(_empty.get_parent().get_parent() as Control).visible = posted.is_empty()


func _note(slip: Dictionary, view: Dictionary, can_stamp: bool) -> Control:
	var quest_id := str(slip["id"])
	var note := PanelContainer.new()
	var paper := UiKit.paper_style(0)
	paper.content_margin_left = 8
	paper.content_margin_right = 6
	paper.content_margin_top = 7
	paper.content_margin_bottom = 5
	note.add_theme_stylebox_override("panel", paper)
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.mouse_filter = Control.MOUSE_FILTER_STOP
	var facts := UiKit.slip_facts(slip, int(view["day"]))
	var tip := PackedStringArray([str(slip["title"]), "Your rating: %s" % slip["rating"]])
	tip.append_array(PackedStringArray(facts))
	tip.append_array(PackedStringArray(UiKit.note_lines(slip["notes"])))
	var truth := UiKit.known_truth(slip)
	if not truth.is_empty():
		tip.append(truth)
	if int(slip["attempts"]) > 0:
		tip.append("Sent out %d time%s before." % [slip["attempts"], "" if int(slip["attempts"]) == 1 else "s"])
	note.tooltip_text = "\n".join(tip)

	var column := UiKit.vbox(0)
	note.add_child(column)
	column.add_child(UiKit.title(str(slip["title"]), UiKit.INK, 14))
	var tags := ", ".join(PackedStringArray(slip["visible_tags"]))
	column.add_child(UiKit.wrapped(tags, UiKit.INK_FAINT, 12))
	column.add_child(UiKit.wrapped("%d copper  ·  %s" % [slip["reward"], _due_short(slip, int(view["day"]))],
		UiKit.INK_FAINT, 12))

	var filler := Control.new()
	filler.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(filler)
	var bottom := UiKit.hbox(6)
	column.add_child(bottom)
	bottom.add_child(_rating_stamp(str(slip["rating"])))
	# What a debrief has shown about the quest, in short.
	if slip.has("true_rank") or not (slip.get("hidden_hazards", []) as Array).is_empty():
		var known := "Really %s" % slip["true_rank"] if slip.has("true_rank") else "Hazard"
		if slip.has("true_rank") and not (slip.get("hidden_hazards", []) as Array).is_empty():
			known += ", + hazard"
		var known_label := UiKit.wrapped(known, UiKit.INK_WARN, 12)
		known_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bottom.add_child(known_label)
	else:
		bottom.add_child(UiKit.spacer())
	var dispatch := UiKit.stamp_button("Dispatch", "Dispatch_%s" % quest_id)
	dispatch.add_theme_font_size_override("font_size", 13)
	UiKit.slim(dispatch)
	dispatch.disabled = not can_stamp
	dispatch.size_flags_vertical = Control.SIZE_SHRINK_END
	dispatch.pressed.connect(func() -> void: dispatch_requested.emit(quest_id))
	bottom.add_child(dispatch)

	# The pin, over the top edge of the note.
	var pin_holder := Control.new()
	pin_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note.add_child(pin_holder)
	var pin := UiKit.picture(UiArt.pin())
	pin.anchor_left = 0.5
	pin.anchor_right = 0.5
	pin.offset_left = -7
	pin.offset_right = 8
	pin.offset_top = -17
	pin.offset_bottom = -2
	pin_holder.add_child(pin)
	return note


## The rating the player gave, as a small stamp in red ink.
func _rating_stamp(rating: String) -> Control:
	var box := PanelContainer.new()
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
	box.tooltip_text = "Your rating"
	var letter := UiKit.heading(rating, UiKit.STAMP_RED)
	letter.add_theme_font_size_override("font_size", 17)
	box.add_child(letter)
	return box


func _due_short(slip: Dictionary, today: int) -> String:
	if slip["deadline_day"] == null:
		return "no deadline"
	var left := int(slip["deadline_day"]) - today
	if left <= 0:
		return "due today"
	return "due day %d (%d left)" % [slip["deadline_day"], left]
