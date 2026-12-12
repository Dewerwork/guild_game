extends "res://ui/paper/paper.gd"
## The question sheet (UXD-6, UXD-11): the clerk's side of a conversation, a
## sheet of paper on the right of the desk. It reads conversation_view().
##
## Its head has who is being talked with and the tone dial. Its front holds
## the topics under their headings, printed; clicking one says it, and keys 1
## to 9 pick in reading order, though no numbers are printed (UX-D2). Older
## quests and people are on the next page. Things to say that are not topics
## (a goodbye, an answer, an offer) are in the clerk's hand at the foot. A
## choice made in steps, such as a rumour to start, takes the page over with a
## printed list for each pick and "Say it".
##
## Its back is the transcript (UXD-13): every line said, theirs in print and
## the clerk's in the clerk's hand, opened at its last page. Tab, or the
## corner at the top left, turns the sheet over. Clicking one of their lines
## asks to recall what the clerk knows about it.

signal choice_pressed(choice_id: String)
signal approach_changed(approach: String)
signal recall_requested(line_index: int)

const ToneDial := preload("res://ui/talk/tone_dial.gd")
const Choices := preload("res://ui/paper/choices.gd")

const MAX_HOTKEYS := 9
const FLIP_SECONDS := 0.2

## The conversation on the sheet, by its key.
var key: String = ""
## How the clerk raises topics. It stays chosen between conversations.
var approach: String = "warm":
	set(value):
		approach = value
		if dial != null:
			dial.approach = value
var dial: ToneDial
## Whether there is anything to say: false shows the transcript side only.
var with_topics: bool = true

var _title: Label
var _turn_over: TextureButton
var _side: int = 1
var _view: Dictionary = {}
var _enabled: bool = true
## The lines to click on the front, in reading order.
var _order: Array[Button] = []
## A choice being made in steps (one with "picks"): {"choice", and as each is
## picked "about", "template" and "with"}. Kept on the sheet only.
var _picking: Dictionary = {}
## The conversation the front was last drawn for, to keep its page.
var _shown_key: String = ""
## While picking: the heading of the first step not yet answered, turned to.
var _pick_next: Control = null


func _init() -> void:
	super("sheet")
	name = "QuestionSheet"
	outside_puts_down = false
	_title = UiKit.wrapped("", UiKit.INK, PRINT_SIZE)
	_title.name = "SheetTitle"
	_title.add_theme_font_override("font", UiKit.bold_font())
	_title.position = Vector2(side_margin() + 24.0, 24.0)
	_title.size = Vector2(sheet_size().x - 2.0 * side_margin() - ToneDial.SIZE.x - 30.0, 60.0)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_title)
	dial = ToneDial.new()
	dial.position = Vector2(sheet_size().x - side_margin() - ToneDial.SIZE.x + 6.0, 9.0)
	dial.visible = false
	dial.approach_changed.connect(func(chosen: String) -> void:
		approach = chosen
		approach_changed.emit(chosen)
		_show())
	add_child(dial)
	# The corner that turns the sheet over.
	_turn_over = TextureButton.new()
	_turn_over.name = "TurnOver"
	_turn_over.texture_normal = PaperArt.corner(true)
	_turn_over.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_turn_over.flip_v = true
	_turn_over.flip_h = true
	_turn_over.focus_mode = Control.FOCUS_NONE
	_turn_over.tooltip_text = "Turn the sheet over (Tab)"
	_turn_over.pressed.connect(turn_over)
	add_child(_turn_over)


func top_margin() -> float:
	return 108.0


## The name has the whole width when there is no dial beside it. Beside the
## dial it runs up to the dial's edge, and a long one ("Sister Margery
## Thole") is printed a little smaller, so it takes two lines, not one word
## a line.
func _fit_title() -> void:
	var wide := sheet_size().x - 2.0 * side_margin() - 30.0
	if dial.visible:
		wide = dial.position.x - _title.position.x - 2.0
	_title.size.x = wide
	var size := UiKit.fs(PRINT_SIZE)
	var lines := UiKit.in_lines(_title.text, wide, size, UiKit.bold_font()).split("\n").size()
	if lines > 2:
		size = UiKit.SMALLEST_TEXT
	_title.add_theme_font_size_override("font_size", size)


## Opens the sheet for a conversation: `title` names who is being talked with.
func open_for(title: String, view: Dictionary) -> void:
	_title.text = title
	key = str(view.get("key", ""))
	_picking = {}
	_enabled = true
	_side = 1 if with_topics else 2
	dial.approach = approach
	_view = view
	_show()
	open()


## Shows the conversation as it now stands.
func show_conversation(view: Dictionary) -> void:
	if str(view.get("key", key)) != key:
		_picking = {}
	key = str(view.get("key", key))
	_view = view
	_show()


func close() -> void:
	super()
	key = ""
	_view = {}
	_picking = {}
	_order.clear()


func is_open() -> bool:
	return visible


## Switches the lines off while a stamp shows, and back on after.
func set_choices_enabled(on: bool) -> void:
	_enabled = on
	dial.disabled = not on
	for line: Button in _order:
		if is_instance_valid(line):
			line.disabled = not on or bool(line.get_meta("off", false))


## Chooses the approach on the dial, without saying anything.
func set_approach(value: String) -> void:
	approach = value
	_show()


## The side showing: 1 for the front (what to say), 2 for the transcript.
func side() -> int:
	return _side


## Shows the front (1) or the back (2).
func show_side(which: int) -> void:
	which = 2 if which == 2 or not with_topics else 1
	if which == _side:
		return
	_side = which
	_show()


## Turns the sheet over: a quick flip.
func turn_over() -> void:
	if not with_topics:
		return
	var to := 1 if _side == 2 else 2
	if quick or not is_inside_tree() or not is_visible_in_tree():
		show_side(to)
		return
	pivot_offset = sheet_size() / 2.0
	var flip := create_tween()
	flip.tween_property(self, "scale:x", 0.05, FLIP_SECONDS / 2.0)
	flip.tween_callback(func() -> void: show_side(to))
	flip.tween_property(self, "scale:x", 1.0, FLIP_SECONDS / 2.0)


## Asks to recall what the clerk knows about one of their lines, as a click on it does.
func request_recall(line_index: int) -> void:
	recall_requested.emit(line_index)


## The words of every line on the transcript, for tests.
func line_texts() -> Array[String]:
	var out: Array[String] = []
	for line: Dictionary in _view.get("transcript", []):
		out.append(str(line["text"]))
	return out


## The lines that can be clicked on the page showing, in reading order.
func lines_on_page() -> Array[Button]:
	var out: Array[Button] = []
	for line: Button in _order:
		if is_instance_valid(line) and not line.is_queued_for_deletion() and _on_page(line):
			out.append(line)
	return out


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


## Esc while a choice is being made in steps: back to the topics. Returns
## whether there was one.
func step_back() -> bool:
	if _picking.is_empty() or _side != 1:
		return false
	_picking = {}
	_show()
	return true


func _show() -> void:
	# The page stays where it was turned to while the same talk goes on:
	# asking a question on page two does not turn back to page one.
	var keep := body.shown if _side == 1 and key == _shown_key and body.name == "Choices" else 0
	_shown_key = key
	_pick_next = null
	UiKit.clear(body)
	UiKit.clear(foot)
	_order.clear()
	_turn_over.visible = with_topics
	if _side == 2:
		body.name = "TranscriptPage"
		dial.visible = false
		_at_end = true
		_show_transcript()
	else:
		body.name = "Choices"
		_at_end = false
		body.shown = 0
		dial.set_approaches(_view.get("approaches", []) if not bool(_view.get("ended", false)) else [])
		dial.approach = approach
		dial.disabled = not _enabled
		_show_front()
	_fit_title()
	lay_out()
	if _side == 1:
		var to := keep
		if _pick_next != null and is_instance_valid(_pick_next):
			to = body.page_of(_pick_next)
		body.shown = clampi(to, 0, maxi(0, page_count() - 1))
		lay_out()


# --- The front: what to say -------------------------------------------------------------


func _show_front() -> void:
	if bool(_view.get("ended", false)):
		return
	if not _picking.is_empty():
		_show_picks()
		return
	var choices: Array = _view.get("choices", [])
	var has_topics := choices.any(func(choice: Dictionary) -> bool: return _is_topic(choice))
	var older: Array = []
	var heading := ""
	# What they have just brought up comes first, so it can be answered: a
	# quest or a person named in their last line is asked about from the top.
	var raised := _raised(choices)
	# A lead that asks the same (dialog D3) stands in for it.
	raised = raised.filter(func(choice: Dictionary) -> bool:
		return not choices.any(func(other: Dictionary) -> bool: return str(other.get("id", "")) == "lead:" + str(choice["id"])))
	if not raised.is_empty():
		# One line in the clerk's hand, with no heading: it takes little room.
		for choice: Dictionary in raised.slice(0, 1):
			var follow := choice.duplicate()
			follow["text"] = "Tell me about %s." % str(choice["text"])
			var asked := _line(follow, true)
			# The topic keeps its own line under its heading as well.
			asked.name = "Raised_%s" % str(choice["id"]).replace(":", "_")
			add_block(asked)
	for choice: Dictionary in choices:
		if has_topics and not _is_topic(choice):
			continue
		if choice.get("more", false):
			older.append(choice)
			continue
		heading = _head_for(choice, heading, "")
		add_block(_marked_long(_line(choice, not has_topics), choice))
	# Older quests and people are printed on the next page.
	if not older.is_empty():
		start_page()
		var others := add_section("Others")
		others.name = "Others"
		heading = ""
		for choice: Dictionary in older:
			heading = _head_for(choice, heading, "More")
			add_block(_marked_new(_line(choice, false), choice))
	# What is not a topic is in the clerk's hand at the foot.
	if has_topics:
		for choice: Dictionary in choices:
			if not _is_topic(choice):
				foot.add_child(_line(choice, true))


## The quest and people topics named in the last thing they said.
func _raised(choices: Array) -> Array:
	var player := str(_view.get("player", "clerk"))
	var said := ""
	for line: Dictionary in _view.get("transcript", []):
		if not str(line.get("speaker", "")) in [player, "narrator"]:
			said = str(line.get("text", ""))
		else:
			said = "" if str(line.get("speaker", "")) == player else said
	var out: Array = []
	if said.is_empty():
		return out
	for choice: Dictionary in choices:
		var id := str(choice.get("id", ""))
		if not _is_topic(choice) or not (id.begins_with("quest:") or id.begins_with("person:")):
			continue
		var named := str(choice.get("text", "")).replace("\"", "").strip_edges()
		if named.length() >= 3 and said.contains(named):
			out.append(choice)
	return out


## A plot client's question costing 2 or more, with "(long)" after it in
## faint ink (plot P4 brief, 7.6; PB86); any other line as it is.
func _marked_long(line: Button, choice: Dictionary) -> Control:
	if not bool(choice.get("long", false)):
		return line
	var row := HBoxContainer.new()
	row.name = "LongRow_%s" % str(choice["id"]).replace(":", "_")
	row.add_theme_constant_override("separation", 4)
	row.add_child(line)
	var mark := UiKit.label("(long)", UiKit.INK_FAINT, SMALL_PRINT)
	mark.name = "Long_%s" % str(choice["id"]).replace(":", "_")
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(mark)
	return row


## A subject on the index with something new on it since the clerk last
## asked (dialog D3), with "(new)" after it in faint ink; any other line as
## it is.
func _marked_new(line: Button, choice: Dictionary) -> Control:
	if not bool(choice.get("new", false)):
		return line
	var row := HBoxContainer.new()
	row.name = "NewRow_%s" % str(choice["id"]).replace(":", "_")
	row.add_theme_constant_override("separation", 4)
	row.add_child(line)
	var mark := UiKit.label("(new)", UiKit.INK_FAINT, SMALL_PRINT)
	mark.name = "New_%s" % str(choice["id"]).replace(":", "_")
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(mark)
	return row


static func _is_topic(choice: Dictionary) -> bool:
	return bool(choice.get("topic", false)) or choice.has("heading")


## Prints a heading when it changes. Returns the heading now showing.
func _head_for(choice: Dictionary, showing: String, suffix: String) -> String:
	var heading := str(choice.get("heading", ""))
	if heading != showing and not heading.is_empty():
		var title := add_section(heading)
		title.name = "Heading_%s%s" % [heading, suffix]
	return heading


## A line to click: printed for a topic, in the clerk's hand for the rest.
## on_press, if given, is called in place of sending the choice.
func _line(choice: Dictionary, in_hand: bool, on_press: Callable = Callable()) -> Button:
	var choice_id := str(choice["id"])
	# A topic id such as "person:a2" is named Choice_person_a2: node names cannot hold a colon.
	var line := Button.new()
	line.name = "Choice_%s" % choice_id.replace(":", "_")
	line.text = str(choice["text"])
	line.flat = true
	line.alignment = HORIZONTAL_ALIGNMENT_LEFT
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.focus_mode = Control.FOCUS_NONE
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	line.add_theme_font_override("font", UiKit.hand_font() if in_hand else UiKit.BODY_FONT)
	line.add_theme_font_size_override("font_size", UiKit.fs(PRINT_SIZE + (2 if in_hand else 0)))
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var box := StyleBoxEmpty.new()
		box.content_margin_left = 3
		box.content_margin_top = 2
		box.content_margin_bottom = 2
		line.add_theme_stylebox_override(state, box)
	var ink := UiKit.HAND_INK if in_hand else UiKit.INK
	line.add_theme_color_override("font_color", ink)
	line.add_theme_color_override("font_focus_color", ink)
	line.add_theme_color_override("font_hover_color", UiKit.INK_DANGER.darkened(0.2))
	line.add_theme_color_override("font_pressed_color", UiKit.INK_DANGER)
	# One that cannot be raised now is printed faint.
	line.add_theme_color_override("font_disabled_color", Color(UiKit.PRINT_FADED, 0.75))
	var off := bool(choice.get("disabled", false))
	line.set_meta("off", off)
	line.disabled = off or not _enabled
	if on_press.is_valid():
		line.pressed.connect(on_press)
	elif choice.has("picks"):
		line.pressed.connect(func() -> void:
			_picking = {"choice": choice}
			_show())
	else:
		line.pressed.connect(func() -> void: choice_pressed.emit(choice_id))
	_order.append(line)
	return line


# --- A choice made in steps ----------------------------------------------------------------


## A rumour being started: about whom, saying what, and with whom or on which
## job where the wording needs one. Each is a printed list to ring; "Say it"
## sends the whole. Back goes to the topics.
func _show_picks() -> void:
	var picks: Dictionary = (_picking["choice"] as Dictionary)["picks"]
	var about := str(_picking.get("about", ""))
	var title := add_section("About whom?")
	title.name = "PickHeading"
	var missing := ""
	if about.is_empty():
		_pick_next = title
		missing = "pick whom it is about"
	_pick_list("PickAbout", picks.get("about", []), about, func(option: Dictionary) -> void:
		_picking = {"choice": _picking["choice"], "about": str(option["id"])}
		_show())
	var template: Dictionary = _picking.get("template", {})
	var need := str(template.get("needs", ""))
	if not about.is_empty():
		var saying: Array = []
		for option: Dictionary in picks.get("templates", []):
			var wants := str(option.get("needs", ""))
			if (wants == "person" and _others(picks, about).is_empty()) \
					or (wants == "quest" and ((picks.get("quests", {}) as Dictionary).get(about, []) as Array).is_empty()):
				continue
			saying.append(option)
		var what := add_section("Saying what?")
		if (_picking.get("template", {}) as Dictionary).is_empty():
			_pick_next = what
			missing = "pick what to say"
		_pick_list("PickTemplate", saying, str(template.get("id", "")), func(option: Dictionary) -> void:
			_picking["template"] = option
			_picking.erase("with")
			_show())
	if not need.is_empty():
		var with := add_section("With whom?" if need == "person" else "On which job?")
		if str(_picking.get("with", "")).is_empty():
			_pick_next = with
			missing = "pick with whom" if need == "person" else "pick which job"
		var options: Array = _others(picks, about) if need == "person" else (picks.get("quests", {}) as Dictionary).get(about, [])
		_pick_list("PickWith", options, str(_picking.get("with", "")), func(option: Dictionary) -> void:
			_picking["with"] = str(option["id"])
			_show())
	var complete := not template.is_empty() and (need.is_empty() or not str(_picking.get("with", "")).is_empty())
	var say_it := _line({"id": "say_it", "text": "Say it" if complete else "Say it (%s)" % missing, "disabled": not complete}, true, func() -> void:
		var choice_id := "invent:%s:%s:%s" % [template["id"], about, str(_picking.get("with", ""))]
		_picking = {}
		choice_pressed.emit(choice_id))
	say_it.name = "SayIt"
	foot.add_child(say_it)
	var back := _line({"id": "back", "text": "Back"}, true, func() -> void:
		_picking = {}
		_show())
	back.name = "PickBack"
	foot.add_child(back)


func _pick_list(node_name: String, options: Array, picked: String, on_pick: Callable) -> void:
	var list := Choices.new(node_name)
	list.wrap_at = page_width()
	for option: Dictionary in options:
		list.add_item(str(option["text"]), str(option["id"]), "Choice_pick_%s" % str(option["id"]).replace(":", "_"))
		list.set_item_metadata(list.item_count - 1, option)
	list.select_id(picked)
	list.disabled = not _enabled
	list.item_selected.connect(func(index: int) -> void: on_pick.call(list.get_item_metadata(index)))
	add_block(list)


## Everyone in the picks but whom it is about.
func _others(picks: Dictionary, about: String) -> Array:
	return (picks.get("people", []) as Array).filter(func(person: Dictionary) -> bool: return person["id"] != about)


# --- The back: the transcript ---------------------------------------------------------------


func _show_transcript() -> void:
	var player := str(_view.get("player", "clerk"))
	var transcript: Array = _view.get("transcript", [])
	if transcript.is_empty():
		add_text("Nothing said yet.", "faint")
	for line: Dictionary in transcript:
		var speaker := str(line.get("speaker", ""))
		var index := int(line.get("index", -1))
		var words := str(line["text"])
		if speaker == "narrator":
			var told := UiKit.wrapped(words, UiKit.INK_FAINT, SMALL_PRINT)
			told.add_theme_font_override("font", UiKit.italic_font())
			told.name = "Told_%d" % index
			add_block(told)
			continue
		var mine := speaker == player
		var said := UiKit.wrapped(words if mine else "%s: %s" % [line.get("name", ""), words],
			UiKit.HAND_INK if mine else UiKit.INK, PRINT_SIZE + (1 if mine else 0))
		said.name = "Line_%d" % index
		if mine:
			said.add_theme_font_override("font", UiKit.hand_font())
		elif str(line.get("mark", "")) == "italics":
			said.add_theme_font_override("font", UiKit.italic_font())
		if line.get("can_recall", false) and not mine:
			said.mouse_filter = Control.MOUSE_FILTER_STOP
			said.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			said.tooltip_text = "What do you know about this?"
			said.gui_input.connect(func(event: InputEvent) -> void:
				var click := event as InputEventMouseButton
				if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
					recall_requested.emit(index))
		add_block(said)
		if not str(line.get("aside", "")).is_empty():
			var aside := UiKit.wrapped(str(line["aside"]), UiKit.INK_FAINT, SMALL_PRINT)
			aside.name = "Aside_%d" % index
			add_block(aside)


# --- Keys -----------------------------------------------------------------------------------


func _on_page(line: Control) -> bool:
	return line.global_position.x > global_position.x - 30.0


## Keys 1 to 9 pick the lines on the page showing, in reading order.
func _unhandled_key_input(event: InputEvent) -> void:
	var pressed := event as InputEventKey
	if pressed == null or not pressed.pressed or pressed.echo or not is_visible_in_tree() or _side != 1:
		return
	var index := -1
	if pressed.keycode >= KEY_1 and pressed.keycode <= KEY_9:
		index = pressed.keycode - KEY_1
	elif pressed.keycode >= KEY_KP_1 and pressed.keycode <= KEY_KP_9:
		index = pressed.keycode - KEY_KP_1
	if index < 0 or index >= MAX_HOTKEYS:
		return
	var lines := lines_on_page()
	if index < lines.size() and not lines[index].disabled:
		get_viewport().set_input_as_handled()
		lines[index].pressed.emit()
