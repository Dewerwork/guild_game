extends Control
## The tone dial (UXD-11): a small brass dial printed into the question
## sheet's head, with a mark for each way of asking round its face and a
## pointer. Clicking it turns the pointer to the next mark; a right click
## turns it back. A mark can be clicked too. It keeps its setting between
## conversations.

signal approach_changed(approach: String)

const UiKit := preload("res://ui/ui_kit.gd")
const P := preload("res://ui/art/palette.gd")

const SIZE := Vector2(174, 96)
const HUB := Vector2(87, 66)
const RADIUS := 24.0
const TURN_SECONDS := 0.12

## The approach the pointer is on.
var approach: String = "warm":
	set(value):
		approach = value
		_show()
var disabled: bool = false:
	set(value):
		disabled = value
		for mark: Button in _marks.values():
			mark.disabled = value

var _ids: Array[String] = []
var _marks: Dictionary = {}
var _angle: float = -PI / 2.0
var _turn: Tween


func _init() -> void:
	name = "Approaches"
	custom_minimum_size = SIZE
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tooltip_text = "How you ask. Click to turn."


## The marks round the face: [{"id", "label"}], in order. None hides the dial.
func set_approaches(approaches: Array) -> void:
	var ids: Array[String] = []
	for entry: Variant in approaches:
		ids.append(str(entry["id"]))
	visible = not ids.is_empty()
	if ids == _ids:
		return
	_ids = ids
	for mark: Button in _marks.values():
		mark.queue_free()
	_marks.clear()
	for i: int in range(approaches.size()):
		var id := str(approaches[i]["id"])
		var mark := Button.new()
		mark.name = "Approach_%s" % id
		mark.text = str(approaches[i]["label"])
		mark.flat = true
		mark.focus_mode = Control.FOCUS_NONE
		mark.add_theme_font_override("font", UiKit.BODY_FONT)
		mark.add_theme_font_size_override("font_size", 18)
		for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
			mark.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		mark.pressed.connect(func() -> void: turn_to(id))
		add_child(mark)
		_marks[id] = mark
		var at := HUB + Vector2.from_angle(_angle_of(i)) * (RADIUS + 9.0)
		var wide := mark.get_combined_minimum_size()
		# A mark stands outside the face, on the side its angle points to.
		var lean := cos(_angle_of(i))
		mark.position = Vector2(at.x - wide.x * (0.5 - 0.5 * lean), at.y - wide.y * (1.0 if absf(lean) < 0.3 else 0.6)).round()
		mark.size = wide
	if not _ids.has(approach) and not _ids.is_empty():
		approach = _ids[0]
	_angle = _angle_of(maxi(0, _ids.find(approach)))
	_show()


## Turns the pointer to a mark, and says so.
func turn_to(id: String) -> void:
	if disabled or not _ids.has(id) or id == approach:
		return
	approach = id
	approach_changed.emit(id)


func _angle_of(index: int) -> float:
	if _ids.size() <= 1:
		return -PI / 2.0
	return lerpf(-PI * 0.86, -PI * 0.14, float(index) / float(_ids.size() - 1))


func _show() -> void:
	for id: String in _marks:
		var on: bool = id == approach
		var mark := _marks[id] as Button
		for colour: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			mark.add_theme_color_override(colour, UiKit.HAND_INK if on else UiKit.PRINT_FADED)
	var target := _angle_of(maxi(0, _ids.find(approach)))
	if _turn != null:
		_turn.kill()
	if is_inside_tree() and is_visible_in_tree():
		_turn = create_tween()
		_turn.tween_method(func(angle: float) -> void:
			_angle = angle
			queue_redraw(), _angle, target, TURN_SECONDS)
	else:
		_angle = target
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or disabled or _ids.is_empty():
		return
	var step := 1 if click.button_index == MOUSE_BUTTON_LEFT else -1 if click.button_index == MOUSE_BUTTON_RIGHT else 0
	if step == 0:
		return
	turn_to(_ids[posmod(_ids.find(approach) + step, _ids.size())])
	accept_event()


func _draw() -> void:
	# A brass face in whole 3-pixel steps, a dark rim, a tick for each mark.
	draw_circle(HUB, RADIUS + 3.0, P.BRASS_0)
	draw_circle(HUB, RADIUS, P.BRASS_1)
	draw_circle(HUB + Vector2(-3, -3), RADIUS - 9.0, P.BRASS_2)
	draw_circle(HUB, RADIUS - 12.0, P.BRASS_1)
	for i: int in range(_ids.size()):
		var out := Vector2.from_angle(_angle_of(i))
		draw_line(HUB + out * (RADIUS - 6.0), HUB + out * (RADIUS + 3.0), P.WOOD_0, 3.0)
	var point := Vector2.from_angle(_angle)
	draw_line(HUB - point * 6.0, HUB + point * (RADIUS - 3.0), P.WOOD_0, 6.0)
	draw_line(HUB, HUB + point * (RADIUS - 6.0), P.RED_1, 2.0)
	draw_circle(HUB, 4.5, P.WOOD_0)
