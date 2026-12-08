extends GutTest
## Where things lie (L6; SIM-5, SIM-9, CAR-1 to CAR-7): each thing the guild
## owns has a room; the starting stock is split between the Armoury and the
## Cellar (L6-1); goods bought by bill or at a debrief land on the desk;
## gear a party brings back is left on the counter; move_item carries a thing
## to a room, for free, and is refused for anything out or lost; kit can go
## out from any room; the ledger says where each thing is; and a replay puts
## everything where it was. No rule reads the room.

const H := preload("res://tests/helpers.gd")
const TRADER_ONLY := {"traders": {"traders": [H.TEST_TRADER]}}
const TRADER_DAILY := {"trade.visit_chance_percent": 100, "trade.stock_most_of_each": 1}


func _room(sim: Simulation, uid: int) -> String:
	return str(sim.find_stored(uid).get("room", ""))


func _row(sim: Simulation, uid: int) -> Dictionary:
	for row: Dictionary in sim.armoury_view():
		if int(row["uid"]) == uid:
			return row
	return {}


func test_the_starting_stock_is_in_the_armoury_and_loot_in_the_cellar() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D")])
	assert_false(sim.armoury.is_empty())
	for entry: Dictionary in sim.armoury:
		var kind := str(sim.data.item_def(str(entry["item"]))["kind"])
		assert_eq(str(entry["room"]), "cellar" if kind == "loot" else "armoury", "%s (%s)" % [entry["item"], kind])
	sim._store("wolf_pelt", "sound", "cellar")
	assert_eq(str(sim.armoury.back()["room"]), "cellar")


func test_goods_from_a_signed_bill_land_on_the_desk() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D")], TRADER_DAILY, TRADER_ONLY)
	var trader: Dictionary = sim.view()["traders"][0]
	var blade := -1
	for good: Dictionary in trader["stock"]:
		if good["item"] == "silvered_blade":
			blade = int(good["uid"])
	assert_true(sim.trade("t1", [blade], [])["ok"])
	var bought := H.stored_uid(sim, "silvered_blade")
	assert_eq(_room(sim, bought), "desk", "on the desk to be carried away (CAR-5)")


func test_loot_bought_at_a_debrief_lands_on_the_desk() -> void:
	var sim := H.with_reactions(H.quiet_sim({"visible_tags": ["beasts"]}, [H.adventurer("a1", "Fighter", "D")]))
	var party_id := H.post_and_dispatch(sim, ["a1"], 20)
	H.end_days_until(sim, sim.find_party(party_id).return_day)
	assert_true(sim.debrief(party_id)["ok"])
	var party := sim.find_party(party_id)
	assert_false(party.loot.is_empty())
	var before := sim.armoury.size()
	sim.pick_loot(party_id, [0])
	assert_true(sim.buy_loot(party_id)["ok"])
	assert_true(party.loot_bought)
	assert_eq(sim.armoury.size(), before + 1)
	assert_eq(str(sim.armoury.back()["room"]), "desk")


func test_gear_a_party_brings_back_is_left_on_the_counter() -> void:
	var sim := H.quiet_sim({"distance_days": 1, "work_days": 1}, [H.adventurer("a1", "Fighter", "D")])
	var shield := H.stored_uid(sim, "guild_shield")
	assert_eq(_room(sim, shield), "armoury")
	var party_id := H.post_and_dispatch(sim, ["a1"], 30, [shield])
	assert_eq(int(sim.find_stored(shield)["lent"]), party_id)
	H.end_days_until(sim, sim.find_party(party_id).return_day)
	assert_eq(int(sim.find_stored(shield)["lent"]), 0, "back with the party")
	assert_eq(_room(sim, shield), "counter", "left on the counter (CAR-6)")


func test_move_item_carries_a_thing_to_a_room_for_free() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D")])
	var shield := H.stored_uid(sim, "guild_shield")
	var slots := sim.calendar.slots_left
	assert_true(sim.move_item(shield, "cellar")["ok"])
	assert_eq(_room(sim, shield), "cellar")
	assert_true(sim.move_item(shield, "desk")["ok"])
	assert_eq(_room(sim, shield), "desk")
	assert_eq(sim.calendar.slots_left, slots, "carrying is free")
	assert_false(sim.move_item(shield, "attic")["ok"], "no such room")
	assert_false(sim.move_item(999, "cellar")["ok"], "no such thing")


func test_nothing_out_with_a_party_or_lost_can_be_moved() -> void:
	var sim := H.quiet_sim({"distance_days": 3, "work_days": 3}, [H.adventurer("a1", "Fighter", "D")])
	var shield := H.stored_uid(sim, "guild_shield")
	H.post_and_dispatch(sim, ["a1"], 30, [shield])
	assert_eq(sim.move_item(shield, "cellar")["error"], "That is out with a party.")
	sim.find_stored(shield)["lost"] = true
	assert_eq(sim.move_item(shield, "cellar")["error"], "That was lost with its party.")


func test_kit_can_be_offered_and_lent_from_any_room() -> void:
	for room: String in ["desk", "counter", "cellar", "own_room"]:
		var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D")])
		var shield := H.stored_uid(sim, "guild_shield")
		sim.move_item(shield, room)
		H.post(sim, "q1", "D")
		assert_true(sim.offer("q1", ["a1"], [shield])["all_agree"], room)
		assert_true(sim.dispatch("q1", ["a1"], [shield])["ok"], "taken from the %s (CAR-4)" % room)
		assert_ne(int(sim.find_stored(shield)["lent"]), 0)


func test_a_tradesperson_buys_from_any_room() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D")], TRADER_DAILY, TRADER_ONLY)
	var shield := H.stored_uid(sim, "guild_shield")
	sim.move_item(shield, "cellar")
	assert_true(sim.trade("t1", [], [shield])["ok"], "carried off from the Cellar (CAR-7)")


func test_the_ledger_says_where_each_thing_is() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D")])
	var shield := H.stored_uid(sim, "guild_shield")
	assert_eq(str(_row(sim, shield)["room"]), "armoury")
	sim.move_item(shield, "cellar")
	assert_eq(str(_row(sim, shield)["room"]), "cellar")
	assert_eq(str(sim.view()["armoury"][0]["room"]), str(sim.armoury[0]["room"]), "the view's ledger too")


func test_a_replay_moves_things_just_the_same() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D")])
	var shield := H.stored_uid(sim, "guild_shield")
	sim.move_item(shield, "desk")
	sim.move_item(shield, "cellar")
	sim.end_day()
	var replay := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D")])
	for action: Dictionary in sim.action_log:
		replay.apply_action(action)
	assert_eq(JSON.stringify(replay.snapshot()), JSON.stringify(sim.snapshot()))
	assert_eq(str(replay.find_stored(shield)["room"]), "cellar")
