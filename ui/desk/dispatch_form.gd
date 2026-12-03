extends "res://ui/desk/desk_paper.gd"
## The dispatch form at the counter (L5; DSP-1 to DSP-7), lying on the desk
## under the quest's slip. It lists whoever has been called over to the
## counter, up to a party's most, with the armoury's kit beside each (one
## piece each). Someone who cannot go is greyed with the reason; someone
## Sister Thole has kept back shows her note, and a fitness slip beside
## them takes the seal, "against advice" (L3-3).
##
## "Offer the job", in black ink, asks them: each answer comes back as a tick
## or a cross by the name (and in a bubble at the counter). Changing who
## stands there, or the kit, clears the marks. The guild seal takes on the
## form only once every name has a tick (DSP-7), and sends them.
##
## Who is called over and sent back is Main's business, through the tags on
## people in the hall; the form is told with show_counter().

signal offer_requested(quest_id: String, member_ids: Array, kit_uids: Array)
signal stamp_requested(quest_id: String, member_ids: Array, kit_uids: Array)
signal sign_fit_requested(adventurer_id: String)
## The quick pick for a chartered party (R6): call them all over at once.
signal charter_requested(member_ids: Array)

const DebugText := preload("res://ui/debug_text.gd")
const Figures := preload("res://ui/art/figures.gd")
const DeskArt := preload("res://ui/art/desk_art.gd")
const StampBox := preload("res://ui/desk/stamp_box.gd")

const MARK_SIZE := Vector2(22, 22)

## Set by the main screen. Returns the hidden fit breakdown for the F3 overlay;
## called only while the overlay is showing.
var fit_preview: Callable
## Returns the promises this party would break, in words (Simulation.promise_warnings).
var warnings_for: Callable
## Returns what sending these people would cost in split charters
## (Simulation.charter_split_cost).
var split_cost: Callable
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
## Adventurer id -> their answer to the last offer: {"agrees", "line", "reason"}.
var _marks: Dictionary = {}

var _counter_list: VBoxContainer
var _empty_note: Label
var _warning: Label
var _count: Label
var _error: Label
var _debug: Label
var _offer: Button
var _stamp: StampBox


func _init() -> void:
	super(720.0)
	name = "DispatchForm"


## Lays the form on the desk for a slip, with nobody at the counter yet.
func open_for(slip: Dictionary, view: Dictionary) -> void:
	clear_sheet()
	_quest_id = str(slip["id"])
	_party_min = int(view["party_min"])
	_party_max = int(view["party_max"])
	_called.clear()
	_rows.clear()
	_kit_of.clear()
	_marks.clear()
	_kit_rows.clear()
	for entry: Dictionary in view.get("armoury", []):
		# Gear and consumables, and a magical thing, lent like gear (R7).
		if entry["in_store"] and entry["kind"] != "limb" and (entry["kind"] != "loot" or bool(entry.get("lendable", false))):
			_kit_rows.append(entry)

	add_heading("Dispatch order")
	# The slip itself, laid on the form at the left; who stands at the
	# counter beside it, so both show with the paper lying down.
	var parts := add_columns([{"ratio": 0.8, "min_width": 230, "separation": 2},
		{"ratio": 1.25, "min_width": 380, "separation": 4}])
	var facts := parts[0]
	facts.name = "LaidSlip"
	var title := UiKit.title(str(slip["title"]), UiKit.INK, 17)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	facts.add_child(title)
	var rated := UiKit.label("Rated %s" % slip["rating"], UiKit.STAMP_RED, 17)
	rated.add_theme_font_override("font", UiKit.HEADING_FONT)
	facts.add_child(rated)
	for line: String in UiKit.slip_facts(slip, int(view["day"])):
		facts.add_child(UiKit.wrapped(line, UiKit.INK_FAINT, UiKit.SMALL_SIZE))
	for line: String in UiKit.note_lines(slip["notes"]):
		facts.add_child(UiKit.wrapped(line, UiKit.INK, UiKit.SMALL_SIZE))
	var truth := UiKit.known_truth(slip)
	if not truth.is_empty():
		facts.add_child(UiKit.wrapped(truth, UiKit.INK_WARN, UiKit.SMALL_SIZE))

	var counter := parts[1]
	var at := UiKit.label("At the counter", UiKit.INK_FAINT, UiKit.SMALL_SIZE)
	at.add_theme_font_override("font", UiKit.bold_font())
	counter.add_child(at)
	_empty_note = UiKit.wrapped("Nobody yet. Click someone in the hall and choose Call over: up to %d." % _party_max,
		UiKit.INK_FAINT, UiKit.SMALL_SIZE)
	_empty_note.name = "NobodyCalled"
	counter.add_child(_empty_note)
	_counter_list = UiKit.vbox(4)
	_counter_list.name = "AtCounter"
	counter.add_child(_counter_list)
	# Chartered parties, called over in one click when all are free (R6).
	var charters: Array = view.get("charters", [])
	if not charters.is_empty():
		var picks := UiKit.hbox(6)
		picks.name = "CharterPicks"
		for charter: Dictionary in charters:
			var ids: Array = (charter["members"] as Array).map(func(row: Dictionary) -> String: return str(row["id"]))
			var pick := UiKit.button("Call %s" % charter["name"], "Charter_%d" % int(charter["id"]))
			pick.add_theme_font_size_override("font_size", UiKit.fs(12))
			pick.disabled = not bool(charter["all_free"])
			pick.tooltip_text = "%s, chartered at %s: %s." % [charter["name"], charter["rank"], ", ".join(PackedStringArray(
				(charter["members"] as Array).map(func(row: Dictionary) -> String: return str(row["name"]))))] \
				if bool(charter["all_free"]) else "Not all of %s are free today." % charter["name"]
			pick.pressed.connect(func() -> void: charter_requested.emit(ids))
			picks.add_child(pick)
		counter.add_child(picks)
	_split_note = UiKit.wrapped("", UiKit.INK_WARN, UiKit.SMALL_SIZE)
	_split_note.name = "SplitNote"
	_split_note.visible = false
	counter.add_child(_split_note)
	_debug = UiKit.wrapped("", UiKit.INK_WARN, UiKit.SMALL_SIZE)
	_debug.name = "FitPreview"
	counter.add_child(_debug)

	_warning = UiKit.wrapped("", UiKit.INK_DANGER, UiKit.SMALL_SIZE)
	_warning.name = "PromiseWarning"
	_warning.visible = false
	foot.add_child(_warning)
	_count = UiKit.wrapped("", UiKit.INK_FAINT)
	_count.name = "FormState"
	foot.add_child(_count)
	_error = UiKit.wrapped("", UiKit.INK_DANGER)
	_error.name = "FormError"
	_error.visible = false
	foot.add_child(_error)

	var cancel := UiKit.button("Put away", "Cancel")
	cancel.pressed.connect(close)
	_offer = UiKit.button("Offer the job", "Offer")
	_offer.pressed.connect(func() -> void:
		show_error("")
		offer_requested.emit(_quest_id, selected_ids(), selected_kit()))
	# The guild seal, pressed anywhere on the form, sends them.
	_stamp = StampBox.new("Stamp", ["seal"], "Seal here to dispatch")
	_stamp.area = panel
	_stamp.custom_minimum_size = Vector2(160, 40)
	_stamp.pressed_with.connect(func(_seal: String, _at: Vector2) -> void:
		stamp_requested.emit(_quest_id, selected_ids(), selected_kit()))
	add_buttons([cancel, _offer]).add_child(_stamp)

	_update()
	open()


func quest_id() -> String:
	return _quest_id


## Shows whoever stands at the counter now, from their hall rows. A change
## in who is there clears the marks.
func show_counter(called: Array, view: Dictionary) -> void:
	var now: Array[String] = []
	for id: Variant in called:
		now.append(str(id))
	if now != _called:
		_marks.clear()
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


## The answers to an offer: a tick or a cross by each name.
func show_answers(answers: Array) -> void:
	_marks.clear()
	for answer: Dictionary in answers:
		_marks[str(answer["id"])] = {"agrees": bool(answer["agrees"]), "line": str(answer.get("line", "")),
			"reason": str(answer.get("reason", ""))}
	_build_rows()
	_update()


func clear_marks() -> void:
	_marks.clear()
	_build_rows()
	_update()


## "yes", "no", or "" when not asked since the last change.
func mark_of(adventurer_id: String) -> String:
	if not _marks.has(adventurer_id):
		return ""
	return "yes" if bool(_marks[adventurer_id]["agrees"]) else "no"


## Everyone at the counter, in the order they were called.
func selected_ids() -> Array[String]:
	return _called.duplicate()


## The kit they carry, one piece each at most.
func selected_kit() -> Array[int]:
	var out: Array[int] = []
	for id: String in _called:
		var uid := int(_kit_of.get(id, -1))
		if uid >= 0:
			out.append(uid)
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
	_marks.clear()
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
	if _counter_list == null:
		return
	UiKit.clear(_counter_list)
	_empty_note.visible = _called.is_empty()
	for id: String in _called:
		var row: Dictionary = _rows.get(id, {})
		if row.is_empty():
			continue
		_counter_list.add_child(_person_row(id, row))


func _person_row(id: String, row: Dictionary) -> Control:
	var line := UiKit.hbox(10)
	line.name = "Row_%s" % id
	var greyed := not why_not(row).is_empty()
	var drawn := str(row.get("look", ""))
	var bust := UiKit.picture(Figures.bust(str(row["class"]), Figures.look_for(id),
		drawn if not drawn.is_empty() else str(row["condition"])))
	line.add_child(bust)
	var words := UiKit.vbox(0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var who := UiKit.label(str(row["name"]), UiKit.INK, 15)
	who.name = "Name_%s" % id
	who.add_theme_font_override("font", UiKit.bold_font())
	words.add_child(who)
	words.add_child(UiKit.label("%s  ·  %s  ·  %s" % [row["class"], UiKit.rank_text(row), row["condition"]],
		UiKit.INK_FAINT, UiKit.SMALL_SIZE))
	var note := UiKit.wrapped("", UiKit.INK_WARN, UiKit.SMALL_SIZE)
	note.name = "Note_%s" % id
	if greyed:
		note.text = why_not(row)
	elif _held(row):
		note.text = "%s: not cleared to go out. She will sign them fit on day %d." % [StaffNames.short("infirmary_keeper"), int(row.get("clear_day", 0))]
	elif bool(row.get("signed_fit", false)):
		note.text = "Signed fit by you, against advice."
		note.add_theme_color_override("font_color", UiKit.INK_FAINT)
	var mark: Dictionary = _marks.get(id, {})
	if not mark.is_empty():
		if str(mark["reason"]) == "asked_for_it":
			note.text = "Asked for this one."
			note.add_theme_color_override("font_color", UiKit.INK_FAINT)
		elif not bool(mark["agrees"]):
			note.text = "Won't go: “%s”" % mark["line"]
			note.add_theme_color_override("font_color", UiKit.INK_DANGER)
	note.visible = not note.text.is_empty()
	words.add_child(note)
	line.add_child(words)
	if greyed:
		for part: Control in [bust, words]:
			part.modulate = Color(1, 1, 1, 0.45)
	elif _held(row):
		var slip := StampBox.new("SignFit_%s" % id, ["seal"], "Fitness slip: seal, against advice")
		slip.custom_minimum_size = Vector2(150, 40)
		slip.pressed_with.connect(func(_seal: String, _at: Vector2) -> void: sign_fit_requested.emit(id))
		line.add_child(slip)
	if not _kit_rows.is_empty() and not greyed:
		line.add_child(_kit_picker(id))
	var tick := TextureRect.new()
	tick.name = "Mark_%s" % id
	tick.custom_minimum_size = MARK_SIZE
	tick.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tick.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if not mark.is_empty():
		tick.texture = DeskArt.answer_mark(bool(mark["agrees"]))
		tick.tooltip_text = str(mark["line"]) if not str(mark["line"]).is_empty() else "Will go."
	line.add_child(tick)
	return line


## The kit beside someone: none, or one piece from the armoury. Each item
## carries its armoury uid as metadata (-1 for none).
func _kit_picker(id: String) -> OptionButton:
	var picker := OptionButton.new()
	picker.name = "Kit_%s" % id
	picker.focus_mode = Control.FOCUS_NONE
	picker.custom_minimum_size = Vector2(160, 28)
	picker.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	picker.add_theme_font_size_override("font_size", UiKit.fs(12))
	# A kit list in black ink, slimmer than a button.
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		var box := UiKit.paper_style(0, UiKit.PAPER)
		box.border_color = Color(UiKit.INK, 0.45)
		box.set_border_width_all(1)
		box.set_corner_radius_all(3)
		box.content_margin_left = 6
		box.content_margin_right = 6
		box.content_margin_top = 2
		box.content_margin_bottom = 2
		picker.add_theme_stylebox_override(state, box)
	picker.fit_to_longest_item = false
	picker.add_item("No kit")
	picker.set_item_metadata(0, -1)
	var chosen := int(_kit_of.get(id, -1))
	picker.select(0)
	for entry: Dictionary in _kit_rows:
		var uid := int(entry["uid"])
		picker.add_item("%s (%s)" % [entry["name"], "lent" if entry["kind"] == "gear" or bool(entry.get("lendable", false)) else "used up"])
		var index := picker.item_count - 1
		picker.set_item_metadata(index, uid)
		picker.set_item_tooltip(index, str(entry["description"]) + ("\n" + str(entry["does"]) if entry.has("does") else ""))
		if uid == chosen:
			picker.select(index)
	picker.item_selected.connect(func(index: int) -> void:
		set_kit(id, int(picker.get_item_metadata(index))))
	return picker


## The index of an armoury uid (or -1 for none) in a kit list.
static func kit_index(picker: OptionButton, uid: int) -> int:
	for index: int in range(picker.item_count):
		if int(picker.get_item_metadata(index)) == uid:
			return index
	return -1


func _update() -> void:
	if _count == null:
		return
	var ids := selected_ids()
	var kit := selected_kit()
	var greyed := ids.filter(func(id: String) -> bool: return not why_not(_rows.get(id, {})).is_empty())
	var held := ids.filter(func(id: String) -> bool: return _held(_rows.get(id, {})))
	var sized := ids.size() >= _party_min and ids.size() <= _party_max
	var asked := not ids.is_empty() and ids.all(func(id: String) -> bool: return _marks.has(id))
	var all_yes := asked and ids.all(func(id: String) -> bool: return bool(_marks[id]["agrees"]))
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
	_count.text = " ".join(PackedStringArray(lines))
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
	_offer.tooltip_text = _split_note.text
	_debug.visible = debug_enabled
	if not debug_enabled or not fit_preview.is_valid():
		return
	if ids.is_empty():
		_debug.text = "DEBUG  call adventurers over to see the fit"
	else:
		_debug.text = "DEBUG  " + DebugText.fit_line(fit_preview.call(_quest_id, ids, kit))


func _names(ids: Array) -> String:
	return ", ".join(PackedStringArray(ids.map(func(id: String) -> String:
		return str((_rows.get(id, {}) as Dictionary).get("name", id)))))
