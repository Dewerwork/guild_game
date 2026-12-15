extends "res://ui/paper/paper.gd"
## The tracking book, opened from the desk (DSK-2): every party away, when it
## left, when it is expected back, and whether it is Away, Overdue, or
## Missing. An overdue party is marked missing by pressing the Missing stamp
## on its entry, and a missing party marked dead with the Deceased stamp; both
## are kept in the drawer under the desk (STP-6), and fetching one is the
## confirmation. Each mark has its own place on the entry, side by side
## inside the page: MISSING at the left, with the Deceased box (and then the
## DECEASED mark) at the right, so neither covers the other. An entry stamped
## Deceased stays in the book for the rest of that day, struck through, with
## its boxes gone. Anyone can be sent after a party for news or to bring them
## home; what they find is written in.
##
## Each party gets a ruled entry: who went and their status, then the quest,
## the day they left, and the day they are expected, then any news. Anyone
## sitting an exam with the visiting examiner is entered too, at the quarry,
## with the day they are back.
##
## With the road layers on, a Roads page follows (quest resolution Q7): each
## road the desk has heard of, with the last words on it in the clerk's hand
## and the day they were heard. Never its danger; a road nobody has spoken of
## is not written in. Once the clerk's map grows (regional map M4, M5), what
## is heard of the roads is marked on the map instead, and the page goes
## (CHG-5).
##
## Once the clerk has learned something of a plot, a Field notes page follows
## (plot P3 brief, 9.3; the Case notes until P11): each fact that lands in
## the notes in the clerk's hand, grouped by place, with how sure it is, who
## it came from and how long ago. A fact gone stale is struck through. From
## it the clerk may write a request of the guild's own (10.2): a place the
## notes or a slip have named, and what to do there.
##
## The facts that land on the map follow on the clerk's map page (plot P11
## brief): each place with a marker, what the old survey says of it, and
## its markers, written as the notes are. The map itself is drawn by the
## regional map's stages (M4, M5); until then its markers are written out.
##
## With the facts on (dispatch puzzle K5, K5a), the two books follow: the
## Bestiary and the Book of Perils, each entry as the clerk's copy shows it
## (BookViews), what was learned in the clerk's hand with when and where
## from, and the Bestiary's rules for turning a client's facts into lines.
## Stage K5b gives them their own books at the desk.

signal mark_missing_requested(party_id: int)
signal mark_dead_requested(party_id: int)
signal search_requested(party_id: int)
## The form for a request of the guild's own is asked for (plot P3 brief, 10.2).
signal request_form_requested

const StampBox := preload("res://ui/desk/stamp_box.gd")
const StampHolder := preload("res://ui/desk/stamp_holder.gd")

## The room each of the two marks has on an entry, and the marks' size.
const MARK_PLACE := Vector2(222, 54)
const ENTRY_MARK := 22

## Party id -> its entry, for stamping.
var _rows: Dictionary = {}
var campaign_over: bool = false
## The marks pressed on a party's entry: party id -> Array of {stamp, x, y,
## tilt}. Main sets it from the layout record.
var marks_for: Callable = func(_party_id: int) -> Array: return []
## Entries closed with the Deceased stamp, kept on the page until the day
## ends: each the party's row as it stood, with "closed_day". The simulation
## no longer lists them, so the screen remembers them here.
var _closed: Array[Dictionary] = []
var _settling: int = 0


func _init() -> void:
	super("ledger")
	name = "TrackingBookPaper"


## Opens the book on the parties away now.
func open_book(view: Dictionary) -> void:
	show_view(view)
	open()


## Writes the book from the view: on opening, and again while it is open.
func show_view(view: Dictionary) -> void:
	clear()
	_rows.clear()
	add_heading("Tracking book")
	var parties: Array = (view["tracking"] as Array).duplicate()
	var away: Array = view["examiner"]["away"]
	# Those stamped Deceased today stay, struck through, in their old order.
	var today := int(view["day"])
	_closed.assign(_closed.filter(func(row: Dictionary) -> bool: return int(row["closed_day"]) == today))
	var listed := {}
	for party: Dictionary in parties:
		listed[int(party["id"])] = true
	for row: Dictionary in _closed:
		if not listed.has(int(row["id"])):
			var struck := row.duplicate()
			# Someone sent after them may still be out: the book says so.
			for other: Dictionary in view["tracking"]:
				if str(other.get("kind", "quest")) != "quest" and str(other.get("quest_id", "")) == str(row.get("quest_id", "?")):
					struck["still_out"] = str(other["kind"])
			parties.append(struck)
	parties.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))
	if parties.is_empty() and away.is_empty():
		body.add_child(UiKit.wrapped("No parties are away.", UiKit.INK_FAINT))
	campaign_over = view["campaign_over"]
	for party: Dictionary in parties:
		var holder := StampHolder.new()
		holder.name = "Entry_%d" % int(party["id"])
		holder.add_child(_entry(party, holder))
		_rows[int(party["id"])] = holder
		body.add_child(holder)
	for candidate: Dictionary in away:
		body.add_child(_quarry_entry(candidate))
	if view.has("roads") and not bool(view.get("map_kept", false)):
		_roads_page(view["roads"])
	var notes: Array = view.get("case_notes", [])
	var marked: Array = (view.get("clerk_map", {}) as Dictionary).get("places", [])
	# With the clerk's map kept, what lands on it is marked on the map itself
	# (MAP-10), and the field notes page keeps the request form's button.
	var on_the_map := bool(view.get("map_kept", false))
	if not notes.is_empty() or (on_the_map and not marked.is_empty()):
		_case_notes_page(notes, view.get("custom", {}))
	if not marked.is_empty() and not on_the_map:
		_map_page(marked, view.get("custom", {}), notes.is_empty())
	if view.has("books"):
		for book: String in view["books"]:
			_book_pages(book, view["books"][book])
	_settle()


## The Roads page: what the desk last heard of each road, and when.
func _roads_page(roads: Array) -> void:
	start_page()
	add_section("Roads")
	if roads.is_empty():
		add_block(UiKit.wrapped("Nothing heard of the roads yet.", UiKit.INK_FAINT, SMALL_PRINT))
		return
	for road: Dictionary in roads:
		var entry := UiKit.vbox(1)
		entry.name = "Road_%s" % road["id"]
		var said := UiKit.hand("%s: %s" % [road["name"], road["words"]])
		said.name = "RoadWords_%s" % road["id"]
		said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		entry.add_child(said)
		var from := str(road.get("from", ""))
		entry.add_child(UiKit.wrapped("Heard day %d%s" % [int(road["heard_day"]), ", from %s" % from if not from.is_empty() else ""],
			UiKit.INK_FAINT, SMALL_PRINT))
		entry.add_child(rule())
		add_block(entry)


## A book's pages (K5a): each entry, as its copy shows it, then the rules.
func _book_pages(book: String, shown: Dictionary) -> void:
	if (shown.get("entries", []) as Array).is_empty():
		return
	start_page()
	add_section(str(shown.get("heading", "")))
	var prefix := "Creature_" if book == "bestiary" else "Peril_"
	for entry: Dictionary in shown.get("entries", []):
		var block := UiKit.vbox(1)
		block.name = prefix + str(entry["id"])
		var name_line := UiKit.wrapped(str(entry["name"]), UiKit.INK, SMALL_PRINT)
		name_line.add_theme_font_override("font", UiKit.bold_font())
		block.add_child(name_line)
		for row: Dictionary in entry.get("rows", []):
			if bool(row.get("blank", false)):
				block.add_child(UiKit.wrapped("%s: ________" % row["label"], UiKit.INK_FAINT, SMALL_PRINT))
				continue
			var said: Label = UiKit.hand(str(row["text"])) if bool(row["hand"]) else UiKit.wrapped(str(row["text"]), UiKit.INK, SMALL_PRINT)
			said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			block.add_child(said)
			if not str(row["note"]).is_empty():
				block.add_child(UiKit.wrapped(str(row["note"]), UiKit.INK_FAINT, SMALL_PRINT))
		block.add_child(rule())
		add_block(block)
	for line: String in shown.get("rules", []):
		add_block(UiKit.wrapped(line, UiKit.INK, SMALL_PRINT))


## The Field notes page: what the clerk has learned, place by place.
func _case_notes_page(places: Array, form: Dictionary) -> void:
	start_page()
	add_section("Field notes")
	_request_button(form)
	if places.is_empty():
		add_block(UiKit.wrapped("Nothing here yet: what lands on the map is marked on the clerk's map.",
			UiKit.INK_FAINT, SMALL_PRINT))
	for i: int in range(places.size()):
		var place: Dictionary = places[i]
		var group := UiKit.vbox(1)
		group.name = "CasePlace_%d" % i
		group.add_child(UiKit.label(str(place["place"]), UiKit.INK, SMALL_PRINT))
		for j: int in range((place["lines"] as Array).size()):
			var line: Dictionary = place["lines"][j]
			var said := UiKit.hand(str(line["text"]))
			said.name = "CaseNote_%d_%d" % [i, j]
			said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			if bool(line["stale"]):
				_strike(said)
			group.add_child(said)
			var about := PackedStringArray([str(line["sure"])])
			if not str(line["from"]).is_empty():
				about.append(str(line["from"]))
			about.append(str(line["ago"]))
			group.add_child(UiKit.wrapped(", ".join(about), UiKit.INK_FAINT, SMALL_PRINT))
		group.add_child(rule())
		add_block(group)


## The request form's button, when the form has a place to offer.
func _request_button(form: Dictionary) -> void:
	if (form.get("places", []) as Array).is_empty() or campaign_over:
		return
	var request := UiKit.button("A request of the guild's own", "RequestForm")
	request.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	request.pressed.connect(func() -> void: request_form_requested.emit())
	add_block(request)


## The clerk's map page: each place with a marker, what the old survey says
## of it, and its markers. with_request: the request form's button is here,
## as there are no field notes.
func _map_page(places: Array, form: Dictionary, with_request: bool) -> void:
	start_page()
	add_section("The clerk's map")
	if with_request:
		_request_button(form)
	for i: int in range(places.size()):
		var place: Dictionary = places[i]
		var group := UiKit.vbox(1)
		group.name = "MapPlace_%d" % i
		group.add_child(UiKit.label(str(place["name"]), UiKit.INK, SMALL_PRINT))
		if not str(place["survey"]).is_empty():
			group.add_child(UiKit.wrapped("The old survey: %s" % place["survey"], UiKit.INK_FAINT, SMALL_PRINT))
		for j: int in range((place["markers"] as Array).size()):
			var marker: Dictionary = place["markers"][j]
			var said := UiKit.hand(str(marker["text"]))
			said.name = "MapMarker_%d_%d" % [i, j]
			said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			if bool(marker["stale"]):
				_strike(said)
			group.add_child(said)
			var about := PackedStringArray([str(marker["sure"])])
			if not str(marker["from"]).is_empty():
				about.append(str(marker["from"]))
			about.append(str(marker["ago"]))
			group.add_child(UiKit.wrapped(", ".join(about), UiKit.INK_FAINT, SMALL_PRINT))
		group.add_child(rule())
		add_block(group)


## Written again while it lies open, the page takes a frame or two to find
## its lines: it is shown once they are found, not while they are jumbled.
func _settle() -> void:
	if not visible or not is_inside_tree() or quick:
		return
	_settling += 1
	var mine := _settling
	body.modulate.a = 0.0
	for i: int in range(3):
		await get_tree().process_frame
	if mine == _settling:
		body.modulate.a = 1.0


## A party's entry, for stamping, or null if it is not shown.
func row_for(party_id: int) -> Control:
	return _rows.get(party_id)


## Where a mark goes on a party's entry ("MISSING" or "DECEASED"): its own
## place inside the page. Null if the entry is not shown.
func mark_place(party_id: int, word: String) -> Control:
	var row := row_for(party_id)
	if row == null:
		return null
	return row.find_child("%sPlace_%d" % ["Missing" if word == "MISSING" else "Deceased", party_id], true, false) as Control


## Keeps a party's entry on the page for the rest of the day, struck through:
## `row` is its row in the view as it stood before the Deceased stamp.
func keep_closed(row: Dictionary, day: int) -> void:
	var kept := row.duplicate(true)
	kept["closed_day"] = day
	kept["status"] = "Deceased"
	_closed.append(kept)


## The entries closed today that are still on the page.
func closed_entries() -> Array[Dictionary]:
	return _closed.duplicate()


## A mark's own place on an entry, holding the box it is pressed in or the
## mark once pressed.
func _mark_place(node_name: String) -> MarginContainer:
	var place := MarginContainer.new()
	place.name = node_name
	place.custom_minimum_size = MARK_PLACE
	place.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return place


## A mark printed in its place, wholly inside it.
func _print_mark(place: Control, word: String) -> void:
	var spot := Control.new()
	spot.name = "Mark_%s" % word
	spot.custom_minimum_size = MARK_PLACE
	spot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spot.add_to_group(MARK_GROUP)
	var mark := StampMark.new(word, ENTRY_MARK)
	spot.add_child(mark)
	place.add_child(spot)
	var put := func() -> void:
		if is_instance_valid(mark):
			mark.place(Vector2((mark.get_child(0) as Control).get_combined_minimum_size().x / 2.0 + 6.0, MARK_PLACE.y / 2.0), -4.0)
	put.call()
	# Measured again once it is on the page: before that it has no theme to
	# size its word by.
	mark.ready.connect(func() -> void: put.call_deferred())


## Strikes a label's words through, line by line.
static func _strike(label: Label) -> void:
	label.draw.connect(func() -> void:
		var lines := label.get_line_count()
		var tall := float(label.get_line_height())
		var ink := Color(UiKit.INK, 0.8)
		for line: int in range(lines):
			var wide := label.size.x
			if line == lines - 1 and label.get_total_character_count() > 0:
				wide = minf(wide, label.get_character_bounds(label.get_total_character_count() - 1).end.x)
			var y := (line + 0.56) * tall
			label.draw_line(Vector2(0, y), Vector2(wide, y), ink, 2.0))


func _entry(party: Dictionary, holder: Control) -> Control:
	var party_id := int(party["id"])
	var status := str(party["status"])
	var closed := party.has("closed_day")
	var entry := UiKit.vbox(3)
	var lines := UiKit.vbox(1)
	entry.add_child(lines)
	entry.add_child(rule())

	var top := UiKit.hbox(10)
	lines.add_child(top)
	var who := UiKit.title(", ".join(PackedStringArray(party["members"])), UiKit.INK, 13)
	who.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(who)
	var status_color := UiKit.INK_FAINT
	if status == "Overdue":
		status_color = UiKit.INK_WARN
	elif status in ["Missing", "Deceased"]:
		status_color = UiKit.INK_DANGER
	var status_label := UiKit.label(status, status_color)
	status_label.add_theme_font_override("font", UiKit.HEADING_FONT)
	status_label.add_theme_font_size_override("font_size", UiKit.fs(14))
	status_label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top.add_child(status_label)

	var bottom := UiKit.vbox(3)
	lines.add_child(bottom)
	var what := "“%s”" % party["quest_title"]
	match str(party.get("kind", "quest")):
		"news":
			what = "News run after the party on “%s”" % party["quest_title"]
		"rescue":
			what = "Rescue for the party on “%s”" % party["quest_title"]
	var facts := UiKit.wrapped("%s  ·  left day %d  ·  expected day %d%s" % [
		what, party["left_day"], party["expected_return_day"],
		"  ·  %s" % party["where"] if not str(party.get("where", "")).is_empty() else ""], UiKit.INK_FAINT, SMALL_PRINT)
	bottom.add_child(facts)
	# The drawer's stamps, pressed anywhere on the entry. Each mark has its own
	# place: Missing at the left, Deceased at the right, both inside the page.
	var was_missing := status == "Missing" or (marks_for.call(party_id) as Array).any(
		func(mark: Dictionary) -> bool: return str(mark.get("stamp", "")) == "MISSING")
	var can_missing: bool = not closed and status == "Overdue" and not party.get("can_mark_dead", false)
	var can_dead: bool = not closed and not can_missing and party.get("can_mark_dead", status == "Missing")
	if can_missing or can_dead or was_missing or closed:
		var places := UiKit.hbox(12)
		places.name = "Marks_%d" % party_id
		var missing_place := _mark_place("MissingPlace_%d" % party_id)
		var deceased_place := _mark_place("DeceasedPlace_%d" % party_id)
		places.add_child(missing_place)
		places.add_child(deceased_place)
		bottom.add_child(places)
		if can_missing:
			var missing := StampBox.new("Missing_%d" % party_id, ["missing"], "Missing")
			missing.area = holder
			if campaign_over:
				missing.set_ready(false, "The campaign is over.")
			missing.pressed_with.connect(func(_stamp: String, _at: Vector2) -> void: mark_missing_requested.emit(party_id))
			missing_place.add_child(missing)
		elif was_missing:
			_print_mark(missing_place, "MISSING")
		if can_dead:
			var dead := StampBox.new("Dead_%d" % party_id, ["deceased"], "Deceased")
			dead.area = holder
			if campaign_over:
				dead.set_ready(false, "The campaign is over.")
			dead.pressed_with.connect(func(_stamp: String, _at: Vector2) -> void: mark_dead_requested.emit(party_id))
			deceased_place.add_child(dead)
		elif closed:
			_print_mark(deceased_place, "DECEASED")

	var news := str(party.get("news", ""))
	var searching: bool = party.get("searching", false)
	var note := news
	if closed:
		# Whoever was sent after them is not called back by the stamp.
		match str(party.get("still_out", "")):
			"rescue":
				note = "A rescue is still out for them."
			"news":
				note = "A runner is still out for news of them."
			_:
				note = ""
	elif searching:
		note = "Someone has gone after them." if news.is_empty() else "%s Someone has gone after them." % news
	if not note.is_empty():
		var noted := UiKit.wrapped(note, UiKit.INK_WARN, SMALL_PRINT)
		noted.name = "Note_%d" % party_id
		lines.add_child(noted)
	if str(party.get("kind", "quest")) == "quest":
		# The quest's slip, clipped to the entry once it is dispatched (L4).
		var clip := UiKit.wrapped("Slip clipped: %s" % party["quest_title"], UiKit.INK_FAINT, SMALL_PRINT)
		clip.name = "Clip_%d" % party_id
		lines.add_child(clip)
		if closed:
			_strike(clip)
	if closed:
		# Struck through: the entry is closed, and nothing more is pressed on it.
		_strike(who)
		_strike(facts)
		return entry
	if str(party.get("kind", "quest")) == "quest" and not searching and not campaign_over:
		var after := UiKit.button("Send after them", "Search_%d" % party_id)
		after.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		after.pressed.connect(func() -> void: search_requested.emit(party_id))
		lines.add_child(after)
	return entry


## Someone away with the examiner: their name, "At the quarry", the exam, and
## when they are back.
func _quarry_entry(candidate: Dictionary) -> Control:
	var entry := UiKit.vbox(3)
	entry.name = "Quarry_%s" % candidate["id"]
	var lines := UiKit.vbox(1)
	entry.add_child(lines)
	entry.add_child(rule())
	var top := UiKit.hbox(10)
	lines.add_child(top)
	var who := UiKit.title(str(candidate["name"]), UiKit.INK, 13)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(who)
	var status := UiKit.label("At the quarry", UiKit.INK_FAINT)
	status.add_theme_font_override("font", UiKit.HEADING_FONT)
	status.add_theme_font_size_override("font_size", UiKit.fs(14))
	top.add_child(status)
	lines.add_child(UiKit.wrapped("%s, the %s exam  ·  back day %d" % [candidate["exam"], candidate["rank"],
		candidate["return_day"]], UiKit.INK_FAINT, SMALL_PRINT))
	return entry
