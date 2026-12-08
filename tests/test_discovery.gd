extends GutTest
## Seeing a hidden hazard coming (quest resolution Q4, HAZ-1 to HAZ-3, SKL-1,
## SKL-9, B10, B32): each term of the chance, the cap, pools below 0, a party
## that cannot see anything, what each hazard costs the layer, and gear that
## counts as cover without helping anyone notice.

const H := preload("res://tests/helpers.gd")
const HAZARDS := {"resolution.layers": true, "roll.max_drops_tier": true, "resolution.pooling": true,
	"resolution.hazards": true, "sheet.field_min": -3}
## No noticing skill at all, whatever a class's sheet might give.
const BLIND := {"perception": 0, "lore": 0, "animal_handling": 0, "locks_and_devices": 0}

var _data: GameData


func before_each() -> void:
	_data = H.content_data(HAZARDS)


func _member(id: String, cls: String, fields: Dictionary = {}) -> Adventurer:
	var all := {"field_skills": BLIND.duplicate()}
	all.merge(fields, true)
	return Adventurer.from_def(GameData._complete_sheet(H.adventurer(id, cls, "D", all), _data.classes), _data)


func _ctx(quest_fields: Dictionary, members: Array, kit: Array[String] = []) -> Dictionary:
	var typed: Array[Adventurer] = []
	typed.assign(members)
	var quest := Quest.from_def(H.quest("q1", quest_fields), _data, 1)
	var talents := Talents.combine(typed, _data)
	return {"quest": quest, "members": typed, "talents": talents, "data": _data, "kit": kit, "seed": 7, "party_id": 1,
		"extras": Resolver.party_extras(typed, quest, talents, _data)}


func _state(ctx: Dictionary) -> Dictionary:
	var fates := {}
	for adventurer: Adventurer in ctx["members"]:
		fates[adventurer.id] = Outcome.FATE_NONE
	var carried := Gear.pairing(Resolver._ids(ctx["members"]), ctx.get("kit", []), {})
	return {"fates": fates, "fatigue": {}, "carried": carried, "spent": {}, "main_bonus": 0, "held_back": {}}


## Fixes whether the party sees the hazards in each layer: {layer: bool}.
func _see(ctx: Dictionary, layers: Dictionary) -> void:
	if not ctx.has("layer_rolls"):
		ctx["layer_rolls"] = {}
	(ctx["layer_rolls"] as Dictionary)["discover"] = layers


# --- The chance (HAZ-2) ----------------------------------------------------------------------


func test_covering_the_tag_gives_twenty_and_ten_for_each_point_of_strength_above_one() -> void:
	assert_eq(Hazards.discover_chance("undead", 0, {}, 0, _data), 0, "not covered, no skill: nothing")
	assert_eq(Hazards.discover_chance("undead", 1, {}, 0, _data), 20)
	assert_eq(Hazards.discover_chance("undead", 3, {}, 0, _data), 40)


func test_the_strength_is_the_best_rating_plus_what_field_skills_add() -> void:
	var party: Array[Adventurer] = [_member("a1", "Cleric", {"skills": {"undead": 2}, "field_skills": {"medicine": 1}})]
	var pools := FieldSkills.pools(party, _data)
	assert_eq(Hazards.strength("undead", LayerFit.MAIN, party, pools, _data), 3, "2, and Medicine's 1")
	assert_eq(Hazards.strength("traps", LayerFit.MAIN, party, pools, _data), 0, "nobody rates Traps")


func test_perception_notices_any_hazard_at_ten_forty_and_seventy_five() -> void:
	for pair: Array in [[1, 10], [2, 40], [3, 75]]:
		assert_eq(Hazards.skill_points("undead", {"perception": pair[0]}, _data), pair[1])
		assert_eq(Hazards.skill_points("flying", {"perception": pair[0]}, _data), pair[1], "any tag")


func test_lore_adds_five_a_point_on_any_hazard() -> void:
	assert_eq(Hazards.skill_points("beasts", {"lore": 3}, _data), 15)
	assert_eq(Hazards.skill_points("traps", {"lore": 1}, _data), 5)


func test_the_specialists_add_fifteen_a_point_on_their_own_tags_only() -> void:
	assert_eq(Hazards.skill_points("beasts", {"animal_handling": 2}, _data), 30)
	assert_eq(Hazards.skill_points("wilderness", {"animal_handling": 1}, _data), 15)
	assert_eq(Hazards.skill_points("undead", {"animal_handling": 3}, _data), 0, "not Animal handling's")
	for tag: String in ["traps", "arcane", "undead"]:
		assert_eq(Hazards.skill_points(tag, {"locks_and_devices": 1}, _data), 15)
	assert_eq(Hazards.skill_points("beasts", {"locks_and_devices": 3}, _data), 0, "not Locks and devices'")


func test_the_terms_add_up() -> void:
	var pools := {"perception": 1, "lore": 2, "locks_and_devices": 1}
	assert_eq(Hazards.discover_chance("undead", 2, pools, 0, _data), 30 + 10 + 10 + 15)


func test_a_talents_relief_counts_as_points() -> void:
	assert_eq(Hazards.discover_chance("undead", 0, {}, 25, _data), 25)


func test_the_chance_is_held_at_hazard_discover_max() -> void:
	assert_eq(Hazards.discover_chance("undead", 3, {"perception": 3}, 0, _data), 95, "40 and 75 make 115")
	_data.tuning = _data.tuning.with_overrides({"hazard.discover_max": 60})
	assert_eq(Hazards.discover_chance("undead", 3, {"perception": 3}, 0, _data), 60)


func test_a_pool_below_zero_takes_off_what_a_point_would_add() -> void:
	assert_eq(Hazards.skill_points("undead", {"perception": -2}, _data), -20, "a first point's 10, twice")
	assert_eq(Hazards.skill_points("undead", {"lore": -1}, _data), -5)
	assert_eq(Hazards.skill_points("traps", {"locks_and_devices": -3}, _data), -45)
	assert_eq(Hazards.discover_chance("undead", 1, {"perception": -3}, 0, _data), 0, "never below 0")
	assert_eq(Hazards.discover_chance("undead", 3, {"perception": -1}, 0, _data), 30)


func test_a_party_that_neither_covers_nor_notices_never_sees_a_hazard() -> void:
	var ctx := _ctx({"visible_tags": ["heavy_combat"], "hidden_hazards": ["undead"], "distance_days": 0},
		[_member("a1", "Fighter"), _member("a2", "Fighter")])
	for party_id: int in range(100):
		ctx["party_id"] = party_id
		var state := _state(ctx)
		Hazards.meet(LayerFit.MAIN, ctx, state)
		var seen: Dictionary = (state["hazards"] as Array)[0]
		assert_eq(int(seen["chance"]), 0)
		assert_false(bool(seen["discovered"]), "party %d" % party_id)


func test_the_chance_is_rolled_from_the_partys_own_generator() -> void:
	var ctx := _ctx({"visible_tags": ["heavy_combat"], "hidden_hazards": ["undead"], "distance_days": 0},
		[_member("a1", "Fighter", {"field_skills": {"perception": 2}})])
	var seen := 0
	for party_id: int in range(200):
		ctx["party_id"] = party_id
		var state := _state(ctx)
		Hazards.meet(LayerFit.MAIN, ctx, state)
		var again := _state(ctx)
		Hazards.meet(LayerFit.MAIN, ctx, again)
		assert_eq(bool(state["hazards"][0]["discovered"]), bool(again["hazards"][0]["discovered"]), "the same draw")
		seen += 1 if bool(state["hazards"][0]["discovered"]) else 0
	assert_between(seen, 60, 100, "about 40% of 200")


func test_the_field_skill_table_names_what_each_noticing_skill_adds() -> void:
	assert_eq_deep(FieldSkills.validate(_data), [])
	var table: Dictionary = _data.field_skills.duplicate(true)
	(table["perception"] as Dictionary).erase("discover_points")
	(table["survival"] as Dictionary)["discover_points"] = "hazard.lore_per_point"
	(table["lore"] as Dictionary)["discover_points"] = "hazard.nothing"
	_data.field_skills = table
	var problems := FieldSkills.validate(_data)
	assert_true(problems.any(func(p: String) -> bool: return p.contains("perception") and p.contains("no discover_points")),
		str(problems))
	assert_true(problems.any(func(p: String) -> bool: return p.contains("survival") and p.contains("discovers nothing")),
		str(problems))
	assert_true(problems.any(func(p: String) -> bool: return p.contains("lore") and p.contains("hazard.nothing")),
		str(problems))


# --- What each hazard costs (HAZ-3) ------------------------------------------------------------


func test_each_hazard_costs_the_layer_by_whether_it_was_seen_and_covered() -> void:
	var tuning := _data.tuning
	var one := {"strength": 0, "covered": false, "discovered": false, "choice": ""}
	assert_eq(Hazards.term(one, tuning), -10.0, "unseen, uncovered: as today")
	for pair: Array in [[1, -5.0], [2, -3.0], [3, -1.0], [4, -1.0]]:
		one = {"strength": pair[0], "covered": true, "discovered": false, "choice": ""}
		assert_eq(Hazards.term(one, tuning), pair[1], "unseen, covered at %d" % pair[0])
	one = {"strength": 2, "covered": true, "discovered": true, "choice": ""}
	assert_eq(Hazards.term(one, tuning), 0.0, "seen and covered: handled")
	one = {"strength": 0, "covered": false, "discovered": true, "choice": Hazards.PUSHED_ON}
	assert_eq(Hazards.term(one, tuning), -5.0, "seen, uncovered, pushed on")


func test_a_layers_fit_counts_the_hazard_terms_in_place_of_the_old_surprise() -> void:
	var ctx := _ctx({"visible_tags": ["heavy_combat"], "hidden_hazards": ["undead", "beasts"], "distance_days": 0},
		[_member("a1", "Fighter")])
	var road := {}
	assert_eq(float(LayerFit.breakdown(LayerFit.MAIN, ctx, road, _state(ctx))["surprise"]), -10.0 + -5.0,
		"unseen: Undead uncovered, Beasts covered at 1 by a Fighter")
	var state := _state(ctx)
	_see(ctx, {"main": true})
	(ctx["layer_rolls"] as Dictionary)["push"] = {"main": true}
	Hazards.meet(LayerFit.MAIN, ctx, state)
	assert_eq(float(LayerFit.breakdown(LayerFit.MAIN, ctx, road, state)["surprise"]), -5.0 + 0.0,
		"seen: pushed on past Undead, Beasts handled")
	_data.tuning = _data.tuning.with_overrides({"resolution.hazards": false})
	assert_eq(float(LayerFit.breakdown(LayerFit.MAIN, ctx, road, _state(ctx))["surprise"]), -20.0, "hazards off: as before")


func test_with_hazards_on_every_layer_gets_hazard_base_shift_back() -> void:
	_data.tuning = _data.tuning.with_overrides({"hazard.base_shift": 3})
	var ctx := _ctx({"visible_tags": ["heavy_combat"], "distance_days": 2}, [_member("a1", "Fighter")])
	var road := Roads.for_quest(ctx["quest"], _data)
	var on_main := float(LayerFit.breakdown(LayerFit.MAIN, ctx, road, _state(ctx))["base"])
	var on_road := float(LayerFit.breakdown(LayerFit.TRAVEL, ctx, road, _state(ctx))["base"])
	_data.tuning = _data.tuning.with_overrides({"resolution.hazards": false})
	assert_eq(on_main, float(LayerFit.breakdown(LayerFit.MAIN, ctx, road, _state(ctx))["base"]) + 3.0)
	assert_eq(on_road, float(LayerFit.breakdown(LayerFit.TRAVEL, ctx, road, _state(ctx))["base"]) + 3.0, "the road too")


func test_with_hazards_on_no_relief_is_built() -> void:
	_data.tuning = _data.tuning.with_overrides({"attributes.hazard_relief_per_wisdom": 5})
	var ctx := _ctx({"hidden_hazards": ["undead"]}, [_member("a1", "Cleric", {"attributes": {"wisdom": 18}})])
	assert_eq_deep(ctx["extras"]["hazard_relief"], {})
	_data.tuning = _data.tuning.with_overrides({"resolution.hazards": false, "resolution.pooling": false,
		"attributes.hazard_relief_per_wisdom": 5})
	ctx = _ctx({"hidden_hazards": ["undead"]}, [_member("a1", "Cleric", {"attributes": {"wisdom": 18}})])
	assert_false((ctx["extras"]["hazard_relief"] as Dictionary).is_empty(), "before hazards, Wisdom relieves")


# --- Gear as cover (B32) -----------------------------------------------------------------------


func test_gear_covers_a_hazard_nobody_is_skilled_in_and_adds_nothing_to_the_chance() -> void:
	var blade: Array[String] = ["silvered_blade"]
	var ctx := _ctx({"visible_tags": ["heavy_combat"], "hidden_hazards": ["undead"], "distance_days": 0},
		[_member("a1", "Fighter")], blade)
	var state := _state(ctx)
	_see(ctx, {"main": false})
	Hazards.meet(LayerFit.MAIN, ctx, state)
	var seen: Dictionary = state["hazards"][0]
	assert_true(bool(seen["covered"]))
	assert_eq(str(seen["gear"]), "silvered_blade")
	assert_eq(int(seen["strength"]), 1)
	assert_eq(int(seen["chance"]), 0, "a blade notices nothing")
	var fit := LayerFit.breakdown(LayerFit.MAIN, ctx, {}, state)
	assert_eq(float(fit["surprise"]), -5.0, "unseen, covered at 1")
	assert_eq(float(fit["gear"]), 8.0, "and the blade's bonus still counts: +3 in all")


func test_a_hazard_seen_and_covered_by_gear_is_handled_with_no_choice() -> void:
	var blade: Array[String] = ["silvered_blade"]
	var ctx := _ctx({"visible_tags": ["heavy_combat"], "hidden_hazards": ["undead"], "distance_days": 0},
		[_member("a1", "Fighter")], blade)
	var state := _state(ctx)
	_see(ctx, {"main": true})
	assert_eq(Hazards.meet(LayerFit.MAIN, ctx, state), "", "nobody turns back")
	var seen: Dictionary = state["hazards"][0]
	assert_eq(str(seen["choice"]), "", "nothing to decide")
	assert_eq(float(seen["term"]), 0.0)
	assert_eq(float(LayerFit.breakdown(LayerFit.MAIN, ctx, {}, state)["gear"]), 8.0, "+8 in all")


func test_gear_carried_by_the_dead_or_already_used_up_covers_nothing() -> void:
	var water: Array[String] = ["holy_water"]
	var ctx := _ctx({"hidden_hazards": ["undead"], "visible_tags": ["heavy_combat"]}, [_member("a1", "Fighter"),
		_member("a2", "Fighter")], water)
	var state := _state(ctx)
	state["spent"] = {"a1": true}
	Hazards.meet(LayerFit.MAIN, ctx, state)
	assert_false(bool(state["hazards"][0]["covered"]), "the holy water went on the road out")
	state = _state(ctx)
	state["fates"]["a1"] = Outcome.FATE_DEAD
	Hazards.meet(LayerFit.MAIN, ctx, state)
	assert_false(bool(state["hazards"][0]["covered"]))


func test_gear_stands_in_for_a_visible_tag_only_with_its_switch() -> void:
	var blade: Array[String] = ["silvered_blade"]
	var ctx := _ctx({"visible_tags": ["undead"], "distance_days": 0}, [_member("a1", "Fighter")], blade)
	assert_eq(float(LayerFit.breakdown(LayerFit.MAIN, ctx, {}, _state(ctx))["coverage"]), -10.0, "off: still a gap")
	_data.tuning = _data.tuning.with_overrides({"gear.covers_visible_tags": true})
	assert_eq(float(LayerFit.breakdown(LayerFit.MAIN, ctx, {}, _state(ctx))["coverage"]),
		_data.tuning.get_float("fit.per_covered_tag"), "on: covered at strength 1")
