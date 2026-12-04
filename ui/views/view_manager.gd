extends Control
## Holds the views and shows one at a time (SCR-1, SIM-7). Main owns it, with
## the dialogs and the F3 overlay above it.
##
## go() takes the name of a move: "cut", "tilt_down", "tilt_up", "push_in",
## "pull_out", "swing", "swing_left", "walk", "door" or "door_out". "cut" is built in, and moves.gd builds the
## others as their phases need them; one not built yet falls back to a cut. A move is a function of the old view, the new
## view and a duration that returns once it is done; clicks are blocked while
## it runs (SCR-6). With skip_moves on, every move is a cut (SCR-7).

signal moved(from_id: String, to_id: String)

const View := preload("res://ui/views/view.gd")
const Moves := preload("res://ui/views/moves.gd")

## How long each move takes, in seconds. None is over half a second (SCR-6).
## A walk through a door takes its own time and then the door's: desk to
## inside a room is a swing, a walk and a door, 1.15 seconds in all (SCR-6).
const DURATIONS := {"cut": 0.0, "tilt_down": 0.4, "tilt_up": 0.4, "push_in": 0.45, "pull_out": 0.45, "swing": 0.45,
	"swing_left": 0.45, "walk": 0.4, "door": Moves.DOOR_SECONDS, "door_out": 0.3, "face": 0.3, "turn_away": 0.3}

## Every move is a cut when set (the views/skip_moves setting, or Shift held).
var skip_moves: bool = false
## Move name -> Callable(old: View, new: View, seconds: float), awaited.
var moves: Dictionary = {}

var _views: Dictionary = {}
var _current: String = ""
## The view the one on screen was come to from, for its entered().
var came_from: String = ""
var _moving: bool = false
var _last_view: Dictionary = {}
var _blocker: Control


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_blocker = Control.new()
	_blocker.name = "MoveBlocker"
	_blocker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	_blocker.visible = false
	add_child(_blocker)
	moves["cut"] = _cut
	moves.merge(Moves.all())


func register(id: String, view: View) -> void:
	view.name = view.name if not view.name.is_empty() else id.capitalize()
	view.visible = false
	add_child(view)
	move_child(_blocker, get_child_count() - 1)
	_views[id] = view


## The id of the view on screen, or "".
func current() -> String:
	return _current


func view_of(id: String) -> View:
	return _views.get(id)


func is_moving() -> bool:
	return _moving


## Moves to a view by the named move. Returns once it is there.
## The view a move now under way is going to, or null.
var _going_to: View = null


func go(id: String, how: String = "cut") -> void:
	if not _views.has(id) or _moving or id == _current:
		return
	var old: View = _views.get(_current)
	var new: View = _views[id]
	var move: Callable = moves.get(how, moves["cut"])
	if skip_moves or Input.is_key_pressed(KEY_SHIFT):
		move = moves["cut"]
	_moving = true
	_going_to = new
	_blocker.visible = true
	if old != null:
		old.left()
	if not _last_view.is_empty():
		new.show_view(_last_view)
	await move.call(old, new, float(DURATIONS.get(how, 0.0)))
	var from := _current
	_current = id
	_moving = false
	_going_to = null
	_blocker.visible = false
	came_from = from
	new.entered()
	moved.emit(from, id)


## Steps back toward the desk (SCR-5): to the view this one names, if any,
## by the view's own way back.
func back() -> void:
	var view: View = _views.get(_current)
	if view != null and not view.back_to.is_empty():
		go(view.back_to, view.back_move)


## Passes the simulation's view to the view on screen.
func show_view(view: Dictionary) -> void:
	_last_view = view
	var shown: View = _views.get(_current)
	if shown != null:
		shown.show_view(view)
	# A view being turned to is shown what has changed too: left with what it
	# was given when the move began, it would be stale on arrival.
	if _going_to != null and _going_to != shown:
		_going_to.show_view(view)


func _cut(old: View, new: View, _seconds: float) -> void:
	if old != null:
		old.visible = false
	new.visible = true
