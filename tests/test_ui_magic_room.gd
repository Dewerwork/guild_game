extends GutTest
## The Magic Room on screen (R7.4): the Send to chit sends someone for a
## reading, and it is played in the Magic Room, Hester's words in bubbles,
## the Circle's moves on the notepad, with a glow under the door meanwhile;
## a caster can be sent to train with Hester; a thing carried in and laid in
## the circle is appraised there under the seal; the wards' chalk is drawn
## from their state, and Hester's ledger sets the desk's share; a magical
## thing is offered as kit. They press the real buttons.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")
const RoomView := preload("res://ui/views/room_view.gd")
const ExamScene := preload("res://ui/views/rooms/exam_scene.gd")
const DispatchForm := preload("res://ui/desk/dispatch_form.gd")

const ON := {"magic.enabled": true, "training.enabled": true, "requests.follow_base": 100, "wards.accident_percent": 0,
	"calendar.months_in_campaign": 3}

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


func _start() -> Simulation:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Wizard", "D"), H.adventurer("a2", "Fighter", "D")], ON)
	H.post(sim, "q1", "D", 1)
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


func _scene() -> ExamScene:
	var room: RoomView = main.rooms.get(str(main._exam.get("room", main.view_manager.current())))
	return room.exam if room != null else null


func test_a_reading_is_sent_on_the_chit_and_played_in_the_magic_room() -> void:
	var sim := _start()
	main.open_send_chit("a1")
	assert_not_null(_find("Readings", main.send_chit), "the chit gains a reading")
	main.send_chit.choose_reading("circle")
	_press("SendSeal", main.send_chit)
	await wait_process_frames(2)
	assert_eq(main.view_manager.current(), "magic_room", "played in the Magic Room")
	assert_not_null(_scene())
	main.hallway_view.show_view(sim.view())
	assert_eq(main.hallway_view.glowing_doors(), ["magic_room"] as Array[String], "a glow under the door")
	_press("Choice_hold", main.notepad)
	assert_true(_enabled(_find("Choice_push", main.notepad)), "the Circle's moves on the notepad")
	var said := "\n".join(PackedStringArray(main.bubbles.texts()))
	assert_false(said.is_empty(), "Hester speaks in bubbles")
	for i: int in range(10):
		if _enabled(_find("Choice_hold", main.notepad)):
			_press("Choice_hold", main.notepad)
	var run: TestRun = sim.runs.back()
	assert_false(run.is_open())
	assert_not_null(_scene().find_child("Report", true, false), "her report, margin and all, on the slate")
	assert_false(_scene().log_texts().is_empty(), "each cast chalked up")
	main.hallway_view.show_view(sim.view())
	assert_true(main.hallway_view.glowing_doors().is_empty(), "the glow goes out")


func test_a_refusal_comes_in_their_own_words() -> void:
	var sim := _start()
	var hidden := sim.find_adventurer("a2").add_condition(sim.data.condition_def("curse"), "body", 0, "own")
	sim.knowledge.unfile_condition(hidden)
	hidden["hidden"] = true
	hidden["aware"] = true
	sim.find_adventurer("a2").trust = 5
	sim.changed()  # changed directly, not by an action: tell the view cache
	main.open_send_chit("a2")
	main.send_chit.choose_reading("lantern")
	_press("SendSeal", main.send_chit)
	await wait_process_frames(2)
	assert_eq(main.view_manager.current(), "desk", "nothing to play")
	assert_false(main.bubbles.texts().is_empty(), "why not, in a bubble")


func test_only_a_caster_may_train_with_hester() -> void:
	var sim := _start()
	main.open_send_chit("a2")
	assert_null(_find("TrainRoom", main.send_chit), "a Fighter trains in the yard")
	main.send_chit.close()
	main.open_send_chit("a1")
	assert_not_null(_find("TrainRoom", main.send_chit))
	main.send_chit.choose_training("attribute:intelligence")
	main.send_chit.choose_train_room("magic")
	_press("SendSeal", main.send_chit)
	await wait_process_frames(2)
	assert_eq(sim.room_of(sim.find_adventurer("a1")), "magic")
	assert_eq(str(sim.find_adventurer("a1").training_focus.get("room", "")), "magic")


func test_a_cursed_thing_carried_to_the_circle_is_appraised_there() -> void:
	var sim := _start()
	var uid := H.stock(sim, "wight_ring")
	main.refresh()
	main.pick_up_thing(uid)
	await main.enter_room("magic_room")
	assert_eq(main.view_manager.current(), "magic_room")
	main.lay_in_circle()
	await wait_process_frames(1)
	assert_eq(str(sim.find_stored(uid)["room"]), "magic_room", "carried there")
	assert_true(main.magic_room_view.circle_uids().has(uid), "it lies in the circle")
	assert_true(main.appraisal_order.visible, "the appraisal order beside it")
	var budget := sim.money.desk_budget
	_press("AppraiseSeal", main.appraisal_order)
	await wait_process_frames(1)
	assert_true(bool(sim.find_stored(uid)["appraised"]))
	assert_eq(budget - sim.money.desk_budget, 10)
	assert_string_contains("\n".join(PackedStringArray(main.bubbles.texts())), "Cursed", "Hester says so")
	# Laid down anywhere else, she cannot read it.
	var other := H.stock(sim, "spell_scrolls")
	main.refresh()
	main.open_appraisal_order(other)
	_press("AppraiseSeal", main.appraisal_order)
	assert_false(bool(sim.find_stored(other).get("appraised", false)), "refused outside the Magic Room (CAR-10)")


func test_the_chalk_and_the_ledger_show_the_wards() -> void:
	var sim := _start()
	await main.enter_room("magic_room")
	var room := main.magic_room_view
	assert_eq(room.chalk, "fresh", "nothing paid yet")
	while sim.calendar.week() == 1:
		sim.end_day()
	main.refresh()
	assert_eq(room.chalk, "worn", "held on Hester's money")
	assert_string_contains(room.ledger_text(), "Week 1: desk 10, H. 10")
	_press("ChalkLedger", room)
	assert_true(main.ward_ledger.visible)
	assert_not_null(_find("Week_1", main.ward_ledger))
	var slots := sim.calendar.slots_left
	main.ward_ledger.set_share_value(20)
	_press("SetShare", main.ward_ledger)
	assert_eq(sim.ward_share, 20)
	assert_eq(sim.calendar.slots_left, slots, "free")
	sim.ward_state = "lapsed"
	sim.changed()  # changed directly, not by an action: tell the view cache
	main.refresh()
	assert_eq(room.chalk, "broken")


func test_a_magical_thing_is_offered_as_kit_and_said_unknown() -> void:
	var sim := _start()
	var uid := H.stock(sim, "spell_scrolls")
	main.refresh()
	main._open_dispatch("q1", ["a1"])
	var picker := main.dispatch_form.find_child("Kit_a1", true, false) as OptionButton
	assert_not_null(picker)
	var index := DispatchForm.kit_index(picker, uid)
	assert_gt(index, 0, "lent like gear")
	assert_string_contains(picker.get_item_text(index), "(lent)")
	assert_string_contains(picker.get_item_tooltip(index), "Unknown until appraised.")
	var plain := H.stock(sim, "wolf_pelts")
	main.refresh()
	main._open_dispatch("q1", ["a1"])
	picker = main.dispatch_form.find_child("Kit_a1", true, false) as OptionButton
	assert_lt(DispatchForm.kit_index(picker, plain), 0, "plain loot stays in the store")
