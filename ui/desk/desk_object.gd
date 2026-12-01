extends Button
## One thing on the desk (DSK-2, DSK-3): a painted picture, readouts in ink on
## or beside it, hover text that names it, and a click. Readouts come from the
## simulation's view only, and show without clicking, so nothing the top bar
## and the panels showed at a glance is lost.

const UiKit := preload("res://ui/ui_kit.gd")

var picture: TextureRect


func _init(node_name: String, at: Vector2, area: Vector2) -> void:
	name = node_name
	flat = true
	focus_mode = Control.FOCUS_NONE
	position = at
	size = area
	custom_minimum_size = area
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var empty := StyleBoxEmpty.new()
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, empty)
	picture = TextureRect.new()
	picture.name = "Picture"
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.stretch_mode = TextureRect.STRETCH_KEEP
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(picture)
	# A little warmth under the pointer, so it reads as something to pick up.
	mouse_entered.connect(func() -> void: picture.modulate = Color(1.12, 1.08, 1.0))
	mouse_exited.connect(func() -> void: picture.modulate = Color.WHITE)


func set_picture(texture: Texture2D) -> void:
	picture.texture = texture


## A readout in ink at `at` inside the object, `width` wide. It wraps when
## `wrap` is set, so a long line is never cut off.
func ink(label_name: String, at: Vector2, width: float, font_size: int = 13, color: Color = UiKit.INK,
		wrap: bool = false) -> Label:
	var label := UiKit.label("", color, font_size)
	label.name = label_name
	label.position = at
	label.custom_minimum_size = Vector2(width, 0)
	label.size = Vector2(width, 0)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(label)
	return label
