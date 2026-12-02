extends GutTest
## Smoke tests for the main screen. They press the real buttons and tags, so
## they check that a whole month can be played with the mouse alone: people
## are clicked for their option tags, and the desk's objects stand in for the
## top bar and the panels.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")
const RandomPlayer := preload("res://tools/random_player.gd")
const OptionTags := preload("res://ui/option_tags.gd")

var main: Main


func before_each() -> void:
	main = MainScene.instantiate() as Main
	main.start_seed = 11
	main.start_data = H.content_data()
	main.stamp_seconds = 0.0
	main.use_settings = false
	main.skip_moves = true
	add_child_autofree(main)


## Panels free their old contents with queue_free(), which happens at the end
## of a frame. Tests run inside one frame, so let a couple pass before ending.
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
	assert_true(_enabled(button), "%s can be pressed" % node_name)
	if not _enabled(button):
		return
	if H.is_box(button):
		main.press_stamp(H.stamp_for(button, node_name), button)
	else:
		(button as BaseButton).pressed.emit()


## Clicks someone in the hall or at the counter, then presses one of their
## option tags, by the name the front-desk card's button had (D14).
func _tag(person: String, tag: String) -> void:
	_press(person)
	_press(tag, main.option_tags)


## Takes a posted slip from the tray into a hand and pins it to the board (L4).
func _pin(quest_id: String) -> void:
	_press("DeskSlip_%s" % quest_id, main.desk_view)
	_press("PickUp_%s" % quest_id, main.option_tags)
	assert_true(main.hands.holding(quest_id), "the slip is in hand")
	_press("QuestBoard", main.desk_view)
	main._on_pin_requested(Vector2(300, 200))
	assert_true(main.sim.board.has(quest_id), "pinned to the board")
	main.view_manager.back()


## Closes every notice that is showing. Returns the notice headings seen.
func _dismiss_notices() -> Array[String]:
	var seen: Array[String] = []
	while main.notice_dialog.visible:
		seen.append((main.notice_dialog.head.get_child(0) as Label).text)
		_press("NoticeNext", main.notice_dialog)
	return seen


func _press_end_day() -> Array[String]:
	_press("EndDay")
	return _dismiss_notices()


func _interview_over(quest_id: String) -> bool:
	return bool(main.sim.conversation_view(Simulation.intake_key(quest_id))["ended"])


## Sees a client and fills in their form through the dialog's buttons: rated
## at their own estimate, a party of one, their first offer taken. Returns
## false if they walked out on the way.
func _fill_form(quest_id: String, party_size: int = 1) -> bool:
	var dialog := main.interview_dialog
	_tag("Client_%s" % quest_id, "SeeClient_%s" % quest_id)
	assert_true(dialog.visible, "the interview opens")
	var form: Dictionary = main.sim.conversation_view(Simulation.intake_key(quest_id))["form"]
	_press("FormRank_%s" % form["claimed_rank"], dialog)
	_press("FormParty_%d" % party_size, dialog)
	if _find("Choice_talk_fee", main.notepad) != null:
		_press("Choice_talk_fee", main.notepad)
	if not _interview_over(quest_id) and _find("Choice_accept_fee", main.notepad) != null:
		_press("Choice_accept_fee", main.notepad)
	return not _interview_over(quest_id)


func test_a_full_month_can_be_played_by_pressing_buttons() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var counts := {"posts": 0, "rejects": 0, "questions": 0, "walk_outs": 0, "dispatches": 0, "debriefs": 0,
		"files": 0, "tests": 0, "marks": 0, "signed": 0, "turned_away": 0}
	var notices: Array[String] = []
	var days := 0
	while not main.sim.campaign_over and days < 40:
		days += 1
		# Debrief everyone waiting in the hall.
		while true:
			var waiting: Array = main.sim.view()["waiting_debrief"]
			if waiting.is_empty() or main.sim.calendar.slots_left <= 0:
				break
			_press("Debrief_%d" % waiting[0]["id"])
			# The blank sheet lies on the desk; the guild seal opens it (L3-2).
			assert_true(main.debrief_dialog.is_blank(), "the blank debrief sheet lies on the desk")
			_press("OpenDebrief", main.debrief_dialog)
			assert_true(main.debrief_dialog.visible, "the debrief opens")
			_press("CloseDebrief", main.debrief_dialog)
			counts["debriefs"] += 1

		# Talk to someone at the counter, open their file beside the talk, jot a
		# note, and now and then order an assessment.
		var hall: Array = main.sim.view()["hall"]
		if not hall.is_empty() and rng.randf() < 0.5:
			var adventurer_id := str(hall[rng.randi_range(0, hall.size() - 1)]["id"])
			_tag("File_%s" % adventurer_id, "Talk_%s" % adventurer_id)
			assert_true(main.notepad.is_open(), "the notepad opens for the talk")
			_tag("File_%s" % adventurer_id, "OpenFile_%s" % adventurer_id)
			assert_true(main.file_dialog.visible, "the file lies beside the talk")
			# Someone already talked out today says so, and the chat ends.
			if _enabled(_find("Choice_keeping", main.notepad)):
				_press("Choice_keeping", main.notepad)
			if _enabled(_find("Choice_goodbye", main.notepad)):
				_press("Choice_goodbye", main.notepad)
			assert_false(main.notepad.is_open(), "the talk is over")
			(main.file_dialog.find_child("Notes", true, false) as TextEdit).text = "Seen on day %d." % main.sim.calendar.day
			_press("CloseFile", main.file_dialog)
			# Now and then, have them assessed in the Infirmary (L3-3).
			if rng.randf() < 0.3 and main.sim.calendar.slots_left > 0:
				await main._on_infirmary()
				main.open_infirmary_paper()
				main.infirmary_paper.select_for_assessment(adventurer_id)
				if _enabled(_find("Assess", main.infirmary_paper)):
					_press("Assess", main.infirmary_paper)
					counts["tests"] += 1
				_press("CloseInfirmary", main.infirmary_paper)
				main.view_manager.go("desk")
			counts["files"] += 1

		# See each client, ask a question now and then, fill in the form and
		# post it. Or turn them away.
		for client: Dictionary in main.sim.view()["desk"]:
			var quest_id := str(client["id"])
			if rng.randf() < 0.2:
				_tag("Client_%s" % quest_id, "Reject_%s" % quest_id)
				counts["rejects"] += 1
				continue
			_tag("Client_%s" % quest_id, "SeeClient_%s" % quest_id)
			var dialog := main.interview_dialog
			assert_true(_find("PostForm", dialog).disabled, "Post waits for the form")
			for question: String in ["ask_hands", "ask_tried", "ask_else"]:
				if rng.randf() < 0.3 and _find("Choice_" + question, main.notepad) != null and not _interview_over(quest_id):
					_press("Choice_" + question, main.notepad)
					counts["questions"] += 1
			if _interview_over(quest_id):
				_press("CloseInterview", dialog)
				counts["walk_outs"] += 1
				continue
			if not _fill_form(quest_id, rng.randi_range(1, 3)):
				_press("CloseInterview", dialog)
				counts["walk_outs"] += 1
				continue
			if not _enabled(_find("PostForm", dialog)):
				_press("StepAway", dialog)
				break
			_press("PostForm", dialog)
			assert_false(dialog.visible, "the dialog closes once posted")
			counts["posts"] += 1
			# The slip lies in the tray; take it in hand and pin it to the board (L4).
			_pin(quest_id)

		# See each applicant, file them as they claim, and sign them. Or turn them away.
		for applicant: Dictionary in main.sim.view()["applicants"]:
			var adventurer_id := str(applicant["id"])
			if rng.randf() < 0.15:
				_tag("Applicant_%s" % adventurer_id, "TurnAway_%s" % adventurer_id)
				counts["turned_away"] += 1
				continue
			_tag("Applicant_%s" % adventurer_id, "SeeApplicant_%s" % adventurer_id)
			var sign_up := main.sign_up_dialog
			assert_true(sign_up.visible, "the sign-up form opens")
			var form: Dictionary = main.sim.conversation_view(Simulation.sign_up_key(adventurer_id))["form"]
			_press("FormClass_%s" % form["claimed_class"], sign_up)
			_press("FormRank_%s" % form["claimed_rank"], sign_up)
			if not _enabled(_find("SignForm", sign_up)):
				_press("StepAwaySignUp", sign_up)
				break
			_press("SignForm", sign_up)
			assert_false(sign_up.visible, "the form closes once signed")
			counts["signed"] += 1

		# Mark long-overdue parties missing, then dead, in the tracking book.
		_press("TrackingBook")
		for party: Dictionary in main.sim.view()["tracking"]:
			var overdue_by := int(main.sim.calendar.day) - int(party["expected_return_day"])
			if party["status"] == "Overdue" and overdue_by >= 4 and _enabled(_find("Missing_%d" % party["id"])):
				_press("Missing_%d" % party["id"])
				counts["marks"] += 1
			elif party["status"] == "Missing" and overdue_by >= 6 and _enabled(_find("Dead_%d" % party["id"])):
				_press("Dead_%d" % party["id"])
				counts["marks"] += 1
		_press("CloseTrackingBook", main.tracking_book)

		# Send a party out on each posted quest while anyone is free.
		for slip: Dictionary in main.sim.view()["board"]:
			if main.sim.calendar.slots_left <= 0:
				break
			# Click the slip on the board, and choose Dispatch.
			main.open_slip_tags(str(slip["id"]), Rect2(400, 300, 20, 20))
			_press("Dispatch_%s" % slip["id"], main.option_tags)
			assert_true(main.dispatch_form.visible, "the dispatch form lies on the desk")
			# Call people over from the hall. Anyone Sister Thole has not
			# cleared would need signing fit first; leave them.
			var free: Array[String] = []
			for row: Dictionary in main.sim.view()["hall"]:
				if row["available"] and not (row["held"] and not row["signed_fit"]):
					free.append(str(row["id"]))
			if free.is_empty():
				_press("Cancel", main.dispatch_form)
				break
			for i: int in range(rng.randi_range(1, mini(3, free.size()))):
				_tag("File_%s" % free[i], "CallOver_%s" % free[i])
			assert_true(_find("Stamp", main.dispatch_form).disabled, "the seal waits for their answers")
			_press("Offer", main.dispatch_form)
			if not _enabled(_find("Stamp", main.dispatch_form)):
				# Someone said no: put the form away, for free.
				_press("Cancel", main.dispatch_form)
				continue
			_press("Stamp", main.dispatch_form)
			assert_false(main.dispatch_form.visible, "the form is done with once sealed")
			counts["dispatches"] += 1

		notices.append_array(_press_end_day())

	assert_true(main.sim.campaign_over, "the month ended after %d days" % days)
	assert_eq(days, 28)
	var summaries: Array[String] = []
	for heading: String in notices:
		if heading.ends_with("summary"):
			summaries.append(heading)
	assert_eq(PackedStringArray(summaries), PackedStringArray([
		"Month 1, week 1 summary", "Month 1, week 2 summary", "Month 1, week 3 summary", "Month 1, week 4 summary",
		"Month 1 summary"]),
		"each week's summary, then the month's")
	assert_true(_find("EndDay").disabled, "End Day is off once the month is over")
	_press("MonthSummary")
	assert_true(main.notice_dialog.visible, "the month summary can be opened again")
	_dismiss_notices()
	for key: String in ["posts", "dispatches", "debriefs", "files", "questions"]:
		assert_gt(int(counts[key]), 3, key)
	assert_gt(int(counts["rejects"]), 0, "rejects")
	assert_gt(int(counts["tests"]), 0, "assessments ordered from a file")
	assert_gt(int(counts["marks"]), 0, "parties marked missing or dead")
	assert_gt(int(counts["signed"]), 3, "applicants signed at the desk")


func test_talk_is_at_the_counter_and_the_file_beside_it_keeps_notes() -> void:
	_tag("File_a03", "Talk_a03")
	assert_true(main.notepad.is_open(), "Talk opens the notepad")
	assert_eq(main.counter()["id"], "a03", "and calls them to the counter")
	assert_eq(main.notepad.conversation.line_texts().size(), 1, "a greeting")
	_press("Choice_yourself", main.notepad)
	assert_eq(main.notepad.conversation.line_texts().size(), 3, "the question and a story")
	assert_eq(main.sim.calendar.slots_left, 8, "talking is free")

	_tag("File_a03", "OpenFile_a03")
	var file := main.file_dialog
	assert_true(file.visible, "the file lies beside the talk")
	assert_true(main.notepad.is_open(), "and the talk goes on")
	assert_null(file.find_child("Chat", true, false), "the file has no chat of its own")
	(file.find_child("Notes", true, false) as TextEdit).text = "Brags about griffins."
	_press("CloseFile", file)
	assert_false(file.visible)
	_tag("File_a03", "OpenFile_a03")
	assert_eq((file.find_child("Notes", true, false) as TextEdit).text, "Brags about griffins.", "notes are kept")

	var rank_line := file.find_child("RankLine", true, false) as Label
	assert_string_contains(rank_line.text, ", certified", "the starting roster is certified")


func test_number_keys_pick_choices_in_a_chat() -> void:
	_tag("File_a01", "Talk_a01")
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
	assert_false(main.notepad.is_open(), "the notepad is put away")
	assert_true(main.counter().is_empty(), "and they go back to their place")


func test_the_form_fills_in_as_the_client_talks() -> void:
	var quest_id := str(main.sim.view()["desk"][0]["id"])
	var dialog := main.interview_dialog
	_tag("Client_%s" % quest_id, "SeeClient_%s" % quest_id)
	assert_eq(main.notepad.conversation.line_texts().size(), 3, "the opener, the pitch and the logistics")
	var form_text := _texts(dialog.form_panel)
	var title := str(main.sim.quests[quest_id].title)
	assert_has(form_text, title, "the title is on the form")
	assert_has(form_text, "Fee: not yet discussed")
	_press("Choice_talk_fee", main.notepad)
	var offer := int(main.sim.conversation_view(Simulation.intake_key(quest_id))["form"]["offer"])
	assert_has(_texts(dialog.form_panel), "Fee: they offer %d copper" % offer)
	assert_string_contains(main.notepad.conversation.line_texts()[-1], str(offer), "the client names the figure")
	_press("StepAway", dialog)
	assert_false(dialog.visible)
	_press("Client_%s" % quest_id)
	assert_eq(_find("SeeClient_%s" % quest_id, main.option_tags).text, "1. Carry on", "the desk remembers the conversation")
	_press("SeeClient_%s" % quest_id, main.option_tags)
	assert_eq(main.notepad.conversation.line_texts().size(), 5, "it picks up where it left off")


func test_a_number_key_says_a_line_at_the_desk() -> void:
	var quest_id := str(main.sim.view()["desk"][0]["id"])
	_tag("Client_%s" % quest_id, "SeeClient_%s" % quest_id)
	var choices: Array = main.sim.conversation_view(Simulation.intake_key(quest_id))["choices"]
	var index := -1
	for i: int in range(choices.size()):
		if choices[i]["id"] == "talk_fee":
			index = i
	var key := InputEventKey.new()
	key.keycode = (KEY_1 + index) as Key
	key.pressed = true
	get_viewport().push_input(key)
	assert_true(main.sim.conversation_view(Simulation.intake_key(quest_id))["form"]["fee_open"], "key %d talked about the fee" % (index + 1))
	_press("StepAway", main.interview_dialog)


func test_a_client_who_walks_out_leaves_only_close() -> void:
	var sim := H.single_quest_sim({}, [H.adventurer("a1", "Cleric", "D")],
		{"interview.patience_min": 1, "interview.patience_max": 1})
	main.use_simulation(sim)
	_tag("Client_q1", "SeeClient_q1")
	_press("Choice_ask_hands", main.notepad)
	assert_eq(main.notepad.conversation.line_texts()[-1], "A client walks out.")
	assert_null(_find("PostForm", main.interview_dialog), "nothing left to post")
	assert_null(_find("Choice_ask_tried", main.notepad), "nothing left to say")
	_press("CloseInterview", main.interview_dialog)
	assert_false(main.interview_dialog.visible)
	assert_null(main.hall.client_for("q1"), "gone from the counter")


func _texts(root: Node) -> Array[String]:
	var out: Array[String] = []
	for label: Node in root.find_children("*", "Label", true, false):
		out.append((label as Label).text)
	return out


func test_overdue_parties_can_be_marked_missing_then_dead_from_the_tracking_book() -> void:
	var sim := H.single_quest_sim({}, [H.adventurer("a1", "Rogue", "F"), H.adventurer("a2", "Wizard", "F")])
	main.use_simulation(sim)
	var party_id := H.post_and_dispatch(sim, ["a1", "a2"], -70)
	main.refresh()
	_press("TrackingBook")
	assert_true(main.tracking_book.visible, "the book opens from the desk")
	assert_null(_find("Missing_%d" % party_id, main.tracking_book), "no button while the party is only away")
	_press("CloseTrackingBook", main.tracking_book)
	for i: int in range(4):
		_press_end_day()
	_press("TrackingBook")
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
	_press("TrackingBook")
	_press("Missing_%d" % party_id)
	_press("Dead_%d" % party_id)
	_press("CloseTrackingBook", main.tracking_book)
	var seen := _press_end_day()
	assert_eq(PackedStringArray(seen), PackedStringArray(["Back from the dead"]))
	assert_eq(main.sim.money.desk_budget, 150, "back pay")


## Someone in the hall who will go today.
func _willing() -> String:
	for row: Dictionary in main.sim.view()["hall"]:
		if row["available"] and not row["held"] and main.sim.find_adventurer(str(row["id"])).morale > 40:
			return str(row["id"])
	return ""


func test_a_stamp_mark_shows_before_the_form_closes() -> void:
	main.stamp_seconds = 0.25
	var slip_id := str(main.sim.view()["desk"][0]["id"])
	assert_true(_fill_form(slip_id))
	_press("PostForm", main.interview_dialog)
	assert_eq(main.effects.mouse_filter, Control.MOUSE_FILTER_STOP, "clicks are held from the moment of stamping")
	assert_true(_find("Choice_ask_hands", main.notepad) == null or _find("Choice_ask_hands", main.notepad).disabled,
		"and the conversation's choices too")
	await wait_process_frames(6)
	var posted := main.effects.find_child("StampMark", true, false) as Control
	assert_not_null(posted, "the form is stamped")
	if posted != null:
		assert_true(main.interview_dialog.form_panel.get_global_rect().has_point(posted.get_global_rect().get_center()),
			"the mark lands on the posting form")
	assert_eq(main.sim.view()["desk_slips"].size(), 1, "the post itself has happened: the slip is in the tray")
	assert_true(main.interview_dialog.visible, "the dialog stays open while the stamp shows")
	await wait_seconds(0.4)
	assert_null(main.effects.find_child("StampMark", true, false), "the mark lifts")
	assert_false(main.interview_dialog.visible, "then it closes")

	main._on_dispatch_requested(slip_id)
	main.call_over(_willing())
	_press("Offer", main.dispatch_form)
	_press("Stamp", main.dispatch_form)
	await wait_process_frames(6)
	assert_not_null(main.effects.find_child("StampMark", true, false), "the form is stamped")
	var mark := main.effects.find_child("StampMark", true, false) as Control
	assert_true(main.dispatch_form.panel.get_global_rect().has_point(mark.get_global_rect().get_center()),
		"the mark lands on the form")
	assert_true(main.dispatch_form.visible, "and stays on the desk while the stamp shows")
	assert_eq(main.effects.mouse_filter, Control.MOUSE_FILTER_STOP, "clicks are held while it shows")
	await wait_seconds(0.4)
	assert_false(main.dispatch_form.visible, "then it is done with")
	assert_eq(main.effects.mouse_filter, Control.MOUSE_FILTER_IGNORE)


func test_buttons_that_stamp_switch_off_when_the_slots_run_out() -> void:
	main.sim.calendar.slots_left = 0
	main.sim.changed()  # changed directly, not by an action: tell the view cache
	main.refresh()
	for client: Dictionary in main.sim.view()["desk"]:
		_press("Client_%s" % client["id"])
		assert_false(_find("Reject_%s" % client["id"], main.option_tags).disabled, "turning away is free")
		main.option_tags.close()
		assert_true(_fill_form(str(client["id"])), "talking is free")
		var post: Variant = _find("PostForm", main.interview_dialog)
		assert_eq(main.press_stamp("seal", post), "dry", "the seal on a ready form leaves only a faint ring")
		assert_true(main.stamp_rack.is_dry(), "the ink pad is dry")
		assert_false(main.sim.view()["desk_slips"].any(func(s: Dictionary) -> bool: return s["id"] == client["id"]), "nothing posted")
		_press("StepAway", main.interview_dialog)
	await main._on_infirmary()
	main.open_infirmary_paper()
	assert_eq(main.press_stamp("seal", _find("Assess", main.infirmary_paper)), "dry", "Assess")
	_press("CloseInfirmary", main.infirmary_paper)
	main.view_manager.go("desk")
	_press("File_a01")
	assert_false(_find("Talk_a01", main.option_tags).disabled, "Talk is free")
	main.option_tags.close()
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
	var desk: Array = main.sim.view()["desk"]
	if not desk.is_empty():
		main._on_see_client(str(desk[0]["id"]))
		for question: String in ["ask_hands", "ask_tried", "ask_else", "talk_fee"]:
			main._on_choose(Simulation.intake_key(str(desk[0]["id"])), question)
	var board: Array = main.sim.view()["board"]
	if not board.is_empty():
		main._on_dispatch_requested(str(board[0]["id"]))
		for row: Dictionary in main.sim.view()["hall"]:
			if row["available"]:
				main.call_over(str(row["id"]))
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


func test_tamsin_signs_up_at_the_desk_and_walks_into_the_hall() -> void:
	var dialog := main.sign_up_dialog
	assert_not_null(main.hall.applicant_for("tamsin_ferrow"), "she waits at the counter")
	_tag("Applicant_tamsin_ferrow", "SeeApplicant_tamsin_ferrow")
	assert_true(dialog.visible, "the sign-up form opens")
	assert_false(_enabled(_find("SignForm", dialog)), "Sign waits for a class and a rank")
	_press("Choice_ask_experience", main.notepad)
	_press("FormClass_Fighter", dialog)
	_press("FormRank_F", dialog)
	var slots := int(main.sim.view()["slots_left"])
	_press("SignForm", dialog)
	assert_false(dialog.visible, "the form closes once signed")
	assert_eq(int(main.sim.view()["slots_left"]), slots - 1, "signing used a time slot")
	assert_null(main.hall.applicant_for("tamsin_ferrow"), "no longer waiting at the counter")
	assert_not_null(main.hall.person_for("tamsin_ferrow"), "she is in the hall")
	_tag("File_tamsin_ferrow", "OpenFile_tamsin_ferrow")
	assert_true(main.file_dialog.visible, "her file opens")
	var notes := main.file_dialog.notes_text()
	assert_string_contains(notes, "Tamsin Ferrow, from Ferrow's Mill", "the file starts with what she said")


func test_an_applicant_can_be_turned_away_from_the_desk() -> void:
	_tag("Applicant_tamsin_ferrow", "TurnAway_tamsin_ferrow")
	assert_true(main.sim.view()["applicants"].is_empty())
	assert_null(main.hall.applicant_for("tamsin_ferrow"), "she has left the counter")


## Posts the first client's quest through the form. Returns its id, or "" if they walked out.
func _post_first_client() -> String:
	var quest_id := str(main.sim.view()["desk"][0]["id"])
	if not _fill_form(quest_id, 1):
		return ""
	_press("PostForm", main.interview_dialog)
	_pin(quest_id)
	return quest_id


func test_answering_a_request_with_a_yes_opens_the_dispatch_form_with_them_on_it() -> void:
	var quest_id := _post_first_client()
	assert_ne(quest_id, "", "a quest is posted")
	var bryn := main.sim.find_adventurer("a01")
	main.sim._open_request(bryn)
	main.sim.request_quests["a01"] = quest_id
	main.sim.changed()  # changed directly, not by an action: tell the view cache
	main.refresh()
	_tag("File_a01", "AnswerRequest_a01")
	assert_true(main.notepad.is_open(), "they ask at the counter")
	assert_eq(main.notepad.key, Simulation.request_key("a01"))
	_press("Choice_grant", main.notepad)
	assert_false(main.notepad.is_open(), "the talk is over")
	assert_true(main.dispatch_form.visible, "the dispatch form lies on the desk")
	assert_eq(main.called_over(), ["a01"] as Array[String], "with them already called over")
	_press("Offer", main.dispatch_form)
	assert_eq(main.dispatch_form.mark_of("a01"), "yes", "they asked for it, so they agree unasked (DSP-4)")


func test_a_curt_no_sends_them_back_to_their_seat() -> void:
	main.sim._open_request(main.sim.find_adventurer("a02"))
	main.sim.changed()  # changed directly, not by an action: tell the view cache
	main.refresh()
	_tag("File_a02", "AnswerRequest_a02")
	_press("Choice_refuse_curt", main.notepad)
	assert_true(main.sim.view()["requests"].is_empty())
	assert_eq(str(OptionTags.options_for("adventurer", "a02", main.sim.view())[0]["id"]), "talk",
		"nothing left to answer: clicking them offers a talk")


func test_a_refusal_shows_on_the_dispatch_form() -> void:
	var quest_id := _post_first_client()
	main.sim.tuning = main.sim.tuning.with_overrides({"refusal.morale_at": 20})
	main.sim.find_adventurer("a01").morale = 5
	main._on_dispatch_requested(quest_id)
	main.call_over("a01")
	_press("Offer", main.dispatch_form)
	assert_eq(main.dispatch_form.mark_of("a01"), "no")
	assert_false(_enabled(_find("Stamp", main.dispatch_form)), "the seal will not take")
	var shown := main.dispatch_form.find_children("*", "Label", true, false).any(
		func(label: Label) -> bool: return label.text.contains("Won't go"))
	assert_true(shown, "with their refusal on it")


func test_someone_leaving_the_guild_brings_a_notice() -> void:
	main.sim.tuning = main.sim.tuning.with_overrides({"loyalty.leave_at": 15})
	main.sim.find_adventurer("a05").loyalty = 0
	var headings: Array[String] = []
	for day: int in range(7):
		headings.append_array(_press_end_day())
	assert_has(headings, "Left the guild")
	assert_null(main.hall.person_for("a05"), "Wren has gone from the hall")


func test_the_file_shows_kit_and_can_re_rate_with_a_rank_stamp() -> void:
	H.sign(main.sim, "tamsin_ferrow", "Fighter", "F")
	main.refresh()
	_tag("File_tamsin_ferrow", "OpenFile_tamsin_ferrow")
	var file := main.file_dialog
	var texts: Array[String] = []
	for label: Node in file.find_children("*", "Label", true, false):
		texts.append((label as Label).text)
	assert_true(texts.any(func(t: String) -> bool: return t.contains("Aldric's militia sword")), "her sword is in the kit")
	assert_null(file.find_child("FileRank", true, false) as OptionButton, "the drop-down has gone")
	assert_string_contains(str(file.find_child("FileRank", true, false).caption), "F on file")
	_press("FileRank_E", file)
	assert_eq(main.sim.data.rank_letter(main.sim.find_adventurer("tamsin_ferrow").rank_on_file), "E")
	assert_true(file.visible, "the file stays open")
	assert_string_contains(str(file.find_child("FileRank", true, false).caption), "E on file")
	assert_eq(main.layout.stamps_on("file:tamsin_ferrow").map(func(m: Dictionary) -> String: return str(m["stamp"])),
		["E"], "the E stays on her file")
	_tag("File_tamsin_ferrow", "Talk_tamsin_ferrow")
	assert_not_null(_find("Choice_see_to_kit", main.notepad), "the sword can be raised in a chat")


func test_someone_wanting_a_word_is_heard_out_at_the_counter() -> void:
	H.sign(main.sim, "tamsin_ferrow", "Fighter", "F")
	var tamsin := main.sim.find_adventurer("tamsin_ferrow")
	main.sim._fire_beat(tamsin, Story.beat_of(tamsin.sheet, "first_blood"))
	main.sim.changed()  # changed directly, not by an action: tell the view cache
	main.refresh()
	_tag("File_tamsin_ferrow", "HearStory_tamsin_ferrow")
	assert_true(main.notepad.is_open(), "she steps up to the counter")
	assert_eq(main.notepad.key, Simulation.story_key("tamsin_ferrow"))
	_press("Choice_choice_1", main.notepad)
	assert_true(main.sim.view()["stories"].is_empty(), "answered")
	assert_eq(str(OptionTags.options_for("adventurer", "tamsin_ferrow", main.sim.view())[0]["id"]), "talk",
		"nothing left to hear: clicking her offers a talk")


func test_a_story_notice_shows_its_title() -> void:
	H.sign(main.sim, "tamsin_ferrow", "Fighter", "F")
	var tamsin := main.sim.find_adventurer("tamsin_ferrow")
	var letter := Story.beat_of(tamsin.sheet, "the_letter")
	main.sim._fire_beat(tamsin, letter)
	main._report({"ok": true})
	assert_true(main.notice_dialog.visible)
	assert_eq(_dismiss_notices()[0], str(letter["title"]))


func test_an_ending_shows_the_scene_then_says_where_they_went_once() -> void:
	H.sign(main.sim, "tamsin_ferrow", "Fighter", "F")
	var tamsin := main.sim.find_adventurer("tamsin_ferrow")
	tamsin.funds = {"mill_fund": 3000}
	tamsin.morale = 20
	tamsin.fired_beats.append("the_letter")
	main.sim._fire_beat(tamsin, Story.beat_of(tamsin.sheet, "harvest"))
	main._report({"ok": true})
	var shown: Array[String] = []
	while main.notice_dialog.visible:
		for label: Node in main.notice_dialog.find_children("*", "Label", true, false):
			shown.append((label as Label).text)
		_press("NoticeNext", main.notice_dialog)
	assert_has(shown, "Left the guild")
	assert_false(shown.any(func(t: String) -> bool: return t.contains("Tamsin Ferrow Tamsin")), "her name once")
	assert_null(main.hall.person_for("tamsin_ferrow"), "she has gone from the hall")
