extends GutTest
## The desk view (DSK-1 to DSK-6): the things on the desk show what the top
## bar and the panels showed, from sim.view() only, and open what they open.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")
const C := preload("res://tests/test_conditions.gd")
const I := preload("res://tests/test_infirmary.gd")
const DeskArt := preload("res://ui/art/desk_art.gd")
const UiKit := preload("res://ui/ui_kit.gd")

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


func _label(object: Control, label_name: String) -> Label:
	return object.find_child(label_name, true, false) as Label


func _lit_candles() -> int:
	var lit := 0
	for candle: Node in main.desk_view.candles.get_children():
		if candle is TextureRect and (candle as TextureRect).texture == DeskArt.candle(true):
			lit += 1
	return lit


func test_each_readout_matches_the_view() -> void:
	_start()
	var view := main.sim.view()
	var desk := main.desk_view
	assert_eq(_label(desk.calendar, "MonthDay").text, "Month %d, Day %d of %d" % [view["month"], view["day_of_month"], view["days_in_month"]])
	assert_eq(_label(desk.calendar, "Week").text, "Week %d" % view["week_of_month"])
	assert_eq(_label(desk.quota, "QuotaText").text, "%d of %d" % [view["completed_this_week"], view["quota"]])
	assert_eq(_label(desk.desk_budget, "BudgetText").text, "Desk %d c" % view["desk_budget"])
	assert_eq(_label(desk.purse, "PurseText").text, "Purse\n%d c" % view["purse"])
	var in_store := (view["armoury"] as Array).filter(func(entry: Dictionary) -> bool: return entry["in_store"]).size()
	assert_eq(_label(desk.armoury, "Count").text, "%d in store" % in_store)
	assert_eq(_label(desk.day_book, "Count").text, "Day %d" % view["day"])
	assert_eq(_lit_candles(), int(view["slots_left"]))
	for object: Control in [desk.calendar, desk.end_day, desk.quota, desk.desk_budget, desk.purse, desk.tray,
			desk.bed_board, desk.tracking_book, desk.day_book, desk.armoury]:
		assert_false(object.tooltip_text.is_empty(), "%s is named on hover" % object.name)


func test_the_candles_follow_the_slots_and_the_snuffer_ends_the_day() -> void:
	_start()
	var slots := int(main.sim.view()["slots_left"])
	assert_eq(main.desk_view.candles.get_child_count(), int(main.sim.view()["slots_per_day"]), "a candle for each slot")
	main._on_infirmary()
	main._on_assess(str(main.sim.view()["hall"][0]["id"]), "")
	assert_eq(_lit_candles(), slots - 1, "a stamp burns one down")
	assert_not_null(main.desk_view.find_child("Smoke", true, false), "with a puff of smoke")
	main.infirmary_dialog.close()
	var day := main.sim.calendar.day
	(main.desk_view.end_day as BaseButton).pressed.emit()
	assert_eq(main.sim.calendar.day, day + 1, "the snuffer ends the day")
	assert_eq(_lit_candles(), int(main.sim.view()["slots_per_day"]), "and the morning brings new candles")


func test_the_tray_counts_the_papers_in_it() -> void:
	_start()
	assert_eq(_label(main.desk_view.tray, "TrayCount").text, "Empty")
	for i: int in range(7):
		main._on_end_day()
		while main.notice_dialog.visible:
			main.notice_dialog.close()
			main._show_next_notice()
	assert_eq(_label(main.desk_view.tray, "TrayCount").text, "1 paper", "the week's summary is kept to read again")
	(main.desk_view.tray as BaseButton).pressed.emit()
	assert_true(main.notice_dialog.visible, "the tray opens it")
	assert_string_contains((main.notice_dialog.head.get_child(0) as Label).text, "week 1 summary")


func test_the_ribbon_goes_red_when_a_party_is_overdue() -> void:
	_start()
	var sim := H.single_quest_sim({}, [H.adventurer("a1", "Rogue", "F")])
	main.use_simulation(sim)
	var party_id := H.post_and_dispatch(sim, ["a1"], -70)
	main.refresh()
	var count := _label(main.desk_view.tracking_book, "Count")
	assert_eq(count.text, "1 away")
	assert_eq(count.get_theme_color("font_color"), UiKit.INK_FAINT)
	while str(sim.view()["tracking"][0]["status"]) != "Overdue":
		sim.end_day()
	main.refresh()
	assert_eq(count.get_theme_color("font_color"), UiKit.INK_DANGER, "red once overdue")
	(main.desk_view.tracking_book as BaseButton).pressed.emit()
	assert_true(main.tracking_book.visible, "the book opens")
	assert_not_null(main.tracking_book.find_child("Missing_%d" % party_id, true, false), "with Mark missing in its row")


func test_the_calendar_shows_the_examiner_only_while_a_visit_is_announced() -> void:
	_start()
	assert_false(_label(main.desk_view.calendar, "Examiner").visible, "no visit announced")
	main.free()
	_start({"examiner.months_between": 1})
	var examiner := _label(main.desk_view.calendar, "Examiner")
	assert_true(examiner.visible)
	assert_eq(examiner.text, "Examiner, days 24 to 28")
	var rings := main.desk_view.calendar.find_child("Days", true, false).get_children().filter(
		func(node: Node) -> bool: return node is TextureRect)
	assert_eq(rings.size(), 5, "her five days ringed in red")
	assert_string_contains(main.desk_view.calendar.tooltip_text, "Nominations close on day")


func test_the_bed_board_follows_the_beds() -> void:
	_start()
	var pegs := main.desk_view.bed_board.find_child("Pegs", true, false)
	assert_eq(pegs.get_child_count(), int(main.sim.view()["infirmary"]["bed_count"]), "a peg for each bed")
	var id := str(main.sim.view()["hall"][0]["id"])
	var ribs := I.from_quest(main.sim, id, "cracked_ribs")
	main.sim.treat(id, int(ribs["uid"]), "care")
	main.refresh()
	assert_eq((pegs.get_child(0) as TextureRect).texture, DeskArt.peg(true), "the first bed is taken")
	assert_eq((pegs.get_child(1) as TextureRect).texture, DeskArt.peg(false), "the second is free")
	assert_string_contains(main.desk_view.bed_board.tooltip_text, "Bed 1: %s" % main.sim.find_adventurer(id).name)
	(main.desk_view.bed_board as BaseButton).pressed.emit()
	assert_true(main.infirmary_dialog.visible, "the bed board opens the Infirmary")


func test_an_exam_slip_shows_for_an_open_run_opens_it_and_goes_when_it_ends() -> void:
	_start({"exams.base": 1000, "exams.chance_max": 100})
	assert_eq(main.desk_view.exam_slips.get_child_count(), 0, "no exams open")
	var id := ""
	for adventurer: Dictionary in main.sim.view()["hall"]:
		if adventurer["available"]:
			id = str(adventurer["id"])
	var run_id := int(main.sim.order_exam(id, "D")["run"]["id"])
	main.refresh()
	var slip := main.desk_view.find_child("OpenExam_%d" % run_id, true, false) as BaseButton
	assert_not_null(slip, "a slip for the run")
	assert_string_contains(_label(slip, "SlipText").text, main.sim.find_adventurer(id).name)
	slip.pressed.emit()
	assert_true(main.exam_dialog.visible, "the slip opens the exam")
	for i: int in range(40):
		if main.exam_dialog.find_child("Move_hold", true, false) == null:
			break
		(main.exam_dialog.find_child("Move_hold", true, false) as BaseButton).pressed.emit()
	main.refresh()
	await wait_process_frames(2)
	assert_null(main.desk_view.find_child("OpenExam_%d" % run_id, true, false), "the slip goes when the run ends")


func test_the_message_slip_shows_a_refusal_and_is_put_aside() -> void:
	_start()
	assert_false(main.desk_view.message.visible, "nothing to say")
	main._report({"ok": false, "error": "The desk budget cannot cover it."})
	assert_true(main.desk_view.message.visible)
	assert_eq(_label(main.desk_view.message, "MessageText").text, "The desk budget cannot cover it.")
	(main.desk_view.message as BaseButton).pressed.emit()
	assert_false(main.desk_view.message.visible, "a click puts it aside")
	main._report({"ok": true})
	assert_false(main.desk_view.message.visible)


func test_the_stock_ledger_opens_the_armoury_list() -> void:
	_start()
	(main.desk_view.armoury as BaseButton).pressed.emit()
	assert_true(main.armoury_dialog.visible)
	assert_eq((main.armoury_dialog.head.get_child(0) as Label).text, "Stock ledger")


func test_the_day_book_opens_on_todays_lines() -> void:
	_start()
	main._on_end_day()
	while main.notice_dialog.visible:
		main.notice_dialog.close()
	var lines: Array = main.sim.view()["log"]
	assert_eq(_label(main.desk_view.day_book, "LastLine").text, str(lines.back()) if not lines.is_empty() else "Nothing yet today.")
	(main.desk_view.day_book as BaseButton).pressed.emit()
	assert_true(main.day_book.visible)
	var shown: Array = main.day_book.find_children("*", "Label", true, false).map(func(l: Node) -> String: return (l as Label).text)
	for line: Variant in lines:
		assert_has(shown, str(line))


## Every word on the desk comes from sim.view(), or is an object's own name.
func test_no_object_shows_text_not_from_the_view() -> void:
	_start({"examiner.months_between": 1})
	var view := main.sim.view()
	var allowed := {"Tracking book": true, "Day book": true, "Stock ledger": true, "End Day": true, "Summary": true,
		"Empty": true, "": true}
	for day: int in range(1, int(view["days_in_month"]) + 1):
		allowed[str(day)] = true
	for text: String in ["Month %d, Day %d of %d" % [view["month"], view["day_of_month"], view["days_in_month"]],
			"Week %d" % view["week_of_month"], "%d of %d" % [view["completed_this_week"], view["quota"]],
			"Desk %d c" % view["desk_budget"], "Purse\n%d c" % view["purse"], "Day %d" % view["day"],
			"Examiner, days %d to %d" % [view["examiner"]["start_day_of_month"], view["examiner"]["end_day_of_month"]],
			"None away", "%d away" % (view["tracking"] as Array).size()]:
		allowed[text] = true
	var in_store := (view["armoury"] as Array).filter(func(entry: Dictionary) -> bool: return entry["in_store"]).size()
	allowed["%d in store" % in_store] = true
	var log: Array = view["log"]
	allowed[str(log.back()) if not log.is_empty() else "Nothing yet today."] = true
	var desk := main.desk_view
	for object: Control in [desk.calendar, desk.end_day, desk.quota, desk.desk_budget, desk.purse, desk.tray,
			desk.bed_board, desk.exam_slips, desk.tracking_book, desk.day_book, desk.armoury, desk.message]:
		for node: Node in object.find_children("*", "Label", true, false):
			var label := node as Label
			if label.is_visible_in_tree():
				assert_true(allowed.has(label.text), "%s shows \"%s\", from the view" % [object.name, label.text])
