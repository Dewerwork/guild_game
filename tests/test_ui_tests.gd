extends GutTest
## Attribute tests on screen (R4.4): the Send to chit lists the formats that
## suit someone, with their costs and times, and only those; sealed, they go
## to its room and the test opens there; it is played to the end on the
## sheet on the clipboard with the proctor's advice in bubbles; the report comes to the desk
## the next morning; and their next talk offers to tell them what it said.
## They press the real buttons.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")
const RoomView := preload("res://ui/views/room_view.gd")
const ExamScene := preload("res://ui/views/rooms/exam_scene.gd")

const ON := {"tests.enabled": true, "requests.follow_base": 100, "tests.risk_per_step_over": 0}

var main: Main


func _start() -> void:
	main = MainScene.instantiate() as Main
	main.start_seed = 11
	main.start_data = H.content_data(ON)
	main.stamp_seconds = 0.0
	main.use_settings = false
	main.skip_moves = true
	add_child_autofree(main)


func after_each() -> void:
	await wait_process_frames(2)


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


func _free_in_hall() -> String:
	for adventurer: Dictionary in main.sim.view()["hall"]:
		if adventurer["available"]:
			return str(adventurer["id"])
	return ""


func _scene() -> ExamScene:
	var room: RoomView = main.rooms.get(str(main._exam.get("room", main.view_manager.current())))
	return room.exam if room != null else null


## Whether the sheet in use (the exam's on the clipboard in a room, or the
## question sheet in a talk) offers a line.
func _has_move(move: String) -> bool:
	return main._sheet().is_open() and _enabled(_find("Choice_%s" % move, main._sheet()))


func _end_day() -> void:
	main._on_end_day()
	await wait_process_frames(2)


func test_the_chit_lists_the_tests_that_suit_with_costs_and_times() -> void:
	_start()
	var id := _free_in_hall()
	main.open_send_chit(id)
	assert_true(main.send_chit.visible)
	var listed: Array = main.send_chit.test_ids()
	assert_eq(listed.size(), 18, "every format suits someone whole who can read")
	var lift := _find("Test_lift", main.send_chit) as Button
	assert_not_null(lift)
	assert_string_contains(lift.text, "5 c")
	# Hover no longer carries its time (UX-F2): ringed, the chit says it.
	lift.pressed.emit()
	var detail := _find("ChitDetail", main.send_chit) as Label
	assert_string_contains(detail.text, "Half a day")
	main.send_chit.choose_test("long_march")
	assert_string_contains(detail.text, "A day, 15 copper")
	assert_string_contains(detail.text, "J. Brask")
	main.send_chit.close()
	# Someone the file says cannot read, and with a lost leg.
	var adventurer := main.sim.find_adventurer(id)
	adventurer.sheet["reads"] = false
	adventurer.reads_known = true
	var leg := adventurer.add_condition(main.sim.data.condition_def("lost_leg"), "leg", 1, "own")
	main.sim.knowledge.file_condition(leg)
	leg["hidden"] = false
	main.open_send_chit(id)
	listed = main.send_chit.test_ids()
	assert_false(listed.has("paper"), "not the Paper")
	for format_id: String in ["wall", "bags", "short_run", "long_march"]:
		assert_false(listed.has(format_id), "%s needs legs" % format_id)
	assert_true(listed.has("lift"))
	assert_null(_find("Test_paper", main.send_chit))


func test_a_test_is_played_to_the_end_in_the_yard_on_the_clipboard_sheet() -> void:
	_start()
	var id := _free_in_hall()
	var budget := main.sim.money.desk_budget
	main.open_send_chit(id)
	main.send_chit.choose_test("lift")
	_press("SendSeal", main.send_chit)
	await wait_process_frames(2)
	assert_false(main.send_chit.visible)
	assert_eq(main.sim.money.desk_budget, budget - 5)
	assert_eq(main.view_manager.current(), "training_yard", "played in its room")
	assert_not_null(_scene(), "the slate and the candidate")
	assert_eq((_scene().find_child("Candidate", true, false) as Control).tooltip_text, main.sim.find_adventurer(id).name)
	assert_true(_has_move("push"))
	assert_true(_has_move("call"))
	assert_true(_has_move("change_tack|rope"), "another Strength test")
	for i: int in range(3):
		_press("Choice_push", main.exam_sheet)
	assert_true(_has_move("hold"))
	var said := "\n".join(PackedStringArray(main.bubbles.texts()))
	assert_string_contains(said, "Let 'em go", "Jory advises in a bubble")
	assert_true(_scene().log_texts().has("Passed"), "the steps on the slate")
	_press("Choice_call", main.exam_sheet)
	var word := _scene().find_child("ResultWord", true, false) as Label
	assert_not_null(word, "the reading chalked up")
	assert_false(word.text.is_empty())
	assert_not_null(_scene().find_child("Report", true, false))
	assert_false(_has_move("push"))
	_press("Choice_close", main.exam_sheet)
	await wait_process_frames(1)
	assert_true(main._exam.is_empty())
	# The report on the desk the next morning, signed, not sealed.
	await _end_day()
	assert_true(main.notice_dialog.visible, "a notice in the morning")
	var text := PackedStringArray()
	for label: Node in main.notice_dialog.find_children("*", "Label", true, false):
		text.append((label as Label).text)
	assert_string_contains("\n".join(text), "J. Brask, Yard.")


func test_the_market_errand_is_left_to_hugh() -> void:
	_start()
	var id := _free_in_hall()
	main.open_send_chit(id)
	main.send_chit.choose_test("market_errand")
	_press("SendSeal", main.send_chit)
	await wait_process_frames(2)
	assert_true(main._exam.is_empty(), "not watched (R4-4)")
	assert_eq(main.view_manager.current(), "desk")


func test_their_next_talk_offers_to_tell_them_what_the_report_said() -> void:
	_start()
	var id := _free_in_hall()
	var run_id := int(main.sim.send_to_room(id, "yard", "test", "lift")["run"]["id"])
	main.sim.test_move(run_id, "push")
	main.sim.test_move(run_id, "call")
	await _end_day()
	for i: int in range(40):
		if not main.notice_dialog.visible:
			break
		main.notice_dialog.close()
	await wait_process_frames(1)
	_press("File_%s" % id, main.desk_view)
	_press("Talk_%s" % id, main.option_tags)
	await wait_process_frames(2)
	assert_eq(main.view_manager.current(), "talk", "face to face at the counter")
	assert_true(main.question_sheet.is_open())
	assert_eq(main._sheet(), main.question_sheet)
	assert_true(_has_move("tell_straight"), "Tell them straight")
	assert_true(_has_move("tell_soften"))
	assert_true(_has_move("tell_keep"))
	_press("Choice_tell_straight", main.question_sheet)
	assert_string_contains("\n".join(PackedStringArray(main.talk_view.bubbles.texts())), "The report has your strength at")
	assert_eq(main.sim.find_adventurer(id).untold_run, 0)
	assert_false(_has_move("tell_straight"), "told once")


func test_the_file_shows_the_readings_table() -> void:
	_start()
	var id := _free_in_hall()
	var run_id := int(main.sim.send_to_room(id, "yard", "test", "lift")["run"]["id"])
	main.sim.test_move(run_id, "push")
	main.sim.test_move(run_id, "call")
	main.refresh()
	main._on_open_file(id)
	await wait_process_frames(1)
	var table := _find("Readings", main.file_dialog) as Control
	assert_not_null(table, "a Readings table on file")
	var row := table.find_child("Reading_strength", true, false) as Label
	assert_not_null(row)
	assert_string_contains(row.text, "The Lift")
	assert_string_contains(row.text, "J. Brask")
