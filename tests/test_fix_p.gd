extends GutTest
## Paper layouts found wanting in play, each kept right by a test here:
## the debrief's loot is on a loose bill of materials beside the sheet, and
## the sheet turns to a new note;
## the search order is a full form whose seal boxes are not cut off, and it
## turns to whoever is called over;
## the paper at a bedside opens on the person's card, without the greeting,
## and turns to the box the clerk came for;
## the bill of sale is three loose sheets, and shows what was signed;
## the send chit is a form of a few pages whose foot keeps its height, with
## tick boxes that keep a name on one line;
## a file has no empty notes page, and carries one rank mark.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")
const C := preload("res://tests/test_conditions.gd")
const Paper := preload("res://ui/paper/paper.gd")
const StampBox := preload("res://ui/desk/stamp_box.gd")
const TickBox := preload("res://ui/paper/tick_box.gd")
const BargainBox := preload("res://ui/bargain_box.gd")
const TalkView := preload("res://ui/views/talk_view.gd")

var main: Main
var _was_quick: bool = false


func before_each() -> void:
	_was_quick = Paper.quick
	Paper.quick = true
	main = MainScene.instantiate() as Main
	main.start_seed = 11
	main.stamp_seconds = 0.0
	main.use_settings = false
	main.skip_moves = true
	add_child_autofree(main)
	await wait_process_frames(2)


func after_each() -> void:
	await wait_process_frames(2)
	Paper.quick = _was_quick


func _texts(root: Node) -> String:
	var out := PackedStringArray()
	for label: Node in root.find_children("*", "Label", true, false):
		if not label.is_queued_for_deletion():
			out.append((label as Label).text)
	return "\n".join(out)


## The block of a paper's pages that holds a node.
func _block_of(paper: Paper, node: Control) -> Control:
	var block := node
	while block != null and block.get_parent() != paper.body:
		block = block.get_parent() as Control
	return block


func _party_back(names: Array) -> int:
	var people: Array = []
	for i: int in range(names.size()):
		people.append(H.adventurer("a%d" % i, ["Fighter", "Cleric", "Rogue", "Wizard"][i], "D", {"name": names[i]}))
	var sim := H.quiet_sim({"distance_days": 1, "work_days": 1, "visible_tags": ["beasts"]}, people)
	main.use_simulation(sim)
	main.debrief_dialog.flash_seconds = 0.0
	var ids: Array = people.map(func(person: Dictionary) -> String: return str(person["id"]))
	var party_id := H.post_and_dispatch(sim, ids, 40)
	H.end_days(sim, 3)
	main.refresh()
	return party_id


# --- The debrief and its loot bill ----------------------------------------------------


func test_the_loot_is_on_a_loose_bill_beside_the_debrief_sheet() -> void:
	var party_id := _party_back(["Hal Brenner", "Wenna Tull", "Kit Reed"])
	main.open_blank_debrief(party_id)
	await wait_process_frames(2)
	var debrief := main.debrief_dialog
	var bill := debrief.loot_bill
	assert_false(bill.visible, "no loot bill with the blank sheet")
	main._on_debrief(party_id)
	await wait_process_frames(4)
	assert_false(main.sim.find_party(party_id).loot.is_empty(), "they brought something back")
	assert_true(bill.is_visible_in_tree(), "the loot bill comes out with the debrief")
	assert_eq(bill.get_parent(), main.talk_view.papers as Node, "on the talk view's desk")
	assert_eq(bill.position, TalkView.LOOT_BILL_AT, "at its own place")
	assert_false(bill.get_global_rect().intersects(debrief.get_global_rect()), "clear of the debrief sheet")
	assert_false(bill.get_global_rect().intersects(main.question_sheet.get_global_rect()), "and of the question sheet")
	assert_true(Rect2(Vector2.ZERO, Vector2(1920, 1080)).encloses(Rect2(bill.position, bill.size)), "inside the picture")
	assert_string_contains(_texts(bill), "Bill of materials")
	assert_not_null(bill.find_child("Pick_0", true, false), "a line a thing, with its tick")
	assert_not_null(bill.find_child("BuyLoot", true, false), "Buy is on the bill")
	assert_not_null(bill.find_child("LootSum", true, false), "with the price for what is ticked")
	assert_eq(bill.find_child("BargainBox", true, false), debrief.bargain_box as Node, "and the haggle bar")
	for gone: String in ["Pick_0", "BuyLoot", "BargainBox"]:
		assert_null(debrief.find_child(gone, true, false), "%s is not on the debrief sheet" % gone)
	assert_false(_texts(debrief).contains("Brought back"), "the sheet has no loot section")
	assert_eq(main._top_paper(), debrief as Paper, "the debrief sheet is still the dealing's paper")
	# It can be moved like any paper, and stays where it is let go.
	bill.position = Vector2(1100, 500)
	bill._place = bill.position
	bill.moved_by_hand = true
	main._arrange_papers()
	assert_eq(bill.position, Vector2(1100, 500), "moved by hand, it stays")
	# It is put away with the debrief.
	(debrief.find_child("CloseDebrief", true, false) as BaseButton).pressed.emit()
	assert_false(debrief.visible)
	assert_false(bill.visible, "filed, the loot bill goes with the sheet")


func test_a_party_that_brought_nothing_back_has_no_loot_bill() -> void:
	var party_id := _party_back(["Hal Brenner"])
	main._on_debrief(party_id)
	await wait_process_frames(3)
	var debrief := main.debrief_dialog
	var talk := main.sim.conversation_view(Simulation.debrief_key(party_id)).duplicate(true)
	(talk["sheet"] as Dictionary)["loot"] = []
	debrief.show_debrief(talk, main.sim.view())
	await wait_process_frames(2)
	assert_true(debrief.visible)
	assert_false(debrief.loot_bill.visible, "nothing brought back, no loot bill")


func test_the_debrief_sheet_turns_to_a_new_note() -> void:
	var party_id := _party_back(["Hal Brenner", "Wenna Tull", "Kit Reed", "Odo Pell"])
	main._on_debrief(party_id)
	await wait_process_frames(4)
	var debrief := main.debrief_dialog
	assert_gt(debrief.page_count(), 1, "a party of four runs to a second page")
	assert_eq(debrief.page, 0)
	var key := Simulation.debrief_key(party_id)
	main._on_choose(key, "about_job")
	main._on_choose(key, "ask_rank")
	await wait_process_frames(4)
	var notes: Array = main.sim.conversation_view(key)["sheet"]["notes"]
	assert_false(notes.is_empty(), "the answer is noted")
	var noted: Control = null
	for label: Node in debrief.body.get_children():
		if label is Label and not label.is_queued_for_deletion() and (label as Label).text.contains(str(notes.back())):
			noted = label
	assert_not_null(noted, "the note is on the sheet")
	assert_gt(debrief.body.page_of(noted), 0, "overleaf")
	assert_eq(debrief.page, debrief.body.page_of(noted), "and the sheet has turned to it")


func test_the_haggle_says_rounds_left_as_a_sentence() -> void:
	var box := BargainBox.new()
	add_child_autofree(box)
	box.show_bargain({"phase": "strike", "rounds_left": 3, "bands": []}, "Their price: 40 copper")
	var status := box.find_child("HaggleStatus", true, false) as Label
	assert_string_contains(status.text, "3 rounds left.")
	assert_false(status.text.contains("Rounds Left"), "no odd capitals")


# --- The search order -----------------------------------------------------------------


func test_the_search_order_fits_its_seal_boxes_and_turns_to_those_called() -> void:
	main.use_simulation(H.quiet_sim({"distance_days": 2, "work_days": 2},
		[H.adventurer("a1", "Cleric", "D"), H.adventurer("a2", "Rogue", "D"), H.adventurer("a3", "Fighter", "D"),
		H.adventurer("a4", "Wizard", "D")]))
	var party_id := H.post_and_dispatch(main.sim, ["a1"], 10)
	main.refresh()
	await main._on_search_order(party_id)
	await wait_process_frames(3)
	var order := main.search_order
	assert_true(order.visible)
	assert_eq(order.kind, "form")
	var sheet := order.get_global_rect()
	for box_name: String in ["SendNews", "SendRescue"]:
		var box := order.find_child(box_name, true, false) as Control
		assert_true(sheet.grow(-12.0).encloses(box.get_global_rect()), "%s lies inside the sheet: %s" % [box_name, box.get_global_rect()])
	for id: String in ["a2", "a3", "a4"]:
		main.call_over(id)
		await wait_process_frames(5)
	var row := order.find_child("Row_a4", true, false) as Control
	assert_not_null(row, "the last called has a row")
	var block := _block_of(order, row)
	assert_not_null(block)
	assert_eq(order.page, order.body.page_of(block), "the order shows the page their row is on")


# --- The paper at a bedside ------------------------------------------------------------


func _walk_into_the_infirmary() -> void:
	await main._on_infirmary()
	await wait_process_frames(2)
	for i: int in range(4):
		if main.counter().is_empty():
			break
		main.leave_counter()
		await wait_process_frames(2)


func test_at_a_bedside_the_first_page_is_their_card_and_the_paper_turns_to_the_box() -> void:
	# The orders as they are with the rooms not running themselves (dispatch
	# puzzle K8): the tests' fixture keeps rooms.automatic off.
	main.use_simulation(Simulation.new(H.content_data(), 11))
	await wait_process_frames(2)
	var id := str(main.sim.view()["hall"][0]["id"])
	C.give(main.sim, id, "cracked_ribs")
	main.refresh()
	await _walk_into_the_infirmary()
	var paper := main.infirmary_paper
	main._on_tag_chosen("bed_treat", "bed", id)
	await wait_process_frames(8)
	assert_true(paper.visible)
	assert_eq(paper.bedside, id)
	assert_null(paper.find_child("Greeting", true, false), "no greeting at a bedside")
	var card := paper.find_child("Card_%s" % id, true, false) as Control
	assert_not_null(card, "their card")
	var treat := paper.find_children("Treat_%s_*" % id, "", true, false)
	assert_false(treat.is_empty(), "with a treatment order on it")
	assert_eq(paper.body.page_of(_block_of(paper, treat[0] as Control)), 0, "the card is the first page")
	assert_eq(paper.page, 0, "Treat opens on it")
	paper.put_away()
	main._on_tag_chosen("bed_assess", "bed", id)
	await wait_process_frames(8)
	var assess := paper.find_child("Assess", true, false) as Control
	assert_eq(paper.page, paper.body.page_of(_block_of(paper, assess)), "Assess turns to the assessment order")
	assert_gt(paper.page, 0)
	paper.put_away()
	# From Sister Thole herself, her order book keeps her greeting.
	main.open_infirmary_paper()
	await wait_process_frames(3)
	assert_not_null(paper.find_child("Greeting", true, false), "her order book greets the clerk")


func test_with_the_rooms_running_themselves_temple_opens_on_their_card() -> void:
	# The game as it is: Sister Thole sees to the hurt herself (dispatch
	# puzzle K8), so the bedside offers the temple, on their card.
	assert_true(Infirmary.on(main.sim.tuning), "on in the game")
	var id := str(main.sim.view()["hall"][0]["id"])
	C.give(main.sim, id, "cracked_ribs")
	main.refresh()
	await _walk_into_the_infirmary()
	var paper := main.infirmary_paper
	main._on_tag_chosen("bed_temple_heal", "bed", id)
	await wait_process_frames(8)
	assert_true(paper.visible)
	assert_eq(paper.bedside, id)
	assert_null(paper.find_child("Greeting", true, false), "no greeting at a bedside")
	var temple := paper.find_child("Temple_%s" % id, true, false) as Control
	assert_not_null(temple, "the temple order is on their card")
	assert_eq(paper.body.page_of(_block_of(paper, temple)), 0, "the card is the first page")
	assert_eq(paper.page, 0, "Temple opens on it")
	assert_true(paper.find_children("Treat_%s_*" % id, "", true, false).is_empty(), "and no order for what she gives herself")
	assert_null(paper.find_child("Assess", true, false), "nor the assessment order")
	paper.put_away()


# --- The bill of sale ---------------------------------------------------------------------


func test_the_bill_of_sale_is_three_loose_sheets() -> void:
	main.use_simulation(H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D")],
		{"trade.visit_chance_percent": 100}, {"traders": {"traders": [H.TEST_TRADER]}}))
	H.stock(main.sim, "guild_shield")
	main.refresh()
	main._on_trade("t1")
	await wait_process_frames(4)
	var bill := main.trade_dialog
	var sheets: Array[Paper] = [bill, bill.wares, bill.goods]
	for sheet: Paper in sheets:
		assert_true(sheet.is_visible_in_tree(), "%s is out" % sheet.name)
		assert_eq(sheet.get_parent(), main.talk_view.papers as Node)
		assert_true(Rect2(Vector2.ZERO, Vector2(1920, 1080)).encloses(Rect2(sheet.position, sheet.size)), "%s is inside the picture" % sheet.name)
	sheets.append(main.question_sheet)
	for i: int in range(sheets.size()):
		for j: int in range(i + 1, sheets.size()):
			assert_false(sheets[i].get_global_rect().intersects(sheets[j].get_global_rect()),
				"%s lies clear of %s" % [sheets[i].name, sheets[j].name])
	assert_eq(main._top_paper(), bill as Paper, "the bill is the dealing's paper")
	# A line and its description are one block of the list's pages.
	var buy := bill.wares.find_children("Buy_*", "BaseButton", true, false)
	assert_false(buy.is_empty())
	var line := _block_of(bill.wares, buy[0] as Control)
	assert_true(line.find_children("*", "Label", true, false).size() >= 2, "the description is in the line's own block")
	# A tick on a list is written on the bill.
	var named := str(bill.wares.ticks[int(str(buy[0].name).trim_prefix("Buy_"))]["name"])
	assert_false(_texts(bill.find_child("Buying", true, false)).contains(named))
	(buy[0] as BaseButton).button_pressed = true
	await wait_process_frames(2)
	assert_string_contains(_texts(bill.find_child("Buying", true, false)), named, "ticked, it is on the bill")
	assert_false(bill.find_child("SignBill", true, false).get("can_press") == false, "and the bill can be sealed")
	# Sealed, the bill shows what was signed.
	assert_eq(main.press_stamp("seal", bill.find_child("SignBill", true, false)), "done")
	await wait_process_frames(4)
	var signed := bill.find_child("SignedToday", true, false)
	assert_not_null(signed, "a Signed today section")
	assert_string_contains(_texts(signed), "Bought %s" % named)
	# Put down, the lists go with it.
	bill.put_away()
	assert_false(bill.wares.visible or bill.goods.visible, "the lists are put away with the bill")


# --- The send chit ---------------------------------------------------------------------


func test_the_send_chit_is_a_form_of_a_few_pages_that_hold_still() -> void:
	var id := str(main.sim.view()["hall"][0]["id"])
	main.open_send_chit(id)
	await wait_process_frames(6)
	var chit := main.send_chit
	assert_true(chit.visible)
	assert_eq(chit.kind, "form")
	var pages := chit.page_count()
	# The day, a drill and a reading; training; a test; and a trial of a
	# skill not yet proven (dispatch puzzle K6), each list too long to share.
	assert_lte(pages, 4, "a part to a page")
	# A heading is on the page of the list it heads.
	var blocks := chit.body.get_children().filter(func(node: Node) -> bool:
		return node is Control and (node as Control).visible and not node.is_queued_for_deletion() and not node.has_meta("new_page"))
	for i: int in range(blocks.size() - 1):
		if (blocks[i] as Control).has_meta("keep_with_next"):
			assert_eq(chit.body.page_of(blocks[i]), chit.body.page_of(blocks[i + 1]), "%s is with what it heads" % (blocks[i] as Label).text)
	# A tick box keeps its name on one line.
	for box: Node in chit.find_children("DrillWith_*", "", true, false):
		var words := box.get_node("Words") as Label
		var wide := words.get_theme_font("font").get_string_size(words.text, HORIZONTAL_ALIGNMENT_LEFT, -1, words.get_theme_font_size("font_size")).x
		assert_gte((box as Control).get_combined_minimum_size().x, TickBox.BOX + wide, "%s has room for its name" % box.name)
	# Ringing something leaves every list on its page.
	var tests: Array = chit.test_ids()
	if not tests.is_empty():
		chit.choose_test(str(tests[0]))
		await wait_process_frames(6)
		assert_eq(chit.page_count(), pages, "the pages hold still")
	var seal := chit.find_child("SendSeal", true, false) as Control
	assert_true(chit.get_global_rect().grow(-12.0).encloses((seal.find_child("Box", true, false) as Control).get_global_rect()),
		"the seal box lies inside the chit")


# --- The file --------------------------------------------------------------------------


func test_a_file_has_no_empty_notes_page_until_the_notes_reach_it() -> void:
	var id := str(main.sim.view()["hall"][0]["id"])
	main.sim.set_notes(id, "A few words about them, of the kind that run on for a line or two before they stop. Nothing at all to worry about.")
	main.refresh()
	main._on_open_file(id)
	await wait_process_frames(6)
	var file := main.file_dialog
	var notes := file.find_child("Notes", true, false) as Control
	assert_not_null(notes, "the notes page")
	assert_eq(file.body.page_of(notes), file.page_count() - 1, "the notes page is the last page")
	var spare := file.find_child("Notes_2", true, false) as Control
	assert_false(spare.visible, "the spare page is out of the file")
	assert_lt(file.body.page_of(spare), 0, "on no page")
	# The clerk can still write: and written past the foot, the notes run on.
	var before := file.page_count()
	for i: int in range(13):
		notes.call("write", "\nline %d" % i)
	await wait_process_frames(4)
	assert_true(spare.visible, "the notes have reached the second page")
	assert_eq(file.page_count(), before + 1)


func test_a_file_carries_one_rank_mark() -> void:
	H.sign(main.sim, "tamsin_ferrow", "Fighter", "F")
	main.refresh()
	main._on_open_file("tamsin_ferrow")
	await wait_process_frames(3)
	for rank: String in ["E", "E", "D"]:
		main._on_file_update("tamsin_ferrow", "rank", rank)
		await wait_process_frames(3)
	var kept: Array = main.layout.stamps_on("file:tamsin_ferrow").map(func(mark: Dictionary) -> String: return str(mark["stamp"]))
	assert_eq(kept, ["D"], "the newest rank mark takes the place of the old")
	assert_eq(main.file_dialog.marks().size(), 1, "one mark on the page")
