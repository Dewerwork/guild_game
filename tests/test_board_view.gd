extends GutTest
## The quest board close up (L4; BRD-1 to BRD-13): a slip carried in hand is
## pinned where the cork is clicked; slips overlap and keep their order; a
## right click sends one to the back; hovering lifts one; slips stay wholly
## on the cork; a lapsed slip goes grey and into the basket; the hall's small
## board matches; someone asking for a quest takes its slip and pins it back;
## the examiner's notices are pinned; a dispatched slip is clipped in the
## tracking book, and a filed one goes on the spike until the week is out.
## The small slip (quest slip brief QS6) says its fee in full, when it is
## due in words, and "debriefed" by its stamp.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")
const Layout := preload("res://ui/layout.gd")
const QuestSlip := preload("res://ui/desk/quest_slip.gd")
const UiKit := preload("res://ui/ui_kit.gd")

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


## Three quests posted, their slips lying in the tray.
func _three_posted() -> Simulation:
	var data := H.custom_data([H.quest("q1"), H.quest("q2"), H.quest("q3")],
		[H.adventurer("a1", "Fighter", "D"), H.adventurer("a2", "Cleric", "D")],
		{"intake.min_slips_per_day": 3, "intake.max_slips_per_day": 3})
	var sim := Simulation.new(data, 1)
	main.use_simulation(sim)
	for id: String in ["q1", "q2", "q3"]:
		if sim.view()["desk"].any(func(c: Dictionary) -> bool: return c["id"] == id):
			H.post(sim, id, "D")
	main.refresh()
	return sim


func _pin(id: String, at: Vector2) -> void:
	main.take_slip(id)
	main._on_pin_requested(at)


func _small_text(small: Node, part: String) -> String:
	var label := small.find_child(part, true, false) as Label
	return label.text if label != null else "(no %s)" % part


func _small_ink(small: Node, part: String) -> Color:
	return (small.find_child(part, true, false) as Label).get_theme_color("font_color")


func test_a_slip_in_hand_is_pinned_where_the_cork_is_clicked() -> void:
	var sim := _three_posted()
	var posted := sim.desk_slips.duplicate()
	assert_gt(posted.size(), 0, "slips in the tray")
	var id := str(posted[0])
	assert_not_null(main.desk_view.find_child("DeskSlip_%s" % id, true, false), "the slip lies in the tray")
	main.take_slip(id)
	assert_true(main.hands.holding(id), "in hand")
	assert_null(main.desk_view.find_child("DeskSlip_%s" % id, true, false), "and no longer in the tray")
	await main.go_to_board()
	assert_eq(main.view_manager.current(), "board")
	main._on_pin_requested(Vector2(400, 260))
	assert_true(sim.board.has(id), "pinned")
	assert_false(main.hands.holding(id), "out of the hand")
	var entry := main.layout.slip(id)
	assert_eq(Vector2(entry["x"], entry["y"]) + Layout.SLIP_SIZE / 2.0, Vector2(400, 260), "where the cork was clicked")
	assert_lte(absf(float(entry["tilt"])), 4.0, "tilted four degrees at most")
	assert_eq(float(entry["tilt"]), Layout.tilt_of(id), "the tilt comes from its id")
	assert_not_null(main.board_view.slip_on_cork(id), "on the cork")


func test_slips_overlap_keep_their_order_and_a_right_click_sends_one_back() -> void:
	var sim := _three_posted()
	var ids: Array = sim.desk_slips.duplicate()
	for i: int in range(ids.size()):
		_pin(str(ids[i]), Vector2(300 + i * 30, 250))
	await main.go_to_board()
	assert_eq(main.board_view.pile(), ids, "the last pinned on top")
	var bottom := str(ids[0])
	main.board_view.drag_slip(bottom, Vector2(60, 0))
	assert_eq(main.board_view.pile().back(), bottom, "a dropped slip goes on top")
	var right := InputEventMouseButton.new()
	right.button_index = MOUSE_BUTTON_RIGHT
	right.pressed = true
	main.board_view._on_slip_input(bottom, main.board_view.slip_on_cork(bottom), right)
	assert_eq(main.board_view.pile()[0], bottom, "a right click sends it to the back")
	assert_eq(sim.board.size(), ids.size(), "none of it touches the simulation's board")


func test_hovering_lifts_a_slip_and_shows_the_whole_of_it() -> void:
	var sim := _three_posted()
	var id := str(sim.desk_slips[0])
	_pin(id, Vector2(300, 250))
	await main.go_to_board()
	var slip := main.board_view.slip_on_cork(id)
	slip.mouse_entered.emit()
	assert_gt(slip.z_index, 0, "lifted to the front")
	# Its hover names it, briefly; a click lays the whole slip out to read (UX-F1, UX-F2).
	assert_eq(slip.tooltip_text, str(main._slip_rows[id]["title"]).left(40), "named on hover")
	assert_lte(slip.tooltip_text.length(), 40)
	assert_false(slip.tooltip_text.contains("\n"), "on one line")
	slip.mouse_exited.emit()
	assert_eq(slip.z_index, 0)
	main.board_view.slip_clicked.emit(id, slip.get_global_rect())
	assert_true(main.slip_reader.visible, "a click lays it out to be read in full")
	var words: Array = main.slip_reader.find_children("*", "Label", true, false).map(func(l: Node) -> String: return (l as Label).text)
	assert_true(words.any(func(text: String) -> bool: return text.contains(str(main._slip_rows[id]["title"]))), "its title")
	# The whole slip, one sheet of two sides (quest slip brief QS3): the
	# clerk's rating as its stamp at the title, the fee, and overleaf the
	# client's words and estimate.
	assert_eq(main.slip_reader.kind, "quest")
	await wait_process_frames(3)
	assert_eq(main.slip_reader.page_count(), 2, "front and back")
	assert_not_null(main.slip_reader.find_child("Heading", true, false).find_child("RatingStamp", true, false),
		"the rating, as its stamp")
	assert_eq(str(main._slip_rows[id]["rating"]), "D")
	assert_eq((main.slip_reader.find_child("Fee", true, false) as Label).text, str(int(main._slip_rows[id]["reward"])))
	assert_has(words, "copper")
	assert_has(words, "%s asks" % main._slip_rows[id]["client_name"])
	assert_not_null(main.slip_reader.find_child("ClientRating", true, false), "the client's estimate, overleaf")


func test_slips_stay_wholly_on_the_cork() -> void:
	var sim := _three_posted()
	var id := str(sim.desk_slips[0])
	_pin(id, Vector2(-500, 5000))
	var entry := main.layout.slip(id)
	assert_true(Rect2(Vector2.ZERO, Layout.CORK_SIZE).encloses(Rect2(Vector2(entry["x"], entry["y"]), Layout.SLIP_SIZE)))
	await main.go_to_board()
	main.board_view.drag_slip(id, Vector2(9000, 9000))
	entry = main.layout.slip(id)
	assert_true(Rect2(Vector2.ZERO, Layout.CORK_SIZE).encloses(Rect2(Vector2(entry["x"], entry["y"]), Layout.SLIP_SIZE)),
		"dragged off the edge, it stops at the edge")


func test_a_pin_click_steps_through_the_five_colours() -> void:
	var sim := _three_posted()
	var id := str(sim.desk_slips[0])
	_pin(id, Vector2(300, 250))
	await main.go_to_board()
	var before := int(main.layout.slip(id)["pin"])
	(main.board_view.find_child("Pin_%s" % id, true, false) as BaseButton).pressed.emit()
	assert_eq(int(main.layout.slip(id)["pin"]), (before + 1) % Layout.PIN_COLOURS)


func test_taking_down_puts_it_in_hand_and_the_tray_offers_dispatch_and_pinning_back() -> void:
	var sim := _three_posted()
	var id := str(sim.desk_slips[0])
	_pin(id, Vector2(300, 250))
	main.open_slip_tags(id, Rect2(300, 300, 10, 10))
	assert_not_null(main.option_tags.find_child("TakeDown_%s" % id, true, false))
	(main.option_tags.find_child("TakeDown_%s" % id, true, false) as BaseButton).pressed.emit()
	assert_true(main.hands.holding(id), "taken down into a hand")
	assert_true(sim.desk_slips.has(id), "off the board")
	main._on_slip_tray_pressed()
	assert_false(main.hands.holding(id), "laid in the tray")
	assert_not_null(main.desk_view.find_child("DeskSlip_%s" % id, true, false))
	main.open_slip_tags(id, Rect2(300, 300, 10, 10))
	for tag: String in ["PickUp_%s" % id, "Dispatch_%s" % id]:
		assert_not_null(main.option_tags.find_child(tag, true, false), "%s offered" % tag)
	(main.option_tags.find_child("Dispatch_%s" % id, true, false) as BaseButton).pressed.emit()
	assert_true(main.dispatch_form.visible, "dispatched from the tray (L4-1)")


func test_a_lapsed_slip_goes_grey_and_into_the_basket() -> void:
	var sim := H.single_quest_sim({"deadline_days": 2}, [H.adventurer("a1", "Fighter", "D")])
	main.use_simulation(sim)
	H.post(sim, "q1", "D")
	main.refresh()
	_pin("q1", Vector2(300, 250))
	H.end_days_until(sim, 4)
	main.refresh()
	assert_eq(str(main.layout.slip("q1")["state"]), "lapsed", "it lapsed on the board")
	var day := int(sim.view()["day"])
	assert_eq(int(main.layout.slip("q1")["lapsed_day"]), day, "the day it went is kept (QB-21)")
	await main.go_to_board()
	assert_not_null(main.board_view.slip_on_cork("q1"), "still on the cork, grey")
	assert_not_null(main.board_view.slip_on_cork("q1").find_child("Slip_q1", true, false))
	assert_eq(_small_text(main.board_view.slip_on_cork("q1"), "Due"), "lapsed day %d" % day, "and says so")
	main.open_slip_tags("q1", Rect2(300, 300, 10, 10))
	(main.option_tags.find_child("Bin_q1", true, false) as BaseButton).pressed.emit()
	assert_null(main.board_view.slip_on_cork("q1"), "into the basket")
	assert_string_contains((main.board_view.find_child("Basket", true, false) as Label).text, "1")


## The small slip (quest slip brief QS6): the fee in full, when it is due
## in words, red at three days or fewer, "debriefed" by the stamp.
func test_the_small_slip_says_its_fee_and_when_it_is_due_in_words() -> void:
	var slip := {"id": "q1", "title": "Wisps on the Marsh Path", "reward": 210, "rating": "E", "deadline_day": null}
	var small := autofree(QuestSlip.make(slip, 10)) as Control
	assert_eq(_small_text(small, "Fee"), "210 copper", "the fee in full")
	assert_eq(_small_text(small, "Due"), "no deadline")
	assert_eq(_small_ink(small, "Due"), UiKit.INK_FAINT)
	assert_null(small.find_child("Known", true, false), "nothing debriefed")
	for case: Array in [[30, "20 days left", UiKit.INK], [13, "3 days left", UiKit.INK_DANGER], [11, "1 day left", UiKit.INK_DANGER],
			[10, "due today", UiKit.INK_DANGER]]:
		slip["deadline_day"] = case[0]
		small = autofree(QuestSlip.make(slip, 10)) as Control
		assert_eq(_small_text(small, "Due"), case[1])
		assert_eq(_small_ink(small, "Due"), case[2], "%s, in its ink" % case[1])
	small = autofree(QuestSlip.make(slip, 30, true)) as Control
	assert_eq(_small_text(small, "Due"), "lapsed", "a slip that lapsed before its day was kept")


func test_a_debriefed_slip_says_so_by_its_stamp() -> void:
	var slip := {"id": "q1", "title": "Wisps on the Marsh Path", "reward": 210, "rating": "E", "deadline_day": 20, "true_rank": "C"}
	var small := autofree(QuestSlip.make(slip, 10)) as Control
	assert_eq(_small_text(small, "Known"), "debriefed", "a word, not a lone !")
	assert_eq(_small_ink(small, "Known"), UiKit.INK_WARN)
	var stamp := small.find_child("RatingStamp", true, false) as Control
	var known := small.find_child("Known", true, false) as Control
	assert_gt(known.position.x, stamp.position.x + stamp.custom_minimum_size.x, "at the stamp's right")
	assert_true(known.position.y >= stamp.position.y and known.position.y < stamp.position.y + 30.0, "beside it")
	slip.erase("true_rank")
	slip["hidden_hazards"] = ["Undead"]
	assert_eq(_small_text(autofree(QuestSlip.make(slip, 10)) as Control, "Known"), "debriefed")


## The fee, the due words and the stamp sit under the title, inside the slip,
## clear of each other, with the longest words beside the longest title.
func test_the_small_slip_s_foot_fits_under_its_title() -> void:
	var data := H.content_data()
	var longest := ""
	for def: Dictionary in data.quests:
		if str(def["title"]).length() > longest.length():
			longest = str(def["title"])
	var small := QuestSlip.make({"id": "q1", "title": longest, "reward": 12450, "rating": "C", "deadline_day": null,
		"true_rank": "B"}, 10)
	add_child_autofree(small)
	await wait_process_frames(2)
	var title := small.find_child("Title", true, false) as Label
	var shown := mini(title.get_line_count(), title.max_lines_visible)
	var title_foot := title.position.y + shown * title.get_line_height()
	var slip_rect := Rect2(Vector2.ZERO, QuestSlip.SIZE)
	var rects: Array[Rect2] = []
	for part: String in ["Fee", "Due", "RatingStamp", "Known"]:
		var node := small.find_child(part, true, false) as Control
		var rect := Rect2(node.position, node.size)
		assert_true(slip_rect.encloses(rect), "%s inside the slip: %s" % [part, rect])
		assert_gte(rect.position.y, title_foot, "%s under the title" % part)
		rects.append(rect)
	var fee: Rect2 = rects[0]
	var due: Rect2 = rects[1]
	var stamp: Rect2 = rects[2]
	assert_lte(fee.position.y + 0.8 * fee.size.y, due.position.y + 0.2 * due.size.y, "the due words under the fee")
	assert_lte(due.position.y + 0.8 * due.size.y, stamp.position.y, "the stamp under them")
	var known: Rect2 = rects[3]
	assert_lte(known.end.x, QuestSlip.SIZE.x, "debriefed fits beside the stamp")


func test_the_small_board_in_the_hall_matches_the_board() -> void:
	var sim := _three_posted()
	var ids: Array = sim.desk_slips.duplicate()
	for i: int in range(ids.size()):
		_pin(str(ids[i]), Vector2(200 + i * 250, 200 + i * 60))
	var small := main.desk_view.board
	var shown: Array = []
	for id: Variant in ids:
		var mini := small.small_slip(str(id))
		assert_not_null(mini, "%s is on the small board" % id)
		shown.append(mini.get_index())
	var sorted := shown.duplicate()
	sorted.sort()
	assert_eq(shown, sorted, "in the same order")
	var left := small.small_slip(str(ids[0])).position.x
	var right := small.small_slip(str(ids[2])).position.x
	assert_lt(left, right, "and the same places, drawn small")


func test_someone_asking_for_a_quest_takes_its_slip_and_pins_it_back() -> void:
	var sim := _three_posted()
	var id := str(sim.desk_slips[0])
	_pin(id, Vector2(300, 250))
	var place := Vector2(main.layout.slip(id)["x"], main.layout.slip(id)["y"])
	var asker := sim.find_adventurer("a1")
	DeskVisits.open_request(sim, asker)
	sim.request_quests["a1"] = id
	sim.changed()  # changed directly, not by an action: tell the view cache
	main.refresh()
	assert_eq(str(main.layout.slip(id)["state"]), "taken", "they have taken the slip from the board")
	assert_true(main.hall.is_visiting_board("a1") or (main.hall.person_for("a1") as Control) != null)
	await main.go_to_board()
	assert_null(main.board_view.slip_on_cork(id), "the slip has left its place")
	main.view_manager.back()
	main._on_answer_request("a1")
	main._on_choose(Simulation.request_key("a1"), "refuse_curt")
	main.refresh()
	assert_eq(str(main.layout.slip(id)["state"]), "live", "refused, they pin it back")
	assert_eq(Vector2(main.layout.slip(id)["x"], main.layout.slip(id)["y"]), place, "where it was")


func test_the_examiners_notices_are_pinned_in_the_corner() -> void:
	main._pin_notice({"type": "examiner_visit", "name": "Thava Sorn", "start_day": 24})
	main._pin_notice({"type": "seat_list", "start_day": 24})
	assert_true(main.board_view.has_notice("examiner_visit"))
	assert_true(main.board_view.has_notice("seat_list"))
	await main.go_to_board()
	var notice := main.board_view.slip_on_cork("notice:examiner_visit")
	assert_not_null(notice)
	var corner := Rect2(main.board_view.NOTICES.position, main.board_view.NOTICES.size)
	assert_true(corner.has_point(notice.position), "in the notices corner")
	for part: String in ["Fee", "Due", "RatingStamp"]:
		var hidden := notice.find_child(part, true, false) as Control
		assert_true(hidden == null or not hidden.visible, "a notice has no %s" % part)
	main.board_view.drag_slip("notice:examiner_visit", Vector2(-300, 100))
	assert_ne(main.board_view.slip_on_cork("notice:examiner_visit").position, notice.position, "it moves like a slip")


func test_a_dispatched_slip_is_clipped_and_a_filed_one_goes_on_the_spike() -> void:
	var sim := H.single_quest_sim({"distance_days": 1, "work_days": 1, "visible_tags": ["beasts"]},
		[H.adventurer("a1", "Fighter", "D")])
	main.use_simulation(sim)
	H.post(sim, "q1", "D")
	main.refresh()
	_pin("q1", Vector2(300, 250))
	H.force_margin_with_kit(sim, "q1", ["a1"], 40, [])
	var party_id := int(H.send(sim, "q1", ["a1"])["party_id"])
	main.refresh()
	assert_eq(str(main.layout.slip("q1")["state"]), "clipped")
	main._on_tracking_book()
	assert_not_null(main.tracking_book.find_child("Clip_%d" % party_id, true, false), "clipped beside its entry")
	main.tracking_book.close()
	H.end_days(sim, 3)
	main.refresh()
	main.open_blank_debrief(party_id)
	main._on_debrief(party_id)
	main._on_file_debrief(party_id)
	assert_eq(str(main.layout.slip("q1")["state"]), "spiked", "on the spike")
	# The spike is a picture; fanned out, its slips can be read (UX-F2).
	assert_eq(main.desk_view.spike.tooltip_text, "The spike")
	main.desk_view.fan_spike(true)
	assert_true(main.desk_view.is_spike_fanned())
	var spiked: Array = main.desk_view.find_child("SpikeFan", true, false).find_children("*", "Label", true, false).map(
		func(l: Node) -> String: return (l as Label).text)
	assert_has(spiked, str(main._slip_rows["q1"]["title"]))
	H.end_days_until(sim, 8)
	main._report({"ok": true})
	for i: int in range(10):
		if not main.notice_dialog.visible:
			break
		main.notice_dialog.close()
		main._show_next_notice()
	assert_false(main.layout.slips.has("q1"), "the week's summary clears the spike")
