extends Button
## One thing lying on the desk that the hand can move (desk build brief DS2;
## DR-11 to DR-14, DR-18): a piece, a resting paper or a folder. A press and
## a drag past a few pixels picks it up and carries it; letting go puts it
## down there, still moving as fast as the hand was (a throw). A press let go
## where it was pressed is a click, as `pressed` (rule 6: the click
## shortcuts stay).
##
## It only reports the hand: the desk view moves it, through the desk's
## motion, and keeps where it lies.

## The hand took it past the drag distance: it is lifted.
signal drag_started(piece: Button)
## Dragged so its corner lies at `corner` (in the parent's pixels), `seconds`
## after the last move.
signal dragged(piece: Button, corner: Vector2, seconds: float)
## Let go after a drag, `seconds` after the last move.
signal dropped(piece: Button, seconds: float)

## How far the hand moves before a press becomes a drag.
const DRAG_DISTANCE := 6.0
## How far a lifted prop rises off the desk, and how much lower its shadow falls.
const LIFT := 6.0

## The thing's key in the desk's record, "item:12", "file:a3".
var key: String = ""
## The picture, drawn at its own size, raised while lifted.
var picture: Texture2D
## Where the shadow lies under it, in its own pixels; empty for none. The
## view lengthens it in the evening (DR-20).
var shadow := Rect2()
var shadow_offset := Vector2.ZERO
## Drawn raised, its shadow lower: while the hand has it.
var lifted: bool = false:
	set(value):
		lifted = value
		queue_redraw()

var _pressed_at := Vector2.INF
var _grab := Vector2.ZERO
var _dragging: bool = false
var _was_dragged: bool = false
var _last_move_ms: int = 0


func _init(piece_key: String, texture: Texture2D, area: Vector2) -> void:
	key = piece_key
	picture = texture
	flat = true
	focus_mode = Control.FOCUS_NONE
	size = area
	custom_minimum_size = area
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var empty := StyleBoxEmpty.new()
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, empty)
	mouse_entered.connect(func() -> void: self_modulate = Color(1.12, 1.08, 1.0))
	mouse_exited.connect(func() -> void: self_modulate = Color.WHITE)


func set_picture(texture: Texture2D) -> void:
	picture = texture
	queue_redraw()


## Whether the press that ended was a drag, not a click: the `pressed` that
## follows a drag is not a click. Reading it clears it.
func take_drag() -> bool:
	var was := _was_dragged
	_was_dragged = false
	return was


func _draw() -> void:
	if shadow.has_area():
		var fall := shadow_offset + (Vector2(0, LIFT) if lifted else Vector2.ZERO)
		draw_rect(Rect2(shadow.position + fall, shadow.size), Color(0, 0, 0, 0.24 if lifted else 0.3))
	if picture != null:
		draw_texture(picture, Vector2(0, -LIFT) if lifted else Vector2.ZERO)


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		if button.pressed:
			_pressed_at = button.global_position
			_grab = button.position
			_dragging = false
			_was_dragged = false
			_last_move_ms = Time.get_ticks_msec()
		else:
			if _dragging:
				_dragging = false
				_was_dragged = true
				dropped.emit(self, _since_last_move())
			_pressed_at = Vector2.INF
		return
	var motion := event as InputEventMouseMotion
	if motion == null or _pressed_at == Vector2.INF or (motion.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
		return
	if not _dragging:
		if motion.global_position.distance_to(_pressed_at) < DRAG_DISTANCE:
			return
		_dragging = true
		drag_started.emit(self)
	var parent_control := get_parent() as Control
	var local := motion.global_position if parent_control == null \
		else parent_control.get_global_transform().affine_inverse() * motion.global_position
	dragged.emit(self, local - _grab, _since_last_move())


func _since_last_move() -> float:
	var now := Time.get_ticks_msec()
	var seconds := (now - _last_move_ms) / 1000.0
	_last_move_ms = now
	return seconds
