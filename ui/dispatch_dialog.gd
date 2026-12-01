extends "res://ui/modal.gd"
## The dispatch form: the chosen quest, a tick box for each available
## adventurer, the armoury's gear and consumables to send with them (one
## each), and a box for the guild seal, which dispatches them (L3). It gives
## no advice and no warnings, except what is on file: anyone Sister Thole has
## not cleared is marked, and ticking them brings out a fitness slip for them,
## "Against advice", which the seal signs (L3-3).

signal stamp_requested(quest_id: String, member_ids: Array, kit_uids: Array)
signal sign_fit_requested(adventurer_id: String)

const DebugText := preload("res://ui/debug_text.gd")
const Figures := preload("res://ui/art/figures.gd")
const StampBox := preload("res://ui/desk/stamp_box.gd")

## Set by the main screen. Returns the hidden fit breakdown for the F3 overlay;
## called only while the overlay is showing.
var fit_preview: Callable
## Returns the promises this party would break, in words (Simulation.promise_warnings).
var warnings_for: Callable
var _warning: Label
var debug_enabled: bool = false

var _quest_id: String = ""
var _party_min: int = 1
var _party_max: int = 4
var _ticks: Dictionary = {}
## Armoury uid -> its tick box.
var _kit: Dictionary = {}
var _count: Label
var _error: Label
var _debug: Label
var _stamp: StampBox
## Ids of those ticked who are not cleared and not signed fit.
var _uncleared: Dictionary = {}
var _ask: HBoxContainer
var _ask_label: Label
var _asking_for: String = ""


func _init() -> void:
	super(660.0)


## Opens the form for a slip. Anyone in preselect starts ticked, such as
## someone just told they could go on it.
func open_for(slip: Dictionary, view: Dictionary, preselect: Array = []) -> void:
	clear_sheet()
	_quest_id = str(slip["id"])
	_party_min = int(view["party_min"])
	_party_max = int(view["party_max"])
	_ticks.clear()
	_kit.clear()
	_uncleared.clear()
	_asking_for = ""

	add_heading("Dispatch order")
	var title_row := UiKit.hbox(10)
	title_row.add_child(UiKit.title(str(slip["title"]), UiKit.INK, 18))
	var rated := UiKit.label("Rated %s" % slip["rating"], UiKit.STAMP_RED, 18)
	rated.add_theme_font_override("font", UiKit.HEADING_FONT)
	title_row.add_child(rated)
	body.add_child(title_row)
	var facts := UiKit.vbox(1)
	for line: String in UiKit.slip_facts(slip, int(view["day"])):
		facts.add_child(UiKit.wrapped(line, UiKit.INK_FAINT, UiKit.SMALL_SIZE))
	for line: String in UiKit.note_lines(slip["notes"]):
		facts.add_child(UiKit.wrapped(line, UiKit.INK, UiKit.SMALL_SIZE))
	var truth := UiKit.known_truth(slip)
	if not truth.is_empty():
		facts.add_child(UiKit.wrapped(truth, UiKit.INK_WARN, UiKit.SMALL_SIZE))
	body.add_child(facts)
	body.add_child(UiKit.rule())

	var send := UiKit.label("Send", UiKit.INK_FAINT, UiKit.SMALL_SIZE)
	send.add_theme_font_override("font", UiKit.bold_font())
	body.add_child(send)
	var any_free := false
	var roster := GridContainer.new()
	roster.columns = 2
	roster.add_theme_constant_override("h_separation", 12)
	roster.add_theme_constant_override("v_separation", 2)
	for adventurer: Dictionary in view["hall"]:
		if not adventurer["available"]:
			continue
		any_free = true
		var id := str(adventurer["id"])
		var tick := CheckBox.new()
		tick.name = "Tick_%s" % id
		tick.focus_mode = Control.FOCUS_NONE
		tick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var drawn := str(adventurer.get("look", ""))
		tick.icon = Figures.bust(str(adventurer["class"]), Figures.look_for(id), drawn if not drawn.is_empty() else str(adventurer["condition"]))
		tick.text = "%s\n%s  ·  %s  ·  %s" % [adventurer["name"], adventurer["class"], UiKit.rank_text(adventurer),
			adventurer["condition"]]
		if adventurer.get("held", false) and not adventurer.get("signed_fit", false):
			tick.text += "  ·  not cleared"
			tick.tooltip_text = "Sister Thole will sign them fit on day %d." % adventurer["clear_day"]
			_uncleared[id] = str(adventurer["name"])
		elif adventurer.get("signed_fit", false):
			tick.text += "  ·  signed fit by you"
		tick.add_theme_font_size_override("font_size", 14)
		tick.button_pressed = preselect.has(id)
		tick.toggled.connect(func(on: bool) -> void:
			if on and _uncleared.has(id):
				_ask_sign(id)
			_update())
		roster.add_child(tick)
		_ticks[id] = tick
	body.add_child(roster)
	if not any_free:
		body.add_child(UiKit.wrapped("Nobody in the hall is free to go.", UiKit.INK_FAINT))

	var kit_rows: Array[Dictionary] = []
	for entry: Dictionary in view.get("armoury", []):
		if entry["in_store"] and entry["kind"] != "loot" and entry["kind"] != "limb":
			kit_rows.append(entry)
	if not kit_rows.is_empty():
		body.add_child(UiKit.caption("From the armoury, one each"))
		var kit_grid := GridContainer.new()
		kit_grid.columns = 2
		kit_grid.add_theme_constant_override("h_separation", 12)
		kit_grid.add_theme_constant_override("v_separation", 0)
		for entry: Dictionary in kit_rows:
			var uid := int(entry["uid"])
			var kit_tick := UiKit.tick("%s  (%s)" % [entry["name"], "lent" if entry["kind"] == "gear" else "used up"],
				"Kit_%d" % uid, str(entry["description"]))
			kit_tick.toggled.connect(func(_on: bool) -> void: _update())
			kit_grid.add_child(kit_tick)
			_kit[uid] = kit_tick
		body.add_child(kit_grid)

	_warning = UiKit.wrapped("", UiKit.INK_DANGER, UiKit.SMALL_SIZE)
	_warning.name = "PromiseWarning"
	_warning.visible = false
	foot.add_child(_warning)
	_ask = UiKit.hbox(8)
	_ask.name = "AskSignFit"
	_ask.visible = false
	_ask_label = UiKit.wrapped("", UiKit.INK_WARN)
	_ask_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ask.add_child(_ask_label)
	var no := UiKit.button("No", "DontSign")
	no.pressed.connect(func() -> void:
		if _ticks.has(_asking_for):
			(_ticks[_asking_for] as CheckBox).button_pressed = false
		_ask.visible = false)
	_ask.add_child(no)
	var yes := StampBox.new("SignFitHere", ["seal"], "Seal here: fit, against advice")
	yes.custom_minimum_size = Vector2(170, 40)
	yes.pressed_with.connect(func(_stamp: String, _at: Vector2) -> void: sign_fit_requested.emit(_asking_for))
	_ask.add_child(yes)
	foot.add_child(_ask)
	_debug = UiKit.wrapped("", UiKit.INK_WARN, UiKit.SMALL_SIZE)
	body.add_child(_debug)
	_count = UiKit.wrapped("", UiKit.INK_FAINT)
	foot.add_child(_count)
	_error = UiKit.wrapped("", UiKit.INK_DANGER)
	foot.add_child(_error)

	var cancel := UiKit.button("Cancel", "Cancel")
	cancel.pressed.connect(close)
	# The guild seal, pressed anywhere on the form, dispatches them.
	_stamp = StampBox.new("Stamp", ["seal"], "Seal here to dispatch")
	_stamp.area = panel
	_stamp.custom_minimum_size = Vector2(160, 40)
	_stamp.pressed_with.connect(func(_seal: String, _at: Vector2) -> void:
		stamp_requested.emit(_quest_id, selected_ids(), selected_kit()))
	add_buttons([cancel]).add_child(_stamp)

	_update()
	open()


func quest_id() -> String:
	return _quest_id


## Asks to sign someone fit over Sister Thole's advice before they can go.
func _ask_sign(adventurer_id: String) -> void:
	_asking_for = adventurer_id
	_ask_label.text = "Fitness slip: %s. Against advice: Sister Thole has not cleared them." % _uncleared[adventurer_id]
	_ask.visible = true


func selected_ids() -> Array[String]:
	var out: Array[String] = []
	for adventurer_id: String in _ticks:
		if (_ticks[adventurer_id] as CheckBox).button_pressed:
			out.append(adventurer_id)
	return out


func selected_kit() -> Array[int]:
	var out: Array[int] = []
	for uid: int in _kit:
		if (_kit[uid] as CheckBox).button_pressed:
			out.append(uid)
	return out


func show_error(text: String) -> void:
	_error.text = text


## Called when the F3 overlay is turned on or off while the form is open.
func refresh_debug() -> void:
	if visible:
		_update()


func _update() -> void:
	var ids := selected_ids()
	var kit := selected_kit()
	_count.text = "%d ticked. A party is %d to %d adventurers." % [ids.size(), _party_min, _party_max]
	if not kit.is_empty():
		_count.text += " %d carrying something from the armoury." % kit.size()
	var waiting := ids.any(func(id: String) -> bool: return _uncleared.has(id))
	var ready := ids.size() >= _party_min and ids.size() <= _party_max and kit.size() <= ids.size() and not waiting
	_stamp.set_ready(ready, "Tick the party first" if ids.is_empty() else "Not ready to dispatch")
	if waiting:
		_count.text += " Someone ticked is not cleared."
	if kit.size() > ids.size():
		_count.text += " That is more than they can carry."
	# A promise this party would break, in red ink. The clerk can still stamp it.
	var warnings: Array = warnings_for.call(_quest_id, ids) if warnings_for.is_valid() else []
	_warning.text = "\n".join(PackedStringArray(warnings))
	_warning.visible = not warnings.is_empty()
	_debug.visible = debug_enabled
	if not debug_enabled or not fit_preview.is_valid():
		return
	if ids.is_empty():
		_debug.text = "DEBUG  tick adventurers to see the fit"
	else:
		_debug.text = "DEBUG  " + DebugText.fit_line(fit_preview.call(_quest_id, ids, kit))
