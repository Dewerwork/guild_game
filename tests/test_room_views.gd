extends GutTest
## The rooms on screen (R3; ROM-1 to ROM-5, WAT-1 to WAT-3, CTR-11, CTR-12,
## RM-7, HAL-7): each room shows the people the rooms view lists, with the
## word for what they are doing; walking in looks in once; the bedside tags
## lay a paper whose sealed treatment order treats; the send chit sends
## someone, or their refusal comes in a bubble; a talk happens where they
## stand; Come to the desk brings them to the counter; a fixture is bought
## with the seal; and the visiting examiner sits in the Testing Room.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")
const C := preload("res://tests/test_conditions.gd")
const RoomView := preload("res://ui/views/room_view.gd")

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


## a1 in the yard and a2 in the Magic Room for the day; a3 in the hall.
func _start(sheets: Array = [{}, {}, {}], overrides: Dictionary = {}) -> Simulation:
	var list: Array = []
	for i: int in range(sheets.size()):
		list.append(H.adventurer("a%d" % (i + 1), ["Fighter", "Wizard", "Cleric"][i % 3], "D", sheets[i]))
	var sim := H.quiet_sim({}, list, overrides)
	sim.find_adventurer("a1").room_today = "yard"
	sim.find_adventurer("a2").room_today = "magic"
	sim.find_adventurer("a3").room_today = "hall"
	main.use_simulation(sim)
	return sim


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


func _go(room: String) -> RoomView:
	await main.go_to_hallway(true)
	await main.enter_room(room)
	await wait_process_frames(1)
	return main.rooms[room]


func _looks(sim: Simulation) -> Array:
	return sim.action_log.filter(func(action: Dictionary) -> bool: return action["action"] == "look_in")


func test_each_room_shows_who_the_rooms_view_lists() -> void:
	var sim := _start()
	var yard := await _go("training_yard")
	assert_not_null(yard.person_for("a1"), "a1 is in the yard")
	assert_null(yard.person_for("a2"))
	assert_not_null(yard.person_for("jory_brask"), "Jory Brask keeps it")
	var doing := yard.find_child("Doing_a1", true, false) as Label
	assert_not_null(doing, "with a word for what they are doing")
	assert_eq(doing.text, str(sim.rooms_view()["yard"]["people"][0]["doing"]))
	main.view_manager.back()
	await wait_process_frames(1)
	var magic := await _go("magic_room")
	assert_not_null(magic.person_for("a2"))
	assert_not_null(magic.person_for("hester_lune"))
	assert_null(main.hall.person_for("a1"), "not in the hall today")


func test_walking_in_looks_in_once_and_the_words_show_on_hover() -> void:
	var sim := _start()
	var yard := await _go("training_yard")
	assert_eq(_looks(sim).size(), 1, "walking in is a look in (ROM-2)")
	var seen := str(sim.rooms_view()["yard"]["people"][0]["seen"])
	assert_ne(seen, "")
	assert_string_contains(yard.person_for("a1").tooltip_text, seen, "what was seen shows on hover")
	main.view_manager.back()
	await wait_process_frames(1)
	await main.enter_room("training_yard")
	assert_eq(int(sim.room_looks["yard"]), 1, "counted once a morning")


func test_a_sealed_treatment_order_at_the_bedside_treats() -> void:
	var sim := _start([{}, {}, {}], {"requests.follow_base": 100})
	var ribs := C.give(sim, "a3", "cracked_ribs")
	ribs["source"] = "quest:99"
	sim.treat("a3", int(ribs["uid"]), "care")
	var cut := C.give(sim, "a3", "deep_cut")
	cut["source"] = "quest:99"
	main.refresh()
	await main._on_infirmary()
	_press("Bed_a3", main.infirmary_view)
	_press("BedTreat_a3", main.option_tags)
	assert_true(main.infirmary_paper.visible, "the bedside paper")
	assert_eq(main.infirmary_paper.bedside, "a3")
	var box := ""
	for node: Node in main.infirmary_paper.find_children("Treat_a3_%d_*" % int(cut["uid"]), "", true, false):
		box = node.name
	assert_ne(box, "", "a treatment order for the cut")
	_press(box, main.infirmary_paper)
	assert_false((cut["treated"] as Array).is_empty(), "sealed, it treats: %s / %s / %s" % [box,
		main.infirmary_view.note_text(), sim.day_log])


func test_the_send_chit_sends_someone_or_their_refusal_comes_in_a_bubble() -> void:
	var sim := _start([{}, {}, {"trust": 100, "temperament": {"discipline": 100}}],
		{"requests.follow_base": 100})
	_press("File_a3", main.desk_view)
	_press("SendTo_a3", main.option_tags)
	assert_true(main.send_chit.visible, "the chit lies on the desk")
	main.send_chit.choose_room("yard")
	_press("SendSeal", main.send_chit)
	assert_eq(sim.room_of(sim.find_adventurer("a3")), "yard", "sent")
	assert_false(main.send_chit.visible)
	var stubborn := _start([{}, {}, {"trust": 0, "voice": {"refuses_room": ["Not a chance."]}}],
		{"requests.follow_base": 0, "requests.follow_min": 0})
	_press("File_a3", main.desk_view)
	_press("SendTo_a3", main.option_tags)
	main.send_chit.choose_room("magic")
	_press("SendSeal", main.send_chit)
	assert_eq(stubborn.room_of(stubborn.find_adventurer("a3")), "hall", "they would not go")
	assert_true(main.bubbles.texts().has("Not a chance."), "in their own words, in a bubble: %s" % str(main.bubbles.texts()))


func test_a_talk_in_a_room_happens_where_they_stand() -> void:
	_start()
	var yard := await _go("training_yard")
	_press("File_a1", yard)
	_press("Talk_a1", main.option_tags)
	assert_true(main.notepad.is_open())
	assert_true(main.notepad.visible, "the notepad, in the yard")
	assert_eq(str(main.counter()["where"]), "training_yard", "nobody walks anywhere (CTR-12)")
	assert_true(main.hall.talking().is_empty())
	main.leave_counter()
	await wait_process_frames(1)
	assert_false(main.notepad.is_open())


func test_come_to_the_desk_brings_them_to_the_counter() -> void:
	_start()
	var yard := await _go("training_yard")
	_press("File_a1", yard)
	_press("ComeToDesk_a1", main.option_tags)
	await wait_process_frames(2)
	assert_eq(main.view_manager.current(), "desk")
	assert_eq(str(main.counter()["id"]), "a1", "at the counter (CTR-11)")
	assert_not_null(main.hall.person_for("a1"), "drawn at the counter, up from the hallway")


func test_a_fixture_is_bought_with_the_seal() -> void:
	var sim := _start()
	var infirmary := await _go("infirmary")
	var spot := infirmary.find_child("Fixture_two_more_beds", true, false) as Button
	assert_not_null(spot, "an empty spot for it")
	spot.pressed.emit()
	assert_true(main.fixture_order.visible)
	var budget := sim.money.desk_budget
	_press("BuyFixture", main.fixture_order)
	assert_true(sim.fixtures_bought.has("two_more_beds"))
	assert_eq(sim.money.desk_budget, budget - 60)
	assert_eq(int(sim.infirmary_view()["bed_count"]), 6)
	assert_string_contains((infirmary.find_child("Fixture_two_more_beds", true, false) as Button).tooltip_text, "Bought")


func test_the_visiting_examiner_sits_in_the_testing_room() -> void:
	var sim := _start([{}, {}, {}], {"examiner.months_between": 1})
	while not sim._examiner_here():
		sim.end_day()
		sim.find_adventurer("a1").room_today = "yard"
	sim.changed()  # changed directly, not by an action: tell the view cache
	main.refresh()
	assert_string_contains(main.hallway_view.door_for("testing_room").tooltip_text, "examiner", "her door says so")
	var testing := await _go("testing_room")
	assert_not_null(testing.person_for("thava_sorn"), "Thava Sorn in the Testing Room")
	assert_null(testing.person_for("hugh_tallis"))
