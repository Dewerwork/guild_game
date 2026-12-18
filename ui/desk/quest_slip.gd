extends RefCounted
## A posted quest's slip (L4; BRD-5, BRD-7; UX-F1). On the board and in the
## slip tray a slip shows small: its title, the fee, and the player's rating
## stamped in red in its corner. Picked up, it is one sheet of two sides
## (quest slip brief QS3): on the front what the clerk dispatches by, on the
## back the client's own words. Nothing a slip says is left to a hover.

const UiKit := preload("res://ui/ui_kit.gd")
const Paper := preload("res://ui/paper/paper.gd")
const PaperArt := preload("res://ui/art/paper_art.gd")
const TagMarks := preload("res://ui/art/tag_marks.gd")

## The small slip: half a slip page.
const SIZE := Vector2(135, 180)


## The slip shown small, SIZE big. `grey` draws a lapsed slip (BRD-11).
static func make(slip: Dictionary, today: int, grey: bool = false, lapsed_day: int = -1) -> Control:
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
	# Under the title, from the foot up (quest slip brief QS6): the stamp,
	# when it is due over it, and the fee in full over that.
	var stamp := rating_stamp(str(slip["rating"]))
	stamp.position = Vector2(9, SIZE.y - 39)
	note.add_child(stamp)
	var due := UiKit.label(_due_words(slip, today, grey, lapsed_day), _due_ink(slip, today, grey), 11)
	due.name = "Due"
	due.position = Vector2(9, SIZE.y - 62)
	due.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note.add_child(due)
	var fee := UiKit.label("%d copper" % int(slip["reward"]), UiKit.INK_FAINT, 12)
	fee.name = "Fee"
	fee.position = Vector2(9, SIZE.y - 84)
	fee.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note.add_child(fee)
	# A debrief has shown something about the quest: the word, in amber, at
	# the stamp's right (QB-23).
	if slip.has("true_rank") or not (slip.get("hidden_hazards", []) as Array).is_empty():
		var known := UiKit.label("debriefed", UiKit.INK_WARN, 11)
		known.name = "Known"
		known.position = Vector2(46, SIZE.y - 33)
		known.mouse_filter = Control.MOUSE_FILTER_IGNORE
		note.add_child(known)
	return note


## The small slip's due words: "12 days left" and the rest (due_short), or
## on a lapsed slip "lapsed day 9", "lapsed" when no day was kept.
static func _due_words(slip: Dictionary, today: int, grey: bool, lapsed_day: int) -> String:
	if grey:
		return "lapsed day %d" % lapsed_day if lapsed_day >= 0 else "lapsed"
	return due_short(slip, today)


## Red with three days or fewer left, due today included (QB-22); faint on
## a lapsed slip or one with no deadline.
static func _due_ink(slip: Dictionary, today: int, grey: bool) -> Color:
	if grey or slip.get("deadline_day") == null:
		return UiKit.INK_FAINT
	return UiKit.INK_DANGER if int(slip["deadline_day"]) - today <= 3 else UiKit.INK


## Fills a slip paper with the whole slip, to be read in full (quest slip
## brief QS3): one sheet of two sides. The front is what the clerk
## dispatches by; the back is the client's own words, the notes from the
## counter, and both ratings.
static func fill(paper: Paper, slip: Dictionary, today: int, grey: bool = false) -> void:
	paper.clear()
	front(paper, slip, today, grey)
	paper.start_page()
	back(paper, slip)


## The sheet's front: the title and the rating, the fee, when it is due and
## the party, the lines with their marks and the key, and the trip. The
## job's slip at the desk prints the same (QS4), with `add_line(line, i)`
## adding each line itself, and what goes with it, as a block of its own.
static func front(paper: Paper, slip: Dictionary, today: int, grey: bool = false, add_line: Callable = Callable()) -> void:
	var truth := UiKit.truth_parts(slip)
	paper.add_block(head_block(slip, str(truth["rank"])))
	paper.add_block(strip_block(slip, today, grey, str(truth["party"])))
	var puzzle: Dictionary = slip.get("puzzle", {})
	if puzzle.is_empty():
		paper.add_block(tags_block(slip))
	else:
		paper.add_section(str(puzzle.get("heading", "The job needs")))
		if add_line.is_valid():
			for i: int in (puzzle["lines"] as Array).size():
				add_line.call(puzzle["lines"][i], i)
		else:
			paper.add_block(lines_block(puzzle["lines"]))
		var key: Array = puzzle.get("key", [])
		if not key.is_empty():
			paper.add_block(key_block(key))
	# What a debrief said of hidden hazards. With the puzzle, one found is a
	# line of its own, so only "no hidden hazard" and "nothing said" print.
	if not str(truth["hazards"]).is_empty() and (puzzle.is_empty() or (truth["hazard_list"] as Array).is_empty()):
		var known := paper.add_text(str(truth["hazards"]), "small")
		known.name = "KnownHazards"
		known.add_theme_color_override("font_color", UiKit.INK_WARN)
	paper.add_block(trip_block(slip))
	var sent := sent_before(int(slip["attempts"]))
	if not sent.is_empty():
		paper.add_text(sent, "faint").name = "SentBefore"


## The sheet's back: "{client} asks" and their request in their own words,
## the notes the clerk took at the counter, and the client's rating beside
## the clerk's.
static func back(paper: Paper, slip: Dictionary) -> void:
	paper.add_section("%s asks" % slip["client_name"]).name = "Asks"
	var request := str(slip.get("client_text", ""))
	if not request.is_empty():
		paper.add_text(UiKit.speech(request)).name = "Request"
	var notes: Array = slip["notes"]
	if not notes.is_empty():
		paper.add_section("Noted at the counter").name = "Noted"
		for note: Variant in notes:
			paper.add_text("“%s”" % note, "small")
	var ratings := UiKit.hbox(24)
	ratings.name = "Ratings"
	ratings.add_child(_rating_box("ClientRating", "Client's rating", str(slip["claimed_rank"])))
	ratings.add_child(_rating_box("YourRating", "Your rating", str(slip["rating"])))
	paper.add_block(ratings)


## The title with the clerk's rating stamped at its right, and under the
## stamp, once a debrief told it, the true rank in amber; a rule under all.
static func head_block(slip: Dictionary, really: String) -> Control:
	var block := UiKit.vbox(3)
	block.name = "Heading"
	var row := UiKit.hbox(8)
	var title := UiKit.heading(str(slip["title"]))
	title.name = "HeadingText"
	title.add_theme_font_size_override("font_size", UiKit.fs(18))
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title)
	var stamp_column := UiKit.vbox(0)
	stamp_column.add_child(rating_stamp(str(slip["rating"])))
	if not really.is_empty():
		var label := UiKit.label(really, UiKit.INK_WARN, Paper.SMALL_PRINT)
		label.name = "ReallyRank"
		stamp_column.add_child(label)
	row.add_child(stamp_column)
	block.add_child(row)
	block.add_child(Paper.rule())
	return block


## Three small boxes in a row: the fee, when it is due, and the party.
static func strip_block(slip: Dictionary, today: int, grey: bool, job_for: String) -> Control:
	var strip := UiKit.hbox(12)
	strip.name = "Strip"
	strip.add_child(_box("Fee", "Fee", str(int(slip["reward"])), "copper"))
	var due := "none"
	var left_words := ""
	if grey:
		due = "lapsed"
	elif slip["deadline_day"] != null:
		due = "day %d" % int(slip["deadline_day"])
		left_words = due_short(slip, today)
	strip.add_child(_box("Due", "Due", due, left_words))
	var puzzle: Dictionary = slip.get("puzzle", {})
	var allows := "" if puzzle.is_empty() else "allows %d to %d" % [int(puzzle["party_min"]), int(puzzle["party_max"])]
	var party := _box("Party", "Party", str(int(slip["recommended_party_size"])), allows)
	if not job_for.is_empty():
		var label := UiKit.label(job_for, UiKit.INK_WARN, Paper.SMALL_PRINT)
		label.name = "JobFor"
		party.add_child(label)
	strip.add_child(party)
	return strip


## The slip's lines: each its tag's mark, then its two rows, what it asks
## over what a shortfall risks (or, found by a debrief, that it was hidden,
## in amber). A line the clerk wrote is in the clerk's hand.
static func lines_block(lines: Array) -> Control:
	var block := UiKit.vbox(4)
	block.name = "PuzzleLines"
	for i: int in lines.size():
		block.add_child(line_row(lines[i], i))
	return block


## One line of the slip, named Line<i>, its rows PuzzleLine<i> and PuzzleRisk<i>.
static func line_row(line: Dictionary, i: int) -> HBoxContainer:
	var row := UiKit.hbox(6)
	row.name = "Line%d" % i
	var tag_id := str(line.get("tag_id", ""))
	if tag_id.is_empty():
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(TagMarks.SIZE, TagMarks.SIZE) * 3.0
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(gap)
	else:
		var mark := TagMarks.picture(tag_id, UiKit.INK, str(line.get("tag", "")))
		mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(mark)
	var rows := UiKit.vbox(0)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var head: Label = UiKit.hand(str(line["head"]), Paper.PRINT_SIZE) if bool(line.get("written", false)) \
		else UiKit.label(str(line["head"]), UiKit.INK, Paper.PRINT_SIZE)
	head.name = "PuzzleLine%d" % i
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rows.add_child(head)
	var risk := UiKit.wrapped(str(line["risk"]), UiKit.INK_WARN if bool(line.get("was_hidden", false)) else UiKit.INK_FAINT,
		Paper.SMALL_PRINT)
	risk.name = "PuzzleRisk%d" % i
	rows.add_child(risk)
	row.add_child(rows)
	return row


## With the puzzle off, the tags in place of the lines: each its mark and
## its name, two to a row.
static func tags_block(slip: Dictionary) -> Control:
	var block := UiKit.vbox(2)
	block.name = "Tags"
	block.add_child(UiKit.label("Tags", UiKit.PRINT_FADED, Paper.SMALL_PRINT))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 2)
	var labels: Array = slip["visible_tags"]
	var ids: Array = slip.get("tag_ids", [])
	for i: int in labels.size():
		var cell := UiKit.hbox(3)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var tag_id := str(ids[i]) if i < ids.size() else ""
		if TagMarks.has_mark(tag_id):
			cell.add_child(TagMarks.picture(tag_id, UiKit.INK, str(labels[i])))
		var name_label := UiKit.label(str(labels[i]), UiKit.INK, Paper.SMALL_PRINT)
		name_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		cell.add_child(name_label)
		grid.add_child(cell)
	block.add_child(grid)
	return block


## The key to the rules the slip uses, under a thin rule.
static func key_block(key: Array) -> Control:
	var block := UiKit.vbox(1)
	block.name = "Key"
	block.add_child(Paper.rule())
	for words: Variant in key:
		block.add_child(UiKit.wrapped(str(words), UiKit.INK_FAINT, Paper.SMALL_PRINT))
	return block


## The trip: the road, the days there, at the work and back, and when the
## party should be home.
static func trip_block(slip: Dictionary) -> Control:
	var block := UiKit.vbox(1)
	block.name = "Trip"
	block.add_child(Paper.rule())
	if not str(slip.get("road", "")).is_empty():
		block.add_child(UiKit.wrapped(str(slip["road"]), UiKit.INK, Paper.SMALL_PRINT))
	var cells := UiKit.hbox(12)
	var there := int(slip["distance_days"])
	var work := int(slip["work_days"])
	if there > 0:
		cells.add_child(UiKit.label("%s there" % UiKit.days(there), UiKit.INK, Paper.SMALL_PRINT))
	cells.add_child(UiKit.label("%s' work" % UiKit.days(work) if work != 1 else "1 day's work", UiKit.INK, Paper.SMALL_PRINT))
	if there > 0:
		cells.add_child(UiKit.label("%d back" % there, UiKit.INK, Paper.SMALL_PRINT))
	block.add_child(cells)
	block.add_child(UiKit.wrapped("Home in about %s." % UiKit.days(int(slip["trip_days"])), UiKit.INK_FAINT, Paper.SMALL_PRINT))
	return block


## "Sent out once before.", or "twice", or "{n} times"; "" when never.
static func sent_before(attempts: int) -> String:
	match attempts:
		0:
			return ""
		1:
			return "Sent out once before."
		2:
			return "Sent out twice before."
	return "Sent out %d times before." % attempts


## A small printed box: its label, its value, and a word under it.
static func _box(box_name: String, label: String, value: String, under: String) -> VBoxContainer:
	var box := UiKit.vbox(0)
	box.name = box_name + "Box"
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(UiKit.label(label, UiKit.PRINT_FADED, Paper.SMALL_PRINT))
	var shown := UiKit.label(value, UiKit.INK, Paper.PRINT_SIZE)
	shown.name = box_name
	shown.add_theme_font_override("font", UiKit.bold_font())
	box.add_child(shown)
	if not under.is_empty():
		var label_under := UiKit.label(under, UiKit.INK_FAINT, Paper.SMALL_PRINT)
		label_under.name = box_name + "Under"
		box.add_child(label_under)
	return box


## A rating as its stamp, with what it is printed over it.
static func _rating_box(box_name: String, label: String, rating: String) -> VBoxContainer:
	var box := UiKit.vbox(2)
	box.name = box_name
	box.add_child(UiKit.label(label, UiKit.PRINT_FADED, Paper.SMALL_PRINT))
	box.add_child(rating_stamp(rating))
	return box


## Everything the slip says, in words, in the order the sheet prints it,
## front then back: for those who read it without the paper (the debug
## text, the tests).
static func words(slip: Dictionary, today: int, grey: bool = false) -> String:
	var truth := UiKit.truth_parts(slip)
	var out := PackedStringArray([str(slip["title"]), "Your rating: %s" % slip["rating"]])
	if not str(truth["rank"]).is_empty():
		out.append(str(truth["rank"]))
	out.append("Fee %d copper" % int(slip["reward"]))
	out.append("Due: lapsed" if grey else "Due: %s" % due_short(slip, today))
	var puzzle: Dictionary = slip.get("puzzle", {})
	var party := "Party: %d" % int(slip["recommended_party_size"])
	if not puzzle.is_empty():
		party += ", allows %d to %d" % [int(puzzle["party_min"]), int(puzzle["party_max"])]
	if not str(truth["party"]).is_empty():
		party += ", %s" % truth["party"]
	out.append(party)
	if puzzle.is_empty():
		out.append("Tags: %s" % ", ".join(PackedStringArray(slip["visible_tags"])))
	else:
		out.append(str(puzzle.get("heading", "The job needs")))
		for line: Dictionary in puzzle["lines"]:
			out.append(str(line["text"]))
		out.append_array(PackedStringArray(puzzle.get("key", [])))
	if not str(truth["hazards"]).is_empty() and (puzzle.is_empty() or (truth["hazard_list"] as Array).is_empty()):
		out.append(str(truth["hazards"]))
	if not str(slip.get("road", "")).is_empty():
		out.append(str(slip["road"]))
	out.append("%s there, %s of work, home in about %s" % [
		UiKit.days(int(slip["distance_days"])), UiKit.days(int(slip["work_days"])), UiKit.days(int(slip["trip_days"]))])
	var sent := sent_before(int(slip["attempts"]))
	if not sent.is_empty():
		out.append(sent)
	out.append("%s asks" % slip["client_name"])
	if not str(slip.get("client_text", "")).is_empty():
		out.append(UiKit.speech(str(slip["client_text"])))
	out.append_array(PackedStringArray(UiKit.note_lines(slip["notes"])))
	out.append("Client's rating: %s" % slip["claimed_rank"])
	return "\n".join(out)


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


## When a slip is due, in a few words: "12 days left", "1 day left", "due
## today" or "no deadline".
static func due_short(slip: Dictionary, today: int) -> String:
	if slip.get("deadline_day") == null:
		return "no deadline"
	var left := int(slip["deadline_day"]) - today
	if left <= 0:
		return "due today"
	return "1 day left" if left == 1 else "%d days left" % left
