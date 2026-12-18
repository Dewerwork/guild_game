extends GutTest
## Smoke tests for the main screen. They press the real buttons and tags, and
## put papers down with Esc as the clerk does (no paper has a Close), so
## they check that a whole month can be played with the mouse alone: people
## are clicked for their option tags, and the desk's objects stand in for the
## top bar and the panels.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")
const RandomPlayer := preload("res://tools/random_player.gd")
const OptionTags := preload("res://ui/option_tags.gd")
const Paper := preload("res://ui/paper/paper.gd")
const Blank := preload("res://ui/paper/blank.gd")
const StampBox := preload("res://ui/desk/stamp_box.gd")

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


## Finds a node by name. A paper lays itself out a frame after it is filled
## in; one found on a paper is laid out now, as the clerk would see it.
func _find(node_name: String, root: Node = null) -> Variant:
	var search_root: Node = main if root == null else root
	var found := search_root.find_child(H.box_name(node_name), true, false)
	var paper := _paper_of(found)
	if paper != null and paper.visible:
		paper.lay_out()
	return found


func _enabled(button: Variant) -> bool:
	return button is Control and (button as Control).is_visible_in_tree() and not bool(button.get("disabled"))


## The paper a control is printed on, or null.
func _paper_of(control: Node) -> Paper:
	var node := control
	while node != null and not node is Paper:
		node = node.get_parent()
	return node as Paper


## Turns the paper a control is printed on to the page it lies on, as the
## folded corners do. What is in the foot is on every page.
func _turn_to(control: Control) -> void:
	var paper := _paper_of(control)
	if paper == null or paper == control or not paper.body.is_ancestor_of(control):
		return
	paper.lay_out()
	var block: Node = control
	while block.get_parent() != paper.body:
		block = block.get_parent()
	var page := paper.body.page_of(block as Control)
	if page >= 0 and page != paper.page:
		paper.turn_to(page)


## Presses a button, or a stamp box (L3) the way the clerk would: picks up
## the stamp it takes and presses it in. One on a later page of its paper is
## turned to first.
func _press(node_name: String, root: Node = null) -> void:
	var button: Variant = _find(node_name, root)
	assert_true(_enabled(button), "%s can be pressed" % node_name)
	if not _enabled(button):
		return
	_turn_to(button)
	if H.is_box(button):
		main.press_stamp(H.stamp_for(button, node_name), button)
	else:
		(button as BaseButton).pressed.emit()


func _key(keycode: Key) -> InputEventKey:
	var key := InputEventKey.new()
	key.keycode = keycode
	key.pressed = true
	return key


## Esc: puts down the paper on top, or steps back toward the hall.
func _esc() -> void:
	main._input(_key(KEY_ESCAPE))


func _where() -> String:
	return main.view_manager.current()


## Steps back to the hall across the counter, the base view, with Esc.
func _back_to_the_hall() -> void:
	for i: int in range(6):
		if _where() == "desk" and not main._any_dialog_open():
			return
		_esc()
	assert_eq(_where(), "desk", "Esc steps back to the hall")


## Clicks someone in the hall or at the counter, then presses one of their
## option tags, by the name the front-desk card's button had (D14).
func _tag(person: String, tag: String) -> void:
	_press(person)
	_press(tag, main.option_tags)


## Clicks whoever stands face to face in the talk view, then one of their tags.
func _tag_at_counter(id: String, tag: String) -> void:
	_press("Person_%s" % id, main.talk_view)
	_press(tag, main.option_tags)


## Back at the desk, where the slip tray, the month's summary and the rest
## lie in sight below the hall (DS2).
func _look_down() -> void:
	_back_to_the_hall()
	assert_eq(_where(), "desk", "at the desk")


## Takes a posted slip from the tray into a hand and pins it to the board (L4).
func _pin(quest_id: String) -> void:
	_look_down()
	_press("DeskSlip_%s" % quest_id, main.desk_view)
	assert_true(main.slip_reader.visible, "the slip is read in full")
	_press("PickUp_%s" % quest_id, main.option_tags)
	assert_true(main.hands.holding(quest_id), "the slip is in hand")
	_back_to_the_hall()
	assert_false(main.slip_reader.visible, "Esc put the slip's reading down")
	_press("QuestBoard", main.desk_view)
	assert_eq(_where(), "board", "up at the board")
	main._on_pin_requested(Vector2(300, 200))
	assert_true(main.sim.board.has(quest_id), "pinned to the board")
	main.view_manager.back()


## The heading printed on the notice showing.
func _notice_heading() -> String:
	var heading := main.notice_dialog.find_child("HeadingText", true, false) as Label
	return heading.text if heading != null else ""


## Puts down every notice that is showing, with Esc. Returns the notice
## headings seen.
func _dismiss_notices() -> Array[String]:
	var seen: Array[String] = []
	while main.notice_dialog.visible and seen.size() < 60:
		seen.append(_notice_heading())
		_esc()
	assert_false(main.notice_dialog.visible, "every notice can be put down")
	return seen


func _press_end_day() -> Array[String]:
	_back_to_the_hall()
	_press("EndDay", main.desk_view)
	return _dismiss_notices()


## Takes the tracking book from the drawer under the desk: it lies open on
## the desk (UXD-3, DR-36a).
func _open_tracking_book() -> void:
	_look_down()
	main._input(_key(KEY_DOWN))
	assert_eq(_where(), "shelf", "down, under the desk")
	_press("TrackingBook", main.shelf_view)
	assert_eq(_where(), "desk", "the book is laid on the desk")


## Walks into the Infirmary. A scene of Sister Thole's story waiting there is
## played on walking in, face to face: it is heard out first, then goodbye.
func _enter_infirmary() -> void:
	await main._on_infirmary()
	await wait_process_frames(1)
	for turn: int in range(12):
		if not main.question_sheet.is_open():
			break
		if _enabled(_find("Choice_goodbye", main.question_sheet)):
			_press("Choice_goodbye", main.question_sheet)
			continue
		var lines := main.question_sheet.lines_on_page()
		assert_gt(lines.size(), 0, "something to answer her with")
		if lines.is_empty():
			break
		lines[0].pressed.emit()
	assert_false(main.question_sheet.is_open(), "she has been heard out")
	assert_eq(_where(), "infirmary", "in her room")
	_dismiss_notices()


func _interview_over(quest_id: String) -> bool:
	return bool(main.sim.conversation_view(Simulation.intake_key(quest_id))["ended"])


## Sees a client and fills in their form on the paper itself: rated at their
## own estimate, a party of one, their first offer taken. Returns false if
## they walked out on the way.
func _fill_form(quest_id: String, party_size: int = 1) -> bool:
	var dialog := main.interview_dialog
	var sheet := main.question_sheet
	if str(main.counter().get("id", "")) != quest_id:
		_tag("Client_%s" % quest_id, "SeeClient_%s" % quest_id)
	assert_true(dialog.is_visible_in_tree(), "the posting form lies on the desk")
	assert_eq(_where(), "talk", "face to face with the client")
	var form: Dictionary = main.sim.conversation_view(Simulation.intake_key(quest_id))["form"]
	_press("FormRank_%s" % form["claimed_rank"], dialog)
	if _interview_over(quest_id):
		return false
	_press("FormParty_%d" % party_size, dialog)
	if not _interview_over(quest_id) and _find("Choice_talk_fee", sheet) != null:
		_press("Choice_talk_fee", sheet)
	if not _interview_over(quest_id) and _find("Choice_accept_fee", sheet) != null:
		_press("Choice_accept_fee", sheet)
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
		for turn: int in range(20):
			var waiting: Array = main.sim.view()["waiting_debrief"]
			if waiting.is_empty() or main.sim.calendar.slots_left <= 0:
				break
			_press("Debrief_%d" % waiting[0]["id"], main.desk_view)
			# Debrief goes straight in: no blank sheet to seal first.
			assert_true(main.debrief_dialog.is_visible_in_tree(), "the debrief opens")
			# File it: the one thing a paper still has to press to be done with.
			_press("CloseDebrief", main.debrief_dialog)
			assert_false(main.debrief_dialog.visible, "filed, the sheet is put away")
			assert_eq(_where(), "desk", "and the screen is back on the hall")
			notices.append_array(_dismiss_notices())
			counts["debriefs"] += 1

		# Talk to someone at the counter, open their file beside the talk, jot a
		# note, and now and then order an assessment.
		var hall: Array = main.sim.view()["hall"]
		if not hall.is_empty() and rng.randf() < 0.5:
			var adventurer_id := str(hall[rng.randi_range(0, hall.size() - 1)]["id"])
			_tag("File_%s" % adventurer_id, "Talk_%s" % adventurer_id)
			assert_true(main.question_sheet.is_open(), "the question sheet is out for the talk")
			assert_eq(_where(), "talk", "face to face")
			_tag_at_counter(adventurer_id, "OpenFile_%s" % adventurer_id)
			assert_true(main.file_dialog.is_visible_in_tree(), "the file lies beside the talk")
			var note := "Seen on day %d." % main.sim.calendar.day
			var notes := main.file_dialog.find_child("Notes", true, false) as Blank
			_turn_to(notes)
			notes.start()
			for i: int in range(notes.text.length()):
				notes.rub_out()
			notes.write(note)
			notes.finish()
			# Someone already talked out today says so, and the chat ends.
			if _enabled(_find("Choice_keeping", main.question_sheet)):
				_press("Choice_keeping", main.question_sheet)
			if _enabled(_find("Choice_goodbye", main.question_sheet)):
				_press("Choice_goodbye", main.question_sheet)
			assert_false(main.question_sheet.is_open(), "the talk is over")
			# The file beside a talk is put away with it, and its notes kept.
			assert_false(main.file_dialog.visible, "the file is put away with the talk")
			assert_eq(str(main.sim.file_view(adventurer_id)["notes"]), note, "the note is kept")
			assert_eq(_where(), "desk", "back on the hall")
			# Now and then, have them assessed in the Infirmary (L3-3).
			if rng.randf() < 0.3 and main.sim.calendar.slots_left > 0:
				await _enter_infirmary()
				main.open_infirmary_paper()
				main.infirmary_paper.select_for_assessment(adventurer_id)
				if _enabled(_find("Assess", main.infirmary_paper)):
					_press("Assess", main.infirmary_paper)
					counts["tests"] += 1
				assert_true(main.infirmary_paper.visible, "her order book lies in the room")
				_esc()
				assert_false(main.infirmary_paper.visible, "Esc puts her order book down")
				notices.append_array(_dismiss_notices())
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
				if rng.randf() < 0.3 and _find("Choice_" + question, main.question_sheet) != null and not _interview_over(quest_id):
					_press("Choice_" + question, main.question_sheet)
					counts["questions"] += 1
			if _interview_over(quest_id) or not _fill_form(quest_id, rng.randi_range(1, 3)):
				# They walked out: the talk is over, and the screen is back on the hall.
				assert_false(main.question_sheet.is_open(), "nothing left to say")
				assert_eq(_where(), "desk", "the screen turns back to the hall")
				assert_false(dialog.is_visible_in_tree(), "and their form is gone with them")
				counts["walk_outs"] += 1
				continue
			if not _enabled(_find("PostForm", dialog)):
				# Step away: Esc puts the dealing aside, to take up again.
				_esc()
				assert_false(dialog.visible, "the form is put aside")
				assert_eq(_where(), "desk")
				break
			_press("PostForm", dialog)
			assert_false(dialog.visible, "the form is put away once posted")
			assert_eq(_where(), "desk", "the client goes, and the screen is back on the hall")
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
			assert_true(sign_up.is_visible_in_tree(), "the sign-up form lies on the desk")
			var form: Dictionary = main.sim.conversation_view(Simulation.sign_up_key(adventurer_id))["form"]
			_press("FormClass_%s" % form["claimed_class"], sign_up)
			_press("FormRank_%s" % form["claimed_rank"], sign_up)
			if not _enabled(_find("SignForm", sign_up)):
				# Step away: Esc puts the dealing aside.
				_esc()
				assert_false(sign_up.visible, "the form is put aside")
				break
			_press("SignForm", sign_up)
			assert_false(sign_up.visible, "the form is put away once signed")
			assert_eq(_where(), "desk")
			counts["signed"] += 1

		# Mark long-overdue parties missing, then dead, in the tracking book.
		_open_tracking_book()
		assert_true(main.tracking_book.visible, "the tracking book lies open")
		for party: Dictionary in main.sim.view()["tracking"]:
			var overdue_by := int(main.sim.calendar.day) - int(party["expected_return_day"])
			if party["status"] == "Overdue" and overdue_by >= 4 and _enabled(_find("Missing_%d" % party["id"], main.tracking_book)):
				_press("Missing_%d" % party["id"], main.tracking_book)
				counts["marks"] += 1
			elif party["status"] == "Missing" and overdue_by >= 6 and _enabled(_find("Dead_%d" % party["id"], main.tracking_book)):
				_press("Dead_%d" % party["id"], main.tracking_book)
				counts["marks"] += 1
		notices.append_array(_dismiss_notices())
		_esc()
		assert_false(main.tracking_book.visible, "Esc puts the book down")
		_back_to_the_hall()

		# Send a party out on each posted quest while anyone is free.
		for slip: Dictionary in main.sim.view()["board"]:
			if main.sim.calendar.slots_left <= 0:
				break
			# Click the slip on the board, and choose Dispatch.
			main.open_slip_tags(str(slip["id"]), Rect2(400, 300, 20, 20))
			_press("Dispatch_%s" % slip["id"], main.option_tags)
			_back_to_the_hall()
			assert_true(main.dispatch_form.visible, "the dispatch form is out")
			assert_true(main.desk_view.job_slip.is_visible_in_tree(), "and the job's slip lies on the desk")
			# Choose people in the hall's strip: leaned in over the job's
			# slip, a click lays their file in the row (quest slip QB-14).
			# Anyone Sister Thole has not cleared would need signing fit
			# first; leave them.
			var free: Array[String] = []
			for row: Dictionary in main.sim.view()["hall"]:
				if row["available"] and not (row["held"] and not row["signed_fit"]):
					free.append(str(row["id"]))
			if free.is_empty():
				# Esc at the desk puts the form away.
				_esc()
				assert_false(main.dispatch_form.visible, "the form is put away")
				break
			for i: int in range(rng.randi_range(1, mini(3, free.size()))):
				_press("File_%s" % free[i])
				assert_eq(_where(), "desk", "the view stays on the slip")
				assert_true(main.job_row().has(free[i]), "their file goes beside the slip")
			_press("CallThemOver", main.desk_view)
			assert_eq(_where(), "talk", "face to face with those called over")
			assert_true(main.dispatch_form.is_visible_in_tree(), "the form lies beside them")
			assert_true(_find("Stamp", main.dispatch_form).disabled, "the seal waits for their answers")
			_press("Offer", main.dispatch_form)
			if not _enabled(_find("Stamp", main.dispatch_form)):
				# Someone said no: put the form away, for free.
				_back_to_the_hall()
				_esc()
				assert_false(main.dispatch_form.visible, "the form is put away")
				continue
			_press("Stamp", main.dispatch_form)
			assert_false(main.dispatch_form.visible, "the form is done with once sealed")
			assert_eq(_where(), "desk", "and the screen is back on the hall")
			notices.append_array(_dismiss_notices())
			counts["dispatches"] += 1

		notices.append_array(_press_end_day())
		# A frame passes, as it would between a clerk's clicks.
		await wait_process_frames(1)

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
	_look_down()
	_press("MonthSummary", main.desk_view)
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
	assert_true(main.question_sheet.is_open(), "Talk lays the question sheet out")
	assert_eq(_where(), "talk", "face to face")
	assert_eq(main.counter()["id"], "a03", "and calls them to the counter")
	assert_eq(main.question_sheet.line_texts().size(), 1, "a greeting")
	_press("Choice_yourself", main.question_sheet)
	assert_eq(main.question_sheet.line_texts().size(), 3, "the question and a story")
	assert_eq(main.sim.calendar.slots_left, 8, "talking is free")

	_tag_at_counter("a03", "OpenFile_a03")
	var file := main.file_dialog
	assert_true(file.is_visible_in_tree(), "the file lies beside the talk")
	assert_true(main.question_sheet.is_open(), "and the talk goes on")
	assert_null(file.find_child("Chat", true, false), "the file has no chat of its own")
	var notes := file.find_child("Notes", true, false) as Blank
	_turn_to(notes)
	notes.start()
	notes.write("Brags about griffins.")
	notes.finish()
	# No Close on a paper: Esc puts the one on top down, and the talk goes on.
	_esc()
	assert_false(file.visible)
	assert_true(main.question_sheet.is_open(), "the talk goes on without the file")
	_tag_at_counter("a03", "OpenFile_a03")
	assert_eq((file.find_child("Notes", true, false) as Blank).text, "Brags about griffins.", "notes are kept")

	var rank_line := file.find_child("RankLine", true, false) as Label
	assert_string_contains(rank_line.text, ", certified", "the starting roster is certified")


## Where a line stands among those the number keys pick on the page showing, or -1.
func _key_place(choice: String) -> int:
	var lines := main.question_sheet.lines_on_page()
	for i: int in range(lines.size()):
		if str(lines[i].name) == choice:
			return i
	return -1


func _type_number(index: int) -> void:
	var key := _key((KEY_1 + index) as Key)
	get_viewport().push_input(key)
	var release := key.duplicate() as InputEventKey
	release.pressed = false
	get_viewport().push_input(release)


func test_number_keys_pick_choices_in_a_chat() -> void:
	_tag("File_a01", "Talk_a01")
	var choices: Array = main.sim.conversation_view("adventurer:a01")["choices"]
	assert_eq(str(choices[choices.size() - 1]["id"]), "goodbye", "goodbye is last")
	# The keys pick the lines on the page showing, in reading order (UX-D2).
	var place := _key_place("Choice_goodbye")
	assert_eq(place, main.question_sheet.lines_on_page().size() - 1, "and the last line on the sheet")
	assert_lt(place, 9, "within reach of the number keys")
	_type_number(place)
	assert_true(main.sim.conversation_view("adventurer:a01")["ended"], "the last number said goodbye")
	assert_false(main.question_sheet.is_open(), "the question sheet is put away")
	assert_true(main.counter().is_empty(), "and they go back to their place")
	assert_eq(_where(), "desk", "the screen turns back to the hall")


func test_the_form_fills_in_as_the_client_talks() -> void:
	var quest_id := str(main.sim.view()["desk"][0]["id"])
	var dialog := main.interview_dialog
	_tag("Client_%s" % quest_id, "SeeClient_%s" % quest_id)
	assert_eq(main.question_sheet.line_texts().size(), 3, "the opener, the pitch and the logistics")
	var form_text := _texts(dialog.form_panel)
	var title := str(main.sim.quests[quest_id].title)
	assert_has(form_text, title, "the title is on the form")
	assert_eq((dialog.find_child("Fee", true, false) as Label).text, "not yet discussed", "the fee line waits")
	assert_false(_enabled(_find("Choice_talk_fee", main.question_sheet)), "the fee waits for a rank: settled first, the rank could never be stamped")
	_press("FormRank_%s" % main.sim.conversation_view(Simulation.intake_key(quest_id))["form"]["claimed_rank"], dialog)
	_press("Choice_talk_fee", main.question_sheet)
	var offer := int(main.sim.conversation_view(Simulation.intake_key(quest_id))["form"]["offer"])
	assert_eq((dialog.find_child("Fee", true, false) as Label).text, "they offer %d copper" % offer)
	assert_string_contains(main.question_sheet.line_texts()[-1], str(offer), "the client names the figure")
	# Step away: Esc puts the dealing aside.
	_esc()
	assert_false(dialog.visible)
	assert_eq(_where(), "desk")
	_press("Client_%s" % quest_id)
	assert_eq(_find("SeeClient_%s" % quest_id, main.option_tags).text, "Carry on", "the desk remembers the conversation")
	_press("SeeClient_%s" % quest_id, main.option_tags)
	assert_eq(main.question_sheet.line_texts().size(), 7, "it picks up where it left off, the rank and what they said to it included")


func test_a_number_key_says_a_line_at_the_desk() -> void:
	var quest_id := str(main.sim.view()["desk"][0]["id"])
	_tag("Client_%s" % quest_id, "SeeClient_%s" % quest_id)
	_press("FormRank_%s" % main.sim.conversation_view(Simulation.intake_key(quest_id))["form"]["claimed_rank"], main.interview_dialog)
	var index := _key_place("Choice_talk_fee")
	assert_between(index, 0, 8, "talking about the fee is in reach of a number key")
	get_viewport().push_input(_key((KEY_1 + index) as Key))
	assert_true(main.sim.conversation_view(Simulation.intake_key(quest_id))["form"]["fee_open"], "key %d talked about the fee" % (index + 1))
	_esc()
	assert_false(main.interview_dialog.visible, "Esc puts the dealing aside")


func test_a_client_who_walks_out_leaves_only_close() -> void:
	var sim := H.single_quest_sim({}, [H.adventurer("a1", "Cleric", "D")],
		{"interview.patience_min": 1, "interview.patience_max": 1})
	main.use_simulation(sim)
	_tag("Client_q1", "SeeClient_q1")
	assert_eq(_where(), "talk", "face to face with the client")
	# With moves shown, the last words stay a moment before the screen turns (CTR-9).
	main.skip_moves = false
	_press("Choice_ask_hands", main.question_sheet)
	assert_eq(main.talk_view.bubbles.texts()[-1], "A client walks out.")
	assert_false(_enabled(_find("PostForm", main.interview_dialog)), "nothing left to post")
	assert_null(_find("Choice_ask_tried", main.question_sheet), "nothing left to say")
	assert_false(main.question_sheet.is_open(), "the question sheet is put away")
	# No Close to press: the form goes with the client, and the screen turns
	# back to the hall by itself.
	assert_false(main.interview_dialog.visible, "the form is put away")
	await wait_seconds(Main.last_words_seconds("A client walks out.") + 0.6)
	assert_eq(_where(), "desk", "back on the hall")
	assert_null(main.hall.client_for("q1"), "gone from the counter")
	main.skip_moves = true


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
	_open_tracking_book()
	assert_true(main.tracking_book.visible, "the book opens from the drawer under the desk")
	assert_null(_find("Missing_%d" % party_id, main.tracking_book), "no box while the party is only away")
	_esc()
	assert_false(main.tracking_book.visible, "Esc puts the book down")
	for i: int in range(4):
		_press_end_day()
	_open_tracking_book()
	_press("Missing_%d" % party_id, main.tracking_book)
	assert_eq(main.sim.view()["tracking"][0]["status"], "Missing")
	_press("Dead_%d" % party_id, main.tracking_book)
	assert_eq(main.sim.view()["tracking"].size(), 0, "the party leaves the tracking book")
	assert_eq(main.sim.view()["hall"].size(), 0, "and its members leave the roster")


func test_a_party_marked_dead_that_walks_back_in_brings_a_notice() -> void:
	var sim := H.single_quest_sim({"distance_days": 1, "work_days": 2}, [H.adventurer("a1", "Cleric", "D")])
	main.use_simulation(sim)
	var party_id := H.post_and_dispatch(sim, ["a1"], 5)
	main.refresh()
	for i: int in range(5):
		_press_end_day()
	_open_tracking_book()
	_press("Missing_%d" % party_id, main.tracking_book)
	_press("Dead_%d" % party_id, main.tracking_book)
	_esc()
	assert_false(main.tracking_book.visible, "Esc puts the book down")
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
	# With moves shown, the client's last words stay a moment (CTR-9): the
	# form is stamped and put away while the clerk still faces them.
	main.skip_moves = false
	_press("PostForm", main.interview_dialog)
	assert_eq(main.effects.mouse_filter, Control.MOUSE_FILTER_STOP, "clicks are held from the moment of stamping")
	assert_true(_find("Choice_ask_hands", main.question_sheet) == null or _find("Choice_ask_hands", main.question_sheet).disabled,
		"and the conversation's choices too")
	await wait_process_frames(6)
	var posted := main.effects.find_child("StampMark", true, false) as Control
	assert_not_null(posted, "the form is stamped")
	if posted != null:
		assert_true(main.interview_dialog.form_panel.get_global_rect().has_point(posted.get_global_rect().get_center()),
			"the mark lands on the posting form")
	assert_eq(main.sim.view()["desk_slips"].size(), 1, "the post itself has happened: the slip is in the tray")
	assert_true(main.interview_dialog.is_visible_in_tree(), "the form stays on the desk while the stamp shows")
	await wait_seconds(0.4)
	assert_null(main.effects.find_child("StampMark", true, false), "the mark lifts")
	assert_false(main.interview_dialog.visible, "then it is put away")
	main.skip_moves = true

	main._on_dispatch_requested(slip_id)
	main.call_over(_willing())
	assert_eq(_where(), "talk", "face to face with whoever was called over")
	_press("Offer", main.dispatch_form)
	main.skip_moves = false
	_press("Stamp", main.dispatch_form)
	await wait_process_frames(6)
	assert_not_null(main.effects.find_child("StampMark", true, false), "the form is stamped")
	var mark := main.effects.find_child("StampMark", true, false) as Control
	assert_true(main.dispatch_form.panel.get_global_rect().has_point(mark.get_global_rect().get_center()),
		"the mark lands on the form")
	assert_true(main.dispatch_form.is_visible_in_tree(), "and stays on the desk while the stamp shows")
	assert_eq(main.effects.mouse_filter, Control.MOUSE_FILTER_STOP, "clicks are held while it shows")
	await wait_seconds(0.4)
	assert_false(main.dispatch_form.visible, "then it is done with")
	assert_eq(main.effects.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	main.skip_moves = true


func test_buttons_that_stamp_switch_off_when_the_slots_run_out() -> void:
	main.sim.calendar.slots_left = 0
	main.sim.changed()  # changed directly, not by an action: tell the view cache
	main.refresh()
	for client: Dictionary in main.sim.view()["desk"]:
		_press("Client_%s" % client["id"], main.desk_view)
		assert_false(_find("Reject_%s" % client["id"], main.option_tags).disabled, "turning away is free")
		main.option_tags.close()
		assert_true(_fill_form(str(client["id"])), "talking is free")
		var post: Variant = _find("PostForm", main.interview_dialog)
		assert_eq(main.press_stamp("seal", post), "dry", "the seal on a ready form leaves only a faint ring")
		assert_true(main.stamp_rack.is_dry(), "the ink pad is dry")
		assert_false(main.sim.view()["desk_slips"].any(func(s: Dictionary) -> bool: return s["id"] == client["id"]), "nothing posted")
		# Step away: Esc puts the dealing aside.
		_esc()
		assert_false(main.interview_dialog.visible, "the form is put aside")
		assert_eq(_where(), "desk")
	await _enter_infirmary()
	main.open_infirmary_paper()
	var assess := _find("Assess", main.infirmary_paper) as StampBox
	_turn_to(assess)
	assert_eq(main.press_stamp("seal", assess), "dry", "Assess")
	_esc()
	assert_false(main.infirmary_paper.visible, "Esc puts her order book down")
	main.view_manager.go("desk")
	_press("File_a01", main.desk_view)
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
	# With a plot running (The Drive), the second press turns to the plot page.
	main._input(key)
	assert_true(main.debug_overlay.visible)
	text = (main.debug_overlay.find_child("DebugText", true, false) as Label).text
	assert_string_contains(text, "DEBUG: the plot page")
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
	assert_true(dialog.is_visible_in_tree(), "the sign-up form lies on the desk")
	assert_false(_enabled(_find("SignForm", dialog)), "Sign waits for a class and a rank")
	assert_eq(_where(), "talk", "face to face with her")
	_press("Choice_ask_experience", main.question_sheet)
	_press("FormClass_Fighter", dialog)
	_press("FormRank_F", dialog)
	var slots := int(main.sim.view()["slots_left"])
	_press("SignForm", dialog)
	assert_false(dialog.visible, "the form is put away once signed")
	assert_eq(_where(), "desk", "and the screen is back on the hall")
	assert_eq(int(main.sim.view()["slots_left"]), slots - 1, "signing used a time slot")
	assert_null(main.hall.applicant_for("tamsin_ferrow"), "no longer waiting at the counter")
	assert_not_null(main.hall.person_for("tamsin_ferrow"), "she is in the hall")
	_tag("File_tamsin_ferrow", "OpenFile_tamsin_ferrow")
	assert_true(main.file_dialog.is_visible_in_tree(), "her file opens")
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
	DeskVisits.open_request(main.sim, bryn)
	main.sim.request_quests["a01"] = quest_id
	main.sim.changed()  # changed directly, not by an action: tell the view cache
	main.refresh()
	_tag("File_a01", "AnswerRequest_a01")
	assert_true(main.question_sheet.is_open(), "they ask at the counter")
	assert_eq(main.question_sheet.key, Simulation.request_key("a01"))
	_press("Choice_grant", main.question_sheet)
	assert_false(main.question_sheet.is_open(), "the talk is over")
	assert_true(main.dispatch_form.is_visible_in_tree(), "the dispatch form lies on the desk")
	assert_eq(_where(), "talk", "beside them, face to face")
	assert_eq(main.called_over(), ["a01"] as Array[String], "with them already called over")
	_press("Offer", main.dispatch_form)
	assert_eq(main.dispatch_form.mark_of("a01"), "yes", "they asked for it, so they agree unasked (DSP-4)")


func test_a_curt_no_sends_them_back_to_their_seat() -> void:
	DeskVisits.open_request(main.sim, main.sim.find_adventurer("a02"))
	main.sim.changed()  # changed directly, not by an action: tell the view cache
	main.refresh()
	_tag("File_a02", "AnswerRequest_a02")
	_press("Choice_refuse_curt", main.question_sheet)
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
	assert_true(file.find_child("FileRank", true, false) is StampBox, "the rank is a box for a rank stamp, not a list to pick from")
	assert_string_contains(str(file.find_child("FileRank", true, false).caption), "Rank: F")
	_press("FileRank_E", file)
	assert_eq(main.sim.data.rank_letter(main.sim.find_adventurer("tamsin_ferrow").rank_on_file), "E")
	assert_true(file.is_visible_in_tree(), "the file stays open")
	assert_string_contains(str(file.find_child("FileRank", true, false).caption), "Rank: E")
	assert_eq(main.layout.stamps_on("file:tamsin_ferrow").map(func(m: Dictionary) -> String: return str(m["stamp"])),
		["E"], "the E stays on her file")
	_tag("File_tamsin_ferrow", "Talk_tamsin_ferrow")
	assert_not_null(_find("Choice_see_to_kit", main.question_sheet), "the sword can be raised in a chat")


func test_someone_wanting_a_word_is_heard_out_at_the_counter() -> void:
	H.sign(main.sim, "tamsin_ferrow", "Fighter", "F")
	var tamsin := main.sim.find_adventurer("tamsin_ferrow")
	main.sim._fire_beat(tamsin, Story.beat_of(tamsin.sheet, "first_blood"))
	main.sim.changed()  # changed directly, not by an action: tell the view cache
	main.refresh()
	_tag("File_tamsin_ferrow", "HearStory_tamsin_ferrow")
	assert_true(main.question_sheet.is_open(), "she steps up to the counter")
	assert_eq(_where(), "talk", "and the clerk faces her")
	assert_eq(main.question_sheet.key, Simulation.story_key("tamsin_ferrow"))
	_press("Choice_choice_1", main.question_sheet)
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
	for turn: int in range(20):
		if not main.notice_dialog.visible:
			break
		for label: Node in main.notice_dialog.find_children("*", "Label", true, false):
			shown.append((label as Label).text)
		_esc()
	assert_false(main.notice_dialog.visible, "every notice can be put down")
	assert_has(shown, "Left the guild")
	assert_false(shown.any(func(t: String) -> bool: return t.contains("Tamsin Ferrow Tamsin")), "her name once")
	assert_null(main.hall.person_for("tamsin_ferrow"), "she has gone from the hall")


## Someone out in Thornwick for the day is not in the hall, and the roster
## says where they are, so the clerk is never left looking for them
## (town-build-brief 9.1).
func test_someone_out_in_thornwick_is_not_in_the_hall_and_the_roster_says_so() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D"), H.adventurer("a2", "Cleric", "D")], {"town.downtime": true})
	H.post(sim, "q1", "D", 2)
	main.use_simulation(sim)
	sim.find_adventurer("a1").room_today = Downtime.OUT
	sim.changed()
	main.refresh()
	assert_null(main.hall.person_for("a1"), "they are not in the hall")
	assert_not_null(main.hall.person_for("a2"), "the other is")
	main._on_dispatch_requested("q1")
	await wait_process_frames(2)
	var out_line := _find("About_a1", main.roster) as Label
	assert_not_null(out_line, "their line on the roster")
	if out_line != null:
		assert_string_contains(out_line.text, "out in town")
	assert_false((_find("About_a2", main.roster) as Label).text.contains("out in town"), "the other is in the hall")


## The screen checks its content once a process for each digest. Two loads
## of the same files share a digest; any change to what they hold does not.
func test_a_digest_tells_one_content_from_another() -> void:
	var plain := H.content_data().digest()
	assert_eq(H.content_data().digest(), plain, "the same files and tuning, the same digest")
	assert_ne(H.content_data({"examiner.months_between": 1}).digest(), plain, "a tuning value changed")
	var quest := H.content_data()
	(quest.quests[0] as Dictionary)["name"] = "Somewhere Else"
	assert_ne(quest.digest(), plain, "a quest changed where it lies")
	var graph := H.content_data()
	(graph.dialogs.values()[0] as DialogScript).start = "elsewhere"
	assert_ne(graph.digest(), plain, "a conversation's graph changed")
	var read := H.content_data()
	read.tuning.get_float("memory.faded_below")
	assert_eq(read.digest(), plain, "reading a tuning value changes nothing")


## Content already checked is not checked again, but what was wrong with it
## is still said each time a screen opens on it.
func test_a_screen_on_broken_content_says_so_every_time_it_opens() -> void:
	var tag := ""
	for open: int in 2:
		var data := H.content_data()
		tag = data.tags[0]
		data.rumour_lines[tag] = []
		var broken := MainScene.instantiate() as Main
		broken.start_seed = 11
		broken.start_data = data
		broken.use_settings = false
		broken.skip_moves = true
		add_child_autofree(broken)
	assert_push_error("classes.json has no rumours for %s" % tag)
	assert_push_error("classes.json has no rumours for %s" % tag)
