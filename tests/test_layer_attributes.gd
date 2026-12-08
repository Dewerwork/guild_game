extends GutTest
## Attributes on quests (quest resolution ATR-1 to ATR-6): each member's
## modifier pooled, Constitution and Wisdom on the road, each tag's own
## attribute at the work, each term and each layer capped, and a low
## Constitution likelier to be the one hurt.

const H := preload("res://tests/helpers.gd")
const POOLING := {"resolution.layers": true, "roll.max_drops_tier": true, "resolution.pooling": true,
	"sheet.field_min": -3, "attributes.default_score": 10}

var _data: GameData


func before_each() -> void:
	_data = H.content_data(POOLING)


func _member(id: String, cls: String, attributes: Dictionary) -> Adventurer:
	return Adventurer.from_def(GameData._complete_sheet(H.adventurer(id, cls, "D", {"attributes": attributes}), _data.classes),
		_data)


func _party(members: Array) -> Array[Adventurer]:
	var out: Array[Adventurer] = []
	out.assign(members)
	return out


func test_the_modifier_is_half_the_score_above_ten_rounded_toward_zero() -> void:
	for pair: Array in [[16, 3], [17, 3], [12, 1], [11, 0], [10, 0], [9, 0], [8, -1], [7, -1], [3, -3], [20, 5]]:
		assert_eq(Attributes.modifier(pair[0]), pair[1], "score %d" % pair[0])


func test_a_missing_score_is_the_default() -> void:
	var blank := _member("a1", "Fighter", {})
	assert_eq(blank.attribute("strength", _data.tuning), 10, "the game's default: a modifier of 0")
	assert_eq(blank.attribute("strength", H.brief_tuning()), 12, "the tests' tuning keeps 12")


func test_each_tag_brings_its_own_attribute() -> void:
	var fighter := _member("a1", "Fighter", {})
	for pair: Array in [["heavy_combat", "strength"], ["wilderness", "constitution"], ["negotiation", "charisma"],
			["undead", "wisdom"], ["beasts", "wisdom"], ["traps", "dexterity"], ["flying", "dexterity"]]:
		assert_eq(Attributes.for_tag(fighter, pair[0], _data), pair[1], pair[0])


func test_arcane_brings_each_casters_own_casting_attribute() -> void:
	assert_eq(Attributes.for_tag(_member("a1", "Wizard", {}), "arcane", _data), "intelligence")
	assert_eq(Attributes.for_tag(_member("a2", "Cleric", {}), "arcane", _data), "wisdom")
	assert_eq(Attributes.for_tag(_member("a3", "Sorcerer", {}), "arcane", _data), "charisma")
	assert_eq(Attributes.for_tag(_member("a4", "Fighter", {}), "arcane", _data), "", "a fighter casts nothing")
	var misfiled := _member("a5", "Wizard", {})
	misfiled.class_best = "Warlock"
	assert_eq(Attributes.for_tag(misfiled, "arcane", _data), "charisma", "the true class's, whatever the file says")


func test_a_non_caster_is_left_out_of_the_arcane_pool() -> void:
	var wizard := _member("a1", "Wizard", {"intelligence": 16})
	var dullard := _member("a2", "Fighter", {"intelligence": 4})
	assert_eq(Attributes.layer_fit(LayerFit.MAIN, _party([wizard, dullard]), ["arcane"], _data), 3.0)


func test_the_road_pools_constitution_and_wisdom() -> void:
	var party := _party([_member("a1", "Fighter", {"constitution": 16, "wisdom": 8}),
		_member("a2", "Fighter", {"constitution": 12, "wisdom": 14})])
	# Constitution +3 and half of +1, 3.5 rounded toward zero; Wisdom +2 less half of 1, 1.5 rounded toward zero.
	assert_eq(Attributes.layer_fit(LayerFit.TRAVEL, party, ["heavy_combat"], _data), 3.0 + 1.0)
	assert_eq(Attributes.layer_fit(LayerFit.RETURN, party, [], _data), 4.0, "the road's tags make no difference")


func test_the_work_adds_each_visible_tags_attribute() -> void:
	var party := _party([_member("a1", "Fighter", {"strength": 16, "dexterity": 8})])
	assert_eq(Attributes.layer_fit(LayerFit.MAIN, party, ["heavy_combat", "traps"], _data), 3.0 - 1.0)
	assert_eq(Attributes.layer_fit(LayerFit.MAIN, party, ["undead", "beasts"], _data), 0.0, "Wisdom 10, twice")


func test_each_term_and_each_layer_is_capped() -> void:
	var giants := _party([_member("a1", "Fighter", {"strength": 20, "dexterity": 20, "constitution": 20, "wisdom": 20}),
		_member("a2", "Fighter", {"strength": 20, "dexterity": 20, "constitution": 20, "wisdom": 20})])
	var term := _data.tuning.get_int("attributes.term_cap")
	var layer := _data.tuning.get_int("attributes.layer_cap")
	assert_eq(Attributes.layer_fit(LayerFit.MAIN, giants, ["heavy_combat"], _data), float(term), "one term")
	assert_eq(Attributes.layer_fit(LayerFit.MAIN, giants, ["heavy_combat", "traps", "flying"], _data), float(layer),
		"three terms of 4, the layer held at 8")
	var weaklings := _party([_member("b1", "Fighter", {"constitution": 3, "wisdom": 3})])
	assert_eq(Attributes.layer_fit(LayerFit.TRAVEL, weaklings, [], _data), -float(2 * 3), "-3 each, within the caps")


func test_the_layers_fit_counts_the_attributes_and_the_old_bonus_retires() -> void:
	var quest := Quest.from_def(H.quest("q1", {"visible_tags": ["traps"], "distance_days": 1, "road": "north_road"}), _data, 1)
	var members := _party([_member("a1", "Rogue", {"dexterity": 18, "constitution": 14, "wisdom": 12})])
	var talents := Talents.combine(members, _data)
	var ctx := {"quest": quest, "members": members, "talents": talents, "data": _data,
		"extras": Resolver.party_extras(members, quest, talents, _data)}
	assert_eq(float(ctx["extras"]["attribute_fit"]), 4.0, "the work's Dexterity, not the old bonus")
	var road := Roads.for_quest(quest, _data)
	assert_eq(float(LayerFit.breakdown(LayerFit.MAIN, ctx, road)["attributes"]), 4.0)
	assert_eq(float(LayerFit.breakdown(LayerFit.TRAVEL, ctx, road)["attributes"]), 2.0 + 1.0, "Constitution and Wisdom")
	var off := H.content_data({"resolution.layers": true, "attributes.fit_per_point": 1})
	ctx["data"] = off
	assert_eq(float(LayerFit.breakdown(LayerFit.TRAVEL, ctx, road)["attributes"]), 0.0, "before pooling, nothing on the road")


func test_harm_is_weighted_toward_a_low_constitution() -> void:
	var party := _party([_member("a1", "Fighter", {"constitution": 18}), _member("a2", "Fighter", {"constitution": 6}),
		_member("a3", "Fighter", {"constitution": 10})])
	var per := _data.tuning.get_int("harm.weight_per_con_point")
	var weights := Resolver.harm_weights(party, _data.tuning)
	assert_eq(weights, {"a1": 100 - 4 * per, "a2": 100 + 2 * per, "a3": 100})
	assert_eq(Resolver.harm_weights(party, H.brief_tuning()), {"a1": 100, "a2": 100, "a3": 100}, "without pooling, even")


func test_hard_going_tires_a_low_constitution_more_often() -> void:
	var party := _party([_member("a1", "Fighter", {"constitution": 20}), _member("a2", "Fighter", {"constitution": 4})])
	var frail := 0
	for i: int in range(200):
		var state := {"fates": {"a1": Outcome.FATE_NONE, "a2": Outcome.FATE_NONE}, "fatigue": {}}
		var rng := RandomNumberGenerator.new()
		rng.seed = i
		Resolver._tire_one(state, party, rng, _data.tuning)
		frail += 1 if (state["fatigue"] as Dictionary).has("a2") else 0
	# Weights 50 and 130: the frail one about 72% of the time.
	assert_between(frail, 125, 165)


func test_a_load_gives_the_starting_six_the_attributes_and_kit_their_sheet_gained() -> void:
	var def: Dictionary = _data.adventurer_def("a01")
	var bryn := Adventurer.from_def(def, _data)
	var saved_score := 13
	bryn.attributes = {"strength": saved_score}
	bryn.kit = []
	bryn.refresh_attributes()
	bryn.refresh_kit()
	assert_eq(int(bryn.attributes["strength"]), saved_score, "a score they had is theirs")
	assert_eq(int(bryn.attributes["constitution"]), int(def["attributes"]["constitution"]["score"]))
	assert_eq(bryn.kit.size(), (def["inventory"] as Array).size())
	assert_false(bool(bryn.kit[0]["fixed"]))
	bryn.refresh_kit()
	assert_eq(bryn.kit.size(), (def["inventory"] as Array).size(), "and only once")


func test_the_tags_and_casters_attributes_are_checked() -> void:
	_data.tag_attributes["traps"] = "luck"
	_data.casting_attributes["Juggler"] = "dexterity"
	_data.casting_attributes["Wizard"] = "cunning"
	var problems := " ".join(Attributes.validate(_data))
	for words: String in ["Tag traps brings unknown attribute luck", "Class Juggler casts, but there is no such class",
			"Class Wizard casts with unknown attribute cunning"]:
		assert_string_contains(problems, words)
