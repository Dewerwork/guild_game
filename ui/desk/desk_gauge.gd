extends Control
## The gauge at the desk (quest slip brief QS5; QD-5, QD-6): a brass dial
## that rises out of a slot in the desk's back edge, behind the job's slip,
## once the view has leaned in over it, and sinks again before the view
## levels or whenever the slip is put out of the way. Its needle stands over
## a band from red at the left to green at the right at how much of what the
## job asks the party row meets (QB-1), and a window for each line of the
## slip shows how that line is covered (QB-3): green met, yellow short with
## a pip for each level short, red nobody, grey a level not given, cream a
## line not yet written, hatched on their word alone, a closed shutter where
## there is no line.
##
## It reads only what Simulation.cover_view gives (show_cover()), as Main
## passes it, and changes nothing: no click on it reaches anything behind
## it. Its words are hovers only (QB-6), from the view: each window its
## line's, the dial its levels met. With moves skipped, or Shift held, every
## move is a cut.

const GaugeArt := preload("res://ui/art/gauge_art.gd")
const Lever := preload("res://ui/desk/lever.gd")
const Pixel := preload("res://ui/art/pixel.gd")
const UiKit := preload("res://ui/ui_kit.gd")
const S := Pixel.SCALE

## The gauge on screen.
const SIZE := Vector2(GaugeArt.SIZE) * S
## How high it can stand over its foot: the overshoot as it rises (QB-17).
const OVERSHOOT := 2 * S
const RISE_SECONDS := 0.35
const SINK_SECONDS := 0.25
const NEEDLE_SECONDS := 0.3
## How far past its new angle the needle swings before it settles.
const NEEDLE_PAST := 3.0
const TURN_SECONDS := 0.12

## Moves at once, as everywhere with moves skipped (SCR-7).
var skip_moves: bool = false

var _body: TextureRect
var _needle: TextureRect
var _panel: TextureRect
var _dial: Control
var _windows: Array[Control] = []
## What each window shows now, by its texture key, and its hover.
var _shown_keys: Array[String] = []
## The needle's angle as drawn, and where it is going.
var _drawn_angle: float = GaugeArt.REST
var _angle: float = GaugeArt.REST
## Whether it stands up out of the slot, or is on its way up.
var _up: bool = false
## Whether there is anything to measure: a cover was given.
var _has_cover: bool = false
## The cover as last shown, so the same cover is not drawn again.
var _cover_shown: Variant = null
var _move: Tween
var _swing: Tween
var _clunk: AudioStreamPlayer
var _click: AudioStreamPlayer


func _init() -> void:
	name = "DeskGauge"
	size = SIZE
	custom_minimum_size = SIZE
	# A click on the gauge does nothing, and is not passed on (QS5).
	mouse_filter = Control.MOUSE_FILTER_STOP
	_body = _picture("Body", GaugeArt.texture("body"))
	_needle = _picture("Needle", GaugeArt.texture("needle:%d" % roundi(GaugeArt.REST)))
	_panel = _picture("Panel", GaugeArt.texture("panel"))
	# The face takes the dial's hover.
	_dial = Control.new()
	_dial.name = "Dial"
	_dial.position = Vector2(GaugeArt.CENTRE.x - 51, GaugeArt.CENTRE.y - 51) * S
	_dial.size = Vector2(102, 51) * S
	_dial.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_dial)
	_lay_windows(0)
	# Down in its slot until there is a job to measure.
	position.y = _down_y()
	visible = false
	_clunk = AudioStreamPlayer.new()
	_clunk.stream = Lever.clunk_sound()
	_clunk.pitch_scale = 0.7
	_clunk.volume_db = -14.0
	add_child(_clunk)
	_click = AudioStreamPlayer.new()
	_click.stream = _click_sound()
	_click.volume_db = -20.0
	add_child(_click)


func _picture(node_name: String, picture: Texture2D) -> TextureRect:
	var shown := TextureRect.new()
	shown.name = node_name
	shown.texture = picture
	shown.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	shown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shown.size = SIZE
	add_child(shown)
	return shown


## Only the gauge's own picture takes a click, not the clear corners round
## its dial.
func _has_point(point: Vector2) -> bool:
	var art := Vector2i((point / S).floor())
	if art.x < 0 or art.y < 0 or art.x >= GaugeArt.SIZE.x or art.y >= GaugeArt.SIZE.y:
		return false
	return GaugeArt.body_image().get_pixelv(art).a > 0.0 or GaugeArt.panel_image().get_pixelv(art).a > 0.0


# --- What it shows -------------------------------------------------------------------

## Shows the party row's cover (Simulation.cover_view): the needle at its
## levels met, a window for each line. {} with the puzzle off, or no job:
## nothing to measure, and the gauge does not rise. The windows turn first,
## then the needle swings, unless `skip`. The same cover changes nothing.
func show_cover(cover: Dictionary, skip: bool = false) -> void:
	if _cover_shown != null and cover.hash() == int(_cover_shown):
		return
	_cover_shown = cover.hash()
	_has_cover = not cover.is_empty()
	var lines: Array = cover.get("lines", [])
	var gauge: Dictionary = cover.get("gauge", {})
	var levels := int(gauge.get("levels", 0))
	_angle = GaugeArt.REST if levels <= 0 else GaugeArt.angle_for(float(gauge.get("covered", 0)) / levels)
	_dial.tooltip_text = UiKit.tip(str(gauge.get("dial", "")))
	var cut := skip or _cut()
	if GaugeArt.window_rects(lines.size()).size() != _windows.size():
		_lay_windows(lines.size())
		cut = true
	var cap := int(gauge.get("cap", 3))
	var turned := false
	for k: int in range(_windows.size()):
		var window := _windows[k]
		var wide := int(window.size.x / S)
		var key := "shutter:%d" % wide
		var hover := ""
		if k < lines.size():
			var line: Dictionary = lines[k]
			key = GaugeArt.window_key(wide, str(line.get("tag_id", "")), str(line.get("state", "empty")),
				int(line.get("short", 0)), bool(line.get("unproven", false)), cap)
			hover = UiKit.tip(str(line.get("window", "")))
		window.tooltip_text = hover
		window.mouse_filter = Control.MOUSE_FILTER_IGNORE if hover.is_empty() else Control.MOUSE_FILTER_PASS
		if key != _shown_keys[k]:
			_shown_keys[k] = key
			_turn(window, key, cut)
			turned = true
	if not turned or cut:
		_swing_to(_angle, cut)
	else:
		if _click.is_inside_tree() and not skip_moves:
			_click.play()
		get_tree().create_timer(TURN_SECONDS).timeout.connect(func() -> void: _swing_to(_angle, false))


## The windows for this many lines, all shuttered.
func _lay_windows(lines: int) -> void:
	for window: Control in _windows:
		remove_child(window)
		window.queue_free()
	_windows.clear()
	_shown_keys.clear()
	var rects := GaugeArt.window_rects(lines)
	for k: int in range(rects.size()):
		var window := Control.new()
		window.name = "Window%d" % k
		window.position = Vector2(rects[k].position) * S
		window.size = Vector2(rects[k].size) * S
		window.clip_contents = true
		window.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var plate := TextureRect.new()
		plate.name = "Plate"
		plate.texture = GaugeArt.texture("shutter:%d" % rects[k].size.x)
		plate.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		window.add_child(plate)
		add_child(window)
		_windows.append(window)
		_shown_keys.append("shutter:%d" % rects[k].size.x)


## A window turns to a new plate: it slides down over the old one.
func _turn(window: Control, key: String, cut: bool) -> void:
	var plate := TextureRect.new()
	plate.texture = GaugeArt.texture(key)
	plate.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var old: Array[Node] = window.get_children()
	for each: Node in old:
		each.name = "Old"
	plate.name = "Plate"
	window.add_child(plate)
	if cut:
		for each: Node in old:
			window.remove_child(each)
			each.queue_free()
		return
	plate.position.y = -window.size.y
	var slide := create_tween()
	slide.tween_property(plate, "position:y", 0.0, TURN_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	slide.tween_callback(func() -> void:
		for each: Node in old:
			if is_instance_valid(each):
				each.queue_free())


## The needle swings to an angle, past it by a little and back, or is set
## there at once.
func _swing_to(target: float, cut: bool) -> void:
	if _swing != null and _swing.is_valid():
		_swing.kill()
	if cut or is_equal_approx(_drawn_angle, target):
		_draw_needle(target)
		return
	var past := target + NEEDLE_PAST * signf(target - _drawn_angle)
	_swing = create_tween()
	_swing.tween_method(_draw_needle, _drawn_angle, past, NEEDLE_SECONDS * 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_swing.tween_method(_draw_needle, past, target, NEEDLE_SECONDS * 0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## The needle drawn at an angle, at the whole degree nearest it.
func _draw_needle(degrees: float) -> void:
	_drawn_angle = degrees
	_needle.texture = GaugeArt.texture("needle:%d" % roundi(degrees))


# --- Up and down ---------------------------------------------------------------------

## Whether it stands up out of the slot, or is on its way up.
func is_up() -> bool:
	return _up


## Whether it is rising or sinking.
func is_moving() -> bool:
	return _move != null and _move.is_valid() and _move.is_running()


## Whether there is anything for it to measure.
func has_cover() -> bool:
	return _has_cover


## Rises out of the slot: 100 art rows, easing out, 2 past and back, and a
## soft clunk as it seats (QB-17). Nothing to measure, it stays down.
func rise(skip: bool = false) -> void:
	if _up or not _has_cover:
		return
	_up = true
	_go_to(_up_y(), skip, true)


## Sinks back into the slot. Returns once down.
func sink(skip: bool = false) -> void:
	if not _up and not is_moving():
		return
	_up = false
	_go_to(_down_y(), skip, false)
	while is_moving() and is_inside_tree():
		await get_tree().process_frame


## Where it stands in its holder, up and down: the holder is as tall as the
## gauge and its overshoot, its foot at the desk's back edge.
func _up_y() -> float:
	return OVERSHOOT


func _down_y() -> float:
	return SIZE.y + OVERSHOOT


func _go_to(y: float, skip: bool, rising: bool) -> void:
	if _move != null and _move.is_valid():
		_move.kill()
	_move = null
	if skip or _cut():
		position.y = y
		visible = rising
		return
	visible = true
	_move = create_tween()
	if rising:
		_move.tween_property(self, "position:y", y - OVERSHOOT, RISE_SECONDS * 0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_move.tween_property(self, "position:y", y, RISE_SECONDS * 0.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_move.tween_callback(func() -> void:
			if _clunk.is_inside_tree() and not skip_moves:
				_clunk.play())
	else:
		_move.tween_property(self, "position:y", y, SINK_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_move.tween_callback(func() -> void: visible = false)


func _cut() -> bool:
	return skip_moves or Input.is_key_pressed(KEY_SHIFT) or not is_inside_tree()


# --- For tests and the guide ---------------------------------------------------------

## Where the needle is going, in degrees counted from the right, upward.
func angle() -> float:
	return _angle


## Where the needle is drawn now.
func drawn_angle() -> float:
	return _drawn_angle


## The windows, left to right.
func windows() -> Array[Control]:
	return _windows


## What a window shows: its plate's key (GaugeArt.window_key, or
## "shutter:<width>").
func window_key(k: int) -> String:
	return _shown_keys[k]


## A small click as a window turns, made in code.
static func _click_sound() -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * 0.05)
	var data := PackedByteArray()
	data.resize(count * 2)
	var noise := RandomNumberGenerator.new()
	noise.seed = 41
	for i: int in range(count):
		var time := float(i) / rate
		var tick := (sin(TAU * 2400.0 * time) * 0.4 + (noise.randf() - 0.5) * 0.6) * exp(-time * 120.0)
		data.encode_s16(i * 2, int(clampf(tick * 0.6, -1.0, 1.0) * 32767.0))
	var sound := AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = rate
	sound.data = data
	return sound
