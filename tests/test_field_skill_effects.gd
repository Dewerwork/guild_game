extends GutTest
## What each field skill does on a quest (quest resolution SKL-1 to SKL-7,
## FIT-7, FIT-8, TIM-1), read from data/field_skills.json: the strength it
## adds to a covered tag, the gaps it softens, Survival on the road, the
## party's pace, Persuasion's easing, Deception's loot and Lore's morale.

const H := preload("res://tests/helpers.gd")
## Pooling on, with the game's worth for each point of a tag's strength.
const POOLING := {"resolution.layers": true, "roll.max_drops_tier": true, "resolution.pooling": true,
	"sheet.field_min": -3, "fit.per_extra_skill_point": 3}

var _data: GameData


func before_each() -> void:
	_data = H.content_data(POOLING)


func _member(id: String, cls: String, fields: Dictionary = {}) -> Adventurer:
	return Adventurer.from_def(GameData._complete_sheet(H.adventurer(id, cls, "D", fields), _data.classes), _data)


## The context the resolver reads, for these members on a quest made of these fields.
func _ctx(quest_fields: Dictionary, members: Array) -> Dictionary:
	var typed: Array[Adventurer] = []
	typed.assign(members)
	var quest := Quest.from_def(H.quest("q1", quest_fields), _data, 1)
	var talents := Talents.combine(typed, _data)
	return {"quest": quest, "members": typed, "talents": talents, "data": _data,
		"extras": Resolver.party_extras(typed, quest, talents, _data)}


func _fit(layer: String, ctx: Dictionary) -> Dictionary:
	return LayerFit.breakdown(layer, ctx, Roads.for_quest(ctx["quest"], _data))


# --- Coverage (FIT-7) ----------------------------------------------------------------------


func test_a_field_skill_adds_to_the_strength_of_a_covered_tag() -> void:
	var ctx := _ctx({"visible_tags": ["undead"], "distance_days": 0}, [_member("a1", "Cleric", {"field_skills": {"medicine": 3}})])
	assert_eq(float(_fit(LayerFit.MAIN, ctx)["coverage"]), 5.0 + 3.0 * 3.0, "Undead 1, and Medicine's 3: a strength of 4")
	assert_eq(_fit(LayerFit.MAIN, ctx)["field_bonus"], {"undead": 3})
	_data.tuning = _data.tuning.with_overrides({"fit.field_bonus_cap": 1})
	assert_eq(float(_fit(LayerFit.MAIN, ctx)["coverage"]), 5.0 + 3.0, "never more than fit.field_bonus_cap")
	_data.tuning = _data.tuning.with_overrides({"resolution.pooling": false})
	assert_eq(float(_fit(LayerFit.MAIN, ctx)["coverage"]), 5.0, "without pooling, the quest skill alone")


func test_a_negative_pool_lowers_a_covered_tag_but_never_below_one() -> void:
	var clumsy := _member("a1", "Cleric", {"skills": {"undead": 2}, "field_skills": {"medicine": -2}})
	assert_eq(float(_fit(LayerFit.MAIN, _ctx({"visible_tags": ["undead"], "distance_days": 0}, [clumsy]))["coverage"]), 5.0,
		"2 less 2 is held at 1: still covered")


func test_the_better_of_two_supporting_skills_counts() -> void:
	var talker := _member("a1", "Rogue", {"field_skills": {"persuasion": 1, "deception": 3}})
	var ctx := _ctx({"visible_tags": ["negotiation"], "distance_days": 0}, [talker])
	assert_eq(_fit(LayerFit.MAIN, ctx)["field_bonus"], {"negotiation": 3})


func test_stealth_supports_traps_and_beasts_on_the_road_only() -> void:
	var pools := {"stealth": 2}
	assert_eq(FieldSkills.cover_bonus(LayerFit.TRAVEL, ["traps", "beasts"], pools, _data), {"traps": 2, "beasts": 2})
	assert_eq(int(FieldSkills.cover_bonus(LayerFit.MAIN, ["traps"], pools, _data).get("traps", 0)), 0,
		"at the work Traps is Locks and devices'")


func test_a_tag_nobody_covers_gets_no_field_bonus() -> void:
	var ctx := _ctx({"visible_tags": ["undead"], "distance_days": 0}, [_member("a1", "Fighter", {"field_skills": {"medicine": 3}})])
	assert_eq(float(_fit(LayerFit.MAIN, ctx)["coverage"]), -10.0, "Medicine supports Undead; it does not cover it")


# --- Softening (FIT-8, SKL-2) ----------------------------------------------------------------


func test_a_gap_is_softened_by_a_skill_pooled_at_two_and_more_at_three() -> void:
	for pair: Array in [[1, -10.0], [2, -6.0], [3, -4.0]]:
		var ctx := _ctx({"visible_tags": ["traps"], "distance_days": 0},
			[_member("a1", "Fighter", {"field_skills": {"locks_and_devices": pair[0]}})])
		assert_eq(float(_fit(LayerFit.MAIN, ctx)["coverage"]), pair[1], "Locks and devices %d" % pair[0])
	var watcher := _ctx({"visible_tags": ["traps"], "distance_days": 0}, [_member("a1", "Fighter", {"field_skills": {"perception": 2}})])
	assert_eq(float(_fit(LayerFit.MAIN, watcher)["coverage"]), -6.0, "Perception softens Traps too")


func test_nothing_softens_arcane_or_flying() -> void:
	for skill_name: String in FieldSkills.ALL:
		var softens: Array = FieldSkills.def_of(skill_name, _data).get("softens", [])
		assert_false(softens.has("arcane") or softens.has("flying"), skill_name)
	var everything := {}
	for skill_name: String in FieldSkills.ALL:
		everything[skill_name] = 3
	var ctx := _ctx({"visible_tags": ["arcane", "flying"], "distance_days": 0},
		[_member("a1", "Fighter", {"field_skills": everything})])
	assert_eq(float(_fit(LayerFit.MAIN, ctx)["coverage"]), -20.0, "magic and things in the air cannot be faked")


func test_a_thin_party_with_a_locks_expert_loses_less_on_an_uncovered_traps_tag() -> void:
	var plain := _ctx({"visible_tags": ["heavy_combat", "traps"], "distance_days": 0}, [_member("a1", "Fighter")])
	var expert := _ctx({"visible_tags": ["heavy_combat", "traps"], "distance_days": 0},
		[_member("a1", "Fighter", {"field_skills": {"locks_and_devices": 3}})])
	assert_eq(int(_fit(LayerFit.MAIN, expert)["fit"]) - int(_fit(LayerFit.MAIN, plain)["fit"]), 6,
		"60% of the gap's 10, and nothing else")


# --- Survival on the road (SKL-3) -----------------------------------------------------------


func test_survival_adds_its_points_on_the_road_and_not_at_the_work() -> void:
	var ctx := _ctx({"visible_tags": ["undead"], "distance_days": 2, "road": "fenn_road"},
		[_member("a1", "Fighter", {"field_skills": {"survival": 3}}), _member("a2", "Fighter", {"field_skills": {"survival": 1}})])
	var per := _data.tuning.get_float("road.survival_per_point")
	assert_eq(float(_fit(LayerFit.TRAVEL, ctx)["field"]), 3.0 * per)
	assert_eq(float(_fit(LayerFit.RETURN, ctx)["field"]), 3.0 * per)
	assert_eq(float(_fit(LayerFit.MAIN, ctx)["field"]), 0.0)


func test_a_survival_expert_and_a_helper_cross_rough_country_better() -> void:
	var fields := {"visible_tags": ["undead"], "distance_days": 2, "road": "fenn_road"}
	var plain := _ctx(fields, [_member("a1", "Fighter"), _member("a2", "Ranger")])
	var guided := _ctx(fields, [_member("a1", "Fighter", {"field_skills": {"survival": 3}}),
		_member("a2", "Ranger", {"field_skills": {"survival": 1}})])
	# Survival 3 on the road, and Wilderness, which the ranger covers, at a strength of 4.
	assert_eq(int(_fit(LayerFit.TRAVEL, guided)["fit"]) - int(_fit(LayerFit.TRAVEL, plain)["fit"]), 9 + 9)


# --- Speed (TIM-1) --------------------------------------------------------------------------


func _layer_with(pools: Dictionary) -> Dictionary:
	return {"fit": {"pools": pools}}


func test_athletics_sets_the_pace_each_way() -> void:
	assert_eq(Resolver.road_days(3, _layer_with({"athletics": 3}), _data), 2, "3 x 0.55, rounded")
	assert_eq(Resolver.road_days(3, _layer_with({"athletics": -2}), _data), 4, "3 x 1.3, rounded: Dunmore's -2")
	assert_eq(Resolver.road_days(3, _layer_with({"athletics": 0}), _data), 3)
	assert_eq(Resolver.road_days(1, _layer_with({"athletics": 3}), _data), 1, "never under a day")
	assert_eq(Resolver.road_days(3, _layer_with({}), _data), 3, "without pooling, the distance")


func _sent(athletics: int) -> Party:
	var sim := H.quiet_sim({"distance_days": 3, "road": "hill_path", "visible_tags": ["heavy_combat"]},
		[H.adventurer("a1", "Fighter", "D", {"field_skills": {"athletics": athletics}})], POOLING)
	H.post(sim, "q1", "D", 1)
	H.force_margins(sim, "q1", ["a1"], {"travel": 20, "main": 20, "return": 20})
	return sim.find_party(int(H.send(sim, "q1", ["a1"])["party_id"]))


func test_someone_slow_brings_the_party_home_later_and_the_slip_does_not_say_so() -> void:
	var steady := _sent(0)
	var slow := _sent(-2)
	assert_eq(int(slow.layers[0]["days"]), 4)
	assert_eq(int(slow.layers[2]["days"]), 4)
	assert_eq(slow.return_day - steady.return_day, 2, "a day more each way")
	assert_eq(slow.expected_return_day, steady.expected_return_day, "the expected date is the slip's (TIM-4)")


# --- Persuasion (SKL-5) ---------------------------------------------------------------------


func test_persuasion_eases_dislike_and_never_turns_it_to_liking() -> void:
	var a1 := _member("a1", "Fighter", {"chemistry": {"a2": -6}})
	var a2 := _member("a2", "Fighter", {"chemistry": {"a1": -6}})
	var pair: Array[Adventurer] = [a1, a2]
	var combined := Talents.combine(pair, _data)
	var cut := _data.tuning.get_float("persuasion.friction_cut_per_point")
	assert_almost_eq(Chemistry.party_cohesion(pair, combined, _data.tuning), -6.0, 0.001)
	assert_almost_eq(Chemistry.party_cohesion(pair, combined, _data.tuning, cut), -4.0, 0.01, "a third less for a point")
	assert_almost_eq(Chemistry.party_cohesion(pair, combined, _data.tuning, 3 * cut), 0.0, 0.01, "three cancel it")
	assert_eq(Chemistry.party_cohesion(pair, combined, _data.tuning, 5.0), 0.0, "and no more")
	var friends: Array[Adventurer] = [_member("b1", "Fighter", {"chemistry": {"b2": 6}}), _member("b2", "Fighter", {"chemistry": {"b1": 6}})]
	assert_almost_eq(Chemistry.party_cohesion(friends, Talents.combine(friends, _data), _data.tuning, cut), 6.0, 0.001,
		"liking is left as it is")


func test_the_partys_persuasion_eases_its_cohesion() -> void:
	var quarrel := _ctx({"distance_days": 0}, [_member("a1", "Bard", {"chemistry": {"a2": -6}, "field_skills": {"persuasion": 3}}),
		_member("a2", "Fighter", {"chemistry": {"a1": -6}})])
	assert_almost_eq(float(quarrel["extras"]["cohesion"]), 0.0, 0.01)
	_data.tuning = _data.tuning.with_overrides({"resolution.pooling": false})
	var before := _ctx({"distance_days": 0}, [_member("a1", "Bard", {"chemistry": {"a2": -6}, "field_skills": {"persuasion": 3}}),
		_member("a2", "Fighter", {"chemistry": {"a1": -6}})])
	assert_almost_eq(float(before["extras"]["cohesion"]), -6.0, 0.001)


func test_persuasion_at_two_halves_the_cost_of_low_spirits() -> void:
	_data.tuning = _data.tuning.with_overrides({"fit.per_low_morale_member": -5})
	for pair: Array in [[1, -5.0], [2, -2.5]]:
		var ctx := _ctx({"distance_days": 0}, [_member("a1", "Bard", {"morale": 5, "field_skills": {"persuasion": pair[0]}})])
		assert_eq(float(_fit(LayerFit.MAIN, ctx)["morale"]), pair[1], "Persuasion %d" % pair[0])


# --- Deception (SKL-6) ----------------------------------------------------------------------


func test_deception_may_bring_one_more_piece_and_leaves_the_rest_alone() -> void:
	var quest := Quest.from_def(H.quest("q1", {"visible_tags": ["undead", "beasts"]}), _data, 1)
	var won := Outcome.tier_by_id("clean_success", _data.tuning)
	var plain := Loot.roll(quest, won, 2, _data, "loot")
	var more := Loot.roll(quest, won, 2, _data, "loot", 100)
	assert_eq(more.size(), plain.size() + 1)
	for piece: String in plain:
		assert_true(more.has(piece), piece)
	assert_eq(Loot.roll(quest, Outcome.tier_by_id("retreat", _data.tuning), 2, _data, "loot", 100),
		Loot.roll(quest, Outcome.tier_by_id("retreat", _data.tuning), 2, _data, "loot"), "only when the work succeeded")


func test_deception_at_its_best_makes_a_triumphs_loot_a_step_better() -> void:
	var tuning := H.brief_tuning({"loot.worn_percent": 50, "loot.fine_percent": 20})
	var usual := Loot.roll_wear(20, tuning, "wear")
	var better := Loot.roll_wear(20, tuning, "wear", true)
	for i: int in range(usual.size()):
		var step := {"worn": "sound", "sound": "fine", "fine": "fine"}
		assert_eq(better[i], step[usual[i]], "piece %d" % i)


func test_the_partys_deception_is_read_from_the_work() -> void:
	var party := Party.new()
	party.layers = [{"layer": LayerFit.MAIN, "fit": {"pools": {"deception": 3}}}]
	var per := _data.tuning.get_int("deception.loot_chance_per_point")
	party.tier = _data.tuning.tiers()[0]
	assert_eq(Journeys.deception(party, _data), {"chance": 3 * per, "better": true})
	party.tier = Outcome.tier_by_id("clean_success", _data.tuning)
	assert_eq(Journeys.deception(party, _data), {"chance": 3 * per, "better": false}, "the step is for a triumph")
	party.tier = Outcome.tier_by_id("retreat", _data.tuning)
	assert_eq(Journeys.deception(party, _data), {"chance": 0, "better": false})
	party.layers = []
	party.tier = _data.tuning.tiers()[0]
	assert_eq(Journeys.deception(party, _data), {"chance": 0, "better": false}, "a trip of one roll")


# --- Lore (SKL-7) ---------------------------------------------------------------------------


func _home_with_lore(lore: int, margins: Dictionary) -> Array:
	var sim := H.quiet_sim({"distance_days": 1, "road": "north_road", "visible_tags": ["heavy_combat"]},
		[H.adventurer("a1", "Fighter", "D", {"field_skills": {"lore": lore}, "morale": 50})],
		POOLING.merged({"morale.daily_drift": 0}))
	H.post(sim, "q1", "D", 1)
	H.force_margins(sim, "q1", ["a1"], margins)
	var party := sim.find_party(int(H.send(sim, "q1", ["a1"])["party_id"]))
	H.end_days_until(sim, party.return_day)
	return [sim, party]


func test_lore_lifts_morale_for_each_road_layer_done() -> void:
	var told: Array = _home_with_lore(2, {"travel": 20, "main": 20, "return": 20})
	var quiet: Array = _home_with_lore(0, {"travel": 20, "main": 20, "return": 20})
	var party: Party = told[1]
	assert_eq(int(party.layers[0]["lore_morale"]), 2)
	assert_eq(int(party.layers[2]["lore_morale"]), 2)
	assert_eq(str(party.layers[0]["skill_notes"].back()["did"]), "morale")
	assert_eq((told[0] as Simulation).find_adventurer("a1").morale - (quiet[0] as Simulation).find_adventurer("a1").morale, 4,
		"two road layers, two points each, at arrival (with spirits held where they are each morning)")


func test_no_lore_for_a_road_not_done() -> void:
	var party: Party = _home_with_lore(2, {"travel": -12})[1]
	assert_false(party.reached_work)
	assert_eq(Journeys.lore_morale(party), 0)


# --- What the layer keeps -------------------------------------------------------------------


func test_each_layer_notes_what_the_skills_did() -> void:
	var ctx := _ctx({"visible_tags": ["undead", "traps"], "distance_days": 2, "road": "fenn_road"},
		[_member("a1", "Cleric", {"field_skills": {"medicine": 2, "locks_and_devices": 3, "survival": 2, "athletics": 1}})])
	var at_work: Array = _fit(LayerFit.MAIN, ctx)["skill_notes"]
	assert_eq(at_work, [
		{"skill": "medicine", "who": ["a1"], "did": "covered", "tag": "undead"},
		{"skill": "locks_and_devices", "who": ["a1"], "did": "softened", "tag": "traps"}])
	var road: Array = _fit(LayerFit.TRAVEL, ctx)["skill_notes"]
	var did: Array = road.map(func(note: Dictionary) -> String: return "%s %s" % [note["skill"], note["did"]])
	assert_eq(did, ["survival softened", "survival road", "athletics speed"],
		"the Fenn road asks for Wilderness, which the cleric does not cover and Survival 2 softens")


# --- The table ------------------------------------------------------------------------------


func test_the_field_skill_table_has_every_skill_and_no_problems() -> void:
	var data := GameData.load_default()
	assert_eq(FieldSkills.validate(data), [] as Array[String])
	for skill_name: String in FieldSkills.ALL:
		assert_true(data.field_skills.has(skill_name), skill_name)


func test_a_field_skill_table_in_the_wrong_shape_is_named() -> void:
	var skills: Dictionary = _data.field_skills.duplicate(true)
	skills.erase("stealth")
	skills["juggling"] = {}
	skills["lore"]["supports"] = [{"tag": "no_such_tag", "layers": ["main"]}, {"tag": "arcane", "layers": ["supper"]},
		{"tag": "arcane", "layers": []}]
	skills["lore"]["softens"] = ["nowhere"]
	skills["lore"]["lowered_by"] = ["luck"]
	skills["lore"]["colour"] = "blue"
	skills["survival"]["road_fit_per_point"] = "road.no_such_key"
	skills["medicine"]["medicine"] = "yes"
	_data.field_skills = skills
	_data.adventurers.append(GameData._complete_sheet(H.adventurer("x1", "Fighter", "D",
		{"field_skills": {"athletics": -4, "whistling": 1}}), _data.classes))
	var problems := " ".join(FieldSkills.validate(_data))
	for words: String in ["stealth is missing", "has juggling", "unknown tag no_such_tag", "names layer supper",
			"supports arcane in no layer", "softens unknown tag nowhere", "unknown attribute luck", "unknown field, colour",
			"should name a number in tuning", "medicine should be true or false", "x1 rates athletics -4, outside -3 to 3",
			"x1 rates unknown field skill whistling"]:
		assert_string_contains(problems, words)
