extends GutTest
## The view manager (SCR-1, SCR-6, SIM-7): views are registered and shown one
## at a time, moves between them block clicks while they run, an unknown move
## is a cut, and Esc steps back toward the desk. Also the moves of the build
## brief's table (5.5): each is built, moves the views the way it says, and
## the views step back by the move the table names.

const ViewManager := preload("res://ui/views/view_manager.gd")
const View := preload("res://ui/views/view.gd")
const Moves := preload("res://ui/views/moves.gd")
const DeskView := preload("res://ui/views/desk_view.gd")
const ShelfView := preload("res://ui/views/shelf_view.gd")
const BoardView := preload("res://ui/views/board_view.gd")
const HallwayView := preload("res://ui/views/hallway_view.gd")
const TalkView := preload("res://ui/views/talk_view.gd")

var manager: ViewManager


class SeenView:
	extends "res://ui/views/view.gd"
	var entered_count: int = 0
	var left_count: int = 0
	var last_view: Dictionary = {}

	func show_view(view: Dictionary) -> void:
		last_view = view

	func entered() -> void:
		entered_count += 1

	func left() -> void:
		left_count += 1


func before_each() -> void:
	manager = ViewManager.new()
	add_child_autofree(manager)


func test_views_are_registered_and_one_is_shown() -> void:
	var desk := SeenView.new()
	var shelf := SeenView.new()
	manager.register("desk", desk)
	manager.register("shelf", shelf)
	assert_eq(manager.current(), "")
	await manager.go("desk")
	assert_eq(manager.current(), "desk")
	assert_true(desk.visible)
	assert_false(shelf.visible)
	assert_eq(desk.entered_count, 1)
	manager.show_view({"day": 3})
	assert_eq(desk.last_view, {"day": 3}, "the view on screen gets the simulation's view")
	await manager.go("shelf", "tilt_down")
	assert_eq(manager.current(), "shelf")
	assert_false(desk.visible)
	assert_true(shelf.visible)
	assert_eq(desk.left_count, 1)
	assert_eq(shelf.last_view, {"day": 3}, "a view gets the latest view as it comes on")


func test_back_steps_toward_the_desk() -> void:
	var desk := SeenView.new()
	var shelf := SeenView.new()
	shelf.back_to = "desk"
	manager.register("desk", desk)
	manager.register("shelf", shelf)
	await manager.go("desk")
	manager.back()
	assert_eq(manager.current(), "desk", "from the desk there is nowhere to go")
	await manager.go("shelf")
	manager.back()
	await wait_process_frames(1)
	assert_eq(manager.current(), "desk")


func test_an_unknown_move_is_a_cut() -> void:
	var desk := SeenView.new()
	var shelf := SeenView.new()
	manager.register("desk", desk)
	manager.register("shelf", shelf)
	await manager.go("desk")
	await manager.go("shelf", "somersault")
	assert_eq(manager.current(), "shelf")
	assert_true(shelf.visible)
	assert_false(manager.is_moving())


func test_clicks_are_blocked_during_a_move() -> void:
	var desk := SeenView.new()
	var shelf := SeenView.new()
	manager.register("desk", desk)
	manager.register("shelf", shelf)
	await manager.go("desk")
	manager.moves["slow"] = func(old: View, new: View, _seconds: float) -> void:
		await get_tree().create_timer(0.1).timeout
		old.visible = false
		new.visible = true
	manager.go("shelf", "slow")
	var blocker := manager.find_child("MoveBlocker", true, false) as Control
	assert_true(manager.is_moving())
	assert_true(blocker.visible, "the blocker covers the screen")
	assert_eq(blocker.mouse_filter, Control.MOUSE_FILTER_STOP, "and stops clicks")
	await wait_seconds(0.2)
	assert_false(manager.is_moving())
	assert_false(blocker.visible, "clicks go through again")
	assert_eq(manager.current(), "shelf")


func test_skipping_moves_makes_every_move_a_cut() -> void:
	var desk := SeenView.new()
	var shelf := SeenView.new()
	manager.register("desk", desk)
	manager.register("shelf", shelf)
	await manager.go("desk")
	manager.skip_moves = true
	manager.moves["slow"] = func(_old: View, _new: View, _seconds: float) -> void:
		await get_tree().create_timer(5.0).timeout
	manager.go("shelf", "slow")
	assert_false(manager.is_moving(), "a cut, done at once")
	assert_eq(manager.current(), "shelf")


func test_no_move_is_over_half_a_second() -> void:
	for move: String in ViewManager.DURATIONS:
		assert_lte(float(ViewManager.DURATIONS[move]), 0.5, move)


# --- The moves between the views (5.5) --------------------------------------------


## Two plain views, the first on screen.
func _pair(from_id: String, to_id: String) -> Array[SeenView]:
	var from := SeenView.new()
	var to := SeenView.new()
	manager.register(from_id, from)
	manager.register(to_id, to)
	await manager.go(from_id)
	return [from, to]


func _settled() -> void:
	await wait_until(func() -> bool: return not manager.is_moving(), 2.0)


func test_every_move_in_the_table_is_built_and_takes_time() -> void:
	for move: String in ["tilt_down", "tilt_up", "push_in", "pull_out", "swing", "swing_left", "face", "turn_away"]:
		assert_true(manager.moves.has(move), "%s is built" % move)
		assert_true(Moves.all().has(move), "%s is in moves.gd" % move)
		assert_ne(manager.moves[move], manager.moves["cut"], "%s is not a cut" % move)
		assert_gt(float(ViewManager.DURATIONS.get(move, 0.0)), 0.0, "%s takes a moment" % move)
		assert_lte(float(ViewManager.DURATIONS.get(move, 0.0)), 0.5, "%s, but no more than half a second" % move)


## Under the desk, the desk's front edge becomes the cupboard's underside:
## tilting down, the desk slides up in front until its front edge is at the
## underside's foot, at the top of the view under it (DS3).
func test_tilt_down_brings_the_new_view_up_from_below() -> void:
	var views := await _pair("desk", "shelf")
	manager.go("shelf", "tilt_down")
	assert_true(manager.is_moving())
	assert_true(views[1].visible, "under the desk is coming")
	assert_eq(views[1].position.y, Moves.TILT, "from below, all but the underside")
	assert_gt(views[0].get_index(), views[1].get_index(), "the desk goes in front")
	assert_true(views[0].visible, "while the base view is still going")
	await _settled()
	assert_eq(manager.current(), "shelf")
	assert_eq(views[1].position, Vector2.ZERO, "in place")
	assert_false(views[0].visible, "the base view has gone off the top")
	assert_eq(views[0].position, Vector2.ZERO, "and is put back for next time")


func test_tilt_up_brings_the_new_view_down_from_above() -> void:
	var views := await _pair("shelf", "desk")
	manager.go("desk", "tilt_up")
	assert_true(manager.is_moving())
	assert_eq(views[1].position.y, -Moves.TILT, "the desk comes down from above")
	assert_gt(views[1].get_index(), views[0].get_index(), "in front of what is under it")
	await _settled()
	assert_eq(manager.current(), "desk")
	assert_eq(views[1].position, Vector2.ZERO)
	assert_false(views[0].visible)
	assert_eq(views[0].position, Vector2.ZERO)


func test_push_in_swells_the_old_view_and_pull_out_shrinks_the_new_one_back() -> void:
	var views := await _pair("desk", "board")
	manager.go("board", "push_in")
	assert_true(manager.is_moving())
	assert_eq(views[1].modulate.a, 0.0, "the board comes up through the hall")
	await wait_seconds(0.2)
	assert_gt(views[0].scale.x, 1.0, "the hall swells about the board")
	await _settled()
	assert_eq(manager.current(), "board")
	assert_eq(views[1].modulate.a, 1.0)
	assert_false(views[0].visible)
	assert_eq(views[0].scale, Vector2.ONE, "put back for next time")
	manager.go("desk", "pull_out")
	assert_true(manager.is_moving())
	assert_gt(views[0].scale.x, 1.0, "the hall starts swollen")
	assert_true(views[0].visible)
	await _settled()
	assert_eq(manager.current(), "desk")
	assert_eq(views[0].scale, Vector2.ONE, "and settles")
	assert_false(views[1].visible)
	assert_eq(views[1].modulate.a, 1.0)


func test_swing_turns_right_and_swing_left_turns_back() -> void:
	var views := await _pair("desk", "hallway")
	manager.go("hallway", "swing")
	assert_true(manager.is_moving())
	assert_gt(views[1].position.x, 1000.0, "the hallway comes on from the right")
	await _settled()
	assert_eq(manager.current(), "hallway")
	assert_eq(views[1].position, Vector2.ZERO)
	assert_false(views[0].visible)
	assert_eq(views[0].position, Vector2.ZERO)
	manager.go("desk", "swing_left")
	assert_lt(views[0].position.x, -1000.0, "and the desk comes back on from the left")
	await _settled()
	assert_eq(manager.current(), "desk")
	assert_eq(views[0].position, Vector2.ZERO)


func test_facing_someone_swells_toward_them_and_turning_away_settles_back() -> void:
	var views := await _pair("desk", "talk")
	manager.go("talk", "face")
	assert_true(manager.is_moving())
	assert_eq(views[1].modulate.a, 0.0, "the talk view comes up through the hall")
	await _settled()
	assert_eq(manager.current(), "talk")
	assert_eq(views[1].modulate.a, 1.0)
	assert_false(views[0].visible)
	assert_eq(views[0].scale, Vector2.ONE)
	manager.go("desk", "turn_away")
	assert_gt(views[0].scale.x, 1.0)
	await _settled()
	assert_eq(manager.current(), "desk")
	assert_eq(views[0].scale, Vector2.ONE)
	assert_false(views[1].visible)
	assert_eq(views[1].modulate.a, 1.0)


## The game's own views name their way back as the table does: under the
## desk to the base view by tilt_up, the board by pull_out,
## the hallway by a swing, the talk view by turning away.
func test_the_views_step_back_by_the_moves_in_the_table() -> void:
	var used: Array[String] = []
	for move: String in manager.moves.keys():
		manager.moves[move] = func(old: View, new: View, _seconds: float) -> void:
			used.append(move)
			if old != null:
				old.visible = false
			new.visible = true
	manager.register("desk", DeskView.new())
	manager.register("shelf", ShelfView.new())
	manager.register("board", BoardView.new())
	manager.register("hallway", HallwayView.new())
	manager.register("talk", TalkView.new())
	await manager.go("desk")
	assert_eq(manager.view_of("desk").back_to, "", "the base view is where back ends")
	await manager.go("shelf", "tilt_down")
	used.clear()
	manager.back()
	assert_eq(manager.current(), "desk", "from under the desk, back is the desk")
	assert_eq(used, ["tilt_up"] as Array[String])
	manager.back()
	assert_eq(manager.current(), "desk", "from the base view there is nowhere to go")
	for row: Array in [["board", "push_in", "pull_out"], ["hallway", "swing", "swing_left"], ["talk", "face", "turn_away"]]:
		used.clear()
		await manager.go(str(row[0]), str(row[1]))
		assert_eq(manager.current(), str(row[0]))
		manager.back()
		assert_eq(manager.current(), "desk", "%s steps back to the base view" % row[0])
		assert_eq(used, [str(row[1]), str(row[2])] as Array[String])
