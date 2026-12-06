extends GutTest
## The infirmary on screen: the Infirmary as a room (R3; ROM-5), with her
## order book and the bedside tags, assessments and beds,
## the clerk's signature on the dispatch form, the file's health section, the
## looks in the hall, and a death in town. They press the real buttons.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")
const C := preload("res://tests/test_conditions.gd")
const Figures := preload("res://ui/art/figures.gd")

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


## Into the Infirmary. A scene of Sister Thole's story waiting there is
## played on walking in, face to face (R8): it is heard out with a goodbye.
func _walk_in() -> void:
	await main._on_infirmary()
	await wait_process_frames(2)
	for i: int in range(4):
		if main.counter().is_empty():
			break
		main.leave_counter()
		await wait_process_frames(2)
	assert_eq(main.view_manager.current(), "infirmary")


## Into the Infirmary, and her order book open from her table.
func _order_book() -> void:
	await _walk_in()
	_press("Staff_margery_thole", main.infirmary_view)
	_press("OrderBook", main.option_tags)


func _first_in_hall() -> String:
	return str(main.sim.view()["hall"][0]["id"])


func _text_under(root: Node) -> String:
	var out := PackedStringArray()
	for label: Node in root.find_children("*", "Label", true, false):
		out.append((label as Label).text)
	return "\n".join(out)


func test_the_infirmary_is_a_room_with_her_at_her_table_and_her_greeting() -> void:
	_start()
	await _walk_in()
	assert_not_null(main.infirmary_view.person_for("margery_thole"), "Sister Thole at her table")
	assert_eq(main.infirmary_view.find_children("Bed_*", "", true, false).size(), 0, "four empty beds")
	_press("Staff_margery_thole", main.infirmary_view)
	_press("OrderBook", main.option_tags)
	assert_true(main.infirmary_paper.visible, "her order book")
	var greeting := main.infirmary_paper.find_child("Greeting", true, false) as Label
	assert_string_contains(greeting.text, "Four beds, none full")
	assert_eq(main.infirmary_paper.find_children("Card_*", "", true, false).size(), 0)


func test_assessing_from_the_infirmary_is_stamped_and_shows_her_report() -> void:
	_start()
	var id := _first_in_hall()
	var ribs := C.give(main.sim, id, "cracked_ribs", false)
	ribs["hidden"] = true
	await _order_book()
	main.infirmary_paper.select_for_assessment(id)
	_press("Assess", main.infirmary_paper)
	assert_eq(main.sim.calendar.slots_left, 7)
	assert_true(main.sim.knowledge.knows_condition(ribs))
	# Her report is written on the paper a line a block, under its title.
	var report := main.infirmary_paper.find_child("Report", true, false) as Label
	assert_not_null(report, "her report shows")
	await wait_process_frames(2)
	assert_eq(main.infirmary_paper.page, 0, "the paper turns back to it")
	assert_eq(main.infirmary_paper.body.page_of(report), 0, "first, on the page that opens")
	assert_string_contains(_text_under(main.infirmary_paper), "Cracked ribs, torso.")
	assert_not_null(_find("SignFit_%s" % id, main.infirmary_paper), "kept back, so she can be overruled")


func test_a_treatment_puts_them_in_a_bed_and_send_home_frees_it() -> void:
	_start()
	var id := _first_in_hall()
	var ribs := C.give(main.sim, id, "cracked_ribs")
	ribs["source"] = "quest:99"
	await _order_book()
	_press("Treat_%s_%d_care" % [id, ribs["uid"]], main.infirmary_paper)
	assert_true(main.sim.find_adventurer(id).in_bed)
	assert_not_null(main.infirmary_paper.find_child("Card_%s" % id, true, false))
	# No Close button: the paper is put down.
	main.infirmary_paper.put_away()
	assert_false(main.infirmary_paper.visible)
	# In a bed in the room now: the bedside tags.
	assert_not_null(main.infirmary_view.bed_for(id), "in a bed")
	_press("Bed_%s" % id, main.infirmary_view)
	for tag: String in ["BedAssess_%s", "BedTreat_%s", "BedSendHome_%s", "BedSitWith_%s"]:
		assert_not_null(_find(tag % id, main.option_tags), tag % id)
	_press("BedSendHome_%s" % id, main.option_tags)
	assert_false(main.sim.find_adventurer(id).in_bed)
	assert_null(main.infirmary_view.bed_for(id), "the bed is free")


func test_the_file_shows_what_is_on_file_and_her_clearance() -> void:
	_start()
	var id := _first_in_hall()
	C.give(main.sim, id, "deep_cut")
	# The assessment order and the fitness slip lie in the Infirmary (L3-3).
	assert_null(main.file_dialog.find_child("Assess", true, false), "not in the file")
	await _order_book()
	main.infirmary_paper.select_for_assessment(id)
	_press("Assess", main.infirmary_paper)
	main.infirmary_paper.put_away()
	await main.view_manager.go("desk")
	main._on_open_file(id)
	var health := main.file_dialog.find_child("Health", true, false)
	assert_not_null(health)
	assert_string_contains(_text_under(main.file_dialog), "Deep cut", "under Health, a line a block")
	var clearance := main.file_dialog.find_child("Clearance", true, false) as Label
	assert_string_contains(clearance.text, "Sister Thole will sign them fit on day")
	assert_not_null(main.file_dialog.find_child("Report", true, false))
	assert_null(main.file_dialog.find_child("SignFit", true, false), "the fitness slip is in the Infirmary")
	main.file_dialog.close_file()
	await _order_book()
	_press("SignFit_%s" % id, main.infirmary_paper)
	assert_true(main.sim.find_adventurer(id).signed_fit)
	assert_eq(main.sim.inquiry_record.size(), 1)


func test_the_dispatch_form_asks_to_sign_someone_fit_who_is_not_cleared() -> void:
	_start()
	var sim := main.sim
	var quest_id := str(sim.view()["desk"][0]["id"])
	H.post(sim, quest_id, "D")
	var id := _first_in_hall()
	C.give(sim, id, "deep_cut")
	sim.assess(id)
	main.refresh()
	main._open_dispatch(quest_id, [id])
	var note := main.dispatch_form.find_child("Note_%s" % id, true, false) as Label
	assert_string_contains(note.text, "Sister Thole", "her note beside their name")
	assert_true(main.dispatch_form.find_child("SignFit_%s" % id, true, false) != null, "and a fitness slip")
	assert_true(bool(_find("Offer", main.dispatch_form).disabled), "not asked until signed")
	assert_true((_find("Stamp", main.dispatch_form)).disabled, "nor sent")
	_press("SignFit_%s" % id, main.dispatch_form)
	assert_true(sim.find_adventurer(id).signed_fit)
	note = main.dispatch_form.find_child("Note_%s" % id, true, false) as Label
	assert_string_contains(note.text, "Signed fit by you")
	assert_eq(main.called_over(), [id] as Array[String], "still at the counter")


func test_a_death_in_town_brings_a_notice() -> void:
	_start({"conditions.grave_untreated_death_percent": 100})
	var id := _first_in_hall()
	C.give(main.sim, id, "septic_wound")
	# A notice has no Next button: put down, the next one opens.
	_press("EndDay")
	for i: int in range(40):
		if not main.notice_dialog.visible:
			break
		main.notice_dialog.put_away()
	assert_false(main.notice_dialog.visible)
	_press("EndDay")
	var seen := PackedStringArray()
	for i: int in range(40):
		if not main.notice_dialog.visible:
			break
		seen.append(_text_under(main.notice_dialog))
		main.notice_dialog.put_away()
	assert_string_contains("\n".join(seen), "died of wound gone bad")


func test_every_look_is_drawn_for_every_class() -> void:
	for cls: String in ["Fighter", "Cleric", "Wizard", "Rogue", "Ranger", "Monk"]:
		for look: String in Conditions.LOOKS:
			var plain := Figures.image(cls, 3, "Healthy")
			var marked := Figures.image(cls, 3, look)
			assert_false(marked.is_invisible(), "%s, %s" % [cls, look])
			assert_ne(marked.get_data(), plain.get_data(), "%s looks different with %s" % [cls, look])


func test_sitting_with_someone_in_bed_opens_a_talk_at_the_bedside() -> void:
	_start()
	var id := _first_in_hall()
	var ribs := C.give(main.sim, id, "cracked_ribs")
	ribs["source"] = "quest:99"
	main.sim.treat(id, int(ribs["uid"]), "care")
	C.give(main.sim, id, "shaken")
	main.refresh()
	await _walk_in()
	_press("Bed_%s" % id, main.infirmary_view)
	_press("BedSitWith_%s" % id, main.option_tags)
	assert_eq(main.sim.find_adventurer(id).sat_with_day, main.sim.calendar.day, "the sitting counts")
	await wait_process_frames(1)
	assert_true(main.question_sheet.is_open(), "a talk at the bedside (R3-4)")
	assert_true(main.question_sheet.is_visible_in_tree(), "on the question sheet")
	assert_eq(str(main.counter()["where"]), "infirmary", "nobody walks to the counter")
	assert_eq(main.view_manager.current(), "talk", "face to face")
	assert_true(main.talk_view.in_room(), "against the Infirmary, with the clipboard")
	assert_eq(main.talk_view.people_ids(), [id] as Array[String])
	assert_eq(main.talk_view.back_to, "infirmary", "and back to the Infirmary after")


func test_a_limb_on_her_table_can_be_fitted_and_one_on_the_desk_cannot() -> void:
	_start()
	var id := _first_in_hall()
	var hand := C.give(main.sim, id, "lost_hand")
	main.sim.treat(id, int(C.give(main.sim, id, "cracked_ribs")["uid"]), "care")
	var hook := H.stock(main.sim, "iron_hook")
	main.refresh()
	await _walk_in()
	_press("Bed_%s" % id, main.infirmary_view)
	_press("BedFitLimb_%s" % id, main.option_tags)
	assert_eq(str(hand["fitted"]), "", "on the desk, it cannot be fitted (CAR-10)")
	assert_string_contains(main.infirmary_view.note_text(), "Carry it to Sister Thole's table")
	main.sim.move_item(hook, "infirmary")
	main.refresh()
	_press("Bed_%s" % id, main.infirmary_view)
	_press("BedFitLimb_%s" % id, main.option_tags)
	assert_eq(str(hand["fitted"]), "iron_hook", "on her table, fitted")


## Talking with her, her order book opens over the talk, not behind it,
## and goes back to her table, closed, when the talk ends.
func test_her_order_book_opens_in_a_talk_with_her() -> void:
	_start()
	await _walk_in()
	main.talk_to_staff("margery_thole")
	await wait_process_frames(2)
	assert_eq(main.view_manager.current(), "talk", "talking with her")
	main._on_talk_person_clicked("margery_thole", Rect2(Vector2(400, 200), Vector2(60, 120)))
	_press("OrderBook", main.option_tags)
	assert_true(main.infirmary_paper.is_visible_in_tree(), "the book shows in the talk")
	assert_eq(main.infirmary_paper.get_parent(), main.talk_view.papers, "on the talk's desk")
	assert_eq(main.view_manager.current(), "talk", "without leaving the talk")
	main.leave_counter()
	await wait_process_frames(2)
	assert_eq(main.infirmary_paper.get_parent(), main.infirmary_view, "back at her table")
	assert_false(main.infirmary_paper.visible, "closed")
	_press("Staff_margery_thole", main.infirmary_view)
	_press("OrderBook", main.option_tags)
	assert_true(main.infirmary_paper.is_visible_in_tree(), "and it opens there as before")
