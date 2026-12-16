extends GutTest
## Carrying (L6; CAR-1 to CAR-8, SCR-8, HAL-8): things bought land on the desk
## and are picked up from it; two hands carry two things, shared with
## slips; the crate takes everything on the desk and the counter in both
## hands; what is held survives a change of view; putting a thing down in
## another room calls move_item once; the bell rings for someone new at the
## counter while the clerk is away; and a dispatched party goes by way of
## the hallway for its kit.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")
const StoreView := preload("res://ui/views/store_view.gd")
const DeskView := preload("res://ui/views/desk_view.gd")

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


## A sim with a sword and two draughts just bought, on the desk.
func _bought() -> Simulation:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D"), H.adventurer("a2", "Cleric", "D")])
	for item_id: String in ["silvered_blade", "healing_draught", "healing_draught"]:
		sim._store(item_id)
	main.use_simulation(sim)
	return sim


func _desk_uids(sim: Simulation) -> Array[int]:
	var out: Array[int] = []
	for entry: Dictionary in sim.armoury:
		if str(entry["room"]) == "desk":
			out.append(int(entry["uid"]))
	return out


func _moves(sim: Simulation) -> int:
	return sim.action_log.filter(func(action: Dictionary) -> bool: return action["action"] == "move_item").size()


func test_things_bought_lie_along_the_desk_edge_and_two_hands_carry_two() -> void:
	var sim := _bought()
	var on_desk := _desk_uids(sim)
	assert_eq(on_desk.size(), 3)
	# They lie on the desk under the hall, in its back band (DR-19).
	assert_eq(main.view_manager.current(), "desk")
	for uid: int in on_desk:
		var thing := main.desk_view.find_child("DeskThing_%d" % uid, true, false) as Button
		assert_not_null(thing, "on the desk")
		assert_true(thing != null and thing.is_visible_in_tree(), "and in sight there")
		assert_lt(float(main.layout.desk["item:%d" % uid]["y"]), DeskView.BAND_DEEP, "along the back band")
	(main.desk_view.find_child("DeskThing_%d" % on_desk[0], true, false) as Button).pressed.emit()
	(main.desk_view.find_child("DeskThing_%d" % on_desk[1], true, false) as Button).pressed.emit()
	assert_true(main.hands.is_full(), "two hands, two things")
	(main.desk_view.find_child("DeskThing_%d" % on_desk[2], true, false) as Button).pressed.emit()
	assert_false(main.hands.holding("item:%d" % on_desk[2]), "no third")
	assert_true(main.message.visible, "the clerk says so, in a bubble")
	assert_string_contains((main.message.get_node("MessageText") as Label).text, "Both hands are full")
	assert_eq(str(sim.find_stored(on_desk[0])["room"]), "desk", "held, it is still on the desk until put down")


func test_slips_and_things_share_the_two_hands() -> void:
	var sim := _bought()
	H.post(sim, "q1", "D")
	main.refresh()
	main.take_slip("q1")
	main.pick_up_thing(_desk_uids(sim)[0])
	assert_true(main.hands.is_full(), "a slip in one, a thing in the other")
	assert_false(main.hands.hold({"kind": "slip", "id": "q9", "title": "x"}))


func test_the_crate_carries_everything_and_puts_each_down_with_one_move() -> void:
	var sim := _bought()
	var shield := H.stored_uid(sim, "guild_shield")
	sim.move_item(shield, "counter")
	main.refresh()
	assert_not_null(main.desk_view.find_child("CounterThing_%d" % shield, true, false), "on the counter")
	var before := _moves(sim)
	# The crate stands under the desk, beside the drawer (DB-16).
	await main.go_to_shelf()
	assert_true(main.shelf_view.crate.is_visible_in_tree(), "the crate is under the desk")
	main.shelf_view.crate.pressed.emit()
	assert_true(main.hands.carrying_crate, "in both hands")
	assert_eq(main.hands.crate.size(), 4, "everything on the desk and the counter")
	assert_false(main.hands.hold({"kind": "slip", "id": "q9", "title": "x"}), "no hand free")
	main.view_manager.back()
	await wait_process_frames(1)
	assert_eq(main.view_manager.current(), "desk")
	assert_true(main.hands.carrying_crate, "still carried back at the hall")
	await main.go_to_hallway(true)
	await main.enter_room("armoury")
	var store: StoreView = main.stores["armoury"]
	assert_true((store.find_child("PutRest", true, false) as Control).visible)
	var first := int(main.hands.crate[0]["uid"])
	(store.find_child("Slot_rack_0", true, false) as Button).pressed.emit()
	assert_eq(str(sim.find_stored(first)["room"]), "armoury", "the next thing out of the crate")
	assert_eq_deep(main.layout.item_place(first), {"spot": "armoury:rack", "slot": 0})
	assert_eq(_moves(sim), before + 1, "one move_item for it")
	(store.find_child("PutRest", true, false) as Button).pressed.emit()
	assert_false(main.hands.carrying_crate, "empty, the crate goes back")
	assert_eq(_moves(sim), before + 4, "one move for each thing")
	for entry: Dictionary in sim.armoury:
		assert_eq(str(entry["room"]), "armoury", str(entry["item"]))
	assert_true(main.desk_view.find_children("DeskThing_*", "", true, false).is_empty(), "the desk is clear")
	assert_true(main.desk_view.find_children("CounterThing_*", "", true, false).is_empty(), "and the counter")


func test_what_is_held_survives_a_change_of_view_and_goes_back_on_the_desk() -> void:
	var sim := _bought()
	await main.go_to_hallway(true)
	await main.enter_room("cellar")
	var shield := H.stored_uid(sim, "guild_shield")
	main.view_manager.back()
	await wait_process_frames(1)
	await main.enter_room("armoury")
	main._on_store_thing_clicked(shield, "armoury")
	assert_true(main.hands.holding("item:%d" % shield))
	main.view_manager.back()
	await wait_process_frames(1)
	main.view_manager.back()
	await wait_process_frames(1)
	assert_eq(main.view_manager.current(), "desk")
	assert_true(main.hands.holding("item:%d" % shield), "still in hand at the desk")
	var before := _moves(sim)
	# A click on the desk puts it down there.
	main.desk_view.desk_edge_pressed.emit(Vector2(900, 240))
	assert_eq(str(sim.find_stored(shield)["room"]), "desk", "put down on the desk")
	assert_eq(_moves(sim), before + 1, "once")
	assert_false(main.hands.holding("item:%d" % shield))
	var place: Dictionary = main.layout.desk["item:%d" % shield]
	assert_almost_eq(Vector2(float(place["x"]), float(place["y"])), Vector2(900, 240) - DeskView.THING / 2.0, Vector2(4, 4),
		"where it was clicked down")


func test_a_thing_carried_from_the_desk_into_the_cellar_is_moved_once() -> void:
	var sim := _bought()
	var sword := H.stored_uid(sim, "silvered_blade")
	main.pick_up_thing(sword)
	await main.go_to_hallway(true)
	await main.enter_room("cellar")
	var before := _moves(sim)
	(main.stores["cellar"].find_child("Slot_hooks_3", true, false) as Button).pressed.emit()
	assert_eq(str(sim.find_stored(sword)["room"]), "cellar")
	assert_eq(_moves(sim), before + 1)
	assert_eq_deep(main.layout.item_place(sword), {"spot": "cellar:hooks", "slot": 3})


func test_the_bell_rings_for_someone_new_at_the_counter_while_the_clerk_is_away() -> void:
	var sim := _bought()
	await main.go_to_hallway(true)
	main.refresh()
	assert_false(main.bell_mark.visible, "nobody new")
	DeskVisits.open_request(sim, sim.find_adventurer("a1"))
	sim.changed()  # changed directly, not by an action: tell the view cache
	main.refresh()
	assert_true(main.bell_mark.visible, "someone came to the counter (SCR-8)")
	main.view_manager.back()
	await wait_process_frames(1)
	assert_false(main.bell_mark.visible, "gone once the clerk is back")
	DeskVisits.open_request(sim, sim.find_adventurer("a2"))
	sim.changed()  # changed directly, not by an action: tell the view cache
	main.refresh()
	assert_false(main.bell_mark.visible, "at the desk the clerk sees them come")


func test_a_dispatched_party_goes_by_way_of_the_hallway() -> void:
	var sim := _bought()
	main.stamp_seconds = 0.5
	H.post(sim, "q1", "D")
	main.refresh()
	main._open_dispatch("q1", ["a1"])
	main._on_offer("q1", ["a1"], [])
	main._on_stamp_dispatch("q1", ["a1"], [])
	assert_true(main.hall.is_going_via_hallway("a1"), "to fetch the kit first (HAL-8)")
	await wait_seconds(0.8)
	assert_false(main.dispatch_form.visible)
