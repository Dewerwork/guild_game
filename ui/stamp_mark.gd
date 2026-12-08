extends Control
## A rubber-stamp mark: a bordered word in red ink, tilted, that lands with a
## thump on whatever was just stamped. It sits outside any container so its
## tilt and scale are kept.

const UiKit := preload("res://ui/ui_kit.gd")

const INK_RED := Color(0.72, 0.12, 0.10, 0.92)

var _box: PanelContainer


func _init(word: String, font_size: int = 36) -> void:
	name = "StampMark"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ring := StyleBoxFlat.new()
	ring.bg_color = Color(0, 0, 0, 0)
	ring.border_color = INK_RED
	ring.set_border_width_all(maxi(3, int(font_size / 10.0)))
	ring.set_corner_radius_all(6)
	ring.content_margin_left = font_size * 0.4
	ring.content_margin_right = font_size * 0.4
	ring.content_margin_top = font_size * 0.05
	ring.content_margin_bottom = font_size * 0.05
	_box = PanelContainer.new()
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_theme_stylebox_override("panel", ring)
	var label := Label.new()
	label.text = word
	label.add_theme_color_override("font_color", INK_RED)
	label.add_theme_font_size_override("font_size", UiKit.fs(font_size))
	label.add_theme_font_override("font", UiKit.HEADING_FONT)
	_box.add_child(label)
	add_child(_box)


## Picks a size that fits the word inside the target, within sensible limits.
static func size_for(word: String, target: Rect2) -> int:
	var by_height := target.size.y * 0.35
	var by_width := target.size.x / (maxf(1.0, word.length()) * 0.8)
	return clampi(int(minf(by_height, by_width)), 20, 42)


## Puts the mark centred on a point at once, as it was pressed before: for
## marks drawn again on a lasting paper.
func place(center: Vector2, tilt: float = -11.0) -> void:
	var box_size := _box.get_combined_minimum_size()
	_box.size = box_size
	size = box_size
	position = center - box_size / 2.0
	pivot_offset = box_size / 2.0
	rotation_degrees = tilt


## Lands the stamp centred on a point in the parent's coordinates.
## Call once the mark is in the tree, so its size can be measured.
func land(center: Vector2) -> void:
	var box_size := _box.get_combined_minimum_size()
	_box.size = box_size
	size = box_size
	position = center - box_size / 2.0
	pivot_offset = box_size / 2.0
	rotation_degrees = -11.0
	scale = Vector2(1.7, 1.7)
	modulate.a = 0.0
	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(self, "modulate:a", 1.0, 0.08)
