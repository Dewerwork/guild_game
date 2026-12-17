extends GutTest
## The two books on screen, stage K5b (docs/design/dispatch-puzzle-build-brief.md,
## 10.5): the Bestiary and the Book of Perils stand in the drawer beside
## the tracking book with the facts on, and open on the desk as books of
## facing pages: a contents page, a page for each entry with a plate at the
## top, print for what was printed and the clerk's hand for what was
## learned, indexes whose lines are links, letter tabs, and two ribbons kept
## in the layout record. In the talk view they lie closed along the right
## half's bottom edge and open over the papers (desk build brief DS6,
## DR-9a, DR-9b); a trader who copies pages sells one from its entry. Like
## test_ui.gd, these press the real buttons.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")
const BOOKS := preload("res://tests/book_fixtures.gd")
const ClerkBook := preload("res://ui/desk/clerk_book.gd")
const TalkView := preload("res://ui/views/talk_view.gd")
const Layout := preload("res://ui/layout.gd")
const ON := {"resolution.puzzle": true, "interview.facts": true}
const LEARNING := {"resolution.puzzle": true, "interview.facts": true, "books.learning": true}
const QUEST := {"true_rank": "E", "claimed_rank": "E", "visible_tags": ["beasts"], "distance_days": 0,
	"facts": {"creature": "rat", "count": "pack", "signs": ["sacks_chewed"], "described": "Sacks chewed through."}}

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


func _use(overrides: Dictionary = ON) -> void:
	main.use_simulation(H.quiet_sim(QUEST, [H.adventurer("a1", "Ranger", "D", {"skill_levels": {"tracking": 2},
		"skills_proven": {"tracking": "card"}})], overrides, BOOKS.extras()))
	H.post(main.sim, "q1", "E")
	main.refresh()


func _press(root: Node, node_name: String) -> void:
	var button := root.find_child(node_name, true, false) as BaseButton
	assert_not_null(button, "%s has %s" % [root.name, node_name])
	if button != null:
		assert_false(button.disabled, "%s can be pressed" % node_name)
		button.pressed.emit()


func _bestiary() -> ClerkBook:
	return main.clerk_books["bestiary"] as ClerkBook


## Takes a book down as the clerk does: the bestiary and the book of perils
## from the bookends on the desk (DS3), the ledgers from the drawer under it.
func _open_from_drawer(node_name: String) -> void:
	var book := main.desk_view.find_child(node_name, true, false) as BaseButton
	if book == null:
		await main.go_to_shelf()
		book = main.shelf_view.find_child(node_name, true, false) as BaseButton
	assert_not_null(book, "the bookends or the drawer hold %s" % node_name)
	if book != null:
		book.pressed.emit()
	await wait_process_frames(3)


## The texts of every label under a node.
func _texts(root: Node) -> String:
	var out: Array[String] = []
	for label: Node in root.find_children("*", "Label", true, false):
		out.append((label as Label).text)
	for button: Node in root.find_children("*", "Button", true, false):
		out.append((button as Button).text)
	return "\n".join(PackedStringArray(out))


func test_the_bookends_hold_the_two_books_with_the_facts_on() -> void:
	_use()
	await wait_process_frames(1)
	for node_name: String in ["BestiaryBook", "PerilsBook"]:
		var book := main.desk_view.find_child(node_name, true, false) as Control
		assert_not_null(book, node_name)
		if book != null:
			assert_true(book.is_visible_in_tree(), "%s stands in the bookends on the desk" % node_name)
		assert_null(main.shelf_view.find_child(node_name, true, false), "%s is not in the drawer" % node_name)
	_use({"resolution.puzzle": true})
	await wait_process_frames(1)
	for node_name: String in ["BestiaryBook", "PerilsBook"]:
		var book := main.desk_view.find_child(node_name, true, false) as Control
		assert_true(book == null or not book.is_visible_in_tree(), "no %s with the facts off" % node_name)


func test_a_book_opens_at_its_contents_and_its_links_turn_the_pages() -> void:
	_use()
	await _open_from_drawer("BestiaryBook")
	var book := _bestiary()
	assert_true(book.visible, "the Bestiary is open")
	assert_eq(book.page, 0, "at its contents")
	assert_not_null(book.find_child("ToIndex_names", true, false), "the contents name the index of names")
	_press(book, "ToIndex_signs")
	await wait_process_frames(2)
	assert_eq(book.page, book.page_of_block("Index_signs"), "turned to the index of signs")
	# "sheep turned to stone" is a sign of two entries: each name a link.
	var line := book.find_child("IndexLine_signs_*", true, false)
	assert_not_null(line)
	var stone: Node = null
	for found: Node in book.find_children("IndexLine_signs_*", "", true, false):
		if _texts(found).contains("sheep turned to stone"):
			stone = found
	assert_not_null(stone, "the sign is in the index")
	if stone != null:
		assert_not_null(stone.find_child("Link_lizard", true, false))
		assert_not_null(stone.find_child("Link_bird", true, false))
		_press(stone, "Link_lizard")
		await wait_process_frames(2)
		assert_eq(book.page, book.page_of_block("Entry_lizard"), "turned to the lizard's page")
	assert_eq(main.view_manager.current(), "desk", "opened on the desk")
	book.put_away()
	await wait_process_frames(3)


func test_each_entry_has_its_page_with_a_plate_and_its_name() -> void:
	_use()
	await _open_from_drawer("BestiaryBook")
	var book := _bestiary()
	for id: String in ["rat", "spirit", "lizard", "bird", "hydra", "goblin", "wasp"]:
		var head := book.find_child("Entry_" + id, true, false)
		assert_not_null(head, "%s has a page" % id)
		if head != null:
			assert_not_null(head.find_child("Plate_" + id, true, false), "with an empty plate at the top")
	var rat := book.find_child("EntryName_rat", true, false) as Label
	assert_eq(rat.text, "Rat")
	assert_string_contains(_texts(book), "sacks chewed through")
	book.put_away()
	await wait_process_frames(3)


func test_what_was_learned_is_in_the_clerks_hand_and_the_rest_is_blank() -> void:
	_use(LEARNING)
	Books.learn(main.sim, Books.BESTIARY, "spirit", ["lore"], "debrief", "Bryn Holt's party")
	main.sim.changed()
	main.refresh()
	await _open_from_drawer("BestiaryBook")
	var book := _bestiary()
	var learned: Node = null
	var blanks := 0
	for row: Node in book.find_children("Row_spirit_*", "", true, false):
		if row.find_child("Hand", false, false) != null:
			learned = row
		if row.find_child("Blank", false, false) != null:
			blanks += 1
	assert_not_null(learned, "the lore, in the clerk's hand")
	if learned != null:
		assert_string_contains((learned.find_child("Hand", false, false) as Label).text, "Drowned")
		assert_not_null(learned.find_child("Learned", false, false), "with the day and where from")
	assert_gt(blanks, 0, "an uncommon copy leaves fields blank")
	for row: Node in book.find_children("Row_rat_*", "", true, false):
		assert_null(row.find_child("Hand", false, false), "a common entry is all print")
	book.put_away()
	await wait_process_frames(3)


func test_the_letter_tabs_turn_to_their_letter() -> void:
	_use()
	await _open_from_drawer("BestiaryBook")
	var book := _bestiary()
	var tabs: Array[String] = []
	for tab: Node in book.find_child("LetterTabs", true, false).get_children():
		tabs.append(str(tab.name))
	assert_eq(tabs, ["Tab_B", "Tab_G", "Tab_H", "Tab_L", "Tab_R", "Tab_S", "Tab_W"] as Array[String])
	_press(book, "Tab_S")
	await wait_process_frames(2)
	assert_eq(book.page, book.page_of_block("Entry_spirit"))
	_press(book, "Tab_B")
	await wait_process_frames(2)
	assert_eq(book.page, book.page_of_block("Entry_bird"))
	book.put_away()
	await wait_process_frames(3)


func test_a_ribbon_is_laid_in_turned_to_taken_out_and_kept() -> void:
	_use()
	await _open_from_drawer("BestiaryBook")
	var book := _bestiary()
	book.go_to("Entry_lizard")
	await wait_process_frames(2)
	var at := book.page
	_press(book, "Ribbon0")
	assert_eq(str(main.layout.ribbons["bestiary"][0]), str(book.ribbons()[0]), "kept in the layout record")
	assert_eq(book.page_of_block(str(book.ribbons()[0])), at, "laid in at the pages shown")
	book.turn_to(0)
	_press(book, "Ribbon0")
	await wait_process_frames(2)
	assert_eq(book.page, at, "the ribbon turns to its pages")
	var saved := Layout.new()
	saved.from_dict(main.layout.to_dict())
	assert_eq(str(saved.ribbons["bestiary"][0]), str(book.ribbons()[0]), "saved with the game")
	_press(book, "Ribbon0")
	assert_eq(str(book.ribbons()[0]), "", "taken out")
	assert_eq(str(main.layout.ribbons["bestiary"][0]), "")
	book.put_away()
	await wait_process_frames(3)


func test_the_books_lie_along_the_talk_views_edge_and_open_over_the_papers() -> void:
	_use()
	main._open_dispatch("q1", ["a1"])
	await wait_process_frames(2)
	assert_eq(main.view_manager.current(), "talk", "at the counter")
	var form := main.dispatch_form
	assert_null(form.find_child("LookUp", true, false), "the form names no book: they lie along the edge")
	var edge := main.talk_view.book_button("perils")
	assert_true(edge.is_visible_in_tree(), "the Book of Perils lies closed along the edge")
	assert_true(main.talk_view.book_button("bestiary").is_visible_in_tree(), "and the Bestiary")
	assert_gt(edge.get_global_rect().position.x, main.talk_view.get_global_rect().position.x + TalkView.HALF * main.talk_view.get_global_transform().get_scale().x - 1.0,
		"on the right half")
	edge.pressed.emit()
	await wait_process_frames(3)
	var perils := main.clerk_books["perils"] as ClerkBook
	assert_true(perils.visible, "the Book of Perils is open")
	assert_almost_eq(perils.scale.x, Main.BOOK_BESIDE_SCALE, 0.001, "a little smaller, to fit the half")
	assert_true(perils.get_global_rect().intersects(form.get_global_rect()), "over the papers")
	assert_true(main.get_global_rect().grow(0.5).encloses(perils.get_global_rect()), "inside the picture")
	main.talk_view.book_button("bestiary").pressed.emit()
	await wait_process_frames(3)
	var book := _bestiary()
	assert_true(book.visible, "the Bestiary is open")
	assert_false(perils.visible, "one book open at a time")
	assert_eq(main.view_manager.current(), "talk", "the counter stays")
	# Working the form under it leaves the book open.
	(form.find_child("Offer", true, false) as BaseButton).pressed.emit()
	await wait_process_frames(2)
	assert_true(book.visible, "still open while the job is offered on the form")
	main.talk_view.book_button("bestiary").pressed.emit()
	await wait_process_frames(3)
	assert_false(book.visible, "a click on it again closes it")
	main.talk_view.book_button("bestiary").pressed.emit()
	await wait_process_frames(3)
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	main._input(esc)
	await wait_process_frames(3)
	assert_false(book.visible, "Esc closes it")
	assert_true(form.visible, "and the form stays")
	main.talk_view.book_button("perils").pressed.emit()
	await wait_process_frames(3)
	main.put_away_form()
	await wait_process_frames(3)
	assert_false(perils.visible, "the book stays in the talk view when it is left")


func test_no_books_lie_along_the_edge_with_the_facts_off_or_in_a_room() -> void:
	_use({"resolution.puzzle": true})
	assert_false(main.talk_view.book_button("bestiary").visible, "no Bestiary with the facts off")
	_use()
	assert_true(main.talk_view.book_button("bestiary").visible)
	main.talk_view.set_place(main.talk_view.get_node("Desk").texture)
	assert_false(main.talk_view.book_button("bestiary").is_visible_in_tree(), "a room's talk has no books")
	main.talk_view.set_place(null)


func test_a_copied_page_is_bought_from_its_entry() -> void:
	_use(LEARNING)
	var trader: Market.Trader = null
	for each: Market.Trader in main.sim.traders:
		if bool(main.sim.data.trader_def(each.id).get("pages", false)):
			each.visiting = true
			trader = each
	assert_not_null(trader)
	main.sim.money.desk_budget = 1000
	main.sim.changed()
	main.refresh()
	await _open_from_drawer("BestiaryBook")
	var book := _bestiary()
	assert_null(book.find_child("PageOffer_rat", true, false), "the rat's page is printed whole")
	assert_not_null(book.find_child("PageOffer_hydra", true, false), "a rare page is offered")
	assert_true((book.find_child("PageOffer_hydra", true, false).find_child("BuyPage", true, false) as BaseButton).disabled,
		"a rare page waits for clerk rank")
	var offer := book.find_child("PageOffer_spirit", true, false)
	assert_not_null(offer)
	if offer != null:
		assert_string_contains(_texts(offer), trader.name)
		_press(offer, "BuyPage")
		await wait_process_frames(2)
	assert_true(Books.complete(main.sim, Books.BESTIARY, "spirit"), "the spirit's page is copied in")
	assert_null(book.find_child("PageOffer_spirit", true, false), "and not offered again")
	book.put_away()
	await wait_process_frames(3)


func test_no_page_is_offered_while_the_books_print_in_full() -> void:
	_use()
	for each: Market.Trader in main.sim.traders:
		each.visiting = true
	main.sim.changed()
	main.refresh()
	await _open_from_drawer("BestiaryBook")
	assert_eq(_bestiary().find_children("PageOffer_*", "", true, false).size(), 0)
	_bestiary().put_away()
	await wait_process_frames(3)


func test_the_tracking_book_no_longer_holds_the_books() -> void:
	_use()
	main._on_tracking_book()
	await wait_process_frames(1)
	assert_null(main.tracking_book.find_child("Creature_rat", true, false))
	assert_null(main.tracking_book.find_child("Entry_rat", true, false))
	main.tracking_book.close()
