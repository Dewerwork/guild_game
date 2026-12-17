extends Control
## A kit (desk build brief DS5; DR-24, DR-25, DR-29, DR-30): the tools for
## one job, kept under the desk and brought up through the hatch by the
## lever. It covers the leaned-in desk, taking no click itself, and its parts
## stand where the kit lays them, in the desk's leaned-in space.
##
## A kit keeps its own work while it is down (DR-30): it is only hidden, so
## whatever it was showing comes back up as it was left. The reading kit
## (reading_kit.gd) is one; the alchemy kit is a bare one until K10 fills it;
## the book's place (DR-30a, DR-30b) is another, which stays up between kits.

const Pixel := preload("res://ui/art/pixel.gd")
const S := Pixel.SCALE

## How long a kit takes to rise, or to sink.
const RISE_SECONDS := 0.3
## How far below its place a kit starts to rise from, in art pixels.
const DEPTH := 8

## Whether it is up, or on its way up.
var is_up: bool = false
## Moves at once, as everywhere with moves skipped (SCR-7).
var skip_moves: bool = false

var _move: Tween


func _init(kit_name: String = "Kit", area: Vector2 = Vector2(1920, 756)) -> void:
	name = kit_name
	size = area
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


## A picture standing in the kit at a place, taking no click.
func add_picture(node_name: String, texture: Texture2D, at: Vector2, tip: String = "") -> TextureRect:
	var out := TextureRect.new()
	out.name = node_name
	out.texture = texture
	out.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	out.position = at
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE if tip.is_empty() else Control.MOUSE_FILTER_PASS
	out.tooltip_text = tip
	add_child(out)
	return out


## A picture that takes a click, standing in the kit (or in `into`) at a
## place: a button with no face of its own.
func plain_button(node_name: String, at: Vector2, area: Vector2, texture: Texture2D, into: Control = null) -> Button:
	var button := Button.new()
	button.name = node_name
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	button.position = at
	button.size = area
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var picture := TextureRect.new()
	picture.name = "Picture"
	picture.texture = texture
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(picture)
	(into if into != null else self).add_child(button)
	return button


## Brings the kit up through the hatch; `cut` at once. Returns once up.
func rise(cut: bool = false) -> void:
	is_up = true
	visible = true
	await _to(1.0, cut)


## Takes the kit down under the desk again, as it is; `cut` at once.
## Returns once down.
func sink(cut: bool = false) -> void:
	is_up = false
	await _to(0.0, cut)
	if not is_up:
		visible = false


## Whether it is on its way up or down.
func is_moving() -> bool:
	return _move != null and _move.is_valid() and _move.is_running()


## Up (1) or down (0), on the art grid.
var _risen: float = 0.0:
	set(value):
		_risen = value
		position.y = roundf(DEPTH * (1.0 - value)) * S
		modulate.a = value


func _to(amount: float, cut: bool = false) -> void:
	if _move != null and _move.is_valid():
		_move.kill()
	if cut or skip_moves or Input.is_key_pressed(KEY_SHIFT) or not is_inside_tree():
		_risen = amount
		return
	_move = create_tween()
	_move.tween_property(self, "_risen", amount, RISE_SECONDS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	while is_moving() and is_inside_tree():
		await get_tree().process_frame
