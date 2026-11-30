extends GutTest
## The screens for tradespeople and the armoury, adventurers who come to the
## counter, and sending someone after a party. Like test_ui.gd, these press
## the real buttons.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")
const TRADER_ONLY := {"traders": {"traders": [H.TEST_TRADER]}}
const TRADER_DAILY := {"trade.visit_chance_percent": 100, "trade.stock_most_of_each": 1}

var main: Main


func before_each() -> void:
	main = MainScene.instantiate() as Main
	main.start_seed = 11
	main.stamp_seconds = 0.0
	add_child_autofree(main)


func after_each() -> void:
	await wait_process_frames(2)


func _find(node_name: String, root: Node = null) -> BaseButton:
	var search_root: Node = main if root == null else root
	return search_root.find_child(node_name, true, false) as BaseButton


func _enabled(button: BaseButton) -> bool:
	return button != null and button.is_visible_in_tree() and not button.disabled


func _press(node_name: String, root: Node = null) -> void:
	var button := _find(node_name, root)
	assert_true(_enabled(button), "%s can be pressed" % node_name)
	if _enabled(button):
		button.pressed.emit()


func _tick(node_name: String, root: Node) -> void:
	var box := root.find_child(node_name, true, false) as CheckBox
	assert_not_null(box, "%s is there to tick" % node_name)
	if box != null:
		box.button_pressed = true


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


func _ask(adventurer_id: String, kind: String, extra: Dictionary = {}) -> void:
	var adventurer := main.sim.find_adventurer(adventurer_id)
	adventurer.request = {"kind": kind, "day": main.sim.calendar.day, "text": "I want \"Test quest q1\". Words."}
	adventurer.request.merge(extra, true)
	main.refresh()


# --- Tradespeople and the armoury ----------------------------------------------


func test_a_tradesperson_at_the_counter_opens_a_bill_of_sale_that_signs_with_a_stamp() -> void:
	main.use_simulation(_trader_sim())
	assert_not_null(main.hall.trader_for("t1"), "they stand at the counter")
	assert_not_null(_find("Trade_t1", main.intake), "and wait in the intake tray")
	_press("Trade_t1", main.intake)
	var dialog := main.trade_dialog
	assert_true(dialog.visible, "the bill of sale opens")
	assert_string_contains(_texts(dialog), "Friendly hello.", "they greet you by how they feel about the guild")
	assert_true(_find("SignBill", dialog).disabled, "nothing to sign until something is ticked")

	var blade := _stock_uid("silvered_blade")
	var shield := H.stored_uid(main.sim, "guild_shield")
	_tick("Buy_%d" % blade, dialog)
	_tick("Sell_%d" % shield, dialog)
	assert_null(dialog.find_child("Sell_%d" % H.stored_uid(main.sim, "healing_draught"), true, false),
		"they only offer for things in their trade")
	var budget := main.sim.money.desk_budget
	_press("SignBill", dialog)
	assert_eq(main.sim.calendar.slots_left, main.sim.calendar.slots_per_day - 1, "signing is stamped")
	assert_ne(H.stored_uid(main.sim, "silvered_blade"), -1, "the blade is in the armoury")
	assert_eq(H.stored_uid(main.sim, "guild_shield"), -1, "the shield is sold")
	assert_lt(main.sim.money.desk_budget, budget)
	assert_true(dialog.visible, "the bill stays open on what is left")
	assert_null(dialog.find_child("Buy_%d" % blade, true, false), "and the blade is no longer for sale")

	_press("TradeSendAway", dialog)
	assert_false(dialog.visible)
	assert_eq(main.sim.view()["traders"].size(), 0, "they pack up")


func test_a_bill_the_desk_cannot_cover_cannot_be_signed() -> void:
	main.use_simulation(_trader_sim())
	main.sim.money.desk_budget = 10
	main.refresh()
	_press("Trade_t1", main.intake)
	_tick("Buy_%d" % _stock_uid("silvered_blade"), main.trade_dialog)
	assert_true(_find("SignBill", main.trade_dialog).disabled)
	assert_string_contains(_texts(main.trade_dialog), "The desk would hold -", "the totals say why")


func test_clicking_a_tradesperson_in_the_hall_opens_the_bill() -> void:
	main.use_simulation(_trader_sim())
	(main.hall.trader_for("t1") as BaseButton).pressed.emit()
	assert_true(main.trade_dialog.visible)
	_press("CloseTrade", main.trade_dialog)
	_press("SendAway_t1", main.intake)
	assert_null(main.hall.trader_for("t1"), "sent away, they leave the counter")


func test_the_armoury_lists_everything_and_where_it_is() -> void:
	main.use_simulation(H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D")]))
	_press("Armoury", main.top_bar)
	assert_true(main.armoury_dialog.visible)
	var text := _texts(main.armoury_dialog)
	assert_string_contains(text, "Old guild shield")
	assert_string_contains(text, "3 in store, 0 out.")
	_press("CloseArmoury", main.armoury_dialog)
	H.post_and_dispatch(main.sim, ["a1"], 10, [H.stored_uid(main.sim, "guild_shield")])
	_press("Armoury", main.top_bar)
	assert_string_contains(_texts(main.armoury_dialog), "With the party on \"Test quest q1\"")


func test_kit_ticked_on_the_dispatch_form_goes_with_the_party() -> void:
	main.use_simulation(H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D"), H.adventurer("a2", "Fighter", "D")]))
	H.post(main.sim, "q1", "D")
	main.refresh()
	_press("Dispatch_q1")
	var form := main.dispatch_dialog
	var shield := H.stored_uid(main.sim, "guild_shield")
	var draughts: Array[int] = []
	for entry: Dictionary in main.sim.armoury:
		if entry["item"] == "healing_draught":
			draughts.append(int(entry["uid"]))
	_tick("Tick_a1", form)
	_tick("Kit_%d" % shield, form)
	_tick("Kit_%d" % draughts[0], form)
	assert_true(_find("Stamp", form).disabled, "two things for one adventurer is too many")
	(form.find_child("Kit_%d" % draughts[0], true, false) as CheckBox).button_pressed = false
	_press("Stamp", form)
	assert_false(form.visible)
	var party: Party = main.sim.parties[0]
	assert_eq(PackedStringArray(party.kit), PackedStringArray(["guild_shield"]))
	assert_eq(main.sim.find_stored(shield)["lent"], party.id, "the shield is lent")


func test_the_debrief_offers_loot_and_buys_it_for_free() -> void:
	main.use_simulation(H.quiet_sim({"distance_days": 1, "work_days": 1, "visible_tags": ["beasts"]},
		[H.adventurer("a1", "Fighter", "D")]))
	var party_id := H.post_and_dispatch(main.sim, ["a1"], 40)
	main.sim.end_day()
	main.sim.end_day()
	main.sim.end_day()
	main.refresh()
	_press("Debrief_%d" % party_id)
	var dialog := main.debrief_dialog
	var party := main.sim.find_party(party_id)
	assert_false(party.loot.is_empty(), "a clean success brings something back")
	var slots := main.sim.calendar.slots_left
	_press("BuyLoot", dialog)
	assert_true(party.loot_bought)
	assert_eq(main.sim.calendar.slots_left, slots, "buying loot uses no time")
	assert_true(_find("BuyLoot", dialog).disabled, "and only once")
	assert_string_contains(_texts(dialog), "in the armoury")


# --- Adventurers at the counter --------------------------------------------------


func test_someone_asking_to_go_on_a_slip_is_sent_from_their_file() -> void:
	main.use_simulation(H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D"), H.adventurer("a2", "Rogue", "D")]))
	H.post(main.sim, "q1", "D")
	_ask("a1", "slip", {"quest_id": "q1"})
	assert_not_null(_find("Request_a1", main.intake), "their request waits in the tray")
	assert_eq(main.hall.person_for("a1").get_parent(), main.hall._front, "they come up to the counter")
	_press("Request_a1", main.intake)
	assert_true(main.file_dialog.visible, "See them opens their file")
	assert_string_contains(_texts(main.file_dialog), "with a slip off the board")
	assert_string_contains(_texts(main.file_dialog), "‘Test quest q1’", "a title they quote takes single quotes")
	_press("Approve", main.file_dialog)
	assert_false(main.file_dialog.visible)
	assert_true(main.dispatch_dialog.visible, "the dispatch form opens")
	assert_true((main.dispatch_dialog.find_child("Tick_a1", true, false) as CheckBox).button_pressed, "with them ticked")
	assert_false((main.dispatch_dialog.find_child("Tick_a2", true, false) as CheckBox).button_pressed)
	_press("Stamp", main.dispatch_dialog)
	assert_false(main.sim.find_adventurer("a1").has_request(), "sending them settles it")


func test_someone_asking_for_work_can_be_offered_a_slip_and_answers() -> void:
	main.use_simulation(H.quiet_sim({"claimed_rank": "D"}, [H.adventurer("a1", "Cleric", "D")]))
	H.post(main.sim, "q1", "D")
	_ask("a1", "work", {"tag": "undead"})
	_press("Request_a1", main.intake)
	_press("Offer_q1", main.file_dialog)
	assert_eq(main.sim.find_adventurer("a1").request_kind(), "accepted", "a job at their level suits them")
	assert_true(main.file_dialog.visible, "the file stays open")
	assert_not_null(_find("Approve", main.file_dialog), "and now offers to send them")
	assert_string_contains(_texts(main.file_dialog), "Said yes")


func test_saying_no_from_the_tray_is_free_and_clears_the_request() -> void:
	main.use_simulation(H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D")]))
	_ask("a1", "talk")
	var slots := main.sim.calendar.slots_left
	_press("RefuseRequest_a1", main.intake)
	assert_false(main.sim.find_adventurer("a1").has_request())
	assert_eq(main.sim.calendar.slots_left, slots)
	assert_null(_find("Request_a1", main.intake), "they leave the tray")


func test_letting_someone_go_closes_their_file_and_brings_a_notice() -> void:
	main.use_simulation(H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D"), H.adventurer("a2", "Rogue", "D")]))
	_ask("a1", "leaving", {"reason": "left"})
	assert_null(_find("RefuseRequest_a1", main.intake), "leaving is not something to brush off from the tray")
	_press("Request_a1", main.intake)
	assert_string_contains(_texts(main.file_dialog), "handing in their papers")
	_press("RefuseRequest", main.file_dialog)
	assert_false(main.file_dialog.visible)
	assert_true(main.notice_dialog.visible)
	assert_eq((main.notice_dialog.body.get_child(0) as Label).text, "Left the guild")
	assert_false(main.sim.find_adventurer("a1").on_roster)


func test_spirits_show_only_in_what_they_say() -> void:
	main.use_simulation(H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D")]))
	main.sim.data.default_voice = GameData.read_json("res://data/adventurers.json")["default_voice"]
	main.sim.find_adventurer("a1").morale = 20
	main.refresh()
	assert_false(main.hall.person_for("a1").tooltip_text.contains("Spirits"), "the hall shows no mood word")
	_press("File_a1")
	assert_false(_texts(main.file_dialog).contains("Spirits"), "nor does the file")
	_press("Talk", main.file_dialog)
	_press("Choice_how_are_you", main.file_dialog)
	var low: Array = main.sim.data.default_voice["keeping_low"]
	var said: Array = main.sim.conversation_view(Simulation.chat_key("a1"))["transcript"]
	assert_true(low.has(said[said.size() - 1]["text"]), "asking how they are keeping is how you find out")


# --- Going after a party -----------------------------------------------------------


func test_a_runner_sent_for_news_is_stamped_from_the_tracking_book() -> void:
	main.use_simulation(H.quiet_sim({"distance_days": 2, "work_days": 2},
		[H.adventurer("a1", "Cleric", "D"), H.adventurer("a2", "Rogue", "D"), H.adventurer("a3", "Fighter", "D")]))
	var party_id := H.post_and_dispatch(main.sim, ["a1"], 10)
	main.refresh()
	_press("Search_%d" % party_id, main.tracking)
	var dialog := main.search_dialog
	assert_true(dialog.visible)
	assert_true(_find("SendNews", dialog).disabled, "nobody ticked yet")
	_tick("Searcher_a2", dialog)
	_tick("Searcher_a3", dialog)
	assert_true(_find("SendNews", dialog).disabled, "a news run is one runner")
	assert_false(_find("SendRescue", dialog).disabled, "but two can go as a rescue")
	(dialog.find_child("Searcher_a3", true, false) as CheckBox).button_pressed = false
	var slots := main.sim.calendar.slots_left
	_press("SendNews", dialog)
	assert_false(dialog.visible)
	assert_eq(main.sim.calendar.slots_left, slots - 1, "the order is stamped")
	assert_null(_find("Search_%d" % party_id, main.tracking), "nobody else goes while someone is out")
	assert_string_contains(_texts(main.tracking), "Someone has gone after them.")
	assert_string_contains(_texts(main.tracking), "News run after the party on")

	H.end_days_until(main.sim, 5)
	main.refresh()
	var report := ""
	for party: Dictionary in main.sim.view()["waiting_debrief"]:
		if party["kind"] == "news":
			_press("Debrief_%d" % party["id"])
			report = _texts(main.debrief_dialog)
	assert_false(report.is_empty(), "the runner comes back to report")
	assert_false(report.contains("True rank"), "a news run has no rank or pay to file")
