extends "res://ui/desk/desk_paper.gd"
## The chit that sends someone to a room (R3; WAT-2, R3-6): it names them,
## the room and the purpose, and the guild seal on it sends them. In R3 the
## purpose is a day in the yard or the Magic Room; later phases add theirs.
## Laid where the clerk is: on the desk, or in a room.

signal send_requested(adventurer_id: String, room: String, purpose: String)

const StampBox := preload("res://ui/desk/stamp_box.gd")

## The rooms a chit can name, and their words.
const ROOMS := {"yard": "the Training Yard", "magic": "the Magic Room"}

var adventurer_id: String = ""
var _room: String = ""
var _picks: Dictionary = {}
var _seal: StampBox
var _error: Label


func _init() -> void:
	super(460.0)
	name = "SendChit"


func open_for(adventurer: Dictionary, campaign_over: bool) -> void:
	clear_sheet()
	adventurer_id = str(adventurer["id"])
	_picks.clear()
	_room = ""
	add_heading("Send to...")
	body.add_child(UiKit.title(str(adventurer["name"]), UiKit.INK, 17))
	var here := str(adventurer.get("room", "hall"))
	body.add_child(UiKit.wrapped("Now in %s." % (ROOMS.get(here, "the hall") if here != "infirmary" else "the Infirmary"),
		UiKit.INK_FAINT, UiKit.SMALL_SIZE))
	var row := UiKit.hbox(8)
	for room: String in ROOMS:
		var pick := UiKit.button(str(ROOMS[room]).trim_prefix("the ").capitalize(), "Room_%s" % room)
		pick.toggle_mode = true
		pick.disabled = room == here
		pick.tooltip_text = "They are there already." if room == here else "Spend the day in %s." % ROOMS[room]
		pick.toggled.connect(func(on: bool) -> void:
			if on:
				_choose(room))
		row.add_child(pick)
		_picks[room] = pick
	body.add_child(row)
	body.add_child(UiKit.wrapped("For the day. They may refuse.", UiKit.INK, UiKit.SMALL_SIZE))
	_error = UiKit.wrapped("", UiKit.INK_DANGER, UiKit.SMALL_SIZE)
	_error.visible = false
	foot.add_child(_error)
	var cancel := UiKit.button("Put away", "CancelChit")
	cancel.pressed.connect(close)
	_seal = StampBox.new("SendSeal", ["seal"], "Seal here to send them")
	_seal.custom_minimum_size = Vector2(170, 40)
	_seal.pressed_with.connect(func(_stamp: String, _at: Vector2) -> void:
		send_requested.emit(adventurer_id, _room, "day"))
	add_buttons([cancel]).add_child(_seal)
	_seal.set_ready(false, "The campaign is over." if campaign_over else "Choose the room first")
	_seal.set_meta("over", campaign_over)
	open()


## Chooses the room on the chit.
func choose_room(room: String) -> void:
	if _picks.has(room):
		(_picks[room] as Button).button_pressed = true


func _choose(room: String) -> void:
	_room = room
	for other: String in _picks:
		if other != room:
			(_picks[other] as Button).set_pressed_no_signal(false)
	if not bool(_seal.get_meta("over", false)):
		_seal.set_ready(true)


func show_error(text: String) -> void:
	_error.text = text
	_error.visible = not text.is_empty()
