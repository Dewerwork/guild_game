extends GutTest
## The armoury, kit at dispatch, loot from debriefs, and tradespeople.

const H := preload("res://tests/helpers.gd")
const TRADER_ONLY := {"traders": {"traders": [H.TEST_TRADER]}}
## A trader every morning, carrying one of each thing.
const TRADER_DAILY := {"trade.visit_chance_percent": 100, "trade.stock_most_of_each": 1}


func _trader_sim(overrides: Dictionary = {}) -> Simulation:
	var all := TRADER_DAILY.duplicate()
	all.merge(overrides, true)
	return H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D")], all, TRADER_ONLY)


func _uid_in_stock(trader: Dictionary, item_id: String) -> int:
	for good: Dictionary in trader["stock"]:
		if good["item"] == item_id:
			return int(good["uid"])
	return -1


# --- The armoury and kit ----------------------------------------------------------


func test_the_armoury_starts_with_the_guild_kit() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D")])
	var items: Array[String] = []
	for entry: Dictionary in sim.view()["armoury"]:
		items.append(str(entry["item"]))
		assert_true(entry["in_store"])
	assert_eq(PackedStringArray(items), PackedStringArray(["guild_shield", "healing_draught", "healing_draught"]))


func test_kit_that_helps_with_a_real_demand_raises_the_fit() -> void:
	var sim := H.quiet_sim({"visible_tags": ["undead"]}, [H.adventurer("a1", "Fighter", "D")])
	var members: Array[Adventurer] = [sim.find_adventurer("a1")]
	var quest := sim._fit_quest(sim.quests["q1"])
	var bare := Fit.breakdown(sim._fit_members(members), quest, sim.data)
	var blade := Fit.breakdown(sim._fit_members(members), quest, sim.data, {"armoury": ["silvered_blade"]})
	var spear := Fit.breakdown(sim._fit_members(members), quest, sim.data, {"armoury": ["boar_spear"]})
	assert_eq(blade["armoury"], 8.0, "a silvered blade helps against the undead")
	assert_eq(int(blade["fit"]) - int(bare["fit"]), 8)
	assert_eq(spear["armoury"], 0.0, "a boar spear does not")
	var lots := Fit.breakdown(sim._fit_members(members), quest, sim.data,
		{"armoury": ["silvered_blade", "blessed_amulet", "holy_water"]})
	assert_eq(lots["armoury"], 15.0, "kit from the armoury is capped at max_armoury_bonus")


func test_kit_helps_against_a_hidden_hazard_it_happens_to_suit() -> void:
	var sim := H.quiet_sim({"visible_tags": ["beasts"], "hidden_hazards": ["undead"]}, [H.adventurer("a1", "Fighter", "D")])
	var members: Array[Adventurer] = [sim.find_adventurer("a1")]
	var fit := Fit.breakdown(sim._fit_members(members), sim._fit_quest(sim.quests["q1"]), sim.data, {"armoury": ["holy_water"]})
	assert_eq(fit["armoury"], 6.0)


func test_each_adventurer_carries_one_thing() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D")])
	H.post(sim, "q1", "D")
	var two := [H.stored_uid(sim, "guild_shield"), H.stored_uid(sim, "healing_draught")]
	var result := H.send(sim, "q1", ["a1"], two)
	assert_false(result["ok"])
	assert_eq(sim.calendar.slots_left, 7, "nothing stamped")


func test_lent_gear_comes_back_and_consumables_are_used_up() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D"), H.adventurer("a2", "Fighter", "D")])
	var shield := H.stored_uid(sim, "guild_shield")
	var draught := H.stored_uid(sim, "healing_draught")
	var party_id := H.post_and_dispatch(sim, ["a1", "a2"], 20, [shield, draught])
	assert_eq(sim.find_stored(shield)["lent"], party_id, "the shield is lent")
	assert_true(sim.find_stored(draught).is_empty(), "the draught is used up")
	assert_eq(sim.armoury.size(), 2, "the shield and the other draught remain")
	var shown: Array = sim.view()["armoury"]
	assert_false(shown[0]["in_store"])
	assert_string_contains(str(shown[0]["status"]), "With the party")
	H.end_days_until(sim, sim.find_party(party_id).return_day)
	assert_eq(sim.find_stored(shield)["lent"], 0, "back in store when the party walks in")


func test_gear_with_a_party_marked_dead_is_lost_until_they_walk_back() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Rogue", "F"), H.adventurer("a2", "Wizard", "F")])
	var shield := H.stored_uid(sim, "guild_shield")
	var party_id := H.post_and_dispatch(sim, ["a1", "a2"], -50, [shield])
	var party := sim.find_party(party_id)
	assert_eq(party.tier["id"], "disaster")
	H.end_days_until(sim, party.expected_return_day + 1)
	sim.mark_missing(party_id)
	sim.mark_dead(party_id)
	assert_true(sim.find_stored(shield)["lost"])
	assert_string_contains(str(sim.view()["armoury"][0]["status"]), "Lost")
	H.end_days_until(sim, party.return_day)
	assert_false(sim.find_stored(shield)["lost"], "the shield comes home with them")
	assert_eq(sim.find_stored(shield)["lent"], 0)


func test_a_healing_draught_takes_the_edge_off_a_wound() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D")])
	var draught := H.stored_uid(sim, "healing_draught")
	var party_id := H.post_and_dispatch(sim, ["a1"], 5, [draught])
	var party := sim.find_party(party_id)
	assert_eq(party.tier["id"], "costly_success", "a costly success hurts one member")
	assert_eq(party.fates["a1"], Outcome.FATE_NONE, "the draught undid it")
	assert_eq(party.soaked, 1)
	H.end_days_until(sim, party.return_day)
	sim.debrief(party_id)
	H.ask(sim, party_id, ["ask_kit"])
	assert_string_contains(H.said(sim, party_id), "healing draught saved someone a worse wound")


func test_soak_lifts_the_worst_wound_one_step_and_never_undoes_a_death() -> void:
	var fates := {"a": Outcome.FATE_HURT, "b": Outcome.FATE_BADLY_HURT, "c": Outcome.FATE_DEAD}
	var ids: Array[String] = ["a", "b", "c"]
	assert_eq(Loot.apply_soak(fates, ids, 1), 1)
	assert_eq(fates, {"a": Outcome.FATE_HURT, "b": Outcome.FATE_HURT, "c": Outcome.FATE_DEAD})
	assert_eq(Loot.apply_soak(fates, ids, 5), 2, "only two more steps to take")
	assert_eq(fates, {"a": Outcome.FATE_NONE, "b": Outcome.FATE_NONE, "c": Outcome.FATE_DEAD})


func test_the_debrief_says_which_kit_earned_its_keep() -> void:
	var sim := H.quiet_sim({"visible_tags": ["undead"]}, [H.adventurer("a1", "Cleric", "D"), H.adventurer("a2", "Cleric", "D")])
	var blade := H.stock(sim, "silvered_blade")
	var spear := H.stock(sim, "boar_spear")
	var party_id := H.post_and_dispatch(sim, ["a1", "a2"], 20, [blade, spear])
	H.end_days_until(sim, sim.find_party(party_id).return_day)
	sim.debrief(party_id)
	assert_false(H.said(sim, party_id).contains("earned its keep"), "the kit comes up only when asked")
	H.ask(sim, party_id, ["ask_kit"])
	var text := H.said(sim, party_id)
	assert_string_contains(text, "silvered blade earned its keep")
	assert_string_contains(text, "never needed the boar spear")


# --- Loot ------------------------------------------------------------------------


func test_a_party_brings_back_loot_from_the_quests_real_demands() -> void:
	var sim := H.quiet_sim({"visible_tags": ["undead"], "hidden_hazards": ["beasts"]}, [H.adventurer("a1", "Cleric", "D")])
	var party_id := H.post_and_dispatch(sim, ["a1"], 20)
	var party := sim.find_party(party_id)
	H.end_days_until(sim, party.return_day)
	var report: Dictionary = sim.debrief(party_id)["report"]
	# A clean success brings 2, and a D-rank job one more.
	assert_eq(party.loot.size(), 3)
	var allowed: Array = sim.data.loot_tables["undead"] + sim.data.loot_tables["beasts"]
	var price := 0
	for item_id: String in party.loot:
		assert_true(allowed.has(item_id), "%s comes from the quest's tags" % item_id)
		price += Market.asking_price(sim.data.item_def(item_id), sim.tuning)
	assert_eq(party.loot_price, price, "they ask half what it is worth")
	assert_eq(report["loot_price"], price)
	assert_string_contains(str(report["text"]), "We brought back")
	assert_eq(sim.view()["loot_offers"].size(), 1)


func test_loot_is_seeded_from_the_party_and_never_moves_the_main_rolls() -> void:
	var first := H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D")])
	var second := H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D")])
	for sim: Simulation in [first, second]:
		var party_id := H.post_and_dispatch(sim, ["a1"], 45)
		H.end_days_until(sim, sim.find_party(party_id).return_day)
		var before := sim.rng.state
		sim.debrief(party_id)
		assert_eq(sim.rng.state, before, "loot draws from its own generator")
	assert_eq(first.parties[0].loot, second.parties[0].loot)


func test_a_failure_brings_nothing_back() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D"), H.adventurer("a2", "Cleric", "D")])
	var party_id := H.post_and_dispatch(sim, ["a1", "a2"], -30)
	var party := sim.find_party(party_id)
	assert_eq(party.tier["id"], "bad_failure")
	H.end_days_until(sim, party.return_day)
	sim.debrief(party_id)
	assert_true(party.loot.is_empty())
	assert_eq(sim.view()["loot_offers"].size(), 0)


func test_loot_can_be_bought_only_on_the_day_of_the_debrief() -> void:
	var sim := H.with_reactions(H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D")]))
	var party_id := H.post_and_dispatch(sim, ["a1"], 20)
	var party := sim.find_party(party_id)
	H.end_days_until(sim, party.return_day)
	sim.debrief(party_id)
	var slots := sim.calendar.slots_left
	var budget := sim.money.desk_budget
	var loyalty := sim.find_adventurer("a1").loyalty
	var stored := sim.armoury.size()
	assert_true(sim.buy_loot(party_id)["ok"])
	assert_eq(sim.calendar.slots_left, slots, "buying loot is free")
	assert_eq(sim.money.desk_budget, budget - party.loot_price)
	assert_eq(sim.armoury.size(), stored + party.loot.size())
	assert_eq(sim.find_adventurer("a1").loyalty, loyalty + 3, "they like being paid for it")
	assert_false(sim.buy_loot(party_id)["ok"], "only once")
	assert_eq(sim.week_summary(1)["purchases"], party.loot_price)

	var later := H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D")])
	var later_id := H.post_and_dispatch(later, ["a1"], 20)
	H.end_days_until(later, later.find_party(later_id).return_day)
	later.debrief(later_id)
	later.end_day()
	var refused := later.buy_loot(later_id)
	assert_false(refused["ok"])
	assert_eq(refused["error"], "They sold it elsewhere.")


# --- Tradespeople -------------------------------------------------------------------


func test_a_tradesperson_comes_in_with_goods_and_prices_set_by_standing() -> void:
	var sim := _trader_sim()
	var traders: Array = sim.view()["traders"]
	assert_eq(traders.size(), 1)
	var trader: Dictionary = traders[0]
	assert_eq(trader["attitude"], "Friendly")
	assert_eq(trader["greeting"], "Friendly hello.")
	var items: Array[String] = []
	for good: Dictionary in trader["stock"]:
		items.append(str(good["item"]))
	assert_eq(PackedStringArray(items), PackedStringArray(["silvered_blade", "healing_draught"]), "the longbow needs more standing")
	# At standing 50 they charge 130% and pay 70% of value, times what they pay for the category.
	assert_eq(int(trader["stock"][0]["price"]), 156)
	assert_eq(int(trader["stock"][1]["price"]), 33, "with medicine off the draught is worth 25, as before")
	var wants := {}
	for want: Dictionary in trader["wants"]:
		wants[want["item"]] = int(want["offer"])
	assert_eq(wants, {"guild_shield": 18}, "they buy arms at half, and no remedies")


func test_prices_improve_with_standing() -> void:
	var tuning := H.brief_tuning()
	var blade: Dictionary = GameData.load_default().item_def("silvered_blade")
	assert_eq(Market.charge(blade, 0, tuning), 180)
	assert_eq(Market.charge(blade, 100, tuning), 132)
	var def := {"buys": {"arms": 100}}
	assert_eq(Market.pays(blade, def, 0, tuning), 60)
	assert_eq(Market.pays(blade, def, 100, tuning), 108)
	assert_eq(Market.pays(blade, {"buys": {"relics": 100}}, 100, tuning), 0, "not their trade")


func test_signing_a_bill_buys_and_sells_and_is_stamped_once() -> void:
	var sim := _trader_sim()
	var trader: Dictionary = sim.view()["traders"][0]
	var blade := _uid_in_stock(trader, "silvered_blade")
	var shield := H.stored_uid(sim, "guild_shield")
	var result := sim.trade("t1", [blade], [shield])
	assert_true(result["ok"], str(result.get("error", "")))
	assert_eq(sim.calendar.slots_left, 7)
	assert_eq(sim.money.desk_budget, 200 + 18 - 156)
	assert_eq(sim.money.purse, 5, "a bill that sells something earns the commission")
	assert_eq(H.stored_uid(sim, "guild_shield"), -1, "the shield is sold")
	assert_ne(H.stored_uid(sim, "silvered_blade"), -1, "the blade is in the armoury")
	assert_eq(sim.find_trader("t1").standing, 55, "2 for the bill and 3 for 174 copper of business")
	assert_eq(sim.week_summary(1)["sales"], 18)
	assert_eq(sim.week_summary(1)["purchases"], 156)
	assert_eq(sim.week_summary(1)["desk_earnings"], 18)
	assert_eq(sim.week_summary(1)["desk_spending"], 156)
	assert_eq((sim.view()["traders"][0]["stock"] as Array).size(), 1, "the blade left their stock")


func test_a_tradesperson_buys_only_their_own_categories() -> void:
	var sim := _trader_sim()
	var draught := H.stored_uid(sim, "healing_draught")
	var result := sim.trade("t1", [], [draught])
	assert_false(result["ok"])
	assert_string_contains(str(result["error"]), "does not buy")
	assert_eq(sim.calendar.slots_left, 8)


func test_a_bill_the_desk_cannot_cover_is_refused() -> void:
	var sim := _trader_sim({"money.starting_desk_budget": 100})
	var trader: Dictionary = sim.view()["traders"][0]
	var result := sim.trade("t1", [_uid_in_stock(trader, "silvered_blade")], [])
	assert_false(result["ok"])
	assert_eq(result["error"], "The desk budget cannot cover it.")


func test_lent_gear_cannot_be_sold() -> void:
	var sim := _trader_sim()
	var shield := H.stored_uid(sim, "guild_shield")
	H.post_and_dispatch(sim, ["a1"], 20, [shield])
	assert_false(sim.trade("t1", [], [shield])["ok"])


func test_a_tradesperson_left_waiting_all_day_thinks_less_of_the_guild() -> void:
	var sim := _trader_sim()
	sim.end_day()
	assert_eq(sim.find_trader("t1").standing, 47)
	assert_string_contains(" ".join(PackedStringArray(sim.day_log)), "left without a deal")


func test_sending_a_tradesperson_away_is_free_but_noticed() -> void:
	var sim := _trader_sim()
	assert_true(sim.send_trader_away("t1")["ok"])
	assert_eq(sim.calendar.slots_left, 8)
	assert_eq(sim.find_trader("t1").standing, 49)
	assert_eq(sim.view()["traders"].size(), 0)
	sim.end_day()
	assert_eq(sim.find_trader("t1").standing, 49, "no second mark for leaving")


func test_a_tradesperson_never_visits_two_days_running() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D")], TRADER_DAILY)
	var last := ""
	for day: int in range(10):
		var visiting: Array = sim.view()["traders"]
		assert_eq(visiting.size(), 1, "one comes every morning")
		assert_ne(visiting[0]["id"], last)
		last = str(visiting[0]["id"])
		sim.end_day()
