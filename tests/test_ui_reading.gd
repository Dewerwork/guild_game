extends GutTest
## The screen for reading at the desk, stage K3
## (docs/design/dispatch-puzzle-build-brief.md, 8): with the switch on, a
## found piece in the stock ledger shows only what the glass shows and
## offers to go under the glass; the reading paper lays a reagent on a rune
## picked on the strip, crosses off the sheet, and makes the call. Like
## test_ui.gd, these press the real buttons.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")
const ON := {"resolution.puzzle": true, "items.enchant": true, "items.reading": true}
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


func test_a_found_piece_is_read_under_the_glass_and_called() -> void:
	main.use_simulation(H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D")], ON))
	var uid := H.stock(main.sim, PIECE)
	main.refresh()
	await _open_ledger()
	var does := _find("Does_%d" % uid, main.armoury_dialog) as Label
	assert_not_null(does)
	if does != null:
		assert_eq(does.text, "Unread. The glass shows 3 runes.", "the ledger shows only what the glass does")
	_press("Read_%d" % uid, main.armoury_dialog)
	await wait_process_frames(1)
	assert_true(main.reading_paper.visible, "the reading paper is laid out")
	assert_false(main.armoury_dialog.visible, "the ledger is put away")
	assert_true(bool(_find("Reagent_fire", main.reading_paper).get("disabled")), "no reagent before a rune is picked")
	var runes := _runes(uid)
	for position: int in runes.size():
		_press("Slot_%d" % position, main.reading_paper)
		await wait_process_frames(1)
		var aspect := runes[position] if main.sim.data.aspects.has(runes[position]) else "earth"
		_press("Reagent_%s" % aspect, main.reading_paper)
		await wait_process_frames(1)
	assert_eq(Reading.lit_count(main.sim.find_stored(uid), main.sim.data), 3, "every rune lit")
	# The sheet leaves one of each, so the call names it already.
	assert_eq(main.reading_paper.guess["skill"], "weapons")
	assert_eq(int(main.reading_paper.guess["boost"]), 1)
	_press("MakeCall", main.reading_paper)
	await wait_process_frames(1)
	assert_true(bool(main.sim.find_stored(uid).get("known", false)), "the call was right")
	assert_false(main.reading_paper.visible, "the paper is put away once the piece is read")
	does = _find("Does_%d" % uid, main.armoury_dialog) as Label
	if does != null:
		assert_eq(does.text, Enchant.card(Enchant.of_item(main.sim.data.item_def(PIECE)), main.sim.data),
			"the ledger shows its card")


func test_a_reagent_that_does_nothing_is_written_on_the_slot() -> void:
	main.use_simulation(H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D")], ON))
	var uid := H.stock(main.sim, PIECE)
	main.refresh()
	await _open_ledger()
	_press("Read_%d" % uid, main.armoury_dialog)
	await wait_process_frames(1)
	var runes := _runes(uid)
	var boost := runes.find(Enchant.BOOST)
	_press("Slot_%d" % boost, main.reading_paper)
	await wait_process_frames(1)
	_press("Reagent_wind", main.reading_paper)
	await wait_process_frames(1)
	assert_string_contains(_texts(main.reading_paper), "Hawk down did nothing")
	assert_string_contains(main.reading_paper.note_text(), "Not that one")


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
