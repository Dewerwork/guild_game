extends GutTest
## The stores (L6; ARM-1 to ARM-6, ROM-7, SCL-7): everything kept in a store
## lies in a slot; a thing is picked up with a click and put down in an
## empty slot, or dragged from slot to slot, which is only looks; a shelf's
## brass plate takes a label of up to 24 characters; something lent out
## leaves its outline; hovering shows the ledger's line; more things than
## slots open further bays; and every item has a picture.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")
const ItemArt := preload("res://ui/art/item_art.gd")
const StoreView := preload("res://ui/views/store_view.gd")
const Blank := preload("res://ui/paper/blank.gd")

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


func _start(quest_fields: Dictionary = {}) -> Simulation:
	var sim := H.quiet_sim(quest_fields, [H.adventurer("a1", "Fighter", "D")])
	main.use_simulation(sim)
	return sim


func _armoury() -> StoreView:
	await main.go_to_hallway(true)
	await main.enter_room("armoury")
	await wait_process_frames(1)
	return main.stores["armoury"]


func _click_thing(store: StoreView, uid: int) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.global_position = Vector2(10, 10)
	store._on_thing_input(press, uid)
	var release := press.duplicate() as InputEventMouseButton
	release.pressed = false
	store._on_thing_input(release, uid)


func _moves(sim: Simulation) -> int:
	return sim.action_log.filter(func(action: Dictionary) -> bool: return action["action"] == "move_item").size()


func test_everything_kept_in_a_store_lies_in_a_slot() -> void:
	var sim := _start()
	var store := await _armoury()
	for entry: Dictionary in sim.armoury:
		var uid := int(entry["uid"])
		assert_false(store.place_of(uid).is_empty(), "%s has a slot" % entry["item"])
		assert_not_null(store.find_child("Thing_%d" % uid, true, false))
	assert_null(main.stores["cellar"].find_child("Thing_*", true, false), "nothing in the Cellar yet")
	var first := int(sim.armoury[0]["uid"])
	assert_eq(str(store.place_of(first)["spot"]), "armoury:shelf_1", "the first free slot, spot by spot")
	assert_eq(int(store.place_of(first)["slot"]), 0)
	assert_false(main.layout.item_place(first).is_empty(), "and kept in the layout")


func test_a_thing_is_picked_up_and_put_down_in_an_empty_slot_as_looks_only() -> void:
	var sim := _start()
	var store := await _armoury()
	var shield := H.stored_uid(sim, "guild_shield")
	_click_thing(store, shield)
	assert_true(main.hands.holding("item:%d" % shield), "in hand")
	assert_lt((store.find_child("Thing_%d" % shield, true, false) as Control).modulate.a, 1.0, "shown lifted")
	assert_true(store.is_free("armoury:rack", 0))
	(store.find_child("Slot_rack_0", true, false) as Button).pressed.emit()
	assert_false(main.hands.holding("item:%d" % shield), "put down")
	assert_eq_deep(main.layout.item_place(shield), {"spot": "armoury:rack", "slot": 0})
	assert_eq(_moves(sim), 0, "the same room: nothing for the simulation")


func test_dragging_from_slot_to_slot_swaps_with_whatever_is_there() -> void:
	var sim := _start()
	var store := await _armoury()
	var shield := H.stored_uid(sim, "guild_shield")
	var draught := H.stored_uid(sim, "healing_draught")
	var was := store.place_of(draught)
	store.thing_dropped.emit(shield, "armoury:pegs", 2)
	assert_eq_deep(main.layout.item_place(shield), {"spot": "armoury:pegs", "slot": 2})
	store.thing_dropped.emit(draught, "armoury:pegs", 2)
	assert_eq_deep(main.layout.item_place(draught), {"spot": "armoury:pegs", "slot": 2})
	assert_eq_deep(main.layout.item_place(shield), was)
	var before := sim.snapshot()
	store.thing_dropped.emit(shield, "armoury:table", 5)
	assert_eq(JSON.stringify(sim.snapshot()), JSON.stringify(before), "the simulation never hears of it")


func test_a_brass_plate_takes_a_label_of_up_to_24_characters() -> void:
	_start()
	var store := await _armoury()
	(store.find_child("Plate_shelf_1", true, false) as Button).pressed.emit()
	# The plate is written on as any printed line is: a Blank, not a text box.
	var edit := store.find_child("PlateEdit_shelf_1", true, false) as Blank
	assert_not_null(edit)
	assert_true(edit.visible, "a click on the plate writes on it")
	await wait_process_frames(2)
	assert_true(edit.is_writing(), "and the keys are the plate's")
	assert_eq(edit.max_length, 24)
	edit.write("Draughts")
	edit.finish()
	assert_eq(main.layout.label_of("armoury:shelf_1"), "Draughts")
	assert_eq((store.find_child("Plate_shelf_1", true, false) as Button).text, "Draughts", "shown on the plate")
	main.layout.set_label("armoury:shelf_2", "A label that runs on far too long to fit")
	assert_eq(main.layout.label_of("armoury:shelf_2").length(), 24, "never more than 24")


func test_something_lent_out_leaves_its_outline_and_returns_to_it() -> void:
	var sim := _start({"distance_days": 1, "work_days": 1})
	var store := await _armoury()
	var shield := H.stored_uid(sim, "guild_shield")
	store.thing_dropped.emit(shield, "armoury:pegs", 1)
	H.post(sim, "q1", "D")
	sim.offer("q1", ["a1"], [shield])
	assert_true(sim.dispatch("q1", ["a1"], [shield])["ok"])
	main.refresh()
	assert_null(store.find_child("Thing_%d" % shield, true, false), "gone with the party")
	var outline := store.find_child("Outline_%d" % shield, true, false) as Control
	assert_not_null(outline, "a faint outline where it was kept (ARM-5)")
	assert_lt(outline.modulate.a, 0.5)
	assert_false(store.is_free("armoury:pegs", 1, false), "kept for it")
	# Back on the counter, and carried back with the rest of the crate.
	H.end_days_until(sim, sim.find_party(int(sim.parties[0].id)).return_day)
	main.refresh()
	assert_eq(str(sim.find_stored(shield)["room"]), "counter")
	main.take_crate()
	main.put_rest_on_table("armoury")
	assert_eq_deep(main.layout.item_place(shield), {"spot": "armoury:pegs", "slot": 1})
	assert_eq(str(sim.find_stored(shield)["room"]), "armoury")


func test_hovering_shows_the_ledgers_line() -> void:
	var sim := _start()
	var store := await _armoury()
	var shield := H.stored_uid(sim, "guild_shield")
	var tip := (store.find_child("Thing_%d" % shield, true, false) as Control).tooltip_text
	# The hover names it, on one short line (UX-F2); the ledger's whole line
	# is in the stock ledger.
	assert_string_contains(tip, "Old guild shield")
	assert_lte(tip.length(), 40)
	assert_false(tip.contains("\n"))
	var row: Dictionary = {}
	for entry: Dictionary in sim.view()["armoury"]:
		if int(entry["uid"]) == shield:
			row = entry
	assert_eq(tip, StoreView.ledger_line(row).get_slice("\n", 0), "the first of the ledger's lines")
	assert_string_contains(StoreView.ledger_line(row), "In store")
	main._on_armoury()
	var ledger: Array = main.armoury_dialog.find_children("*", "Label", true, false).map(func(l: Node) -> String: return (l as Label).text)
	assert_has(ledger, "Old guild shield")
	assert_true(ledger.any(func(text: String) -> bool: return text.contains("In store")), "the stock ledger has the rest")
	main.armoury_dialog.put_away()


func test_more_things_than_slots_open_further_bays() -> void:
	var sim := _start()
	var store := await _armoury()
	assert_eq(store.bays(), 1)
	assert_false((store.find_child("BayBar", true, false) as Control).visible)
	for i: int in range(store.per_bay()):
		sim._store("smoked_rations", "sound", "armoury")
	sim.changed()  # changed directly, not by an action: tell the view cache
	main.refresh()
	assert_eq(store.bays(), 2, "a second bay, so there is always a free slot")
	assert_true((store.find_child("BayBar", true, false) as Control).visible)
	(store.find_child("Bay_2", true, false) as Button).pressed.emit()
	assert_eq(store.bay, 1)
	assert_gt(store.find_children("Thing_*", "", true, false).size(), 0, "the second bay has things on it")


func test_every_item_has_a_picture_in_each_wear() -> void:
	var data := GameData.load_default()
	assert_gt(data.items.size(), 30)
	for item_id: Variant in data.items:
		var id := str(item_id)
		assert_true(ItemArt.has_picture(id), "%s has a picture" % id)
		for wear: String in ["worn", "sound", "fine"]:
			assert_not_null(ItemArt.picture(id, wear), "%s, %s" % [id, wear])
		assert_ne(ItemArt.image(id, "worn").get_data(), ItemArt.image(id, "sound").get_data(), "%s looks worn" % id)
