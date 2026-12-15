extends GutTest
## The armoury's set price, stage K2 (docs/design/dispatch-puzzle-build-brief.md,
## 7): what an enchantment is worth from its runes and its mark, at the wear
## it is in; every found piece valued so; and, with the switch on, the
## debrief's loot kept at that price or let go to the town, with no haggle.

const H := preload("res://tests/helpers.gd")
const ON := {"resolution.puzzle": true, "items.enchant": true}


func _tuning() -> Tuning:
	return H.brief_tuning(ON)


# --- The price -------------------------------------------------------------------------


func test_runes_set_the_value_a_makers_mark_adds_and_a_curse_halves() -> void:
	var price: Dictionary = _tuning().value("items.price")
	var plain := {"skill": "weapons", "grants": 1, "boost": 2}
	var worth := int(price["base"]) + 2 * int(price["per_boost"]) + int(price["per_grant"])
	assert_eq(Enchant.value(plain, _tuning()), worth)
	var maker := plain.duplicate()
	maker["mark"] = {"kind": "maker", "text": "Made well."}
	assert_eq(Enchant.value(maker, _tuning()), worth + int(price["maker"]))
	var cursed := plain.duplicate()
	cursed["mark"] = {"kind": "hunger"}
	assert_eq(Enchant.value(cursed, _tuning()),
		SimMath.round_half_up(float(worth) * float(price["curse_percent"]) / 100.0))


func test_the_set_price_is_the_value_at_the_wear_it_is_in() -> void:
	var data := H.content_data(ON)
	var priced := 0
	for item_id: String in data.items:
		var item := data.item_def(item_id)
		if Enchant.of_item(item).is_empty():
			continue
		priced += 1
		var value := Enchant.value(Enchant.of_item(item), data.tuning)
		for wear: String in ["sound", "worn"]:
			assert_eq(Enchant.price(item, wear, data.tuning), maxi(1, SimMath.round_half_up(
				float(value) * Market.wear_value(wear, data.tuning) / 100.0)), "%s, %s" % [item_id, wear])
	assert_gt(priced, 0)


func test_a_plain_thing_goes_at_the_markets_value() -> void:
	var data := H.content_data(ON)
	var item := data.item_def("wolf_pelts")
	assert_true(Enchant.of_item(item).is_empty())
	assert_eq(Enchant.price(item, "sound", data.tuning),
		maxi(1, SimMath.round_half_up(Market.value_of(item, data.tuning) * Market.wear_value("sound", data.tuning) / 100.0)))


func test_every_piece_found_on_a_job_is_valued_by_its_enchantment() -> void:
	var data := H.content_data(ON)
	var found := 0
	for item_id: String in data.items:
		var item := data.item_def(item_id)
		if str(item.get("needs", "")) != "items.enchant":
			continue
		found += 1
		assert_eq(int(item["value"]), Enchant.value(Enchant.of_item(item), data.tuning), item_id)
	assert_gt(found, 0)


# --- The debrief -----------------------------------------------------------------------


## A party back from a D job and debriefed, with one enchanted piece to sell.
func _back(overrides: Dictionary = {}) -> Simulation:
	var all := ON.duplicate()
	all.merge(overrides, true)
	var levels := {}
	for skill_id: String in H.content_data().skill_order:
		levels[skill_id] = 5
	var sim := H.quiet_sim({"visible_tags": ["beasts"], "distance_days": 1},
		[H.adventurer("a1", "Fighter", "B", {"skill_levels": levels})], all)
	H.post(sim, "q1", "D")
	var sent := H.send(sim, "q1", ["a1"])
	assert_true(bool(sent["ok"]), str(sent.get("error", "")))
	var party := sim.find_party(int(sent["party_id"]))
	H.end_days_until(sim, party.return_day)
	assert_true(sim.debrief(party.id)["ok"])
	party.loot.assign([_piece(sim)])
	party.loot_wear.assign(["sound"])
	party.loot_said.assign(["sound"])
	party.loot_picks.assign([0])
	party.loot_bought = false
	party.loot_declined = false
	return sim


## An enchanted piece from the data.
func _piece(sim: Simulation) -> String:
	for item_id: String in sim.data.items:
		if str(sim.data.item_def(item_id).get("needs", "")) == "items.enchant":
			return item_id
	return ""


func _party(sim: Simulation) -> Party:
	return sim.parties[sim.parties.size() - 1]


func _offered(sim: Simulation, choice_id: String) -> bool:
	var key := Simulation.debrief_key(_party(sim).id)
	for choice: Dictionary in sim.conversation_view(key).get("choices", []):
		if str(choice["id"]) == choice_id:
			return true
	return false


func test_on_the_clerk_keeps_a_piece_at_the_set_price_with_no_haggle() -> void:
	var sim := _back()
	var party := _party(sim)
	var price := Enchant.price(sim.data.item_def(party.loot[0]), "sound", sim.tuning)
	var budget := sim.money.desk_budget
	var stored := sim.armoury.size()
	sim.choose(Simulation.debrief_key(party.id), "about_loot")
	assert_false(_offered(sim, "talk_price"), "no haggle")
	assert_true(_offered(sim, "keep_armoury"))
	assert_true(_offered(sim, "let_sell"))
	H.ask(sim, party.id, ["keep_armoury"])
	assert_true(party.loot_bought)
	assert_eq(party.loot_opening, price, "the set price is the price")
	assert_eq(party.bargain.terms, 0, "nothing came off it")
	assert_eq(sim.money.desk_budget, budget - price)
	assert_eq(sim.armoury.size(), stored + 1)
	assert_eq(sim.armoury[sim.armoury.size() - 1]["item"], party.loot[0])


func test_on_the_clerk_can_let_them_sell_it_in_town() -> void:
	var sim := _back()
	var party := _party(sim)
	var budget := sim.money.desk_budget
	H.ask(sim, party.id, ["let_sell"])
	assert_true(party.loot_declined)
	assert_eq(sim.money.desk_budget, budget)
	assert_eq(sim.buy_loot(party.id)["error"], "You turned it down.")


func test_on_the_loot_rows_carry_each_pieces_card() -> void:
	var sim := _back()
	var party := _party(sim)
	var rows: Array[Dictionary] = [{"item": party.loot[0]}]
	Enchant.add_cards(rows, sim.data)
	assert_eq(str(rows[0]["card"]), Enchant.card(Enchant.of_item(sim.data.item_def(party.loot[0])), sim.data))
	var off: Array[Dictionary] = [{"item": party.loot[0]}]
	Enchant.add_cards(off, H.content_data({"resolution.puzzle": true}))
	assert_false(off[0].has("card"), "nothing with the switch off")


func test_off_the_haggle_is_as_it_was() -> void:
	var sim := _back({"items.enchant": false})
	var party := _party(sim)
	sim.choose(Simulation.debrief_key(party.id), "about_loot")
	assert_true(_offered(sim, "talk_price"))
	assert_false(_offered(sim, "keep_armoury"))
	assert_false(_offered(sim, "let_sell"))
