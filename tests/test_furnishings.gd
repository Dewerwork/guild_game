extends GutTest
## Furnishings for the clerk's room (L7; OWN-6 to OWN-8, L7-3): the data; a
## visiting tradesperson carries up to two of the pieces they sell; bought
## from the purse, with no time slot; refused when the purse is short; they
## land on the desk and are carried like anything else; and they do nothing
## to any other value.

const H := preload("res://tests/helpers.gd")

## A tradesperson every morning, and the clerk's room on.
const ON := {"living.enabled": true, "trade.visit_chance_percent": 100}


func _sim() -> Simulation:
	return H.quiet_sim({"visible_tags": ["beasts"]}, [H.adventurer("a1", "Fighter", "D")], ON)


func _visiting(sim: Simulation) -> Market.Trader:
	for trader: Market.Trader in sim.traders:
		if trader.visiting:
			return trader
	return null


## The morning a tradesperson comes with a furnishing to sell.
func _with_furnishing(sim: Simulation) -> Market.Trader:
	for day: int in range(10):
		var trader := _visiting(sim)
		if trader != null and not trader.furnishings.is_empty():
			return trader
		sim.end_day()
	return null


func test_every_furnishing_has_a_price_a_size_and_a_seller() -> void:
	var data := H.content_data()
	assert_eq(data.furnishing_order.size(), 8)
	for id: String in data.furnishing_order:
		var def: Dictionary = data.furnishings[id]
		assert_gt(int(def["price"]), 0, id)
		assert_false(data.trader_def(str(def["sold_by"])).is_empty(), "%s is sold by someone who visits" % id)
	assert_eq_deep(data._validate_furnishings(), [] as Array[String])


func test_a_visit_brings_up_to_two_of_their_own_pieces() -> void:
	var sim := _sim()
	var trader := _with_furnishing(sim)
	assert_not_null(trader)
	assert_lte(trader.furnishings.size(), 2)
	for id: String in trader.furnishings:
		assert_eq(str(sim.data.furnishings[id]["sold_by"]), trader.id, "of their own kind")
	var row: Dictionary = sim.trader_view(trader)["furnishings"][0]
	assert_eq(str(row["id"]), trader.furnishings[0])
	assert_true(row.has("price") and row.has("affordable"))


func test_bought_from_the_purse_with_no_slot_and_it_lands_on_the_desk() -> void:
	var sim := _sim()
	var trader := _with_furnishing(sim)
	var id := trader.furnishings[0]
	var price := int(sim.data.furnishings[id]["price"])
	sim.money.purse = 100
	var budget := sim.money.desk_budget
	var slots := sim.calendar.slots_left
	var out := sim.buy_furnishing(trader.id, id)
	assert_true(out["ok"], str(out))
	assert_eq(sim.money.purse, 100 - price)
	assert_eq(sim.money.desk_budget, budget, "the clerk's own money, not the desk's")
	assert_eq(sim.calendar.slots_left, slots, "no time slot")
	assert_false(trader.furnishings.has(id), "sold")
	var owned: Array = sim.view()["furnishings"]
	assert_eq(owned.size(), 1)
	assert_eq(str(owned[0]["room"]), "desk")
	assert_false(sim.buy_furnishing(trader.id, id)["ok"], "once")


func test_refused_when_the_purse_is_short() -> void:
	var sim := _sim()
	var trader := _with_furnishing(sim)
	sim.money.purse = 1
	var out := sim.buy_furnishing(trader.id, trader.furnishings[0])
	assert_false(out["ok"])
	assert_string_contains(str(out["error"]), "purse")
	assert_true(sim.furnishings.is_empty())
	assert_false(sim.buy_furnishing("nobody", "wolf_rug")["ok"])


func test_carried_up_to_your_room_like_anything_else() -> void:
	var sim := _sim()
	var trader := _with_furnishing(sim)
	sim.money.purse = 100
	var uid := int(sim.buy_furnishing(trader.id, trader.furnishings[0])["uid"])
	assert_true(sim.move_item(uid, "own_room")["ok"])
	assert_eq(str(sim.view()["furnishings"][0]["room"]), "own_room")
	assert_false(sim.move_item(uid, "attic")["ok"])
	assert_false(sim.view()["armoury"].any(func(row: Dictionary) -> bool: return int(row["uid"]) == uid),
		"not the guild's: not in the stock ledger")


func test_a_furnishing_changes_nothing_else() -> void:
	var sim := _sim()
	var trader := _with_furnishing(sim)
	sim.money.purse = 100
	var fit := sim.debug_fit_preview("q1", ["a1"]) if sim.quests.has("q1") else {}
	var before := _values(sim)
	var uid := int(sim.buy_furnishing(trader.id, trader.furnishings[0])["uid"])
	sim.move_item(uid, "own_room")
	assert_eq_deep(_values(sim), before)
	if not fit.is_empty():
		assert_eq(JSON.stringify(sim.debug_fit_preview("q1", ["a1"])), JSON.stringify(fit), "no effect on the fit (OWN-8)")


## Everything a furnishing might touch, but the purse.
func _values(sim: Simulation) -> Dictionary:
	var adventurer := sim.find_adventurer("a1")
	var staff := {}
	for id: String in sim.staff:
		var member: Staff = sim.staff[id]
		staff[id] = [member.loyalty, member.morale, member.trust, member.liking]
	return {"budget": sim.money.desk_budget, "slots": sim.calendar.slots_left, "loyalty": adventurer.loyalty,
		"morale": adventurer.morale, "trust": adventurer.trust, "staff": staff, "standing": sim.traders.map(
			func(trader: Market.Trader) -> int: return trader.standing), "armoury": sim.armoury.size()}
