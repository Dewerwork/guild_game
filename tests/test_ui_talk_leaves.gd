extends GutTest
## A talk can always be left. These run with the moves between views on, as
## a player has them: the turn to face someone, their last words staying a
## moment, the turn back. After a goodbye the screen is back where the talk
## began; Esc always steps toward the desk; and a move that never finishes
## does not hold the screen.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const View := preload("res://ui/views/view.gd")

var main: Main


func before_each() -> void:
	main = MainScene.instantiate() as Main
	main.start_seed = 11
	main.stamp_seconds = 0.0
	main.use_settings = false
	main.skip_moves = false
	add_child_autofree(main)
	await wait_process_frames(2)


func after_each() -> void:
	await wait_process_frames(2)


func _esc() -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_ESCAPE
	key.pressed = true
	main._input(key)


## Waits until `ready` holds, for at most `seconds`.
func _until(ready: Callable, seconds: float) -> bool:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while not ready.call() and Time.get_ticks_msec() < until:
		await wait_process_frames(2)
	return ready.call()


func _at(view: String) -> bool:
	return main.view_manager.current() == view and not main.view_manager.is_moving()


## A room with a keeper in it: [room view id, keeper id].
func _kept_rooms() -> Array:
	var out: Array = []
	var by_room: Dictionary = main.sim.view()["rooms"]
	for room: String in main.rooms:
		var keeper: Dictionary = (by_room.get(str(main.rooms[room].sim_room), {}) as Dictionary).get("staff", {})
		if not str(keeper.get("id", "")).is_empty() and not main.stores.has(room):
			out.append([room, str(keeper["id"])])
	return out


func _walk_into(room: String) -> void:
	main._doors_opened[room] = true
	await main.go_to_room(room)
	await _until(func() -> bool: return _at(room) or _at("talk"), 3.0)


func _talk(keeper: String) -> void:
	if main._counter.is_empty():
		main.talk_to_staff(keeper)
	await _until(func() -> bool: return _at("talk"), 3.0)


func test_after_a_goodbye_in_a_room_the_screen_turns_back_to_the_room() -> void:
	var kept := _kept_rooms()
	assert_gt(kept.size(), 0, "there are rooms with keepers")
	for pair: Array in kept.slice(0, 2):
		await _walk_into(str(pair[0]))
		await _talk(str(pair[1]))
		assert_true(_at("talk"), "the screen faces the keeper of the %s" % pair[0])
		main.leave_counter()
		assert_true(await _until(func() -> bool: return _at(str(pair[0])), 9.0),
			"after the goodbye the screen is back in the %s, not %s" % [pair[0], main.view_manager.current()])
		_esc()
		await _until(func() -> bool: return _at("hallway"), 3.0)
		_esc()
		assert_true(await _until(func() -> bool: return _at("desk"), 3.0), "and Esc twice is the desk")


func test_a_talk_begun_from_the_close_up_still_turns_back_to_the_room() -> void:
	var pair: Array = _kept_rooms()[0]
	await _walk_into(str(pair[0]))
	await _talk(str(pair[1]))
	# Asked for again while the screen already faces them.
	main.talk_to_staff(str(pair[1]))
	assert_eq(str(main._counter.get("where", "")), str(pair[0]), "the talk is still in the room")
	assert_eq(main.talk_view.back_to, str(pair[0]), "and the room is the way back")
	main.leave_counter()
	assert_true(await _until(func() -> bool: return _at(str(pair[0])), 9.0), "the screen turns back to the room")


func test_esc_during_the_last_words_and_after_always_gets_home() -> void:
	var pair: Array = _kept_rooms()[0]
	await _walk_into(str(pair[0]))
	await _talk(str(pair[1]))
	main.leave_counter()
	for press: int in range(6):
		if _at("desk"):
			break
		_esc()
		await wait_seconds(0.7)
	assert_true(_at("desk"), "six presses of Esc at most reach the desk, not %s" % main.view_manager.current())


func test_a_close_up_of_nobody_is_left_even_with_no_way_back_written() -> void:
	var pair: Array = _kept_rooms()[0]
	await _walk_into(str(pair[0]))
	await _talk(str(pair[1]))
	# The state a player was once left in: nobody at the counter, the round
	# moved on so the timed turn back is skipped, and the close-up naming
	# itself as the way back.
	main._put_aside(false)
	main.talk_view.back_to = "talk"
	assert_true(_at("talk"), "the close-up is empty")
	assert_true(await _until(func() -> bool: return _at("desk"), 4.0), "it is left by itself, for the desk")
	main.view_manager.go("talk", "face")
	await _until(func() -> bool: return _at("talk"), 2.0)
	main.talk_view.back_to = "talk"
	_esc()
	assert_true(await _until(func() -> bool: return _at("desk"), 3.0), "and Esc leaves it at once")


func test_a_move_that_never_finishes_does_not_hold_the_screen() -> void:
	var manager := main.view_manager
	manager.moves["never"] = func(_old: View, new: View, _seconds: float) -> void:
		new.visible = true
		await main.get_tree().create_timer(600.0).timeout
	manager.go("board", "never")
	assert_true(manager.is_moving(), "the move is under way")
	assert_true(await _until(func() -> bool: return _at("board"), 4.0), "it is finished for it")
	assert_true(manager.view_of("board").visible and not manager.view_of("desk").visible, "with the right view up")
	_esc()
	assert_true(await _until(func() -> bool: return _at("desk"), 3.0), "and the way back is open")


func test_a_turn_asked_for_mid_move_is_made_when_the_move_is_done() -> void:
	var manager := main.view_manager
	manager.go("board", "push_in")
	assert_true(manager.is_moving(), "the move is under way")
	manager.go("desk", "pull_out")
	manager.go("desk", "pull_out", true)
	assert_true(await _until(func() -> bool: return _at("desk") and manager.came_from == "board", 4.0),
		"the screen goes to the board and then back")
