extends BaseButton
## A printed square on a paper (UXD-7): a click draws a tick in ink, another
## crosses it out. It stands where a check box stood: `button_pressed` and
## toggled() are a check box's.

const UiKit := preload("res://ui/ui_kit.gd")
const PaperArt := preload("res://ui/art/paper_art.gd")

const BOX := 21.0

var text: String = "":
	set(value):
		text = value
		if _words != null:
			_words.text = value

var _words: Label
## Whether it was ever ticked: an unticked box that was ticked shows the
## tick crossed out.
var _was_ticked: bool = false


func _init(words: String = "", node_name: String = "") -> void:
	if not node_name.is_empty():
		name = node_name
	toggle_mode = true
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_words = UiKit.label(words, UiKit.INK, 13)
	_words.name = "Words"
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_words)
	text = words
	toggled.connect(func(on: bool) -> void:
		_was_ticked = _was_ticked or on
		queue_redraw())
	resized.connect(_place_words)
	_place_words()


func _place_words() -> void:
	_words.position = Vector2(BOX + 9.0, 0)
	_words.size = Vector2(maxf(30.0, size.x - BOX - 9.0), 0)
	update_minimum_size()


func _get_minimum_size() -> Vector2:
	var words := _words.get_combined_minimum_size() if _words != null else Vector2.ZERO
	return Vector2(BOX + 9.0 + minf(words.x, 60.0), maxf(BOX + 6.0, words.y))


func _draw() -> void:
	var ink := Color(UiKit.PRINT_FADED, 0.5 if disabled else 1.0)
	draw_rect(Rect2(1, 4, BOX, BOX), ink, false, 2.0)
	if button_pressed:
		draw_texture_rect(PaperArt.tick(false, UiKit.HAND_INK), Rect2(-1, -2, 27, 27), false)
	elif _was_ticked:
		draw_texture_rect(PaperArt.tick(true, Color(UiKit.HAND_INK, 0.55)), Rect2(-1, -2, 27, 27), false)
	_words.modulate.a = 0.55 if disabled else 1.0
