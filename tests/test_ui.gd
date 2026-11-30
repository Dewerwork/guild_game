extends GutTest
## Smoke tests for the main screen. They press the real buttons, so they check
## that a whole month can be played with the mouse alone.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")
const RandomPlayer := preload("res://tools/random_player.gd")

var main: Main


func before_each() -> void:
	main = MainScene.instantiate() as Main
	main.start_seed = 11
	main.stamp_seconds = 0.0
	add_child_autofree(main)


## Panels free their old contents with queue_free(), which happens at the end
## of a frame. Tests run inside one frame, so let a couple pass before ending.
func after_each() -> void:
	await wait_process_frames(2)


func _find(node_name: String, root: Node = null) -> BaseButton:
	var search_root: Node = main if root == null else root
	return search_root.find_child(node_name, true, false) as BaseButton


func _enabled(button: BaseButton) -> bool:
	return button != null and button.is_visible_in_tree() and not button.disabled


func _press(node_name: String, root: Node = null) -> void:
	var button := _find(node_name, root)
	assert_true(_enabled(button), "%s can be pressed" % node_name)
	if _enabled(button):
		button.pressed.emit()


## Closes every notice that is showing. Returns the notice headings seen.
func _dismiss_notices() -> Array[String]:
	var seen: Array[String] = []
	while main.notice_dialog.visible:
		seen.append((main.notice_dialog.body.get_child(0) as Label).text)
		_press("NoticeNext", main.notice_dialog)
	return seen


func _press_end_day() -> Array[String]:
	_press("EndDay")
	return _dismiss_notices()


func test_a_full_month_can_be_played_by_pressing_buttons() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var counts := {"posts": 0, "rejects": 0, "dispatches": 0, "debriefs": 0, "files": 0, "tests": 0, "marks": 0}
	var notices: Array[String] = []
	var days := 0
	while not main.sim.month_over and days < 40:
		days += 1
		# Debrief everyone waiting in the hall.
		while true:
			var waiting: Array = main.sim.view()["waiting_debrief"]
			if waiting.is_empty() or not _enabled(_find("Debrief_%d" % waiting[0]["id"])):
				break
			_press("Debrief_%d" % waiting[0]["id"])
			assert_true(main.debrief_dialog.visible, "the debrief opens")
			_press("CloseDebrief", main.debrief_dialog)
			counts["debriefs"] += 1

		# Open someone's file, talk, jot a note, and now and then pay for a rank test.
		var hall: Array = main.sim.view()["hall"]
		if not hall.is_empty() and rng.randf() < 0.5:
			var adventurer_id := str(hall[rng.randi_range(0, hall.size() - 1)]["id"])
			_press("File_%s" % adventurer_id)
			assert_true(main.file_dialog.visible, "the file opens")
			_press("Talk", main.file_dialog)
			_press("Choice_how_are_you", main.file_dialog)
			_press("Choice_goodbye", main.file_dialog)
			(main.file_dialog.find_child("Notes", true, false) as TextEdit).text = "Seen on day %d." % main.sim.calendar.day
			if rng.randf() < 0.3 and _enabled(_find("RankTest", main.file_dialog)):
				_press("RankTest", main.file_dialog)
				counts["tests"] += 1
			_press("CloseFile", main.file_dialog)
			counts["files"] += 1

		# Rate and post each slip, or reject it.
		for slip: Dictionary in main.sim.view()["intake"]:
			var quest_id := str(slip["id"])
			if rng.randf() < 0.2:
				_press("Reject_%s" % quest_id)
				counts["rejects"] += 1
				continue
			assert_true(_find("Post_%s" % quest_id).disabled, "Post waits for a rating")
			var rating: String = ["F", "E", "D", "C"][rng.randi_range(0, 3)]
			_find("Rate_%s_%s" % [quest_id, rating]).button_pressed = true
			if not _enabled(_find("Post_%s" % quest_id)):
				break
			_press("Post_%s" % quest_id)
			counts["posts"] += 1

		# Mark long-overdue parties missing, then dead.
		for party: Dictionary in main.sim.view()["tracking"]:
			var overdue_by := int(main.sim.calendar.day) - int(party["expected_return_day"])
			if party["status"] == "Overdue" and overdue_by >= 4 and _enabled(_find("Missing_%d" % party["id"])):
				_press("Missing_%d" % party["id"])
				counts["marks"] += 1
			elif party["status"] == "Missing" and overdue_by >= 6 and _enabled(_find("Dead_%d" % party["id"])):
				_press("Dead_%d" % party["id"])
				counts["marks"] += 1

		# Send a party out on each posted quest while anyone is free.
		for slip: Dictionary in main.sim.view()["board"]:
			if not _enabled(_find("Dispatch_%s" % slip["id"])):
				break
			_press("Dispatch_%s" % slip["id"])
			assert_true(main.dispatch_dialog.visible, "the dispatch form opens")
			var ticks := main.dispatch_dialog.find_children("Tick_*", "CheckBox", true, false)
			if ticks.is_empty():
				_press("Cancel", main.dispatch_dialog)
				break
			assert_true(_find("Stamp", main.dispatch_dialog).disabled, "Stamp waits for a tick")
			for i: int in range(rng.randi_range(1, mini(3, ticks.size()))):
				(ticks[i] as CheckBox).button_pressed = true
			_press("Stamp", main.dispatch_dialog)
			assert_false(main.dispatch_dialog.visible, "the form closes once stamped")
			counts["dispatches"] += 1

		notices.append_array(_press_end_day())

	assert_true(main.sim.month_over, "the month ended after %d days" % days)
	assert_eq(days, 28)
	var summaries: Array[String] = []
	for heading: String in notices:
		if heading.ends_with("summary"):
			summaries.append(heading)
	assert_eq(PackedStringArray(summaries), PackedStringArray([
		"Week 1 summary", "Week 2 summary", "Week 3 summary", "Week 4 summary", "Month summary"]),
		"each week's summary, then the month's")
	assert_true(_find("EndDay").disabled, "End Day is off once the month is over")
	_press("MonthSummary")
	assert_true(main.notice_dialog.visible, "the month summary can be opened again")
	_dismiss_notices()
	for key: String in ["posts", "dispatches", "debriefs", "files"]:
		assert_gt(int(counts[key]), 3, key)
	assert_gt(int(counts["rejects"]), 0, "rejects")
	assert_gt(int(counts["tests"]), 0, "rank tests")
	assert_gt(int(counts["marks"]), 0, "parties marked missing or dead")


func test_the_file_shows_talk_keeps_notes_and_runs_a_rank_test() -> void:
	_press("File_a03")
	var file := main.file_dialog
	assert_true(file.visible)
	assert_false(file.chat.is_visible_in_tree(), "no chat before talking")
	_press("Talk", file)
	assert_true(file.chat.is_visible_in_tree(), "Talk opens the chat")
	assert_eq(file.chat.line_texts().size(), 1, "a greeting")
	assert_false(_find("Talk", file).is_visible_in_tree(), "Talk waits while the chat is open")
	_press("Choice_past_work", file)
	assert_eq(file.chat.line_texts().size(), 3, "the question and a story")
	assert_eq(main.sim.calendar.slots_left, 8, "talking is free")

	(file.find_child("Notes", true, false) as TextEdit).text = "Brags about griffins."
	_press("CloseFile", file)
	assert_false(file.visible)
	_press("File_a03")
	assert_eq((file.find_child("Notes", true, false) as TextEdit).text, "Brags about griffins.", "notes are kept")

	_press("RankTest", file)
	assert_eq(main.sim.money.desk_budget, 180, "the test is paid from the desk budget")
	assert_eq(main.sim.calendar.slots_left, 7, "the test is stamped")
	assert_true(file.visible, "the file stays open")
	assert_false(_enabled(_find("RankTest", file)), "only one test per adventurer")
	var sheet_text: Array[String] = []
	for label: Node in file.find_children("*", "Label", true, false):
		sheet_text.append((label as Label).text)
	assert_has(sheet_text, "Tested rank: F", "the file now shows the tested rank")
	assert_eq((file.find_child("Notes", true, false) as TextEdit).text, "Brags about griffins.", "notes survive the test")


func test_number_keys_pick_choices_in_a_chat() -> void:
	_press("File_a01")
	var file := main.file_dialog
	_press("Talk", file)
	var choices: Array = main.sim.conversation_view("adventurer:a01")["choices"]
	assert_eq(str(choices[choices.size() - 1]["id"]), "goodbye", "goodbye is last")
	var key := InputEventKey.new()
	key.keycode = (KEY_1 + choices.size() - 1) as Key
	key.pressed = true
	get_viewport().push_input(key)
	var release := key.duplicate() as InputEventKey
	release.pressed = false
	get_viewport().push_input(release)
	assert_true(main.sim.conversation_view("adventurer:a01")["ended"], "the last number said goodbye")
	assert_true(_find("Talk", file).is_visible_in_tree(), "Talk is back for another chat")
	_press("CloseFile", file)


func test_overdue_parties_can_be_marked_missing_then_dead_from_the_tracking_book() -> void:
	var sim := H.single_quest_sim({}, [H.adventurer("a1", "Rogue", "F"), H.adventurer("a2", "Wizard", "F")])
	main.use_simulation(sim)
	var party_id := H.post_and_dispatch(sim, ["a1", "a2"], -70)
	main.refresh()
	assert_null(_find("Missing_%d" % party_id), "no button while the party is only away")
	for i: int in range(4):
		_press_end_day()
	_press("Missing_%d" % party_id)
	assert_eq(main.sim.view()["tracking"][0]["status"], "Missing")
	_press("Dead_%d" % party_id)
	assert_eq(main.sim.view()["tracking"].size(), 0, "the party leaves the tracking book")
	assert_eq(main.sim.view()["hall"].size(), 0, "and its members leave the roster")


func test_a_party_marked_dead_that_walks_back_in_brings_a_notice() -> void:
	var sim := H.single_quest_sim({"distance_days": 1, "work_days": 2}, [H.adventurer("a1", "Cleric", "D")])
	main.use_simulation(sim)
	var party_id := H.post_and_dispatch(sim, ["a1"], 5)
	main.refresh()
	for i: int in range(5):
		_press_end_day()
	_press("Missing_%d" % party_id)
	_press("Dead_%d" % party_id)
	var seen := _press_end_day()
	assert_eq(PackedStringArray(seen), PackedStringArray(["Back from the dead"]))
	assert_eq(main.sim.money.desk_budget, 150, "back pay")


func test_a_stamp_mark_shows_before_the_form_closes() -> void:
	main.stamp_seconds = 0.25
	var slip_id := str(main.sim.view()["intake"][0]["id"])
	_find("Rate_%s_D" % slip_id).button_pressed = true
	_press("Post_%s" % slip_id)
	assert_eq(main.effects.mouse_filter, Control.MOUSE_FILTER_STOP, "clicks are held from the moment of stamping")
	await wait_process_frames(6)
	assert_not_null(main.effects.find_child("StampMark", true, false), "the slip is stamped")
	assert_eq(main.sim.view()["board"].size(), 1, "the post itself has happened")
	await wait_seconds(0.4)
	assert_null(main.effects.find_child("StampMark", true, false), "the mark lifts")

	_press("Dispatch_%s" % slip_id)
	(main.dispatch_dialog.find_children("Tick_*", "CheckBox", true, false)[0] as CheckBox).button_pressed = true
	_press("Stamp", main.dispatch_dialog)
	await wait_process_frames(6)
	assert_not_null(main.effects.find_child("StampMark", true, false), "the form is stamped")
	var mark := main.effects.find_child("StampMark", true, false) as Control
	assert_true(main.dispatch_dialog.panel.get_global_rect().has_point(mark.get_global_rect().get_center()),
		"the mark lands on the form")
	assert_true(main.dispatch_dialog.visible, "and stays open while the stamp shows")
	assert_eq(main.effects.mouse_filter, Control.MOUSE_FILTER_STOP, "clicks are held while it shows")
	await wait_seconds(0.4)
	assert_false(main.dispatch_dialog.visible, "then it closes")
	assert_eq(main.effects.mouse_filter, Control.MOUSE_FILTER_IGNORE)


func test_buttons_that_stamp_switch_off_when_the_slots_run_out() -> void:
	main.sim.calendar.slots_left = 0
	main.refresh()
	for slip: Dictionary in main.sim.view()["intake"]:
		_find("Rate_%s_D" % slip["id"]).button_pressed = true
		assert_true(_find("Post_%s" % slip["id"]).disabled, "Post")
		assert_false(_find("Reject_%s" % slip["id"]).disabled, "Reject is free")
	_press("File_a01")
	assert_true(_find("RankTest", main.file_dialog).disabled, "Rank test")
	assert_false(_find("Talk", main.file_dialog).disabled, "Talk is free")
	_press("CloseFile", main.file_dialog)
	assert_false(_find("EndDay").disabled)


func test_f3_toggles_the_debug_overlay() -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_F3
	key.pressed = true
	assert_false(main.debug_overlay.visible)
	main._input(key)
	assert_true(main.debug_overlay.visible)
	var text := (main.debug_overlay.find_child("DebugText", true, false) as Label).text
	assert_string_contains(text, "ADVENTURERS")
	assert_string_contains(text, "true ")
	main._input(key)
	assert_false(main.debug_overlay.visible)


func test_no_debug_text_is_on_screen_without_f3() -> void:
	var player := RandomPlayer.new(5)
	for i: int in range(6):
		player.play_day(main.sim)
	main.refresh()
	var board: Array = main.sim.view()["board"]
	if not board.is_empty():
		main._on_dispatch_requested(str(board[0]["id"]))
		for tick: Node in main.dispatch_dialog.find_children("Tick_*", "CheckBox", true, false):
			(tick as CheckBox).button_pressed = true
	var shown: Array[String] = []
	for node: Node in main.find_children("*", "Control", true, false):
		var control := node as Control
		if not control.is_visible_in_tree():
			continue
		if control is Label:
			shown.append((control as Label).text)
		elif control is Button:
			shown.append((control as Button).text)
	assert_gt(shown.size(), 20, "plenty on screen to check")
	# The shapes debug text takes, such as "fit 53", "roll 42", "true D".
	var patterns: Array[RegEx] = []
	for source: String in ["DEBUG", "\\bfit \\d", "\\broll \\d", "\\bmargin\\b", "\\btrue [FEDCBAS]\\b"]:
		patterns.append(RegEx.create_from_string(source))
	for text: String in shown:
		for pattern: RegEx in patterns:
			assert_null(pattern.search(text), "\"%s\" matches %s" % [text, pattern.get_pattern()])
