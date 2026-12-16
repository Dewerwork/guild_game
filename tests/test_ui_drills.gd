extends GutTest
## Drills and charters on screen (R6.4): the Send to chit orders a drill with
## those ticked, and it is played in its room, the party in front of the
## slate, Jory's words in bubbles and the twists on the sheet on the clipboard; Watch supper
## is a tag on a hall table and plays in bubbles; a chartered party is called
## over in one click from the dispatch form, and calling part of it says the
## morale cost before anyone is asked. They press the real buttons.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")
const RoomView := preload("res://ui/views/room_view.gd")
const ExamScene := preload("res://ui/views/rooms/exam_scene.gd")

const ON := {"drills.enabled": true, "requests.follow_base": 100, "drills.harm_percent": 0, "drills.rush_harm_percent": 0}

var main: Main


func before_each() -> void:
	main = MainScene.instantiate() as Main
	main.start_seed = 11
	main.stamp_seconds = 0.0
	main.use_settings = false
	main.skip_moves = true
	add_child_autofree(main)


func after_each() -> void:
	await wait_process_frames(2)


func _start(count: int = 4) -> Simulation:
	var list: Array = []
	for i: int in range(count):
		list.append(H.adventurer("a%d" % (i + 1), ["Fighter", "Cleric", "Rogue", "Wizard"][i % 4], "D",
			{"temperament": {"sociability": 30 + i * 20}}))
	var sim := H.quiet_sim({}, list, ON)
	H.post(sim, "q1", "D", 2)
	main.use_simulation(sim)
	return sim


func _find(node_name: String, root: Node = null) -> Variant:
	var search_root: Node = main if root == null else root
	return search_root.find_child(H.box_name(node_name), true, false)


func _enabled(button: Variant) -> bool:
	return button is Control and (button as Control).is_visible_in_tree() and not bool(button.get("disabled"))


func _press(node_name: String, root: Node = null) -> void:
	var button: Variant = _find(node_name, root)
	if button is Node:
		H.turn_to_see(button)
	assert_true(_enabled(button), "%s can be pressed" % node_name)
	if not _enabled(button):
		return
	if H.is_box(button):
		main.press_stamp(H.stamp_for(button, node_name), button)
	else:
		(button as BaseButton).pressed.emit()


func _scene() -> ExamScene:
	var room: RoomView = main.rooms.get(str(main._exam.get("room", main.view_manager.current())))
	return room.exam if room != null else null


func test_a_drill_is_ordered_on_the_chit_and_played_in_the_yard() -> void:
	var sim := _start()
	main.open_send_chit("a1")
	assert_not_null(_find("DrillPick", main.send_chit))
	main.send_chit.choose_drill("wrong_map", ["a2", "a3"])
	_press("SendSeal", main.send_chit)
	await wait_process_frames(2)
	assert_eq(main.view_manager.current(), "training_yard", "played in its room")
	assert_not_null(_scene())
	for i: int in range(3):
		assert_not_null(_scene().find_child("Member_%d" % i, true, false), "the party in front of the slate")
	assert_null(main.rooms["training_yard"].person_for("a2"), "not twice in the room")
	_press("Choice_hold", main.exam_sheet)
	assert_true(_enabled(_find("Choice_twist|lose_leader", main.exam_sheet)), "the twists on the sheet on the clipboard")
	_press("Choice_twist|lose_leader", main.exam_sheet)
	var said := "\n".join(PackedStringArray(main.bubbles.texts()))
	assert_string_contains(said, "took charge", "Jory says what happened, in a bubble")
	for i: int in range(6):
		if _enabled(_find("Choice_hold", main.exam_sheet)):
			_press("Choice_hold", main.exam_sheet)
	var run: TestRun = sim.runs.back()
	assert_false(run.is_open())
	assert_not_null(_scene().find_child("Report", true, false), "the report under its headings")
	assert_false(_scene().log_texts().is_empty(), "what was seen, chalked up")


func test_watch_supper_is_a_tag_on_a_table() -> void:
	var sim := _start()
	sim.hall_tables = [["a1", "a2"], ["a3"]]
	sim.changed()  # changed directly, not by an action: tell the view cache
	main.refresh()
	await wait_process_frames(1)
	var tag := _find("Supper_0", main.hall) as Button
	assert_not_null(tag, "on a table with two or more")
	assert_null(_find("Supper_1", main.hall), "not a table of one")
	var slots := sim.calendar.slots_left
	tag.pressed.emit()
	await wait_process_frames(1)
	assert_eq(sim.calendar.slots_left, slots, "free")
	assert_false(main.bubbles.texts().is_empty(), "played in bubbles over the table")
	assert_true(sim.events.events.any(func(event: Dictionary) -> bool: return event["type"] == "drill_run"))


func test_a_chartered_party_is_called_over_in_one_click() -> void:
	var sim := _start()
	sim.charters.append({"id": 1, "name": "The Ninth Bell", "rank": 3, "members": ["a1", "a2", "a3"], "day": 1})
	sim.changed()  # changed directly, not by an action: tell the view cache
	main.refresh()
	main.open_slip_tags("q1", Rect2(400, 300, 20, 20))
	_press("Dispatch_q1", main.option_tags)
	await wait_process_frames(1)
	# The job's slip is laid on the desk, with the charter on it (DS6).
	assert_eq(main.view_manager.current(), "desk")
	_press("Charter_1", main.desk_view.job_slip)
	await wait_process_frames(1)
	assert_eq(main.view_manager.current(), "talk", "at the counter with them")
	assert_eq(main.called_over(), ["a1", "a2", "a3"] as Array[String], "the whole party")
	assert_eq(main.job_row(), ["a3", "a1", "a2"] as Array[String], "their files beside the slip")
	var note := _find("SplitNote", main.dispatch_form) as Label
	assert_false(note.visible, "nothing to pay for the whole party")
	main.send_back("a3")
	await wait_process_frames(1)
	note = _find("SplitNote", main.dispatch_form) as Label
	assert_true(note.visible, "calling part of it says so before anyone is asked")
	assert_string_contains(note.text, "The Ninth Bell")
	assert_string_contains(note.text, "3 morale")
