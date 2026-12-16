extends GutTest
## The shelf under the desk (FIL-1 to FIL-9, L2-1; desk build brief DS3):
## every file on the right shelf, closed files open, File on a person and the
## down arrow both reach the shelf, the clerk's order of folders survives a
## redraw and never touches the simulation, and the tilt between desk and
## shelf. Under the desk too: the kits' shelf and the stockroom, the loot in
## the drawer, the crate and the floor; and a file put down on the desk rests
## there as its folder.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")
const DeskView := preload("res://ui/views/desk_view.gd")
const DeskMotion := preload("res://ui/desk/desk_motion.gd")
const ShelfView := preload("res://ui/views/shelf_view.gd")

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


func _key(keycode: Key) -> InputEventKey:
	var key := InputEventKey.new()
	key.keycode = keycode
	key.pressed = true
	return key


## Three on the roster: one sent away on a hopeless job and in time marked
## dead, one who leaves, and one who stays.
func _shelved() -> Simulation:
	var sim := H.single_quest_sim({"distance_days": 1, "work_days": 1}, [H.adventurer("a1", "Fighter", "D", {"name": "Ada Venn"}),
		H.adventurer("a2", "Cleric", "D", {"name": "Bram Holt"}), H.adventurer("a3", "Rogue", "D", {"name": "Cass Wren"})])
	main.use_simulation(sim)
	var party_id := H.post_and_dispatch(sim, ["a1"], -70)
	for i: int in range(80):
		if str(sim.view()["tracking"][0]["status"]) == "Overdue":
			break
		sim.end_day()
	sim.mark_missing(party_id)
	sim.mark_dead(party_id)
	sim._leave_guild(sim.find_adventurer("a2"), "quit")
	sim.changed()  # changed directly, not by an action: tell the view cache
	main.refresh()
	return sim


func test_the_down_arrow_tilts_to_the_shelf_and_up_comes_back() -> void:
	# Down goes straight under the desk (DR-4).
	main._input(_key(KEY_DOWN))
	await wait_process_frames(1)
	assert_eq(main.view_manager.current(), "shelf")
	assert_true(main.shelf_view.visible)
	main._input(_key(KEY_UP))
	await wait_process_frames(1)
	assert_eq(main.view_manager.current(), "desk", "up comes back")
	main._input(_key(KEY_DOWN))
	await wait_process_frames(1)
	assert_eq(main.view_manager.current(), "shelf")
	main._input(_key(KEY_ESCAPE))
	await wait_process_frames(1)
	assert_eq(main.view_manager.current(), "desk", "Esc comes back too")


func test_every_file_is_on_its_shelf() -> void:
	_shelved()
	await main.go_to_shelf()
	assert_eq(main.shelf_view.order_of("roster"), ["a3"] as Array[String])
	assert_eq(main.shelf_view.order_of("closed"), ["a1", "a2"] as Array[String], "the dead and the departed")
	assert_eq(main.shelf_view.order_of("away"), [] as Array[String])
	var title := main.shelf_view.find_child("Title_closed", true, false) as Label
	assert_eq(title.text, "Closed  ·  2")
	assert_not_null(main.shelf_view.find_child("Drawer", true, false), "the drawer is drawn")


func test_a_closed_file_opens_without_orders() -> void:
	_shelved()
	await main.go_to_shelf()
	(main.shelf_view.spine_for("a1") as BaseButton).pressed.emit()
	await wait_process_frames(2)
	assert_eq(main.view_manager.current(), "desk", "pulling a folder tilts back to the desk")
	assert_true(main.file_dialog.visible, "with the file open")
	assert_eq(main.file_dialog.adventurer_id, "a1")
	for order: String in ["Assess", "OrderExam", "Orders"]:
		assert_null(main.file_dialog.find_child(order, true, false), "no %s for someone gone" % order)
	assert_not_null(main.file_dialog.find_child("Notes", true, false), "but the notes are there")


func test_file_on_a_person_reaches_their_folder() -> void:
	var id := str(main.sim.view()["hall"][0]["id"])
	main._on_tag_chosen("file", "adventurer", id)
	assert_true(main.file_dialog.visible, "with moves skipped, it simply opens")
	main.file_dialog.close_file()
	main.skip_moves = false
	main.pull_file(id)
	await wait_for_signal(main.view_manager.moved, 2.0)
	assert_eq(main.view_manager.current(), "shelf", "the view tilts down to the shelf")
	await wait_until(func() -> bool: return main.file_dialog.visible, 3.0)
	assert_eq(main.view_manager.current(), "desk", "and back with the file")
	assert_eq(main.file_dialog.adventurer_id, id)


func test_the_order_of_folders_survives_a_redraw_and_is_never_in_the_simulation() -> void:
	var before := main.sim.snapshot()
	await main.go_to_shelf()
	var order := main.shelf_view.order_of("roster")
	assert_gt(order.size(), 2)
	var last := order[order.size() - 1]
	main.shelf_view.move_folder("roster", last, 0)
	assert_eq(main.shelf_view.order_of("roster")[0], last, "moved to the front")
	main.refresh()
	assert_eq(main.shelf_view.order_of("roster")[0], last, "and still there after a redraw")
	assert_eq(main.layout.folders["roster"][0], last, "kept in the layout record")
	assert_eq(main.sim.snapshot(), before, "the simulation never hears of it")
	# Dropping a folder where it is let go.
	var first := main.shelf_view.order_of("roster")[0]
	main.shelf_view.drop_folder("roster", first, 100000.0)
	assert_eq(main.shelf_view.order_of("roster").back(), first, "let go past the end, it goes last")


func test_a_new_folder_slides_onto_the_roster_after_a_sign_up() -> void:
	main.skip_moves = false
	H.sign(main.sim, "tamsin_ferrow", "Fighter", "F")
	main.refresh()
	await wait_until(func() -> bool: return main.view_manager.current() == "shelf", 2.0)
	assert_not_null(main.shelf_view.spine_for("tamsin_ferrow"), "her folder is on the shelf")
	await wait_until(func() -> bool: return main.view_manager.current() == "desk" and not main.view_manager.is_moving(), 4.0)
	assert_eq(main.view_manager.current(), "desk", "then the view comes back up")
	main.refresh()
	await wait_process_frames(2)
	assert_eq(main.view_manager.current(), "desk", "and it plays only once")


# --- Under the desk (DS3) -----------------------------------------------------------


## A thing of the guild's put at the desk, its uid.
func _thing_at_desk() -> int:
	for row: Dictionary in main.sim.view()["armoury"]:
		if row["in_store"] and not bool(row.get("furnishing", false)):
			var uid := int(row["uid"])
			if str(row["room"]) != "desk":
				main.sim.move_item(uid, "desk")
			main.refresh()
			return uid
	return -1


func _room_of(uid: int) -> String:
	for row: Dictionary in main.sim.view()["armoury"]:
		if int(row["uid"]) == uid:
			return str(row["room"])
	return ""


func test_under_the_desk_are_the_kits_the_stockroom_the_drawer_the_crate_and_the_floor() -> void:
	await main.go_to_shelf()
	var shelf := main.shelf_view
	for found: String in ["ReadingKit", "EnchantmentsBook", "AlchemyKit", "Stockroom", "BookDrawer", "DrawerLoot", "DrawerThings",
			"Crate", "FloorThings", "Drawer"]:
		var node := shelf.find_child(found, true, false) as Control
		assert_not_null(node, "%s is under the desk" % found)
		if node != null:
			assert_true(node.is_visible_in_tree(), "%s in sight" % found)
	for gone: String in ["BestiaryBook", "PerilsBook"]:
		assert_null(shelf.find_child(gone, true, false), "%s stands in the bookends on the desk now" % gone)
	# The reagents in store stand on the stockroom shelf, one picture each.
	var reagents := {}
	for row: Dictionary in main.sim.view()["armoury"]:
		if row["in_store"] and str(row.get("kind", "")) == "reagent" and not str(row["room"]) in ["desk", "counter"]:
			reagents[str(row["item"])] = true
	for item: String in reagents:
		assert_not_null(shelf.find_child("Stock_%s_0" % item.validate_node_name(), true, false), "%s on the stockroom shelf" % item)
	# The folders keep to the left of the kits.
	assert_lte(ShelfView.ROW_X + ShelfView.ROW_WIDTH, ShelfView.SIDE_X, "the folders' shelves end before the kits'")


func test_a_thing_that_fell_lies_on_the_floor_and_comes_back_to_the_band() -> void:
	var uid := _thing_at_desk()
	assert_gte(uid, 0, "a thing to work with")
	var key := "item:%d" % uid
	var desk := main.desk_view
	assert_true(desk.motion.has(key), "it lies on the desk")
	# Out in the open, with nothing between it and the front edge.
	desk.put_back(key, Vector2(960, 240))
	desk.motion.push(key, Vector2(0, DeskMotion.THROW_CAP))
	for i: int in range(120):
		desk.motion.tick()
	assert_eq(str(main.layout.desk[key]["under"]), "floor", "pushed off the front edge, it fell (DR-15)")
	assert_false(desk.motion.has(key), "off the desk")
	main.refresh()
	assert_eq(_room_of(uid), "desk", "the simulation never knew")
	await main.go_to_shelf()
	var fallen := main.shelf_view.find_child("FloorThing_%d" % uid, true, false) as Button
	assert_not_null(fallen, "it lies on the floor under the desk (DR-39)")
	fallen.pressed.emit()
	await wait_process_frames(1)
	assert_true(main.layout.desk.has(key), "a click puts it back on the desk")
	assert_eq(str(main.layout.desk[key]["under"]), "")
	assert_lt(float(main.layout.desk[key]["y"]), DeskView.BAND_DEEP, "in the back band")
	assert_not_null(main.desk_view.find_child("DeskThing_%d" % uid, true, false), "and it lies there again")
	assert_null(main.shelf_view.find_child("FloorThing_%d" % uid, true, false), "not on the floor")


func test_a_thing_put_in_the_drawer_lies_there_and_is_still_at_the_desk() -> void:
	var uid := _thing_at_desk()
	assert_gte(uid, 0, "a thing to work with")
	main.pick_up_thing(uid)
	assert_true(main.hands.holding("item:%d" % uid))
	await main.go_to_shelf()
	(main.shelf_view.find_child("DrawerLoot", true, false) as Button).pressed.emit()
	await wait_process_frames(1)
	assert_false(main.hands.holding("item:%d" % uid), "put down")
	assert_eq(_room_of(uid), "desk", "still at the desk to the simulation (DR-36b)")
	assert_eq(str(main.layout.desk["item:%d" % uid]["under"]), "drawer")
	var stored := main.shelf_view.find_child("DrawerThing_%d" % uid, true, false) as Button
	assert_not_null(stored, "it lies in the drawer")
	assert_null(main.desk_view.find_child("DeskThing_%d" % uid, true, false), "not on the desk")
	main.take_crate()
	assert_false(main.hands.carrying_crate and main.hands.crate.any(func(item: Dictionary) -> bool: return int(item["uid"]) == uid),
		"the crate leaves what is stored")
	if main.hands.carrying_crate:
		main.hands.put_crate_back()
	stored.pressed.emit()
	assert_true(main.hands.holding("item:%d" % uid), "a click takes it to hand")


## A file put down at the desk rests there as its folder, the sheet card on
## its front (DB-5); a click lifts it again. The desk keeps four.
func test_a_file_put_down_rests_on_the_desk_as_its_folder() -> void:
	var ids: Array[String] = []
	for row: Dictionary in main.sim.files_view():
		ids.append(str(row["id"]))
	assert_gte(ids.size(), 5, "enough files to fill the desk")
	main._on_open_file(ids[0])
	assert_true(main.file_dialog.visible, "lifted")
	main.file_dialog.close_file()
	var folder := main.desk_view.find_child("DeskFolder_%s" % ids[0], true, false) as Button
	assert_not_null(folder, "put down, it rests on the desk as its folder")
	var card := folder.find_child("SheetCard", true, false) as Control
	assert_not_null(card, "with the sheet card on its front")
	var name_line := card.find_child("Name", true, false) as Label
	assert_eq(name_line.text, str(main.sim.file_view(ids[0])["name"]), "the card names them")
	assert_true(Rect2(Vector2.ZERO, DeskView.DESK.size).encloses(Rect2(folder.position, folder.size)), "on the desk")
	await main.go_to_shelf()
	assert_lt(main.shelf_view.spine_for(ids[0]).modulate.a, 1.0, "its place on the shelf stands empty")
	await main.view_manager.go("desk")
	folder.pressed.emit()
	assert_true(main.file_dialog.visible and main.file_dialog.adventurer_id == ids[0], "a click lifts the file")
	assert_null(main.desk_view.find_child("DeskFolder_%s" % ids[0], true, false), "off the desk while lifted")
	main.file_dialog.close_file()
	for id: String in ids.slice(1, 5):
		main._on_open_file(id)
		main.file_dialog.close_file()
	await wait_process_frames(1)
	var resting := main.layout.desk.keys().filter(func(key: String) -> bool: return key.begins_with("file:"))
	assert_eq(resting.size(), DeskView.FOLDERS_KEPT, "the desk keeps four")
	assert_false(main.layout.desk.has("file:%s" % ids[0]), "the oldest went back to the shelf")
