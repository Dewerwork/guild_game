extends GutTest
## The reagents, stage K3 (docs/design/dispatch-puzzle-build-brief.md, 8;
## redesign 8.2 and 16; K-11): seven, one an aspect, each opposed to two; a
## reagent with a price is an item the hedge mage or the enchanter brings
## with reading on, and nobody with it off; a rare one comes only from
## parts, the materials that name it; and the checks on data/reagents.json.

const H := preload("res://tests/helpers.gd")
const ItemArt := preload("res://ui/art/item_art.gd")
const ON := {"resolution.puzzle": true, "items.enchant": true, "items.reading": true}

var _data: GameData


func before_all() -> void:
	_data = H.content_data(ON)


func _sim(overrides: Dictionary = {}) -> Simulation:
	var all := ON.duplicate()
	all.merge(overrides, true)
	return H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D")], all)


func _visit(sim: Simulation, trader_id: String) -> Array:
	var trader := sim.find_trader(trader_id)
	var draw := RandomNumberGenerator.new()
	draw.seed = 7
	DeskVisits.open_trader_visit(sim, trader, draw)
	return trader.stock.map(func(entry: Dictionary) -> String: return str(entry["item"]))


func test_seven_reagents_one_for_each_aspect() -> void:
	var aspects: Array = []
	for record: Dictionary in Reading.reagents(_data):
		aspects.append(str(record["aspect"]))
	aspects.sort()
	var expected: Array = _data.aspects.keys()
	expected.sort()
	assert_eq(aspects, expected)


## K-11's rarities, at the bench's worth (K-67, which replaces K-11's 2 and 10
## copper): what the materials for the reagent's recipe cost, and a quarter.
func test_prices_are_the_benchs_worth_and_a_rare_one_is_sold_by_nobody() -> void:
	for record: Dictionary in Reading.reagents(_data):
		var recipe := {}
		for each: Variant in Alchemy.recipes(_data):
			if str((each as Dictionary)["makes"]) == str(record["id"]):
				recipe = each
		var worth := Alchemy.worth(_data, recipe)
		assert_gt(worth, 0, str(record["id"]))
		match str(record["rarity"]):
			"common", "uncommon":
				assert_eq(int(record["price"]), worth, str(record["id"]))
			"rare":
				assert_eq(int(record["value"]), worth, "%s is worth what goes into it" % record["id"])
				assert_eq(int(record["price"]), 0, "%s comes only from parts" % record["id"])
				assert_eq(str(record["sold_by"]), "", "%s is sold by nobody" % record["id"])


## A rare one, with no price, is an item too once the alchemy bench makes it
## (K10): grave wax.
func test_a_reagent_with_a_price_or_a_recipe_is_an_item_with_a_picture() -> void:
	for record: Dictionary in Reading.reagents(_data):
		var item := _data.item_def(str(record["id"]))
		if int(record["price"]) <= 0 and not Alchemy.makes(_data, str(record["id"])):
			assert_true(item.is_empty(), "%s is no item" % record["id"])
			continue
		assert_eq(str(item["kind"]), Reading.KIND)
		assert_eq(int(item["value"]), int(record["price"]) if int(record["price"]) > 0 else int(record["value"]))
		assert_eq(str(item["reagent"]), str(record["aspect"]))
		assert_true(ItemArt.has_picture(str(record["id"])), "%s has a picture" % record["id"])


func test_every_aspect_can_be_had_somewhere() -> void:
	for aspect: String in _data.aspects:
		var had := false
		for item_id: String in _data.items:
			if str(_data.item_def(item_id).get("reagent", "")) == aspect:
				had = true
		assert_true(had, "something serves for %s" % aspect)


func test_the_hedge_mage_and_the_enchanter_bring_reagents_with_reading_on() -> void:
	var sim := _sim()
	var stock := Reading.reagents(sim.data).size()
	for record: Dictionary in Reading.reagents(sim.data):
		if str(record["sold_by"]).is_empty():
			continue
		var wares := _visit(sim, str(record["sold_by"]))
		assert_eq(wares.count(str(record["id"])), int(sim.data.reagents_doc["stock"]), str(record["id"]))
	assert_gt(stock, 0)


func test_nobody_brings_reagents_with_reading_off() -> void:
	var sim := _sim({"items.reading": false})
	for record: Dictionary in Reading.reagents(sim.data):
		if not str(record["sold_by"]).is_empty():
			assert_false(_visit(sim, str(record["sold_by"])).has(str(record["id"])), str(record["id"]))


func test_a_reagent_bought_goes_into_the_stores_as_a_measure() -> void:
	var sim := _sim()
	_visit(sim, "t_mage")
	var trader := sim.find_trader("t_mage")
	var uid := -1
	for entry: Dictionary in trader.stock:
		if sim.data.item_def(str(entry["item"])).get("reagent", "") == "fire":
			uid = int(entry["uid"])
	var before := Reading.measures(sim, "fire").size()
	sim.money.desk_budget = 500
	var bought := sim.trade("t_mage", [uid], [])
	assert_true(bool(bought["ok"]), str(bought.get("error", "")))
	assert_eq(Reading.measures(sim, "fire").size(), before + 1)


func test_the_reagents_check_clean() -> void:
	assert_eq(Reading.validate(_data), [] as Array[String])


func test_a_broken_reagents_file_names_its_problems() -> void:
	var data := H.content_data(ON)
	var doc: Dictionary = data.reagents_doc.duplicate(true)
	var reagents: Array = doc["reagents"]
	reagents[0]["opposed"] = [reagents[0]["aspect"], "water"]
	reagents[1]["rarity"] = "legendary"
	reagents[2]["sold_by"] = "t_nobody"
	reagents.remove_at(6)
	doc["starting"]["soul"] = 2
	doc["road"]["tag"] = "nonsense"
	data.reagents_doc = doc
	var problems := "\n".join(PackedStringArray(Reading.validate(data)))
	assert_string_contains(problems, "opposed to, not its own")
	assert_string_contains(problems, "legendary")
	assert_string_contains(problems, "t_nobody")
	assert_string_contains(problems, "no reagent for soul")
	assert_string_contains(problems, "starts the stores with soul")
	assert_string_contains(problems, "road tag nonsense")


func test_a_part_serving_for_no_aspect_is_named() -> void:
	var data := H.content_data(ON)
	data.items["rare_herbs"]["reagent"] = "aether"
	assert_string_contains("\n".join(PackedStringArray(Reading.validate(data))), "aether")
