extends Control
## The tutorial week on screen (onboarding build brief, part 3): the outgoing
## clerk's figure, what she says, what she points at and her crib book, all
## from onboarding_view() and take_guide_lines(). Main makes one of these,
## calls refresh() whenever it refreshes and moved() when the view changes.
## In a campaign begun without her the view is {} and nothing here shows.
##
## Her lines are scene bubbles above her head, one at a time, each held for
## its reading time or until clicked. In the talk view they join the bubble
## column if it is her the clerk is talking to; with anyone else they wait,
## unless the lesson says "in_talk", when they show as a line of narration.
## A room keeper's lesson is said by the keeper, in their room.

const UiKit := preload("res://ui/ui_kit.gd")
const Bubbles := preload("res://ui/bubbles.gd")
const GuideMarks := preload("res://ui/onboarding/guide_marks.gd")
const GuideTargets := preload("res://ui/onboarding/guide_targets.gd")
const CribBook := preload("res://ui/onboarding/crib_book.gd")
const HallwayView := preload("res://ui/views/hallway_view.gd")

## How long a line is held: a moment, and more for each letter.
const HOLD_LEAST := 2.5
const HOLD_PER_LETTER := 0.06
## Where her words rise from when she is out of sight: the desk's far edge.
const EDGE_ANCHOR := Vector2(1830, 150)
## How often the marks are put back beside things that move.
const MARK_STEP := 0.1

var main: Control
var says: Bubbles
var marks: GuideMarks
var crib_book: CribBook

var _view: Dictionary = {}
var _waiting: Array[Dictionary] = []
var _held: Control = null
var _held_left: float = 0.0
var _said: int = 0
var _mark_clock: float = 0.0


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
	main.desk_top_view.show_guide(guide)
	main.shelf_view.show_crib_book(is_on())
	marks.quick = main.skip_moves
	if not is_on():
		_waiting.clear()
		_release()
		marks.clear()
		return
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
		_say_what_can_be()
		place_marks()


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
			return true
		if is_guide and bool(line.get("in_talk", false)):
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
		if _held_left <= 0.0:
			_release()
	if is_on():
		_mark_clock += delta
		if _mark_clock >= MARK_STEP:
			_mark_clock = 0.0
			place_marks()


## A click on her line puts it aside and brings the next; the click still
## goes to whatever lies under it.
func _input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and _held != null \
			and is_instance_valid(_held) and _held.get_global_rect().has_point(click.global_position):
		_release()


# --- Her marks ---------------------------------------------------------------------


## Puts a mark by everything she is pointing at that can be marked in the
## view on screen, and turns her to face the first of them.
func place_marks() -> void:
	var wanted: Array = []
	if bool(_view.get("active", false)) and not main.view_manager.is_moving():
		var now: String = main.view_manager.current()
		for key: Variant in _view.get("points_at", []):
			var found := GuideTargets.find(main, str(key), now)
			if not found.is_empty():
				wanted.append(found)
	marks.show_marks(wanted)
	for row: Dictionary in wanted:
		if str(row["key"]) != "guide":
			main.hall.guide_faces((row["rect"] as Rect2).get_center())
			break
