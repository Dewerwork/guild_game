extends GutTest
## The base view, the desk top and under the desk (UXD-1 to UXD-4; DSK-1 to
## DSK-6): the hall takes four fifths of the screen over the lip of the desk;
## the desk top is a look down, and under the desk another; each thing shows
## what it holds as a picture, from sim.view() only, and opens what it opens.
## Nothing in the base view or on the desk top carries printed words: a thing
## is named by its hover, and read by opening it. The moves between the views
## are those of the build brief's table (5.5).

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")
const I := preload("res://tests/test_infirmary.gd")
const DeskArt := preload("res://ui/art/desk_art.gd")
const UiKit := preload("res://ui/ui_kit.gd")
const Picture := preload("res://ui/picture.gd")
const Paper := preload("res://ui/paper/paper.gd")
const DeskView := preload("res://ui/views/desk_view.gd")
const DeskTopView := preload("res://ui/views/desk_top_view.gd")
const ShelfView := preload("res://ui/views/shelf_view.gd")
const HallwayView := preload("res://ui/views/hallway_view.gd")
const View := preload("res://ui/views/view.gd")

var main: Main
## The moves the view manager was asked for, in order (see _record_moves).
var used: Array[String] = []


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


func _key(keycode: Key) -> InputEventKey:
	var key := InputEventKey.new()
	key.keycode = keycode
	key.pressed = true
	return key


func _press_key(keycode: Key) -> void:
	main._input(_key(keycode))
	await wait_process_frames(1)


## Every move becomes a cut that notes its own name, so a test can say which
## move took the screen from one view to the next.
func _record_moves() -> void:
	used.clear()
	main.view_manager.skip_moves = false
	for move: String in main.view_manager.moves.keys():
		main.view_manager.moves[move] = func(old: View, new: View, _seconds: float) -> void:
			used.append(move)
			if old != null:
				old.visible = false
			new.visible = true


## Checks that the screen is now on `view`, taken there by `move` alone.
func _assert_moved(view: String, move: String, why: String) -> void:
	assert_eq(main.view_manager.current(), view, why)
	assert_eq(used, [move] as Array[String], "%s, by %s" % [why, move])
	used.clear()


func _lit_candles() -> int:
	var lit := 0
	for candle: Node in main.desk_view.candles.get_children():
		if candle is TextureRect and (candle as TextureRect).texture == DeskArt.candle(true):
			lit += 1
	return lit


## Every word a paper shows, on any of its pages.
func _texts(paper: Control) -> Array:
	return paper.find_children("*", "Label", true, false).map(func(l: Node) -> String: return (l as Label).text)


func _heading(paper: Control) -> String:
	return (paper.find_child("HeadingText", true, false) as Label).text


## The printed words showing anywhere under `root`, but not under `skip`:
## each "path: text".
func _words_on(root: Control, skip: Node = null) -> Array[String]:
	var out: Array[String] = []
	for node: Node in root.find_children("*", "Control", true, false):
		var control := node as Control
		if not control.is_visible_in_tree() or (skip != null and skip.is_ancestor_of(control)):
			continue
		var text := ""
		if control is Label:
			text = (control as Label).text
		elif control is Button:
			text = (control as Button).text
		elif control is RichTextLabel:
			text = (control as RichTextLabel).get_parsed_text()
		if not text.strip_edges().is_empty():
			out.append("%s: %s" % [root.get_path_to(control), text])
	return out


## Puts away every notice that opens by itself.
func _read_notices() -> void:
	for i: int in range(40):
		if not main.notice_dialog.visible:
			break
		main.notice_dialog.close()
		main._show_next_notice()


## The words on the things of the base view: the wall, the board, the lip
## and what lies on the counter. The people in the hall are not desk things.
func _base_words() -> Array[String]:
	var desk := main.desk_view
	var out := _words_on(desk, desk.hall)
	out.append_array(_words_on(desk.hall.board_slot))
	out.append_array(_words_on(desk.find_child("CounterThings", true, false) as Control))
	return out


func _named(object: Control, where: String) -> void:
	assert_false(object.tooltip_text.is_empty(), "%s is named on hover (%s)" % [object.name, where])
	assert_lte(object.tooltip_text.length(), 40, "%s: a short name" % object.name)
	assert_false(object.tooltip_text.contains("\n"), "%s: on one line" % object.name)


# --- The base view ----------------------------------------------------------------


func test_the_hall_is_at_least_three_quarters_of_the_visible_height() -> void:
	_start()
	await wait_process_frames(2)
	assert_eq(main.view_manager.current(), "desk", "the game opens on the base view")
	for size: Vector2 in [Vector2(1920, 1080), Vector2(1920, 1200), Vector2(2560, 1080)]:
		var shown := Picture.visible_rect_for(size)
		var hall_height := DeskView.LIP_TOP - shown.position.y
		assert_gte(hall_height / shown.size.y, 0.75, "the hall at %s" % size)
		assert_almost_eq(shown.end.y, Picture.BASE.y, 0.5, "the lip keeps the bottom edge at %s" % size)
	assert_almost_eq(float(DeskView.LIP_TOP) / Picture.BASE.y, 0.8, 0.005, "four fifths at 1920 by 1080")
	var hall := main.desk_view.hall
	assert_lte(hall.position.y, 0.0, "the hall starts at the top of the stage, or above it for a taller window")
	assert_almost_eq(hall.position.y + hall.size.y, float(DeskView.LIP_TOP), 0.5, "and ends where the lip begins")
	var lip := main.desk_view.lip
	assert_eq(lip.name, "DeskLip")
	assert_gte(lip.get_global_rect().position.y, main.desk_view.global_position.y + DeskView.LIP_TOP, "the lip lies under the hall")
	assert_lte(lip.get_global_rect().end.y, main.desk_view.global_position.y + Picture.BASE.y)


func test_the_base_view_holds_the_hall_and_only_the_lip_of_the_desk() -> void:
	_start()
	await wait_process_frames(2)
	var desk := main.desk_view
	assert_true(desk.is_ancestor_of(desk.hall), "the hall")
	assert_true(desk.hall.is_ancestor_of(desk.board), "the board hangs in the hall")
	for object: Control in [desk.calendar, desk.quota]:
		assert_lt(object.position.y + object.size.y, DeskView.LIP_TOP * 0.6, "%s hangs on the hall's back wall" % object.name)
	for object: Control in [desk.end_day, desk.candles]:
		assert_gte(object.position.y, float(DeskView.LIP_TOP), "%s stands on the lip" % object.name)
	assert_lt(desk.end_day.position.x, desk.candles.position.x, "the snuffer left of the candles")
	assert_true(main.stamp_rack.visible, "the stamp rack is in reach")
	assert_gt(main.stamp_rack.get_global_rect().get_center().x, main.global_position.x + Picture.BASE.x / 2.0, "at the right")
	assert_false(desk.waiting_form.visible, "no form waits until people are called over for one")
	# Everything else that was on the desk is on the desk top, or under it.
	for gone: String in ["MorningTray", "SlipTray", "Spike", "Crate", "TrackingBook", "DayBook", "Armoury", "DeskBudget", "Purse",
			"Message", "ExamsToday"]:
		assert_null(desk.find_child(gone, true, false), "%s is not in the base view" % gone)
	for object: Control in [desk.calendar, desk.quota, desk.end_day, desk.candles, desk.lip]:
		_named(object, "the base view")


func test_each_readout_matches_the_view() -> void:
	_start()
	await wait_process_frames(2)
	var view := main.sim.view()
	var desk := main.desk_view
	# The base view shows them as pictures: a mark for each day, today's in red.
	var days := desk.calendar.find_child("Days", true, false)
	var marks := days.get_children().filter(func(node: Node) -> bool: return node is ColorRect)
	assert_eq(marks.size(), int(view["days_in_month"]), "a mark for each day of the month")
	assert_eq((days.get_node("Day_%d" % int(view["day_of_month"])) as ColorRect).color, UiKit.STAMP_RED, "today's in red")
	assert_eq(desk.quota.find_child("Tally", true, false).get_child_count(), ceili(int(view["completed_this_week"]) / 5.0),
		"chalk marks in fives for the quests done")
	assert_eq(_lit_candles(), int(view["slots_left"]))
	# The words are on what each opens.
	(desk.calendar as BaseButton).pressed.emit()
	assert_true(main.notice_dialog.visible, "the calendar is read close")
	assert_eq(_heading(main.notice_dialog), "The calendar")
	assert_has(_texts(main.notice_dialog), "Month %d, day %d of %d" % [view["month"], view["day_of_month"], view["days_in_month"]])
	assert_has(_texts(main.notice_dialog), "Week %d" % view["week_of_month"])
	main.notice_dialog.put_away()
	(desk.quota as BaseButton).pressed.emit()
	assert_eq(_heading(main.notice_dialog), "The tally slate")
	assert_has(_texts(main.notice_dialog), "Quests completed this week: %d" % view["completed_this_week"])
	assert_has(_texts(main.notice_dialog), "The week's quota: %d" % view["quota"])
	main.notice_dialog.put_away()
	# Under the desk: the cash box and the pouch show no figure until opened.
	await main.go_to_shelf()
	var shelf := main.shelf_view
	for object: Control in [shelf.desk_budget, shelf.purse, shelf.tracking_book, shelf.day_book, shelf.armoury]:
		assert_eq(object.find_children("*", "Label", true, false).size(), 0, "%s shows no figure" % object.name)
		_named(object, "under the desk")
	(shelf.desk_budget as BaseButton).pressed.emit()
	assert_true(main.cash_ledger.visible, "the cash box opens as a ledger page")
	assert_eq((main.cash_ledger.find_child("DeskBudget", true, false) as Label).text, "%d copper" % view["desk_budget"])
	main.cash_ledger.put_away()
	(shelf.purse as BaseButton).pressed.emit()
	assert_eq(_heading(main.notice_dialog), "The coin pouch")
	assert_has(_texts(main.notice_dialog), "Your purse: %d c" % view["purse"])
	main.notice_dialog.put_away()
	(shelf.armoury as BaseButton).pressed.emit()
	await wait_process_frames(1)
	var in_store := (view["armoury"] as Array).filter(func(entry: Dictionary) -> bool: return entry["in_store"]).size()
	assert_has(_texts(main.armoury_dialog), "%d in store, %d out." % [in_store, (view["armoury"] as Array).size() - in_store])
	main.armoury_dialog.put_away()
	await main.go_to_shelf()
	(shelf.day_book as BaseButton).pressed.emit()
	await wait_process_frames(1)
	assert_eq(_heading(main.day_book), "Day book  ·  day %d" % view["day"])
	main.day_book.put_away()
	var top := main.desk_top_view
	for object: Control in [top.tray, top.slip_tray, top.spike, top.crate]:
		_named(object, "the desk top")


func test_the_candles_follow_the_slots_and_the_snuffer_ends_the_day() -> void:
	_start()
	var slots := int(main.sim.view()["slots_left"])
	assert_eq(main.desk_view.candles.get_child_count(), int(main.sim.view()["slots_per_day"]), "a candle for each slot")
	main._on_assess(str(main.sim.view()["hall"][0]["id"]), "")
	assert_eq(_lit_candles(), slots - 1, "a stamp burns one down")
	assert_not_null(main.desk_view.find_child("Smoke", true, false), "with a puff of smoke")
	main.infirmary_paper.close()
	var day := main.sim.calendar.day
	(main.desk_view.end_day as BaseButton).pressed.emit()
	assert_eq(main.sim.calendar.day, day + 1, "the snuffer ends the day")
	assert_eq(_lit_candles(), int(main.sim.view()["slots_per_day"]), "and the morning brings new candles")


func test_the_calendar_shows_the_examiner_only_while_a_visit_is_announced() -> void:
	_start()
	var days := main.desk_view.calendar.find_child("Days", true, false)
	assert_eq(days.get_children().filter(func(node: Node) -> bool: return node is TextureRect).size(), 0, "no visit announced")
	main.open_calendar()
	assert_false(_texts(main.notice_dialog).any(func(text: String) -> bool: return text.contains("visits on days")), "nor written")
	main.notice_dialog.put_away()
	main.free()
	_start({"examiner.months_between": 1})
	days = main.desk_view.calendar.find_child("Days", true, false)
	var rings := days.get_children().filter(func(node: Node) -> bool: return node is TextureRect)
	assert_eq(rings.size(), 7, "her seven days ringed in red")
	for day: int in range(22, 29):
		assert_not_null(days.get_node_or_null("Ring_%d" % day), "day %d is ringed" % day)
	assert_eq(main.desk_view.calendar.find_children("*", "Label", true, false).size(), 0, "no printed sentence on it")
	assert_eq(main.desk_view.calendar.tooltip_text, "The calendar", "its hover only names it")
	# The words are on the notice page it opens.
	(main.desk_view.calendar as BaseButton).pressed.emit()
	var examiner: Dictionary = main.sim.view()["examiner"]
	assert_has(_texts(main.notice_dialog), "%s visits on days 22 to 28." % examiner["name"])
	assert_true(_texts(main.notice_dialog).any(func(text: String) -> bool: return text.contains("Nominations close on day")))


func test_the_calendar_says_where_an_exam_is_and_the_line_goes_when_it_ends() -> void:
	_start({"exams.base": 1000, "exams.chance_max": 100})
	var today := func() -> Array:
		main.open_calendar()
		var lines := _texts(main.notice_dialog).filter(func(text: String) -> bool: return text.begins_with("Today:"))
		main.notice_dialog.put_away()
		return lines
	assert_eq(today.call(), [], "no exams open")
	assert_null(main.desk_view.find_child("ExamsToday", true, false), "nothing is printed in the base view")
	assert_null(main.desk_top_view.find_child("ExamsToday", true, false), "nor on the desk top")
	var id := ""
	for adventurer: Dictionary in main.sim.view()["hall"]:
		if adventurer["available"]:
			id = str(adventurer["id"])
	var run_id := int(main.sim.order_exam(id, "D")["run"]["id"])
	main.refresh()
	var lines: Array = today.call()
	assert_eq(lines.size(), 1)
	assert_string_contains(str(lines[0]), main.sim.find_adventurer(id).name.get_slice(" ", 0))
	assert_string_contains(str(lines[0]), "the yard", "the D exam is held in the yard")
	await main._open_exam(run_id, {})
	assert_eq(main.view_manager.current(), "training_yard", "the exam is played in its room")
	for i: int in range(40):
		if main.sim.find_run(run_id) == null or not main.sim.find_run(run_id).is_open():
			break
		main._on_exam_move(run_id, "hold")
	assert_false(main.sim.find_run(run_id).is_open(), "played to the end")
	main._close_exam()
	await main.view_manager.go("desk")
	main.refresh()
	_read_notices()
	assert_eq(today.call(), [], "the line goes when the run ends")


func test_the_infirmary_shows_who_is_in_each_bed_and_its_door_a_lamp() -> void:
	_start()
	var id := str(main.sim.view()["hall"][0]["id"])
	var ribs := I.from_quest(main.sim, id, "cracked_ribs")
	main.sim.treat(id, int(ribs["uid"]), "care")
	main.refresh()
	# The door's hover is a short name now; what the door shows is its state (HAL-7).
	assert_string_contains(str(HallwayView.door_state("infirmary", main.sim.view()).get("text", "")), "A lamp is lit outside", "HAL-7")
	_named(main.hallway_view.door_for("infirmary"), "the hallway")
	await main._on_infirmary()
	assert_eq(main.view_manager.current(), "infirmary")
	var bed := main.infirmary_view.bed_for(id)
	assert_not_null(bed, "they lie in a bed")
	assert_string_contains(bed.tooltip_text, main.sim.find_adventurer(id).name.left(39))
	_named(bed, "the infirmary")


func test_a_refusal_with_nobody_to_say_it_is_the_clerks_bubble_and_is_put_aside() -> void:
	_start()
	assert_null(main.desk_view.find_child("Message", true, false), "the message slip is gone from the desk (UX-B5)")
	assert_false(main.message.visible, "nothing to say")
	main._report({"ok": false, "error": "The desk budget cannot cover it."})
	assert_true(main.message.visible)
	assert_eq((main.message.find_child("MessageText", true, false) as Label).text, "The desk budget cannot cover it.")
	await wait_process_frames(2)
	assert_gt(main.message.get_global_rect().get_center().x, main.global_position.x + Picture.BASE.x / 2.0, "at the right edge")
	assert_lte(main.message.get_global_rect().end.y, main.stamp_rack.get_global_rect().position.y + 1.0, "above the stamp rack")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.global_position = main.message.get_global_rect().get_center()
	click.position = click.global_position
	assert_eq(main.message.mouse_filter, Control.MOUSE_FILTER_IGNORE, "it never takes the click from what lies under it")
	main._input(click)
	assert_false(main.message.visible, "a click puts it aside")
	main._report({"ok": true})
	assert_false(main.message.visible)
	# The base view's own word goes the same way.
	main.desk_view.show_message("The campaign is over.")
	assert_true(main.message.visible, "the view's message is said by Main")
	assert_eq(main.desk_view.last_message, "The campaign is over.")


# --- The desk top -----------------------------------------------------------------


func test_the_desk_top_holds_the_trays_the_spike_and_the_crate() -> void:
	_start()
	await wait_process_frames(2)
	var top := main.desk_top_view
	assert_false(top.visible, "not seen from the base view")
	(main.desk_view.lip as BaseButton).pressed.emit()
	await wait_process_frames(1)
	assert_eq(main.view_manager.current(), "desk_top", "a click on the lip looks down")
	assert_true(top.visible)
	assert_false(main.desk_view.visible)
	for object: Control in [top.tray, top.slip_tray, top.spike, top.crate]:
		assert_true(object.is_visible_in_tree(), "%s is on the desk top" % object.name)
		assert_true(Rect2(Vector2.ZERO, Picture.BASE).encloses(Rect2(object.position, object.size)), "%s lies on the stage" % object.name)
	assert_true(main.stamp_rack.visible, "the stamps are in reach here too")
	for gone: String in ["Calendar", "Quota", "Candles", "EndDay", "TrackingBook", "DayBook", "Armoury", "DeskBudget", "Purse"]:
		assert_null(top.find_child(gone, true, false), "%s is not on the desk top" % gone)


func test_the_tray_shows_a_stack_of_the_papers_in_it() -> void:
	_start()
	var top := main.desk_top_view
	assert_eq(top.tray_papers, 0)
	assert_eq(top.tray.picture.texture, DeskArt.tray(DeskTopView.TRAY_SIZE.x, DeskTopView.TRAY_SIZE.y, 0), "an empty tray")
	for i: int in range(7):
		main._on_end_day()
		_read_notices()
	assert_eq(top.tray_papers, 1, "the week's summary is kept to read again")
	assert_eq(top.tray.picture.texture, DeskArt.tray(DeskTopView.TRAY_SIZE.x, DeskTopView.TRAY_SIZE.y, 1), "one paper in the stack")
	assert_ne(DeskArt.tray(DeskTopView.TRAY_SIZE.x, DeskTopView.TRAY_SIZE.y, 1), DeskArt.tray(DeskTopView.TRAY_SIZE.x, DeskTopView.TRAY_SIZE.y, 0))
	assert_eq(top.tray.find_children("*", "Label", true, false).size(), 0, "no count is printed on it")
	await main.go_to_desk_top()
	(top.tray as BaseButton).pressed.emit()
	assert_true(main.notice_dialog.visible, "the tray opens it")
	assert_string_contains(_heading(main.notice_dialog), "week 1 summary")


func test_slips_in_the_tray_are_small_papers_with_their_rating_and_pile() -> void:
	_start()
	await main.go_to_desk_top()
	var top := main.desk_top_view
	var rows: Array = []
	for i: int in range(3):
		rows.append({"id": "q%d" % i, "title": "Rats in the cellar %d" % i, "rating": "DEF"[i]})
	top.show_desk_slips(rows)
	await wait_process_frames(2)
	var clicked: Array = []
	top.slip_clicked.connect(func(id: String, _around: Rect2) -> void: clicked.append(id))
	for i: int in range(3):
		var slip := top.find_child("DeskSlip_q%d" % i, true, false) as BaseButton
		assert_not_null(slip, "slip %d lies in the tray" % i)
		assert_eq(slip.tooltip_text, "Rats in the cellar %d" % i, "named on hover")
		assert_eq(str(slip.find_child("Rating", true, false).get("letter")), "DEF"[i], "showing its rating stamp")
		assert_eq(slip.find_children("*", "Label", true, false).size(), 0, "and no printed words")
		slip.pressed.emit()
	assert_eq(clicked, ["q0", "q1", "q2"], "each can be clicked")
	# Past what fits they pile, never "+3 more" (UX-B4).
	rows.clear()
	for i: int in range(14):
		rows.append({"id": "p%d" % i, "title": "A very long title for a quest slip, number %d of them" % i, "rating": "F"})
	top.show_desk_slips(rows)
	await wait_process_frames(2)
	var tray_rect := top.slip_tray.get_global_rect()
	var last_x := -INF
	for i: int in range(14):
		var slip := top.find_child("DeskSlip_p%d" % i, true, false) as Control
		assert_not_null(slip, "slip %d is there, in the pile" % i)
		if slip == null:
			continue
		assert_lte(slip.tooltip_text.length(), 40)
		assert_gte(slip.get_global_rect().position.x, tray_rect.position.x, "inside the tray")
		assert_lte(slip.get_global_rect().end.x, tray_rect.end.x + 0.5, "slip %d stays inside the tray" % i)
		assert_gt(slip.get_global_rect().position.x, last_x, "each a little further along")
		last_x = slip.get_global_rect().position.x
	assert_eq(_words_on(top), [] as Array[String], "nothing says how many more")


func test_things_on_the_desk_are_pictures_and_pile() -> void:
	_start()
	await main.go_to_desk_top()
	var top := main.desk_top_view
	var rows: Array = []
	for i: int in range(60):
		rows.append({"uid": 900 + i, "item": "rope", "name": "A coil of good hempen rope, number %d of the lot" % i, "wear": "sound",
			"in_store": true, "room": "desk"})
	rows.append({"uid": 2000, "item": "rope", "name": "Rope in the armoury", "wear": "sound", "in_store": true, "room": "armoury"})
	top.show_things(rows, [900])
	await wait_process_frames(2)
	assert_null(top.find_child("DeskThing_2000", true, false), "only what lies on the desk")
	var place := Rect2(top.global_position + DeskTopView.THINGS.position, DeskTopView.THINGS.size).grow(1.0)
	var picked: Array = []
	top.thing_clicked.connect(func(uid: int) -> void: picked.append(uid))
	for i: int in range(60):
		var thing := top.find_child("DeskThing_%d" % (900 + i), true, false) as Button
		assert_not_null(thing, "thing %d lies on the desk" % i)
		if thing == null:
			continue
		assert_eq(thing.text, "", "a picture only")
		assert_not_null(thing.icon)
		assert_lte(thing.tooltip_text.length(), 40, "named on hover, briefly")
		assert_true(place.encloses(thing.get_global_rect()), "thing %d is in its place on the desk: %s" % [i, thing.get_global_rect()])
	(top.find_child("DeskThing_901", true, false) as Button).pressed.emit()
	assert_eq(picked, [901], "a click picks it up")
	assert_eq(top.crate.picture.texture, DeskArt.crate(true), "the crate shows there is something to take")
	assert_eq(_words_on(top), [] as Array[String], "no words, and no count of what does not fit")
	top.show_things([], [])
	assert_eq(top.crate.picture.texture, DeskArt.crate(false))


func test_the_spike_shows_its_slips_and_fans_them_out_to_read() -> void:
	_start()
	await main.go_to_desk_top()
	var top := main.desk_top_view
	top.show_spike(["Rats in the cellar", "A lost goat"])
	assert_eq(top.spike.picture.texture, DeskArt.spike(2), "two slips on the spike")
	assert_false(top.is_spike_fanned())
	assert_eq(_words_on(top), [] as Array[String], "nothing to read until it is fanned")
	(top.spike as BaseButton).pressed.emit()
	assert_true(top.is_spike_fanned(), "a click fans them out")
	assert_eq(top.find_child("SpikeFan", true, false).get_child_count(), 2)
	await main.go_to_shelf()
	assert_false(top.is_spike_fanned(), "gathered again on looking away")


## Nothing in the base view or on the desk top carries printed words (UX-B2):
## no label and no button with text. What a thing is called is its hover.
func test_nothing_in_the_base_view_or_on_the_desk_top_carries_text() -> void:
	_start({"examiner.months_between": 1})
	await wait_process_frames(3)
	assert_eq(_base_words(), [] as Array[String], "the base view, the examiner announced")
	for object: Control in [main.desk_view.calendar, main.desk_view.quota, main.desk_view.end_day, main.desk_view.candles,
			main.desk_view.lip, main.desk_view.waiting_form, main.desk_view.board]:
		assert_eq(object.find_children("*", "Label", true, false).size(), 0, "%s has no label at all" % object.name)
		if object is Button:
			assert_eq((object as Button).text, "", "%s has no caption" % object.name)
	await main.go_to_desk_top()
	await wait_process_frames(2)
	assert_eq(_words_on(main.desk_top_view), [] as Array[String], "the desk top")
	await main.view_manager.go("desk")
	# A week on: the tally chalked, candles burnt, slips about, the tray full.
	for i: int in range(8):
		main._on_end_day()
		_read_notices()
	main.refresh()
	await wait_process_frames(3)
	assert_eq(main.view_manager.current(), "desk")
	assert_eq(_base_words(), [] as Array[String], "the base view, a week on")
	main.desk_view.show_waiting_form(true)
	main.desk_view.show_things([{"uid": 7, "item": "rope", "name": "A coil of rope", "wear": "sound", "in_store": true, "room": "counter"}])
	assert_not_null(main.desk_view.find_child("CounterThing_7", true, false), "a thing left on the counter")
	assert_eq(_base_words(), [] as Array[String], "with a form waiting on the lip and a thing on the counter")
	main.desk_view.show_waiting_form(false)
	await main.go_to_desk_top()
	await wait_process_frames(2)
	assert_eq(_words_on(main.desk_top_view), [] as Array[String], "the desk top, a week on")
	for view: Control in [main.desk_view, main.desk_top_view]:
		for node: Node in view.find_children("*", "Control", true, false):
			var tip := (node as Control).tooltip_text
			assert_true(tip.length() <= 40 and not tip.contains("\n"), "%s: \"%s\" is a short name" % [node.name, tip])


# --- Under the desk ---------------------------------------------------------------


func test_under_the_desk_are_the_books_the_cash_box_and_the_pouch() -> void:
	_start()
	await main.go_to_shelf()
	var shelf := main.shelf_view
	assert_eq(main.view_manager.current(), "shelf")
	for object: Control in [shelf.tracking_book, shelf.day_book, shelf.armoury, shelf.desk_budget, shelf.purse]:
		assert_true(object.is_visible_in_tree(), "%s is under the desk" % object.name)
		assert_true(shelf.is_ancestor_of(object))
	assert_not_null(shelf.find_child("BookDrawer", true, false), "the books lie in a drawer")
	assert_not_null(shelf.find_child("Shelf_roster", true, false), "beside the file shelf")
	assert_false(main.stamp_rack.visible, "the stamp rack stays on the desk")
	# Neither shows a figure until opened (UXD-4).
	var view := main.sim.view()
	for word: String in _words_on(shelf):
		assert_false(word.contains("%d c" % int(view["desk_budget"])) or word.contains("copper"), "no budget in sight: %s" % word)
	(shelf.desk_budget as BaseButton).pressed.emit()
	assert_true(main.cash_ledger.visible)
	assert_eq(main.cash_ledger.name, "CashBox")
	assert_eq(_heading(main.cash_ledger), "The cash box")
	assert_has(_texts(main.cash_ledger), "Nothing in or out yet.", "nothing has moved this week")
	assert_eq(main.view_manager.current(), "shelf", "read where it stands")
	await _press_key(KEY_ESCAPE)
	assert_false(main.cash_ledger.visible, "Esc puts it away first")
	assert_eq(main.view_manager.current(), "shelf")
	(shelf.purse as BaseButton).pressed.emit()
	assert_true(main.notice_dialog.visible, "the pouch opens a small notice page")
	assert_true(_texts(main.notice_dialog).any(func(text: String) -> bool: return text.begins_with("Commission earned this week:")))


func test_the_cash_box_lists_what_came_in_and_went_out_this_week() -> void:
	_start()
	main.refresh()
	var before := int(main.sim.view()["desk_budget"])
	main._note_money({"week": int(main.sim.view()["week"]), "day": int(main.sim.view()["day"]), "desk_budget": before - 7,
		"purse": int(main.sim.view()["purse"])})
	main.open_cash_box()
	assert_has(_texts(main.cash_ledger), "Day %d: -7 c, leaving %d c" % [int(main.sim.view()["day"]), before - 7])


func test_the_ribbon_goes_red_when_a_party_is_overdue() -> void:
	_start()
	var sim := H.single_quest_sim({}, [H.adventurer("a1", "Rogue", "F")])
	main.use_simulation(sim)
	var party_id := H.post_and_dispatch(sim, ["a1"], -70)
	main.refresh()
	await main.go_to_shelf()
	var book := main.shelf_view.tracking_book
	var plain := DeskArt.book(ShelfView.BOOK.x, ShelfView.BOOK.y, "red", false)
	var ribboned := DeskArt.book(ShelfView.BOOK.x, ShelfView.BOOK.y, "red", true)
	assert_ne(plain, ribboned)
	assert_eq(book.picture.texture, plain, "a party away and in time: no ribbon")
	assert_eq(book.find_children("*", "Label", true, false).size(), 0, "and no count on the cover")
	for i: int in range(200):
		if str(sim.view()["tracking"][0]["status"]) == "Overdue":
			break
		sim.end_day()
	main.refresh()
	assert_eq(book.picture.texture, ribboned, "red once overdue")
	(book as BaseButton).pressed.emit()
	await wait_process_frames(1)
	assert_eq(main.view_manager.current(), "desk_top", "the view goes up to the desk top")
	assert_true(main.tracking_book.visible, "where the book lies open")
	assert_has(_texts(main.tracking_book), "Overdue")
	assert_not_null(main.tracking_book.find_child("Missing_%d" % party_id, true, false), "with Mark missing in its row")


func test_the_stock_ledger_opens_the_armoury_list() -> void:
	_start()
	await main.go_to_shelf()
	(main.shelf_view.armoury as BaseButton).pressed.emit()
	await wait_process_frames(1)
	assert_eq(main.view_manager.current(), "desk_top", "taken from the drawer, it lies on the desk top")
	assert_true(main.armoury_dialog.visible)
	assert_eq(_heading(main.armoury_dialog), "Stock ledger")
	await _press_key(KEY_ESCAPE)
	assert_false(main.armoury_dialog.visible, "Esc puts it away")
	await wait_process_frames(2)
	assert_eq(main.view_manager.current(), "shelf", "and the view goes back under the desk, where it was taken from")


func test_the_day_book_opens_on_todays_lines() -> void:
	_start()
	main._on_end_day()
	_read_notices()
	var lines: Array = main.sim.view()["log"]
	await main.go_to_shelf()
	assert_eq(main.shelf_view.day_book.find_children("*", "Label", true, false).size(), 0, "its cover shows no line")
	(main.shelf_view.day_book as BaseButton).pressed.emit()
	await wait_process_frames(1)
	assert_eq(main.view_manager.current(), "desk_top")
	assert_true(main.day_book.visible)
	var shown := _texts(main.day_book)
	if lines.is_empty():
		assert_has(shown, "Nothing yet today.")
	for line: Variant in lines:
		assert_has(shown, str(line))
	main.day_book.lay_out()
	assert_eq(main.day_book.page, main.day_book.page_count() - 1, "open at the newest lines")


# --- Moving between the views (the brief's table, 5.5) ----------------------------


func test_down_and_up_step_between_the_base_view_the_desk_top_and_under_the_desk() -> void:
	_start()
	await wait_process_frames(2)
	_record_moves()
	await _press_key(KEY_DOWN)
	_assert_moved("desk_top", "tilt_down", "down from the base view")
	await _press_key(KEY_DOWN)
	_assert_moved("shelf", "tilt_down", "down again, under the desk")
	await _press_key(KEY_DOWN)
	assert_eq(main.view_manager.current(), "shelf", "there is nothing lower")
	assert_eq(used, [] as Array[String])
	await _press_key(KEY_UP)
	_assert_moved("desk_top", "tilt_up", "up from under the desk")
	await _press_key(KEY_UP)
	_assert_moved("desk", "tilt_up", "up from the desk top")
	await _press_key(KEY_UP)
	assert_eq(main.view_manager.current(), "desk", "there is nothing higher")
	assert_eq(used, [] as Array[String])
	# Esc steps back the same way, a step at a time.
	await _press_key(KEY_DOWN)
	await _press_key(KEY_DOWN)
	used.clear()
	await _press_key(KEY_ESCAPE)
	_assert_moved("desk_top", "tilt_up", "Esc from under the desk")
	await _press_key(KEY_ESCAPE)
	_assert_moved("desk", "tilt_up", "Esc from the desk top")
	await _press_key(KEY_ESCAPE)
	assert_eq(main.view_manager.current(), "desk", "from the base view there is nowhere to go")
	assert_eq(used, [] as Array[String])


func test_the_desk_lip_looks_down_at_the_desk_top() -> void:
	_start()
	await wait_process_frames(2)
	_record_moves()
	(main.desk_view.lip as BaseButton).pressed.emit()
	await wait_process_frames(1)
	_assert_moved("desk_top", "tilt_down", "a click on the lip")
	assert_eq(main.desk_top_view.back_to, "desk")
	assert_eq(main.desk_top_view.back_move, "tilt_up")
	assert_eq(main.shelf_view.back_to, "desk_top", "under the desk steps back to the desk top")
	assert_eq(main.shelf_view.back_move, "tilt_up")


func test_the_board_is_a_push_in_and_back_a_pull_out() -> void:
	_start()
	await wait_process_frames(2)
	_record_moves()
	main.desk_view.board.pressed.emit()
	await wait_process_frames(1)
	_assert_moved("board", "push_in", "a click on the board in the hall")
	await _press_key(KEY_ESCAPE)
	_assert_moved("desk", "pull_out", "Esc from the board")


func test_left_and_right_swing_to_the_hallway() -> void:
	_start()
	await wait_process_frames(2)
	_record_moves()
	await _press_key(KEY_RIGHT)
	_assert_moved("hallway", "swing", "the right arrow")
	await _press_key(KEY_ESCAPE)
	_assert_moved("desk", "swing_left", "back the other way")
	await _press_key(KEY_LEFT)
	_assert_moved("hallway", "swing_left", "the left arrow")
	await _press_key(KEY_DOWN)
	_assert_moved("desk", "swing", "and back")
	# Only the base view turns to the hallway.
	await _press_key(KEY_DOWN)
	used.clear()
	await _press_key(KEY_RIGHT)
	assert_eq(main.view_manager.current(), "desk_top", "not from the desk top")
	assert_eq(used, [] as Array[String])


## Turning to someone is the push in about where they stand ("face"), and
## turning back the pull out ("turn_away"), to where the talk was entered.
func test_talking_turns_to_the_talk_view_and_back_to_where_it_began() -> void:
	_start()
	main.use_simulation(H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D", {"name": "Hal Brenner"})]))
	await wait_process_frames(2)
	_record_moves()
	main._on_talk("a1")
	await wait_process_frames(1)
	_assert_moved("talk", "face", "Talk, from the base view")
	assert_eq(main.talk_view.back_to, "desk")
	await _press_key(KEY_ESCAPE)
	await wait_process_frames(1)
	_assert_moved("desk", "turn_away", "Esc, back to the base view")
	assert_true(main.counter().is_empty(), "the dealing is over")
	# From a room, the talk comes back to the room.
	await main.view_manager.go("hallway")
	main.enter_room("infirmary")
	await wait_process_frames(2)
	if main.view_manager.current() == "talk":
		main._put_aside()
		await wait_process_frames(2)
	assert_eq(main.view_manager.current(), "infirmary")
	used.clear()
	var staff_id := str(main.sim.view()["rooms"]["infirmary"]["staff"]["id"])
	main.talk_to_staff(staff_id)
	await wait_process_frames(1)
	_assert_moved("talk", "face", "Talk, in a room")
	assert_eq(main.talk_view.back_to, "infirmary")
	main.leave_counter()
	await wait_process_frames(1)
	_assert_moved("infirmary", "turn_away", "the dealing ending, back to the room")


func test_someone_stepping_up_with_business_turns_to_the_talk_view() -> void:
	_start()
	main.use_simulation(H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D", {"name": "Hal Brenner"})]))
	await wait_process_frames(2)
	_record_moves()
	main.skip_moves = false
	main.view_manager.skip_moves = false
	main._on_talk("a1")
	assert_eq(main.view_manager.current(), "desk", "not until they are at the counter")
	assert_eq(used, [] as Array[String])
	await wait_for_signal(main.hall.talker_arrived, 8.0)
	await wait_process_frames(2)
	_assert_moved("talk", "face", "on arriving")
	main.skip_moves = true
	main.view_manager.skip_moves = false
	main.leave_counter()
	await wait_process_frames(1)
	_assert_moved("desk", "turn_away", "and away when it ends")


func test_the_bell_rings_on_the_desk_top_under_the_desk_and_in_the_hallway() -> void:
	_start()
	await wait_process_frames(2)
	main.refresh()
	assert_false(main._at_counter.is_empty(), "someone is at the counter this morning")
	main._at_counter = {}
	main.refresh()
	assert_false(main.bell_mark.visible, "in the base view the clerk sees them come")
	for view: String in ["desk_top", "shelf", "hallway"]:
		await main.view_manager.go(view)
		assert_false(main.bell_mark.visible, "%s: nobody new" % view)
		main._at_counter = {}
		main.refresh()
		assert_true(main.bell_mark.visible, "%s: the bell rings (SCR-8)" % view)
		await main.view_manager.go("desk")
		assert_false(main.bell_mark.visible, "gone once the clerk is back")
