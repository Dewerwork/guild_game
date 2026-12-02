extends SceneTree
## Saves screenshots of the desk after a few days of random play, for checking
## how the screen looks without clicking through it by hand. It never reads or
## writes the player's settings file.
## It needs a real display (not --headless). On Linux without one, use xvfb-run:
##   xvfb-run -s "-screen 0 1280x720x24" godot -s tools/screenshot.gd --path . -- --seed=42 --days=3 --out=shots
## Flags: --days=N random days to play first (default 3); --out=DIR (default user://shots);
##        --wait=SECONDS to let people walk to their places first (default 4);
##        --dialogs also saves the tracking book, the day book, the stock
##        ledger, a person with their tags open, an interview at the desk, a sign-up at the desk
##        and the new recruit's file (if anyone is waiting to sign up: use
##        --days=0 to catch Tamsin on day 1), the dispatch form, a debrief,
##        an adventurer file, a recruit's file with their kit, someone asking
##        for work, a refused dispatch, and Tamsin's story (with --days=0), the
##        armoury, the infirmary with a bed taken and her report, a file with
##        its health and report, the dispatch form asking to sign someone fit,
##        and, when the day allows, a bill of sale and a search order. Then
##        the exams: The Mark at the sign-up desk (with --days=0), a file with
##        its exam controls, an exam run by Hugh Tallis mid-way and finished,
##        the file after, the examiner's visit announced, a file with
##        Nominate, the seat list, the tracking book with someone at the
##        quarry, the examiner's report, and F3 with the exams. Before the
##        exams, the attribute tests: the Send to chit with its tests, and a
##        Lift in the yard part way and read; training: the chit with a
##        focus and a partner, and the yard with its log board; and drills:
##        the chit with a drill, and the Wrong Map in the yard with a twist;
##        and the Magic Room: the chit with a reading, the Circle part way and
##        read, a thing laid in the circle with its appraisal order, Hester's
##        chalk ledger, and the hallway with a glow under the door; and the
##        staff: Sister Thole's hand, played on walking into the Infirmary,
##        her answer, and a retired adventurer taken on as her orderly; and
##        your room: with a rug and a lamp put down, the strongbox open, and
##        the bed asking whether to turn in.

const MainScene := preload("res://ui/main.tscn")
const StoreView := preload("res://ui/views/store_view.gd")
const RandomPlayer := preload("res://tools/random_player.gd")
const Main := preload("res://ui/main.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game_seed := 42
	var day_count := 3
	var out_dir := "user://shots"
	var dialogs := false
	var wait_seconds := 4.0
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--seed="):
			game_seed = int(arg.trim_prefix("--seed="))
		elif arg.begins_with("--days="):
			day_count = int(arg.trim_prefix("--days="))
		elif arg.begins_with("--out="):
			out_dir = arg.trim_prefix("--out=")
		elif arg == "--dialogs":
			dialogs = true
		elif arg.begins_with("--wait="):
			wait_seconds = float(arg.trim_prefix("--wait="))
	DirAccess.make_dir_recursive_absolute(out_dir)

	var main: Main = MainScene.instantiate()
	main.start_seed = game_seed
	main.stamp_seconds = 0.0
	main.use_settings = false
	main.skip_moves = true
	root.add_child(main)
	# This tool changes the game directly to set up each picture, so it never
	# keeps a view: each refresh builds it afresh.
	main.sim.cache_views = false
	var player := RandomPlayer.new(game_seed)
	for i: int in range(day_count):
		player.play_day(main.sim)
	# Leave something to look at: a slip rated in the tray, and the hall talking.
	main.refresh()
	# Let people finish walking to their places.
	await create_timer(wait_seconds).timeout
	await _settle()
	_save(out_dir.path_join("desk.png"))

	if dialogs:
		await _desk_screens(main, out_dir)
		var view: Dictionary = main.sim.view()
		var desk: Array = view["desk"]
		if not desk.is_empty():
			# A client mid-haggle, after a question.
			var client_id := str(desk[desk.size() - 1]["id"])
			var key := Simulation.intake_key(client_id)
			main._on_see_client(client_id)
			for choice_id: String in ["ask_tried", "talk_fee", "haggle_small"]:
				main._on_choose(key, choice_id)
			await _settle()
			_save(out_dir.path_join("interview.png"))
			main.lift_papers(true)
			await _settle()
			_save(out_dir.path_join("interview_lifted.png"))
			main.lift_papers(false)
			main.interview_dialog.close_dialog()
			view = main.sim.view()
		var applicants: Array = view["applicants"]
		if not applicants.is_empty():
			# An applicant heard out, a question asked, filed and rated, not yet signed.
			var adventurer_id := str(applicants[0]["id"])
			var key := Simulation.sign_up_key(adventurer_id)
			main._on_see_applicant(adventurer_id)
			main._on_choose(key, "ask_experience")
			var form: Dictionary = main.sim.conversation_view(key)["form"]
			main._on_sign_up_class(adventurer_id, str(form["claimed_class"]))
			main._on_sign_up_rating(adventurer_id, str(form["claimed_rank"]))
			await _settle()
			_save(out_dir.path_join("sign_up.png"))
			# The Mark, sat at the desk and run by the clerk, then back to the form.
			main._on_mark(adventurer_id)
			await _settle()
			_save(out_dir.path_join("mark.png"))
			_play_exam(main)
			await _settle()
			_save(out_dir.path_join("mark_result.png"))
			main._close_exam()
			await _settle()
			_save(out_dir.path_join("sign_up_marked.png"))
			main._on_sign(adventurer_id)
			await create_timer(1.5).timeout
			main._on_open_file(adventurer_id)
			await _settle()
			_save(out_dir.path_join("signed_file.png"))
			main.file_dialog.close_file()
			view = main.sim.view()
		if view["board"].is_empty() and not view["desk"].is_empty():
			_post(main.sim, str(view["desk"][0]["id"]))
			main.refresh()
			view = main.sim.view()
		if not view["board"].is_empty():
			# Two called over to the counter and offered the job: their answers
			# in bubbles, and a tick or a cross by each name.
			main._on_dispatch_requested(str(view["board"][0]["id"]))
			for row: Dictionary in view["hall"]:
				if row["available"] and main.called_over().size() < 2:
					main.call_over(str(row["id"]))
			await _settle()
			_save(out_dir.path_join("dispatch_called.png"))
			main._on_offer(str(view["board"][0]["id"]), main.called_over(), [])
			await _settle()
			_save(out_dir.path_join("dispatch.png"))
			main.dispatch_form.close()
		# A recruit's file, with kit, and their kit raised in a chat.
		var recruits: Array = view["hall"].filter(func(a: Dictionary) -> bool: return not (a["kit"] as Array).is_empty())
		if not recruits.is_empty():
			var recruit_id := str(recruits[0]["id"])
			main.refresh()
			main._on_talk(recruit_id)
			main._on_open_file(recruit_id)
			main._on_choose(Simulation.chat_key(recruit_id), "see_to_kit")
			await _settle()
			_save(out_dir.path_join("kit_file.png"))
			main.file_dialog.close_file()
			main.leave_counter()
			view = main.sim.view()
		if not view["hall"].is_empty():
			var adventurer_id := str(view["hall"][0]["id"])
			main._on_talk(adventurer_id)
			main._on_choose(Simulation.chat_key(adventurer_id), "yourself")
			main._on_choose(Simulation.chat_key(adventurer_id), "keeping")
			await _settle()
			_save(out_dir.path_join("counter_talk.png"))
			main.notepad.show_page(2)
			await _settle()
			_save(out_dir.path_join("notepad_transcript.png"))
			main.notepad.show_page(1)
			main._on_open_file(adventurer_id)
			await _settle()
			_save(out_dir.path_join("file.png"))
			main.file_dialog.close_file()
			main.leave_counter()
		view = main.sim.view()
		var free: Array = view["hall"].filter(func(a: Dictionary) -> bool: return a["available"])
		if not free.is_empty():
			# Someone asking for work, naming a quest if there is one on the board.
			var asker := main.sim.find_adventurer(str(free[0]["id"]))
			main.sim._open_request(asker)
			if not view["board"].is_empty():
				main.sim.request_quests[asker.id] = str(view["board"][0]["id"])
			main.refresh()
			await _settle()
			_save(out_dir.path_join("request_desk.png"))
			main._on_answer_request(asker.id)
			await _settle()
			_save(out_dir.path_join("request.png"))
			main._put_aside()
			if not view["board"].is_empty():
				# The same person, too low in spirits to go.
				main.sim.tuning = main.sim.tuning.with_overrides({"refusal.morale_at": 100})
				main.sim.request_quests.erase(asker.id)
				main._open_dispatch(str(view["board"][0]["id"]), [asker.id])
				main._on_offer(str(view["board"][0]["id"]), [asker.id], [])
				await _settle()
				_save(out_dir.path_join("refused.png"))
				main.dispatch_form.close()
		# A story beat: Tamsin wanting a word, and a letter from home as a notice.
		var tamsin := main.sim.find_adventurer("tamsin_ferrow")
		if tamsin != null and tamsin.on_roster and tamsin.is_in_town():
			main.sim._fire_beat(tamsin, Story.beat_of(tamsin.sheet, "first_blood"))
			main.refresh()
			main._on_answer_request("tamsin_ferrow")
			await _settle()
			_save(out_dir.path_join("story.png"))
			main._put_aside()
			main.sim._fire_beat(tamsin, Story.beat_of(tamsin.sheet, "the_letter"))
			main._report({"ok": true})
			await _settle()
			_save(out_dir.path_join("story_notice.png"))
			while main.notice_dialog.visible:
				main.notice_dialog.close()
		var waiting: Array = main.sim.view()["waiting_debrief"]
		if not waiting.is_empty():
			var party_id := int(waiting[0]["id"])
			# The blank sheet, waiting for the guild seal.
			main.open_blank_debrief(party_id)
			await _settle()
			_save(out_dir.path_join("debrief_blank.png"))
			var result: Dictionary = main.sim.debrief(party_id)
			main.refresh()
			if result.has("conversation"):
				# A little back and forth: the true rank, any hazard, then the haul.
				main.debrief_dialog.open_debrief(result["conversation"], main.sim.view())
				var key := Simulation.debrief_key(party_id)
				main._begin_counter("party", str(party_id), key, "Debrief", waiting[0]["member_ids"])
				for choice_id: String in ["about_job", "ask_rank", "ask_hazards", "back_job", "about_loot", "ask_loot",
						"talk_price", "arg_halfway"]:
					main._on_choose(key, choice_id)
			else:
				main.debrief_dialog.open_report(result["report"], main._members_in_hall(waiting[0]["member_ids"]))
			await _settle()
			_save(out_dir.path_join("debrief.png"))
			main._put_aside()
			main.debrief_dialog.close()
		await _new_screens(main, out_dir)
	quit()


## The books on the desk, someone with their option tags open, the shelf of
## files and its drawer, the quest board, the seal in hand, and talk
## overheard at a table.
func _desk_screens(main: Main, out_dir: String) -> void:
	main._on_tracking_book()
	await _settle()
	_save(out_dir.path_join("tracking_book.png"))
	main.tracking_book.close()
	main.day_book.open_book(main.sim.view())
	await _settle()
	_save(out_dir.path_join("day_book.png"))
	main.day_book.close()
	# Someone drawn in the hall: since R3 others may be in a room.
	var hall: Array = (main.sim.view()["hall"] as Array).filter(func(row: Dictionary) -> bool:
		return main.hall.person_for(str(row["id"])) != null)
	if not hall.is_empty():
		var id := str(hall[0]["id"])
		main._on_person_clicked("adventurer", id, main.hall.person_for(id).get_global_rect().get_center())
		await _settle()
		_save(out_dir.path_join("tags.png"))
		main.option_tags.close()
	# The shelf of files under the desk.
	await main.go_to_shelf()
	await _settle()
	_save(out_dir.path_join("shelf.png"))
	# The drawer pulled out, with the Missing and Deceased stamps.
	main.shelf_view.open_drawer(true)
	await _settle()
	_save(out_dir.path_join("drawer.png"))
	main.view_manager.back()
	await _settle()
	# The quest board close up, with whatever is pinned there.
	if not main.sim.view()["board"].is_empty():
		await main.go_to_board()
		await _settle()
		_save(out_dir.path_join("board.png"))
		main.view_manager.back()
		await _settle()
	# The stores (L6): something bought lies on the desk; the crate takes it
	# up; the hallway; the Armoury with it put away and a shelf labelled; the
	# Cellar.
	var sim: Simulation = main.sim
	for item_id: String in ["silvered_blade", "healing_draught", "wolf_pelts", "bear_hide"]:
		sim._store(item_id, "worn" if item_id == "bear_hide" else "sound")
	main.refresh()
	await _settle()
	_save(out_dir.path_join("desk_things.png"))
	main.take_crate()
	await main.go_to_hallway(true)
	await _settle()
	_save(out_dir.path_join("hallway.png"))
	await main.enter_room("armoury")
	await _settle()
	var armoury: StoreView = main.stores["armoury"]
	main._on_store_slot_clicked("armoury:rack", 0, "armoury")
	main._on_store_slot_clicked("armoury:shelf_1", 3, "armoury")
	main.layout.set_label("armoury:shelf_1", "Draughts")
	main.refresh()
	await _settle()
	_save(out_dir.path_join("armoury.png"))
	main.view_manager.back()
	await _settle()
	await main.enter_room("cellar")
	main.put_rest_on_table("cellar")
	await _settle()
	_save(out_dir.path_join("cellar.png"))
	main.view_manager.back()
	await _settle()
	# The yard and the Magic Room (R3), looked in on, with who is there.
	for room: String in ["training_yard", "magic_room", "testing_room"]:
		await main.enter_room(room)
		await _settle()
		_save(out_dir.path_join("%s.png" % room))
		main.view_manager.back()
		await _settle()
	main.view_manager.back()
	await _settle()
	# The guild seal picked up from the rack, held over the desk.
	main.stamp_hand.pick_up("seal")
	main.stamp_hand.get_node("HeldStamp").position = Vector2(620, 420)
	await _settle()
	_save(out_dir.path_join("held_seal.png"))
	main.stamp_hand.put_back()
	# Talk overheard at a table, in bubbles over the two speakers.
	var overheard: Array = main.sim.view().get("overheard", [])
	if not overheard.is_empty():
		main._on_overhear(int(overheard[0]["day"]), int(overheard[0]["index"]))
		await _settle()
		_save(out_dir.path_join("overheard.png"))
		main.bubbles.clear()


## The stock ledger, the infirmary, and whichever of a tradesperson, a request at
## the counter, and a search order the day offers.
func _new_screens(main: Main, out_dir: String) -> void:
	main._on_armoury()
	await _settle()
	_save(out_dir.path_join("stock_ledger.png"))
	main.armoury_dialog.close()
	await _infirmary_screens(main, out_dir)
	await _training_screens(main, out_dir)
	await _drill_screens(main, out_dir)
	await _magic_screens(main, out_dir)
	await _staff_screens(main, out_dir)
	await _own_room_screens(main, out_dir)
	await _test_screens(main, out_dir)
	await _exam_screens(main, out_dir)
	var view: Dictionary = main.sim.view()
	if not (view["traders"] as Array).is_empty():
		main._on_trade(str(view["traders"][0]["id"]))
		var ticks := main.trade_dialog.find_children("Buy_*", "CheckBox", true, false)
		if not ticks.is_empty():
			(ticks[0] as CheckBox).button_pressed = true
			var key := Simulation.trade_key(str(view["traders"][0]["id"]))
			main._on_choose(key, "talk_price")
			main._on_choose(key, "arg_halfway")
		await _settle()
		_save(out_dir.path_join("trade.png"))
		main.trade_dialog.close()
	if not (view["tracking"] as Array).is_empty():
		main._on_search_order(int(view["tracking"][0]["id"]))
		for row: Dictionary in main.sim.view()["hall"]:
			if not row["waiting_debrief"] and main.called_over().size() < 2:
				main.call_over(str(row["id"]))
		await _settle()
		_save(out_dir.path_join("search.png"))
		main.search_order.close()


## The infirmary with someone in a bed and someone kept back, her report on
## them, their file, and the dispatch form asking to sign them fit.
func _infirmary_screens(main: Main, out_dir: String) -> void:
	var sim := main.sim
	sim.tuning = sim.tuning.with_overrides({"requests.follow_base": 100})
	var hall: Array = sim.view()["hall"]
	if hall.size() < 2:
		return
	var abed := sim.find_adventurer(str(hall[0]["id"]))
	var ribs := abed.add_condition(sim.data.condition_def("cracked_ribs"), "torso", sim.calendar.day, "quest:99")
	sim.knowledge.file_condition(ribs)
	sim.treat(abed.id, int(ribs["uid"]), "care")
	var kept := sim.find_adventurer(str(hall[1]["id"]))
	var arm := kept.add_condition(sim.data.condition_def("dislocated_shoulder"), "arm", sim.calendar.day, "own")
	arm["aware"] = true
	arm["hidden"] = true
	var result := sim.assess(kept.id)
	main.refresh()
	# The Infirmary as a room: her beds and her table; then her order book.
	await main._on_infirmary()
	await _settle()
	_save(out_dir.path_join("infirmary_room.png"))
	main.open_infirmary_paper("", result.get("report", {}))
	await _settle()
	_save(out_dir.path_join("infirmary.png"))
	main.infirmary_paper.close()
	main.view_manager.go("desk")
	await _settle()
	main._on_open_file(kept.id)
	await _settle()
	_save(out_dir.path_join("file_health.png"))
	main.file_dialog.close_file()
	var board: Array = sim.view()["board"]
	if board.is_empty() and not (sim.view()["desk"] as Array).is_empty():
		_post(sim, str(sim.view()["desk"][0]["id"]))
		board = sim.view()["board"]
	if not board.is_empty():
		main._open_dispatch(str(board[0]["id"]), [kept.id])
		await _settle()
		_save(out_dir.path_join("dispatch_sign_fit.png"))
		main.dispatch_form.close()


## An exam ordered from a file and run by Hugh Tallis, mid-way and done; then
## the visiting examiner: the visit announced, a nomination, the seat list,
## a candidate at the quarry, her report, and F3.
func _exam_screens(main: Main, out_dir: String) -> void:
	var sim := main.sim
	sim.calendar.slots_left = maxi(sim.calendar.slots_left, 3)
	var free: Array = sim.view()["hall"].filter(func(a: Dictionary) -> bool: return a["available"])
	if free.is_empty():
		return
	var candidate_id := str(free[0]["id"])
	main.refresh()
	main._on_open_file(candidate_id)
	await _settle()
	_save(out_dir.path_join("file_exams.png"))
	main._on_order_exam(candidate_id, "E")
	_play_exam(main, 3)
	await _settle()
	_save(out_dir.path_join("exam.png"))
	_play_exam(main)
	await _settle()
	_save(out_dir.path_join("exam_result.png"))
	main._close_exam()
	await _settle()
	_save(out_dir.path_join("file_exam_done.png"))
	main.file_dialog.close_file()

	# A visit due this month, announced at once.
	sim.tuning = sim.tuning.with_overrides({"examiner.months_between": 1})
	sim._examiner_morning()
	main._report({"ok": true})
	await _settle()
	_save(out_dir.path_join("examiner_notice.png"))
	while main.notice_dialog.visible:
		main.notice_dialog.close()
	main.refresh()
	await _settle()
	_save(out_dir.path_join("desk_examiner.png"))
	var nominee: Array = sim.view()["hall"].filter(func(a: Dictionary) -> bool:
		return a["available"] and a["id"] != candidate_id)
	if nominee.is_empty():
		return
	var nominee_id := str(nominee[0]["id"])
	main._on_open_file(nominee_id)
	await _settle()
	_save(out_dir.path_join("file_nominate.png"))
	main.file_dialog.close_file()
	sim.nominate(nominee_id, "C")
	var visit: Dictionary = sim._current_visit()
	sim._fill_seats(visit)
	main._report({"ok": true})
	await _settle()
	_save(out_dir.path_join("seat_list.png"))
	while main.notice_dialog.visible:
		main.notice_dialog.close()
	# Their seat brought forward to today, so they leave for the quarry now.
	for day: Variant in visit["seats"]:
		for row: Dictionary in visit["seats"][day]:
			if row["id"] == nominee_id:
				visit["seats"][sim.calendar.day] = [row]
	sim._sit_today(visit)
	main.refresh()
	main._on_tracking_book()
	await _settle()
	_save(out_dir.path_join("quarry.png"))
	main.tracking_book.close()
	main.toggle_debug()
	await _settle()
	# The exams are near the end of F3's text.
	var scroll := main.debug_overlay.find_children("*", "ScrollContainer", true, false)[0] as ScrollContainer
	scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
	await _settle()
	_save(out_dir.path_join("debug_exams.png"))
	main.toggle_debug()
	sim._settle_away_runs(true)
	main._report({"ok": true})
	await _settle()
	_save(out_dir.path_join("exam_report.png"))
	while main.notice_dialog.visible:
		main.notice_dialog.close()


## Attribute tests (R4): the Send to chit listing the tests that suit
## someone, a Lift in the yard part way with Jory's advice, and its reading.
func _test_screens(main: Main, out_dir: String) -> void:
	var sim := main.sim
	sim.calendar.slots_left = maxi(sim.calendar.slots_left, 3)
	var free: Array = sim.view()["hall"].filter(func(a: Dictionary) -> bool: return a["available"])
	if free.is_empty() or not bool(sim.tuning.value("tests.enabled")):
		return
	var id := str(free[free.size() - 1]["id"])
	main.refresh()
	main.open_send_chit(id)
	main.send_chit.choose_test("lift")
	await _settle()
	_save(out_dir.path_join("send_chit_tests.png"))
	var result := sim.send_to_room(id, "yard", "test", "lift")
	main.send_chit.close()
	if not result["ok"]:
		return
	var run_id := int(result["run"]["id"])
	await main._open_exam(run_id, {})
	for i: int in range(3):
		if sim.find_run(run_id).is_open():
			main._on_exam_move(run_id, "push")
	await _settle()
	_save(out_dir.path_join("attribute_test.png"))
	for i: int in range(6):
		if sim.find_run(run_id).is_open() and sim.find_run(run_id).step < 7:
			main._on_exam_move(run_id, "push")
	if sim.find_run(run_id).is_open():
		main._on_exam_move(run_id, "call")
	await _settle()
	_save(out_dir.path_join("attribute_test_result.png"))
	main._close_exam()
	await _settle()


## Training (R5): the Send to chit with a focus and a sparring partner, and
## the yard with its trainees and Jory's yard log on the wall.
func _training_screens(main: Main, out_dir: String) -> void:
	var sim := main.sim
	sim.calendar.slots_left = maxi(sim.calendar.slots_left, 3)
	var free: Array = sim.view()["hall"].filter(func(a: Dictionary) -> bool: return a["available"])
	if free.is_empty() or not bool(sim.tuning.value("training.enabled")):
		return
	var id := str(free[0]["id"])
	var others: Array = sim.view()["hall"].filter(func(a: Dictionary) -> bool: return str(a["id"]) != id and not a["in_bed"])
	var partner := str(others[0]["id"]) if not others.is_empty() else ""
	main.refresh()
	main.open_send_chit(id)
	main.send_chit.choose_training("attribute:dexterity", partner)
	await _settle()
	_save(out_dir.path_join("send_chit_training.png"))
	main.send_chit.close()
	sim.send_to_room(id, "yard", "train", "attribute:dexterity" if partner.is_empty() else "attribute:dexterity|%s" % partner)
	main.refresh()
	await main.go_to_hallway(true)
	await main.enter_room("training_yard")
	await _settle()
	_save(out_dir.path_join("yard_training.png"))
	await main.view_manager.go("desk", "cut")
	await _settle()


## Drills (R6): the chit with a drill chosen, and the Wrong Map in the yard
## part way, with a twist.
func _drill_screens(main: Main, out_dir: String) -> void:
	var sim := main.sim
	sim.calendar.slots_left = maxi(sim.calendar.slots_left, 3)
	var free: Array = sim.view()["hall"].filter(func(a: Dictionary) -> bool: return a["available"])
	if free.size() < 2 or not bool(sim.tuning.value("drills.enabled")):
		return
	var ids: Array = free.slice(0, mini(3, free.size())).map(func(a: Dictionary) -> String: return str(a["id"]))
	main.refresh()
	main.open_send_chit(ids[0])
	main.send_chit.choose_drill("wrong_map", ids.slice(1))
	await _settle()
	_save(out_dir.path_join("send_chit_drill.png"))
	main.send_chit.close()
	var result := sim.order_drill("wrong_map", ids)
	if not result["ok"]:
		return
	var run_id := int(result["run"]["id"])
	await main._open_exam(run_id, {})
	main._on_exam_move(run_id, "hold")
	main._on_exam_move(run_id, "twist|lose_leader")
	main._on_exam_move(run_id, "hold")
	await _settle()
	_save(out_dir.path_join("drill.png"))
	while sim.find_run(run_id).is_open():
		main._on_exam_move(run_id, "hold")
	await _settle()
	_save(out_dir.path_join("drill_report.png"))
	main._close_exam()
	await _settle()


## The Magic Room (R7): the chit with a reading; the hallway with a glow
## under the door; the Circle part way and read; a thing laid in the circle
## with its appraisal order; and Hester's chalk ledger.
func _magic_screens(main: Main, out_dir: String) -> void:
	var sim := main.sim
	if not bool(sim.tuning.value("magic.enabled")):
		return
	sim.calendar.slots_left = maxi(sim.calendar.slots_left, 4)
	var free: Array = sim.view()["hall"].filter(func(a: Dictionary) -> bool: return a["available"])
	if free.is_empty():
		return
	var id := str(free[0]["id"])
	main.refresh()
	main.open_send_chit(id)
	main.send_chit.choose_reading("circle")
	await _quiet(main)
	var readings: Control = main.send_chit.find_child("Readings", true, false)
	var scroll: Node = readings
	while scroll != null and not scroll is ScrollContainer:
		scroll = scroll.get_parent()
	if scroll != null:
		(scroll as ScrollContainer).ensure_control_visible(readings)
	await _settle()
	_save(out_dir.path_join("send_chit_reading.png"))
	main.send_chit.close()
	var result := sim.send_to_room(id, "magic", "reading", "circle")
	if not result["ok"]:
		return
	var run_id := int(result["run"]["id"])
	main.refresh()
	await main.view_manager.go("hallway", "cut")
	await _quiet(main)
	_save(out_dir.path_join("hallway_glow.png"))
	await main._open_exam(run_id, {})
	main._on_exam_move(run_id, "hold")
	main._on_exam_move(run_id, "hold")
	await _quiet(main)
	_save(out_dir.path_join("reading.png"))
	while sim.find_run(run_id).is_open():
		main._on_exam_move(run_id, "hold")
	await _quiet(main)
	_save(out_dir.path_join("reading_report.png"))
	main._close_exam()
	await _settle()
	var uid := -1
	for row: Dictionary in sim.view()["armoury"]:
		if row["in_store"] and bool(row.get("magical", false)):
			uid = int(row["uid"])
	if uid < 0:
		sim._store("wight_ring")
		uid = int(sim.armoury.back()["uid"])
	main.refresh()
	main.pick_up_thing(uid)
	await main.enter_room("magic_room")
	main.lay_in_circle()
	await _quiet(main)
	_save(out_dir.path_join("appraisal.png"))
	main.appraisal_order.close()
	main.open_ward_ledger()
	await _quiet(main)
	_save(out_dir.path_join("ward_ledger.png"))
	main.ward_ledger.close()
	await main.view_manager.go("desk", "cut")
	await _settle()


## The staff (R8): Sister Thole's hand, played as a scene on walking into
## the Infirmary, with its choices on the notepad; her answer; and someone
## retired taken on as her orderly, at their post beside her.
func _staff_screens(main: Main, out_dir: String) -> void:
	var sim := main.sim
	var thole: Staff = sim.staff["margery_thole"]
	thole.scene = {}
	for beat_id: String in ["day_one", "low_spirits", "book_of_beds"]:
		if not thole.fired_beats.has(beat_id):
			thole.fired_beats.append(beat_id)
	thole.fired_beats.erase("her_hand")
	sim.room_looks["infirmary"] = maxi(3, int(sim.room_looks.get("infirmary", 0)))
	StaffStory.check(sim)
	main.refresh()
	await main.view_manager.go("desk", "cut")
	await main.enter_room("infirmary")
	await _quiet(main)
	_save(out_dir.path_join("staff_scene.png"))
	main._on_choose(Simulation.staff_key("margery_thole"), "scene_1")
	await _quiet(main)
	_save(out_dir.path_join("staff_answer.png"))
	main._on_choose(Simulation.staff_key("margery_thole"), "goodbye")
	var retiree: Adventurer = null
	for adventurer: Adventurer in sim.adventurers:
		if adventurer.on_roster and adventurer.alive and adventurer.is_in_town():
			retiree = adventurer
	if retiree == null:
		return
	retiree.retired = true
	retiree.on_roster = false
	sim.take_on_successor(retiree.id, "orderly")
	main.refresh()
	await main.view_manager.go("desk", "cut")
	await main.enter_room("infirmary")
	await _quiet(main)
	_save(out_dir.path_join("successor.png"))
	await main.view_manager.go("desk", "cut")
	await _settle()


## Your room (L7): a rug and a lamp put down on their spots, the strongbox
## open, and the bed asking whether to turn in.
func _own_room_screens(main: Main, out_dir: String) -> void:
	var sim := main.sim
	if not bool(sim.tuning.value("living.enabled")):
		return
	for id: String in ["wolf_rug", "brass_lamp", "painted_view"]:
		var uid := sim._new_uid()
		sim.furnishings.append({"uid": uid, "id": id, "room": "own_room"})
		main.layout.place_furnishing(uid, {"wolf_rug": "floor_mid", "brass_lamp": "sill", "painted_view": "wall"}[id])
	main.refresh()
	await main.view_manager.go("desk", "cut")
	await main.enter_room("stairs")
	await _quiet(main)
	_save(out_dir.path_join("own_room.png"))
	main.open_strongbox()
	await _quiet(main)
	_save(out_dir.path_join("strongbox.png"))
	main.strongbox_paper.close()
	main.own_room_view.ask_turn_in()
	await _quiet(main)
	_save(out_dir.path_join("turn_in.png"))
	await main.view_manager.go("desk", "cut")
	await _settle()


## Plays the open exam on, a move at a time, up to `moves` moves or its end.
func _play_exam(main: Main, moves: int = 40) -> void:
	var run_id := int(main._exam.get("run_id", 0))
	for i: int in range(moves):
		var run := main.sim.find_run(run_id)
		if run == null or not run.is_open():
			return
		main._on_exam_move(run_id, "hold")


## Sees a client and posts their quest the short way: rated at their own
## estimate, a party of one, their first offer taken.
func _post(sim: Simulation, quest_id: String) -> void:
	var key := Simulation.intake_key(quest_id)
	sim.see_client(quest_id)
	sim.set_form(quest_id, "rating", str(sim.conversation_view(key)["form"]["claimed_rank"]))
	sim.set_form(quest_id, "party_size", 1)
	sim.choose(key, "talk_fee")
	sim.choose(key, "accept_fee")
	sim.post_quest(quest_id)
	sim.pin_quest(quest_id)


## Waits for the screen to settle with any notice put away.
func _quiet(main: Main) -> void:
	while main.notice_dialog.visible:
		main.notice_dialog.close()
	await _settle()


func _settle() -> void:
	for i: int in range(8):
		await process_frame
	await RenderingServer.frame_post_draw


func _save(path: String) -> void:
	var image := root.get_texture().get_image()
	image.save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))
