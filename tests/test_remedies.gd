extends GutTest
## Monster remedies (quest resolution Q6b, MED-8): a remedy a tradesperson
## makes from a monster part, offered only once the guild holds the part;
## used like any healing item, after the others; its side effect, drawn when
## it is used and given at arrival; the salve that grows a loss back; and the
## checks on data/remedies/.

const H := preload("res://tests/helpers.gd")
const MEDICINE_ON := {"resolution.layers": true, "roll.max_drops_tier": true, "resolution.pooling": true,
	"resolution.hazards": true, "resolution.return": true, "resolution.medicine": true, "sheet.field_min": -3}
const NONE := {"athletics": 0, "animal_handling": 0, "locks_and_devices": 0, "survival": 0, "medicine": 0,
	"perception": 0, "persuasion": 0, "stealth": 0, "lore": 0, "deception": 0}
## A job in town: the work and nothing on the road.
const HERE := {"visible_tags": ["heavy_combat"], "distance_days": 0}

var _data: GameData


func before_each() -> void:
	_data = H.content_data(MEDICINE_ON)


func _member(id: String) -> Adventurer:
	return Adventurer.from_def(GameData._complete_sheet(H.adventurer(id, "Fighter", "D", {"field_skills": NONE.duplicate()}),
		_data.classes), _data)


func _ctx(members: Array) -> Dictionary:
	var typed: Array[Adventurer] = []
	typed.assign(members)
	var quest := Quest.from_def(H.quest("q1", HERE), _data, 1)
	var talents := Talents.combine(typed, _data)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	return {"quest": quest, "members": typed, "kit": [] as Array[String], "talents": talents,
		"extras": Resolver.party_extras(typed, quest, talents, _data), "rival_pairs": 0, "day": 1, "seed": 3,
		"party_id": 1, "main_roll": 5, "rng": rng, "onboarding": null, "data": _data, "layer_rolls": {}}


func _state(ctx: Dictionary, fates: Dictionary, carried: Dictionary) -> Dictionary:
	var all := {}
	for adventurer: Adventurer in ctx["members"]:
		all[adventurer.id] = fates.get(adventurer.id, Outcome.FATE_NONE)
	return {"fates": all, "fatigue": {}, "carried": carried.duplicate(), "spent": {}, "held_back": {}, "dressed": {},
		"herbs": 0, "used": []}


func _treat(ctx: Dictionary, state: Dictionary) -> Array:
	var layer := {"layer": LayerFit.MAIN, "treated": [], "found": []}
	Medicine.treat(layer, ctx, state)
	return layer["treated"]


## Sets how often a remedy's side effect strikes, in this data.
static func _side_percent(data: GameData, item_id: String, percent: int) -> void:
	(data.item_def(item_id)["side_effect"] as Dictionary)["percent"] = percent


func _sim(settings: Dictionary = {}) -> Simulation:
	var all := MEDICINE_ON.duplicate()
	all["harm.stacked_death_percent"] = 0
	all.merge(settings, true)
	return H.quiet_sim(HERE, [H.adventurer("a1", "Fighter", "D", {"field_skills": NONE.duplicate()})], all)


func _apothecary(sim: Simulation) -> Market.Trader:
	return sim.find_trader("t_apothecary")


func _visit(sim: Simulation, trader: Market.Trader) -> Array:
	var draw := RandomNumberGenerator.new()
	draw.seed = 7
	DeskVisits.open_trader_visit(sim, trader, draw)
	return trader.stock.map(func(entry: Dictionary) -> String: return str(entry["item"]))


func _has_condition(adventurer: Adventurer, cond_id: String) -> bool:
	return adventurer.conditions.any(func(cond: Dictionary) -> bool: return str(cond["id"]) == cond_id)


# --- The remedies as items --------------------------------------------------------------


func test_each_remedy_is_a_healing_item_worth_its_cost() -> void:
	var salve := _data.item_def("troll_blood_salve")
	assert_eq(str(salve["kind"]), Medicine.KIND)
	assert_eq(str(salve["category"]), "healing", "on the healing shelf")
	assert_eq(int(salve["value"]), 90)
	assert_true(bool(salve["remedy"]))
	assert_eq(salve["grows_back"], ["lost_fingers"])
	assert_eq(Remedies.side_condition(salve), "troll_mark")
	var tonic := _data.item_def("wyvern_gall_tonic")
	assert_eq(str(tonic["heals"]), Medicine.HEAL_BADLY)
	assert_eq(Remedies.side_condition(tonic), "shaken")
	assert_eq(Remedies.validate(_data), [] as Array[String])
	assert_eq(Medicine.validate(_data), [] as Array[String], "a remedy passes the healing items' checks too")


# --- The parts, loot only with medicine on ---------------------------------------------


func test_the_monster_parts_are_loot_only_with_medicine_on() -> void:
	var quest := Quest.from_def(H.quest("q1", {"visible_tags": ["beasts", "flying"]}), _data, 1)
	var tier := {"loot": 3}
	var found := {}
	for medicine: bool in [true, false]:
		_data.tuning = _data.tuning.with_overrides({"resolution.medicine": medicine})
		var seen: Array[String] = []
		for i: int in range(60):
			seen.append_array(Loot.roll(quest, tier, 4, _data, "parts:%d" % i))
		found[medicine] = seen.has("troll_blood") or seen.has("wyvern_gall")
	assert_true(found[true], "a troll's blood or a wyvern's gall comes home")
	assert_false(found[false], "with it off the loot tables are as they were")


func test_an_item_that_needs_a_switch_is_checked() -> void:
	_data.items["troll_blood"]["needs"] = "resolution.nonsense"
	_data.items["healing_draught"]["value_without"] = {"resolution.medicine": 0}
	_data.items["silvered_blade"]["needs"] = "resolution.medicine"
	var problems := "\n".join(_data.validate())
	assert_true(problems.contains("Item troll_blood is loot only with resolution.nonsense"))
	assert_true(problems.contains("Item healing_draught's value_without needs"))
	assert_true(problems.contains("Item silvered_blade needs a switch, but only loot may"))


# --- Offered once the part is held (MED-8) ----------------------------------------------


func test_a_remedy_is_offered_only_once_the_guild_holds_its_part() -> void:
	var sim := _sim()
	var trader := _apothecary(sim)
	assert_false(_visit(sim, trader).has("troll_blood_salve"), "no troll blood in the cellar: nothing to make it from")
	var blood := H.stock(sim, "troll_blood")
	var goods := _visit(sim, trader)
	assert_eq(goods.count("troll_blood_salve"), 1, "one, made to order")
	assert_false(goods.has("wyvern_gall_tonic"), "the tonic is the mage's, and needs wyvern gall")
	assert_true(sim.day_log.any(func(line: String) -> bool: return line.contains("troll-blood salve")),
		"the day's log says what they offered")
	assert_false(sim.find_stored(blood).is_empty(), "offering it takes nothing from the cellar")


func test_a_part_lent_lost_or_sold_is_not_held() -> void:
	var sim := _sim()
	var blood := H.stock(sim, "troll_blood")
	sim.find_stored(blood)["lost"] = true
	assert_false(Remedies.holds(sim, "troll_blood"))
	assert_false(_visit(sim, _apothecary(sim)).has("troll_blood_salve"))


func test_no_remedy_is_offered_with_medicine_off() -> void:
	var sim := _sim({"resolution.medicine": false})
	H.stock(sim, "troll_blood")
	assert_false(_visit(sim, _apothecary(sim)).has("troll_blood_salve"))


func test_a_remedy_offered_can_be_bought_into_the_armoury() -> void:
	var sim := _sim()
	H.stock(sim, "troll_blood")
	var trader := _apothecary(sim)
	_visit(sim, trader)
	var uid := -1
	for entry: Dictionary in trader.stock:
		if str(entry["item"]) == "troll_blood_salve":
			uid = int(entry["uid"])
	sim.money.desk_budget = 500
	var bought := sim.trade("t_apothecary", [uid], [])
	assert_true(bool(bought["ok"]), str(bought.get("error", "")))
	assert_ne(H.stored_uid(sim, "troll_blood_salve"), -1)
	assert_ne(H.stored_uid(sim, "troll_blood"), -1, "the part stays the guild's")


# --- Used after the others --------------------------------------------------------------


func test_the_tonic_is_used_only_when_nothing_ordinary_would_help() -> void:
	_side_percent(_data, "wyvern_gall_tonic", 0)
	var ctx := _ctx([_member("a"), _member("b"), _member("c")])
	# Splints heal a hurt member, not a badly hurt one, without Medicine.
	var state := _state(ctx, {"b": Outcome.FATE_BADLY_HURT}, {"a": "wyvern_gall_tonic", "c": "splints_and_salve"})
	var treated := _treat(ctx, state)
	assert_eq(str(treated[0]["item"]), "wyvern_gall_tonic", "nothing else helps b")
	assert_eq(str(state["fates"]["b"]), Outcome.FATE_NONE, "healed outright")
	ctx = _ctx([_member("a"), _member("b"), _member("c")])
	state = _state(ctx, {"b": Outcome.FATE_BADLY_HURT}, {"a": "wyvern_gall_tonic", "c": "healing_draught"})
	treated = _treat(ctx, state)
	assert_eq(str(treated[0]["item"]), "healing_draught", "the draught does less, but is ordinary: it comes first")
	assert_eq(str(state["fates"]["b"]), Outcome.FATE_HURT)


func test_the_tonics_side_effect_is_drawn_when_it_is_used() -> void:
	for percent: int in [100, 0]:
		_side_percent(_data, "wyvern_gall_tonic", percent)
		var ctx := _ctx([_member("a"), _member("b")])
		var state := _state(ctx, {"b": Outcome.FATE_BADLY_HURT}, {"a": "wyvern_gall_tonic"})
		var entry: Dictionary = _treat(ctx, state)[0]
		assert_eq(str(entry.get("side", "")), "shaken" if percent == 100 else "", "at %d%%" % percent)


func test_the_tonics_side_effect_is_given_at_arrival() -> void:
	var tiers := {}
	for index: int in range(_data.tuning.tiers().size()):
		tiers["tiers.%d.harm" % index] = "all_badly_hurt"
		tiers["tiers.%d.returns" % index] = true
		tiers["tiers.%d.death_chance_percent" % index] = 0
	var sim := _sim(tiers)
	_side_percent(sim.data, "wyvern_gall_tonic", 100)
	var tonic := H.stock(sim, "wyvern_gall_tonic")
	H.post(sim, "q1", "D", 1)
	H.force_margins(sim, "q1", ["a1"], {"main": 5}, [tonic])
	var sent := H.send(sim, "q1", ["a1"], [tonic])
	assert_true(bool(sent["ok"]), str(sent.get("error", "")))
	var party := sim.find_party(int(sent["party_id"]))
	assert_eq(str(party.fates["a1"]), Outcome.FATE_NONE, "the tonic healed them on the spot")
	assert_eq(str(party.medicine["treated"][0]["side"]), "shaken")
	assert_false(_has_condition(sim.find_adventurer("a1"), "shaken"), "not yet: it comes home with them")
	H.end_days_until(sim, party.return_day)
	assert_true(_has_condition(sim.find_adventurer("a1"), "shaken"))
	assert_true(sim.find_stored(tonic).is_empty(), "used up")


# --- The salve that grows a loss back ---------------------------------------------------


func test_the_salve_is_never_chosen_on_the_road_and_waits_for_arrival() -> void:
	var ctx := _ctx([_member("a"), _member("b")])
	var state := _state(ctx, {"b": Outcome.FATE_HURT}, {"a": "troll_blood_salve"})
	assert_eq(_treat(ctx, state).size(), 0, "it heals no wound")
	var result := Medicine.result(ctx, state, [])
	assert_eq(result["on_arrival"], [{"item": "troll_blood_salve", "did": Medicine.REGROW, "by": "a",
		"side": "troll_mark"}], "its mark always comes (100%)")


func test_the_salve_grows_back_lost_fingers_and_leaves_a_mark() -> void:
	var sim := _sim()
	var adventurer := sim.find_adventurer("a1")
	var lost := adventurer.add_condition(sim.data.condition_def("lost_fingers"), "hand", 1, "an old fight")
	var party := Party.new()
	party.id = 99
	party.fates = {"a1": Outcome.FATE_NONE}
	party.medicine = {"treated": [], "used": [], "dressed": [], "herbs": 0,
		"on_arrival": [{"item": "troll_blood_salve", "did": Medicine.REGROW, "by": "a1", "side": "troll_mark"}]}
	var gained: Array[Dictionary] = []
	Medicine.after_trip(sim, party, adventurer, gained)
	assert_true(adventurer.find_condition(int(lost["uid"])).is_empty(), "an old loss grows back")
	assert_true(_has_condition(adventurer, "troll_mark"))
	assert_eq(str(gained[0]["place"]), "hand", "the mark where the salve took")
	assert_eq(party.medicine["used"], ["troll_blood_salve"])
	assert_eq(str(party.medicine["treated"][0]["condition"]), "lost_fingers")
	assert_eq(str(party.medicine["treated"][0]["layer"]), Medicine.AT_HOME)


func test_a_salve_with_nothing_to_grow_back_comes_home_unused() -> void:
	var sim := _sim()
	var salve := H.stock(sim, "troll_blood_salve")
	H.post(sim, "q1", "D", 1)
	H.force_margins(sim, "q1", ["a1"], {"main": 20}, [salve])
	var sent := H.send(sim, "q1", ["a1"], [salve])
	var party := sim.find_party(int(sent["party_id"]))
	H.end_days_until(sim, party.return_day)
	assert_eq(int(sim.find_stored(salve)["lent"]), 0, "back on the counter")
	assert_false(_has_condition(sim.find_adventurer("a1"), "troll_mark"), "no mark without the salve's work")


func test_a_salve_carried_on_a_job_grows_back_a_carriers_old_loss() -> void:
	var sim := _sim()
	sim.find_adventurer("a1").add_condition(sim.data.condition_def("lost_fingers"), "hand", 1, "an old fight")
	var salve := H.stock(sim, "troll_blood_salve")
	H.post(sim, "q1", "D", 1)
	H.force_margins(sim, "q1", ["a1"], {"main": 20}, [salve])
	var sent := H.send(sim, "q1", ["a1"], [salve])
	var party := sim.find_party(int(sent["party_id"]))
	H.end_days_until(sim, party.return_day)
	var adventurer := sim.find_adventurer("a1")
	assert_false(_has_condition(adventurer, "lost_fingers"))
	assert_true(_has_condition(adventurer, "troll_mark"))
	assert_true(sim.find_stored(salve).is_empty(), "used up, and gone from the armoury")


# --- The data ---------------------------------------------------------------------------


func test_a_broken_remedy_names_its_problems() -> void:
	var broken := {"id": "bad_remedy", "name": "Bad", "category": "nonsense", "part": "healing_draught",
		"maker": "nobody", "cost": 0, "effect": Medicine.REGROW, "with_medicine": Medicine.REGROW,
		"restores": ["deep_cut"], "side_effect": {"mark": "shaken", "percent": 150}, "colour": "red"}
	_data.remedies.append(broken)
	_data.items["bad_remedy"] = Remedies.item_of(broken)
	var twin := (_data.remedies[0] as Dictionary).duplicate(true)
	twin["id"] = "healing_draught"
	_data.remedies.append(twin)
	var problems := "\n".join(Remedies.validate(_data))
	for words: String in ["unknown field, colour", "not a loot item", "not a trader", "cost above 0",
			"unknown category", "deep_cut, which is not a loss", "not a lasting condition", "percent from 0 to 100",
			"Remedy healing_draught shares its id"]:
		assert_true(problems.contains(words), "names: %s" % words)
	var bare := {"id": "bare", "part": "troll_blood", "maker": "t_apothecary", "cost": 5, "category": "healing",
		"effect": Medicine.REGROW, "with_medicine": Medicine.REGROW}
	_data.remedies.assign([bare])
	_data.items["bare"] = Remedies.item_of(bare)
	assert_true("\n".join(Remedies.validate(_data)).contains("grows nothing back"))


func test_the_debrief_tells_of_the_salve_at_home() -> void:
	var party := Party.new()
	party.carried = {"a1": "troll_blood_salve"}
	party.medicine = {"treated": [{"layer": Medicine.AT_HOME, "by": "a1", "item": "troll_blood_salve", "on": "a1",
		"from": Outcome.FATE_NONE, "to": Outcome.FATE_NONE, "did": Medicine.REGROW, "shared": false,
		"condition": "lost_fingers", "side": "troll_mark"}]}
	var lines := Medicine.used_lines(party, _data, func(_id: String) -> String: return "Tamsin")
	assert_eq(lines, ["We rubbed the troll-blood salve into Tamsin's hand once we were home. The fingers are coming back. So is something else."] as Array[String])
