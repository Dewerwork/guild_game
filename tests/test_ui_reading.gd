extends GutTest
## The screen for reading at the desk, stage K3
## (docs/design/dispatch-puzzle-build-brief.md, 8), in the reading kit (desk
## build brief DS5): with the switch on, a found piece in the stock ledger
## shows only what the glass shows and offers to go under the glass. The
## lever brings the kit up with the piece on its mat; swinging the glass over
## it opens the reading, a jar laid on a rune tests it, the rune sheet
## crosses off what it cannot be, and the call names the card. Like
## test_ui.gd, these press the real buttons.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")
const ON := {"resolution.puzzle": true, "items.enchant": true, "items.reading": true, "calendar.segments": true,
	"calendar.slots_per_day": 3}
const PIECE := "ashford_falchion"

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
	if _enabled(button):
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


func _open_ledger() -> void:
	for i: int in range(4):
		if main.view_manager.current() == "desk":
			break
		main._input(_key(KEY_ESCAPE))
		await wait_process_frames(1)
	await main.go_to_shelf()
	_press("Armoury", main.shelf_view)
	await wait_process_frames(1)


## The rune each slot of the glass holds, by position: the truth, for the
## test to know which reagent to lay.
func _runes(uid: int) -> Array[String]:
	var entry := main.sim.find_stored(uid)
	var all := Enchant.runes(Enchant.of_item(main.sim.data.item_def(PIECE)), main.sim.data)
	var out: Array[String] = []
	for index: int in Reading.slots(entry, main.sim.data):
		out.append(all[index])
	return out


func _slots_left() -> int:
	return main.sim.calendar.slots_left


## The row's reading for the piece, as the sim has it now.
func _open(uid: int) -> bool:
	return Reading.is_open(main.sim.find_stored(uid), main.sim)


func test_a_found_piece_is_read_under_the_glass_and_called() -> void:
	main.use_simulation(H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D")], ON))
	var uid := H.stock(main.sim, PIECE)
	main.refresh()
	await _open_ledger()
	var does := _find("Does_%d" % uid, main.armoury_dialog) as Label
	assert_not_null(does)
	if does != null:
		assert_eq(does.text, "Unread. The glass shows 3 runes.", "the ledger shows only what the glass does")
	var before := _slots_left()
	_press("Read_%d" % uid, main.armoury_dialog)
	await main.lever_settled()
	await wait_process_frames(1)
	var kit := main.reading_kit
	assert_false(main.armoury_dialog.visible, "the ledger is put away")
	assert_eq(main.view_manager.current(), "desk", "up at the desk")
	assert_eq(main.desk_view.lever.stop, "reading", "the lever at Reading (DB-11)")
	assert_true(kit.is_up and kit.visible, "the reading kit up")
	assert_eq(kit.uid, uid, "the piece laid on the mat")
	assert_false(_open(uid), "laid on the mat, not opened yet")
	assert_eq(_slots_left(), before, "and no time spent")
	assert_true(kit.glass.visible, "the glass parked beside it")
	assert_true(bool(_find("Reagent_fire", kit).get("disabled")), "no jar to work before the glass is over it")
	_press("Glass", kit)
	await wait_process_frames(1)
	assert_true(_open(uid), "the glass swung over it opens the reading")
	assert_eq(_slots_left(), before - 1, "for a time slot")
	assert_true(kit.lens.visible, "the strip of rough shapes shows")
	assert_false(bool(_find("Reagent_fire", kit).get("disabled")), "the jars in reach")
	var runes := _runes(uid)
	for position: int in runes.size():
		_press("Slot_%d" % position, kit)
		await wait_process_frames(1)
		var aspect := runes[position] if main.sim.data.aspects.has(runes[position]) else "earth"
		_press("Reagent_%s" % aspect, kit)
		await wait_process_frames(1)
	assert_eq(Reading.lit_count(main.sim.find_stored(uid), main.sim.data), 3, "every rune lit")
	assert_eq(_slots_left(), before - 1, "the tests take no more time")
	# The sheet leaves one of each, so the call names it already.
	assert_eq(kit.guess["skill"], "weapons")
	assert_eq(int(kit.guess["boost"]), 1)
	_press("MakeCall", kit)
	await wait_process_frames(1)
	assert_true(bool(main.sim.find_stored(uid).get("known", false)), "the call was right")
	assert_eq(kit.uid, -1, "the mat is bare once the piece is read")
	assert_string_contains(kit.note_text(), "is read", "and the sheet says so")


func test_a_piece_dropped_on_the_mat_is_not_opened_until_the_glass_is_swung() -> void:
	main.use_simulation(H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D")], ON))
	var uid := H.stock(main.sim, PIECE)
	main.sim.move_item(uid, "desk")
	main.refresh()
	await wait_process_frames(1)
	var key := "item:%d" % uid
	assert_not_null(main.desk_view.piece_for(key), "the piece lies on the desk")
	main.pick_up_thing(uid)
	assert_true(main.hands.holding(key), "taken in hand")
	assert_true(await main.pull_lever("reading"))
	var before := _slots_left()
	var kit := main.reading_kit
	_press("Mat", kit)
	await wait_process_frames(1)
	assert_eq(kit.uid, uid, "dropped on the mat")
	assert_false(main.hands.holding(key), "out of the hand")
	assert_null(main.desk_view.piece_for(key), "and not also lying on the desk")
	assert_false(_open(uid), "not opened yet")
	assert_eq(_slots_left(), before, "no time spent")
	_press("Glass", kit)
	await wait_process_frames(1)
	assert_true(_open(uid))
	assert_eq(_slots_left(), before - 1, "swinging the glass spends the time slot")


func test_an_unread_piece_lying_at_the_desk_goes_on_the_bare_mat() -> void:
	main.use_simulation(H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D")], ON))
	var uid := H.stock(main.sim, PIECE)
	main.sim.move_item(uid, "desk")
	main.refresh()
	assert_true(await main.pull_lever("reading"))
	_press("Mat", main.reading_kit)
	await wait_process_frames(1)
	assert_eq(main.reading_kit.uid, uid, "the piece lying at the desk is laid on the mat (DB-11)")


func test_a_segment_is_spent_once_a_day_and_a_half_read_piece_comes_back_as_it_was() -> void:
	main.use_simulation(H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D")], ON))
	var uid := H.stock(main.sim, PIECE)
	main.refresh()
	await _open_ledger()
	_press("Read_%d" % uid, main.armoury_dialog)
	await main.lever_settled()
	var kit := main.reading_kit
	var before := _slots_left()
	_press("Glass", kit)
	await wait_process_frames(1)
	var runes := _runes(uid)
	var lit := runes.find(Enchant.BOOST)
	_press("Slot_%d" % lit, kit)
	_press("Reagent_earth", kit)
	await wait_process_frames(1)
	var sheet := kit.sheet
	var grants := sheet.find_child("ChooseGrants", true, false)
	var pick: BaseButton = null
	if grants != null and grants.get_child_count() > 1:
		pick = grants.get_child(0) as BaseButton
		pick.pressed.emit()
	var guess: Dictionary = kit.guess.duplicate()
	var lit_count := Reading.lit_count(main.sim.find_stored(uid), main.sim.data)
	await main.pull_lever("desk")
	assert_false(kit.visible, "the kit went down")
	await main.pull_lever("reading")
	assert_eq(kit.uid, uid, "the piece came back up on the mat (DR-30)")
	assert_eq(kit.picked, lit, "the rune picked as it was")
	assert_eq(kit.guess, guess, "the call's picks as they were")
	assert_true(kit.lens.visible, "the glass still over it: open for the day")
	assert_eq(Reading.lit_count(main.sim.find_stored(uid), main.sim.data), lit_count)
	assert_false(kit.glass.visible, "nothing to swing again today")
	assert_eq(_slots_left(), before - 1, "one time slot for the day, however often it comes up")


func test_a_jar_dragged_onto_a_rune_tests_it() -> void:
	main.use_simulation(H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D")], ON))
	var uid := H.stock(main.sim, PIECE)
	main.refresh()
	await _open_ledger()
	_press("Read_%d" % uid, main.armoury_dialog)
	await main.lever_settled()
	var kit := main.reading_kit
	_press("Glass", kit)
	await wait_process_frames(1)
	var runes := _runes(uid)
	var position := runes.find(Enchant.BOOST)
	var slot := _find("Slot_%d" % position, kit) as Control
	var jar := _find("Reagent_wind", kit) as Control
	assert_not_null(slot)
	assert_not_null(jar)
	if slot == null or jar == null:
		return
	# Pressed on the jar, carried past the drag distance and let go over the rune.
	var from := jar.get_global_rect().get_center()
	var to := slot.get_global_rect().get_center()
	_mouse_button(from, true)
	await wait_process_frames(1)
	for step: int in range(1, 6):
		_mouse_move(from.lerp(to, (step - 1) / 5.0), from.lerp(to, step / 5.0))
		await wait_process_frames(1)
	_mouse_button(to, false)
	await wait_process_frames(2)
	var entry := main.sim.find_stored(uid)
	var note: Dictionary = (entry.get("notes", {}) as Dictionary).get(str(position), {})
	assert_true((note.get("not", []) as Array).has("wind"), "the jar's reagent was laid on that rune")
	assert_eq(kit.picked, position, "and the rune is the one picked")


func _mouse_button(at: Vector2, pressed: bool) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = pressed
	click.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	click.position = at
	click.global_position = at
	get_viewport().push_input(click, true)


func _mouse_move(from: Vector2, at: Vector2) -> void:
	var move := InputEventMouseMotion.new()
	move.button_mask = MOUSE_BUTTON_MASK_LEFT
	move.relative = at - from
	move.position = at
	move.global_position = at
	get_viewport().push_input(move, true)


func test_a_reagent_that_does_nothing_is_written_on_the_rune() -> void:
	main.use_simulation(H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D")], ON))
	var uid := H.stock(main.sim, PIECE)
	main.refresh()
	await _open_ledger()
	_press("Read_%d" % uid, main.armoury_dialog)
	await main.lever_settled()
	var kit := main.reading_kit
	_press("Glass", kit)
	await wait_process_frames(1)
	var runes := _runes(uid)
	var boost := runes.find(Enchant.BOOST)
	_press("Reagent_wind", kit)
	assert_string_contains(kit.note_text(), "Pick a rune", "a jar clicked with no rune picked says what to do")
	_press("Slot_%d" % boost, kit)
	await wait_process_frames(1)
	_press("Reagent_wind", kit)
	await wait_process_frames(1)
	assert_string_contains(_texts(kit.sheet), "Hawk down did nothing")
	assert_string_contains(kit.note_text(), "Not that one")


## A reagent stays in the stores for the glass: the dispatch form never
## offers one as kit, though it offers the piece beside it.
func test_the_dispatch_form_offers_no_reagent_as_kit() -> void:
	main.use_simulation(H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D")], ON))
	var uid := H.stock(main.sim, PIECE)
	H.post(main.sim, "q1", "D", 1)
	main.refresh()
	main._open_dispatch("q1", ["a1"])
	await wait_process_frames(2)
	var form := main.dispatch_form
	assert_not_null(form.find_child("PartyKit_%d" % uid, true, false), "the piece may go")
	var reagents := 0
	for entry: Dictionary in main.sim.armoury:
		if str(main.sim.data.item_def(str(entry["item"])).get("kind", "")) == Reading.KIND:
			reagents += 1
			assert_null(form.find_child("PartyKit_%d" % int(entry["uid"]), true, false), "%s stays home" % entry["item"])
	assert_gt(reagents, 0, "the stores hold reagents")


## While the reading is tried out, the game itself starts every new campaign
## with the test shelf (ui/main.gd); tests and tools, which keep no settings,
## start without it.
func test_the_game_starts_with_the_test_shelf_while_it_is_switched_on() -> void:
	var fresh := Main.new()
	fresh.use_settings = true
	assert_eq(fresh._wants_reading_test(), Main.READING_TEST_SHELF, "the game, as the switch says")
	fresh.use_settings = false
	assert_false(fresh._wants_reading_test(), "tests and tools play without it unless they ask")
	fresh.free()
	var stores: Array = main.sim.armoury.filter(func(entry: Dictionary) -> bool: return Reading.is_unread(entry, main.sim.data))
	assert_eq(stores.size(), 0, "this test's campaign has no shelf")
