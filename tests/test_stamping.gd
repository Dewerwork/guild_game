extends GutTest
## Stamping by hand (L3; STP-1 to STP-10): stamps are picked up from the rack
## (or the drawer) and pressed on paper, by the real held stamp and its hit
## test. Each paper's stamps do what its buttons did; a wrong stamp, or a
## press off any paper, does nothing; on a paper with two seal boxes each
## box does its own action; marks stay where pressed and are there again
## when the paper is opened; a dry pad leaves only a faint ring; Enter is
## the fast path; and Deceased is only reached through the drawer.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")
const StampBox := preload("res://ui/desk/stamp_box.gd")
const Paper := preload("res://ui/paper/paper.gd")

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


func _box(node_name: String, root: Node) -> StampBox:
	return root.find_child(node_name, true, false) as StampBox


## Picks a stamp up from the rack, as a click on it does.
func _pick(stamp: String) -> void:
	var rack_stamp := main.stamp_rack.stamp_for(stamp)
	assert_not_null(rack_stamp, "the %s stamp is on the rack" % stamp)
	rack_stamp.pressed.emit()
	assert_eq(main.stamp_hand.held, stamp, "%s in hand" % stamp)


## Presses the held stamp at the middle of a box, once laid out. A box on a
## later page of its paper is turned to first, as the folded corner does.
func _press_on(box: Control) -> String:
	await wait_process_frames(3)
	if _turn_to(box):
		await wait_process_frames(2)
	# A stamp box is wider than the printed box the stamp goes in: aim for that.
	var at := (box as StampBox).centre() if box is StampBox else box.get_global_rect().get_center()
	return main.stamp_hand.press_at(at)


## Turns the paper a control is printed on to the page it lies on. Returns
## whether a page was turned. What is in the foot is on every page.
func _turn_to(control: Control) -> bool:
	var node: Node = control
	while node != null and not node is Paper:
		node = node.get_parent()
	var paper := node as Paper
	if paper == null or paper == control or not paper.body.is_ancestor_of(control):
		return false
	var block: Node = control
	while block.get_parent() != paper.body:
		block = block.get_parent()
	var page := paper.body.page_of(block as Control)
	if page < 0 or page == paper.page:
		return false
	paper.turn_to(page)
	return true


func _see_client() -> String:
	var quest_id := str(main.sim.view()["desk"][0]["id"])
	main._on_see_client(quest_id)
	return quest_id


## Rates the form at the client's own estimate, then settles the party and
## the fee, so it is ready to post.
func _ready_the_form(quest_id: String) -> void:
	var key := Simulation.intake_key(quest_id)
	main._on_form_rating(quest_id, str(main.sim.conversation_view(key)["form"]["claimed_rank"]))
	main._on_form_party(quest_id, 1)
	main._on_choose(key, "talk_fee")
	main._on_choose(key, "accept_fee")


func test_the_rack_holds_the_seal_and_the_rank_stamps_and_a_right_click_puts_one_back() -> void:
	for stamp: String in ["seal", "F", "E", "D", "C", "B", "A", "S"]:
		assert_not_null(main.stamp_rack.stamp_for(stamp))
	assert_null(main.stamp_rack.stamp_for("deceased"), "Deceased is not on the rack")
	_pick("seal")
	var right := InputEventMouseButton.new()
	right.button_index = MOUSE_BUTTON_RIGHT
	right.pressed = true
	main.stamp_hand._input(right)
	assert_false(main.stamp_hand.is_holding(), "a right click puts it back")


func test_a_rank_stamp_anywhere_on_the_posting_form_rates_it_and_the_seal_posts_it() -> void:
	var quest_id := _see_client()
	await wait_process_frames(3)
	_pick("D")
	# Anywhere on the form counts: press near its top-left corner.
	var corner := main.interview_dialog.panel.get_global_rect().position + Vector2(30, 30)
	assert_eq(main.stamp_hand.press_at(corner), "done")
	assert_eq(str(main.sim.conversation_view(Simulation.intake_key(quest_id))["form"]["rating"]), "D", "rated D")
	assert_false(main.stamp_hand.is_holding(), "the stamp goes back after a press")
	_ready_the_form(quest_id)
	assert_true(main.sim.view()["desk"].any(func(c: Dictionary) -> bool: return c["id"] == quest_id), "still here")
	var slots := main.sim.calendar.slots_left
	_pick("seal")
	assert_eq(await _press_on(_box("PostForm", main.interview_dialog)), "done")
	assert_eq(main.sim.calendar.slots_left, slots - Segments.cost("post_quest", main.sim.tuning),
		"posting is stamped, and costs what the day says")
	assert_true(main.sim.view()["desk_slips"].any(func(s: Dictionary) -> bool: return s["id"] == quest_id), "posted")


func test_a_wrong_stamp_or_a_press_off_the_paper_does_nothing() -> void:
	var quest_id := _see_client()
	await wait_process_frames(3)
	_pick("seal")
	assert_eq(await _press_on(main.interview_dialog.panel), "not_ready",
		"the seal on a form not ready to post does nothing")
	assert_false(main.interview_dialog.get_global_rect().has_point(Vector2(480, 300)), "the client's side of the talk view")
	assert_eq(main.stamp_hand.press_at(Vector2(480, 300)), "nothing", "a press off the paper does nothing")
	assert_true(main.stamp_hand.is_holding(), "the stamp stays in hand after a miss")
	main.stamp_hand.put_back()
	main.stamp_hand.pick_up("missing")
	assert_eq(await _press_on(_box("PostForm", main.interview_dialog)), "nothing", "Missing does nothing on a form")
	assert_eq(str(main.sim.conversation_view(Simulation.intake_key(quest_id))["form"]["rating"]), "", "nothing changed")


func test_on_the_sign_up_form_each_seal_box_does_its_own_action() -> void:
	main._on_see_applicant("tamsin_ferrow")
	var key := Simulation.sign_up_key("tamsin_ferrow")
	var form: Dictionary = main.sim.conversation_view(key)["form"]
	main._on_sign_up_class("tamsin_ferrow", str(form["claimed_class"]))
	await wait_process_frames(3)
	_pick("F")
	assert_eq(await _press_on(main.sign_up_dialog.form_panel), "done", "a rank stamp on the form")
	_pick("seal")
	assert_eq(await _press_on(_box("SitMark", main.sign_up_dialog)), "done", "the seal in The Mark's box")
	await wait_process_frames(2)
	assert_eq(main._sheet().key.get_slice(":", 0), "exam", "orders The Mark, played in the Testing Room")
	assert_eq(main.view_manager.current(), "testing_room")
	assert_false(main.sim.find_adventurer("tamsin_ferrow").on_roster, "and does not sign her")
	main._close_exam()
	await wait_process_frames(3)
	_pick("seal")
	assert_eq(await _press_on(_box("SignForm", main.sign_up_dialog)), "done", "the seal in the Sign box")
	assert_true(main.sim.find_adventurer("tamsin_ferrow").on_roster, "signs her")


func test_a_rank_stamp_on_a_file_stays_where_it_was_pressed_and_is_there_again() -> void:
	H.sign(main.sim, "tamsin_ferrow", "Fighter", "F")
	main.refresh()
	main._on_open_file("tamsin_ferrow")
	await wait_process_frames(3)
	_pick("E")
	var at := main.file_dialog.pages.get_global_rect().position + Vector2(260, 60)
	assert_eq(main.stamp_hand.press_at(at), "done")
	assert_eq(main.sim.data.rank_letter(main.sim.find_adventurer("tamsin_ferrow").rank_on_file), "E")
	var kept: Array = main.layout.stamps_on("file:tamsin_ferrow")
	assert_eq(kept.size(), 1)
	assert_almost_eq(Vector2(kept[0]["x"], kept[0]["y"]), Vector2(260, 60), Vector2(2, 2), "where it was pressed")
	main.file_dialog.close_file()
	main._on_open_file("tamsin_ferrow")
	await wait_process_frames(3)
	var marks := main.file_dialog.marks()
	assert_eq(marks.size(), 1, "the mark is there again")
	assert_almost_eq((marks[0] as Control).get_global_rect().get_center(), at, Vector2(4, 4), "in the same place")


func test_a_stamp_lands_on_the_paper_on_top_not_the_one_beneath() -> void:
	# A file left open beside a client's posting form: the form lies over the
	# file's rank box. A rank stamp pressed there rates the form, which is on
	# top, and never the file underneath (a player's stamp went to the file).
	H.sign(main.sim, "tamsin_ferrow", "Fighter", "F")
	main.refresh()
	var quest_id := _see_client()
	await wait_process_frames(3)
	main._on_open_file("tamsin_ferrow")
	await wait_process_frames(3)
	var file_box: StampBox = null
	for node: Node in main.file_dialog.find_children("*", "", true, false):
		if node is StampBox and (node as StampBox).takes("E") and (node as StampBox).is_visible_in_tree():
			file_box = node
	assert_not_null(file_box, "the file has a rank box")
	var form := main.interview_dialog
	var at := file_box.centre()
	form.global_position = at - form.size / 2.0
	form.move_to_front()
	await wait_process_frames(2)
	assert_true(form.get_global_rect().has_point(at), "the form lies over the file's rank box")
	_pick("E")
	var box := main.stamp_hand.box_at(at, "E")
	assert_not_null(box, "a box takes the press")
	assert_true(box != null and form.is_ancestor_of(box), "and it is the form's, on top")
	assert_eq(main.stamp_hand.press_at(at), "done")
	assert_eq(str(main.sim.conversation_view(Simulation.intake_key(quest_id))["form"]["rating"]), "E", "the form is rated")
	assert_eq(main.sim.data.rank_letter(main.sim.find_adventurer("tamsin_ferrow").rank_on_file), "F", "the file is not")


func test_the_seal_does_each_papers_action() -> void:
	# The dispatch form.
	var quest_id := _see_client()
	_ready_the_form(quest_id)
	await wait_process_frames(2)
	assert_eq(main.press_stamp("seal", _box("PostForm", main.interview_dialog)), "done", "posted")
	main._on_dispatch_requested(quest_id)
	for row: Dictionary in main.sim.view()["hall"]:
		if row["available"] and main.sim.find_adventurer(str(row["id"])).morale > 40 and main.called_over().is_empty():
			main.call_over(str(row["id"]))
	(main.dispatch_form.find_child("Offer", true, false) as BaseButton).pressed.emit()
	_pick("seal")
	assert_eq(await _press_on(main.dispatch_form.panel), "done", "anywhere on the dispatch form, once all agree")
	assert_eq(main.sim.view()["tracking"].size(), 1, "dispatched")
	# The search order, with its two boxes: a runner for news.
	var party_id := int(main.sim.view()["tracking"][0]["id"])
	main._on_search_order(party_id)
	for row: Dictionary in main.sim.view()["hall"]:
		if row["available"] and main.called_over().is_empty():
			main.call_over(str(row["id"]))
	_pick("seal")
	assert_eq(await _press_on(_box("SendNews", main.search_order)), "done", "the news box")
	assert_true(bool(main.sim.view()["tracking"][0]["searching"]), "a runner goes")


func test_debrief_opens_at_once_and_spends_a_slot() -> void:
	var sim := H.quiet_sim({"distance_days": 1, "work_days": 1, "visible_tags": ["beasts"]}, [H.adventurer("a1", "Fighter", "D")])
	main.use_simulation(sim)
	var party_id := H.post_and_dispatch(sim, ["a1"], 40)
	H.end_days(sim, 3)
	main.refresh()
	var slots := sim.calendar.slots_left
	(main.hall.waiting_card_for(party_id).find_child("Debrief_%d" % party_id, true, false) as BaseButton).pressed.emit()
	await wait_process_frames(2)
	assert_true(main.debrief_dialog.is_talking(), "Debrief opens the debrief, with no sheet to seal first")
	assert_eq(sim.calendar.slots_left, slots - 1, "and spends the slot")


func test_infirmary_orders_are_sealed_in_the_room() -> void:
	# The assessment order, as it is with the rooms not running themselves
	# (dispatch puzzle K8): the tests' fixture keeps rooms.automatic off.
	main.use_simulation(Simulation.new(H.content_data(), 11))
	await wait_process_frames(2)
	var id := str(main.sim.view()["hall"][0]["id"])
	# Sister Thole's first scene would be played on walking in: it is heard already.
	var keeper: Staff = main.sim.staff["margery_thole"]
	keeper.fired_beats.append("day_one")
	keeper.scene = {}
	main.sim.changed()  # changed directly, not by an action: tell the view cache
	await main._on_infirmary()
	await wait_process_frames(2)
	assert_eq(main.view_manager.current(), "infirmary", "in her room")
	main.open_infirmary_paper()
	main.infirmary_paper.select_for_assessment(id)
	await wait_process_frames(3)
	_pick("seal")
	assert_eq(await _press_on(_box("Assess", main.infirmary_paper)), "done", "the assessment order")
	assert_eq(main.sim.find_adventurer(id).reports.size(), 1, "she has seen them")


func test_with_no_slot_left_the_pad_is_dry_and_the_seal_leaves_a_faint_ring() -> void:
	# The day in eight candles, each press of the seal burning one.
	main.use_simulation(Simulation.new(H.content_data(), 11))
	await wait_process_frames(2)
	var quest_id := _see_client()
	_ready_the_form(quest_id)
	main.sim.calendar.slots_left = 0
	main.sim.changed()  # changed directly, not by an action: tell the view cache
	main.refresh()
	assert_true(main.stamp_rack.is_dry(), "the ink pad looks dry")
	_pick("seal")
	assert_eq(await _press_on(_box("PostForm", main.interview_dialog)), "dry")
	assert_not_null(main.stamp_hand.find_child("DryRing", true, false), "a faint ring")
	assert_false(main.sim.view()["desk_slips"].any(func(s: Dictionary) -> bool: return s["id"] == quest_id), "nothing posted")
	assert_true(main.message.visible, "the clerk says why, in a bubble")
	assert_string_contains((main.message.find_child("MessageText", true, false) as Label).text, "dry")
	main.stamp_hand.put_back()
	assert_true(_box("FormRank", main.interview_dialog).disabled, "the rank is settled with the fee")
	main.stamp_hand.pick_up("C")
	assert_ne(await _press_on(main.interview_dialog.panel), "dry", "a rank stamp never finds the pad dry")


func test_with_the_day_in_segments_posting_never_finds_the_pad_dry() -> void:
	main.use_simulation(Simulation.new(H.content_data({"calendar.segments": true, "calendar.slots_per_day": 3}), 11))
	await wait_process_frames(2)
	var quest_id := _see_client()
	_ready_the_form(quest_id)
	main.sim.calendar.slots_left = 0
	main.sim.changed()  # changed directly, not by an action: tell the view cache
	main.refresh()
	assert_false(main.stamp_rack.is_dry(), "only a dispatch needs a part of the day")
	_pick("seal")
	assert_eq(await _press_on(_box("PostForm", main.interview_dialog)), "done")
	assert_true(main.sim.view()["desk_slips"].any(func(s: Dictionary) -> bool: return s["id"] == quest_id), "posted")
	assert_eq(main.sim.calendar.slots_left, 0, "for nothing")


func test_enter_is_the_fast_path_when_it_is_turned_on() -> void:
	var quest_id := _see_client()
	_ready_the_form(quest_id)
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.pressed = true
	await wait_process_frames(2)
	main._input(enter)
	assert_false(main.sim.view()["desk_slips"].any(func(s: Dictionary) -> bool: return s["id"] == quest_id), "off by default")
	main.stamps_key = true
	main._input(enter)
	assert_true(main.sim.view()["desk_slips"].any(func(s: Dictionary) -> bool: return s["id"] == quest_id),
		"Enter presses the seal in the form's box")


func test_deceased_is_reached_only_through_the_drawer() -> void:
	var sim := H.single_quest_sim({}, [H.adventurer("a1", "Rogue", "F"), H.adventurer("a2", "Wizard", "F")])
	main.use_simulation(sim)
	var party_id := H.post_and_dispatch(sim, ["a1"], -70)
	for i: int in range(80):
		if str(sim.view()["tracking"][0]["status"]) == "Overdue":
			break
		sim.end_day()
	main.refresh()
	assert_null(main.stamp_rack.stamp_for("missing"), "not on the rack")
	await main.go_to_shelf()
	(main.shelf_view.find_child("Drawer", true, false) as BaseButton).pressed.emit()
	(main.shelf_view.find_child("Stamp_missing", true, false) as BaseButton).pressed.emit()
	assert_eq(main.stamp_hand.held, "missing", "fetched from the drawer")
	main.view_manager.back()
	await wait_process_frames(1)
	assert_eq(main.stamp_hand.held, "missing", "and still held back at the desk")
	main._on_tracking_book()
	assert_eq(await _press_on(main.tracking_book.row_for(party_id)), "done", "pressed on the overdue entry")
	assert_eq(str(sim.view()["tracking"][0]["status"]), "Missing")
	await main.go_to_shelf()
	main.shelf_view.open_drawer(true)
	(main.shelf_view.find_child("Stamp_deceased", true, false) as BaseButton).pressed.emit()
	main.view_manager.back()
	await wait_process_frames(1)
	main._on_tracking_book()
	var row := main.tracking_book.row_for(party_id)
	assert_eq(await _press_on(row), "done", "Deceased on the missing entry")
	assert_eq(sim.view()["tracking"].size(), 0, "marked dead")
	assert_eq(main.layout.stamps_on("tracking:%d" % party_id).map(func(m: Dictionary) -> String: return str(m["stamp"])),
		["MISSING", "DECEASED"], "both marks kept on the entry")


func test_no_button_in_red_ink_is_left() -> void:
	var quest_id := _see_client()
	main._on_open_file(str(main.sim.view()["hall"][0]["id"]))
	main.open_infirmary_paper()
	var red: Array = main.find_children("*", "Button", true, false).filter(func(node: Node) -> bool:
		return (node as Button).theme_type_variation == "StampButton")
	assert_eq(red.size(), 0, "no red buttons: %s" % str(red.map(func(n: Node) -> String: return str(n.name))))
	assert_ne(quest_id, "")
