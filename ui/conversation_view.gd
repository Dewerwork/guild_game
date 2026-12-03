extends VBoxContainer
## A conversation on screen: the lines said so far, and the player's choices.
## The notepad on the desk shows it in two pages (CTR-3, CTR-5): the choices
## on page one, the whole transcript on page two.
##
## Written on a darker sheet laid on the dialog's paper. The other person's
## lines are speech bubbles on the left, with any aside under them in lighter
## ink; the player's are tan slips on the right. New lines fade in and the
## view follows them down. Choices are numbered lines in plain ink, and keys
## 1 to 9 pick them. In a chat in the hall, topics are grouped under their
## headings, with older quests and people behind "Others...", and three small
## tabs choose how to ask. A choice made in steps, such as a rumour to start,
## shows its picks one step at a time in place of the choices, and sends its
## whole id once the last is picked. Clicking one of their lines asks to
## recall what you know about it. Reads only conversation_view() and recall().

signal choice_pressed(choice_id: String)
signal approach_changed(approach: String)
signal recall_requested(line_index: int)

const UiKit := preload("res://ui/ui_kit.gd")
const MAX_HOTKEYS := 9

## How long a new line takes to fade in. Tests may set 0.
var fade_seconds: float = 0.18

var _scroll: ScrollContainer
var _frame: PanelContainer
## The choices' own scrolling area, when the conversation has one.
var choice_scroll: ScrollContainer
## Whether the choices and the transcript are two pages, one shown at a time.
var paged: bool = false
## The note recall() fills. In two pages, whoever holds the view places it.
var recall_note: PanelContainer
var _lines: VBoxContainer
var _choices: VBoxContainer
var _key: String = ""
var _shown: int = 0
var _choices_enabled: bool = true
## The approach chosen in the tabs. The owner keeps it between chats.
var approach: String = "warm"
## Headings whose "Others..." have been opened, in this conversation.
var _opened: Dictionary = {}
var _last_choices: Array = []
var _last_ended: bool = false
var _last_approaches: Array = []
## A choice being made in steps (one with "picks"): {"choice", and as each is
## picked "about" and "template"}. Kept on the screen only.
var _picking: Dictionary = {}
var _recall_note: PanelContainer
var _recall_rows: VBoxContainer


## choices_height above 0 puts the choices (and the recall note) in a
## scrolling area as tall as they are, up to that, for a chat whose topics
## can run long. The transcript takes the rest of the height it is given, at
## least transcript_height. With `two_pages`, the choices and the transcript
## each fill the height given, one at a time, and the recall note is left for
## the holder to place.
func _init(transcript_height: float = 240.0, choices_height: float = 0.0, two_pages: bool = false) -> void:
	paged = two_pages
	add_theme_constant_override("separation", 8)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var frame := PanelContainer.new()
	frame.name = "TranscriptPage"
	var sheet := UiKit.style(UiKit.PAPER_DARK, Color(UiKit.INK, 0.35), 8)
	sheet.set_corner_radius_all(3)
	frame.add_theme_stylebox_override("panel", sheet)
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(frame)
	_frame = frame
	_scroll = UiKit.paper_scroll(8)
	_scroll.name = "Transcript"
	# The dialog centres its panel at its smallest size, so a scroll area
	# needs a height of its own or it collapses to nothing.
	_scroll.custom_minimum_size = Vector2(0, transcript_height)
	_lines = _scroll.get_child(0)
	frame.add_child(_scroll)
	_scroll.get_v_scroll_bar().changed.connect(_follow_down)
	var holder: Container = self
	if choices_height > 0.0:
		var choices := UiKit.paper_scroll(6)
		choices.name = "ChoiceScroll"
		choices.size_flags_vertical = Control.SIZE_EXPAND_FILL if paged else Control.SIZE_SHRINK_END
		add_child(choices)
		if paged:
			choices.custom_minimum_size.y = choices_height
		else:
			choices.fit_to_content(choices_height)
		choice_scroll = choices
		holder = choices.list
	_recall_note = PanelContainer.new()
	_recall_note.name = "RecallNote"
	_recall_note.add_theme_stylebox_override("panel", UiKit.paper_style(10))
	_recall_note.visible = false
	recall_note = _recall_note
	if not paged:
		holder.add_child(_recall_note)
	_recall_rows = UiKit.vbox(4)
	_recall_note.add_child(_recall_rows)
	_choices = UiKit.vbox(4)
	_choices.name = "Choices"
	_choices.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	holder.add_child(_choices)


func show_conversation(view: Dictionary) -> void:
	var key := str(view.get("key", ""))
	var transcript: Array = view.get("transcript", [])
	if key != _key or transcript.size() < _shown:
		UiKit.clear(_lines)
		_shown = 0
		_key = key
		_opened.clear()
		_picking = {}
		_recall_note.visible = false
	var player := str(view.get("player", "clerk"))
	for i: int in range(_shown, transcript.size()):
		_lines.add_child(_line(transcript[i], player, i >= _shown and _shown > 0))
	_shown = transcript.size()
	_last_choices = view.get("choices", [])
	_last_ended = bool(view.get("ended", false))
	_last_approaches = view.get("approaches", [])
	_show_choices(_last_choices, _last_ended)


## Shows page one (the choices) or page two (the transcript), in two pages.
func show_page(page: int) -> void:
	if not paged:
		return
	_frame.visible = page == 2
	if choice_scroll != null:
		choice_scroll.visible = page == 1
	if page == 2:
		_follow_down.call_deferred()


## The page showing: 1 for the choices, 2 for the transcript.
func page() -> int:
	return 2 if paged and _frame.visible else 1


## Switches the choices off while a stamp shows, and back on after.
func set_choices_enabled(on: bool) -> void:
	_choices_enabled = on
	for button: Node in _choices.find_children("*", "Button", true, false):
		(button as Button).disabled = not on


## Chooses the approach shown in the tabs, without saying anything.
func set_approach(value: String) -> void:
	approach = value
	if not _last_choices.is_empty():
		_show_choices(_last_choices, _last_ended)


## Asks to recall what the clerk knows about one of their lines, as a click on it does.
func request_recall(line_index: int) -> void:
	recall_requested.emit(line_index)


## Shows a note under the transcript, headed "You remember...", listing what
## recall() returned for a line. A click anywhere outside it closes it.
func show_recall(entries: Array) -> void:
	UiKit.clear(_recall_rows)
	_recall_rows.add_child(UiKit.title("You remember..."))
	if entries.is_empty():
		_recall_rows.add_child(UiKit.wrapped("Nothing more than what was just said.", UiKit.INK_FAINT, UiKit.SMALL_SIZE))
	for entry: Variant in entries:
		var row := UiKit.wrapped(recall_text(entry), UiKit.INK, UiKit.SMALL_SIZE)
		row.name = "RecallEntry"
		_recall_rows.add_child(row)
	_recall_note.visible = true


func is_recall_open() -> bool:
	return _recall_note.visible


func close_recall() -> void:
	_recall_note.visible = false


## A click outside the note closes it. The click goes on to whatever it was on.
func _input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or not _recall_note.visible:
		return
	if not _recall_note.get_global_rect().has_point(click.global_position):
		_recall_note.visible = false


## One remembered thing, in the clerk's words: when, how it was known, and what.
static func recall_text(entry: Dictionary) -> String:
	var how := ""
	match str(entry.get("how", "")):
		"saw":
			how = "you saw to it"
		"report":
			how = "from the debrief"
		"heard":
			how = "%s said" % str(entry.get("from", "they"))
		"file":
			how = "on file"
		"rumour":
			how = "%s passed it on" % str(entry.get("from", "someone"))
	var words := str(entry.get("words", ""))
	if entry.get("how", "") == "heard" or entry.get("how", "") == "rumour":
		words = "\u201c%s\u201d" % words
	return "Day %d, %s: %s" % [int(entry.get("day", 0)), how, words]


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
	if not _last_approaches.is_empty():
		_choices.add_child(_approach_tabs())
	if not _picking.is_empty():
		_show_picks()
		return
	var number := 0
	var heading := ""
	var hidden_here := 0
	for i: int in range(choices.size()):
		var choice: Dictionary = choices[i]
		var choice_heading := str(choice.get("heading", ""))
		if choice_heading != heading:
			_add_others(heading, hidden_here)
			hidden_here = 0
			heading = choice_heading
			if not heading.is_empty():
				var title := UiKit.label(heading, UiKit.INK_FAINT, UiKit.SMALL_SIZE)
				title.name = "Heading_%s" % heading
				title.add_theme_font_override("font", UiKit.bold_font())
				_choices.add_child(title)
		if choice.get("more", false) and not _opened.has(heading):
			hidden_here += 1
			continue
		_choices.add_child(_choice_button(choice, number))
		number += 1
	_add_others(heading, hidden_here)


## on_press, if given, is called in place of sending the choice.
func _choice_button(choice: Dictionary, index: int, on_press: Callable = Callable()) -> Button:
	var choice_id := str(choice["id"])
	var number := "%d.  " % (index + 1) if index < MAX_HOTKEYS else ""
	# A topic id such as "person:a2" is named Choice_person_a2: node names cannot hold a colon.
	var button := UiKit.button(number + str(choice["text"]), "Choice_%s" % choice_id.replace(":", "_"))
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.disabled = not _choices_enabled
	button.focus_mode = Control.FOCUS_NONE
	_dialogue_look(button)
	if index < MAX_HOTKEYS:
		button.shortcut = _hotkey(index)
		button.shortcut_in_tooltip = false
	if on_press.is_valid():
		button.pressed.connect(on_press)
	elif choice.has("picks"):
		button.pressed.connect(func() -> void:
			_picking = {"choice": choice}
			_show_choices(_last_choices, _last_ended))
	else:
		button.pressed.connect(func() -> void: choice_pressed.emit(choice_id))
	return button


## The step of a rumour being started: about whom, saying what, and with
## whom or on which job, where the template needs one. Back goes a step back,
## and from the first, back to the choices.
func _show_picks() -> void:
	var picks: Dictionary = (_picking["choice"] as Dictionary)["picks"]
	var about := str(_picking.get("about", ""))
	var title := "About whom?"
	var options: Array = picks.get("about", [])
	if _picking.has("template"):
		var need := str((_picking["template"] as Dictionary).get("needs", ""))
		title = "With whom?" if need == "person" else "On which job?"
		options = _others(picks, about) if need == "person" else (picks.get("quests", {}) as Dictionary).get(about, [])
	elif not about.is_empty():
		title = "Saying what?"
		options = []
		for template: Dictionary in picks.get("templates", []):
			var need := str(template.get("needs", ""))
			if (need == "person" and _others(picks, about).is_empty()) \
					or (need == "quest" and ((picks.get("quests", {}) as Dictionary).get(about, []) as Array).is_empty()):
				continue
			options.append(template)
	var heading := UiKit.label(title, UiKit.INK_FAINT, UiKit.SMALL_SIZE)
	heading.name = "PickHeading"
	heading.add_theme_font_override("font", UiKit.bold_font())
	_choices.add_child(heading)
	for i: int in range(options.size()):
		var option: Dictionary = options[i]
		_choices.add_child(_choice_button({"id": "pick:" + str(option["id"]), "text": str(option["text"])}, i,
			func() -> void: _pick(option)))
	var back := UiKit.button("Back", "PickBack")
	back.alignment = HORIZONTAL_ALIGNMENT_LEFT
	back.focus_mode = Control.FOCUS_NONE
	back.disabled = not _choices_enabled
	_dialogue_look(back)
	back.add_theme_color_override("font_color", UiKit.INK_FAINT)
	back.pressed.connect(func() -> void:
		for step: String in ["template", "about", "choice"]:
			if _picking.has(step):
				_picking.erase(step)
				break
		if not _picking.has("choice"):
			_picking = {}
		_show_choices(_last_choices, _last_ended))
	_choices.add_child(back)


## Everyone in the picks but whom it is about.
func _others(picks: Dictionary, about: String) -> Array:
	return (picks.get("people", []) as Array).filter(func(person: Dictionary) -> bool: return person["id"] != about)


## Takes a pick; once the last is made, sends the whole choice:
## "invent:<template>:<about>:<with>".
func _pick(option: Dictionary) -> void:
	var with := ""
	if not _picking.has("about"):
		_picking["about"] = str(option["id"])
		_show_choices(_last_choices, _last_ended)
		return
	if not _picking.has("template"):
		_picking["template"] = option
		if not str(option.get("needs", "")).is_empty():
			_show_choices(_last_choices, _last_ended)
			return
	else:
		with = str(option["id"])
	var choice_id := "invent:%s:%s:%s" % [(_picking["template"] as Dictionary)["id"], _picking["about"], with]
	_picking = {}
	choice_pressed.emit(choice_id)


## "Others..." under a heading with older quests or people hidden. Opening it
## shows them for the rest of this conversation.
func _add_others(heading: String, hidden: int) -> void:
	if hidden <= 0:
		return
	var more := UiKit.button("Others... (%d)" % hidden, "Others_%s" % heading)
	more.alignment = HORIZONTAL_ALIGNMENT_LEFT
	more.focus_mode = Control.FOCUS_NONE
	more.disabled = not _choices_enabled
	_dialogue_look(more)
	more.add_theme_color_override("font_color", UiKit.INK_FAINT)
	more.pressed.connect(func() -> void:
		_opened[heading] = true
		_show_choices(_last_choices, _last_ended))
	_choices.add_child(more)


## Three small tabs for how the clerk asks: Warm, Businesslike, Pressing.
func _approach_tabs() -> Control:
	var row := UiKit.hbox(4)
	row.name = "Approaches"
	row.add_child(UiKit.label("Ask:", UiKit.INK_FAINT, UiKit.SMALL_SIZE))
	for entry: Variant in _last_approaches:
		var id := str(entry["id"])
		var tab := UiKit.button(str(entry["label"]), "Approach_%s" % id)
		tab.focus_mode = Control.FOCUS_NONE
		tab.disabled = not _choices_enabled
		UiKit.rank_box(tab, id == approach)
		tab.pressed.connect(func() -> void:
			approach = id
			approach_changed.emit(id)
			_show_choices(_last_choices, _last_ended))
		row.add_child(tab)
	return row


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
		said.visible = not str(line["text"]).is_empty()
		if str(line.get("mark", "")) == "italics":
			said.add_theme_font_override("font", UiKit.italic_font())
		column.add_child(said)
		if not str(line.get("aside", "")).is_empty():
			var aside := UiKit.wrapped(str(line["aside"]), UiKit.INK_FAINT, UiKit.SMALL_SIZE)
			aside.name = "LineAside"
			column.add_child(aside)
		if line.get("can_recall", false) and not mine:
			var index := int(line.get("index", -1))
			bubble.name = "Line_%d" % index
			bubble.mouse_filter = Control.MOUSE_FILTER_STOP
			bubble.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			bubble.tooltip_text = "Click to remember what you know about this."
			bubble.gui_input.connect(func(event: InputEvent) -> void:
				var click := event as InputEventMouseButton
				if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
					recall_requested.emit(index))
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
