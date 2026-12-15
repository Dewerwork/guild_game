extends "res://ui/paper/paper.gd"
## The dispatch form at the counter (L5; DSP-1 to DSP-7; UXD-7), a guild
## form with what the quest's slip says copied at its head. It lists whoever
## has been called over to the counter, up to a party's most, with the
## armoury's kit printed under each, one piece ringed at most (with enchantments on, K2, the kit is the
## party's: one list on the form, a piece ticked for each of them at most, each with its card). Someone who
## cannot go is greyed with the reason; someone
## Sister Thole has kept back shows her note, and a fitness slip beside
## them takes the seal, "against advice" (L3-3). Under the road's name is
## the desk's last word on that road, in the clerk's hand, with the day it
## was heard (quest resolution Q7).
##
## "Offer the job", in black ink, asks them: each answer comes back as a tick
## or a cross by the name (and in a bubble at the counter). Changing who
## stands there, or the kit, clears the marks. The guild seal takes on the
## form only once every name has a tick (DSP-7), and sends them.
##
## Under the counter is the way there and home, on the clerk's map (regional
## map M2): the route there in ink, home dashed, with the days and the desk's
## guess at the danger of each. A click on the map sends them by a place
## (with Shift, on the way home); a click on that ring again takes it out. A
## party that would rather go its own way says so when the job is offered:
## their way is drawn in pencil, and "Take their way" takes it.
##
## With the facts on (K5), a line the client did not give is an empty one,
## and under it a short form: a tag and a level to ring, which the slip
## takes as written (line_written); "none" rubs it out. The cover and the
## gauge then count the line as written. Under the lines, "Look it up in"
## names the clerk's two books (K5b): each opens beside the form.
##
## Who is called over and sent back is Main's business, through the tags on
## people in the hall; the form is told with show_counter().

signal offer_requested(quest_id: String, member_ids: Array, kit_uids: Array)
signal stamp_requested(quest_id: String, member_ids: Array, kit_uids: Array)
signal sign_fit_requested(adventurer_id: String)
## The quick pick for a chartered party (R6): call them all over at once.
signal charter_requested(member_ids: Array)
## "Put it away": the form goes, and those called over go back.
signal put_away_requested
## A click on the map, or "Take their way": the clerk's waypoints for the
## route there and home, or the party's own (Simulation.plan_route).
signal route_requested(quest_id: String, out_points: Array, back_points: Array, theirs: bool)
## A tag and level written on an empty line of the slip, or tag "" to rub it out (K5).
signal line_written(quest_id: String, index: int, tag: String, level: int)
## One of the clerk's two books is wanted beside the form (K5b).
signal book_requested(book: String)

const DebugText := preload("res://ui/debug_text.gd")
const Choices := preload("res://ui/paper/choices.gd")
const DeskArt := preload("res://ui/art/desk_art.gd")
const StampBox := preload("res://ui/desk/stamp_box.gd")
const MapView := preload("res://ui/map/map_view.gd")
const TickBox := preload("res://ui/paper/tick_box.gd")

const ANSWER_SIZE := Vector2(22, 22)
## The map's side on the form, with room under it on the page for the days.
const MAP_SIDE := 320.0

## Set by the main screen. Returns the hidden fit breakdown for the F3 overlay;
## called only while the overlay is showing.
## A long kit list is printed in parts of this many.
const KIT_PART := 12

var fit_preview: Callable
## Returns the promises this party would break, in words (Simulation.promise_warnings).
var warnings_for: Callable
## Returns what sending these people would cost in split charters
## (Simulation.charter_split_cost).
var split_cost: Callable
## Returns the routes for the quest and the people at the counter
## (Simulation.route_view).
var route_for: Callable
## Returns the slip's lines as the people at the counter cover them, by
## their files (Simulation.cover_view). Empty with the dispatch puzzle off.
var cover_for: Callable
var debug_enabled: bool = false

var _quest_id: String = ""
var _party_min: int = 1
var _party_max: int = 4
## Who stands at the counter, in the order they were called.
var _called: Array[String] = []
var _split_note: Label
## Their hall rows, by id, as last shown.
var _rows: Dictionary = {}
## Adventurer id -> the armoury uid they carry, or -1.
var _kit_of: Dictionary = {}
## The armoury's gear and consumables that can go out: [{uid, name, kind, description}].
var _kit_rows: Array[Dictionary] = []
## With enchantments on (K2): the kit is the party's, and these are the
## pieces ticked for it, in the order they were ticked.
var _party_kit: bool = false
var _party_kit_uids: Array[int] = []
var _kit_boxes: Array[TickBox] = []
## Adventurer id -> their answer to the last offer: {"agrees", "line", "reason"}.
var _answers: Dictionary = {}

var _row_blocks: Array[Control] = []
## The slip's lines, one label each, and the gauge at the foot (K1).
var _line_labels: Array[Label] = []
var _gauge: Label
var _empty_note: Label
var _warning: Label
var _state: Label
var _error: Label
var _debug: Label
var _offer: Button
var _stamp: StampBox
var _route_heading: Label
## The map and the lines under it, each a block of its own.
var _route_blocks: Array[Control] = []
var _map_view: MapView
var _route_note: Label
var _route_argued: Label
var _take_theirs: Button
## The routes as last shown (Simulation.route_view), and what the party at
## the counter said for its own when the job was offered.
var _route_view: Dictionary = {}
var _argued: Dictionary = {}


func _init() -> void:
	super("form", true)
	name = "DispatchForm"
	outside_puts_down = false


## Lays the form on the desk for a slip, with nobody at the counter yet.
func open_for(slip: Dictionary, view: Dictionary) -> void:
	clear()
	_quest_id = str(slip["id"])
	# A slip's own party limits, with the dispatch puzzle on (K-4).
	var puzzle: Dictionary = slip.get("puzzle", {})
	_party_min = int(puzzle.get("party_min", view["party_min"]))
	_party_max = int(puzzle.get("party_max", view["party_max"]))
	_called.clear()
	_rows.clear()
	_kit_of.clear()
	_answers.clear()
	_kit_rows.clear()
	_party_kit = bool(view.get("party_kit", false))
	_party_kit_uids.clear()
	_kit_boxes.clear()
	for entry: Dictionary in view.get("armoury", []):
		# Gear and consumables, and a magical thing, lent like gear (R7). A
		# reagent stays for the glass (K3).
		if entry["in_store"] and not ["limb", "reagent"].has(entry["kind"]) \
				and (entry["kind"] != "loot" or bool(entry.get("lendable", false))):
			_kit_rows.append(entry)

	add_heading("Dispatch order")
	# What the slip says, copied at the head of the form.
	var title := UiKit.title(str(slip["title"]), UiKit.INK, 15)
	title.name = "LaidSlip"
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_block(title)
	var rated := UiKit.label("Rated %s" % slip["rating"], UiKit.STAMP_RED, 15)
	rated.add_theme_font_override("font", UiKit.HEADING_FONT)
	add_block(rated)
	for line: String in UiKit.slip_facts(slip, int(view["day"])):
		add_block(UiKit.wrapped(line.replace("  ·  ", ", "), UiKit.INK_FAINT, SMALL_PRINT))
		if line == str(slip.get("road", "")) and not str(slip.get("road_note", "")).is_empty():
			# The desk's last word on the road, under its name (Q7).
			var note := UiKit.hand(str(slip["road_note"]))
			note.name = "RoadNote"
			note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			add_block(note)
	for line: String in UiKit.note_lines(slip["notes"]):
		add_block(UiKit.wrapped(line, UiKit.INK, SMALL_PRINT))
	var truth := UiKit.known_truth(slip)
	if not truth.is_empty():
		add_block(UiKit.wrapped(truth, UiKit.INK_WARN, SMALL_PRINT))
	# What the job asks, and how the people at the counter cover it (K1).
	_line_labels.clear()
	_gauge = null
	if not puzzle.is_empty():
		add_section(str(puzzle.get("heading", "The job asks")))
		var forms := 0
		for i: int in (puzzle["lines"] as Array).size():
			var line: Dictionary = puzzle["lines"][i]
			var line_label := UiKit.wrapped(str(line["text"]), UiKit.INK, SMALL_PRINT)
			line_label.name = "PuzzleLine%d" % i
			add_block(line_label)
			_line_labels.append(line_label)
			if puzzle.has("write") and (bool(line.get("empty", false)) or bool(line.get("written", false))):
				add_block(_line_form(line, puzzle["write"]))
				forms += 1
		if forms > 0 and not (view.get("books", {}) as Dictionary).is_empty():
			add_block(_look_up(view["books"]))
		_gauge = UiKit.wrapped("", UiKit.INK, SMALL_PRINT)
		_gauge.name = "Gauge"
		add_block(_gauge)

	add_section("At the counter")
	_empty_note = UiKit.wrapped("Nobody yet. Tick a name on the roster to call them over: up to %d." % _party_max,
		UiKit.INK_FAINT, SMALL_PRINT)
	_empty_note.name = "NobodyCalled"
	add_block(_empty_note)
	_row_blocks.clear()
	# Chartered parties, called over in one click when all are free (R6).
	var charters: Array = view.get("charters", [])
	if not charters.is_empty():
		var picks := HFlowContainer.new()
		picks.name = "CharterPicks"
		for charter: Dictionary in charters:
			var ids: Array = (charter["members"] as Array).map(func(row: Dictionary) -> String: return str(row["id"]))
			var pick := UiKit.button("Call %s" % charter["name"], "Charter_%d" % int(charter["id"]))
			pick.disabled = not bool(charter["all_free"])
			pick.tooltip_text = str(charter["name"]).left(40)
			pick.pressed.connect(func() -> void: charter_requested.emit(ids))
			picks.add_child(pick)
		add_block(picks)
	_split_note = UiKit.wrapped("", UiKit.INK_WARN, SMALL_PRINT)
	_split_note.name = "SplitNote"
	_split_note.visible = false
	add_block(_split_note)
	_debug = UiKit.wrapped("", UiKit.INK_WARN, SMALL_PRINT)
	_debug.name = "FitPreview"
	_debug.visible = false
	add_block(_debug)
	if _party_kit and not _kit_rows.is_empty():
		_add_party_kit()
	_add_routes()

	_warning = UiKit.wrapped("", UiKit.INK_DANGER, SMALL_PRINT)
	_warning.name = "PromiseWarning"
	_warning.visible = false
	foot.add_child(_warning)
	_state = UiKit.wrapped("", UiKit.INK_FAINT, SMALL_PRINT)
	_state.name = "FormState"
	foot.add_child(_state)
	_error = UiKit.wrapped("", UiKit.INK_DANGER, SMALL_PRINT)
	_error.name = "FormError"
	_error.visible = false
	foot.add_child(_error)

	var row := UiKit.hbox(18)
	_offer = UiKit.button("Offer the job", "Offer")
	_offer.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_offer.pressed.connect(func() -> void:
		show_error("")
		offer_requested.emit(_quest_id, selected_ids(), selected_kit()))
	row.add_child(_offer)
	# The guild seal, pressed anywhere on the form, sends them.
	_stamp = StampBox.new("Stamp", ["seal"], "Guild seal")
	_stamp.action = "dispatch"
	_stamp.area = self
	_stamp.pressed_with.connect(func(_seal: String, _at: Vector2) -> void:
		stamp_requested.emit(_quest_id, selected_ids(), selected_kit()))
	row.add_child(_stamp)
	var away := UiKit.button("Put it away", "PutAway")
	away.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	away.tooltip_text = "Put the form away unsent"
	away.pressed.connect(func() -> void: put_away_requested.emit())
	row.add_child(away)
	foot.add_child(row)

	_update()
	refresh_routes()
	open()


## The party's kit (K2): every piece that can go out, a box to tick and its
## card under it. No more can be ticked than there are people at the counter.
func _add_party_kit() -> void:
	add_section("Kit for the party")
	add_block(UiKit.wrapped("Tick a piece for each of them at most. The party shares the kit.", UiKit.INK_FAINT, SMALL_PRINT))
	for entry: Dictionary in _kit_rows:
		var uid := int(entry["uid"])
		var piece := UiKit.vbox(0)
		var box := TickBox.new("%s (%s)" % [entry["name"], _kit_word(entry)], "PartyKit_%d" % uid)
		box.set_meta("uid", uid)
		box.toggled.connect(func(on: bool) -> void: _tick_party_kit(uid, on))
		piece.add_child(box)
		_kit_boxes.append(box)
		if entry.has("card"):
			var card := UiKit.wrapped(str(entry["card"]), UiKit.INK_WARN if bool(entry.get("cursed", false)) else UiKit.INK_FAINT,
				SMALL_PRINT)
			card.name = "Card_%d" % uid
			piece.add_child(card)
		add_block(piece)


## Ticks a piece for the party, or takes it off. Clears the marks.
func _tick_party_kit(uid: int, on: bool) -> void:
	_party_kit_uids.erase(uid)
	if on:
		_party_kit_uids.append(uid)
	_answers.clear()
	_build_rows()
	_update()


## No more pieces than people: the boxes past that are greyed, and a piece
## ticked past it, after someone was sent back, comes off.
func _refresh_kit_boxes() -> void:
	while _party_kit_uids.size() > _called.size():
		_party_kit_uids.pop_back()
	for box: TickBox in _kit_boxes:
		var ticked := _party_kit_uids.has(int(box.get_meta("uid")))
		box.set_pressed_no_signal(ticked)
		box.disabled = not ticked and _party_kit_uids.size() >= _called.size()
		box.queue_redraw()


## The way there and home: the map, the days and guesses, and what the
## party says for its own way.
func _add_routes() -> void:
	_route_view = {}
	_argued = {}
	_route_heading = add_section("The way there and home")
	_route_heading.name = "RouteHeading"
	_route_blocks.clear()
	# The map, centred on the page.
	var holder := CenterContainer.new()
	holder.name = "RouteMap"
	_map_view = MapView.new()
	_map_view.custom_minimum_size = Vector2(MAP_SIDE, MAP_SIDE)
	_map_view.cell_clicked.connect(_on_map_clicked)
	holder.add_child(_map_view)
	_route_blocks.append(holder)
	_route_note = UiKit.wrapped("", UiKit.INK, SMALL_PRINT)
	_route_note.name = "RouteNote"
	_route_blocks.append(_route_note)
	_route_argued = UiKit.wrapped("", UiKit.INK_WARN, SMALL_PRINT)
	_route_argued.name = "RouteArgued"
	_route_blocks.append(_route_argued)
	_take_theirs = UiKit.button("Take their way", "TakeTheirWay")
	_take_theirs.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_take_theirs.pressed.connect(func() -> void:
		show_error("")
		route_requested.emit(_quest_id, [], [], true))
	var row := UiKit.hbox(0)
	row.name = "TakeTheirRow"
	row.add_child(_take_theirs)
	_route_blocks.append(row)
	var hint := UiKit.wrapped("Click the map to send them by a place; hold Shift for the way home. Click a ring again to take it out.",
		UiKit.PRINT_FADED, SMALL_PRINT)
	hint.name = "RouteHint"
	_route_blocks.append(hint)
	for block: Control in _route_blocks:
		add_block(block)


## Draws the routes for whoever is at the counter, as the game has them now.
## Nothing shows for a job with no place on the map, or with routes off.
func refresh_routes() -> void:
	if _map_view == null or not is_instance_valid(_map_view):
		return
	_route_view = route_for.call(_quest_id, selected_ids()) if route_for.is_valid() else {}
	var shown := not _route_view.is_empty()
	_route_heading.visible = shown
	for block: Control in _route_blocks:
		block.visible = shown
	if not shown:
		return
	var theirs: Dictionary = _route_view["theirs"]
	var taken := bool(theirs.get("taken", false))
	var argued := not _argued.is_empty() and not taken and not theirs.is_empty()
	_map_view.show_map(_route_view["map"], _route_view, argued or taken)
	var out: Dictionary = _route_view["out"]
	var back: Dictionary = _route_view["back"]
	_route_note.text = "There: %s. %s.\nHome: %s. %s." % [MapView.days_words(float(out["days"])), out["guess"],
		MapView.days_words(float(back["days"])), back["guess"]]
	_route_argued.text = ""
	if taken:
		_route_argued.text = "Their own way, which you took: %s there, %s home." % [
			MapView.days_words(float(theirs["days_out"])), MapView.days_words(float(theirs["days_back"]))]
	elif argued:
		var who := str((_rows.get(str(_argued["by"]), {}) as Dictionary).get("name", "They"))
		_route_argued.text = "%s would rather go their own way, in pencil: %s there, %s home." % [who,
			MapView.days_words(float(theirs["days_out"])), MapView.days_words(float(theirs["days_back"]))]
		if not str(_argued.get("line", "")).is_empty():
			_route_argued.text += " “%s”" % _argued["line"]
	_route_argued.visible = not _route_argued.text.is_empty()
	_take_theirs.get_parent().visible = argued
	_take_theirs.visible = argued


## What the party said for its own way when the job was offered (the offer's
## "route"), or {}.
func show_route_argument(argued: Dictionary) -> void:
	_argued = argued.duplicate(true)
	refresh_routes()


## A click on the map: a waypoint added, or taken out if one is there.
func _on_map_clicked(cell: Vector2i, home: bool) -> void:
	if _route_view.is_empty():
		return
	var out_points: Array = _route_view["out"]["points"]
	var back_points: Array = _route_view["back"]["points"]
	if home:
		back_points = waypoints_after_click(_route_view["back"], cell)
	else:
		out_points = waypoints_after_click(_route_view["out"], cell)
	show_error("")
	route_requested.emit(_quest_id, out_points, back_points, false)


## A route's waypoints after a click on a cell: the waypoint at or next to
## it taken out, or the cell put in among them in the order the route
## passes them.
static func waypoints_after_click(route: Dictionary, cell: Vector2i) -> Array:
	var points: Array = (route["points"] as Array).duplicate(true)
	for i: int in range(points.size()):
		if absi(int(points[i][0]) - cell.x) <= 1 and absi(int(points[i][1]) - cell.y) <= 1:
			points.remove_at(i)
			return points
	var cells_of: Array = route["cells"]
	var along := _nearest(cells_of, cell)
	var at := points.size()
	for i: int in range(points.size()):
		if _nearest(cells_of, Vector2i(int(points[i][0]), int(points[i][1]))) > along:
			at = i
			break
	points.insert(at, [cell.x, cell.y])
	return points


## The index of the route's cell nearest a cell.
static func _nearest(cells_of: Array, cell: Vector2i) -> int:
	var best := 0
	var least := INF
	for i: int in range(cells_of.size()):
		var gap := Vector2(int(cells_of[i][0]) - cell.x, int(cells_of[i][1]) - cell.y).length_squared()
		if gap < least:
			least = gap
			best = i
	return best


func quest_id() -> String:
	return _quest_id


## Shows whoever stands at the counter now, from their hall rows. A change
## in who is there clears the marks.
func show_counter(called: Array, view: Dictionary) -> void:
	var now: Array[String] = []
	for id: Variant in called:
		now.append(str(id))
	var changed := now != _called
	if changed:
		_answers.clear()
		_argued.clear()
	_called = now
	_rows.clear()
	for row: Dictionary in view["hall"]:
		if _called.has(str(row["id"])):
			_rows[str(row["id"])] = row
	for id: String in _kit_of.keys():
		if not _called.has(id):
			_kit_of.erase(id)
	_build_rows()
	_update()
	if changed:
		refresh_routes()
	# The form turns to whoever was called last, where their row is overleaf.
	if changed and not _row_blocks.is_empty():
		_turn_to_rows.call_deferred()


func _turn_to_rows() -> void:
	if not visible or _row_blocks.is_empty():
		return
	await get_tree().process_frame
	if not visible or _row_blocks.is_empty() or not is_instance_valid(_row_blocks[0]):
		return
	body.lay_out()
	var first := body.page_of(_row_blocks[0] as Control)
	var last := body.page_of(_row_blocks.back() as Control)
	if page < first or page > last:
		turn_to(clampi(page, first, last))


## The answers to an offer: a tick or a cross by each name.
func show_answers(answers: Array) -> void:
	_answers.clear()
	for answer: Dictionary in answers:
		_answers[str(answer["id"])] = {"agrees": bool(answer["agrees"]), "line": str(answer.get("line", "")),
			"reason": str(answer.get("reason", ""))}
	_build_rows()
	_update()
	_turn_to_answers.call_deferred()


## After an offer the form turns to the page of the first who will not go,
## so a refusal is seen; with none, to the page the first name is on.
func _turn_to_answers() -> void:
	if not visible or _row_blocks.is_empty() or not is_inside_tree():
		return
	await get_tree().process_frame
	if not visible or _row_blocks.is_empty():
		return
	body.lay_out()
	var show: Control = null
	for id: String in _called:
		if _answers.has(id) and not bool(_answers[id]["agrees"]):
			show = find_child("Row_%s" % id, true, false) as Control
			break
	if show == null or not is_instance_valid(show):
		show = _row_blocks[0] as Control
	if is_instance_valid(show):
		turn_to(body.page_of(show))


func clear_answers() -> void:
	_answers.clear()
	_build_rows()
	_update()
	if not _argued.is_empty():
		_argued.clear()
		refresh_routes()


## "yes", "no", or "" when not asked since the last change.
func mark_of(adventurer_id: String) -> String:
	if not _answers.has(adventurer_id):
		return ""
	return "yes" if bool(_answers[adventurer_id]["agrees"]) else "no"


## Everyone at the counter, in the order they were called.
func selected_ids() -> Array[String]:
	return _called.duplicate()


## The kit they carry, one piece each at most, lined up with selected_ids():
## 0 for someone who carries nothing (B46). It ends with the last who
## carries something. With the kit the party's (K2), the pieces ticked.
func selected_kit() -> Array[int]:
	if _party_kit:
		return _party_kit_uids.slice(0, _called.size())
	var out: Array[int] = []
	for id: String in _called:
		out.append(maxi(0, int(_kit_of.get(id, 0))))
	while not out.is_empty() and out[out.size() - 1] == 0:
		out.pop_back()
	return out


## Gives someone at the counter a piece of kit (or -1 for none). A piece
## already given to someone else moves to them. Clears the marks.
func set_kit(adventurer_id: String, uid: int) -> void:
	for other: String in _kit_of.keys():
		if int(_kit_of[other]) == uid and other != adventurer_id:
			_kit_of.erase(other)
	if uid < 0:
		_kit_of.erase(adventurer_id)
	else:
		_kit_of[adventurer_id] = uid
	_answers.clear()
	_build_rows()
	_update()


func show_error(text: String) -> void:
	_error.text = text
	_error.visible = not text.is_empty()


## Called when the F3 overlay is turned on or off while the form is open.
func refresh_debug() -> void:
	if visible:
		_update()


## Why someone at the counter cannot be asked, or "": the greyed reason.
static func why_not(row: Dictionary) -> String:
	if bool(row.get("available", true)):
		return ""
	for cond: Dictionary in row.get("conditions", []):
		if bool(cond.get("bars", false)):
			return "Cannot go out with %s." % str(cond["name"]).to_lower()
	if bool(row.get("in_bed", false)):
		return "In a bed in the Infirmary."
	if bool(row.get("busy", false)):
		return "Booked for a test or exam."
	if bool(row.get("resting", false)):
		return "Resting: cannot go out yet."
	return "Cannot go out today."


func _held(row: Dictionary) -> bool:
	return bool(row.get("held", false)) and not bool(row.get("signed_fit", false))


func _build_rows() -> void:
	if _empty_note == null or not is_instance_valid(_empty_note):
		return
	for block: Control in _row_blocks:
		if is_instance_valid(block):
			body.remove_child(block)
			block.queue_free()
	_row_blocks.clear()
	_empty_note.visible = _called.is_empty()
	var at := _empty_note.get_index() + 1
	for id: String in _called:
		var row: Dictionary = _rows.get(id, {})
		if row.is_empty():
			continue
		var block := _person_row(id, row)
		body.add_child(block)
		body.move_child(block, at)
		at += 1
		_row_blocks.append(block)
		# A long kit list is a block of its own, so it may go over the page.
		if block.has_meta("kit_over"):
			var kit: Control = block.get_meta("kit_over")
			body.add_child(kit)
			body.move_child(kit, at)
			at += 1
			_row_blocks.append(kit)


## Someone at the counter: their name with the tick or cross of their
## answer, what is on file, any note, and the kit they may carry.
func _person_row(id: String, row: Dictionary) -> Control:
	var block := UiKit.vbox(0)
	block.name = "Row_%s" % id
	var greyed := not why_not(row).is_empty()
	var top := UiKit.hbox(9)
	block.add_child(top)
	var who := UiKit.label(str(row["name"]), UiKit.INK, PRINT_SIZE)
	who.name = "Name_%s" % id
	who.add_theme_font_override("font", UiKit.bold_font())
	top.add_child(who)
	var mark: Dictionary = _answers.get(id, {})
	var tick := TextureRect.new()
	tick.name = "Mark_%s" % id
	tick.custom_minimum_size = ANSWER_SIZE
	tick.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tick.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if not mark.is_empty():
		tick.texture = DeskArt.answer_mark(bool(mark["agrees"]))
	top.add_child(tick)
	var facts := UiKit.wrapped("%s, %s, %s" % [row["class"], UiKit.rank_text(row), row["condition"]], UiKit.INK_FAINT, SMALL_PRINT)
	block.add_child(facts)
	var said := UiKit.wrapped("", UiKit.INK_WARN, SMALL_PRINT)
	said.name = "Note_%s" % id
	if greyed:
		said.text = why_not(row)
	elif _held(row):
		said.text = "%s: not cleared to go out. She will sign them fit on day %d." % [StaffNames.short("infirmary_keeper"), int(row.get("clear_day", 0))]
	elif bool(row.get("signed_fit", false)):
		said.text = "Signed fit by you, against advice."
		said.add_theme_color_override("font_color", UiKit.INK_FAINT)
	if not mark.is_empty():
		if str(mark["reason"]) == "asked_for_it":
			said.text = "Asked for this one."
			said.add_theme_color_override("font_color", UiKit.INK_FAINT)
		elif not bool(mark["agrees"]):
			said.text = "Won't go: “%s”" % mark["line"]
			said.add_theme_color_override("font_color", UiKit.INK_DANGER)
	said.visible = not said.text.is_empty()
	block.add_child(said)
	if greyed:
		for part: Control in [top, facts]:
			part.modulate = Color(1, 1, 1, 0.45)
	elif _held(row):
		block.add_child(UiKit.label("Fitness slip, against advice", UiKit.PRINT_FADED, SMALL_PRINT))
		var slip := StampBox.new("SignFit_%s" % id, ["seal"], "Guild seal")
		slip.pressed_with.connect(func(_seal: String, _at: Vector2) -> void: sign_fit_requested.emit(id))
		block.add_child(slip)
	if not _kit_rows.is_empty() and not greyed and not _party_kit:
		var pickers := _kit_pickers(id)
		if pickers.size() > 1 or pickers[0].is_long():
			block.add_child(UiKit.label("Kit: see over", UiKit.PRINT_FADED, SMALL_PRINT))
			var over := UiKit.vbox(3)
			over.name = "KitOver_%s" % id
			over.add_child(UiKit.label("Kit for %s" % str(row["name"]), UiKit.PRINT_FADED, SMALL_PRINT))
			for picker: Choices in pickers:
				over.add_child(picker)
			over.add_child(rule())
			block.set_meta("kit_over", over)
		else:
			block.add_child(pickers[0])
	block.add_child(rule())
	return block


## The short form under an empty line of the slip (K5): a tag to ring, or
## none, and a level. Once both are ringed the slip takes the line as written.
func _line_form(line: Dictionary, choices: Dictionary) -> Control:
	var index := int(line["index"])
	var box := UiKit.vbox(0)
	box.name = "LineForm%d" % index
	var tags := Choices.new("LineTag%d" % index)
	tags.add_item("none", "", "Tag_none")
	for tag: Dictionary in choices.get("tags", []):
		tags.add_item(str(tag["label"]), str(tag["id"]), "Tag_%s" % tag["id"])
	var levels := Choices.new("LineLevel%d" % index)
	for level: int in range(1, int(choices.get("top", 6)) + 1):
		levels.add_item(str(level), level, "Level_%d" % level)
	tags.select_id(str(line.get("tag_id", "")))
	if bool(line.get("written", false)):
		levels.select_id(int(line["level"]))
	var write := func() -> void:
		var tag := str(tags.selected_id()) if tags.selected >= 0 else ""
		if tag.is_empty():
			levels.select(-1)
			line_written.emit(_quest_id, index, "", 0)
		elif levels.selected >= 0:
			line_written.emit(_quest_id, index, tag, int(levels.selected_id()))
	tags.chosen.connect(func(_id: Variant) -> void: write.call())
	levels.chosen.connect(func(_id: Variant) -> void: write.call())
	box.add_child(tags)
	box.add_child(levels)
	return box


## "Look it up in" and each of the clerk's books by name: pressed, it opens
## beside the form, and pressed again, it is put down.
func _look_up(books: Dictionary) -> Control:
	var row := HFlowContainer.new()
	row.name = "LookUp"
	var words := UiKit.label("Look it up in", UiKit.PRINT_FADED, SMALL_PRINT)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(words)
	for book: String in books:
		var open_it := UiKit.button(str((books[book] as Dictionary).get("heading", book)), "LookUp_" + book)
		open_it.pressed.connect(func() -> void: book_requested.emit(book))
		row.add_child(open_it)
	return row


## After a line is written on the slip: each line's cover, read again.
func refresh_lines() -> void:
	_update()


## The kit under someone's name: none, or one piece from the armoury,
## ringed. Each option carries its armoury uid as metadata (-1 for none).
func _kit_picker(id: String) -> Choices:
	return _kit_pickers(id)[0]


## The kit list for someone. A long list is printed in several parts, each
## short enough to go over the page whole; one ring among them all.
func _kit_pickers(id: String) -> Array[Choices]:
	var out: Array[Choices] = []
	var chosen := int(_kit_of.get(id, -1))
	var picker := Choices.new("Kit_%s" % id)
	picker.add_item("No kit")
	picker.set_item_metadata(0, -1)
	picker.select(0)
	out.append(picker)
	for entry: Dictionary in _kit_rows:
		if picker.item_count >= KIT_PART and _kit_rows.size() + 1 > Choices.LONG:
			picker = Choices.new("Kit_%s_%d" % [id, out.size() + 1])
			out.append(picker)
		var uid := int(entry["uid"])
		picker.add_item("%s (%s)" % [entry["name"], _kit_word(entry)])
		var index := picker.item_count - 1
		picker.set_item_metadata(index, uid)
		if uid == chosen:
			out[0].select(-1)
			picker.select(index)
	for part: Choices in out:
		part.item_selected.connect(func(index: int) -> void:
			for other: Choices in out:
				if other != part:
					other.select(-1)
			set_kit(id, int(part.get_item_metadata(index))))
	return out


## What happens to a thing carried, in the kit list: gear and magic come back,
## healing comes back if nobody needed it, anything else is used up.
static func _kit_word(entry: Dictionary) -> String:
	if entry["kind"] == "gear" or bool(entry.get("lendable", false)):
		return "lent"
	if entry["kind"] == "healing":
		return "if needed"
	return "used up"


## The index of an armoury uid (or -1 for none) in a kit list.
static func kit_index(picker: Choices, uid: int) -> int:
	for index: int in range(picker.item_count):
		if int(picker.get_item_metadata(index)) == uid:
			return index
	return -1


func _update() -> void:
	if _state == null:
		return
	var ids := selected_ids()
	if _party_kit:
		_refresh_kit_boxes()
	var kit := selected_kit()
	var greyed := ids.filter(func(id: String) -> bool: return not why_not(_rows.get(id, {})).is_empty())
	# Someone barred is sent back whatever the Infirmary says: one line, and true.
	var held := ids.filter(func(id: String) -> bool: return _held(_rows.get(id, {})) and not greyed.has(id))
	var sized := ids.size() >= _party_min and ids.size() <= _party_max
	var asked := not ids.is_empty() and ids.all(func(id: String) -> bool: return _answers.has(id))
	var all_yes := asked and ids.all(func(id: String) -> bool: return bool(_answers[id]["agrees"]))
	var lines: Array[String] = []
	if ids.is_empty():
		lines.append("Call a party over: %d to %d." % [_party_min, _party_max])
	elif not sized:
		lines.append("%d at the counter. A party is %d to %d." % [ids.size(), _party_min, _party_max])
	if not greyed.is_empty():
		lines.append("Send back %s: they cannot go." % _names(greyed))
	if not held.is_empty():
		lines.append("Seal the fitness slip for %s, or send them back." % _names(held))
	if lines.is_empty():
		if not asked:
			lines.append("Offer them the job.")
		elif all_yes:
			lines.append("All agreed. Seal the form to send them.")
		else:
			lines.append("Not everyone will go. Send back whoever said no, or ask someone else.")
	_state.text = " ".join(PackedStringArray(lines))
	_offer.disabled = not sized or not greyed.is_empty() or not held.is_empty()
	_stamp.set_ready(sized and all_yes and greyed.is_empty() and held.is_empty(),
		"All must agree first" if not ids.is_empty() else "Call a party over first")
	# A promise this party would break, in red ink. The clerk can still seal it.
	var warnings: Array = warnings_for.call(_quest_id, ids) if warnings_for.is_valid() and not ids.is_empty() else []
	_warning.text = "\n".join(PackedStringArray(warnings))
	_warning.visible = not warnings.is_empty()
	# Sending part of a chartered party costs those sent (R6-1): said before
	# anyone is asked.
	var splits: Array = split_cost.call(ids) if split_cost.is_valid() and not ids.is_empty() else []
	var split_words := PackedStringArray()
	for split: Dictionary in splits:
		split_words.append("Sending part of %s without the rest costs those sent %d morale each." % [split["charter"],
			absi(int(split["morale"]))])
	_split_note.text = " ".join(split_words)
	_split_note.visible = not split_words.is_empty()
	_show_cover(ids, kit)
	_debug.visible = debug_enabled
	if not debug_enabled or not fit_preview.is_valid():
		return
	if ids.is_empty():
		_debug.text = "DEBUG  call adventurers over to see the fit"
	else:
		_debug.text = "DEBUG  " + DebugText.fit_line(fit_preview.call(_quest_id, ids, kit))


## Each line of the slip with how the people at the counter cover it, and
## the gauge: levels short and lines on their word alone. No chances.
func _show_cover(ids: Array[String], kit: Array[int] = []) -> void:
	if _gauge == null or not cover_for.is_valid():
		return
	var covered: Dictionary = cover_for.call(_quest_id, ids, kit)
	var lines: Array = covered.get("lines", [])
	for i: int in mini(lines.size(), _line_labels.size()):
		var line: Dictionary = lines[i]
		var shown := str(line["text"]) if ids.is_empty() else "%s: %s" % [line["text"], line["cover"]]
		_line_labels[i].text = shown
		_line_labels[i].add_theme_color_override("font_color", UiKit.INK if ids.is_empty() or str(line["state"]) == "covered"
			else UiKit.INK_WARN if str(line["state"]) != "nobody" else UiKit.INK_DANGER)
	_gauge.text = str((covered.get("gauge", {}) as Dictionary).get("text", ""))


func _names(ids: Array) -> String:
	return ", ".join(PackedStringArray(ids.map(func(id: String) -> String:
		return str((_rows.get(id, {}) as Dictionary).get("name", id)))))
