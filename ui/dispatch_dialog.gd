extends "res://ui/modal.gd"
## The dispatch form: the chosen quest, a tick box for each available
## adventurer, and a Stamp button. It gives no advice and no warnings.

signal stamp_requested(quest_id: String, member_ids: Array)

const DebugText := preload("res://ui/debug_text.gd")

## Set by the main screen. Returns the hidden fit breakdown for the F3 overlay;
## called only while the overlay is showing.
var fit_preview: Callable
var debug_enabled: bool = false

var _quest_id: String = ""
var _party_min: int = 1
var _party_max: int = 4
var _ticks: Dictionary = {}
var _count: Label
var _error: Label
var _debug: Label
var _stamp: Button


func _init() -> void:
	super(640.0)


func open_for(slip: Dictionary, view: Dictionary) -> void:
	UiKit.clear(body)
	_quest_id = str(slip["id"])
	_party_min = int(view["party_min"])
	_party_max = int(view["party_max"])
	_ticks.clear()

	body.add_child(UiKit.heading("Dispatch form"))

	var form := UiKit.paper(10)
	var form_column := UiKit.vbox(5)
	form.add_child(form_column)
	form_column.add_child(UiKit.wrapped("%s  ·  rated %s" % [slip["title"], slip["rating"]], UiKit.INK, UiKit.TITLE_SIZE))
	for line: String in UiKit.slip_facts(slip, int(view["day"])):
		form_column.add_child(UiKit.wrapped(line, UiKit.INK_FAINT, UiKit.SMALL_SIZE))
	for line: String in UiKit.note_lines(slip["notes"]):
		form_column.add_child(UiKit.wrapped(line, UiKit.INK, UiKit.SMALL_SIZE))
	var truth := UiKit.known_truth(slip)
	if not truth.is_empty():
		form_column.add_child(UiKit.wrapped(truth, UiKit.INK_WARN, UiKit.SMALL_SIZE))
	body.add_child(form)

	body.add_child(UiKit.label("Send", UiKit.TEXT_FAINT, UiKit.SMALL_SIZE))
	var any_free := false
	for adventurer: Dictionary in view["hall"]:
		if not adventurer["available"]:
			continue
		any_free = true
		var tick := CheckBox.new()
		tick.name = "Tick_%s" % adventurer["id"]
		var rank_text := "claims %s" % adventurer["claimed_rank"]
		if adventurer.has("tested_rank"):
			rank_text += ", tested %s" % adventurer["tested_rank"]
		tick.text = "%s  ·  %s  ·  %s  ·  %s" % [adventurer["name"], adventurer["class"], rank_text, adventurer["condition"]]
		tick.toggled.connect(func(_on: bool) -> void: _update())
		body.add_child(tick)
		_ticks[str(adventurer["id"])] = tick
	if not any_free:
		body.add_child(UiKit.wrapped("Nobody in the hall is free to go.", UiKit.TEXT_FAINT))

	_count = UiKit.label("", UiKit.TEXT_FAINT)
	body.add_child(_count)
	_debug = UiKit.wrapped("", UiKit.WARN, UiKit.SMALL_SIZE)
	body.add_child(_debug)
	_error = UiKit.wrapped("", UiKit.DANGER)
	body.add_child(_error)

	var buttons := UiKit.hbox(10)
	buttons.add_child(UiKit.spacer())
	var cancel := UiKit.button("Cancel", "Cancel")
	cancel.pressed.connect(close)
	buttons.add_child(cancel)
	_stamp = UiKit.button("Stamp", "Stamp")
	_stamp.custom_minimum_size = Vector2(110, 0)
	_stamp.pressed.connect(func() -> void: stamp_requested.emit(_quest_id, selected_ids()))
	buttons.add_child(_stamp)
	body.add_child(buttons)

	_update()
	open()


func selected_ids() -> Array[String]:
	var out: Array[String] = []
	for adventurer_id: String in _ticks:
		if (_ticks[adventurer_id] as CheckBox).button_pressed:
			out.append(adventurer_id)
	return out


func show_error(text: String) -> void:
	_error.text = text


## Called when the F3 overlay is turned on or off while the form is open.
func refresh_debug() -> void:
	if visible:
		_update()


func _update() -> void:
	var ids := selected_ids()
	_count.text = "%d ticked. A party is %d to %d adventurers." % [ids.size(), _party_min, _party_max]
	_stamp.disabled = ids.size() < _party_min or ids.size() > _party_max
	_debug.visible = debug_enabled
	if not debug_enabled or not fit_preview.is_valid():
		return
	if ids.is_empty():
		_debug.text = "DEBUG  tick adventurers to see the fit"
	else:
		_debug.text = "DEBUG  " + DebugText.fit_line(fit_preview.call(_quest_id, ids))

