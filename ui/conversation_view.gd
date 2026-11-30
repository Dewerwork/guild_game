extends VBoxContainer
## A conversation on screen: the lines said so far, and the player's choices.
##
## Written on a darker sheet laid on the dialog's paper. The other person's
## lines are speech bubbles on the left; the player's are tan slips on the
## right. New lines fade in and the view follows them down. Choices are
## numbered lines in plain ink, and keys 1 to 9 pick them. Reads only
## conversation_view().

signal choice_pressed(choice_id: String)

const UiKit := preload("res://ui/ui_kit.gd")
const MAX_HOTKEYS := 9

## How long a new line takes to fade in. Tests may set 0.
var fade_seconds: float = 0.18

var _scroll: ScrollContainer
var _lines: VBoxContainer
var _choices: VBoxContainer
var _key: String = ""
var _shown: int = 0
var _choices_enabled: bool = true


func _init(transcript_height: float = 240.0) -> void:
	add_theme_constant_override("separation", 8)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var frame := PanelContainer.new()
	var sheet := UiKit.style(UiKit.PAPER_DARK, Color(UiKit.INK, 0.35), 8)
	sheet.set_corner_radius_all(3)
	frame.add_theme_stylebox_override("panel", sheet)
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(frame)
	_scroll = UiKit.scroll_list(8)
	_scroll.name = "Transcript"
	# The dialog centres its panel at its smallest size, so a scroll area
	# needs a height of its own or it collapses to nothing.
	_scroll.custom_minimum_size = Vector2(0, transcript_height)
	_lines = _scroll.get_child(0)
	frame.add_child(_scroll)
	_scroll.get_v_scroll_bar().changed.connect(_follow_down)
	_choices = UiKit.vbox(4)
	_choices.name = "Choices"
	add_child(_choices)


func show_conversation(view: Dictionary) -> void:
	var key := str(view.get("key", ""))
	var transcript: Array = view.get("transcript", [])
	if key != _key or transcript.size() < _shown:
		UiKit.clear(_lines)
		_shown = 0
		_key = key
	var player := str(view.get("player", "clerk"))
	for i: int in range(_shown, transcript.size()):
		_lines.add_child(_line(transcript[i], player, i >= _shown and _shown > 0))
	_shown = transcript.size()
	_show_choices(view.get("choices", []), bool(view.get("ended", false)))


## Switches the choices off while a stamp shows, and back on after.
func set_choices_enabled(on: bool) -> void:
	_choices_enabled = on
	for button: Node in _choices.get_children():
		(button as Button).disabled = not on


## The words of every line shown, for tests.
func line_texts() -> Array[String]:
	var out: Array[String] = []
	for label: Node in _lines.find_children("LineText", "Label", true, false):
		out.append((label as Label).text)
	return out


func _show_choices(choices: Array, ended: bool) -> void:
	UiKit.clear(_choices)
	if ended:
		return
	for i: int in range(choices.size()):
		var choice: Dictionary = choices[i]
		var choice_id := str(choice["id"])
		var number := "%d.  " % (i + 1) if i < MAX_HOTKEYS else ""
		var button := UiKit.button(number + str(choice["text"]), "Choice_%s" % choice_id)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.disabled = not _choices_enabled
		button.focus_mode = Control.FOCUS_NONE
		_dialogue_look(button)
		if i < MAX_HOTKEYS:
			button.shortcut = _hotkey(i)
			button.shortcut_in_tooltip = false
		button.pressed.connect(func() -> void: choice_pressed.emit(choice_id))
		_choices.add_child(button)


## Choices are things to say, so they read as lines of plain ink on a light
## ground rather than as heavy buttons, and darken when pointed at.
func _dialogue_look(button: Button) -> void:
	var normal := UiKit.style(Color(1, 1, 1, 0.28), Color(UiKit.INK, 0.3), 0)
	normal.content_margin_left = 10
	normal.content_margin_right = 10
	normal.content_margin_top = 3
	normal.content_margin_bottom = 4
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(UiKit.INK, 0.1)
	hover.border_color = Color(UiKit.INK, 0.7)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(UiKit.INK, 0.85)
	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color(1, 1, 1, 0.12)
	disabled.border_color = Color(UiKit.INK, 0.15)
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var box: StyleBoxFlat = {"normal": normal, "hover": hover, "pressed": pressed,
			"hover_pressed": pressed, "disabled": disabled}[state]
		button.add_theme_stylebox_override(state, box)
	button.add_theme_font_override("font", UiKit.BODY_FONT)
	for state: String in ["font_color", "font_hover_color", "font_focus_color"]:
		button.add_theme_color_override(state, UiKit.INK)


func _hotkey(index: int) -> Shortcut:
	var shortcut := Shortcut.new()
	var row := InputEventKey.new()
	row.keycode = (KEY_1 + index) as Key
	var pad := InputEventKey.new()
	pad.keycode = (KEY_KP_1 + index) as Key
	shortcut.events = [row, pad]
	return shortcut


func _line(line: Dictionary, player: String, fade: bool) -> Control:
	var speaker := str(line.get("speaker", ""))
	var row := UiKit.hbox(0)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if speaker == "narrator":
		var said := UiKit.wrapped(str(line["text"]), UiKit.INK_FAINT, UiKit.SMALL_SIZE)
		said.name = "LineText"
		said.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.add_child(said)
	else:
		var mine := speaker == player
		var bubble := PanelContainer.new()
		bubble.add_theme_stylebox_override("panel", _bubble_style(mine))
		bubble.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bubble.size_flags_stretch_ratio = 3.0
		var column := UiKit.vbox(1)
		bubble.add_child(column)
		var who := UiKit.label(str(line.get("name", "")), UiKit.INK_FAINT, UiKit.SMALL_SIZE)
		who.add_theme_font_override("font", UiKit.bold_font())
		column.add_child(who)
		var said := UiKit.wrapped(str(line["text"]), UiKit.INK)
		said.name = "LineText"
		column.add_child(said)
		var gap := UiKit.spacer()
		gap.size_flags_stretch_ratio = 1.0
		if mine:
			row.add_child(gap)
			row.add_child(bubble)
		else:
			row.add_child(bubble)
			row.add_child(gap)
	if fade and fade_seconds > 0.0:
		row.modulate.a = 0.0
		row.ready.connect(func() -> void:
			row.create_tween().tween_property(row, "modulate:a", 1.0, fade_seconds))
	return row


## The other person speaks in a rounded white bubble outlined in ink, like the
## speech in the hall; the player's own lines are on plain tan slips.
static func _bubble_style(mine: bool) -> StyleBoxFlat:
	if mine:
		var slip := UiKit.style(Color(0.808, 0.741, 0.608), Color(UiKit.INK, 0.3), 8)
		slip.set_corner_radius_all(4)
		return slip
	var bubble := UiKit.style(Color(1, 1, 1, 0.6), Color(UiKit.INK, 0.6), 8)
	bubble.set_border_width_all(2)
	bubble.set_corner_radius_all(10)
	return bubble


## Keeps the newest line in sight whenever the transcript grows.
func _follow_down() -> void:
	_scroll.scroll_vertical = int(_scroll.get_v_scroll_bar().max_value)
