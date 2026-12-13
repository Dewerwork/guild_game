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
## With nothing marked and nothing to answer, a lesson is on the note but the
## screen does not show how: the hand-holding has a hole. It clicks the
## note's "Skip this lesson", says yes when asked, and goes on, and the lesson ends skipped, which the
## test reports. When the note asks for nothing, it does what the note then
## says: goes back to the hall (Esc) and clicks the snuffer to end the day.

const GuideMarks := preload("res://ui/onboarding/guide_marks.gd")

const KEYS := {"Down": KEY_DOWN, "Up": KEY_UP, "Left": KEY_LEFT, "Right": KEY_RIGHT, "Esc": KEY_ESCAPE, "Enter": KEY_ENTER}

var main: Control
## What it did, a line a turn: "[lesson/step] what".
var log: Array[String] = []
## Why it stopped, when it could do nothing: the note's words.
var stuck: String = ""
## The lessons it had to let go because nothing was marked.
var holes: Array[String] = []
## Called, and waited for, before each turn: the screenshots look here.
var before_turn: Callable = Callable()
## Prints each turn as it is taken.
var loud: bool = false
## How many turns running the screen has looked the same.
var _same: int = 0
## How many turns running it has been on one step, and the most a step takes.
const ROUND_AND_ROUND := 40
var _on_step: int = 0
var _step: String = ""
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
		if before_turn.is_valid():
			await before_turn.call()
		var did := turn_once()
		log.append("[%s] %s" % [main.guide.step_key(), did if not did.is_empty() else "nothing to do"])
		if loud:
			print("L%d d%d %s | in %s%s, %s" % [log.size(), int(main.sim.view()["day"]), log[-1], main.view_manager.current(),
				" tags" if main.option_tags.is_open() else "", main._counter.get("key", "")], _sheet())
		await _frames(3)
		var now := _looks()
		_same = _same + 1 if now == _was or did.is_empty() else 0
		_was = now
		# Round and round on one step is as stuck as standing still.
		var step: String = main.guide.step_key()
		_on_step = _on_step + 1 if step == _step and not step.is_empty() else 0
		_step = step
		if _on_step >= ROUND_AND_ROUND:
			_same = 6
			_on_step = 0
		if _same >= 6 and _give_up():
			_same = 0
			continue
		if _same >= 6:
			var words: Array = main.guide.slip.words()
			stuck = "Stuck on \"%s\" (%s). Last turns: %s" % [words[0], words[1], " | ".join(PackedStringArray(log.slice(-8)))]
			return false
	stuck = "Ran out of turns. Last: %s" % " | ".join(PackedStringArray(log.slice(-8)))
	return false


## The lines on the question sheet, as they read now.
func _sheet() -> String:
	var out := ""
	if main.question_sheet.is_visible_in_tree():
		for line: Button in main.question_sheet.lines_on_page():
			out += "%s%s; " % ["" if not line.disabled else "(x)", line.text.left(28)]
	return out


## Going round in a ring on one lesson: what is marked does not get it done.
## It lets the lesson go, as the note offers, and the test hears of it.
func _give_up() -> bool:
	var let_go := main.guide.slip.find_child("SlipSkip", true, false) as Button
	if main.guide.step_key().is_empty() or let_go == null or not let_go.is_visible_in_tree():
		return false
	holes.append("%s: %s (the marks went nowhere)" % [main.guide.step_key(), main.guide.slip.words()[0]])
	log.append("[%s] LET IT GO (the marks went nowhere)" % main.guide.step_key())
	for _i: int in range(8):
		if let_go.is_visible_in_tree() and main._top_paper() == null and not main._any_dialog_open() and not main.option_tags.is_open():
			break
		_press(KEY_ESCAPE)
	_click(let_go.get_global_rect().get_center())
	return true


## Does the one thing the screen shows. Returns what it did, or "".
func turn_once() -> String:
	# The note asked "Skip it?": the skip it began is meant.
	var yes := main.guide.slip.find_child("SlipSkipYes", true, false) as Button
	if yes != null and yes.is_visible_in_tree():
		_click(yes.get_global_rect().get_center())
		return "said yes, skip it"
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
	if str(counter.get("kind", "")) == "staff" and main.view_manager.current() == "talk" and not main.guide.word_waiting().is_empty():
		for line: Button in main.question_sheet.lines_on_page():
			if not line.disabled and line.is_visible_in_tree():
				_click(line.get_global_rect().get_center())
				return "answered: %s" % line.text
	var let_go := main.guide.slip.find_child("SlipSkip", true, false) as Button
	if not main.guide.step_key().is_empty():
		if let_go != null and let_go.is_visible_in_tree():
			holes.append("%s: %s" % [main.guide.step_key(), main.guide.slip.words()[0]])
			_click(let_go.get_global_rect().get_center())
			return "LET IT GO (nothing was marked)"
		return ""
	if not main.guide.word_waiting().is_empty():
		return ""
	# Nothing is asked: the day is ended, as the note says.
	if main.view_manager.current() != "desk" or main._top_paper() != null or main._any_dialog_open():
		_press(KEY_ESCAPE)
		return "stepped back (Esc)"
	_click(main.desk_view.end_day.get_global_rect().get_center())
	return "clicked the snuffer"


## The screen, as far as this player can tell one moment from the next.
func _looks() -> String:
	var marks: Dictionary = main.guide.marks.shown()
	var at := ""
	for key: String in marks:
		at += "%s@%s " % [key, (marks[key] as Control).global_position]
	# A page turned is a step on, as it is for someone turning to the notes.
	var pages := ""
	for paper: Node in main.get_tree().get_nodes_in_group("papers"):
		if (paper as Control).is_visible_in_tree():
			pages += "%s:%d " % [paper.name, int(paper.get("page"))]
	return "%s %s %s %s %s %s %s %s" % [main.guide.step_key(), main.view_manager.current(), at,
		main.option_tags.visible, main.stamp_hand.held, main.guide.word_waiting(), _sheet(), pages]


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
