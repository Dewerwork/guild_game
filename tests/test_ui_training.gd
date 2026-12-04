extends GutTest
## Training on screen (R5.3): the Send to chit offers training, with a focus
## and a sparring partner, and the seal sends them; the yard shows trainees at
## their work with Jory; his yard log is chalked on a board on the yard wall,
## a line per trainee; and each line is copied to the file.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")
const YardView := preload("res://ui/views/rooms/yard_view.gd")

const ON := {"training.enabled": true, "requests.follow_base": 100}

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
	assert_true(_enabled(button), "%s can be pressed" % node_name)
	if not _enabled(button):
		return
	if H.is_box(button):
		main.press_stamp(H.stamp_for(button, node_name), button)
	else:
		(button as BaseButton).pressed.emit()


func _free_in_hall() -> Array[String]:
	var out: Array[String] = []
	for adventurer: Dictionary in main.sim.view()["hall"]:
		if adventurer["available"]:
			out.append(str(adventurer["id"]))
	return out


func _to_week_end() -> void:
	var week := main.sim.calendar.week()
	while main.sim.calendar.week() == week:
		main._on_end_day()
		for i: int in range(40):
			if not main.notice_dialog.visible:
				break
			main.notice_dialog.close()
	await wait_process_frames(2)


## A scene of Jory's story waiting in the yard is played on walking in, face
## to face (R8): it is heard out or put aside, and the clerk is back in the yard.
func _hear_out() -> void:
	await wait_process_frames(2)
	for i: int in range(4):
		if main.counter().is_empty():
			return
		main.leave_counter()
		await wait_process_frames(2)


func test_the_chit_sends_someone_to_train_with_a_partner() -> void:
	_start()
	var free := _free_in_hall()
	var id := free[0]
	var partner := free[1]
	main.open_send_chit(id)
	assert_not_null(_find("TrainFocus", main.send_chit), "a focus to choose")
	assert_not_null(_find("SparPartner", main.send_chit), "and a partner")
	assert_true(main.send_chit.training_foci().has("attribute:dexterity"))
	main.send_chit.choose_training("attribute:dexterity", partner)
	var detail := _find("ChitDetail", main.send_chit) as Label
	assert_string_contains(detail.text, "Jory Brask")
	assert_string_contains(detail.text, "sparring with")
	_press("SendSeal", main.send_chit)
	await wait_process_frames(2)
	assert_false(main.send_chit.visible)
	var adventurer := main.sim.find_adventurer(id)
	assert_eq(str(adventurer.training_focus["focus"]), "attribute:dexterity")
	assert_eq(main.sim.sparring.size(), 1)
	assert_eq(main.sim.room_of(adventurer), "yard")


func test_the_yard_shows_trainees_and_jorys_log_on_the_wall() -> void:
	_start()
	var id := _free_in_hall()[0]
	assert_true(main.sim.send_to_room(id, "yard", "train", "attribute:strength")["ok"])
	main.refresh()
	await main.go_to_hallway(true)
	await main.enter_room("training_yard")
	await _hear_out()
	assert_eq(main.view_manager.current(), "training_yard")
	var yard := main.rooms["training_yard"] as YardView
	assert_not_null(yard.person_for(id), "the trainee in the yard")
	assert_not_null(yard.person_for("jory_brask"), "with Jory")
	var doing := yard.find_child("Doing_%s" % id, true, false) as Label
	assert_eq(doing.text, "training: strength")
	var board := yard.find_child("YardLog", true, false) as Control
	assert_true(board.visible, "the board on the wall")
	main.view_manager.back()
	await wait_process_frames(1)
	await _to_week_end()
	await main.go_to_hallway(true)
	await main.enter_room("training_yard")
	await _hear_out()
	assert_eq(main.view_manager.current(), "training_yard")
	var name := main.sim.find_adventurer(id).name.get_slice(" ", 0)
	assert_true(yard.log_texts().any(func(line: String) -> bool: return line.begins_with(name)), str(yard.log_texts()))
	main.view_manager.back()
	await wait_process_frames(1)
	main._on_open_file(id)
	await wait_process_frames(1)
	var file_log := _find("YardLog", main.file_dialog) as Control
	assert_not_null(file_log, "copied to the file")
