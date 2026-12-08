extends GutTest
## What carried things do in each layer (quest resolution 5.8, B46, B48): the
## bonus of every item that helps, with no cap; a consumable spent where it
## first helps; armour and shields soaking for whoever wears them, once a trip.

const H := preload("res://tests/helpers.gd")
const LAYERS := {"resolution.layers": true, "roll.max_drops_tier": true}

var _data: GameData


func before_each() -> void:
	_data = H.content_data(LAYERS)


func _member(id: String, inventory: Array = []) -> Adventurer:
	var def := GameData._complete_sheet(H.adventurer(id, "Fighter", "D", {"inventory": inventory}), _data.classes)
	return Adventurer.from_def(def, _data)


# --- Who carries what (B46) ------------------------------------------------------------


func test_the_desk_pairing_wins_and_otherwise_the_kit_goes_round_in_order() -> void:
	var ids: Array[String] = ["a1", "a2", "a3"]
	assert_eq(Gear.pairing(ids, ["silvered_blade"], {"a3": "silvered_blade"}), {"a3": "silvered_blade"})
	assert_eq(Gear.pairing(ids, ["silvered_blade", "holy_water"], {}), {"a1": "silvered_blade", "a2": "holy_water"})
	assert_eq(Gear.pairing(["a1"] as Array[String], ["silvered_blade", "holy_water"], {}), {"a1": "silvered_blade"},
		"one each, no more")


func test_the_pairing_is_kept_lined_up_with_the_members() -> void:
	var ids: Array[String] = ["a1", "a2", "a3"]
	var kit_pairing := Journeys.pairing(ids, [0, 7])
	assert_eq(kit_pairing, {"a2": 7})
	assert_eq(Journeys.lined_up(ids, kit_pairing), [0, 7] as Array[int], "trailing nothing is trimmed")
	assert_eq(Journeys.kit_uids([0, 7, 0, 9]), [7, 9] as Array[int])


# --- Bonuses -------------------------------------------------------------------------------


func test_every_item_that_helps_adds_its_bonus_with_no_cap() -> void:
	var carried := {"a1": "silvered_blade", "a2": "silvered_blade", "a3": "holy_water", "a4": "pathfinder_compass"}
	var result := Gear.layer_bonus(carried, {}, ["undead"], [], {}, _data)
	assert_eq(int(result["bonus"]), 8 + 8 + 6, "two blades and the holy water; the compass meets nothing here")
	assert_eq((result["used"] as Array).size(), 3)


func test_a_hidden_hazard_is_met_too() -> void:
	var result := Gear.layer_bonus({"a1": "silvered_blade"}, {}, ["beasts"], ["undead"], {}, _data)
	assert_eq(int(result["bonus"]), 8)
	assert_eq(str(result["used"][0]["tag"]), "undead")


func test_gear_works_in_every_layer_and_a_consumable_in_the_first_it_helps() -> void:
	var carried := {"a1": "silvered_blade", "a2": "holy_water"}
	var spent := {}
	var out := Gear.layer_bonus(carried, {}, ["wilderness"], [], spent, _data)
	assert_eq(int(out["bonus"]), 0, "nothing here for either")
	assert_eq(spent, {}, "and nothing spent where it did not help")
	var work := Gear.layer_bonus(carried, {}, ["undead"], [], spent, _data)
	assert_eq(int(work["bonus"]), 14)
	assert_true(bool(work["used"][1]["spent"]))
	var home := Gear.layer_bonus(carried, {}, ["undead"], [], spent, _data)
	assert_eq(int(home["bonus"]), 8, "the water is gone; the blade is not")


func test_a_dead_carriers_item_is_lost_and_a_badly_hurt_ones_is_picked_up() -> void:
	var carried := {"a1": "silvered_blade", "a2": "silvered_blade"}
	assert_eq(int(Gear.layer_bonus(carried, {"a1": "dead"}, ["undead"], [], {}, _data)["bonus"]), 8)
	assert_eq(int(Gear.layer_bonus(carried, {"a1": "badly_hurt"}, ["undead"], [], {}, _data)["bonus"]), 16, "B48")


# --- Soak ----------------------------------------------------------------------------------


func test_each_member_soaks_with_their_own_armour_and_shield() -> void:
	var plain := _member("a1")
	var coat := _member("a2", [{"item": "Leather coat", "type": "Armour, basic", "soak": 1, "soak_only": "badly_hurt"}])
	var mail := _member("a3", [{"item": "Mail", "type": "Armour, good", "soak": 1},
		{"item": "Round shield", "type": "Shield", "soak": 1}])
	var soak := Gear.wearer_soak([plain, coat, mail] as Array[Adventurer], {}, _data)
	assert_eq(soak["a1"], {"any": 0, "badly_hurt": 0})
	assert_eq(soak["a2"], {"any": 0, "badly_hurt": 1}, "basic armour only turns badly hurt into hurt")
	assert_eq(soak["a3"], {"any": 2, "badly_hurt": 0})


func test_a_lent_shield_soaks_for_whoever_carries_it_up_to_the_cap() -> void:
	var a1 := _member("a1")
	var a2 := _member("a2", [{"item": "Mail", "soak": 1}, {"item": "Round shield", "soak": 1},
		{"item": "Coat", "soak": 1, "soak_only": "badly_hurt"}])
	var soak := Gear.wearer_soak([a1, a2] as Array[Adventurer], {"a1": "guild_shield", "a2": "heavy_shield"}, _data)
	assert_eq(soak["a1"], {"any": 1, "badly_hurt": 0}, "the guild shield guards its carrier")
	var cap := _data.tuning.get_int("armour.max_soak_per_member")
	assert_eq(int(soak["a2"]["any"]) + int(soak["a2"]["badly_hurt"]), cap, "never more than armour.max_soak_per_member")
	assert_eq(Loot.soak(["guild_shield", "heavy_shield", "surgeons_kit"], _data), 1,
		"a shield is no help to the rest of the party: only the surgeon's kit counts there")


func test_soak_takes_steps_off_and_is_gone_for_the_trip() -> void:
	var soak := {"a1": {"any": 1, "badly_hurt": 1}, "a2": {"any": 0, "badly_hurt": 1}, "a3": {"any": 2, "badly_hurt": 0}}
	var fates := {"a1": "badly_hurt", "a2": "hurt", "a3": "dead"}
	var steps := Gear.soak_harm(fates, soak)
	assert_eq(fates, {"a1": "none", "a2": "hurt", "a3": "dead"},
		"badly hurt to hurt with the armour, hurt to none with the shield; basic armour does nothing for the merely hurt, and nothing undoes a death")
	assert_eq(steps.size(), 2)
	assert_eq(soak["a1"], {"any": 0, "badly_hurt": 0})
	var later := {"a1": "hurt", "a2": "badly_hurt", "a3": "dead"}
	Gear.soak_harm(later, soak)
	assert_eq(later, {"a1": "hurt", "a2": "hurt", "a3": "dead"}, "a1's soak is spent; a2's coat still had its point")


func test_with_layers_off_the_armoury_bonus_keeps_its_cap() -> void:
	var off := H.content_data()
	var kit := ["silvered_blade", "silvered_blade", "holy_water"]
	assert_eq(Loot.kit_bonus(kit, ["undead"], off), off.tuning.get_int("fit.max_armoury_bonus"), "22 held at the cap")
	assert_eq(int(Gear.layer_bonus({"a1": kit[0], "a2": kit[1], "a3": kit[2]}, {}, ["undead"], [], {}, _data)["bonus"]), 22,
		"with layers on there is none")


func test_with_layers_off_a_shield_soaks_nothing_as_before() -> void:
	var off := H.content_data()
	assert_eq(Loot.soak(["guild_shield"], off), 0)
	assert_eq(Loot.soak(["healing_draught", "surgeons_kit"], off), 2)


func test_with_medicine_on_only_armour_and_shields_soak() -> void:
	# Q6 (B16): healing leaves soak. The surgeon's kit adds to the party's
	# Medicine instead, and soaks for nobody; a shield still guards its carrier.
	var soaked: Array[int] = []
	for medicine: bool in [false, true]:
		var data := H.content_data({"resolution.layers": true, "roll.max_drops_tier": true, "resolution.pooling": true,
			"resolution.medicine": medicine, "sheet.field_min": -3, "harm.stacked_death_percent": 0})
		var overrides := {}
		for index: int in range(data.tuning.tiers().size()):
			overrides["tiers.%d.harm" % index] = "all_badly_hurt"
			overrides["tiers.%d.returns" % index] = true
			overrides["tiers.%d.death_chance_percent" % index] = 0
		data.tuning = data.tuning.with_overrides(overrides)
		var members: Array[Adventurer] = []
		for member_id: String in ["a1", "a2"]:
			members.append(Adventurer.from_def(GameData._complete_sheet(H.adventurer(member_id, "Fighter", "D"),
				data.classes), data))
		var quest := Quest.from_def(H.quest("q1", {"visible_tags": ["heavy_combat"], "distance_days": 0}), data, 1)
		var talents := Talents.combine(members, data)
		var rng := RandomNumberGenerator.new()
		rng.seed = 1
		var kit: Array[String] = ["surgeons_kit", "guild_shield"]
		var result := Resolver.resolve({"quest": quest, "members": members, "kit": kit, "talents": talents,
			"extras": Resolver.party_extras(members, quest, talents, data), "rival_pairs": 0, "day": 1, "seed": 3,
			"party_id": 1, "main_roll": 5, "rng": rng, "onboarding": null, "data": data, "layer_rolls": {}})
		soaked.append(int(result["soaked"]))
	assert_eq(soaked, [2, 1] as Array[int], "with medicine on, the surgeon's kit no longer soaks; the shield does")
	assert_eq(int(_data.item_def("surgeons_kit")["medicine_bonus"]), 1)


func test_soak_in_the_wrong_shape_is_named() -> void:
	assert_eq(Gear.validate_soak("x", {"soak": 1, "soak_for": "wearer", "soak_only": "badly_hurt"}), [] as Array[String])
	assert_eq(Gear.validate_soak("x", {"soak": -1}).size(), 1)
	assert_eq(Gear.validate_soak("x", {"soak": 1.5}).size(), 1)
	assert_eq(Gear.validate_soak("x", {"soak_for": "party"}).size(), 1)
	assert_eq(Gear.validate_soak("x", {"soak_only": "hurt"}).size(), 1)


func test_every_shield_and_piece_of_armour_in_the_cast_soaks() -> void:
	for def: Dictionary in _data.adventurers:
		for entry: Variant in def.get("inventory", []):
			var kind := str((entry as Dictionary).get("type", ""))
			if kind == "Shield" or kind.begins_with("Armour"):
				assert_eq(int((entry as Dictionary).get("soak", 0)), 1, "%s's %s" % [def["id"], entry["item"]])
				if kind == "Armour, basic":
					assert_eq(str(entry.get("soak_only", "")), Gear.SOAK_ONLY_BADLY_HURT)


func test_kit_saved_before_soak_takes_it_from_the_sheet_on_a_load() -> void:
	var member := _member("a1", [{"item": "Mail", "type": "Armour, good", "soak": 1}])
	member.kit[0] = {"item": "Mail", "type": "Armour, good", "fixed": true}
	assert_eq(member.kit_soak(), {"any": 0, "badly_hurt": 0}, "as an old save had it")
	member.refresh_kit()
	assert_eq(member.kit_soak(), {"any": 1, "badly_hurt": 0})
	assert_true(bool(member.kit[0]["fixed"]), "whether it was seen to is kept")


# --- In a trip -----------------------------------------------------------------------------


func test_a_shield_soaks_once_a_trip_whatever_the_layers() -> void:
	var settings := LAYERS.duplicate()
	settings["harm.stacked_death_percent"] = 0
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D",
		{"inventory": [{"item": "Round shield", "type": "Shield", "soak": 1}]})], settings)
	H.post(sim, "q1", "D", 1)
	H.force_margins(sim, "q1", ["a1"], {"travel": 20, "main": 5, "return": -12})
	var sent := H.send(sim, "q1", ["a1"])
	assert_true(bool(sent["ok"]), str(sent.get("error", "")))
	var party := sim.find_party(int(sent["party_id"]))
	assert_eq(str(party.layers[1]["tier"]["id"]), "costly_success")
	assert_eq(str(party.layers[2]["tier"]["id"]), "retreat")
	assert_eq(party.layers[1]["harm"], {"a1": "none"}, "the shield takes the blow at the work")
	assert_eq(str(party.layers[1]["gear_used"][0]["did"]), "soak")
	assert_eq(party.layers[2]["harm"], {"a1": "hurt"}, "and has nothing left for the way home")
	assert_eq(party.soaked, 1)
	assert_eq(party.fates["a1"], "hurt")
