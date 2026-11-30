extends Control
## The haggle's bar, after Potion Craft: a strip of paper with zones inked on
## it, and a needle that sweeps back and forth across it while a strike is
## due. Click it, or press Space, to stop the needle. The narrow red zone wins
## the most; the wide amber ones win a little; anywhere else is a miss.
##
## The needle moves on screen time and uses none of the simulation's random
## numbers; only where it stopped goes to the simulation. Reads only the
## haggle's public view.

signal struck(at: int)

const UiKit := preload("res://ui/ui_kit.gd")
## Where the needle can stop, in thousandths of the bar, as the simulation counts it.
const BAR := 1000

var zones: Array = []
## How long the needle takes to cross the bar, in milliseconds.
var sweep_ms: int = 1400
## True while a strike is due and the needle is moving.
var active: bool = false
## Where the last strike landed, or -1.
var last_at: int = -1
## Where the needle is now, 0 to BAR.
var needle: float = 0.0

var _direction: float = 1.0


func _init() -> void:
	name = "HaggleBar"
	custom_minimum_size = Vector2(0, 38)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	tooltip_text = "Click, or press Space, to stop the needle. The red zone wins the most."
	set_process(false)


## Shows a haggle: its zones, and a moving needle while a strike is due.
func show_haggle(haggle: Dictionary) -> void:
	zones = haggle.get("zones", [])
	sweep_ms = maxi(100, int(haggle.get("sweep_ms", 1400)))
	last_at = int(haggle.get("last_at", -1))
	var due := str(haggle.get("phase", "")) == "strike"
	if due and not active:
		needle = 0.0
		_direction = 1.0
	active = due
	set_process(active)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if active else Control.CURSOR_ARROW
	queue_redraw()


## Stops the needle at `at`. The click and Space come here; tests call it directly.
func strike_at(at: int) -> void:
	if not active:
		return
	active = false
	set_process(false)
	last_at = clampi(at, 0, BAR)
	queue_redraw()
	struck.emit(last_at)


func _process(delta: float) -> void:
	needle += _direction * float(BAR) * delta * 1000.0 / float(sweep_ms)
	if needle >= BAR:
		needle = BAR - (needle - BAR)
		_direction = -1.0
	elif needle <= 0.0:
		needle = -needle
		_direction = 1.0
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if active and click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		strike_at(roundi(needle))
		accept_event()


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if active and is_visible_in_tree() and key != null and key.pressed and not key.echo and key.keycode == KEY_SPACE:
		strike_at(roundi(needle))
		get_viewport().set_input_as_handled()


func _draw() -> void:
	var track := Rect2(Vector2(0, 7), Vector2(size.x, size.y - 14))
	draw_rect(track, UiKit.PAPER_DARK)
	for zone: Variant in zones:
		var from := _x(int(zone["from"]), track)
		var to := _x(int(zone["to"]), track)
		var big := str(zone["kind"]) == "big"
		var color := Color(UiKit.STAMP_RED, 0.8) if big else Color(UiKit.INK_WARN, 0.4)
		draw_rect(Rect2(from, track.position.y, maxf(2.0, to - from), track.size.y), color)
	for tick: int in range(1, 10):
		var x := _x(tick * 100, track)
		draw_line(Vector2(x, track.end.y - 4), Vector2(x, track.end.y), Color(UiKit.INK, 0.3), 1.0)
	draw_rect(track, Color(UiKit.INK, 0.55), false, 2.0)
	if last_at >= 0 and not active:
		var x := _x(last_at, track)
		draw_line(Vector2(x, 2), Vector2(x, size.y - 2), Color(UiKit.INK, 0.45), 2.0)
	if active:
		var x := _x(roundi(needle), track)
		draw_line(Vector2(x, 1), Vector2(x, size.y - 1), UiKit.INK, 3.0)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 6, 0), Vector2(x + 6, 0), Vector2(x, 8)]), UiKit.INK)


func _x(at: int, track: Rect2) -> float:
	return track.position.x + track.size.x * float(at) / float(BAR)
