extends Control
## The lever at the desk's right end (desk build brief DS5; DR-26, DR-27,
## DR-31): a brass plate with three engraved stops, Desk at the front,
## Reading in the middle and Alchemy at the back, and a handle that clunks
## into its notch with a small bell. The handle is dragged to a stop, or a
## stop's name clicked, or a key pressed at the desk: D, R or A (DB-9), and
## the player sees it move.
##
## A stop whose switch is off has a pin in its notch (DB-10): the handle
## stops short of it and goes back, and the stop's hover says why. There is
## no lesson for the lever (DB-13): the hover names each stop and its key.
##
## It only moves its handle and says where it went (`moved`): what a stop
## brings up, the hatch and the kits, is Main's.

## The handle has come to rest at a new stop.
signal moved(stop: String)
## The handle stopped short of a pinned stop.
signal refused(stop: String, why: String)

const KitArt := preload("res://ui/art/kit_art.gd")
const Pixel := preload("res://ui/art/pixel.gd")
const UiKit := preload("res://ui/ui_kit.gd")
const S := Pixel.SCALE

## The stops, from the front of the plate to the back.
const STOPS: Array[String] = ["desk", "reading", "alchemy"]
const NAMES := {"desk": "Desk", "reading": "Reading", "alchemy": "Alchemy"}
const KEYS := {"desk": "D", "reading": "R", "alchemy": "A"}
## How long the handle takes from one notch to the next.
const NOTCH_SECONDS := 0.12
## How far toward a pinned stop the handle gets before the pin stops it.
const SHORT := 8 * S
## How far the hand moves before a press on the handle becomes a drag.
const DRAG_DISTANCE := 6.0

## The stop the handle rests at, or is on its way to.
var stop: String = "desk"
## The stops pinned, each with why, a few words for the hover:
## {"alchemy": "no kit yet"}.
var pins: Dictionary = {}
## Moves at once, as everywhere with moves skipped (SCR-7).
var skip_moves: bool = false
var handle: TextureRect

var _plate: TextureRect
var _stops: Dictionary = {}
var _pins: Dictionary = {}
var _move: Tween
var _pressed_at := Vector2.INF
var _grab := 0.0
var _dragging: bool = false
var _sound: AudioStreamPlayer


func _init() -> void:
	name = "Lever"
	size = Vector2(KitArt.PLATE) * S
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate = TextureRect.new()
	_plate.name = "Plate"
	_plate.texture = KitArt.lever_plate()
	_plate.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_plate)
	for each: String in STOPS:
		var button := Button.new()
		button.name = "Stop_%s" % each
		button.flat = true
		button.focus_mode = Control.FOCUS_NONE
		for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		button.position = Vector2(0, (int(KitArt.NOTCHES[each]) - 8) * S)
		button.size = Vector2(size.x, 16 * S)
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.pressed.connect(func() -> void: move_to(each))
		add_child(button)
		_stops[each] = button
		var pin := TextureRect.new()
		pin.name = "Pin_%s" % each
		pin.texture = KitArt.pin()
		pin.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pin.position = Vector2((KitArt.SLOT_X - 2) * S, (int(KitArt.NOTCHES[each]) - 3) * S)
		pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pin.visible = false
		add_child(pin)
		_pins[each] = pin
	handle = TextureRect.new()
	handle.name = "LeverHandle"
	handle.texture = KitArt.lever_handle()
	handle.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	handle.mouse_filter = Control.MOUSE_FILTER_STOP
	handle.mouse_default_cursor_shape = Control.CURSOR_DRAG
	handle.position = Vector2(S, handle_y(stop))
	handle.gui_input.connect(_on_handle_input)
	add_child(handle)
	_sound = AudioStreamPlayer.new()
	_sound.stream = _clunk_sound()
	_sound.volume_db = -12.0
	add_child(_sound)
	_tips()


## Where the handle's top lies, in the lever's pixels, resting at a stop.
static func handle_y(at: String) -> float:
	return (int(KitArt.NOTCHES[at]) - 5) * S


## The stop nearest a place of the handle's top.
static func nearest(y: float) -> String:
	var best := "desk"
	for each: String in STOPS:
		if absf(handle_y(each) - y) < absf(handle_y(best) - y):
			best = each
	return best


## Pins the stops whose switch is off, each with why, and takes the pins out
## of the rest.
func set_pins(new_pins: Dictionary) -> void:
	pins = new_pins.duplicate()
	for each: String in STOPS:
		(_pins[each] as Control).visible = pins.has(each)
	_tips()


## The stop's hover: its name and key, and why it is pinned (DB-10, DB-13).
func stop_tip(at: String) -> String:
	var text := "%s (%s)" % [NAMES[at], KEYS[at]]
	if pins.has(at):
		text += ": pinned, %s" % pins[at]
	return UiKit.tip(text)


func _tips() -> void:
	for each: String in STOPS:
		(_stops[each] as Control).tooltip_text = stop_tip(each)
	handle.tooltip_text = "The lever: %s. Keys D, R and A" % NAMES[stop]


## Moves the handle to a stop, as the hand would: it clunks into the notch
## and `moved` says so. A pinned stop stops it short, and it goes back
## (`refused`). Returns whether it went.
func move_to(to: String) -> bool:
	if not STOPS.has(to):
		return false
	if pins.has(to):
		_bump(to)
		refused.emit(to, str(pins[to]))
		return false
	if to == stop:
		_slide(to)
		return true
	stop = to
	_slide(to)
	_tips()
	moved.emit(to)
	return true


## Shows the handle at a stop without saying so: after a campaign is read
## back, or when the desk is left with a kit up.
func show_stop(to: String) -> void:
	stop = to
	if _move != null and _move.is_valid():
		_move.kill()
	handle.position.y = handle_y(to)
	_tips()


## Whether the handle is on its way.
func is_moving() -> bool:
	return _move != null and _move.is_valid() and _move.is_running()


func _cut() -> bool:
	return skip_moves or Input.is_key_pressed(KEY_SHIFT) or not is_inside_tree()


## The handle slides to a stop and clunks into it.
func _slide(to: String) -> void:
	if _move != null and _move.is_valid():
		_move.kill()
	var target := handle_y(to)
	if is_equal_approx(handle.position.y, target):
		return
	if _cut():
		handle.position.y = target
		_clunk()
		return
	var notches := absf(target - handle.position.y) / absf(handle_y("desk") - handle_y("reading"))
	_move = create_tween()
	_move.tween_property(handle, "position:y", target, NOTCH_SECONDS * maxf(notches, 0.5)) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_move.tween_callback(_clunk)


## Toward a pinned stop and back: the pin stops it short.
func _bump(toward: String) -> void:
	if _cut():
		return
	if _move != null and _move.is_valid():
		_move.kill()
	var home := handle_y(stop)
	var short := home + signf(handle_y(toward) - home) * SHORT
	_move = create_tween()
	_move.tween_property(handle, "position:y", short, NOTCH_SECONDS * 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_move.tween_property(handle, "position:y", home, NOTCH_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _clunk() -> void:
	if _sound.is_inside_tree() and not skip_moves:
		_sound.play()


## A press and a drag past a few pixels carries the handle along its slot;
## let go, it goes to the nearest stop.
func _on_handle_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.button_index == MOUSE_BUTTON_LEFT:
		handle.accept_event()
		if click.pressed:
			_pressed_at = click.global_position
			_grab = click.position.y
			_dragging = false
		else:
			if _dragging:
				handle.texture = KitArt.lever_handle()
				var to := nearest(handle.position.y)
				if to == stop or not move_to(to):
					_slide(stop)
			_pressed_at = Vector2.INF
			_dragging = false
		return
	var drag := event as InputEventMouseMotion
	if drag == null or _pressed_at == Vector2.INF:
		return
	handle.accept_event()
	if not _dragging and drag.global_position.distance_to(_pressed_at) < DRAG_DISTANCE:
		return
	if not _dragging:
		_dragging = true
		if _move != null and _move.is_valid():
			_move.kill()
		handle.texture = KitArt.lever_handle(true)
	var y := handle.position.y + drag.position.y - _grab
	handle.position.y = roundf(clampf(y, handle_y("alchemy"), handle_y("desk")) / S) * S


## The clunk, for whatever else seats with one (the gauge, QS5).
static func clunk_sound() -> AudioStreamWAV:
	return _clunk_sound()


## A clunk into the notch and a small bell after it, made in code.
static func _clunk_sound() -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * 0.35)
	var data := PackedByteArray()
	data.resize(count * 2)
	var noise := RandomNumberGenerator.new()
	noise.seed = 27
	for i: int in range(count):
		var time := float(i) / rate
		var thud := (sin(TAU * 110.0 * time) * 0.7 + (noise.randf() - 0.5) * 0.5) * exp(-time * 40.0)
		var ring := 0.0
		if time > 0.04:
			var late := time - 0.04
			ring = (sin(TAU * 1760.0 * late) * 0.5 + sin(TAU * 3520.0 * late) * 0.15) * exp(-late * 12.0) * 0.4
		data.encode_s16(i * 2, int(clampf((thud + ring) * 0.6, -1.0, 1.0) * 32767.0))
	var sound := AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = rate
	sound.data = data
	return sound
