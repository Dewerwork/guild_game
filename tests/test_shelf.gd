extends GutTest
## The shelf under the desk (FIL-1 to FIL-9, L2-1): every file on the right
## shelf, closed files open, File on a person and the down arrow both reach
## the shelf, the clerk's order of folders survives a redraw and never
## touches the simulation, and the tilt between desk and shelf.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")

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
	# Down looks at the desk top, and down again under the desk (UXD-3).
	main._input(_key(KEY_DOWN))
	await wait_process_frames(1)
	assert_eq(main.view_manager.current(), "desk_top")
	main._input(_key(KEY_DOWN))
	await wait_process_frames(1)
	assert_eq(main.view_manager.current(), "shelf")
	assert_true(main.shelf_view.visible)
	main._input(_key(KEY_UP))
	await wait_process_frames(1)
	assert_eq(main.view_manager.current(), "desk_top", "up comes back a step")
	main._input(_key(KEY_UP))
	await wait_process_frames(1)
	assert_eq(main.view_manager.current(), "desk")
	main._input(_key(KEY_DOWN))
	await wait_process_frames(1)
	main._input(_key(KEY_DOWN))
	await wait_process_frames(1)
	assert_eq(main.view_manager.current(), "shelf")
	main._input(_key(KEY_ESCAPE))
	await wait_process_frames(1)
	assert_eq(main.view_manager.current(), "desk_top", "Esc comes back too")
	main._input(_key(KEY_ESCAPE))
	await wait_process_frames(1)
	assert_eq(main.view_manager.current(), "desk", "a step at a time")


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
