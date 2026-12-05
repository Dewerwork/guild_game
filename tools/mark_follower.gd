extends RefCounted
## A player who knows nothing but the screen, for proving the tutorial week
## can be followed (tests/test_ui_onboarding_follow.gd). It never reads the
## game's state to decide what to do. Each turn it does the one thing the
## screen shows:
##
## - a notice lying open is put down with Esc (the letter says so);
## - a mark that is an arrow with a key on it: that key is pressed;
## - any other mark: whatever is under its middle is clicked;
## - a text field with the caret in it: a few words are typed, then Esc;
## - talking with the guide, with nothing marked: the first line on the
##   sheet is clicked (the note says "click an answer, or press 1").
##
## With nothing marked and nothing to answer it is stuck, and says what the
## note was asking for, which is where the hand-holding has a hole.

const GuideMarks := preload("res://ui/onboarding/guide_marks.gd")

const KEYS := {"Down": KEY_DOWN, "Up": KEY_UP, "Left": KEY_LEFT, "Right": KEY_RIGHT, "Esc": KEY_ESCAPE, "Enter": KEY_ENTER}

var main: Control
## What it did, a line a turn: "[lesson/step] what".
var log: Array[String] = []
## Why it stopped, when it could do nothing: the note's words.
var stuck: String = ""
## How many turns running the screen has looked the same.
var _same: int = 0
var _was: String = ""
var _typed: Dictionary = {}


func _init(screen: Control) -> void:
	main = screen


## Plays until `done` says so, the follower is stuck, or `most` turns have
## gone. Returns whether `done` came true.
func play(done: Callable, most: int = 400) -> bool:
	stuck = ""
	_same = 0
	for turn: int in range(most):
		await _frames(3)
		if done.call():
			return true
		var did := turn_once()
		log.append("[%s] %s" % [main.guide.step_key(), did if not did.is_empty() else "nothing to do"])
		await _frames(3)
		var now := _looks()
		_same = _same + 1 if now == _was or did.is_empty() else 0
		_was = now
		if _same >= 6:
			var words: Array = main.guide.slip.words()
			stuck = "Stuck on \"%s\" (%s). Last turns: %s" % [words[0], words[1], " | ".join(PackedStringArray(log.slice(-8)))]
			return false
	stuck = "Ran out of turns. Last: %s" % " | ".join(PackedStringArray(log.slice(-8)))
	return false


## Does the one thing the screen shows. Returns what it did, or "".
func turn_once() -> String:
	if main.notice_dialog.visible:
		_press(KEY_ESCAPE)
		return "put the notice down (Esc)"
	var field := main.get_viewport().gui_get_focus_owner()
	if field != null and main._typing() and field.is_visible_in_tree():
		if not _typed.has(field.get_instance_id()):
			_typed[field.get_instance_id()] = true
			_type("as told")
			return "typed a line"
		_press(KEY_ESCAPE)
		return "left the page (Esc)"
	# What is marked now (the screen puts the marks right ten times a second).
	main.guide.tick()
	var marks: Dictionary = main.guide.marks.shown()
	for key: String in marks:
		var mark := marks[key] as GuideMarks.Mark
		if mark.way and not mark.key.is_empty():
			_press(int(KEYS.get(mark.key, KEY_ESCAPE)))
			return "pressed %s (toward %s)" % [mark.key, key]
		var at: Vector2 = (mark.get_meta("rect") as Rect2).get_center()
		_click(at)
		return "clicked %s" % key
	var counter: Dictionary = main._counter
	if str(counter.get("kind", "")) == "staff" and main.view_manager.current() == "talk":
		for line: Button in main.question_sheet.lines_on_page():
			if not line.disabled and line.is_visible_in_tree():
				_click(line.get_global_rect().get_center())
				return "answered: %s" % line.text
	return ""


## The screen, as far as this player can tell one moment from the next.
func _looks() -> String:
	var marks: Dictionary = main.guide.marks.shown()
	var at := ""
	for key: String in marks:
		at += "%s@%s " % [key, (marks[key] as Control).global_position]
	return "%s %s %s %s %s %s" % [main.guide.step_key(), main.view_manager.current(), at,
		main.option_tags.visible, main.stamp_hand.held, main.guide.word_waiting()]


func _frames(count: int) -> void:
	for i: int in range(count):
		await main.get_tree().process_frame


func _click(at: Vector2) -> void:
	var viewport := main.get_viewport()
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	viewport.push_input(move, true)
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = at
		click.global_position = at
		viewport.push_input(click, true)


func _press(keycode: int) -> void:
	for pressed: bool in [true, false]:
		var key := InputEventKey.new()
		key.keycode = keycode as Key
		key.physical_keycode = keycode as Key
		key.pressed = pressed
		main.get_viewport().push_input(key)


func _type(text: String) -> void:
	for letter: String in text:
		var key := InputEventKey.new()
		key.unicode = letter.unicode_at(0)
		key.keycode = (KEY_SPACE if letter == " " else letter.to_upper().unicode_at(0)) as Key
		key.pressed = true
		main.get_viewport().push_input(key)
