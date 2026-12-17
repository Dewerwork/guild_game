extends GutTest
## The alchemy kit at the desk, stage K10
## (docs/design/dispatch-puzzle-build-brief.md, 15; desk build brief section
## 12; desk redesign section 7): with the bench on, the lever brings the kit
## up at Alchemy. A material picked in the tray, or dragged, is dropped in a
## tool, and the tool clicked works it into its dish; a jar on the rack
## clicked makes its reagent from the stocks. A tool refuses what does not
## suit it, a material comes back out at a click, and what lies in the tools
## stays while the kit is down. Like test_ui.gd, these press the real buttons.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")
const ON := {"resolution.puzzle": true, "items.enchant": true, "items.reading": true, "items.alchemy": true}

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


func _key(keycode: Key) -> void:
	var key := InputEventKey.new()
	key.keycode = keycode
	key.pressed = true
	main._input(key)


## The desk with the bench on and these materials in the stores, the
## alchemy kit up. Returns the materials' uids.
func _at_the_bench(materials: Array[String], overrides: Dictionary = ON) -> Array[int]:
	main.use_simulation(H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D")], overrides))
	var uids: Array[int] = []
	for item: String in materials:
		uids.append(H.stock(main.sim, item))
	main.refresh()
	await wait_process_frames(1)
	_key(KEY_A)
	await main.lever_settled()
	await wait_process_frames(1)
	return uids


func _kit() -> Node:
	return main.alchemy_kit


func _held(item: String) -> int:
	var count := 0
	for entry: Dictionary in main.sim.armoury:
		if str(entry["item"]) == item:
			count += 1
	return count


func test_a_material_is_ground_and_a_reagent_made_from_the_powder() -> void:
	var uids := await _at_the_bench(["boar_tusks"])
	var kit := main.alchemy_kit
	assert_eq(main.kit_up, "alchemy", "the lever brings the kit up at Alchemy")
	assert_true(kit.visible, "the alchemy kit is up")
	for process: String in ["grind", "steep", "distil", "burn"]:
		assert_not_null(_find("Tool_%s" % process, kit), "the %s's tool stands in the kit" % process)
	var place := _find("Material_boar_tusks", kit) as Control
	assert_not_null(place, "the tusks lie in the tray")
	assert_eq((place.find_child("Count", true, false) as Label).text, "1")
	assert_eq((_find("Recipe_red_clay", kit) as Control).modulate, Color(0.75, 0.72, 0.7), "no stocks for red clay yet")
	_press("Material_boar_tusks", kit)
	_press("Tool_grind", kit)
	await wait_process_frames(1)
	assert_eq(kit.held.get("grind", []), [uids[0]], "the tusks lie in the mortar")
	assert_not_null((_find("Content_grind_0", kit) as Control).find_child("Picture", true, false), "and show there")
	assert_eq((_find("Material_boar_tusks", kit).find_child("Count", true, false) as Label).text, "0",
		"none left in the tray")
	assert_eq(_held("boar_tusks"), 1, "nothing is used until the tool is worked")
	_press("Tool_grind", kit)
	await wait_process_frames(1)
	assert_eq(_held("boar_tusks"), 0, "worked: the tusks are used")
	assert_eq(Alchemy.stock(main.sim, "powder", "earth"), 1, "a measure of earth powder in the dish")
	assert_eq(kit.held.get("grind", []), [], "the mortar is empty again")
	assert_eq(kit.note_text(), "The mortar gives earth powder.")
	var heap := _find("Heap_powder_earth", kit) as Control
	assert_eq((heap.find_child("Count", true, false) as Label).text, "1", "the dish shows it")
	assert_null(_find("Material_boar_tusks", kit), "the tray holds no tusks now")
	assert_eq((_find("Recipe_red_clay", kit) as Control).modulate, Color.WHITE, "red clay can be made")
	var clay := _held("red_clay")
	_press("Recipe_red_clay", kit)
	await wait_process_frames(1)
	assert_eq(_held("red_clay"), clay + 1, "a measure of red clay goes to the stores")
	assert_eq(Alchemy.stock(main.sim, "powder", "earth"), 0, "from the powder")
	assert_eq(kit.note_text(), "A measure of red clay goes to the stores.")


func test_a_tool_refuses_what_does_not_suit_it() -> void:
	var uids := await _at_the_bench(["troll_blood", "venom_sac", "boar_tusks", "wolf_pelts"])
	var kit := main.alchemy_kit
	_press("Material_troll_blood", kit)
	_press("Tool_grind", kit)
	assert_eq(kit.note_text(), "Troll blood is not dry enough for the mortar.")
	assert_eq(kit.held.get("grind", []), [], "and it stays in the tray")
	_press("Material_venom_sac", kit)
	_press("Tool_distil", kit)
	assert_eq(kit.held.get("distil", []), [uids[1]])
	_press("Tool_distil", kit)
	assert_string_contains(kit.note_text(), "Distil takes two materials", "the still waits for its second")
	_press("Material_boar_tusks", kit)
	_press("Tool_distil", kit)
	assert_eq(kit.note_text(), "Distil needs materials of one aspect.")
	_press("Material_wolf_pelts", kit)
	_press("Tool_distil", kit)
	assert_eq(kit.held.get("distil", []), [uids[1], uids[3]], "two of the body's")
	_press("Tool_distil", kit)
	await wait_process_frames(1)
	assert_eq(Alchemy.stock(main.sim, "essence", "body"), 1, "the still makes body essence")
	assert_eq(kit.note_text(), "The still gives body essence.")


func test_a_material_comes_back_out_and_the_tools_keep_theirs_while_down() -> void:
	var uids := await _at_the_bench(["rare_herbs", "wolf_pelts"])
	var kit := main.alchemy_kit
	_press("Material_rare_herbs", kit)
	_press("Tool_steep", kit)
	_press("Material_wolf_pelts", kit)
	_press("Tool_burn", kit)
	assert_eq(kit.held.get("steep", []), [uids[0]])
	_key(KEY_D)
	await main.lever_settled()
	assert_false(kit.visible, "the kit goes down")
	_key(KEY_A)
	await main.lever_settled()
	await wait_process_frames(1)
	assert_eq(kit.held.get("steep", []), [uids[0]], "the herbs still lie in the kettle (DR-30)")
	assert_eq(kit.held.get("burn", []), [uids[1]])
	_press("Content_steep_0", kit)
	await wait_process_frames(1)
	assert_eq(kit.held.get("steep", []), [], "a click takes them out again")
	assert_eq((_find("Material_rare_herbs", kit).find_child("Count", true, false) as Label).text, "1", "back in the tray")


func test_a_jar_the_stocks_do_not_answer_says_what_it_needs() -> void:
	await _at_the_bench([])
	var kit := main.alchemy_kit
	var wax := _held("grave_wax")
	_press("Recipe_grave_wax", kit)
	assert_eq(kit.note_text(), "Grave wax needs soul essence and soul ash.")
	assert_eq(_held("grave_wax"), wax, "nothing made")
	assert_not_null(_find("Empty", kit), "the tray says it is empty")


func test_a_material_dragged_to_a_tool_goes_in() -> void:
	var uids := await _at_the_bench(["crystal_shards"])
	var kit := main.alchemy_kit
	var place := _find("Material_crystal_shards", kit) as Control
	var tool := _find("Tool_grind", kit) as Control
	assert_not_null(place)
	assert_not_null(tool)
	if place == null or tool == null:
		return
	# Pressed on the shards, carried past the drag distance and let go over the mortar.
	var from := place.get_global_transform_with_canvas() * (place.size / 2.0)
	var to := tool.get_global_transform_with_canvas() * (tool.size / 2.0)
	# The test runner's own output may lie over the tray's corner of the
	# window: it lets the mouse through for the drag.
	var covers := {}
	for i: int in range(16):
		_mouse_move(from, from, 0)
		await wait_process_frames(1)
		var over := get_viewport().gui_get_hovered_control()
		if over == null or over == place or place.is_ancestor_of(over):
			break
		covers[over] = over.mouse_filter
		over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mouse_button(from, true)
	await wait_process_frames(1)
	for step: int in range(1, 6):
		_mouse_move(from.lerp(to, (step - 1) / 5.0), from.lerp(to, step / 5.0))
		await wait_process_frames(1)
	_mouse_button(to, false)
	await wait_process_frames(2)
	for cover: Control in covers:
		cover.mouse_filter = covers[cover]
	assert_eq(kit.held.get("grind", []), [uids[0]], "dropped in the mortar")


func _mouse_button(at: Vector2, pressed: bool) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = pressed
	click.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	click.position = at
	click.global_position = at
	get_viewport().push_input(click, true)


func _mouse_move(from: Vector2, at: Vector2, mask: int = MOUSE_BUTTON_MASK_LEFT) -> void:
	var move := InputEventMouseMotion.new()
	move.button_mask = mask
	move.relative = at - from
	move.position = at
	move.global_position = at
	get_viewport().push_input(move, true)


func _at(block: String) -> bool:
	var on := main.enchantments_book.page_of_block(block)
	return main.enchantments_book.visible and on >= 0 and on == main.enchantments_book.page


func test_an_empty_tool_and_a_jar_not_ready_turn_the_book() -> void:
	await _at_the_bench([])
	var kit := main.alchemy_kit
	var first: Dictionary = main.sim.bench_view()["processes"][0]
	_press("Tool_%s" % first["id"], kit)
	await wait_process_frames(3)
	assert_true(_at("Entry_process_%s" % first["id"]), "the book lifted beside the kit, at the tool's process (requirements 3.1)")
	assert_not_null(main.enchantments_book.find_child("Tab_alchemy", true, false), "with a tab for the alchemy section")
	var recipe: Dictionary = main.sim.bench_view()["recipes"][0]
	_press("Recipe_%s" % recipe["id"], kit)
	await wait_process_frames(3)
	assert_true(_at("Entry_recipe_%s" % recipe["id"]), "a jar the stocks do not answer turns it to the recipe")
	_press("Tab_alchemy", main.enchantments_book)
	await wait_process_frames(3)
	assert_true(_at("Section_alchemy"), "the tab turns to the section")


func test_with_the_bench_off_the_stop_is_pinned() -> void:
	main.use_simulation(H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D")], ON.merged({"items.alchemy": false}, true)))
	main.refresh()
	await wait_process_frames(1)
	assert_true((main.desk_view.lever.find_child("Pin_alchemy", true, false) as Control).visible, "pinned (DB-10)")
	_key(KEY_A)
	await main.lever_settled()
	assert_eq(main.kit_up, "", "nothing comes up")
	assert_true(main.sim.bench_view().is_empty())
