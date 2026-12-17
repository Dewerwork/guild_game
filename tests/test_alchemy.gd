extends GutTest
## The alchemy bench, stage K10 (docs/design/dispatch-puzzle-build-brief.md,
## 15; redesign 20): each process takes its materials and makes its form;
## grinding wants a dry one and distilling two of one aspect; a recipe is met
## by any stocks that answer it and never names a material; the opposite rule,
## with Soul its own; nothing fails, draws a roll or spends the day; the stocks
## are saved; a material no longer serves under the glass with the bench on;
## and the checks on the processes, the recipes and the materials.

const H := preload("res://tests/helpers.gd")
const ON := {"resolution.puzzle": true, "items.enchant": true, "items.reading": true, "items.alchemy": true}


func _sim(overrides: Dictionary = {}, extras: Dictionary = {}) -> Simulation:
	var all := ON.duplicate()
	all.merge(overrides, true)
	return H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D")], all, extras)


func _work(sim: Simulation, process_id: String, item_ids: Array) -> Dictionary:
	var uids: Array = []
	for item_id: Variant in item_ids:
		uids.append(H.stock(sim, str(item_id)))
	return sim.use_bench("process", [process_id, uids])


func _ok(result: Dictionary) -> void:
	assert_true(bool(result.get("ok", false)), str(result.get("error", "")))


func _stored(sim: Simulation, item_id: String) -> int:
	return sim.armoury.filter(func(entry: Dictionary) -> bool: return str(entry["item"]) == item_id).size()


func test_nothing_with_the_bench_off() -> void:
	var sim := _sim({"items.alchemy": false})
	var result := _work(sim, "grind", ["boar_tusks"])
	assert_false(bool(result["ok"]))
	assert_eq(_stored(sim, "boar_tusks"), 1, "the tusks stay in the stores")
	assert_true(sim.alchemy_stocks.is_empty())
	assert_false(Alchemy.on(H.brief_tuning(ON.merged({"items.reading": false}, true))), "the bench needs the glass")


func test_each_process_makes_its_form_of_the_materials_aspect() -> void:
	var sim := _sim()
	for case: Array in [["grind", ["boar_tusks"], "powder", "earth"], ["steep", ["troll_blood"], "tincture", "body"],
			["distil", ["venom_sac", "bear_hide"], "essence", "body"], ["burn", ["ectoplasm"], "ash", "soul"]]:
		var result := _work(sim, str(case[0]), case[1])
		_ok(result)
		assert_eq(str(result["form"]), str(case[2]), str(case[0]))
		assert_eq(str(result["aspect"]), str(case[3]), str(case[0]))
		assert_eq(Alchemy.stock(sim, str(case[2]), str(case[3])), 1, "one measure of %s" % case[2])
		for item_id: Variant in case[1]:
			assert_eq(_stored(sim, str(item_id)), 0, "%s is used up" % item_id)


func test_grinding_wants_a_dry_material() -> void:
	var sim := _sim()
	var result := _work(sim, "grind", ["troll_blood"])
	assert_false(bool(result["ok"]))
	assert_string_contains(str(result["error"]), "not dry enough for the mortar")
	assert_eq(_stored(sim, "troll_blood"), 1)
	_ok(_work(sim, "steep", ["troll_blood"]))
	_ok(_work(sim, "burn", ["wyvern_gall"]))


func test_distilling_wants_two_materials_of_one_aspect() -> void:
	var sim := _sim()
	var one := _work(sim, "distil", ["crystal_shards"])
	assert_false(bool(one["ok"]))
	assert_string_contains(str(one["error"]), "takes two materials")
	var mixed := _work(sim, "distil", ["venom_sac", "crystal_shards"])
	assert_false(bool(mixed["ok"]))
	assert_string_contains(str(mixed["error"]), "one aspect")
	var uid := H.stock(sim, "clockwork_parts")
	assert_false(bool(sim.use_bench("process", ["distil", [uid, uid]])["ok"]), "one material cannot go in twice")
	assert_eq(_stored(sim, "crystal_shards"), 2, "nothing refused is used up")
	assert_true(sim.alchemy_stocks.is_empty())


func test_only_a_material_in_the_stores_goes_on_the_bench() -> void:
	var sim := _sim()
	assert_false(bool(_work(sim, "burn", ["ashford_falchion"])["ok"]), "a found piece is no material")
	assert_false(bool(_work(sim, "burn", ["ember_salts"])["ok"]), "nor is a reagent")
	assert_false(bool(sim.use_bench("process", ["burn", [99999]])["ok"]), "nor is what is not in store")
	assert_false(bool(sim.use_bench("process", ["boil", [H.stock(sim, "ectoplasm")]])["ok"]), "no such process")
	assert_false(bool(sim.use_bench("stir", [])["ok"]), "no such step")


func test_a_recipe_is_met_by_any_stocks_that_answer_it() -> void:
	var sim := _sim()
	var ink := _stored(sim, "sage_ink")
	# Sage ink wants an essence of Mind: two different Mind materials do.
	_ok(_work(sim, "distil", ["clockwork_parts", "crystal_shards"]))
	var made := sim.use_bench("make", ["sage_ink"])
	_ok(made)
	assert_eq(str(made["item"]), "sage_ink")
	assert_eq(str(sim.find_stored(int(made["uid"]))["item"]), "sage_ink", "the ink is in the stores")
	assert_true(sim.alchemy_stocks.is_empty(), "the essence is used")
	_ok(_work(sim, "distil", ["deepwood_mushrooms", "crystal_shards"]))
	_ok(sim.use_bench("make", ["sage_ink"]))
	assert_eq(_stored(sim, "sage_ink"), ink + 2)
	var none := sim.use_bench("make", ["sage_ink"])
	assert_false(bool(none["ok"]), "no stocks, no ink")
	for record: Dictionary in Alchemy.recipes(sim.data):
		assert_false(record.has("material"), "%s names no material" % record["id"])
		for need: Dictionary in record["needs"]:
			assert_eq(need.keys().filter(func(key: String) -> bool: return key not in ["form", "aspect"]), [],
				"%s needs only forms and aspects" % record["id"])


func test_a_need_for_any_aspect_takes_the_one_with_most() -> void:
	var recipes := {"recipes": [{"id": "any_ash", "makes": "field_dressings", "aspect": "body", "needs": [{"form": "ash"}]}]}
	var sim := _sim({}, {"recipes": recipes})
	assert_false(bool(sim.use_bench("make", ["any_ash"])["ok"]))
	_ok(_work(sim, "burn", ["boar_tusks"]))
	_ok(_work(sim, "burn", ["wing_membrane"]))
	_ok(_work(sim, "burn", ["harpy_talons"]))
	var made := sim.use_bench("make", ["any_ash"])
	_ok(made)
	assert_eq(made["used"], [["ash", "wind"]], "the wind ash, of which there is most")
	assert_eq(Alchemy.stock(sim, "ash", "earth"), 1)


func test_the_opposite_rule_and_soul_its_own() -> void:
	var data := H.content_data(ON)
	assert_eq(Alchemy.need_aspect(data, {"aspect": "fire"}, {"aspect": "opposite"}), "water")
	assert_eq(Alchemy.need_aspect(data, {"aspect": "mind"}, {"aspect": "opposite"}), "body")
	assert_eq(Alchemy.need_aspect(data, {"aspect": "soul"}, {"aspect": "opposite"}), "soul")
	var sim := _sim()
	_ok(_work(sim, "distil", ["ectoplasm", "ectoplasm"]))
	assert_false(bool(sim.use_bench("make", ["grave_wax"])["ok"]), "the essence alone is not enough")
	_ok(_work(sim, "burn", ["ectoplasm"]))
	var made := sim.use_bench("make", ["grave_wax"])
	_ok(made)
	assert_eq(made["used"], [["essence", "soul"], ["ash", "soul"]])
	assert_eq(str(sim.data.item_def("grave_wax")["kind"]), Reading.KIND, "grave wax is an item now the bench makes it")


func test_the_reagents_follow_their_rarity() -> void:
	var data := H.content_data(ON)
	var forms := {"common": [["powder", "same"]], "uncommon": [["essence", "same"]],
		"rare": [["essence", "same"], ["ash", "opposite"]]}
	for reagent: Dictionary in Reading.reagents(data):
		var found: Array = []
		for record: Dictionary in Alchemy.recipes(data):
			if str(record["makes"]) == str(reagent["id"]):
				found.append(record)
		assert_eq(found.size(), 1, "one recipe makes %s" % reagent["id"])
		var needs: Array = []
		for need: Dictionary in found[0]["needs"]:
			needs.append([str(need["form"]), "same" if str(need["aspect"]) == str(reagent["aspect"]) else str(need["aspect"])])
		assert_eq(needs, forms[str(reagent["rarity"])], str(reagent["id"]))


## Redesign 20.3's healing and consumable items, made from any stocks that
## answer them: troll blood is Body (K-65), crayfish shell the dry Water
## material (K-66), herbs picked by the road an Earth one (K-68), and the
## antivenom's second powder of any aspect (K-58).
func test_the_healing_recipes_make_their_items() -> void:
	var sim := _sim()
	for case: Array in [
			["field_dressings", [["steep", ["troll_blood"]]]],
			["healing_draught", [["distil", ["wolf_pelts", "bear_hide"]], ["steep", ["crayfish_shell"]]]],
			["restorative_tea", [["steep", ["griffin_feathers"]]]],
			["antivenom", [["grind", ["crayfish_shell"]], ["grind", ["boar_tusks"]]]],
			["purging_salts", [["grind", ["crayfish_shell"]], ["burn", ["gathered_herbs"]]]],
			["holy_water", [["steep", ["ectoplasm"]]]],
			["fire_oil", [["distil", ["wyvern_gall", "bandit_steel"]]]]]:
		var before := _stored(sim, str(case[0]))
		assert_false(bool(sim.use_bench("make", [case[0]])["ok"]), "no stocks, no %s" % case[0])
		for step: Array in case[1]:
			_ok(_work(sim, str(step[0]), step[1]))
		_ok(sim.use_bench("make", [case[0]]))
		assert_eq(_stored(sim, str(case[0])), before + 1, "%s goes to the stores" % case[0])
		assert_true(sim.alchemy_stocks.is_empty(), "%s uses what was made for it" % case[0])


## K-67: everything the bench makes is worth the least its materials cost,
## and a quarter on top; the checks say so when a product is not, and when a
## recipe needs a measure no material makes.
func test_every_product_is_worth_what_goes_into_it_and_a_quarter() -> void:
	var data := H.content_data(ON)
	var expected := {"field_dressings": [20, 25], "healing_draught": [55, 69], "antivenom": [30, 38],
		"purging_salts": [15, 19], "grave_wax": [105, 131], "spring_water": [15, 19]}
	for record: Dictionary in Alchemy.recipes(data):
		var item := data.item_def(str(record["makes"]))
		assert_eq(int(item["value"]), Alchemy.worth(data, record), "%s is worth what goes into it" % record["id"])
		if expected.has(record["id"]):
			assert_eq([Alchemy.cost(data, record), Alchemy.worth(data, record)], expected[record["id"]], str(record["id"]))
	data.items["field_dressings"]["value"] = 2
	data.items.erase("crayfish_shell")
	var problems := "\n".join(PackedStringArray(Alchemy.validate(data)))
	for said: String in ["field_dressings, worth 2; its materials cost 20 at the least, so it is worth 25",
			"The recipe spring_water needs a measure no material makes"]:
		assert_string_contains(problems, said)


## With the bench off, nothing is worth more than it was (value_without, as
## the healing draught is for medicine), and no crayfish shell is found.
func test_with_the_bench_off_everything_keeps_its_old_worth() -> void:
	var on := H.content_data(ON.merged({"resolution.medicine": true}, true))
	var off := H.content_data(ON.merged({"resolution.medicine": true, "items.alchemy": false}, true))
	for record: Dictionary in Alchemy.recipes(on):
		var item := on.item_def(str(record["makes"]))
		assert_eq(int(Market.value_of(item, on.tuning)), int(item["value"]), "%s at the bench's worth" % record["makes"])
	for case: Array in [["field_dressings", 2], ["healing_draught", 40], ["restorative_tea", 1], ["antivenom", 25],
			["purging_salts", 15], ["holy_water", 30], ["fire_oil", 30], ["ember_salts", 2], ["sage_ink", 10]]:
		assert_eq(int(Market.value_of(off.item_def(str(case[0])), off.tuning)), int(case[1]), "%s as before" % case[0])
	assert_true(Loot.found_now(on.item_def("crayfish_shell"), on.tuning))
	assert_false(Loot.found_now(off.item_def("crayfish_shell"), off.tuning), "found only with the bench on")


func test_nothing_fails_draws_a_roll_or_spends_the_day() -> void:
	var sim := _sim({"calendar.segments": true})
	var state := sim.rng.state
	var slots := sim.calendar.slots_left
	var down := _stored(sim, "hawk_down")
	for i: int in range(5):
		_ok(_work(sim, "grind", ["wing_membrane"]))
		_ok(sim.use_bench("make", ["hawk_down"]))
	assert_eq(_stored(sim, "hawk_down"), down + 5, "every one made")
	assert_eq(sim.rng.state, state, "no roll")
	assert_eq(sim.calendar.slots_left, slots, "no segment")


func test_the_stocks_are_saved() -> void:
	var sim := _sim()
	assert_true(Alchemy.saved(sim).is_empty(), "nothing saved before there are stocks")
	_ok(_work(sim, "grind", ["boar_tusks"]))
	_ok(_work(sim, "distil", ["venom_sac", "wolf_pelts"]))
	_ok(_work(sim, "burn", ["ectoplasm"]))
	var loaded := Simulation.from_save(sim.data, bytes_to_var(var_to_bytes(sim.snapshot())))
	assert_eq_deep(loaded.alchemy_stocks, {"powder": {"earth": 1}, "essence": {"body": 1}, "ash": {"soul": 1}})
	assert_eq_deep(loaded.alchemy_stocks, sim.alchemy_stocks)


func test_the_bench_replays() -> void:
	var sim := _sim()
	var stocked := ["venom_sac", "bear_hide", "wing_membrane"]
	var uids: Array = []
	for item_id: String in stocked:
		uids.append(H.stock(sim, item_id))
	_ok(sim.use_bench("process", ["distil", [uids[0], uids[1]]]))
	_ok(sim.use_bench("process", ["grind", [uids[2]]]))
	_ok(sim.use_bench("make", ["bone_meal"]))
	var replay := _sim()
	for item_id: String in stocked:
		H.stock(replay, item_id)
	for action: Dictionary in sim.action_log:
		replay.apply_action(action)
	assert_eq(JSON.stringify(replay.snapshot()), JSON.stringify(sim.snapshot()))


func test_a_material_serves_under_the_glass_only_with_the_bench_off() -> void:
	var off := _sim({"items.alchemy": false})
	var on := _sim()
	for sim: Simulation in [off, on]:
		H.stock(sim, "venom_sac")
	assert_true(Reading.measures(off, "body").any(func(entry: Dictionary) -> bool: return entry["item"] == "venom_sac"))
	assert_false(Reading.measures(on, "body").any(func(entry: Dictionary) -> bool: return entry["item"] == "venom_sac"),
		"with the bench on, the sac goes on the bench")
	var before := Reading.measures(on, "body").size()
	_ok(_work(on, "distil", ["venom_sac", "venom_sac"]))
	_ok(on.use_bench("make", ["bone_meal"]))
	assert_eq(Reading.measures(on, "body").size(), before + 1, "the bone meal made serves")


func test_the_bench_checks_clean() -> void:
	assert_eq(Alchemy.validate(H.content_data(ON)), [] as Array[String])
	assert_eq(Alchemy.validate(GameData.load_default()), [] as Array[String])


func test_every_material_has_an_aspect_and_says_whether_it_is_dry() -> void:
	var data := GameData.load_default()
	var count := 0
	for item_id: String in data.items:
		var item := data.item_def(item_id)
		if Alchemy.is_material(item):
			count += 1
			assert_true(data.aspects.has(str(item["aspect"])), item_id)
			assert_true(item.get("dry") is bool, item_id)
	assert_eq(count, 19, "the hides, parts, salvage and herbs a party brings home, and the herbs picked by the road")


func test_a_broken_bench_names_its_problems() -> void:
	var data := H.content_data(ON)
	var processes: Dictionary = data.processes.duplicate(true)
	processes["processes"][1]["form"] = "powder"
	processes["processes"][2]["takes"] = 0
	processes["processes"][3].erase("dry")
	data.processes = processes
	var recipes: Dictionary = data.recipes.duplicate(true)
	recipes["recipes"][0]["needs"] = [{"form": "jelly", "aspect": "fire"}]
	recipes["recipes"][1]["needs"] = [{"form": "powder", "aspect": "aether"}]
	recipes["recipes"][2]["makes"] = "nothing_at_all"
	recipes["recipes"][3]["aspect"] = "fire"
	recipes["recipes"].remove_at(6)
	data.recipes = recipes
	data.items["bear_hide"].erase("dry")
	data.items["venom_sac"]["aspect"] = "mind"
	data.items["old_lockwork"].erase("aspect")
	var problems := "\n".join(PackedStringArray(Alchemy.validate(data)))
	for expected: String in ["makes powder, which another process makes", "takes no material", "does not say dry",
			"needs a form no process makes", "aether, which is no aspect", "nothing_at_all, which is no item",
			"makes the reagent for earth at fire", "makes no grave_wax", "bear_hide does not say whether it is dry",
			"venom_sac is mind but serves for body", "old_lockwork has no aspect",
			"venom_sac is body in the book and mind as a material"]:
		assert_string_contains(problems, expected)


## The kit's view (Simulation.bench_view): the materials in store by kind,
## each with its uids, the stocks, the processes and each recipe with
## whether the stocks answer it; nothing with the bench off, and nothing of
## it in view(), which the golden masters trace.
func test_the_bench_view_shows_the_materials_the_stocks_and_what_can_be_made() -> void:
	assert_eq_deep(_sim({"items.alchemy": false}).bench_view(), {})
	var sim := _sim()
	var first := H.stock(sim, "boar_tusks")
	var second := H.stock(sim, "boar_tusks")
	H.stock(sim, "troll_blood")
	var bench := sim.bench_view()
	assert_false(sim.view().has("bench"), "not part of view()")
	var tusks: Dictionary = (bench["materials"] as Array).filter(func(row: Dictionary) -> bool:
		return str(row["item"]) == "boar_tusks")[0]
	assert_eq_deep(tusks["uids"], [first, second])
	assert_eq([str(tusks["aspect"]), bool(tusks["dry"])], ["earth", true])
	assert_eq((bench["processes"] as Array).map(func(row: Dictionary) -> String: return str(row["id"])),
		["grind", "steep", "distil", "burn"])
	assert_eq((bench["aspects"] as Array).size(), sim.data.aspects.size())
	var clay: Dictionary = (bench["recipes"] as Array).filter(func(row: Dictionary) -> bool:
		return str(row["makes"]) == "red_clay")[0]
	assert_false(bool(clay["ready"]), "no powder yet")
	_ok(sim.use_bench("process", ["grind", [first]]))
	bench = sim.bench_view()
	assert_eq_deep(bench["stocks"], {"powder": {"earth": 1}})
	clay = (bench["recipes"] as Array).filter(func(row: Dictionary) -> bool: return str(row["makes"]) == "red_clay")[0]
	assert_true(bool(clay["ready"]), "a powder of Earth answers it")
	assert_eq_deep(clay["needs"], [{"form": "powder", "aspect": "earth"}])
	var wax: Dictionary = (bench["recipes"] as Array).filter(func(row: Dictionary) -> bool:
		return str(row["makes"]) == "grave_wax")[0]
	assert_eq(str(wax["needs"][1]["aspect"]), "soul", "the opposite worked out: Soul is its own")
	assert_true(bool(sim.kits_view()["alchemy"]), "the lever's Alchemy stop is free")
	assert_false(bool(_sim({"items.alchemy": false}).kits_view()["alchemy"]))
