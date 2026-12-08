extends GutTest
## Exams on screen, played in their rooms (R3; ROM-3): ordering one from the
## file, the candidate in front with the margin on the slate and the moves on
## the sheet on the clipboard, the result stamped, stepping away and walking back in, The
## Mark from the sign-up desk, the visiting examiner on the calendar,
## nominating, the quarry in the tracking book, her notices, arguing a
## result, and F3. They press the real buttons.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")
const DebugText := preload("res://ui/debug_text.gd")
const RoomView := preload("res://ui/views/room_view.gd")
const ExamScene := preload("res://ui/views/rooms/exam_scene.gd")
const Choices := preload("res://ui/paper/choices.gd")
const Picture := preload("res://ui/picture.gd")

## Every round won, or every round lost without harm.
const WIN := {"exams.base": 1000, "exams.chance_max": 100}
const LOSE := {"exams.base": -1000, "exams.chance_min": 0,
	"exams.harm_guild": [[0, 0, 0], [0, 0, 0], [0, 0, 0], [0, 0, 0]],
	"exams.harm_away": [[0, 0, 0], [0, 0, 0], [0, 0, 0], [0, 0, 0]]}
## The examiner's visit falls in the fixture's one month: days 22 to 28.
const VISIT := {"examiner.months_between": 1}

var main: Main


func _start(overrides: Dictionary = {}) -> void:
	var all := {"requests.follow_base": 100}
	all.merge(overrides, true)
	main = MainScene.instantiate() as Main
	main.start_seed = 11
	main.start_data = H.content_data(all)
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


## Presses a button, or a stamp box (L3) the way the clerk would: picks up
## the stamp it takes and presses it in.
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


func _text_under(root: Node) -> String:
	var out := PackedStringArray()
	for label: Node in root.find_children("*", "Label", true, false):
		out.append((label as Label).text)
	return "\n".join(out)


func _free_in_hall() -> String:
	for adventurer: Dictionary in main.sim.view()["hall"]:
		if adventurer["available"]:
			return str(adventurer["id"])
	return ""


## The room the exam is played in.
func _room() -> RoomView:
	return main.rooms.get(str(main._exam.get("room", main.view_manager.current())))


## The exam laid in its room.
func _exam() -> ExamScene:
	return _room().exam if _room() != null else null


## Presses a move on the exam's sheet, on the clipboard in its room.
func _move(move: String) -> void:
	_press("Choice_%s" % move, main.exam_sheet)


func _has_move(move: String) -> bool:
	return main.exam_sheet.is_open() and _enabled(_find("Choice_%s" % move, main.exam_sheet))


## The calendar read close: the page of words it opens (D12).
func _calendar_words() -> String:
	main.open_calendar()
	var text := _text_under(main.notice_dialog)
	main.notice_dialog.close()
	return text


## Watches or plays the open exam to its end with the first move each time.
func _play_to_the_end() -> void:
	for i: int in range(40):
		if not _has_move("hold"):
			return
		_move("hold")


## Orders an exam for someone free from their file. Returns their id.
func _order_from_file() -> String:
	var id := _free_in_hall()
	main._on_open_file(id)
	_press("OrderExam", main.file_dialog)
	return id


func test_ordering_an_exam_from_the_file_is_stamped_and_opens_the_exam() -> void:
	_start()
	var slots := main.sim.calendar.slots_left
	var budget := main.sim.money.desk_budget
	var id := _order_from_file()
	assert_eq(main.sim.calendar.slots_left, slots - 1)
	assert_lt(main.sim.money.desk_budget, budget, "the desk pays")
	assert_false(main.file_dialog.visible)
	assert_true(main.view_manager.current() in ["testing_room", "cellar", "training_yard"], "in its room")
	assert_not_null(_exam(), "the exam laid in the room")
	assert_true(_has_move("hold"), "the moves on the sheet on the clipboard")
	assert_true(_has_move("call"))
	assert_eq(main.exam_sheet.get_parent(), _room(), "laid in the room")
	assert_eq(main._sheet(), main.exam_sheet)
	assert_eq((_exam().find_child("Candidate", true, false) as Control).tooltip_text, main.sim.find_adventurer(id).name,
		"the candidate stands in front")


func test_an_exam_above_the_clerks_authority_says_hugh_runs_it() -> void:
	_start()
	main._on_open_file(_free_in_hall())
	var picker := main.file_dialog.find_child("ExamRank", true, false) as Choices
	var hint := main.file_dialog.find_child("ExamHint", true, false) as Label
	assert_gt(picker.item_count, 1)
	for i: int in range(picker.item_count):
		picker.choose(i)
		if picker.get_item_text(i) == "F":
			assert_string_contains(hint.text, "You run the F exam")
		else:
			assert_string_contains(hint.text, "Hugh Tallis will run the %s exam" % picker.get_item_text(i))


func test_the_moves_play_it_out_and_the_result_is_stamped_with_the_report() -> void:
	_start(WIN)
	var id := _order_from_file()
	_play_to_the_end()
	var word := _exam().find_child("ResultWord", true, false) as Label
	assert_not_null(word, "the result is stamped")
	assert_string_contains(word.text, "PASS")
	assert_not_null(_exam().find_child("Report", true, false), "the report is chalked under it")
	assert_true(_exam().log_texts().has("Won"))
	_move("close")
	await wait_process_frames(1)
	assert_true(main.file_dialog.visible, "back to their file")
	assert_eq(main.file_dialog.adventurer_id, id)
	assert_not_null(main.file_dialog.find_child("Exams", true, false), "the exam is on file")
	assert_true(_find("OrderExam", main.file_dialog).disabled, "one exam a day")


func test_calling_it_stops_it() -> void:
	_start(LOSE)
	_order_from_file()
	_move("hold")
	_move("call")
	var word := _exam().find_child("ResultWord", true, false) as Label
	assert_eq(word.text, "STOPPED")
	assert_false(_has_move("hold"))


func test_stepping_away_leaves_it_open_and_walking_back_in_goes_back_to_it() -> void:
	_start(WIN)
	_order_from_file()
	var room := str(main._exam["room"])
	_move("hold")
	var lines := _exam().log_texts().size()
	_move("close")
	await wait_process_frames(1)
	assert_true(main._exam.is_empty(), "stepped away")
	main.file_dialog.close_file()
	# Hover only names a door (UX-F2): its sign says so, and the calendar
	# read close lists the exam held today (the old tray line).
	assert_string_contains((main.hallway_view.find_child("Sign_%s" % room, true, false) as Label).text, "Exam in progress",
		"its door says so")
	assert_string_contains(_calendar_words(), "Today: ", "and the calendar")
	await main.view_manager.go(room)
	await wait_process_frames(1)
	if not main.counter().is_empty():
		# Whoever keeps the room had something to say first: the exam is
		# taken up again once that is put aside.
		main.leave_counter()
		await wait_process_frames(2)
	assert_not_null(_exam(), "walking in goes back to it")
	assert_eq(_exam().log_texts().size(), lines, "the rounds so far are still there")


func test_an_exam_left_open_is_finished_overnight_and_its_line_goes() -> void:
	_start(WIN)
	_order_from_file()
	_move("close")
	await wait_process_frames(1)
	main.file_dialog.close_file()
	assert_string_contains(_calendar_words(), "Today: ", "on the calendar while it is open")
	main._on_end_day()
	for i: int in range(40):
		if not main.notice_dialog.visible:
			break
		main.notice_dialog.close()
	await wait_process_frames(2)
	assert_false(_calendar_words().contains("Today: "), "no line once the run has ended")


func test_an_applicant_sits_the_mark_at_the_sign_up_desk() -> void:
	_start(WIN)
	while (main.sim.view()["applicants"] as Array).is_empty():
		main.sim.end_day()
	var id := str(main.sim.view()["applicants"][0]["id"])
	main._on_see_applicant(id)
	main._on_choose(Simulation.sign_up_key(id), "ask_experience")
	_press("SitMark", main.sign_up_dialog)
	assert_eq(main.view_manager.current(), "testing_room", "The Mark is played in the Testing Room")
	assert_false(main.sign_up_dialog.visible)
	assert_string_contains(_text_under(_exam()), "You run it")
	_play_to_the_end()
	_move("close")
	await wait_process_frames(1)
	assert_true(main.sign_up_dialog.visible, "back to the sign-up")
	var mark := main.sign_up_dialog.find_child("MarkResult", true, false) as Label
	assert_not_null(mark)
	assert_string_contains(mark.text, "pass")
	assert_null(_find("SitMark", main.sign_up_dialog), "The Mark is sat once")


func test_the_examiner_shows_on_the_calendar_and_her_visit_is_a_notice() -> void:
	_start(VISIT)
	# The calendar on the wall rings her days, with no words (D12); read
	# close, it says them.
	for day: int in range(1, int(main.sim.view()["days_in_month"]) + 1):
		assert_eq(main.desk_view.calendar.find_child("Ring_%d" % day, true, false) != null, day >= 22 and day <= 28,
			"day %d" % day)
	assert_string_contains(_calendar_words(), "visits on days 22 to 28.")
	main._report({"ok": true})
	assert_true(main.notice_dialog.visible)
	assert_string_contains(_text_under(main.notice_dialog), "will hold the C, B and A exams on days 22 to 28 of month 1.")


func test_nominating_from_the_file_while_nominations_are_open() -> void:
	_start(VISIT)
	var id := _free_in_hall()
	main._on_open_file(id)
	var slots := main.sim.calendar.slots_left
	_press("Nominate", main.file_dialog)
	assert_eq(main.sim.calendar.slots_left, slots - 1)
	assert_true(main.file_dialog.visible)
	assert_null(_find("Nominate", main.file_dialog))
	assert_string_contains(_text_under(main.file_dialog), "Nominated for the C exam")


## Nominates someone, posts the seat list, and sends them to the quarry today.
func _to_the_quarry() -> String:
	var sim := main.sim
	var id := _free_in_hall()
	sim.nominate(id, "C")
	var visit: Dictionary = sim._current_visit()
	sim._fill_seats(visit)
	for day: Variant in visit["seats"]:
		for row: Dictionary in visit["seats"][day]:
			if row["id"] == id:
				visit["seats"][sim.calendar.day] = [row]
	sim._sit_today(visit)
	sim.changed()  # changed directly, not by an action: tell the view cache
	main.refresh()
	return id


func test_the_seat_list_names_every_desk_and_the_quarry_is_in_the_tracking_book() -> void:
	_start(VISIT)
	var id := _to_the_quarry()
	var seats: Array = main.sim.take_notices().filter(func(notice: Dictionary) -> bool: return notice["type"] == "seat_list")
	main.notice_dialog.show_notice(seats[0])
	var text := _text_under(main.notice_dialog)
	assert_string_contains(text, "(C, your desk)")
	assert_string_contains(text, "Fenn Odo's desk")
	main.notice_dialog.close()
	await main.go_to_shelf()
	_press("TrackingBook", main.shelf_view)
	await wait_process_frames(2)
	assert_true(main.tracking_book.visible, "the tracking book, open on the desk top")
	var entry := main.tracking_book.find_child("Quarry_%s" % id, true, false)
	assert_not_null(entry)
	assert_string_contains(_text_under(entry), "At the quarry")


func test_her_report_comes_as_a_notice_and_the_result_may_be_argued_once() -> void:
	_start(VISIT.merged(LOSE))
	var id := _to_the_quarry()
	main.sim.take_notices()
	main.sim._settle_away_runs(true)
	main._report({"ok": true})
	assert_true(main.notice_dialog.visible)
	assert_string_contains(_text_under(main.notice_dialog), "The examiner's report")
	for i: int in range(40):
		if not main.notice_dialog.visible:
			break
		main.notice_dialog.close()
	main._on_open_file(id)
	var run_id := int(main.sim.find_adventurer(id).exams.back()["run"])
	_press("Argue_%d" % run_id, main.file_dialog)
	assert_string_contains(_text_under(main.file_dialog), "Thava Sorn: ")
	assert_null(_find("Argue_%d" % run_id, main.file_dialog), "once")


func test_a_death_in_an_exam_says_which_exam() -> void:
	_start({"exams.base": -1000, "exams.chance_min": 0,
		"exams.harm_guild": [[0, 0, 100], [0, 0, 100], [0, 0, 100], [0, 0, 100]]})
	_order_from_file()
	_move("hold")
	assert_string_contains(_exam().find_child("ResultWord", true, false).text, "CLEAR FAIL")
	assert_true(main.notice_dialog.visible)
	assert_string_contains(_text_under(main.notice_dialog), "Died in an exam")


func test_f3_shows_each_round_with_its_roll_and_the_visit() -> void:
	_start(VISIT.merged(LOSE))
	_to_the_quarry()
	var text := DebugText.overlay_text(main.sim.debug_view())
	assert_string_contains(text, "EXAMS")
	assert_string_contains(text, "lost")
	assert_string_contains(text, "other desks: ")
	assert_string_contains(text, "seniority")


func test_end_day_stays_on_screen_with_the_examiner_and_an_exam_open() -> void:
	_start(VISIT)
	_order_from_file()
	_move("close")
	await wait_process_frames(1)
	main.file_dialog.close_file()
	await wait_process_frames(3)
	# The tray line for the day's exams is gone: the calendar on the wall
	# carries her ringed days and, read close, the exam held today. It and the
	# snuffer that ends the day stay inside the picture.
	var end_day: BaseButton = _find("EndDay", main.desk_view)
	var calendar: Control = main.desk_view.calendar
	assert_eq(main.view_manager.current(), "desk")
	assert_true(end_day.is_visible_in_tree())
	assert_true(calendar.is_visible_in_tree())
	assert_not_null(calendar.find_child("Ring_22", true, false), "her days ringed")
	assert_eq(main.size, Picture.BASE)
	var stage := main.get_global_rect()
	assert_true(stage.encloses(calendar.get_global_rect()), "the calendar: %s" % calendar.get_global_rect())
	assert_true(stage.encloses(end_day.get_global_rect()), "the snuffer: %s" % end_day.get_global_rect())
	assert_string_contains(_calendar_words(), "Today: ")
