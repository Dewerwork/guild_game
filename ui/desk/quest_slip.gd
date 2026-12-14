extends RefCounted
## A posted quest's slip (L4; BRD-5, BRD-7; UX-F1). On the board and in the
## slip tray a slip shows small: its title, the fee, and the player's rating
## stamped in red in its corner. Picked up, it is a slip paper read in full:
## title, tags, fee and when it is due, the client's own words, and what a
## debrief has shown about it, on as many slip pages as it needs. Nothing a
## slip says is left to a hover.

const UiKit := preload("res://ui/ui_kit.gd")
const Paper := preload("res://ui/paper/paper.gd")
const PaperArt := preload("res://ui/art/paper_art.gd")

## The small slip: half a slip page.
const SIZE := Vector2(135, 180)


## The slip shown small, SIZE big. `grey` draws a lapsed slip (BRD-11).
static func make(slip: Dictionary, today: int, grey: bool = false) -> Control:
	var note := Control.new()
	note.name = "Slip_%s" % slip["id"]
	note.custom_minimum_size = SIZE
	note.size = SIZE
	note.tooltip_text = str(slip["title"]).left(40)
	var back := TextureRect.new()
	back.texture = PaperArt.sheet("slip", 45, 60)
	back.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	back.position = -Vector2(PaperArt.MARGIN, PaperArt.MARGIN) * 3.0
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if grey:
		back.modulate = Color(0.8, 0.8, 0.82)
	note.add_child(back)
	var ink := UiKit.INK_FAINT if grey else UiKit.INK
	var title := UiKit.wrapped(str(slip["title"]), ink, 12)
	title.name = "Title"
	title.add_theme_font_override("font", UiKit.bold_font())
	title.add_theme_constant_override("line_spacing", -3)
	title.position = Vector2(9, 12)
	title.size = Vector2(SIZE.x - 18, 0)
	title.max_lines_visible = 4
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note.add_child(title)
	var fee := UiKit.label("%d c" % int(slip["reward"]), UiKit.INK_FAINT, 12)
	fee.name = "Fee"
	fee.position = Vector2(9, SIZE.y - 66)
	fee.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note.add_child(fee)
	var stamp := rating_stamp(str(slip["rating"]))
	stamp.position = Vector2(9, SIZE.y - 39)
	note.add_child(stamp)
	# A debrief has shown something about the quest: a mark, in amber.
	if slip.has("true_rank") or not (slip.get("hidden_hazards", []) as Array).is_empty():
		var known := UiKit.label("!", UiKit.INK_WARN, 14)
		known.name = "Known"
		known.add_theme_font_override("font", UiKit.bold_font())
		known.position = Vector2(SIZE.x - 27, SIZE.y - 42)
		known.mouse_filter = Control.MOUSE_FILTER_IGNORE
		note.add_child(known)
	return note


## Fills a slip paper with the whole slip, to be read in full.
static func fill(paper: Paper, slip: Dictionary, today: int, grey: bool = false) -> void:
	paper.clear()
	paper.add_heading(str(slip["title"]))
	paper.add_block(Paper.field("Rated", _rating_line(slip)))
	paper.add_block(Paper.field("Fee", UiKit.label("%d copper" % int(slip["reward"]), UiKit.INK, Paper.SMALL_PRINT)))
	paper.add_block(Paper.field("Due", UiKit.wrapped("Lapsed" if grey else UiKit.deadline_text(slip, today), UiKit.INK, Paper.SMALL_PRINT)))
	paper.add_block(Paper.field("Tags", UiKit.wrapped(", ".join(PackedStringArray(slip["visible_tags"])), UiKit.INK, Paper.SMALL_PRINT)))
	# The dispatch puzzle (K1): what the job asks, line by line.
	var puzzle: Dictionary = slip.get("puzzle", {})
	if not puzzle.is_empty():
		var asks := UiKit.vbox(0)
		asks.name = "PuzzleLines"
		for line: Dictionary in puzzle["lines"]:
			asks.add_child(UiKit.wrapped(str(line["text"]), UiKit.INK, Paper.SMALL_PRINT))
		paper.add_block(Paper.field(str(puzzle.get("heading", "The job asks")), asks))
	paper.add_block(Paper.field("For", UiKit.wrapped(str(slip["client_name"]), UiKit.INK, Paper.SMALL_PRINT)))
	var party := "%d recommended" % int(slip["recommended_party_size"])
	if not puzzle.is_empty():
		party = "%s %s" % [puzzle["party_text"], party]
	paper.add_block(Paper.field("Party", UiKit.wrapped(party, UiKit.INK, Paper.SMALL_PRINT)))
	paper.add_block(Paper.field("Travel", UiKit.wrapped("%s%s each way, %s of work, back in about %s" % [
		"%s, " % slip["road"] if not str(slip.get("road", "")).is_empty() else "",
		UiKit.days(int(slip["distance_days"])), UiKit.days(int(slip["work_days"])), UiKit.days(int(slip["trip_days"]))],
		UiKit.INK, Paper.SMALL_PRINT)))
	paper.add_block(Paper.field("Client's estimate", UiKit.label("%s-rank" % slip["claimed_rank"], UiKit.INK, Paper.SMALL_PRINT)))
	for line: Variant in slip["notes"]:
		paper.add_text("“%s”" % line, "small")
	var truth := UiKit.known_truth(slip)
	if not truth.is_empty():
		var known := paper.add_text(truth, "small")
		known.add_theme_color_override("font_color", UiKit.INK_WARN)
	if int(slip["attempts"]) > 0:
		paper.add_text("Sent out %d time%s before." % [slip["attempts"], "" if int(slip["attempts"]) == 1 else "s"], "faint")


static func _rating_line(slip: Dictionary) -> Control:
	var row := UiKit.hbox(6)
	row.add_child(rating_stamp(str(slip["rating"])))
	return row


## Everything the slip says, in words: for those who read it without the
## paper (the debug text, the tests).
static func words(slip: Dictionary, today: int) -> String:
	var tip := PackedStringArray([str(slip["title"]), "Your rating: %s" % slip["rating"]])
	tip.append_array(PackedStringArray(UiKit.slip_facts(slip, today)))
	for line: Dictionary in (slip.get("puzzle", {}) as Dictionary).get("lines", []):
		tip.append(str(line["text"]))
	tip.append_array(PackedStringArray(UiKit.note_lines(slip["notes"])))
	var truth := UiKit.known_truth(slip)
	if not truth.is_empty():
		tip.append(truth)
	if int(slip["attempts"]) > 0:
		tip.append("Sent out %d time%s before." % [slip["attempts"], "" if int(slip["attempts"]) == 1 else "s"])
	return "\n".join(tip)


## The rating the player gave, as a small stamp in red ink: a letter in a
## drawn ring, no box.
static func rating_stamp(rating: String) -> Control:
	var box := Control.new()
	box.name = "RatingStamp"
	box.custom_minimum_size = Vector2(30, 30)
	box.size = Vector2(30, 30)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.draw.connect(func() -> void:
		box.draw_rect(Rect2(1, 1, 28, 28), UiKit.STAMP_RED, false, 2.0)
		var font := UiKit.HEADING_FONT
		var letter_size := font.get_string_size(rating, HORIZONTAL_ALIGNMENT_LEFT, -1, 24)
		box.draw_string(font, Vector2((30 - letter_size.x) / 2.0, 23), rating, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, UiKit.STAMP_RED))
	return box


static func due_short(slip: Dictionary, today: int) -> String:
	if slip["deadline_day"] == null:
		return "no deadline"
	var left := int(slip["deadline_day"]) - today
	if left <= 0:
		return "due today"
	return "due day %d (%d left)" % [slip["deadline_day"], left]
