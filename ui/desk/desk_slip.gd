extends "res://ui/paper/paper.gd"
## The job's slip laid out in the middle of the desk (desk build brief DS6;
## DR-8, DR-9), the view leaned in over it (quest slip brief QS4): building
## the party is desk work. It lies readable, 130 by 240 (the paper kind
## "job"), fixed in the workspace, with the files of the party row beside
## it, two places each side (DeskView.ROW_PLACES), and the pieces of the
## party's kit lying on it.
##
## Its front is the read sheet's (QuestSlip.front): the title and the
## rating, the fee, when it is due and the party, then each line with its
## mark, with how the row covers it (Simulation.cover_view) and, under a
## line the client did not give, the short form to write it in (K5;
## line_written); the key and the trip. Then, in the clerk's hand, the
## party as their folders go down in the row ("Bryn Ashdown, hurt" for
## someone on file as hurt, QB-7) and the kit, one piece each. Its back is
## the read sheet's. At its foot, on every page, the gauge, and in black ink
## "Put it back", which puts the slip back in the tray and ends the job, and
## "Call them over", which sends the row to the counter, where the dispatch
## form is filled from it (with nobody in the row, the clerk goes to the
## counter alone, to the roster). A chartered party is called over in one
## click from the slip, as from the form (R6).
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
const QuestSlip := preload("res://ui/desk/quest_slip.gd")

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
## view, the row's names in order ({"id", "name"}), the kit's rows ({"uid",
## "name", "card"}), the cover the row gives (Simulation.cover_view, {} with
## the puzzle off), whether the party takes kit, the guild's charters
## (view()["charters"]) and the day. The page the clerk is on is kept.
func show_job(slip: Dictionary, names: Array, kit: Array, cover: Dictionary, party_kit: bool, charters: Array = [],
		today: int = 0) -> void:
	var fresh := str(slip.get("id", "")) != _quest_id
	_slip = slip
	_quest_id = str(slip.get("id", ""))
	clear()
	var puzzle: Dictionary = slip.get("puzzle", {})
	var lines: Array = cover.get("lines", [])
	QuestSlip.front(self, slip, today, false, func(line: Dictionary, i: int) -> void:
		add_block(QuestSlip.line_row(line, i))
		if not names.is_empty() and i < lines.size():
			add_block(_cover_words(lines[i], i))
		if puzzle.has("write") and (bool(line.get("empty", false)) or bool(line.get("written", false))):
			add_block(_beside_mark(_line_form(line, puzzle["write"]))))
	if not puzzle.is_empty():
		# The gauge at the slip's foot, on every page, as the row changes.
		var gauge := UiKit.wrapped(str((cover.get("gauge", {}) as Dictionary).get("text", "")), UiKit.INK, SMALL_PRINT)
		gauge.name = "Gauge"
		foot.add_child(gauge)
	# The party, in the clerk's hand, as their folders go down in the row.
	add_section("The party")
	var hurt: Dictionary = (cover.get("gauge", {}) as Dictionary).get("hurt", {})
	var shown := PackedStringArray(names.map(func(row: Dictionary) -> String:
		return str(hurt.get(str(row["id"]), row["name"]))))
	add_block(_written("PartyNames", shown, "Lay their files beside the slip, two each side, or call them over from the hall."))
	if party_kit:
		add_section("Kit, one piece each")
		var pieces := PackedStringArray()
		for row: Dictionary in kit:
			pieces.append(str(row["name"]) if str(row.get("card", "")).is_empty() else "%s (%s)" % [row["name"], row["card"]])
		add_block(_written("Kit", pieces, "Drop a piece, or its line from the stock ledger, on the slip."))
	# A chartered party, called over in one click when all are free (R6).
	if not charters.is_empty():
		var picks := VBoxContainer.new()
		picks.name = "CharterPicks"
		for charter: Dictionary in charters:
			var ids: Array = (charter["members"] as Array).map(func(row: Dictionary) -> String: return str(row["id"]))
			var pick := UiKit.button("Call %s" % charter["name"], "Charter_%d" % int(charter["id"]))
			pick.disabled = not bool(charter["all_free"])
			pick.tooltip_text = str(charter["name"]).left(40)
			pick.pressed.connect(func() -> void: charter_requested.emit(ids))
			picks.add_child(pick)
		add_block(picks)
	start_page()
	QuestSlip.back(self, slip)
	# With nobody in the row it still goes to the counter, to the roster.
	var call := UiKit.button("Call them over", "CallThemOver")
	call.pressed.connect(func() -> void: call_requested.emit())
	var back := UiKit.button("Put it back", "PutBack")
	back.pressed.connect(func() -> void: put_back_requested.emit())
	# Both fit across the foot: one at each side.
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


## How the row covers a line, in words, under it beside the mark: in ink
## when covered, amber when short, red when nobody has it. QS5 takes these
## off for the gauge's windows.
func _cover_words(covered: Dictionary, i: int) -> Control:
	var state := str(covered["state"])
	var colour := UiKit.INK if state == "covered" else UiKit.INK_WARN if state != "nobody" else UiKit.INK_DANGER
	var label := UiKit.wrapped(str(covered["cover"]), colour, SMALL_PRINT)
	label.name = "PuzzleCover%d" % i
	return _beside_mark(label)


## Something that goes with a line, set in under its words, clear of the mark.
func _beside_mark(part: Control) -> Control:
	var row := UiKit.hbox(6)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(QuestSlip.TagMarks.SIZE * 3.0, 0)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(gap)
	part.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(part)
	return row


## What the clerk writes on the slip, a line each, in their hand; or, with
## nothing written yet, what goes there, in faint print.
func _written(node_name: String, said: PackedStringArray, empty: String) -> Label:
	var label: Label = UiKit.hand("\n".join(said), PRINT_SIZE) if not said.is_empty() \
		else UiKit.wrapped(empty, UiKit.INK_FAINT, SMALL_PRINT)
	label.name = node_name
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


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
