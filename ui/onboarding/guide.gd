extends Control
## The tutorial week on screen (onboarding build brief, part 3): the outgoing
## clerk's figure, what she says, what she points at and her crib book, all
## from onboarding_view() and take_guide_lines(). Main makes one of these,
## calls refresh() whenever it refreshes and moved() when the view changes.
## In a campaign begun without her the view is {} and nothing here shows.
##
## Her note (task_slip.gd) is on screen in every view: what to do now and
## how. Her lines are scene bubbles above her head, one at a time. The line
## that goes with the open lesson stays up until the next or a click, comes
## back whenever the clerk is back in a view where she can be heard, and is
## said again when she is clicked. In the talk view her lines join the
## bubble column if it is her the clerk is talking to; with anyone else a
## step's line shows as narration at the clerk's elbow and the rest wait.
## A room keeper's lesson is said by the keeper, in their room.
##
## She watches the clock: a clerk who has made no headway on a step for
## STUCK_FIRST seconds is told how it is done, and again every STUCK_AGAIN.
## She also tells the game what the clerk has done on screen that is no
## action of the game's (a view looked at, a stamp picked up, tags opened),
## which a step may be waiting for.

const UiKit := preload("res://ui/ui_kit.gd")
const Bubbles := preload("res://ui/bubbles.gd")
const GuideMarks := preload("res://ui/onboarding/guide_marks.gd")
const GuideTargets := preload("res://ui/onboarding/guide_targets.gd")
const CribBook := preload("res://ui/onboarding/crib_book.gd")
const TaskSlip := preload("res://ui/onboarding/task_slip.gd")
const HallwayView := preload("res://ui/views/hallway_view.gd")

## How long a line is held: a moment, and more for each letter.
const HOLD_LEAST := 2.5
const HOLD_PER_LETTER := 0.06
## Where her words rise from when she is out of sight: the desk's far edge.
const EDGE_ANCHOR := Vector2(1830, 150)
## How often the marks are put back beside things that move.
const MARK_STEP := 0.1
## How long the clerk may sit on one step before she says how it is done,
## and how long before she says it again.
const STUCK_FIRST := 20.0
const STUCK_AGAIN := 30.0
## The kinds of line that belong to the open lesson and are kept up.
const KEPT_KINDS: Array[String] = ["say", "step", "how", "nudge"]

var main: Control
var says: Bubbles
var marks: GuideMarks
var crib_book: CribBook
var slip: TaskSlip

var _view: Dictionary = {}
var _waiting: Array[Dictionary] = []
var _held: Control = null
var _held_left: float = 0.0
var _said: int = 0
var _mark_clock: float = 0.0
## Whether the line in the air is one that stays (the open lesson's).
var _held_kept: bool = false
## The open lesson's last line, to say again.
var _last: Dictionary = {}
## How long the clerk has been on the step the note shows, and which step.
var _idle: float = 0.0
var _idle_step: String = ""
var _stuck_at: float = STUCK_FIRST
## What the clerk is doing on screen, as last told to the game.
var _doing: Dictionary = {}
var _notes_were: String = ""
## The slip last brought to the top of the cork for her to point at.
var _fronted: String = ""


func _init(owner_screen: Control) -> void:
	name = "Guide"
	main = owner_screen
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	says = Bubbles.new()
	says.name = "GuideBubbles"
	add_child(says)
	marks = GuideMarks.new()
	add_child(marks)
	crib_book = CribBook.new()
	slip = TaskSlip.new()
	slip.let_go_pressed.connect(func() -> void: noticed("let_go"))
	slip.show_pressed.connect(show_me)
	add_child(slip)


## Whether this campaign began with the tutorial week (and so has the book).
func is_on() -> bool:
	return not _view.is_empty()


## The view last read: onboarding_view().
func view() -> Dictionary:
	return _view


## Reads the week again and shows it: her figure, her lines, her marks.
func refresh() -> void:
	_view = main.sim.onboarding_view()
	var guide: Dictionary = _view.get("guide", {})
	main.hall.show_guide(guide)
	main.desk_view.show_guide(guide)
	main.shelf_view.show_crib_book(is_on())
	marks.quick = main.skip_moves
	slip.quick = main.skip_moves
	_show_slip()
	if not is_on():
		_waiting.clear()
		_last = {}
		_release()
		marks.clear()
		return
	var step := step_key()
	if step != _idle_step:
		_idle_step = step
		_idle = 0.0
		_stuck_at = STUCK_FIRST
		_doing.clear()
		if (_view.get("task", {}) as Dictionary).is_empty():
			_last = {}
	_waiting.append_array(main.sim.take_guide_lines())
	if crib_book.visible:
		crib_book.show_pages(_view["crib"])
	_say_what_can_be()
	place_marks()


## The view on screen changed: a line in the air is left behind, the marks
## are put where they belong in the new view, and lines that were waiting
## for this view are said.
func moved() -> void:
	_release(false)
	if is_on():
		if bool(_view.get("active", false)):
			main.sim.noticed("view:%s" % main.view_manager.current())
			refresh()
			return
		_say_what_can_be()
		place_marks()


func _show_slip() -> void:
	var reading := "Press Esc, or click anywhere off the page, to put it down. %s is waiting to speak to you." \
		% str((_view.get("guide", {}) as Dictionary).get("short_name", "")) if main._letter_open else ""
	var counter: Dictionary = main._counter
	var with_another: bool = not counter.is_empty() and str(counter.get("kind", "")) != "staff"
	slip.show_task(_view, main.view_manager.current() == "talk" and not main.view_manager.is_moving(), reading, with_another)


## The lesson and step the note shows, as one word; "" for none.
func step_key() -> String:
	var task: Dictionary = _view.get("task", {})
	return "" if task.is_empty() else "%s/%d" % [task["lesson"], int(task["step"])]


## "Show me" on the note: how the step is done is said again and the mark
## on screen flashes. Nothing in the week changes.
func show_me() -> void:
	if not is_on():
		return
	_idle = 0.0
	if not step_key().is_empty():
		noticed("stuck")
	place_marks()
	marks.flash()


## What the note says when no lesson is on offer: what the desk needs, or
## that the day can end. {} while a lesson is on offer.
func standing() -> Dictionary:
	return _view.get("standing", {}) if (_view.get("task", {}) as Dictionary).is_empty() else {}


## Says the open lesson's line again: she was clicked, or the clerk is back.
func say_again() -> void:
	if is_on() and _held == null and _waiting.is_empty() and not _last.is_empty():
		_say(_last, main.view_manager.current())


## Something she says that belongs to no lesson, said now over whatever
## was in the air.
func say_aside(text: String) -> void:
	var guide: Dictionary = _view.get("guide", {})
	_release(false)
	_waiting.push_front({"who": str(guide.get("id", "")), "name": str(guide.get("name", "")),
		"short_name": str(guide.get("short_name", "")), "room": "", "is_guide": true, "text": text,
		"lesson": "", "kind": "aside", "in_talk": true})
	_say_what_can_be()


## Whether a scene of hers is waiting that the screen has not yet opened by
## itself: the beat's id, or "".
func word_waiting() -> String:
	var guide: Dictionary = _view.get("guide", {})
	return str(guide.get("word", "")) if bool(guide.get("has_word", false)) else ""


## Tells the game the clerk looked at something that is no action (the desk
## top, a book), which a lesson may be waiting for.
func noticed(what: String) -> void:
	if is_on() and bool(_view.get("active", false)):
		main.sim.noticed(what)
		refresh()


## Opens the crib book on the desk.
func open_crib_book() -> void:
	if is_on():
		crib_book.open_book(_view["crib"])


## The lines still waiting to be said.
func waiting() -> Array[Dictionary]:
	return _waiting


# --- Her lines --------------------------------------------------------------------


func _say_what_can_be() -> void:
	var now: String = main.view_manager.current()
	var i := 0
	while i < _waiting.size():
		if _held != null and not main.skip_moves and now != "talk":
			return
		if _say(_waiting[i], now):
			_waiting.remove_at(i)
		else:
			i += 1
	if _held == null and _waiting.is_empty() and not _last.is_empty() and now != "talk" and not main.view_manager.is_moving():
		_say(_last, now)


## Says one line if it can be said in the view on screen. Returns whether it
## is dealt with (said, or dropped because its speaker has gone).
func _say(line: Dictionary, now: String) -> bool:
	var who := str(line["who"])
	var is_guide := bool(line["is_guide"])
	_said += 1
	var shown := {"speaker": who, "name": str(line["name"]), "text": UiKit.speech(str(line["text"])), "index": -100 - _said}
	if now == "talk":
		var counter: Dictionary = main._counter
		if str(counter.get("kind", "")) == "staff" and str(counter.get("id", "")) == who:
			main.talk_view.bubbles.say(shown, false, main.talk_view.head_x(who))
			if is_guide and str(line.get("kind", "")) in KEPT_KINDS:
				_last = line
			return true
		if is_guide and (bool(line.get("in_talk", false)) or str(line.get("kind", "")) in ["step", "how"]):
			# At the clerk's elbow, mid-conversation: narration, not a bubble.
			main.talk_view.bubbles.say({"speaker": "narrator", "name": "", "index": shown["index"],
				"text": "%s: %s" % [str(line["short_name"]), shown["text"]]})
			return true
		return false
	if main.view_manager.is_moving():
		return false
	var anchor := EDGE_ANCHOR
	if is_guide:
		if str((_view.get("guide", {}) as Dictionary).get("at", "gone")) == "gone":
			return true
		var figure: Control = main.hall.guide_figure()
		if now == "desk" and figure != null:
			anchor = main.hall.head_of(figure)
		else:
			anchor = main.get_global_transform() * EDGE_ANCHOR
	else:
		# A keeper speaks in their own room, when the clerk is there.
		if not main.rooms.has(now) or str(HallwayView.SIM_ROOMS.get(now, now)) != str(line["room"]):
			return false
		anchor = main.rooms[now].anchor_for(str(line["name"]))
	_held = says.say(shown, anchor)
	_held_left = HOLD_LEAST + HOLD_PER_LETTER * str(line["text"]).length()
	# The open lesson's own line is kept up, and kept to say again.
	_held_kept = is_guide and str(line.get("kind", "")) in KEPT_KINDS and not (_view.get("task", {}) as Dictionary).is_empty()
	if _held_kept:
		_last = line
	return true


## Lets go of the line in the air; then, unless told not to, says the next.
func _release(then_next: bool = true) -> void:
	_held = null
	_held_left = 0.0
	says.clear()
	if then_next and is_on():
		_say_what_can_be()


func _process(delta: float) -> void:
	if _held != null:
		_held_left -= delta
		# A kept line gives way once read if another is waiting; else it stays.
		if _held_left <= 0.0 and (not _held_kept or not _waiting.is_empty()):
			_release()
	if is_on():
		_mark_clock += delta
		if _mark_clock >= MARK_STEP:
			_mark_clock = 0.0
			tick()
		if bool(_view.get("active", false)) and not _idle_step.is_empty() and not _reading():
			_idle += delta
			if _idle >= _stuck_at:
				_stuck_at = _idle + STUCK_AGAIN
				noticed("stuck")


## Ten times a second: the week is read again (a note kept or a form sealed
## may have finished the step with no word to the screen), what the clerk is
## doing is told to the game, the marks are put by the next thing to click,
## and a scene of hers that is waiting is opened.
func tick() -> void:
	if not is_on():
		return
	refresh()
	watch()
	main.hear_guide()


## Whether the clerk is reading something that is not the step: a notice, a
## book, or a talk with the guide herself. The clock waits.
func _reading() -> bool:
	var counter: Dictionary = main._counter
	var with_guide: bool = str(counter.get("kind", "")) == "staff" and main.view_manager.current() == "talk"
	return with_guide or main.notice_dialog.visible


## Tells the game what the clerk is doing on screen that a step may be
## waiting for, each time it becomes so: tags open on someone, a stamp or a
## slip in hand, a file or the dispatch form open, someone called over.
func watch() -> void:
	if not bool(_view.get("active", false)) or _idle_step.is_empty():
		return
	var tags: Control = main.option_tags
	var held: Dictionary = main.hands.next_item()
	# What a file's notes said when it was opened, to know when more is written.
	if main.file_dialog.visible and not bool(_doing.get("file", false)):
		_notes_were = main.file_dialog.notes_text()
	var now := {
		"tags:%s" % str(tags.get("kind")): tags.visible,
		"stamp_in_hand": main.stamp_hand.is_holding(),
		"slip_in_hand": str(held.get("kind", "")) == "slip",
		"file": main.file_dialog.visible,
		"wrote": main.file_dialog.visible and main.file_dialog.notes_text() != _notes_were,
		# The dispatch form, or the job's slip it starts as on the desk (DS6).
		"form:dispatch": main.dispatch_form.is_visible_in_tree() or main.desk_view.job_slip.is_visible_in_tree(),
		"called": not main.called_over().is_empty(),
	}
	var told := false
	for what: String in now:
		if bool(now[what]) and not bool(_doing.get(what, false)):
			main.sim.noticed(what)
			told = true
	if bool(now.get("tags:guide", false)) and not bool(_doing.get("tags:guide", false)):
		say_again()
	if not told and now != _doing and not _doing.is_empty():
		# Something was put down or closed: what it did (a note kept, a
		# form sealed) may have finished the step.
		main.sim.noticed("screen")
		told = true
	_doing = now
	if told:
		refresh()


## A click on her line puts it aside and brings the next; the click still
## goes to whatever lies under it.
func _input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and _held != null \
			and is_instance_valid(_held) and _held.get_global_rect().has_point(click.global_position):
		_held_kept = false
		_release(not _waiting.is_empty())


# --- Her marks ---------------------------------------------------------------------


## What the mark now on screen asks for, for the note: the key to press for
## an arrow, or what to click.
func _now_line(wanted: Array) -> String:
	if wanted.is_empty():
		return ""
	var row: Dictionary = wanted[0]
	var key := str(row["key"])
	if bool(row["way"]):
		var press := str(row.get("press", ""))
		return "Now: click where the chalk arrow points." if press.is_empty() \
			else "Now: press %s. The chalk arrow shows the way." % press
	if key.begins_with("tag:"):
		return "Now: click the ringed choice in the list."
	if str(row["mark"]) == "tag":
		return "Now: click the one with the red wax tag."
	if main.stamp_hand.is_holding():
		return "Now: click the ringed box to press the stamp."
	return "Now: click what is ringed in chalk."


## Marks the next thing to click: the first of what she is pointing at that
## can be found in the view on screen (a step lists them in the order they
## are clicked), or the arrow that leads to it. While someone's tags are
## open only a tag is marked. When a scene of hers is waiting she herself is
## marked. She turns to face what is marked.
func place_marks() -> void:
	var wanted: Array = []
	if bool(_view.get("active", false)) and not main.view_manager.is_moving() and not main.notice_dialog.visible:
		var now: String = main.view_manager.current()
		var keys: Array = (_view.get("points_at", []) as Array).duplicate()
		if not standing().is_empty():
			keys = (standing().get("points_at", []) as Array).duplicate()
		var counter: Dictionary = main._counter
		var with_her: bool = now == "talk" and str(counter.get("kind", "")) == "staff" \
			and str(counter.get("id", "")) == str((_view.get("guide", {}) as Dictionary).get("id", ""))
		if not word_waiting().is_empty() and (with_her or counter.is_empty()):
			# Her scene: the answers on the sheet while she is being heard,
			# and herself (then her tag) until she is. She does not call
			# the clerk away from someone at the counter.
			keys = ["question_sheet"] if with_her else ["tag:guide_talk", "guide"]
		# With someone's tags open, the tag to pick comes first; if none of
		# hers is among them, whatever else she points at.
		if main.option_tags.is_open():
			keys.sort_custom(func(a: Variant, b: Variant) -> bool:
				return str(a).begins_with("tag:") and not str(b).begins_with("tag:"))
		var poor := {}
		for key: Variant in keys:
			var found := GuideTargets.find(main, str(key), now)
			if bool(found.get("poor", false)):
				# Only a sliver of them shows: kept in case nothing better is.
				if poor.is_empty():
					poor = found
				continue
			if not found.is_empty():
				if str(key).begins_with("slip:") and now == "board" and _fronted != str(key):
					# A slip she points at on the cork is the one on top.
					_fronted = str(key)
					main.layout.bring_to_front(str(key).get_slice(":", 1))
					main.board_view.redraw()
					found = GuideTargets.find(main, str(key), now)
				wanted.append(found)
				break
		if wanted.is_empty() and not poor.is_empty():
			wanted.append(poor)
		if wanted.is_empty() and with_her and word_waiting().is_empty() and not step_key().is_empty():
			# She has said her piece and the work is elsewhere: the way out.
			wanted.append(GuideTargets.leave(main))
	marks.show_marks(wanted)
	slip.show_now(_now_line(wanted))
	_show_slip()
	var covered: Array[Rect2] = []
	for mark: Control in marks.shown().values():
		covered.append(mark.get_global_rect())
	slip.avoid(covered)
	for row: Dictionary in wanted:
		if str(row["key"]) != "guide":
			main.hall.guide_faces((row["rect"] as Rect2).get_center())
			break
