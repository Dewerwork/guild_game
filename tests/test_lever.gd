extends GutTest
## The lever and the hatch (desk build brief DS5; DR-26 to DR-31, DR-34,
## DB-9, DB-10, DB-13): three stops engraved on a brass plate, moved by the
## handle, a click on a stop or the keys D, R and A; a stop whose switch is
## off is pinned. A kit comes up through the hatch with the view leaned in,
## kit to kit the view stays leaned in and the book's place stays up, and
## Desk takes the kit down, shuts the hatch and levels the view. Before the
## hatch opens, whatever lies on it is pushed off to the sides, and nothing
## pushed joins anything (rule 3).

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")
const DeskView := preload("res://ui/views/desk_view.gd")
const Lever := preload("res://ui/desk/lever.gd")
const KitArt := preload("res://ui/art/kit_art.gd")

const ON := {"resolution.puzzle": true, "items.enchant": true, "items.reading": true}
const BOTH := {"resolution.puzzle": true, "items.enchant": true, "items.reading": true, "items.alchemy": true}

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


func _on_the_desk(overrides: Dictionary = ON) -> void:
	main.use_simulation(H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D")], overrides))
	main.refresh()
	await wait_process_frames(1)


func _key(keycode: Key) -> void:
	var key := InputEventKey.new()
	key.keycode = keycode
	key.pressed = true
	main._input(key)


func _lever() -> Lever:
	return main.desk_view.lever


func test_the_lever_has_three_stops_each_named_with_its_key() -> void:
	await _on_the_desk()
	var lever := _lever()
	var desk := main.desk_view
	assert_eq(lever.get_parent(), desk.surface, "on the desk")
	assert_eq(lever.position, DeskView.LEVER_AT, "at its right end")
	assert_lte(lever.position.x + lever.size.x, DeskView.DESK.size.x)
	assert_eq(lever.stop, "desk", "at rest at Desk")
	for stop: String in ["desk", "reading", "alchemy"]:
		var button := lever.find_child("Stop_%s" % stop, true, false) as Control
		assert_not_null(button, "a stop for %s" % stop)
		if button != null:
			assert_string_contains(button.tooltip_text, "%s (%s)" % [Lever.NAMES[stop], Lever.KEYS[stop]],
				"its hover names it and its key (DB-13)")
	assert_eq(lever.handle.position.y, Lever.handle_y("desk"), "the handle in Desk's notch")
	assert_true(desk.motion.has("fixture:lever"), "a fixture of the desk (DB-14)")
	var folder_end: float = DeskView.FOLDER_SLOTS[0].x + DeskView.FOLDER_ART.x * DeskView.S
	assert_lte(folder_end, DeskView.LEVER_AT.x, "a folder put down lies short of it")


func test_the_keys_move_the_lever_and_its_kit_comes_up() -> void:
	await _on_the_desk()
	var desk := main.desk_view
	_key(KEY_R)
	await main.lever_settled()
	assert_eq(_lever().stop, "reading")
	assert_eq(_lever().handle.position.y, Lever.handle_y("reading"), "the handle in Reading's notch")
	assert_eq(main.kit_up, "reading")
	assert_true(main.reading_kit.visible and main.reading_kit.is_up, "the reading kit is up")
	assert_true(main.book_kit.is_up, "and the book's place with it")
	assert_true(desk.hatch.is_open, "through the hatch")
	assert_eq(desk.leaning, "reading", "the view leaned in for it")
	assert_eq(desk.lean_amount, 1.0)
	_key(KEY_D)
	await main.lever_settled()
	assert_eq(_lever().stop, "desk")
	assert_eq(main.kit_up, "")
	assert_false(main.reading_kit.visible, "the kit gone down")
	assert_false(main.book_kit.visible)
	assert_false(desk.hatch.is_open, "the hatch shut")
	assert_eq(desk.leaning, "", "the view level")
	assert_eq(desk.lean_amount, 0.0)


func test_the_player_sees_the_handle_move() -> void:
	await _on_the_desk()
	_lever().skip_moves = false
	_lever().move_to("reading")
	assert_true(_lever().is_moving(), "a move, not a cut (DR-31)")
	assert_ne(_lever().handle.position.y, Lever.handle_y("reading"))
	await wait_seconds(0.4)
	assert_eq(_lever().handle.position.y, Lever.handle_y("reading"), "it clunks into the notch")
	await main.lever_settled()


func test_a_click_on_a_stop_or_a_drag_of_the_handle_moves_it() -> void:
	await _on_the_desk()
	(_lever().find_child("Stop_reading", true, false) as BaseButton).pressed.emit()
	await main.lever_settled()
	assert_eq(main.kit_up, "reading", "a click on a stop's name")
	# Dragged down past Desk's notch and let go, it goes to the nearest stop.
	var handle := _lever().handle
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = Vector2(20, 10)
	press.global_position = handle.global_position + press.position
	handle.gui_input.emit(press)
	var drag := InputEventMouseMotion.new()
	drag.position = press.position + Vector2(0, 66)
	drag.global_position = press.global_position + Vector2(0, 66)
	handle.gui_input.emit(drag)
	assert_almost_eq(handle.position.y, Lever.handle_y("reading") + 66.0, 3.0, "the handle follows the hand")
	var release := press.duplicate() as InputEventMouseButton
	release.pressed = false
	handle.gui_input.emit(release)
	await main.lever_settled()
	assert_eq(_lever().stop, "desk", "let go nearest Desk")
	assert_eq(main.kit_up, "")
	assert_eq(main.desk_view.lean_amount, 0.0)


func test_a_stop_whose_switch_is_off_is_pinned_and_says_why() -> void:
	await _on_the_desk({"items.reading": false})
	var lever := _lever()
	assert_true((lever.find_child("Pin_reading", true, false) as Control).visible, "a pin in Reading's notch (DB-10)")
	assert_true((lever.find_child("Pin_alchemy", true, false) as Control).visible, "alchemy comes with K10 (section 12)")
	assert_false((lever.find_child("Pin_desk", true, false) as Control).visible)
	assert_string_contains((lever.find_child("Stop_reading", true, false) as Control).tooltip_text, "pinned",
		"the hover says why")
	_key(KEY_R)
	await main.lever_settled()
	assert_eq(lever.stop, "desk", "the handle stops short")
	assert_eq(main.kit_up, "")
	assert_eq(main.desk_view.leaning, "", "nothing comes up")
	assert_false(main.desk_view.hatch.is_open)
	assert_string_contains((main.message.find_child("MessageText", true, false) as Label).text, str(lever.pins["reading"]),
		"and the desk says why")
	_key(KEY_A)
	await main.lever_settled()
	assert_eq(lever.stop, "desk")


func test_kit_to_kit_stays_leaned_in_and_the_book_stays_up() -> void:
	await _on_the_desk(BOTH)
	var desk := main.desk_view
	_key(KEY_R)
	await main.lever_settled()
	main.skip_moves = false
	_key(KEY_A)
	var lowest := 1.0
	var book_down := false
	for i: int in range(60):
		await wait_process_frames(1)
		lowest = minf(lowest, desk.lean_amount)
		book_down = book_down or not main.book_kit.visible
		if not main._lever_busy:
			break
	await main.lever_settled()
	assert_eq(lowest, 1.0, "the view stays leaned in between kits (DR-29)")
	assert_false(book_down, "the book's place stays up (DR-30b)")
	assert_eq(main.kit_up, "alchemy")
	assert_false(main.reading_kit.visible, "the reading kit went down")
	assert_true(main.alchemy_kit.visible, "the alchemy kit came up")
	assert_eq(desk.leaning, "alchemy")
	assert_true(desk.hatch.is_open)
	main.skip_moves = true
	_key(KEY_D)
	await main.lever_settled()
	assert_eq(desk.lean_amount, 0.0, "Desk levels the view")
	assert_false(main.alchemy_kit.visible)
	assert_false(desk.hatch.is_open)


func test_the_map_folds_when_a_kit_is_chosen() -> void:
	await _on_the_desk(ON.merged({"region.enabled": true, "route.enabled": true, "nav.enabled": true, "map.enabled": true}))
	var desk := main.desk_view
	await main.open_map()
	assert_true(main.map_paper.visible)
	_key(KEY_R)
	await main.lever_settled()
	assert_false(main.map_paper.visible, "the map folded (DR-34)")
	assert_eq(desk.leaning, "reading", "and the view leaned in for the kit")
	assert_eq(desk.lean_amount, 1.0)
	assert_true(main.reading_kit.is_up)
	assert_false(desk.desk_map.visible, "the folded map lies under the kit")
	_key(KEY_D)
	await main.lever_settled()
	assert_eq(desk.leaning, "")


func test_esc_and_a_click_in_the_strip_send_the_lever_to_desk() -> void:
	await _on_the_desk()
	var desk := main.desk_view
	_key(KEY_R)
	await main.lever_settled()
	_key(KEY_ESCAPE)
	await main.lever_settled()
	assert_eq(_lever().stop, "desk", "Esc levels the view: the lever to Desk")
	assert_eq(desk.lean_amount, 0.0)
	assert_false(main.reading_kit.visible)
	_key(KEY_R)
	await main.lever_settled()
	desk.level_pressed.emit()
	await main.lever_settled()
	assert_eq(_lever().stop, "desk", "so does a click in the strip (DB-6)")
	assert_eq(desk.lean_amount, 0.0)


func test_a_click_on_the_desk_beside_a_kit_does_nothing() -> void:
	await _on_the_desk()
	var desk := main.desk_view
	_key(KEY_R)
	await main.lever_settled()
	watch_signals(desk)
	var at := desk.tray.get_global_rect().get_center()
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = at
		click.global_position = at
		get_viewport().push_input(click, true)
	await wait_process_frames(1)
	await main.lever_settled()
	assert_eq(main.kit_up, "reading", "the kit stays up: the lever brings it down")
	assert_eq(desk.lean_amount, 1.0)
	assert_signal_not_emitted(desk, "tray_pressed", "and nothing under the click is taken up")


func test_leaving_the_desk_takes_the_kit_down_and_levels_it() -> void:
	await _on_the_desk()
	_key(KEY_R)
	await main.lever_settled()
	await main.view_manager.go("shelf")
	assert_eq(main.kit_up, "")
	assert_false(main.reading_kit.visible)
	assert_false(main.desk_view.hatch.is_open)
	assert_eq(_lever().stop, "desk")
	assert_eq(main.desk_view.lean_amount, 0.0)


func test_the_hall_stands_on_the_desk_again_after_a_kit() -> void:
	await _on_the_desk()
	var desk := main.desk_view
	var level := desk.hall.position.y
	_key(KEY_R)
	await main.lever_settled()
	assert_almost_eq(desk.hall.position.y + desk.hall.size.y, float(DeskView.STRIP), 0.5, "leaned in, its bottom rows are the strip")
	_key(KEY_D)
	await main.lever_settled()
	assert_eq(desk.hall.position.y, level, "the hall back where it began")
	assert_almost_eq(desk.hall.position.y + desk.hall.size.y, float(DeskView.DESK_TOP), 0.5,
		"so the people stand at the counter, not sunk behind the desk")


func test_the_hatch_pushes_things_off_before_opening_and_none_joins_anything() -> void:
	await _on_the_desk()
	var desk := main.desk_view
	var uid := H.stock(main.sim, "spell_scrolls")
	main.sim.move_item(uid, "desk")
	main.refresh()
	var key := "item:%d" % uid
	var lid := desk.hatch_rect()
	desk.put_back(key, lid.position + Vector2(24, 30))
	desk.settle(1)
	desk.show_waiting_form(true)
	assert_true(desk.motion.footprint(key).intersects(lid), "a piece lies on the hatch")
	assert_true(desk.motion.footprint("paper:form").intersects(lid), "and the form waiting")
	var rooms_before := {}
	for entry: Dictionary in main.sim.armoury:
		rooms_before[int(entry["uid"])] = str(entry.get("room", ""))
	_key(KEY_R)
	await main.lever_settled()
	assert_true(desk.hatch.is_open)
	for each: String in desk.motion.keys():
		if each.begins_with("fixture:"):
			continue
		assert_false(desk.motion.footprint(each).intersects(lid), "%s pushed clear of the hatch: %s" % [each, desk.motion.footprint(each)])
		assert_eq(desk.motion.under(each), "", "%s still on the desk: not fallen, not in the drawer" % each)
	assert_eq(desk.layout.desk_place(key)["under"], "", "kept on the desk in the record")
	var rooms_after := {}
	for entry: Dictionary in main.sim.armoury:
		rooms_after[int(entry["uid"])] = str(entry.get("room", ""))
	assert_eq(rooms_after, rooms_before, "nothing moved in the stores (rule 3)")
	_key(KEY_D)
	await main.lever_settled()
	assert_false(desk.hatch.is_open)
	assert_false(desk.motion.has("fixture:hatch"), "shut, it is the desk top again")
