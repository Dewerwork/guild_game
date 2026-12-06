extends Button
## One person in the hall: an adventurer, or a townsperson bringing in a slip.
## Drawn from the pixel-art figures at one of two sizes: small out in the hall,
## and twice as big up close at the counter. They breathe, blink, and walk.
## Adventurers can be clicked to open their file.

const Figures := preload("res://ui/art/figures.gd")
const UiKit := preload("res://ui/ui_kit.gd")

## Screen pixels per art pixel out in the hall, and up close at the counter.
const FAR := 6.0
const NEAR := 9.0
## Screen pixels per second when walking.
const WALK_SPEED := 285.0

var person_id: String = ""
var figure: String = "Fighter"
var look: int = 0
var condition: String = "Healthy"
## How their injury is drawn: a look from Conditions.LOOKS, or "" to draw
## the condition itself.
var drawn: String = ""
## Screen pixels per art pixel. Changing it keeps the feet where they are.
var art_scale: float = FAR:
	set(value):
		art_scale = value
		_place()
## Where the person's feet are, in the hall's screen pixels.
var feet: Vector2 = Vector2.ZERO:
	set(value):
		feet = value
		_place()
## Whether the name tag shows. It only ever shows out in the hall.
## The name shows only under the pointer (UX-A3), or while it is held up,
## as it is for whoever's option tags are open.
var tag_on_hover: bool = true:
	set(value):
		tag_on_hover = value
		_update_tag()
var tag_held: bool = false:
	set(value):
		tag_held = value
		_update_tag()
var show_tag: bool = true:
	set(value):
		show_tag = value
		_update_tag()

## Where the person is standing or heading, and at what size.
var goal: Vector2 = Vector2.ZERO
var goal_scale: float = FAR

var _sprite: TextureRect
var _tag: Label
## A small speech mark over their head when they have something to tell.
var _word: Label
var has_word: bool = false
## Turned to look left: the outgoing clerk, facing what she points at.
var faces_left: bool = false:
	set(value):
		faces_left = value
		if _sprite != null:
			_sprite.flip_h = value
## At the counter, a small word under their name: why they are there
## ("Wants work"), or a mood once seen. "" for none. The hall draws it, above
## everyone at the counter, so a neighbour never covers it.
var counter_word: String = ""
var counter_color: Color = Color(0.957, 0.918, 0.835)
## The name on their tag.
var name_on_tag: String = ""
var _clock: float = 0.0
var _next_blink: float = 0.0
var _blink_left: float = 0.0
var _walking: bool = false
var _tween: Tween
var _hovered: bool = false
## Asked whether someone further off is drawn under a point of this figure
## (the figure, the point on screen): if so the click is theirs. Set by the
## hall, where a figure up close at the counter stands in front of the seats.
var yields_to: Callable
## How much of a figure counts as in sight when someone stands in front of
## them: the head and chest, as the rest is behind a table.
const IN_SIGHT := 0.6


func _init() -> void:
	flat = true
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_sprite = TextureRect.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sprite.stretch_mode = TextureRect.STRETCH_SCALE
	_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sprite)

	_tag = Label.new()
	_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Hidden while a speech bubble covers it (UX-C5).
	_tag.add_to_group("name_tags")
	_tag.add_theme_font_override("font", UiKit.bold_font())
	_tag.add_theme_font_size_override("font_size", UiKit.fs(12))
	_tag.add_theme_color_override("font_color", UiKit.TEXT)
	var pill := StyleBoxFlat.new()
	pill.bg_color = Color(0.11, 0.075, 0.05, 0.72)
	pill.set_corner_radius_all(6)
	pill.content_margin_left = 6
	pill.content_margin_right = 6
	pill.content_margin_top = 0
	pill.content_margin_bottom = 1
	_tag.add_theme_stylebox_override("normal", pill)
	add_child(_tag)

	_word = Label.new()
	_word.name = "WordMark"
	_word.text = "..."
	_word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_word.add_theme_font_override("font", UiKit.bold_font())
	_word.add_theme_font_size_override("font_size", UiKit.fs(12))
	_word.add_theme_color_override("font_color", UiKit.INK)
	var bubble := StyleBoxFlat.new()
	bubble.bg_color = Color(1, 1, 1, 0.9)
	bubble.border_color = Color(UiKit.INK, 0.7)
	bubble.set_border_width_all(1)
	bubble.set_corner_radius_all(7)
	bubble.content_margin_left = 5
	bubble.content_margin_right = 5
	bubble.content_margin_bottom = 2
	_word.add_theme_stylebox_override("normal", bubble)
	_word.visible = false
	add_child(_word)

	mouse_entered.connect(func() -> void:
		_hovered = true
		_update_look())
	mouse_exited.connect(func() -> void:
		_hovered = false
		_update_look())


## The pointer is on this figure only where its body is drawn, not anywhere
## in the box about it; and not where someone further off, whom this figure
## stands in front of, is drawn too.
func _has_point(point: Vector2) -> bool:
	if not drawn_at(point):
		return false
	if yields_to.is_valid() and yields_to.call(self, get_global_transform() * point):
		return false
	return true


## Whether the figure's body is drawn at a point of its own box, give or
## take one art pixel (so the gap between the legs is theirs too). With
## `upper`, only the head and chest count.
func drawn_at(point: Vector2, upper: bool = false) -> bool:
	if art_scale <= 0.0 or not Rect2(Vector2.ZERO, size).has_point(point):
		return false
	if upper and point.y > size.y * IN_SIGHT:
		return false
	var art := Figures.image(figure, look, _art())
	var at := Vector2i(floori(point.x / art_scale), floori(point.y / art_scale))
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			var x := at.x + dx
			var y := at.y + dy
			if x >= 0 and y >= 0 and x < art.get_width() and y < art.get_height() and art.get_pixel(x, y).a > 0.1:
				return true
	return false


## Whether the figure is drawn at a point on screen.
func drawn_at_screen(point: Vector2, upper: bool = false) -> bool:
	return drawn_at(get_global_transform().affine_inverse() * point, upper)


func setup(id: String, figure_name: String, look_number: int, tag_text: String) -> void:
	person_id = id
	figure = figure_name
	look = look_number
	_tag.text = tag_text
	name_on_tag = tag_text
	_clock = float(look % 97) / 10.0
	_next_blink = _clock + 1.0 + float(look % 7) * 0.6
	_show_pose()
	_place()


func set_condition(value: String, drawn_as: String = "") -> void:
	if value == condition and drawn_as == drawn:
		return
	condition = value
	drawn = drawn_as
	_show_pose()
	_update_tag()


## What the figure is drawn with: their look, or else their condition.
func _art() -> String:
	return drawn if not drawn.is_empty() else condition


## The small word under their name at the counter, in `color`; "" for none.
func set_counter_word(text: String, color: Color = UiKit.TEXT) -> void:
	counter_word = text
	counter_color = color


## Shows or hides the mark that they have something to tell.
func set_word(on: bool) -> void:
	has_word = on
	_update_tag()


func is_walking() -> bool:
	return _walking


## Puts the person straight at a place, without walking there.
func place_at(to: Vector2, to_scale: float) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_walking = false
	goal = to
	goal_scale = to_scale
	art_scale = to_scale
	feet = to


## Whether the person is at, or already walking to, this place.
func is_bound_for(to: Vector2, to_scale: float) -> bool:
	return goal.is_equal_approx(to) and is_equal_approx(goal_scale, to_scale)


## Walks to `to` (feet, in screen pixels), growing or shrinking to `to_scale`
## on the way. Returns the tween so callers can wait for the arrival.
func walk_to(to: Vector2, to_scale: float, delay: float = 0.0) -> Tween:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	goal = to
	goal_scale = to_scale
	var seconds := clampf(feet.distance_to(to) / WALK_SPEED, 0.35, 2.6)
	_tween = create_tween()
	if delay > 0.0:
		_tween.tween_interval(delay)
	else:
		# Walking from now, not from the next frame, so whoever asks at once
		# hears that they are on their way.
		_walking = true
	_tween.tween_callback(func() -> void:
		_walking = true
		_update_tag())
	_tween.tween_property(self, "feet", to, seconds)
	_tween.parallel().tween_property(self, "art_scale", to_scale, seconds)
	_tween.tween_callback(func() -> void:
		_walking = false
		_show_pose()
		_update_tag())
	return _tween


## Fades the person out where they stand, then frees them.
func fade_out(delay: float = 0.0) -> void:
	var fade := create_tween()
	if delay > 0.0:
		fade.tween_interval(delay)
	fade.tween_property(self, "modulate:a", 0.0, 0.35)
	fade.tween_callback(queue_free)


func _process(delta: float) -> void:
	_clock += delta
	if _walking:
		# Two steps a second, bobbing on each.
		var step := int(_clock * 5.0) % 2
		_sprite.texture = Figures.texture(figure, look, _art(), "step_a" if step == 0 else "step_b")
		_sprite.position.y = -art_scale if step == 0 else 0.0
		return
	# Breathe: rise one art pixel now and then.
	var breath := sin(_clock * 1.9 + float(look % 13))
	_sprite.position.y = -art_scale if breath > 0.82 else 0.0
	if _blink_left > 0.0:
		_blink_left -= delta
		if _blink_left <= 0.0:
			_show_pose()
	elif _clock >= _next_blink:
		_blink_left = 0.13
		_next_blink = _clock + 2.5 + float((look + int(_clock)) % 5)
		_sprite.texture = Figures.texture(figure, look, _art(), "blink")


func _show_pose() -> void:
	if _sprite != null:
		_sprite.texture = Figures.texture(figure, look, _art())


func _place() -> void:
	if _sprite == null:
		return
	var box := Vector2(Figures.WIDTH, Figures.HEIGHT) * art_scale
	size = box
	_sprite.size = box
	position = (feet - Vector2(box.x / 2.0, box.y)).round()
	_update_tag()


func _update_look() -> void:
	_sprite.modulate = Color(1.18, 1.14, 1.08) if _hovered and not disabled else Color.WHITE
	_update_tag()


func _update_tag() -> void:
	if _tag == null:
		return
	var can_show := show_tag and not _walking and art_scale <= FAR + 0.01 and not _tag.text.is_empty()
	_tag.visible = can_show and (not tag_on_hover or _hovered or tag_held)
	if not can_show:
		if _word != null:
			_word.visible = false
		return
	match condition:
		"Hurt":
			_tag.add_theme_color_override("font_color", UiKit.WARN)
		"Badly hurt":
			_tag.add_theme_color_override("font_color", UiKit.DANGER)
		_:
			_tag.add_theme_color_override("font_color", UiKit.TEXT)
	_tag.reset_size()
	var tag_size := _tag.get_combined_minimum_size()
	_tag.position = Vector2(roundf((size.x - tag_size.x) / 2.0), roundf(art_scale * 1.0 - tag_size.y))
	if _word != null:
		_word.visible = has_word
		_word.reset_size()
		var word_size := _word.get_combined_minimum_size()
		var over := _tag.position.y if _tag.visible else _tag.position.y + tag_size.y
		_word.position = Vector2(roundf((size.x - word_size.x) / 2.0), over - word_size.y - 2.0)
