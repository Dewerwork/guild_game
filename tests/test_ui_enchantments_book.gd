extends GutTest
## The book of enchantments at the desk, stage DS7
## (docs/design/desk-build-brief.md, 11; enchantments-book-requirements 3
## and 6): it lies closed in its place in the reading kit and opens from it,
## a little smaller over the kit's left; its section tabs turn to their
## sections; a lit rune clicked in the glass and each pick on the rune sheet
## turn it to their lines; a click away from it (but on the sheet) puts it
## back, open at the pages it was left at; Esc puts it back before the view
## steps back; it goes down with the kit; and the clerk's hand shows in it.
## Like test_ui.gd, these press the real buttons.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const ClerkBook := preload("res://ui/desk/clerk_book.gd")
const Paper := preload("res://ui/paper/paper.gd")
const DeskArt := preload("res://ui/art/desk_art.gd")
const H := preload("res://tests/helpers.gd")
const ON := {"resolution.puzzle": true, "items.enchant": true, "items.reading": true, "calendar.segments": true,
	"calendar.slots_per_day": 3}
## Weapons, Fire and Body, +1: three runes.
const PIECE := "ashford_falchion"
## Fire and Fire, a spare cell.
const EMBER := "dragons_ember"

var main: Main


func before_each() -> void:
	main = MainScene.instantiate() as Main
	main.start_seed = 11
	main.stamp_seconds = 0.0
	main.use_settings = false
	main.skip_moves = true
	add_child_autofree(main)


func after_each() -> void:
	Paper.put_away_by_click = false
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


func _key(keycode: Key) -> InputEventKey:
	var key := InputEventKey.new()
	key.keycode = keycode
	key.pressed = true
	return key


func _click(at: Vector2, pressed: bool = true) -> InputEventMouseButton:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = pressed
	click.position = at
	click.global_position = at
	return click


func _book() -> ClerkBook:
	return main.enchantments_book


## The kit up at Reading with a piece on the mat, the glass over it.
func _reading(item_id: String = PIECE) -> int:
	main.use_simulation(H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D")], ON))
	var uid := H.stock(main.sim, item_id)
	main.refresh()
	assert_true(await main.pull_lever("reading"), "the lever goes to Reading")
	main._lay_on_mat(uid)
	_press("Glass", main.reading_kit)
	await wait_process_frames(1)
	return uid


## The rune each slot of the glass holds, by position.
func _runes(uid: int) -> Array[String]:
	var entry := main.sim.find_stored(uid)
	var all := Enchant.runes(Enchant.of_item(main.sim.data.item_def(str(entry["item"]))), main.sim.data)
	var out: Array[String] = []
	for index: int in Reading.slots(entry, main.sim.data):
		out.append(all[index])
	return out


## Whether the book shows the pages that hold a block.
func _at(block: String) -> bool:
	var on := _book().page_of_block(block)
	return on >= 0 and on == _book().page


func _wait_for_pages() -> void:
	await wait_process_frames(3)


# --- In its place, and open --------------------------------------------------------------


func test_the_book_lies_closed_in_its_place_and_opens_beside_the_kit() -> void:
	await _reading()
	var closed := _find("EnchantmentsBook", main.book_kit) as Button
	assert_not_null(closed)
	assert_true(main.book_kit.is_up and closed.is_visible_in_tree(), "up with the kit, closed in its place")
	assert_false(_book().visible)
	_press("EnchantmentsBook", main.book_kit)
	await _wait_for_pages()
	assert_true(_book().visible, "lifted from its place")
	assert_false(closed.visible, "and the place is empty while it is out")
	assert_eq(_book().scale, Vector2.ONE * Main.BOOK_BESIDE_SCALE, "a little smaller, beside the kit")
	assert_eq(_book().book, ClerkBook.ENCHANTMENTS)
	assert_true(_at("Contents"), "at its first pages")
	var sheet := main.reading_kit.sheet
	assert_false(_book().get_global_rect().intersects(sheet.get_global_rect()), "clear of the rune sheet")
	for section: String in ["aspects", "runes", "skills", "pieces", "curses", "reading", "reagents"]:
		assert_not_null(_find("ToSection_" + section, _book()), "the contents name %s" % section)


func test_the_section_tabs_turn_to_their_sections() -> void:
	await _reading()
	main.open_enchantments_book()
	await _wait_for_pages()
	assert_null(_find("Tab_A", _book()), "no letter tabs")
	for section: String in ClerkBook.SECTION_TABS:
		if section == EnchantmentsBook.ALCHEMY:
			assert_null(_find("Tab_" + section, _book()), "no alchemy tab with the bench off")
			continue
		_press("Tab_" + section, _book())
		await _wait_for_pages()
		assert_true(_at("Section_" + section), "the %s tab turns to its section" % section)
	_press("Tab_index", _book())
	await _wait_for_pages()
	assert_true(_at("Index_names"), "the last tab turns to the index")


# --- The links from the glass and the sheet ---------------------------------------------


func test_a_lit_rune_clicked_in_the_glass_turns_the_book_to_it() -> void:
	var uid := await _reading()
	var runes := _runes(uid)
	_press("Slot_0", main.reading_kit)
	await wait_process_frames(1)
	assert_false(_book().visible, "picking an unlit rune leaves the book closed")
	_press("Reagent_%s" % runes[0], main.reading_kit)
	await wait_process_frames(1)
	assert_eq(Reading.lit_count(main.sim.find_stored(uid), main.sim.data), 1)
	_press("Slot_0", main.reading_kit)
	await _wait_for_pages()
	assert_true(_book().visible, "one click opens it")
	assert_true(_at("Entry_rune_" + runes[0]), "at the rune clicked")
	assert_eq(main.reading_kit.picked, 0, "and the rune is picked as well")


func test_each_pick_on_the_rune_sheet_turns_the_book_to_its_line() -> void:
	var uid := await _reading()
	var sheet: Dictionary = main._ledger_row(uid)["reading"]["sheet"]
	var picks: Array = []
	for skill: Variant in sheet["skills"]:
		picks.append(["Skill_%s" % (str(skill) if not str(skill).is_empty() else "none"),
			"Entry_grid" if str(skill).is_empty() else "Entry_skill_" + str(skill)])
	for n: Variant in sheet["boost"]:
		picks.append(["Boost_%d" % int(n), "Entry_rune_boost"])
	for n: Variant in sheet["grants"]:
		picks.append(["Grants_%d" % int(n), "Entry_rune_grant"])
	for i: int in (sheet["marks"] as Array).size():
		var kind := str(sheet["marks"][i]["kind"])
		picks.append(["Mark_%d" % i, "Entry_mark" if kind.is_empty() else "Entry_curse_" + kind])
	assert_gt(picks.size(), 8, "the sheet offers skills, counts and marks")
	var turned_to: Array[String] = []
	for pick: Array in picks:
		var choice := _find(str(pick[0]), main.reading_kit.sheet) as BaseButton
		assert_not_null(choice, str(pick[0]))
		if choice == null:
			continue
		choice.pressed.emit()
		await _wait_for_pages()
		assert_true(_book().visible, "%s opens the book" % pick[0])
		assert_true(_book().page_of_block(str(pick[1])) >= 0, "%s is in the book" % pick[1])
		assert_true(_at(str(pick[1])), "%s turns the book to %s" % [pick[0], pick[1]])
		turned_to.append(str(pick[1]))
	assert_true(turned_to.has("Entry_rune_boost") and turned_to.has("Entry_rune_grant"))


# --- Put back, and kept -----------------------------------------------------------------


func test_a_click_away_puts_it_back_but_a_click_on_the_sheet_does_not() -> void:
	await _reading()
	main.open_enchantments_book()
	await _wait_for_pages()
	assert_true(_book().outside_puts_down)
	var sheet_at := main.reading_kit.sheet.get_global_rect().get_center()
	_book()._input(_click(sheet_at))
	main._input(_click(sheet_at, false))
	assert_true(_book().visible, "the rune sheet is a paper: picks on it keep the book open")
	var jar := _find("Reagent_soul", main.reading_kit) as Control
	var jar_at := jar.get_global_rect().get_center()
	assert_false(_book().get_global_rect().has_point(jar_at), "the jar is clear of the book")
	_book()._input(_click(jar_at))
	main._input(_click(jar_at, false))
	assert_false(_book().visible, "a click on the kit puts it back")
	assert_true((_find("EnchantmentsBook", main.book_kit) as Control).visible, "closed in its place again")


func test_it_opens_again_at_the_pages_it_was_left_at() -> void:
	await _reading()
	main.open_enchantments_book()
	await _wait_for_pages()
	_book().go_to("Section_reagents")
	await _wait_for_pages()
	var left := _book().page
	_book().put_away()
	_press("EnchantmentsBook", main.book_kit)
	await _wait_for_pages()
	assert_eq(_book().page, left, "open where it was left")
	assert_true(_at("Section_reagents"))


func test_esc_puts_it_back_before_the_view_steps_back() -> void:
	await _reading()
	main.open_enchantments_book("curse_tithe")
	await _wait_for_pages()
	assert_true(_at("Entry_curse_tithe"))
	main._input(_key(KEY_ESCAPE))
	await wait_process_frames(1)
	assert_false(_book().visible, "Esc puts the book back first")
	assert_eq(main.desk_view.lever.stop, "reading", "the kit stays up")
	assert_true(main.reading_kit.is_up)


func test_the_lever_keys_work_with_it_open_and_it_goes_down_with_the_kit() -> void:
	await _reading()
	main.open_enchantments_book("grid")
	await _wait_for_pages()
	var left := _book().page
	main._input(_key(KEY_D))
	await main.lever_settled()
	await wait_process_frames(1)
	assert_eq(main.desk_view.lever.stop, "desk", "D moves the lever with the book open")
	assert_false(_book().visible, "the book goes down with the kit")
	assert_false(main.book_kit.visible)
	assert_true(await main.pull_lever("reading"))
	assert_false(_book().visible, "it comes up closed")
	_press("EnchantmentsBook", main.book_kit)
	await _wait_for_pages()
	assert_eq(_book().page, left, "open at the pages it went down at")


func test_its_ribbons_are_kept_under_its_name() -> void:
	await _reading()
	main.open_enchantments_book("skill_weapons")
	await _wait_for_pages()
	_press("Ribbon0", _book())
	var marks: Array = main.layout.ribbons.get(ClerkBook.ENCHANTMENTS, [])
	assert_false(str(marks[0] if not marks.is_empty() else "").is_empty(), "a ribbon laid in")


# --- What it shows ---------------------------------------------------------------------


func test_a_spare_cell_read_shows_in_the_clerks_hand() -> void:
	var uid := await _reading(EMBER)
	var enchant := Enchant.of_item(main.sim.data.item_def(EMBER))
	main.open_enchantments_book("cell_fire_fire")
	await _wait_for_pages()
	var cell := _find("Entry_cell_fire_fire", _book()) as Control
	assert_not_null(cell)
	assert_null(_find("Hand", cell), "not known to the College yet")
	_book().put_away()
	main.reading_kit.call_requested.emit(uid, {"skill": "", "boost": int(enchant[Enchant.BOOST]),
		"grants": int(enchant.get("grants", 0)), "mark": "", "level": 0})
	await wait_process_frames(1)
	assert_true(bool(main.sim.find_stored(uid).get("known", false)), "the call was right")
	main.open_enchantments_book("cell_fire_fire")
	await _wait_for_pages()
	cell = _find("Entry_cell_fire_fire", _book()) as Control
	assert_not_null(_find("Hand", cell), "written in by the clerk")
	assert_not_null(_find("Learned", cell), "with the day")


func test_with_reading_off_there_is_no_book_to_open() -> void:
	main.use_simulation(H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D")], {"items.reading": false}))
	main.open_enchantments_book("grid")
	await wait_process_frames(1)
	assert_false(_book().visible)


func test_the_shelf_shows_it_in_its_blue_binding() -> void:
	var standing := _find("EnchantmentsBook", main.shelf_view) as TextureRect
	assert_not_null(standing)
	if standing != null:
		assert_eq(standing.texture, DeskArt.standing_book(24, 42, "enchantments"))
		assert_eq(standing.tooltip_text, "The book of enchantments")
