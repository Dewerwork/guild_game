extends GutTest
## The hallway of doors (L6; SCR-4, SCR-7, HAL-1 to HAL-7, L6-2): the left
## and right arrows turn to it from the desk, and Esc or the down arrow turns
## back; an open door walks into its room, and Esc steps back out; once a
## door has been opened, its number key goes there from the desk; shut doors
## say why; Shift makes every move a cut; and desk to inside a room takes no
## more than a second and a half.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const HallwayView := preload("res://ui/views/hallway_view.gd")
const ViewManager := preload("res://ui/views/view_manager.gd")

var main: Main


func before_each() -> void:
	main = MainScene.instantiate() as Main
	main.start_seed = 11
	main.stamp_seconds = 0.0
	main.use_settings = false
	main.skip_moves = true
	add_child_autofree(main)


func after_each() -> void:
	Input.parse_input_event(_key(KEY_SHIFT, false))
	await wait_process_frames(2)


func _key(keycode: Key, pressed: bool = true) -> InputEventKey:
	var key := InputEventKey.new()
	key.keycode = keycode
	key.physical_keycode = keycode
	key.pressed = pressed
	return key


func _press_key(keycode: Key) -> void:
	main._input(_key(keycode))
	await wait_process_frames(1)


func _door(room: String) -> void:
	(main.hallway_view.door_for(room) as Button).pressed.emit()
	await wait_process_frames(2)


func test_the_arrows_turn_to_the_hallway_and_esc_or_down_turns_back() -> void:
	await _press_key(KEY_RIGHT)
	assert_eq(main.view_manager.current(), "hallway", "right turns to the hallway")
	await _press_key(KEY_ESCAPE)
	assert_eq(main.view_manager.current(), "desk", "Esc turns back")
	await _press_key(KEY_LEFT)
	assert_eq(main.view_manager.current(), "hallway", "left too")
	assert_eq(main.hallway_view.back_move, "swing", "back the way it came")
	await _press_key(KEY_DOWN)
	assert_eq(main.view_manager.current(), "desk", "and the down arrow turns back")


func test_an_open_door_walks_into_its_room_and_esc_steps_back_out() -> void:
	await _press_key(KEY_RIGHT)
	await _door("armoury")
	assert_eq(main.view_manager.current(), "armoury")
	assert_true(main.stamp_rack.visible, "the seal is in reach in a room (STP-9)")
	await _press_key(KEY_ESCAPE)
	assert_eq(main.view_manager.current(), "hallway", "out into the hallway")
	assert_false(main.stamp_rack.visible)
	await _door("cellar")
	assert_eq(main.view_manager.current(), "cellar")
	await _press_key(KEY_ESCAPE)
	await _press_key(KEY_ESCAPE)
	assert_eq(main.view_manager.current(), "desk", "and back to the desk")


func test_a_number_key_goes_straight_to_a_room_once_its_door_has_been_opened() -> void:
	await _press_key(KEY_1)
	assert_eq(main.view_manager.current(), "desk", "not before the door has been opened")
	await _press_key(KEY_RIGHT)
	await _door("armoury")
	await _press_key(KEY_ESCAPE)
	await _press_key(KEY_ESCAPE)
	assert_eq(main.view_manager.current(), "desk")
	await _press_key(KEY_1)
	assert_eq(main.view_manager.current(), "armoury", "1 is the Armoury")
	await _press_key(KEY_ESCAPE)
	await _press_key(KEY_ESCAPE)
	await _press_key(KEY_2)
	assert_eq(main.view_manager.current(), "desk", "the Cellar's door has not been opened yet")


func test_shut_doors_say_why_and_every_room_is_open() -> void:
	await _press_key(KEY_RIGHT)
	assert_false(main.hallway_view.door_for("stairs").tooltip_text.contains("Not open yet"), "open from L7")
	# A door's hover is its short name, on one line; why it is shut is said on a click (GMO-2).
	assert_eq(main.hallway_view.door_for("office").tooltip_text, "Guild master's office")
	assert_string_contains(main.hallway_view.shut_reason("office"), "Not to be disturbed", "GMO-2")
	for room: String in HallwayView.ROOMS:
		var tip := main.hallway_view.door_for(room).tooltip_text
		assert_true(not tip.is_empty() and tip.length() <= 40 and not tip.contains("\n"), "%s: a short name on hover" % room)
	await _door("office")
	assert_eq(main.view_manager.current(), "hallway")
	assert_string_contains((main.hallway_view.find_child("DoorNote", true, false) as Label).text, "not to be disturbed")
	await _door("stairs")
	assert_eq(main.view_manager.current(), "stairs", "up the stairs to your room")
	for room: String in ["armoury", "cellar", "testing_room", "training_yard", "magic_room", "infirmary"]:
		assert_false(main.hallway_view.door_for(room).tooltip_text.contains("Not"), "%s is open (R3)" % room)
		assert_eq(main.hallway_view.shut_reason(room), "", "%s is open (R3)" % room)
		await _door(room)
		if main.view_manager.current() == "talk":
			# Someone in the room had a word waiting: hear it later.
			assert_eq(main.talk_view.back_to, room, "a word waiting in %s is heard there" % room)
			main._put_aside()
			await wait_process_frames(2)
		assert_eq(main.view_manager.current(), room)
		await _press_key(KEY_ESCAPE)


func test_every_door_has_a_sign_and_shows_what_its_room_does() -> void:
	for room: String in HallwayView.ROOMS:
		assert_not_null(main.hallway_view.find_child("Sign_%s" % room, true, false), room)
	var rooms: Dictionary = main.sim.view()["rooms"]
	for room: String in HallwayView.SIM_ROOMS:
		assert_eq_deep(HallwayView.door_state(room, main.sim.view()), rooms[HallwayView.SIM_ROOMS[room]]["door"])
	assert_eq(HallwayView.ROOMS.size(), 8, "keys 1 to 8")


func test_shift_makes_the_turn_a_cut_and_without_it_the_turn_takes_time() -> void:
	main.skip_moves = false
	Input.parse_input_event(_key(KEY_SHIFT))
	Input.flush_buffered_events()
	await wait_process_frames(1)
	assert_true(Input.is_key_pressed(KEY_SHIFT), "Shift is held")
	main.go_to_hallway(true)
	assert_eq(main.view_manager.current(), "hallway", "with Shift held it is there at once")
	Input.parse_input_event(_key(KEY_SHIFT, false))
	Input.flush_buffered_events()
	await wait_process_frames(1)
	main.view_manager.go("desk", "swing_left")
	await wait_until(func() -> bool: return not main.view_manager.is_moving(), 2.0)
	assert_eq(main.view_manager.current(), "desk")
	main.go_to_hallway(true)
	assert_true(main.view_manager.is_moving(), "without it, the view swings")
	await wait_until(func() -> bool: return not main.view_manager.is_moving(), 2.0)
	assert_eq(main.view_manager.current(), "hallway")


func test_desk_to_inside_a_room_is_a_second_and_a_half_at_most() -> void:
	var total := float(ViewManager.DURATIONS["swing"]) + float(ViewManager.DURATIONS["walk"]) + float(ViewManager.DURATIONS["door"])
	assert_lte(total, 1.5, "SCR-6")
	for move: String in ViewManager.DURATIONS:
		assert_lte(float(ViewManager.DURATIONS[move]), 0.5, move)
	main.skip_moves = false
	main.go_to_hallway(true)
	await wait_until(func() -> bool: return not main.view_manager.is_moving(), 2.0)
	main.enter_room("armoury")
	await wait_until(func() -> bool: return main.view_manager.current() == "armoury" and not main.view_manager.is_moving(), 3.0)
	assert_eq(main.view_manager.current(), "armoury", "the walk and the door, played")
	assert_null(main.view_manager.find_child("DoorFrames", true, false), "the door's frames are gone once it is open")
