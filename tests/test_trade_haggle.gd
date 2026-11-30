extends GutTest
## Haggling with a visiting tradesperson over a bill of sale.

const H := preload("res://tests/helpers.gd")
## A trader every morning, carrying one of each thing.
const TRADER_DAILY := {"trade.visit_chance_percent": 100, "trade.stock_most_of_each": 1}
const KEY := "trade:t1"


## The test trader, at standing 50, soft on a big order and hard on pressure,
## giving at most 30% plus 5% for their standing.
func _sim(profile: Dictionary = {}) -> Simulation:
	var trader: Dictionary = H.TEST_TRADER.duplicate(true)
	var bargain := {"temper": 4, "limit_percent": 30, "shrink_percent": 0, "soft_on": ["bulk"], "hard_on": ["pressure"]}
	bargain.merge(profile, true)
	trader["bargain"] = bargain
	return H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D")], TRADER_DAILY, {"traders": {"traders": [trader]}})


func _stock_uid(sim: Simulation, item_id: String) -> int:
	for good: Dictionary in sim.trader_view(sim.find_trader("t1"))["stock"]:
		if good["item"] == item_id:
			return int(good["uid"])
	return -1


func _offered(sim: Simulation) -> Array:
	return sim.conversation_view(KEY)["choices"].map(func(choice: Dictionary) -> String: return str(choice["id"]))


## Ticks the silvered blade to buy (156 copper) and the guild's shield to sell (18).
func _bill(sim: Simulation) -> Array:
	var blade := _stock_uid(sim, "silvered_blade")
	var shield := H.stored_uid(sim, "guild_shield")
	assert_true(sim.set_bill("t1", [blade], [shield])["ok"])
	return [[blade], [shield]]


func test_they_greet_you_and_the_talk_ends_when_they_leave() -> void:
	var sim := _sim()
	var talk := sim.conversation_view(KEY)
	assert_eq(talk["transcript"][0]["text"], "Friendly hello.")
	assert_eq(talk["transcript"][0]["name"], "Test Trader")
	assert_false(_offered(sim).has("talk_price"), "nothing to haggle over until the bill is ticked")
	sim.send_trader_away("t1")
	assert_true(sim.conversation_view(KEY)["ended"])
	assert_eq(sim.conversation_view(KEY)["end_reason"], "left")


func test_the_bill_locks_while_it_is_haggled_over() -> void:
	var sim := _sim()
	var bill := _bill(sim)
	assert_eq(sim.conversation_view(KEY)["bill"]["list_spend"], 156)
	assert_eq(sim.conversation_view(KEY)["bill"]["list_earn"], 18)
	assert_true(_offered(sim).has("talk_price"))
	sim.choose(KEY, "talk_price")
	assert_true(sim.conversation_view(KEY)["bill"]["locked"])
	assert_eq(sim.set_bill("t1", bill[0], [])["error"], "The bill is already being haggled over.")


func test_each_case_lands_by_their_ways_and_their_standing() -> void:
	var tuning := H.brief_tuning()
	var trader := Market.Trader.new()
	var profile := Market.bargain_profile({"bargain": {"soft_on": ["elsewhere"], "hard_on": ["halfway"]}})
	trader.standing = 80
	assert_eq(TradeTalk.strength_of("regular", trader, profile, 0, tuning), "strong", "warm")
	trader.standing = 50
	assert_eq(TradeTalk.strength_of("regular", trader, profile, 0, tuning), "fair", "friendly")
	trader.standing = 25
	assert_eq(TradeTalk.strength_of("regular", trader, profile, 0, tuning), "weak", "cool")
	trader.standing = 5
	assert_eq(TradeTalk.strength_of("regular", trader, profile, 0, tuning), "backfire", "wary")
	assert_eq(TradeTalk.strength_of("bulk", trader, profile, 500, tuning), "strong", "a big order")
	assert_eq(TradeTalk.strength_of("bulk", trader, profile, 20, tuning), "weak", "a small one")
	assert_eq(TradeTalk.strength_of("elsewhere", trader, profile, 0, tuning), "strong", "their soft spot")
	assert_eq(TradeTalk.strength_of("halfway", trader, profile, 0, tuning), "backfire", "their hard spot")
	assert_eq(TradeTalk.strength_of("pressure", trader, profile, 0, tuning), "weak")


func test_agreed_terms_come_off_what_you_pay_and_onto_what_you_are_paid() -> void:
	var sim := _sim()
	var bill := _bill(sim)
	var struck := H.haggle(sim, KEY, "halfway", "big")
	assert_eq(struck["hit"], "big")
	var shown: Dictionary = sim.conversation_view(KEY)["bill"]
	assert_eq(shown["terms"], 15)
	assert_eq(shown["spend"], 133, "15% off 156")
	assert_eq(shown["earn"], 21, "15% on 18")
	sim.choose(KEY, "accept_price")
	assert_true(sim.conversation_view(KEY)["bill"]["agreed"])
	var result := sim.trade("t1", bill[0], bill[1])
	assert_true(result["ok"], str(result.get("error", "")))
	assert_eq(sim.money.desk_budget, 200 + 21 - 133)
	assert_eq(sim.find_trader("t1").standing, 55, "a fair deal warms them as any bill does")


func test_a_hard_bargain_warms_them_less() -> void:
	var sim := _sim()
	var bill := _bill(sim)
	H.haggle(sim, KEY, "halfway", "big")
	H.haggle(sim, KEY, "bulk", "big")
	assert_eq(sim.find_trader("t1").bargain.terms, 30)
	sim.choose(KEY, "accept_price")
	var result := sim.trade("t1", bill[0], bill[1])
	assert_eq(int(result["spent"]), 109, "30% off 156")
	assert_eq(int(result["earned"]), 23, "30% on 18")
	var lift := Market.standing_for_bill(109 + 23, sim.tuning)
	assert_eq(sim.find_trader("t1").standing, 50 + lift - 2, "glad of the business, sore about the terms")


func test_terms_hold_only_for_the_bill_they_were_agreed_on() -> void:
	var sim := _sim()
	var bill := _bill(sim)
	H.haggle(sim, KEY, "halfway", "small")
	sim.choose(KEY, "accept_price")
	var refused := sim.trade("t1", bill[0], [])
	assert_eq(refused["error"], "That isn't the bill you shook on.")
	assert_eq(sim.calendar.slots_left, 8, "and it costs no time")


func test_running_out_their_temper_costs_standing_and_the_terms() -> void:
	var sim := _sim({"temper": 3})
	_bill(sim)
	H.haggle(sim, KEY, "halfway", "big")
	var last := H.haggle(sim, KEY, "regular", "miss")
	if last.get("hit", "") != "walked":
		last = H.haggle(sim, KEY, "bulk", "miss")
	assert_eq(last["hit"], "walked")
	assert_eq(sim.conversation_view(KEY)["mood"], "Fed up")
	assert_eq(sim.conversation_view(KEY)["bill"]["terms"], 0, "their prices again")
	assert_eq(sim.find_trader("t1").standing, 49)


func test_they_haggle_once_a_visit() -> void:
	var sim := _sim()
	var bill := _bill(sim)
	H.haggle(sim, KEY, "halfway", "big")
	sim.choose(KEY, "decline_price")
	assert_false(_offered(sim).has("talk_price"), "not again today")
	assert_true(sim.trade("t1", bill[0], bill[1])["ok"])
	assert_eq(sim.money.desk_budget, 200 + 18 - 156, "at their prices")


func test_a_case_they_are_hard_on_leaves_no_big_zone() -> void:
	var sim := _sim()
	_bill(sim)
	H.ask(sim, KEY, ["talk_price", "arg_pressure"])
	for zone: Dictionary in sim.conversation_view(KEY)["bill"]["bargain"]["zones"]:
		assert_eq(zone["kind"], "small")


func test_haggling_never_moves_the_main_rolls_and_replays_exactly() -> void:
	var sim := _sim()
	var before := sim.rng.state
	var bill := _bill(sim)
	H.haggle(sim, KEY, "bulk", "small")
	H.haggle(sim, KEY, "halfway", "miss")
	sim.choose(KEY, "accept_price")
	assert_eq(sim.rng.state, before)
	sim.trade("t1", bill[0], bill[1])
	var replay := _sim()
	for action: Dictionary in sim.action_log:
		replay.apply_action(action)
	assert_eq(JSON.stringify(replay.snapshot()), JSON.stringify(sim.snapshot()))


func test_their_ways_never_show_on_screen() -> void:
	var sim := _sim()
	_bill(sim)
	H.ask(sim, KEY, ["talk_price", "arg_bulk"])
	var shown := JSON.stringify(sim.conversation_view(KEY)) + JSON.stringify(sim.view())
	for hidden: String in ["\"limit\"", "\"temper\"", "\"strength\"", "\"soft_on\"", "\"hard_on\"", "\"limit_percent\"", "\"standing\""]:
		assert_false(shown.contains(hidden), "%s stays hidden" % hidden)
