extends "res://ui/paper/paper.gd"
## The job's slip laid out in the middle of the desk (desk build brief DS6;
## DR-8, DR-9): building the party is desk work. It lies readable, a slip
## as tall as the desk allows (the paper kind "job"), fixed in the
## workspace, with the files of the party row beside it, two places each
## side (DeskView.ROW_PLACES), and the pieces of the party's kit lying on it.
##
## It reads, from the top: the job, what it asks, line by line, with how the
## row covers each (Simulation.cover_view) and, under a line the client did
## not give or gave with a "?" level, the short form to write it in (K5;
## line_written); then who is in the row and the kit. At its foot, on every
## page, the gauge, and in black ink "Call them over", which sends the row
## to the counter, where the dispatch form is filled from it (with nobody in
## the row, the clerk goes to the counter alone, to the roster), and "Put it
## back", which puts the slip back in the tray and ends the job. A chartered
## party is called over in one click from the slip, as from the form (R6).
##
## A line of the stock ledger dragged onto it is the piece's card, laid on
## the slip (piece_card_dropped): Main ticks it for the party.

signal call_requested
signal put_back_requested
## A tag and level written on an empty line, or tag "" to rub it out (K5).
signal line_written(quest_id: String, index: int, tag: String, level: int)
## A piece's line dragged out of the stock ledger and let go over the slip,
## at a point in the picture.
signal piece_card_dropped(uid: int, at: Vector2)
## The quick pick for a chartered party (R6): call them all over at once.
signal charter_requested(member_ids: Array)

const Choices := preload("res://ui/paper/choices.gd")

var _slip: Dictionary = {}
var _quest_id: String = ""


func _init() -> void:
	super("job")
	name = "DeskSlip"
	outside_puts_down = false
	quick = true
	# A card can be let go anywhere on the slip, over its print too.
	for part: Control in [body, foot]:
		part.set_drag_forwarding(Callable(), _can_drop_data, func(at: Vector2, data: Variant) -> void:
			piece_card_dropped.emit(int((data as Dictionary)["piece"]), part.get_global_transform() * at))


func quest_id() -> String:
	return _quest_id


## Lays the slip out for a job, or draws it again: the slip's row of the
## view, the row's names in order, the kit's rows ({"uid", "name", "card"}),
## the cover the row gives (Simulation.cover_view, {} with the puzzle off),
## and the guild's charters (view()["charters"]). The page the clerk is on
## is kept.
func show_job(slip: Dictionary, names: Array, kit: Array, cover: Dictionary, party_kit: bool, charters: Array = []) -> void:
	var fresh := str(slip.get("id", "")) != _quest_id
	_slip = slip
	_quest_id = str(slip.get("id", ""))
	clear()
	# The title as small as the slip's own print allows: the slip is narrow.
	var title := UiKit.title(str(slip["title"]), UiKit.INK, 15)
	title.name = "JobTitle"
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_block(title)
	var rated := UiKit.label("Rated %s, %d c" % [slip["rating"], int(slip["reward"])], UiKit.STAMP_RED, SMALL_PRINT)
	rated.name = "Rated"
	add_block(rated)
	add_block(rule())
	var puzzle: Dictionary = slip.get("puzzle", {})
	var lines: Array = cover.get("lines", [])
	if not puzzle.is_empty():
		add_section(str(puzzle.get("heading", "The job asks")))
		for i: int in (puzzle["lines"] as Array).size():
			var line: Dictionary = puzzle["lines"][i]
			var shown := str(line["text"])
			var colour := UiKit.INK
			if not names.is_empty() and i < lines.size():
				var covered: Dictionary = lines[i]
				shown = "%s: %s" % [covered["text"], covered["cover"]]
				colour = UiKit.INK if str(covered["state"]) == "covered" \
					else UiKit.INK_WARN if str(covered["state"]) != "nobody" else UiKit.INK_DANGER
			var label := UiKit.wrapped(shown, colour, SMALL_PRINT)
			label.name = "PuzzleLine%d" % i
			add_block(label)
			if puzzle.has("write") and (bool(line.get("empty", false)) or bool(line.get("written", false))):
				add_block(_line_form(line, puzzle["write"]))
		# The gauge at the slip's foot, on every page, as the row changes.
		var gauge := UiKit.wrapped(str((cover.get("gauge", {}) as Dictionary).get("text", "")), UiKit.INK, SMALL_PRINT)
		gauge.name = "Gauge"
		foot.add_child(gauge)
	add_section("The party")
	var party := UiKit.wrapped(", ".join(PackedStringArray(names.map(func(row: Dictionary) -> String: return str(row["name"]))))
		if not names.is_empty() else "Lay their files beside the slip, two each side, or call them over from the hall.",
		UiKit.INK if not names.is_empty() else UiKit.INK_FAINT, SMALL_PRINT)
	party.name = "Party"
	add_block(party)
	if party_kit:
		var words := PackedStringArray()
		for row: Dictionary in kit:
			words.append(str(row["name"]) if str(row.get("card", "")).is_empty() else "%s (%s)" % [row["name"], row["card"]])
		var pieces := UiKit.wrapped("Kit: %s." % "; ".join(words) if not words.is_empty()
			else "Kit: drop a piece, or its line from the stock ledger, on the slip. One each at most.",
			UiKit.INK if not words.is_empty() else UiKit.INK_FAINT, SMALL_PRINT)
		pieces.name = "Kit"
		add_block(pieces)
	# A chartered party, called over in one click when all are free (R6).
	if not charters.is_empty():
		var picks := VBoxContainer.new()
		picks.name = "CharterPicks"
		for charter: Dictionary in charters:
			var ids: Array = (charter["members"] as Array).map(func(row: Dictionary) -> String: return str(row["id"]))
			var pick := UiKit.button("Call %s" % charter["name"], "Charter_%d" % int(charter["id"]))
			pick.disabled = not bool(charter["all_free"])
			pick.clip_text = true
			pick.tooltip_text = str(charter["name"]).left(40)
			pick.pressed.connect(func() -> void: charter_requested.emit(ids))
			picks.add_child(pick)
		add_block(picks)
	# With nobody in the row it still goes to the counter, to the roster.
	var call := UiKit.button("Call them over", "CallThemOver")
	call.pressed.connect(func() -> void: call_requested.emit())
	var back := UiKit.button("Put it back", "PutBack")
	back.pressed.connect(func() -> void: put_back_requested.emit())
	# Both fit across the narrow foot: one at each side.
	var row := UiKit.hbox(0)
	row.name = "Buttons"
	for part: Control in [back, UiKit.spacer(), call]:
		if part is Button:
			(part as Button).theme_type_variation = ""
		row.add_child(part)
	foot.add_child(row)
	if fresh:
		turn_to(0)
	open()


## The short form under an empty line (K5): a tag to ring, or none, and a
## level. Once both are ringed the slip takes the line as written.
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


## It lies in the workspace until the job is done or put back.
func put_away() -> void:
	pass


func _gui_input(event: InputEvent) -> void:
	# Laid out in the workspace, it is not moved about.
	if event is InputEventMouseButton or event is InputEventMouseMotion:
		accept_event()


func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	return data is Dictionary and (data as Dictionary).has("piece")


func _drop_data(at: Vector2, data: Variant) -> void:
	piece_card_dropped.emit(int((data as Dictionary)["piece"]), get_global_transform() * at)


func _input(event: InputEvent) -> void:
	# Lying on the desk, it turns its pages only under the pointer: the
	# arrows at the desk are the clerk's way about.
	if event is InputEventKey and not get_global_rect().has_point(get_global_mouse_position()):
		return
	super(event)
