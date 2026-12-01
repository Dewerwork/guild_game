extends GutTest
## The view manager (SCR-1, SCR-6, SIM-7): views are registered and shown one
## at a time, moves between them block clicks while they run, an unknown move
## is a cut, and Esc steps back toward the desk.

const ViewManager := preload("res://ui/views/view_manager.gd")
const View := preload("res://ui/views/view.gd")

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
