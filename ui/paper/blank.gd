extends Control
## A printed line on a paper where the clerk writes (UXD-7). A click on it
## takes the keys: letters write in the clerk's hand, Backspace rubs out,
## Enter or a click elsewhere finishes. There is no text box inside it.
## With `lines` above 1 it is a ruled page of notes: Enter starts a new
## line, and Esc or a click elsewhere finishes.

signal text_changed(text: String)
## The clerk has finished writing.
signal text_submitted(text: String)

const UiKit := preload("res://ui/ui_kit.gd")

const GROUP := "writing"
const LINE_HEIGHT := 33.0

var text: String = "":
	set(value):
		text = value.left(max_length) if max_length > 0 else value
		queue_redraw()
## 0 for no limit.
var max_length: int = 0
## Printed faintly on an empty line.
var placeholder_text: String = ""
## How many ruled lines: 1 for a blank, more for a page of notes.
var lines: int = 1:
	set(value):
		lines = maxi(1, value)
		update_minimum_size()
var editable: bool = true
## The first written line drawn here: above 0 for a page that carries on
## from another.
var first_line: int = 0
## Painted behind the line where the blank is not on a paper (a shelf's
## plate). Clear for none.
var backing: Color = Color(0, 0, 0, 0):
	set(value):
		backing = value
		queue_redraw()

var _writing: bool = false
var _blink: float = 0.0


func _init(node_name: String = "", limit: int = 0) -> void:
	if not node_name.is_empty():
		name = node_name
	max_length = limit
	focus_mode = Control.FOCUS_CLICK
	mouse_default_cursor_shape = Control.CURSOR_IBEAM
	add_to_group(GROUP)
	focus_exited.connect(finish)
	set_process(false)


func _get_minimum_size() -> Vector2:
	return Vector2(90, LINE_HEIGHT * lines)


## Whether the clerk is writing here now, and the keys are this line's.
func is_writing() -> bool:
	return _writing


## Takes the keys, as a click on the line does.
func start() -> void:
	if not editable or _writing:
		return
	_writing = true
	_blink = 0.0
	set_process(true)
	if is_inside_tree():
		grab_focus()
	queue_redraw()


func finish() -> void:
	if not _writing:
		return
	_writing = false
	set_process(false)
	if has_focus():
		release_focus()
	queue_redraw()
	text_submitted.emit(text)


## Writes as the keys would: for tests, and for pasting.
func write(more: String) -> void:
	var was := text
	text = text + more
	if text != was:
		text_changed.emit(text)


func rub_out() -> void:
	if text.is_empty():
		return
	text = text.left(text.length() - 1)
	text_changed.emit(text)


func _process(delta: float) -> void:
	_blink = fmod(_blink + delta, 1.0)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		start()
		accept_event()
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or not _writing:
		return
	accept_event()
	if key.keycode == KEY_ESCAPE or (key.keycode in [KEY_ENTER, KEY_KP_ENTER] and lines == 1):
		finish()
	elif key.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		if text.count("\n") < lines - 1:
			write("\n")
	elif key.keycode == KEY_BACKSPACE:
		rub_out()
	elif key.unicode >= 32 and key.unicode != 127:
		write(char(key.unicode))


func _input(event: InputEvent) -> void:
	# A click anywhere else finishes the writing.
	var click := event as InputEventMouseButton
	if _writing and click != null and click.pressed and not get_global_rect().has_point(click.global_position):
		finish()


## The text as it lies on the ruled lines: wrapped to the width.
## `wide` is the width to wrap to, for a blank not yet laid on its page.
func written_lines(wide: float = -1.0) -> PackedStringArray:
	if wide < 0.0:
		wide = size.x
	var font := UiKit.hand_font()
	var font_size := UiKit.fs(16)
	var out := PackedStringArray()
	for paragraph: String in text.split("\n"):
		var line := ""
		for word: String in paragraph.split(" "):
			var trial := word if line.is_empty() else line + " " + word
			if not line.is_empty() and font.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > wide - 6.0:
				out.append(line)
				line = word
			else:
				line = trial
		out.append(line)
	return out


func _draw() -> void:
	if backing.a > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), backing)
	var font := UiKit.hand_font()
	var font_size := UiKit.fs(16)
	for i: int in range(lines):
		var y := LINE_HEIGHT * (i + 1) - 4.0
		draw_line(Vector2(0, y), Vector2(size.x, y), Color(UiKit.PRINT_FADED, 0.7), 2.0)
	var written := written_lines()
	if text.is_empty() and not _writing and not placeholder_text.is_empty():
		draw_string(UiKit.BODY_FONT, Vector2(3, LINE_HEIGHT - 10.0), placeholder_text, HORIZONTAL_ALIGNMENT_LEFT, size.x,
			UiKit.fs(12), Color(UiKit.PRINT_FADED, 0.7))
	var last := Vector2(3, LINE_HEIGHT - 9.0)
	for i: int in range(mini(written.size() - first_line, lines)):
		var words := written[first_line + i]
		var at := Vector2(3, LINE_HEIGHT * (i + 1) - 9.0)
		draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, UiKit.HAND_INK)
		last = at + Vector2(font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x, 0)
	if _writing and _blink < 0.5:
		draw_line(last + Vector2(2, -20), last + Vector2(2, 2), UiKit.HAND_INK, 2.0)
