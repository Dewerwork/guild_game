extends GutTest
## The screens for items that grant and improve, stage K2
## (docs/design/dispatch-puzzle-build-brief.md, 7): with the switch on, the
## dispatch form's kit is the party's, a box a piece with its card, no more
## than there are people; the armoury ledger offers the temple's lift for a
## cursed piece; and the loot bill shows what each piece does. Like
## test_ui.gd, these press the real buttons.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")
const ON := {"resolution.puzzle": true, "items.enchant": true}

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


func _find(node_name: String, root: Node = null) -> Variant:
	var search_root: Node = main if root == null else root
	return search_root.find_child(H.box_name(node_name), true, false)


func _enabled(button: Variant) -> bool:
	return button is Control and (button as Control).is_visible_in_tree() and not bool(button.get("disabled"))


func _press(node_name: String, root: Node = null) -> void:
	var button: Variant = _find(node_name, root)
	assert_true(_enabled(button), "%s can be pressed" % node_name)
	if not _enabled(button):
		return
	if H.is_box(button):
		main.press_stamp(H.stamp_for(button, node_name), button)
	else:
		(button as BaseButton).pressed.emit()


func _texts(root: Node) -> String:
	var out: Array[String] = []
	for label: Node in root.find_children("*", "Label", true, false):
		out.append((label as Label).text)
	return "\n".join(PackedStringArray(out))


func _key(keycode: Key) -> InputEventKey:
	var key := InputEventKey.new()
	key.keycode = keycode
	key.pressed = true
	return key


func _to_hall() -> void:
	for i: int in range(4):
		if main.view_manager.current() == "desk":
			return
		main._input(_key(KEY_ESCAPE))
		await wait_process_frames(1)
	assert_eq(main.view_manager.current(), "desk", "back in the hall")


func _open_book(node_name: String) -> void:
	await _to_hall()
	await main.go_to_shelf()
	_press(node_name, main.shelf_view)
	await wait_process_frames(1)


func _tick(form: Control, uid: int) -> void:
	var box := form.find_child("PartyKit_%d" % uid, true, false) as BaseButton
	assert_not_null(box, "a box for piece %d" % uid)
	if box != null:
		assert_false(box.disabled, "piece %d can be ticked" % uid)
		box.button_pressed = true


func test_the_party_shares_the_kit_one_piece_a_member_at_most() -> void:
	main.use_simulation(H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D"), H.adventurer("a2", "Fighter", "D")], ON))
	H.post(main.sim, "q1", "D", 2)
	main.refresh()
	main._open_dispatch("q1", ["a1", "a2"])
	await wait_process_frames(2)
	var form := main.dispatch_form
	assert_null(form.find_child("Kit_a1", true, false), "no carrier: nobody has a list of their own")
	assert_string_contains(_texts(form), "Kit for the party")
	var shield := H.stored_uid(main.sim, "guild_shield")
	var card := form.find_child("Card_%d" % shield, true, false) as Label
	assert_not_null(card, "the shield's card is under its box")
	if card != null:
		assert_eq(card.text, Enchant.card(Enchant.of_item(main.sim.data.item_def("guild_shield")), main.sim.data))
	var draughts: Array[int] = []
	for entry: Dictionary in main.sim.armoury:
		if entry["item"] == "healing_draught":
			draughts.append(int(entry["uid"]))
	_tick(form, shield)
	_tick(form, draughts[0])
	assert_eq(form.selected_kit(), [shield, draughts[0]] as Array[int])
	var third := form.find_child("PartyKit_%d" % draughts[1], true, false) as BaseButton
	assert_true(third.disabled, "no more pieces than people")
	_press("Offer", form)
	_press("Stamp", form)
	assert_false(form.visible)
	var party: Party = main.sim.parties[0]
	assert_eq(PackedStringArray(party.kit), PackedStringArray(["guild_shield", "healing_draught"]))
	assert_eq(main.sim.find_stored(shield)["lent"], party.id, "the shield is lent")


func test_the_temple_lifts_a_curse_from_the_armoury_ledger() -> void:
	main.use_simulation(H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D")], ON))
	var uid := H.stock(main.sim, "wight_ring")
	var plain := H.stored_uid(main.sim, "guild_shield")
	main.refresh()
	await _open_book("Armoury")
	assert_null(_find("Lift_%d" % plain, main.armoury_dialog), "nothing to lift on a clean piece")
	var budget := main.sim.money.desk_budget
	_press("Lift_%d" % uid, main.armoury_dialog)
	assert_true(bool(main.sim.find_stored(uid).get("lifted", false)))
	assert_eq(main.sim.money.desk_budget, budget - main.sim.tuning.get_int("money.temple_curse"))
	await wait_process_frames(1)
	assert_null(_find("Lift_%d" % uid, main.armoury_dialog), "the ledger shows it clean")


func test_the_loot_bill_shows_each_pieces_card() -> void:
	var levels := {}
	for skill_id: String in H.content_data().skill_order:
		levels[skill_id] = 5
	main.use_simulation(H.quiet_sim({"distance_days": 1, "work_days": 1, "visible_tags": ["beasts"]},
		[H.adventurer("a1", "Fighter", "B", {"skill_levels": levels})], ON))
	H.post(main.sim, "q1", "D")
	var sent := H.send(main.sim, "q1", ["a1"])
	assert_true(bool(sent["ok"]), str(sent.get("error", "")))
	var party := main.sim.find_party(int(sent["party_id"]))
	H.end_days_until(main.sim, party.return_day)
	# The loot is rolled at the debrief: a beast hunt finds only the piece.
	var table: Array[String] = ["ashford_falchion"]
	main.sim.data.loot_tables["beasts"] = table
	main.refresh()
	_press("Debrief_%d" % party.id)
	await wait_process_frames(2)
	assert_eq(party.loot[0], "ashford_falchion")
	var card := main.debrief_dialog.loot_bill.find_child("LootCard_0", true, false) as Label
	assert_not_null(card, "the piece's card is on the bill")
	if card != null:
		assert_eq(card.text, Enchant.card(Enchant.of_item(main.sim.data.item_def("ashford_falchion")), main.sim.data))
