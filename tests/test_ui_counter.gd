extends GutTest
## The screens for tradespeople and the armoury, and sending someone after a
## party. Like test_ui.gd, these press the real buttons.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")
const DispatchForm := preload("res://ui/desk/dispatch_form.gd")
const Choices := preload("res://ui/paper/choices.gd")
const TalkView := preload("res://ui/views/talk_view.gd")
const TRADER_ONLY := {"traders": {"traders": [H.TEST_TRADER]}}
const TRADER_DAILY := {"trade.visit_chance_percent": 100, "trade.stock_most_of_each": 1}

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


## Presses a button, or a stamp box (L3) the way the clerk would: picks up
## the stamp it takes and presses it in.
func _press(node_name: String, root: Node = null) -> void:
	var button: Variant = _find(node_name, root)
	assert_true(_enabled(button), "%s can be pressed" % node_name)
	if not _enabled(button):
		return
	if H.is_box(button):
		main.press_stamp(H.stamp_for(button, node_name), button)
	else:
		(button as BaseButton).pressed.emit()


## Clicks someone in the hall or at the counter, then presses one of their tags.
func _tag(person: String, tag: String) -> void:
	_press(person)
	_press(tag, main.option_tags)


func _tick(node_name: String, root: Node) -> void:
	var box := root.find_child(node_name, true, false) as BaseButton
	assert_not_null(box, "%s is there to tick" % node_name)
	if box != null:
		assert_true(box.toggle_mode, "%s is a box to tick" % node_name)
		box.button_pressed = true


func _key(keycode: Key) -> InputEventKey:
	var key := InputEventKey.new()
	key.keycode = keycode
	key.pressed = true
	return key


## Back to the base view (the hall), from wherever the clerk is looking.
func _to_hall() -> void:
	for i: int in range(4):
		if main.view_manager.current() == "desk":
			return
		main._input(_key(KEY_ESCAPE))
		await wait_process_frames(1)
	assert_eq(main.view_manager.current(), "desk", "back in the hall")


## A book from under the desk: the clerk looks down there and takes it out,
## and it lies open on the desk top.
func _open_book(node_name: String) -> void:
	await _to_hall()
	await main.go_to_shelf()
	_press(node_name, main.shelf_view)
	await wait_process_frames(1)
	assert_eq(main.view_manager.current(), "desk_top", "the book lies open on the desk top")


## What has been said in the talk at the counter, every line.
func _said() -> String:
	return "\n".join(PackedStringArray(main.question_sheet.line_texts()))


func _texts(root: Node) -> String:
	var out: Array[String] = []
	for label: Node in root.find_children("*", "Label", true, false):
		out.append((label as Label).text)
	return "\n".join(PackedStringArray(out))


func _trader_sim(adventurers: Array = []) -> Simulation:
	var who := adventurers if not adventurers.is_empty() else [H.adventurer("a1", "Cleric", "D")]
	return H.quiet_sim({}, who, TRADER_DAILY, TRADER_ONLY)


func _stock_uid(item_id: String) -> int:
	for good: Dictionary in main.sim.view()["traders"][0]["stock"]:
		if good["item"] == item_id:
			return int(good["uid"])
	return -1


# --- Tradespeople and the armoury ----------------------------------------------


func test_a_tradesperson_at_the_counter_opens_a_bill_of_sale_that_signs_with_a_stamp() -> void:
	main.use_simulation(_trader_sim())
	assert_not_null(main.hall.trader_for("t1"), "they stand at the counter")
	_press("Trader_t1")
	assert_not_null(_find("Trade_t1", main.option_tags), "clicking them offers a trade")
	_press("Trade_t1", main.option_tags)
	await wait_process_frames(2)
	var dialog := main.trade_dialog
	assert_true(dialog.is_visible_in_tree(), "the bill of sale opens")
	assert_eq(main.view_manager.current(), "talk", "face to face with the trader")
	assert_eq(dialog.get_parent(), main.talk_view.papers as Node, "the bill lies on the talk view's desk")
	assert_true(main.question_sheet.is_open(), "they talk at the counter")
	assert_string_contains(_said(), "Friendly hello.", "they greet you by how they feel about the guild")
	assert_true(main.talk_view.bubbles.texts().has("Friendly hello."), "in a bubble")
	assert_true(_find("SignBill", dialog).disabled, "nothing to sign until something is ticked")

	var blade := _stock_uid("silvered_blade")
	var shield := H.stored_uid(main.sim, "guild_shield")
	# Their wares and the guild's things to sell are loose sheets beside the bill.
	assert_true(dialog.wares.is_visible_in_tree() and dialog.goods.is_visible_in_tree(), "the two lists lie out with the bill")
	assert_null(dialog.find_child("Buy_%d" % blade, true, false), "the wares are not on the bill itself")
	_tick("Buy_%d" % blade, dialog.wares)
	_tick("Sell_%d" % shield, dialog.goods)
	assert_string_contains(_texts(dialog), "Silvered blade", "what is ticked is written on the bill")
	assert_null(dialog.goods.find_child("Sell_%d" % H.stored_uid(main.sim, "healing_draught"), true, false),
		"they only offer for things in their trade")
	var budget := main.sim.money.desk_budget
	_press("SignBill", dialog)
	assert_eq(main.sim.calendar.slots_left, main.sim.calendar.slots_per_day - 1, "signing is stamped")
	assert_ne(H.stored_uid(main.sim, "silvered_blade"), -1, "the blade is in the armoury")
	assert_eq(H.stored_uid(main.sim, "guild_shield"), -1, "the shield is sold")
	assert_lt(main.sim.money.desk_budget, budget)
	assert_true(dialog.visible, "the bill stays open on what is left")
	assert_null(dialog.wares.find_child("Buy_%d" % blade, true, false), "and the blade is no longer for sale")
	assert_not_null(dialog.find_child("SignedToday", true, false), "the bill shows what was just signed")
	assert_string_contains(_texts(dialog), "Bought Silvered blade")

	_press("TradeSendAway", dialog)
	assert_false(dialog.visible)
	assert_false(dialog.wares.visible or dialog.goods.visible, "the lists go with the bill")
	assert_eq(main.sim.view()["traders"].size(), 0, "they pack up")


func test_a_bill_the_desk_cannot_cover_cannot_be_signed() -> void:
	main.use_simulation(_trader_sim())
	main.sim.money.desk_budget = 10
	main.sim.changed()  # changed directly, not by an action: tell the view cache
	main.refresh()
	_tag("Trader_t1", "Trade_t1")
	await wait_process_frames(2)
	_tick("Buy_%d" % _stock_uid("silvered_blade"), main.trade_dialog.wares)
	assert_true(_find("SignBill", main.trade_dialog).disabled)
	assert_string_contains(_texts(main.trade_dialog), "The desk would hold -", "the totals say why")


func test_clicking_a_tradesperson_offers_trade_and_send_away() -> void:
	main.use_simulation(_trader_sim())
	(main.hall.trader_for("t1") as BaseButton).pressed.emit()
	assert_true(main.option_tags.is_open(), "their tags open")
	assert_false(main.trade_dialog.visible, "nothing happens until a tag is picked")
	_press("Trade_t1", main.option_tags)
	assert_true(main.trade_dialog.visible)
	# There is no Close button any more: the bill is put down.
	main.trade_dialog.put_away()
	assert_false(main.trade_dialog.visible)
	assert_eq(main.view_manager.current(), "desk", "the bill put down, the screen is back at the hall")
	_tag("Trader_t1", "SendAway_t1")
	assert_null(main.hall.trader_for("t1"), "sent away, they leave the counter")


func test_the_armoury_lists_everything_and_where_it_is() -> void:
	main.use_simulation(H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D")]))
	await _open_book("Armoury")
	assert_true(main.armoury_dialog.is_visible_in_tree())
	var text := _texts(main.armoury_dialog)
	assert_string_contains(text, "Old guild shield")
	assert_string_contains(text, "3 in store, 0 out.")
	# There is no Close button any more: the ledger is put down.
	main.armoury_dialog.put_away()
	assert_false(main.armoury_dialog.visible)
	H.post_and_dispatch(main.sim, ["a1"], 10, [H.stored_uid(main.sim, "guild_shield")])
	main.sim.changed()
	main.refresh()
	await _open_book("Armoury")
	assert_string_contains(_texts(main.armoury_dialog), "With the party on \"Test quest q1\"")


func test_kit_beside_each_name_goes_with_the_party_one_piece_each() -> void:
	main.use_simulation(H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D"), H.adventurer("a2", "Fighter", "D")]))
	H.post(main.sim, "q1", "D", 2)
	main.refresh()
	main._open_dispatch("q1", ["a1", "a2"])
	await wait_process_frames(2)
	assert_eq(main.view_manager.current(), "talk", "those called over are face to face, with the form")
	var form := main.dispatch_form
	var shield := H.stored_uid(main.sim, "guild_shield")
	var draught := H.stored_uid(main.sim, "healing_draught")
	_pick_kit(form, "a1", draught)
	_pick_kit(form, "a1", shield)
	assert_eq(form.selected_kit(), [shield] as Array[int], "one piece each: the shield replaces the draught")
	_pick_kit(form, "a2", shield)
	assert_eq(form.selected_kit(), [shield] as Array[int], "the shield moves to a2")
	var a1_kit := form.find_child("Kit_a1", true, false) as Choices
	assert_eq(int(a1_kit.get_item_metadata(a1_kit.selected)), -1, "a1 carries nothing now")
	_press("Offer", form)
	_press("Stamp", form)
	assert_false(form.visible)
	var party: Party = main.sim.parties[0]
	assert_eq(PackedStringArray(party.kit), PackedStringArray(["guild_shield"]))
	assert_eq(main.sim.find_stored(shield)["lent"], party.id, "the shield is lent")


func _pick_kit(form: Control, adventurer_id: String, uid: int) -> void:
	var picker := form.find_child("Kit_%s" % adventurer_id, true, false) as Choices
	assert_not_null(picker, "a kit list beside %s" % adventurer_id)
	picker.choose(DispatchForm.kit_index(picker, uid))


func test_the_debrief_offers_loot_and_buys_it_for_free() -> void:
	main.use_simulation(H.quiet_sim({"distance_days": 1, "work_days": 1, "visible_tags": ["beasts"]},
		[H.adventurer("a1", "Fighter", "D")]))
	var party_id := H.post_and_dispatch(main.sim, ["a1"], 40)
	main.sim.end_day()
	main.sim.end_day()
	main.sim.end_day()
	main.refresh()
	_press("Debrief_%d" % party_id)
	await wait_process_frames(2)
	_press("OpenDebrief", main.debrief_dialog)
	await wait_process_frames(2)
	var dialog := main.debrief_dialog
	var party := main.sim.find_party(party_id)
	assert_false(party.loot.is_empty(), "a clean success brings something back")
	var slots := main.sim.calendar.slots_left
	# The loot is on its own loose sheet beside the debrief sheet.
	var bill := dialog.loot_bill
	assert_true(bill.is_visible_in_tree(), "the loot bill lies out with the debrief")
	assert_null(dialog.find_child("BuyLoot", true, false), "Buy is not on the debrief sheet")
	_press("BuyLoot", bill)
	assert_true(party.loot_bought)
	assert_eq(main.sim.calendar.slots_left, slots, "buying loot uses no time")
	assert_true(_find("BuyLoot", bill).disabled, "and only once")
	assert_string_contains(_texts(bill), "in the armoury")


# --- Spirits ------------------------------------------------------------------


func test_spirits_show_only_in_what_they_say() -> void:
	main.use_simulation(H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D")]))
	main.sim.data.default_voice = GameData.read_json("res://data/adventurers.json")["default_voice"]
	main.sim.line_bank = LineBank.new(main.sim.data)
	main.sim.find_adventurer("a1").morale = 20
	main.sim.changed()  # changed directly, not by an action: tell the view cache
	main.refresh()
	assert_false(main.hall.person_for("a1").tooltip_text.contains("Spirits"), "the hall shows no mood word")
	_tag("File_a1", "OpenFile_a1")
	assert_true(main.file_dialog.visible)
	assert_false(_texts(main.file_dialog).contains("Spirits"), "nor does the file")
	_tag("File_a1", "Talk_a1")
	assert_false(_said().contains("Spirits"), "nor the question sheet")
	assert_false(_texts(main.talk_view).contains("Spirits"), "nor anything face to face")
	_press("Choice_keeping", main.question_sheet)
	var low: Array = main.sim.data.default_voice["keeping_low"]
	var said: Array = main.sim.conversation_view(Simulation.chat_key("a1"))["transcript"]
	assert_true(low.has(said[said.size() - 1]["text"]), "asking how they are keeping is how you find out")


# --- Going after a party -----------------------------------------------------------


func test_a_runner_sent_for_news_is_stamped_from_the_tracking_book() -> void:
	main.use_simulation(H.quiet_sim({"distance_days": 2, "work_days": 2},
		[H.adventurer("a1", "Cleric", "D"), H.adventurer("a2", "Rogue", "D"), H.adventurer("a3", "Fighter", "D")]))
	var party_id := H.post_and_dispatch(main.sim, ["a1"], 10)
	main.refresh()
	await _open_book("TrackingBook")
	_press("Search_%d" % party_id, main.tracking_book)
	await wait_process_frames(1)
	var dialog := main.search_order
	assert_true(dialog.visible, "the search order is out (DSP-6)")
	assert_false(main.tracking_book.visible, "the book is put away to call people over")
	assert_eq(main.view_manager.current(), "talk", "the order opens at the counter, to call them over")
	await _to_hall()
	assert_true(main.desk_view.waiting_form.is_visible_in_tree(), "stepped back, the order waits on the desk lip")
	assert_true(_find("SendNews", dialog).disabled, "nobody at the counter yet")
	_tag("File_a2", "CallOver_a2")
	await wait_process_frames(2)
	assert_eq(main.view_manager.current(), "talk", "calling someone over turns to the counter")
	assert_true(dialog.is_visible_in_tree(), "with the search order on the desk beside them")
	assert_eq(dialog.get_parent(), main.talk_view.papers as Node)
	await _to_hall()
	_tag("File_a3", "CallOver_a3")
	assert_eq(str(main.hall.talking()["kind"]), "called", "they come to the counter")
	assert_eq(main.talk_view.people_ids(), ["a2", "a3"] as Array[String], "both stand in the talk view")
	assert_true(_find("SendNews", dialog).disabled, "a news run is one runner")
	assert_false(_find("SendRescue", dialog).disabled, "but two can go as a rescue")
	_tag("Person_a3", "SendBack_a3")
	var slots := main.sim.calendar.slots_left
	_press("SendNews", dialog)
	assert_false(dialog.visible)
	assert_eq(main.sim.calendar.slots_left, slots - 1, "the order is sealed, and nobody was asked")
	assert_true(main.called_over().is_empty())
	await _open_book("TrackingBook")
	assert_null(_find("Search_%d" % party_id, main.tracking_book), "nobody else goes while someone is out")
	assert_string_contains(_texts(main.tracking_book), "Someone has gone after them.")
	assert_string_contains(_texts(main.tracking_book), "News run after the party on")
	# There is no Close button any more: the book is put down.
	main.tracking_book.put_away()
	assert_false(main.tracking_book.visible)
	await _to_hall()

	H.end_days_until(main.sim, 5)
	main.refresh()
	var report := ""
	for party: Dictionary in main.sim.view()["waiting_debrief"]:
		if party["kind"] == "news":
			_press("Debrief_%d" % party["id"])
			await wait_process_frames(2)
			_press("OpenDebrief", main.debrief_dialog)
			await wait_process_frames(2)
			report = _texts(main.debrief_dialog)
	assert_false(report.is_empty(), "the runner comes back to report")
	assert_false(report.contains("True rank"), "a news run has no rank or pay to file")


# --- The debrief talk and haggling on screen -------------------------------------


func _debrief_on_screen() -> int:
	main.use_simulation(H.quiet_sim({"distance_days": 1, "work_days": 1, "visible_tags": ["beasts"]},
		[H.adventurer("a1", "Fighter", "D")]))
	main.debrief_dialog.flash_seconds = 0.0
	var party_id := H.post_and_dispatch(main.sim, ["a1"], 40)
	H.end_days(main.sim, 3)
	main.refresh()
	_press("Debrief_%d" % party_id)
	await wait_process_frames(2)
	_press("OpenDebrief", main.debrief_dialog)
	await wait_process_frames(2)
	return party_id


func test_the_debrief_is_a_talk_and_the_sheet_fills_in_as_they_answer() -> void:
	await _debrief_on_screen()
	var dialog := main.debrief_dialog
	assert_true(dialog.is_visible_in_tree())
	assert_eq(main.view_manager.current(), "talk", "face to face with the party")
	assert_eq(dialog.get_parent(), main.talk_view.papers as Node, "the debrief sheet lies on the talk view's desk")
	assert_true(main.question_sheet.is_open(), "the talk is on the question sheet")
	assert_eq(main.counter()["kind"], "party", "with the party at the counter")
	var fact := dialog.find_child("Fact_true_rank", true, false) as Label
	assert_string_contains(fact.text, "ask them", "nobody has said yet")
	_press("Choice_about_job", main.question_sheet)
	_press("Choice_ask_rank", main.question_sheet)
	fact = dialog.find_child("Fact_true_rank", true, false) as Label
	assert_eq(fact.text, "True rank: D")
	assert_string_contains(_texts(dialog), "The slip had it right")
	_press("CloseDebrief", dialog)
	assert_false(dialog.visible)


func test_haggling_for_part_of_the_haul_on_screen() -> void:
	var party_id: int = await _debrief_on_screen()
	var dialog := main.debrief_dialog
	var party := main.sim.find_party(party_id)
	var bill := dialog.loot_bill
	var box := bill.find_child("Pick_0", true, false) as BaseButton
	assert_true(box.toggle_mode and box.button_pressed, "each piece is a ticked box")
	box.button_pressed = false
	var rest: Array[int] = []
	rest.assign(range(1, party.loot.size()))
	assert_eq(party.loot_picks, rest, "the first piece is left out")
	_press("Choice_about_loot", main.question_sheet)
	_press("Choice_talk_price", main.question_sheet)
	_press("Choice_arg_halfway", main.question_sheet)
	var bar := dialog.bargain_box.bar
	assert_true(bar.active, "the needle is moving")
	bar.strike_at(party.bargain.middle_of("big"))
	assert_lt(DebriefTalk.price_now(party, main.sim.find_adventurer("a1"), main.sim.data), party.loot_opening,
		"a good strike brings the price down")
	var stored := main.sim.armoury.size()
	_press("Choice_accept_price", main.question_sheet)
	assert_true(party.loot_bought)
	assert_eq(main.sim.armoury.size(), stored + rest.size(), "only the pieces ticked")
	assert_true(_find("BuyLoot", bill).disabled)
	assert_string_contains(_texts(bill), "It is in the armoury")


func test_haggling_over_a_bill_of_sale_on_screen() -> void:
	main.use_simulation(_trader_sim())
	_tag("Trader_t1", "Trade_t1")
	await wait_process_frames(2)
	var dialog := main.trade_dialog
	var blade := _stock_uid("silvered_blade")
	_tick("Buy_%d" % blade, dialog.wares)
	_press("Choice_talk_price", main.question_sheet)
	_press("Choice_arg_halfway", main.question_sheet)
	var trader := main.sim.find_trader("t1")
	dialog.bargain_box.bar.strike_at(trader.bargain.middle_of("big"))
	assert_gt(trader.bargain.terms, 0)
	assert_true((dialog.wares.find_child("Buy_%d" % blade, true, false) as BaseButton).disabled, "the bill holds still")
	_press("Choice_accept_price", main.question_sheet)
	var terms := trader.bargain.terms
	var budget := main.sim.money.desk_budget
	_press("SignBill", dialog)
	assert_eq(main.sim.money.desk_budget, budget - TradeTalk.spend_at(156, terms), "the bill is written up at the terms agreed")
