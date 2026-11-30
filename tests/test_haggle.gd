extends GutTest
## Haggling with a returned party over what they brought back.

const H := preload("res://tests/helpers.gd")
const ALL_WORN := {"loot.worn_percent": 100}


## A party back from a clean success on a D-rank beast hunt, debriefed, with
## three pieces of loot to sell. Returns the party id.
func _back_with_loot(sim: Simulation, member_ids: Array = ["a1"]) -> int:
	var party_id := H.post_and_dispatch(sim, member_ids, 20)
	H.end_days_until(sim, sim.find_party(party_id).return_day)
	assert_true(sim.debrief(party_id)["ok"])
	assert_eq(sim.find_party(party_id).loot.size(), 3, "a clean success on a D-rank job brings three")
	return party_id


func _sim(fields: Dictionary = {}, overrides: Dictionary = {}) -> Simulation:
	return H.with_reactions(H.quiet_sim({"visible_tags": ["beasts"]}, [H.adventurer("a1", "Fighter", "D", fields)], overrides))


func _bargain(sim: Simulation, party_id: int) -> Bargain:
	return sim.find_party(party_id).bargain


func _price(sim: Simulation, party_id: int) -> int:
	return int(sim.conversation_view(Simulation.debrief_key(party_id))["sheet"]["bargain"]["price"])


func test_wear_never_changes_what_they_bring_back() -> void:
	var plain := _sim()
	var worn := _sim({}, ALL_WORN)
	var plain_id := _back_with_loot(plain)
	var worn_id := _back_with_loot(worn)
	assert_eq(plain.find_party(plain_id).loot, worn.find_party(worn_id).loot, "the same pieces")
	assert_eq(plain.find_party(plain_id).loot_wear, ["sound", "sound", "sound"], "the brief's tuning wears nothing")
	assert_eq(worn.find_party(worn_id).loot_wear, ["worn", "worn", "worn"])
	var tuning := H.brief_tuning({"loot.worn_percent": 30, "loot.fine_percent": 30})
	assert_eq(Loot.roll_wear(8, tuning, "seed"), Loot.roll_wear(8, tuning, "seed"), "seeded")


func test_an_honest_seller_owns_up_to_worn_goods_and_another_does_not() -> void:
	var tuning := H.brief_tuning({"temperament.honest_at": 50})
	var wear: Array[String] = ["worn", "sound", "fine"]
	var honest := Adventurer.new()
	honest.temperament_overrides = {"honesty": 80}
	var sly := Adventurer.new()
	sly.temperament_overrides = {"honesty": 20}
	assert_eq(DebriefTalk.claimed_wear(wear, honest, tuning), wear)
	assert_eq(DebriefTalk.claimed_wear(wear, sly, tuning), ["sound", "sound", "fine"])


func test_their_price_follows_the_pieces_their_state_and_their_ambition() -> void:
	var sim := _sim({}, ALL_WORN)
	var party_id := _back_with_loot(sim)
	var party := sim.find_party(party_id)
	var seller := sim.find_adventurer("a1")
	var whole := DebriefTalk.asking(party, [0, 1, 2], seller, sim.data)
	var first := DebriefTalk.asking(party, [0], seller, sim.data)
	assert_eq(first, Market.asking_price(sim.data.item_def(party.loot[0]), sim.tuning, 60.0), "worn, and said so")
	assert_lt(first, whole)
	seller.temperament_overrides = {"ambition": 100}
	sim.tuning = sim.tuning.with_overrides({"loot.ambition_percent_per_point": 0.2})
	sim.data.tuning = sim.tuning
	assert_eq(DebriefTalk.asking(party, [0], seller, sim.data),
		Market.asking_price(sim.data.item_def(party.loot[0]), sim.tuning, 60.0, 10.0), "a grasping seller asks more")


func test_the_clerk_ticks_a_lot_and_it_locks_once_they_name_a_price() -> void:
	var sim := _sim()
	var party_id := _back_with_loot(sim)
	var party := sim.find_party(party_id)
	var whole := party.loot_price
	var picked := sim.pick_loot(party_id, [1])
	assert_true(picked["ok"])
	assert_lt(int(picked["asking"]), whole, "one piece costs less than three")
	assert_eq(party.loot_picks, [1])
	assert_false(sim.pick_loot(party_id, [5])["ok"], "no such piece")
	H.ask(sim, party_id, ["talk_price"])
	assert_not_null(party.bargain)
	assert_eq(party.loot_opening, int(picked["asking"]))
	var late := sim.pick_loot(party_id, [0, 1])
	assert_eq(late["error"], "They have already named their price.")


func test_how_each_case_lands_with_the_seller() -> void:
	var tuning := H.brief_tuning()
	var party := Party.new()
	party.loot.assign(["wolf_pelts", "wolf_pelts"])
	party.loot_picks.assign([0, 1])
	party.loot_wear.assign(["worn", "sound"])
	party.loot_said.assign(["sound", "sound"])
	var seller := Adventurer.new()
	assert_eq(DebriefTalk.strength_of("worn", party, seller, tuning), "strong", "they hid the wear")
	party.loot_said.assign(["worn", "sound"])
	assert_eq(DebriefTalk.strength_of("worn", party, seller, tuning), "weak", "they owned up to it")
	party.loot_wear.assign(["sound", "sound"])
	assert_eq(DebriefTalk.strength_of("worn", party, seller, tuning), "backfire", "there was nothing wrong with it")
	seller.loyalty = 90
	assert_eq(DebriefTalk.strength_of("guild", party, seller, tuning), "strong")
	seller.loyalty = 20
	assert_eq(DebriefTalk.strength_of("guild", party, seller, tuning), "backfire")
	seller.temperament_overrides = {"ambition": 90}
	assert_eq(DebriefTalk.strength_of("pressure", party, seller, tuning), "backfire")
	assert_eq(DebriefTalk.strength_of("work", party, seller, tuning), "strong")
	seller.temperament_overrides = {"ambition": 50, "courage": 20}
	assert_eq(DebriefTalk.strength_of("pressure", party, seller, tuning), "strong")
	assert_eq(DebriefTalk.strength_of("halfway", party, seller, tuning), "fair")


func test_a_good_strike_lowers_the_price_and_buying_stores_only_the_lot() -> void:
	var sim := _sim({}, ALL_WORN)
	var party_id := _back_with_loot(sim)
	var party := sim.find_party(party_id)
	sim.pick_loot(party_id, [0])
	var stored := sim.armoury.size()
	var budget := sim.money.desk_budget
	var struck := H.haggle(sim, party_id, "halfway", "big")
	assert_eq(struck["hit"], "big")
	var price := _price(sim, party_id)
	assert_lt(price, party.loot_opening, "the price came down")
	assert_string_contains(H.said(sim, party_id), "%d copper" % price)
	var slots := sim.calendar.slots_left
	H.ask(sim, party_id, ["accept_price"])
	assert_true(party.loot_bought)
	assert_eq(sim.calendar.slots_left, slots, "haggling is free")
	assert_eq(sim.money.desk_budget, budget - price)
	assert_eq(sim.armoury.size(), stored + 1, "only the piece ticked")
	assert_eq(sim.armoury[sim.armoury.size() - 1]["item"], party.loot[0])
	assert_eq(sim.armoury[sim.armoury.size() - 1]["wear"], "worn", "in the state it is really in")
	assert_eq(sim.week_summary(1)["purchases"], price)


func test_a_hard_bargain_costs_the_seller_some_goodwill() -> void:
	var sim := _sim()
	var party_id := _back_with_loot(sim)
	var loyalty := sim.find_adventurer("a1").loyalty
	H.haggle(sim, party_id, "halfway", "big")
	H.haggle(sim, party_id, "work", "big")
	assert_gte(_bargain(sim, party_id).terms, sim.tuning.get_int("bargain.hard_bargain_percent"))
	H.ask(sim, party_id, ["accept_price"])
	assert_eq(sim.find_adventurer("a1").loyalty, loyalty + 3 - 2, "glad of the sale, sore about the price")


func test_turning_it_down_disappoints_the_seller_and_the_offer_is_gone() -> void:
	var sim := _sim()
	var party_id := _back_with_loot(sim)
	var morale := sim.find_adventurer("a1").morale
	H.ask(sim, party_id, ["talk_price", "decline_price"])
	assert_eq(sim.find_adventurer("a1").morale, morale - 2)
	assert_eq(sim.buy_loot(party_id)["error"], "You turned it down.")
	assert_eq(sim.view()["loot_offers"].size(), 0)


func test_missing_runs_out_their_temper_and_the_price_goes_back_up() -> void:
	var sim := _sim()
	var party_id := _back_with_loot(sim)
	H.haggle(sim, party_id, "halfway", "big")
	assert_lt(_price(sim, party_id), sim.find_party(party_id).loot_opening)
	H.haggle(sim, party_id, "guild", "miss")
	var last := H.haggle(sim, party_id, "pressure", "miss")
	assert_eq(last["hit"], "walked")
	var view: Dictionary = sim.conversation_view(Simulation.debrief_key(party_id))
	assert_eq(view["mood"], "Fed up")
	assert_eq(_price(sim, party_id), sim.find_party(party_id).loot_opening, "back to their first price")
	assert_true(H.said(sim, party_id).ends_with("%d copper, and not a copper less.”" % sim.find_party(party_id).loot_opening)
		or H.said(sim, party_id).ends_with("%d copper, or we take it to the traders.”" % sim.find_party(party_id).loot_opening),
		"they say so, at their first price")


func test_they_never_go_below_their_floor() -> void:
	var sim := _sim({"loyalty": 50}, {"loot_bargain.floor_percent": 45})
	var party_id := _back_with_loot(sim)
	var struck := H.haggle(sim, party_id, "halfway", "big")
	assert_eq(struck["hit"], "limit", "45% of the worth is as low as they go")
	assert_eq(_bargain(sim, party_id).phase, Bargain.FINAL)
	var price := _price(sim, party_id)
	assert_true(H.said(sim, party_id).ends_with("%d copper, and that's my last word.”" % price)
		or H.said(sim, party_id).ends_with("%d copper. I'll not go lower.”" % price), "they say it is their last word")


func test_a_strike_needs_a_case_first() -> void:
	var sim := _sim()
	var party_id := _back_with_loot(sim)
	var key := Simulation.debrief_key(party_id)
	assert_eq(sim.haggle_strike(key, 500)["error"], "There is no haggle under way.")
	H.ask(sim, party_id, ["talk_price"])
	assert_eq(sim.haggle_strike(key, 500)["error"], "Make your case first.")


func test_the_offer_ends_with_the_debrief() -> void:
	var sim := _sim()
	var party_id := _back_with_loot(sim)
	sim.end_debrief(party_id)
	assert_eq(sim.buy_loot(party_id)["error"], "They sold it elsewhere.")
	assert_eq(sim.view()["loot_offers"].size(), 0)


func test_worn_goods_fetch_less_from_a_trader() -> void:
	var tuning := H.brief_tuning()
	var pelts := {"value": 20, "category": "hides"}
	var butcher := {"buys": {"hides": 100}}
	assert_lt(Market.pays(pelts, butcher, 50, tuning, Market.wear_value("worn", tuning)),
		Market.pays(pelts, butcher, 50, tuning))
	assert_gt(Market.pays(pelts, butcher, 50, tuning, Market.wear_value("fine", tuning)),
		Market.pays(pelts, butcher, 50, tuning))


func test_a_haggle_holds_no_hidden_values_on_screen_and_replays_exactly() -> void:
	var sim := _sim({}, ALL_WORN)
	var party_id := _back_with_loot(sim)
	H.ask(sim, party_id, ["ask_loot"])
	H.haggle(sim, party_id, "worn", "small")
	var view: Dictionary = sim.conversation_view(Simulation.debrief_key(party_id))
	var shown := JSON.stringify(view)
	for hidden: String in ["\"limit\"", "\"temper\"", "\"strength\"", "\"loot_wear\"", "\"member_bands\""]:
		assert_false(shown.contains(hidden), "%s stays hidden" % hidden)
	H.ask(sim, party_id, ["accept_price"])
	var replay := _sim({}, ALL_WORN)
	replay.forced_rolls.append(sim.find_party(party_id).roll)
	for action: Dictionary in sim.action_log:
		replay.apply_action(action)
	assert_eq(JSON.stringify(replay.snapshot()), JSON.stringify(sim.snapshot()))
