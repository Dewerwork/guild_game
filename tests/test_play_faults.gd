extends GutTest
## Faults found in play, each kept fixed by a test here:
## a dispatch opens at the counter with a roster to tick people over from;
## a rank stamp leaves its mark in the box, and in the middle of it;
## the left and right arrows step out of a room, the hallway and the board;
## a view being turned to is shown what changed during the turn;
## talk in the hall is heard by itself;
## an exam is put down when its room is left;
## a stamp pressed on a box that is not ready says why;
## turning someone away from the talk view ends the talk;
## tags close when the view changes;
## the question sheet keeps its page, and Esc in a choice made in steps
## goes back a step;
## the arrows turn the paper on top when the pointer is over none.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")
const Paper := preload("res://ui/paper/paper.gd")
const StampBox := preload("res://ui/desk/stamp_box.gd")
const TickBox := preload("res://ui/paper/tick_box.gd")
const ViewManager := preload("res://ui/views/view_manager.gd")
const HallPerson := preload("res://ui/hall_person.gd")

var main: Main
var _was_quick: bool = false


class SeenView:
	extends "res://ui/views/view.gd"
	var last_view: Dictionary = {}

	func show_view(view: Dictionary) -> void:
		last_view = view


func before_each() -> void:
	_was_quick = Paper.quick
	Paper.quick = true
	main = MainScene.instantiate() as Main
	main.start_seed = 11
	main.stamp_seconds = 0.0
	main.use_settings = false
	main.skip_moves = true
	add_child_autofree(main)
	await wait_process_frames(2)


func after_each() -> void:
	await wait_process_frames(2)
	Paper.quick = _was_quick


func _key(keycode: Key) -> InputEventKey:
	var key := InputEventKey.new()
	key.keycode = keycode
	key.pressed = true
	return key


func _five() -> Simulation:
	var list: Array = []
	for i: int in range(5):
		list.append(H.adventurer("a%d" % (i + 1), ["Fighter", "Cleric", "Rogue", "Wizard"][i % 4], "D"))
	var sim := H.quiet_sim({}, list)
	H.post(sim, "q1", "D", 2)
	main.use_simulation(sim)
	return sim


func _tick(id: String) -> TickBox:
	return main.roster.find_child("Roster_%s" % id, true, false) as TickBox


# --- The roster ------------------------------------------------------------------


## Since DS6 a dispatch starts with the job's slip on the desk; "Call them
## over" with nobody beside it still takes the clerk to the roster.
func test_a_dispatch_reaches_the_counter_and_its_roster_in_one_click() -> void:
	_five()
	main._on_dispatch_requested("q1")
	await wait_process_frames(2)
	assert_eq(main.view_manager.current(), "desk", "the job's slip is laid on the desk")
	(main.desk_view.job_slip.find_child("CallThemOver", true, false) as BaseButton).pressed.emit()
	await wait_process_frames(2)
	assert_eq(main.view_manager.current(), "talk", "one click to the counter")
	assert_true(main.roster.is_visible_in_tree(), "the roster lies beside the form")
	assert_true(main.talk_view.roster_board, "on a clipboard")
	for id: String in ["a1", "a2", "a3", "a4", "a5"]:
		assert_not_null(_tick(id), "%s is on the roster" % id)
	_tick("a1").button_pressed = true
	await wait_process_frames(2)
	assert_eq(main.called_over(), ["a1"] as Array[String], "a tick calls them over")
	assert_eq(main.view_manager.current(), "talk", "without leaving the counter")
	assert_true(_tick("a1").button_pressed, "and the tick stays")
	_tick("a3").button_pressed = true
	await wait_process_frames(2)
	assert_eq(main.called_over(), ["a1", "a3"] as Array[String])
	assert_eq(main.talk_view.people_ids(), ["a1", "a3"] as Array[String], "both stand there")
	_tick("a1").button_pressed = false
	await wait_process_frames(2)
	assert_eq(main.called_over(), ["a3"] as Array[String], "the tick crossed out sends them back")


func test_the_roster_stops_at_a_full_counter_and_goes_with_the_form() -> void:
	var sim := _five()
	main._on_dispatch_requested("q1")
	await wait_process_frames(2)
	var most := int(sim.view()["party_max"])
	for i: int in range(most):
		_tick("a%d" % (i + 1)).button_pressed = true
		await wait_process_frames(2)
	assert_eq(main.called_over().size(), most)
	assert_true(_tick("a5").disabled, "nobody more can be ticked")
	assert_false(_tick("a1").disabled, "those called can still be sent back")
	main._input(_key(KEY_ESCAPE))
	assert_eq(main.view_manager.current(), "desk", "Esc steps back to the hall, past the roster")
	assert_true(main.dispatch_form.visible, "and the form still waits")
	main.dispatch_form.close()
	await wait_process_frames(2)
	assert_false(main.roster.visible, "the roster is put away with the form")
	assert_false(main.talk_view.roster_board)


# --- Stamps ----------------------------------------------------------------------


func test_a_rank_stamp_leaves_its_mark_in_the_middle_of_the_box() -> void:
	var box := StampBox.new("FormRank", StampBox.rank_stamps(), "Rank: D")
	box.show_mark("D")
	add_child_autofree(box)
	await wait_process_frames(3)
	assert_eq(box.mark(), "D", "the rank stamped shows in the box")
	var mark := box.find_child("StampMark", true, false) as Control
	assert_not_null(mark)
	var middle := mark.position + mark.size / 2.0
	assert_almost_eq(middle.x, StampBox.BOX.x / 2.0, 2.0, "centred across")
	assert_almost_eq(middle.y, StampBox.BOX.y / 2.0, 2.0, "and down")
	box.show_mark("")
	assert_eq(box.mark(), "", "and is gone when the rank is")


func test_a_stamp_on_a_box_that_is_not_ready_says_why() -> void:
	main.stamp_hand.missed_reason = "Ring a fee first"
	main._on_stamp_missed("seal", Vector2.ZERO, "not_ready")
	assert_string_contains(main._message_text.text, "Ring a fee first")


# --- Getting about ---------------------------------------------------------------


func test_left_and_right_step_out_of_the_hallway_a_room_and_the_board() -> void:
	_five()
	await main.view_manager.go("hallway")
	main._input(_key(KEY_LEFT))
	await wait_process_frames(1)
	assert_eq(main.view_manager.current(), "desk", "Left steps out of the hallway")
	await main.go_to_board()
	main._input(_key(KEY_RIGHT))
	await wait_process_frames(1)
	assert_eq(main.view_manager.current(), "desk", "Right steps back from the board")
	await main.view_manager.go("hallway")
	await main.view_manager.go("cellar")
	main._input(_key(KEY_RIGHT))
	await wait_process_frames(1)
	assert_eq(main.view_manager.current(), "hallway", "and out of a room")


func test_a_view_being_turned_to_is_shown_what_changed_on_the_way() -> void:
	var manager := ViewManager.new()
	add_child_autofree(manager)
	var desk := SeenView.new()
	var talk := SeenView.new()
	manager.register("desk", desk)
	manager.register("talk", talk)
	await manager.go("talk")
	manager.show_view({"day": 1})
	manager.go("desk", "turn_away")
	assert_true(manager.is_moving(), "the turn takes a moment")
	manager.show_view({"day": 2})
	assert_eq(desk.last_view, {"day": 2}, "the hall hears of it during the turn: a party sent off leaves at once")
	for i: int in range(200):
		if not manager.is_moving():
			break
		await wait_process_frames(1)
	assert_eq(manager.current(), "desk")


func test_tags_close_when_the_view_changes() -> void:
	_five()
	main.hall.find_child(H.box_name("File_a1"), true, false).pressed.emit()
	assert_true(main.option_tags.is_open())
	await main.view_manager.go("hallway")
	assert_false(main.option_tags.is_open(), "they belonged to someone in the hall")


# --- Talk in the hall ------------------------------------------------------------


func test_talk_in_the_hall_is_heard_by_itself() -> void:
	var sim := H.quiet_sim({}, [
		H.adventurer("a", "Fighter", "D", {"name": "Aldo Venn", "temperament": {"sociability": 60}, "chemistry": {"b": -0.5, "c": 2}}),
		H.adventurer("b", "Cleric", "D", {"name": "Bree Holt", "temperament": {"sociability": 60}, "chemistry": {"a": -0.5, "c": 2}}),
		H.adventurer("c", "Rogue", "D", {"name": "Cass Wren", "temperament": {"sociability": 55}, "chemistry": {"a": 2, "b": 2}}),
	])
	sim.end_day()
	main.bubbles.fade_seconds = 0.0
	main.overheard_by_itself = true
	main.hall.overheard_by_itself = true
	main.use_simulation(sim)
	main.refresh()
	var row: Dictionary = sim.view()["overheard"][0]
	assert_false(bool(row["read"]))
	var mark := main.hall.find_child("Overheard_%d" % int(row["index"]), true, false) as Control
	assert_true(mark == null or not mark.is_visible_in_tree(), "no mark to click for talk not yet heard")
	await wait_seconds(Main.HEAR_GAP + 0.4)
	assert_false(main.bubbles.shown().is_empty(), "their words rise over the table by themselves")
	assert_eq(main.view_manager.current(), "desk", "in the hall")


# --- Exams -----------------------------------------------------------------------


func test_an_exam_is_put_down_when_its_room_is_left() -> void:
	_five()
	main._exam = {"run_id": 99, "room": "testing_room"}
	main._talk_view = "testing_room"
	await main.view_manager.go("hallway")
	assert_true(main._exam.is_empty(), "walked out on, it is no longer in hand")
	assert_eq(main._talk_view, "desk")
	assert_false(main.exam_sheet.visible)


# --- The question sheet ----------------------------------------------------------


func test_the_question_sheet_keeps_its_page_when_it_is_drawn_again() -> void:
	_five()
	main._on_talk("a1")
	await wait_process_frames(2)
	var sheet := main.question_sheet
	var view := H.padded_talk(sheet._view, 0, 30)
	sheet.show_conversation(view)
	await wait_process_frames(1)
	assert_gt(sheet.page_count(), 1, "enough topics for a second page")
	sheet.turn_to(1)
	sheet.show_conversation(view)
	assert_eq(sheet.page, 1, "asking a question on page two stays on page two")
	sheet.open_for("Someone else", {"key": "other", "choices": []})
	assert_eq(sheet.page, 0, "another talk starts on its first page")


func test_esc_in_a_choice_made_in_steps_goes_back_a_step() -> void:
	_five()
	main._on_talk("a1")
	await wait_process_frames(2)
	var sheet := main.question_sheet
	sheet._picking = {"choice": {"id": "invent", "picks": {"about": [{"id": "a2", "text": "Someone"}], "templates": [], "people": []}}}
	sheet._show()
	assert_not_null(sheet.find_child("PickHeading", true, false), "the steps are on the sheet")
	var say_it := sheet.find_child("SayIt", true, false) as Button
	assert_string_contains(say_it.text, "pick whom", "the line says what is still to pick")
	main._input(_key(KEY_ESCAPE))
	assert_true(sheet._picking.is_empty(), "Esc goes back to the topics")
	assert_false(main.counter().is_empty(), "and the talk goes on")
	main._input(_key(KEY_ESCAPE))
	assert_true(main.counter().is_empty(), "Esc again leaves it")


# --- Papers ----------------------------------------------------------------------


func test_the_arrows_turn_the_paper_on_top_when_the_pointer_is_over_none() -> void:
	var paper := Paper.new("sheet")
	add_child_autofree(paper)
	for i: int in range(40):
		paper.add_text("Line %d of a long sheet." % i)
	paper.lay_at(Vector2(1200, 100))
	paper.open()
	await wait_process_frames(2)
	assert_gt(paper.page_count(), 1)
	get_viewport().warp_mouse(Vector2(40, 40))
	await wait_process_frames(1)
	paper._input(_key(KEY_RIGHT))
	assert_eq(paper.page, 1, "Right turns it though the pointer is elsewhere")


# --- From the audit --------------------------------------------------------------


func test_esc_in_a_debrief_does_not_say_goodbye() -> void:
	main.use_simulation(H.quiet_sim({"distance_days": 1, "work_days": 1}, [H.adventurer("a1", "Fighter", "D")]))
	var party_id := H.post_and_dispatch(main.sim, ["a1"], 10)
	for i: int in range(6):
		if not (main.sim.view()["waiting_debrief"] as Array).is_empty():
			break
		main.sim.end_day()
	main.refresh()
	assert_false((main.sim.view()["waiting_debrief"] as Array).is_empty(), "the party is back")
	main._on_debrief(party_id)
	await wait_process_frames(3)
	if main.counter().is_empty():
		pass_test("this party's debrief is a report, with no talk to leave")
		return
	main._input(_key(KEY_ESCAPE))
	assert_false(main.counter().is_empty(), "Esc leaves the debrief as it is")
	assert_string_contains(main._message_text.text, "debrief is not done")


func test_a_form_left_out_is_put_away_when_the_day_ends() -> void:
	_five()
	main._on_dispatch_requested("q1")
	await wait_process_frames(2)
	_tick("a1").button_pressed = true
	await wait_process_frames(2)
	main._on_end_day()
	await wait_process_frames(2)
	assert_false(main.dispatch_form.visible, "yesterday's form is not today's")
	assert_true(main.called_over().is_empty())


func test_keys_do_not_walk_away_from_an_open_paper() -> void:
	_five()
	main._on_open_file("a1")
	await wait_process_frames(3)
	assert_true(main.file_dialog.is_visible_in_tree())
	var at := main.view_manager.current()
	for keycode: Key in [KEY_LEFT, KEY_DOWN, KEY_1]:
		main._input(_key(keycode))
		await wait_process_frames(1)
		assert_eq(main.view_manager.current(), at, "the file stays in front of the clerk")


func test_taking_a_stamp_from_the_rack_is_not_a_click_away_from_a_paper() -> void:
	assert_true(main.stamp_rack.is_in_group("paper_tools"))
	var paper := Paper.new("order")
	main.add_child(paper)
	paper.add_text("An order.")
	paper.lay_at(Vector2(300, 200))
	paper.open()
	await wait_process_frames(1)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = main.stamp_rack.get_global_rect().get_center()
	click.global_position = click.position
	paper._input(click)
	assert_true(paper.visible, "the order is still out, to be sealed")
	paper.queue_free()


func test_a_room_walked_into_has_its_number_key() -> void:
	_five()
	await main.view_manager.go("hallway")
	await main.view_manager.go("cellar")
	assert_true(main._doors_opened.has("cellar"))


# --- From the second round of play ----------------------------------------------


func test_the_fee_waits_for_a_rank_on_the_form() -> void:
	main.use_simulation(H.single_quest_sim({}, [H.adventurer("a1", "Cleric", "D")]))
	main._on_see_client("q1")
	await wait_process_frames(2)
	var key := Simulation.intake_key("q1")
	var fee := main.question_sheet.find_child("Choice_talk_fee", true, false) as Button
	assert_not_null(fee)
	assert_true(fee.disabled, "the fee cannot be opened before a rank: it would lock the rank for good")
	assert_string_contains(fee.text, "stamp a rank")
	main._on_choose(key, "talk_fee")
	assert_false(bool(main.sim.conversation_view(key)["form"]["fee_open"]), "nor by its key")
	main._on_form_rating("q1", str(main.sim.conversation_view(key)["form"]["claimed_rank"]))
	await wait_process_frames(2)
	fee = main.question_sheet.find_child("Choice_talk_fee", true, false) as Button
	assert_false(fee.disabled, "with a rank stamped the fee can be talked of")


func test_what_they_just_named_can_be_asked_about_from_the_top() -> void:
	_five()
	main._on_talk("a1")
	await wait_process_frames(2)
	var sheet := main.question_sheet
	var view: Dictionary = sheet._view.duplicate(true)
	view["transcript"] = [{"speaker": "adventurer", "name": "Someone", "text": "\"The Drowned Bell\". We got through it.", "index": 0}]
	(view["choices"] as Array).append({"id": "quest:q9", "text": "\"The Drowned Bell\"", "heading": "Quests", "topic": true, "more": false})
	sheet.show_conversation(view)
	var raised := sheet.find_child("Raised_quest_q9", true, false) as Button
	assert_not_null(raised, "the quest they opened with is a line at the top")
	assert_string_contains(raised.text, "Tell me about")
	assert_eq(sheet.lines_on_page()[0], raised, "the first line on the sheet")
	assert_not_null(sheet.find_child("Choice_quest_q9", true, false), "and it keeps its place under Quests")


func test_debrief_goes_straight_in() -> void:
	main.use_simulation(H.quiet_sim({"distance_days": 1, "work_days": 1}, [H.adventurer("a1", "Fighter", "D")]))
	var party_id := H.post_and_dispatch(main.sim, ["a1"], 10)
	for i: int in range(6):
		if not (main.sim.view()["waiting_debrief"] as Array).is_empty():
			break
		main.sim.end_day()
	main.refresh()
	assert_false((main.sim.view()["waiting_debrief"] as Array).is_empty(), "the party is back")
	main._on_person_clicked("party", str(party_id), Vector2.ZERO)
	await wait_process_frames(3)
	assert_true(main.debrief_dialog.visible, "the debrief is open")
	assert_false(main.debrief_dialog.is_blank(), "with no blank sheet to seal first")


func test_a_line_stays_long_enough_to_read() -> void:
	assert_gte(Main.read_seconds("Aye."), 1.8)
	assert_gt(Main.read_seconds("I'd tell you short, but there is more to it than that and you know it."), 4.0)
	assert_lte(Main.read_seconds(H.long_text(400)), 6.0)
