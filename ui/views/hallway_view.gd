extends "res://ui/views/view.gd"
## The hallway of doors (L6; HAL-1 to HAL-8, SCR-4): turned to from the desk
## with the left or right arrow, and left again with Esc or the down arrow.
## Each door has a sign over it and its name on hover. Clicking an open door
## walks to it and opens it; a shut one says why (L6-2):
##
## - the Armoury and the Cellar are open;
## - the Testing Room, the Training Yard, the Magic Room and the Infirmary are
##   shut, "Not open yet", until the rooms phases build them;
## - the guild master's office is shut, "Not to be disturbed" (GMO-2);
## - the stairs to your room are shut until L7.
##
## A door's sign can show what anyone walking past would notice (HAL-7):
## door_state() is the hook, drawn from the view functions only, and gives
## nothing until the rooms phases fill it. People going to and from the rooms
## are seen walking the hallway (HAL-8): walk_people().

signal door_chosen(room: String)

const HallwayArt := preload("res://ui/art/hallway_art.gd")
const HallPerson := preload("res://ui/hall_person.gd")
const Figures := preload("res://ui/art/figures.gd")
const UiKit := preload("res://ui/ui_kit.gd")
const Pixel := preload("res://ui/art/pixel.gd")

## Every door, in key order (1 to 8).
const ROOMS: Array[String] = ["armoury", "cellar", "testing_room", "training_yard", "magic_room", "infirmary",
	"office", "stairs"]
const NAMES := {
	"armoury": "Armoury", "cellar": "Cellar", "testing_room": "Testing Room", "training_yard": "Training Yard",
	"magic_room": "Magic Room", "infirmary": "Infirmary", "office": "Guild master's office",
	"stairs": "Stairs to your room",
}
## Why a shut door is shut.
const SHUT := {"office": "Not to be disturbed"}
const NOT_OPEN := "Not open yet"
## Signs lifted higher than their doors, so neighbours far down the hall do
## not cover each other.
const SIGN_LIFT := {"training_yard": -54.0, "stairs": -60.0}
## A sign's second line (what the door shows today) wraps at about a near
## door's width, and no sign comes nearer another than the gap.
const SIGN_WRAP := 190.0
const SIGN_GAP := 4.0

## The doors that open, this phase: the two stores (L6-2).
var open_rooms: Array[String] = ["armoury", "cellar"]
## Returns what a door's sign shows today: {"text"} or {}. See door_state().
var state_of: Callable = door_state
## Where the walk to a door swells from, on screen: the door last chosen.
var focus: Vector2 = Vector2(960, 540)
var skip_moves: bool = false

var _doors: Dictionary = {}
var _signs: Dictionary = {}
var _note: Label
var _walkers: Control
## The doors with a glow under them today (a reading in the Magic Room, R7),
## and where it is drawn.
var _glowing: Array[String] = []
var _glow: Control


func _init() -> void:
	super()
	name = "Hallway"
	back_to = "desk"
	back_move = "swing_left"
	var backdrop := TextureRect.new()
	backdrop.name = "Backdrop"
	backdrop.texture = HallwayArt.hallway()
	backdrop.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)
	_walkers = Control.new()
	_walkers.name = "Walkers"
	_walkers.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_walkers.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_walkers)
	_glow = Control.new()
	_glow.name = "DoorGlow"
	_glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.draw.connect(_draw_glow)
	add_child(_glow)
	# Drawn when the hallway is next seen: a hidden control does not draw.
	visibility_changed.connect(_glow.queue_redraw)
	for i: int in range(ROOMS.size()):
		var room := ROOMS[i]
		var door := Button.new()
		door.name = "Door_%s" % room
		door.flat = true
		door.focus_mode = Control.FOCUS_NONE
		for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			door.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		var rect := HallwayArt.door_rect(i)
		door.position = rect.position
		door.size = rect.size
		door.pressed.connect(_on_door.bind(room))
		add_child(door)
		_doors[room] = door
		var sign := UiKit.label(NAMES[room], UiKit.TEXT if room != "infirmary" else UiKit.INK,
			int(lerpf(9.0, 15.0, HallwayArt.nearness(i))))
		sign.name = "Sign_%s" % room
		sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var plank := StyleBoxFlat.new()
		plank.bg_color = Color(HallwayArt.DOOR_PAINT[room], 0.92)
		plank.border_color = Color("1e140e")
		plank.set_border_width_all(1)
		plank.set_content_margin_all(2)
		plank.content_margin_left = 5
		plank.content_margin_right = 5
		sign.add_theme_stylebox_override("normal", plank)
		add_child(sign)
		_signs[room] = sign
	_place_signs()
	_note = UiKit.label("", UiKit.TEXT, 16)
	_note.name = "DoorNote"
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.position = Vector2(660, 960)
	_note.size = Vector2(600, 42)
	_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_note)
	_update_tips({})


## Each door's room in the simulation's rooms view.
const SIM_ROOMS := {"infirmary": "infirmary", "testing_room": "testing", "training_yard": "yard", "magic_room": "magic",
	"cellar": "cellar"}


## What a door shows anyone walking past today (HAL-7): {"text", "sign"}, or
## {} for nothing. Read from the simulation's rooms view only: an exam in
## progress on the Testing Room or the Cellar, the lamp lit outside the
## Infirmary while a bed is taken, sounds from the yard, a glow under the
## Magic Room's door during a reading (R7).
static func door_state(room: String, view: Dictionary) -> Dictionary:
	var rooms: Dictionary = view.get("rooms", {})
	var row: Dictionary = rooms.get(str(SIM_ROOMS.get(room, "")), {})
	return row.get("door", {})


func show_view(view: Dictionary) -> void:
	_update_tips(view)


func is_open(room: String) -> bool:
	return open_rooms.has(room)


func door_for(room: String) -> Button:
	return _doors.get(room)


## The middle of a door on screen.
func door_centre(room: String) -> Vector2:
	var index := ROOMS.find(room)
	return HallwayArt.door_rect(index).get_center() if index >= 0 else Vector2(960, 540)


## Why a door is shut, or "" if it is open.
func shut_reason(room: String) -> String:
	if is_open(room):
		return ""
	return str(SHUT.get(room, NOT_OPEN))


## Hangs every sign over its door. The nearest doors' signs hang where
## they belong; one further down the hall that would lie over a sign already
## hung is lifted clear above it, so every sign can be read whole with every
## door's second line showing.
func _place_signs() -> void:
	var order: Array = range(ROOMS.size())
	order.sort_custom(func(a: int, b: int) -> bool:
		var za := _depth(a)
		var zb := _depth(b)
		return za < zb if not is_equal_approx(za, zb) else a < b)
	var hung: Array[Rect2] = []
	for index: int in order:
		var sign: Label = _signs[ROOMS[index]]
		sign.reset_size()
		var at := HallwayArt.sign_point(index)
		var side := int(HallwayArt.DOORS[index]["side"])
		var x := at.x - sign.size.x / 2.0 if side == 0 else (at.x if side < 0 else at.x - sign.size.x)
		var rect := Rect2(Vector2(clampf(x, 27.0, 1893.0 - sign.size.x),
			maxf(27.0, at.y + float(SIGN_LIFT.get(ROOMS[index], 0.0)))), sign.size)
		var moved := true
		while moved:
			moved = false
			for other: Rect2 in hung:
				var above := other.position.y - SIGN_GAP - rect.size.y
				if rect.grow(SIGN_GAP - 1.0).intersects(other) and above >= 27.0 and above < rect.position.y:
					rect.position.y = above
					moved = true
		sign.position = rect.position
		hung.append(rect)


## How far down the hall a door is: the stairs at its end are furthest.
func _depth(index: int) -> float:
	var door: Dictionary = HallwayArt.DOORS[index]
	return HallwayArt.FAR_Z + 1.0 if int(door["side"]) == 0 else float(door["z"][0])


## Where each sign hangs, by room, for tests.
func sign_rects() -> Dictionary:
	var out := {}
	for room: String in ROOMS:
		var sign: Label = _signs[room]
		out[room] = Rect2(sign.position, sign.size)
	return out


func _update_tips(view: Dictionary) -> void:
	var glowing: Array[String] = []
	var changed := false
	for room: String in ROOMS:
		var lines: Array[String] = [str(NAMES[room])]
		var shut := shut_reason(room)
		if not shut.is_empty():
			lines.append(shut)
		var state: Dictionary = state_of.call(room, view) if state_of.is_valid() and not view.is_empty() else {}
		if not str(state.get("text", "")).is_empty():
			lines.append(str(state["text"]))
		if str(state.get("sign", "")) == "glow":
			glowing.append(room)
		# Hover only names the door (UX-F2): what it shows anyone walking past
		# today is written on its sign, under its name (HAL-7).
		var words := str(state.get("text", ""))
		var sign: Label = _signs[room]
		var size := sign.get_theme_font_size("font_size")
		var name_wide := UiKit.BODY_FONT.get_string_size(str(NAMES[room]), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var sign_text := str(NAMES[room]) if words.is_empty() else "%s\n%s" % [NAMES[room],
			UiKit.in_lines(words, maxf(SIGN_WRAP, name_wide), size)]
		if sign.text != sign_text:
			sign.text = sign_text
			sign.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			changed = true
		(_doors[room] as Button).tooltip_text = UiKit.tip("\n".join(PackedStringArray(lines)))
	if changed:
		_place_signs()
	if glowing != _glowing:
		_glowing = glowing
		_glow.queue_redraw()


## The doors glowing underneath today, for tests.
func glowing_doors() -> Array[String]:
	return _glowing


## A line of light along the foot of each glowing door.
func _draw_glow() -> void:
	for room: String in _glowing:
		var index := ROOMS.find(room)
		var door: Dictionary = HallwayArt.DOORS[index]
		var a: Vector2
		var b: Vector2
		if int(door["side"]) == 0:
			var rect := HallwayArt.door_rect(index)
			a = Vector2(rect.position.x, rect.end.y)
			b = rect.end
		else:
			var za: float = door["z"][0]
			var zb: float = door["z"][1]
			a = Vector2(HallwayArt.wall_x(int(door["side"]), za), HallwayArt.floor_y(za)) * Pixel.SCALE
			b = Vector2(HallwayArt.wall_x(int(door["side"]), zb), HallwayArt.floor_y(zb)) * Pixel.SCALE
		_glow.draw_line(a, b, Color(0.72, 0.5, 1.0, 0.3), 12.0)
		_glow.draw_line(a + Vector2(0, -2), b + Vector2(0, -2), Color(0.85, 0.7, 1.0, 0.9), 3.0)


## Why a shut door is shut was said to whoever tried it: it is not still
## standing there when the clerk comes back.
func left() -> void:
	_note.text = ""


func _on_door(room: String) -> void:
	if not is_open(room):
		_note.text = "%s: %s." % [NAMES[room], shut_reason(room).to_lower()]
		return
	_note.text = ""
	focus = door_centre(room)
	door_chosen.emit(room)


## Shows people walking down the hallway to a room's door and, with `back`,
## back out again (HAL-8): a dispatched party fetching its kit, and in the
## rooms phases people going to and from the rooms each morning. Each person
## is {"id", "class", "condition"}.
func walk_people(people: Array, room: String, back: bool = true) -> void:
	var index := ROOMS.find(room)
	if index < 0 or skip_moves or not is_inside_tree():
		return
	var door: Dictionary = HallwayArt.DOORS[index]
	var z: float = door["z"][0]
	var target := Vector2(HallwayArt.wall_x(int(door["side"]), z) * 0.85 + HallwayArt.VX * 0.15,
		HallwayArt.floor_y(z) - 4.0) * Pixel.SCALE
	for k: int in range(people.size()):
		var row: Dictionary = people[k]
		var walker := HallPerson.new()
		walker.name = "Walker_%s" % str(row["id"])
		walker.setup(str(row["id"]), str(row["class"]), Figures.look_for(str(row["id"])), "")
		walker.condition = str(row.get("condition", "Healthy"))
		walker.show_tag = false
		walker.disabled = true
		walker.mouse_filter = Control.MOUSE_FILTER_IGNORE
		walker.place_at(Vector2(840.0 + k * 75.0, 1074.0), HallPerson.NEAR)
		_walkers.add_child(walker)
		var there := walker.walk_to(target, HallPerson.NEAR / z, k * 0.25)
		if back:
			# Back out again once they are there, from the next frame, so the walk
			# that got them there has finished.
			there.tween_callback(func() -> void:
				(func() -> void:
					if is_instance_valid(walker):
						walker.walk_to(Vector2(840.0 + k * 75.0, 1074.0), HallPerson.NEAR, 0.6).tween_callback(walker.queue_free)
				).call_deferred())
		else:
			there.tween_callback(walker.fade_out)


## Everyone walking the hallway now.
func walkers() -> Array[Node]:
	return _walkers.get_children()
