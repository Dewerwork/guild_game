extends "res://ui/desk/desk_paper.gd"
## The chit that sends someone to a room (R3; WAT-2, R3-6; R4-1): it names
## them, the room and the purpose, and the guild seal on it sends them. The
## purpose is a day in the yard or the Magic Room, or an attribute test: the
## formats that suit them, by attribute, each with its cost and time. Laid
## where the clerk is: on the desk, or in a room.

signal send_requested(adventurer_id: String, room: String, purpose: String, arg: String)

const StampBox := preload("res://ui/desk/stamp_box.gd")

## The rooms a chit can name for the day, and their words.
const ROOMS := {"yard": "the Training Yard", "magic": "the Magic Room"}

var adventurer_id: String = ""
var _room: String = ""
var _purpose: String = ""
var _arg: String = ""
var _picks: Dictionary = {}
var _tests: Dictionary = {}
var _test_rows: Dictionary = {}
var _detail: Label
var _seal: StampBox
var _error: Label


func _init() -> void:
	super(520.0)
	name = "SendChit"


## tests: the formats that suit them (Simulation.tests_for).
func open_for(adventurer: Dictionary, campaign_over: bool, tests: Array = []) -> void:
	clear_sheet()
	adventurer_id = str(adventurer["id"])
	_picks.clear()
	_tests.clear()
	_test_rows.clear()
	_room = ""
	_purpose = ""
	_arg = ""
	add_heading("Send to...")
	body.add_child(UiKit.title(str(adventurer["name"]), UiKit.INK, 17))
	var here := str(adventurer.get("room", "hall"))
	body.add_child(UiKit.wrapped("Now in %s." % (ROOMS.get(here, "the hall") if here != "infirmary" else "the Infirmary"),
		UiKit.INK_FAINT, UiKit.SMALL_SIZE))
	body.add_child(UiKit.label("For the day", UiKit.INK, UiKit.SMALL_SIZE))
	var row := UiKit.hbox(8)
	for room: String in ROOMS:
		var pick := UiKit.button(str(ROOMS[room]).trim_prefix("the ").capitalize(), "Room_%s" % room)
		pick.toggle_mode = true
		pick.disabled = room == here
		pick.tooltip_text = "They are there already." if room == here else "Spend the day in %s." % ROOMS[room]
		pick.toggled.connect(func(on: bool) -> void:
			if on:
				_choose("room", room))
		row.add_child(pick)
		_picks[room] = pick
	body.add_child(row)
	if not tests.is_empty():
		body.add_child(UiKit.label("Or a test", UiKit.INK, UiKit.SMALL_SIZE))
		var by_attribute := {}
		for test: Dictionary in tests:
			var attribute := str(test["attribute"])
			if not by_attribute.has(attribute):
				by_attribute[attribute] = []
			(by_attribute[attribute] as Array).append(test)
		for attribute: String in by_attribute:
			var line := UiKit.hbox(6)
			line.name = "Tests_%s" % attribute
			var caption := UiKit.label(attribute, UiKit.INK_FAINT, UiKit.SMALL_SIZE)
			caption.custom_minimum_size = Vector2(92, 0)
			line.add_child(caption)
			for test: Dictionary in by_attribute[attribute]:
				var id := str(test["id"])
				var pick := UiKit.button("%s, %d c" % [str(test["name"]).trim_prefix("The "), int(test["cost"])], "Test_%s" % id)
				pick.toggle_mode = true
				pick.add_theme_font_size_override("font_size", 12)
				pick.tooltip_text = "%s %s. %s, %d copper. %s proctors it, in %s." % [test["name"], str(test["text"]).trim_suffix("."),
					test["time"], int(test["cost"]), str(test["proctor"]).capitalize(), test["room_words"]]
				pick.toggled.connect(func(on: bool) -> void:
					if on:
						_choose("test", id))
				line.add_child(pick)
				_picks["test:%s" % id] = pick
				_tests[id] = test
			body.add_child(line)
			_test_rows[attribute] = line
	_detail = UiKit.wrapped("For the day, or a test. They may refuse.", UiKit.INK, UiKit.SMALL_SIZE)
	_detail.name = "ChitDetail"
	body.add_child(_detail)
	_error = UiKit.wrapped("", UiKit.INK_DANGER, UiKit.SMALL_SIZE)
	_error.visible = false
	foot.add_child(_error)
	var cancel := UiKit.button("Put away", "CancelChit")
	cancel.pressed.connect(close)
	_seal = StampBox.new("SendSeal", ["seal"], "Seal here to send them")
	_seal.custom_minimum_size = Vector2(170, 40)
	_seal.pressed_with.connect(func(_stamp: String, _at: Vector2) -> void:
		send_requested.emit(adventurer_id, _room, _purpose, _arg))
	add_buttons([cancel]).add_child(_seal)
	_seal.set_ready(false, "The campaign is over." if campaign_over else "Choose the room or the test first")
	_seal.set_meta("over", campaign_over)
	open()


## Chooses the room on the chit, for the day.
func choose_room(room: String) -> void:
	if _picks.has(room):
		(_picks[room] as Button).button_pressed = true


## Chooses a test on the chit.
func choose_test(format_id: String) -> void:
	if _picks.has("test:%s" % format_id):
		(_picks["test:%s" % format_id] as Button).button_pressed = true


## The test formats the chit lists, by id.
func test_ids() -> Array:
	return _tests.keys()


func _choose(purpose: String, what: String) -> void:
	var key := what if purpose == "room" else "test:%s" % what
	for other: String in _picks:
		if other != key:
			(_picks[other] as Button).set_pressed_no_signal(false)
	_purpose = "day" if purpose == "room" else "test"
	if purpose == "room":
		_room = what
		_arg = ""
		_detail.text = "For the day in %s. They may refuse." % ROOMS[what]
	else:
		var test: Dictionary = _tests[what]
		_room = str(test["room"])
		_arg = what
		_detail.text = "%s: %s %s, %d copper from the desk. %s proctors it, in %s. They may refuse." % [
			test["name"], test["text"], test["time"], int(test["cost"]), str(test["proctor"]).capitalize(), test["room_words"]]
	if not bool(_seal.get_meta("over", false)):
		_seal.set_ready(true)


func show_error(text: String) -> void:
	_error.text = text
	_error.visible = not text.is_empty()
