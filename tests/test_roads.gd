extends GutTest
## The roads a party takes out and home (quest resolution 5.3, RD-1 to RD-5):
## the records in data/roads/, the road each quest takes, what a road's
## danger costs, and the travel tiers.

const H := preload("res://tests/helpers.gd")
const LAYERS := {"resolution.layers": true, "roll.max_drops_tier": true}


func _quest(fields: Dictionary, data: GameData) -> Quest:
	return Quest.from_def(H.quest("q1", fields), data, 1)


func test_the_game_data_has_its_roads_and_no_problems_with_them() -> void:
	var data := GameData.load_default()
	assert_gt(data.roads.size(), 0)
	assert_eq(Roads.validate(data), [] as Array[String])
	for road: Dictionary in data.roads:
		assert_eq(data.road_def(str(road["id"])), road)


func test_every_quest_out_of_town_names_a_road_that_exists() -> void:
	var data := GameData.load_default()
	for def: Dictionary in data.quests:
		if int(def["distance_days"]) > 0:
			assert_false(str(def.get("road", "")).is_empty(), "%s names its road" % def["id"])
			assert_false(data.road_def(str(def.get("road", ""))).is_empty(), "%s's road is in data/roads/" % def["id"])


func test_a_quest_that_names_no_road_takes_the_default_for_its_distance() -> void:
	var tuning := H.brief_tuning()
	var defaults := tuning.get_list("roads.default_by_distance")
	assert_eq(Roads.default_for(1, tuning), str(defaults[0]))
	assert_eq(Roads.default_for(2, tuning), str(defaults[1]))
	assert_eq(Roads.default_for(9, tuning), str(defaults[defaults.size() - 1]), "the last for anything further")


func test_the_road_a_quest_takes() -> void:
	var data := H.content_data(LAYERS)
	assert_eq(Roads.for_quest(_quest({"distance_days": 0}, data), data), {}, "a job in town needs no road")
	var fenn := Roads.for_quest(_quest({"distance_days": 2, "road": "fenn_road"}, data), data)
	assert_eq(str(fenn["id"]), "fenn_road")
	assert_eq(str(fenn["name"]), "the Fenn road")
	assert_eq(int(fenn["danger_rank"]), data.rank_value("E"), "the danger as a rank's number")
	assert_eq(fenn["tags_out"], ["wilderness"] as Array[String])
	assert_eq(fenn["tags_back"], fenn["tags_out"])
	var odd := Roads.for_quest(_quest({"distance_days": 2, "road": "fenn_road", "road_tags": ["beasts"],
		"return_tags": []}, data), data)
	assert_eq(odd["tags_out"], ["beasts"] as Array[String], "a quest may say what its road out asks")
	assert_eq(odd["tags_back"], [] as Array[String], "and its road home")


func test_a_road_more_dangerous_than_the_party_costs_and_a_safer_one_gives_nothing() -> void:
	var tuning := H.brief_tuning()
	var per := tuning.get_float("road.per_rank_short")
	var d := 3
	var e := 2
	assert_eq(Roads.rank_term(d, [d, d] as Array[int], tuning), 0.0)
	assert_eq(Roads.rank_term(d, [e, e] as Array[int], tuning), -per)
	assert_eq(Roads.rank_term(d, [e, d] as Array[int], tuning), -per / 2.0, "the party's mean rank, halves kept")
	assert_eq(Roads.rank_term(1, [d, d] as Array[int], tuning), 0.0, "a strong party is no safer than the road")
	assert_eq(Roads.rank_term(d, [] as Array[int], tuning), 0.0)


func test_the_roads_danger_counts_on_the_road_only() -> void:
	var sim := H.quiet_sim({"distance_days": 2, "road": "old_mine_track", "true_rank": "E"},
		[H.adventurer("a1", "Fighter", "E")], LAYERS)
	var members: Array[Adventurer] = [sim.find_adventurer("a1")]
	var quest: Quest = sim.quests["q1"]
	var ctx := sim._resolve_context(quest, members, [], Talents.combine(members, sim.data), 1)
	var road := Roads.for_quest(quest, sim.data)
	var short := float(sim.data.rank_value("C") - sim.data.rank_value("E"))
	assert_eq(float(LayerFit.breakdown(LayerFit.TRAVEL, ctx, road)["rank_gap"]), -sim.tuning.get_float("road.per_rank_short") * short)
	assert_eq(float(LayerFit.breakdown(LayerFit.MAIN, ctx, road)["rank_gap"]), 0.0, "the job itself is the party's rank")


func test_a_road_in_the_wrong_shape_is_named() -> void:
	var data := H.content_data(LAYERS)
	data.roads.append({"id": "bad_road", "name": "", "danger_rank": "Z", "tags": ["no_such_tag"],
		"encounters": [{"tag": "beasts", "weight": 0}], "raised_by": [], "colour": "red"})
	data.roads.append({"id": "bad_road", "name": "Again", "danger_rank": "F", "tags": [], "encounters": [], "raised_by": []})
	var problems := " ".join(Roads.validate(data))
	for words: String in ["has no name", "not a rank letter", "unknown tag no_such_tag", "weight above 0",
			"unknown field, colour", "used twice"]:
		assert_string_contains(problems, words)


func test_a_quests_road_fields_in_the_wrong_shape_are_named() -> void:
	var data := H.custom_data([H.quest("q1", {"road": "no_such_road", "road_tags": ["no_such_tag"],
		"road_hazards": [{"tag": "flying", "layer": "main"}], "retrieve": "yes"})], [])
	var problems := " ".join(data.validate())
	for words: String in ["no_such_road, which is not a road", "unknown tag no_such_tag in road_tags",
			"on layer main; it must be travel or return", "retrieve must be true or false"]:
		assert_string_contains(problems, words)


func test_the_travel_tiers_are_checked() -> void:
	var tuning := H.brief_tuning({"tiers_travel": [
		{"id": "fine", "min_margin": null, "harm": "none", "reaches_work": true},
		{"id": "lost", "min_margin": 0, "harm": "eaten", "reaches_work": false, "counts_as": "nothing"}]})
	var problems := " ".join(Roads._validate_travel_tiers(tuning))
	assert_string_contains(problems, "only the last tier has no min_margin")
	assert_string_contains(problems, "unknown harm eaten")
	assert_string_contains(problems, "counts as no main tier")


func test_the_travel_tiers_in_order() -> void:
	var tiers := H.brief_tuning().get_list("tiers_travel")
	var ids: Array = tiers.map(func(tier: Dictionary) -> String: return str(tier["id"]))
	assert_eq(ids, ["swift", "smooth", "hard_going", "turned_back", "turned_back_hurt", "ambushed", "road_disaster"])
	var swift := int(tiers[0]["min_margin"])
	assert_eq(str(Outcome.tier_in(tiers, swift)["id"]), "swift")
	assert_eq(str(Outcome.tier_in(tiers, swift - 1)["id"]), "smooth")
	assert_eq(str(Outcome.tier_in(tiers, 0)["id"]), "hard_going")
	assert_eq(str(Outcome.tier_in(tiers, -1)["id"]), "turned_back")
	assert_eq(str(Outcome.tier_in(tiers, -999)["id"]), "road_disaster")
	for tier: Dictionary in tiers:
		if not bool(tier["reaches_work"]):
			assert_true(["retreat", "bad_failure", "disaster"].has(str(tier["counts_as"])), str(tier["id"]))


func test_with_layers_on_a_road_hazard_waits_on_the_road() -> void:
	var on := H.content_data(LAYERS)
	var quest := _quest({"road_hazards": [{"tag": "flying", "layer": "travel"}]}, on)
	assert_eq(LayerFit.hazards_of(LayerFit.TRAVEL, quest), ["flying"] as Array[String])
	assert_eq(LayerFit.hazards_of(LayerFit.RETURN, quest), [] as Array[String])
	assert_false(quest.hidden_hazards.has("flying"), "not at the work")
	var off := H.content_data()
	assert_true(_quest({"road_hazards": [{"tag": "flying", "layer": "travel"}]}, off).hidden_hazards.has("flying"),
		"with layers off it is a hidden hazard of the job, as before")


func test_the_slip_names_the_road_and_nothing_of_its_danger() -> void:
	var on := H.content_data(LAYERS)
	assert_eq(Journeys.road_words(_quest({"distance_days": 2, "road": "fenn_road"}, on), on), "By the Fenn road")
	assert_eq(Journeys.road_words(_quest({"distance_days": 0}, on), on), "", "a job in town")
	var off := H.content_data()
	assert_eq(Journeys.road_words(_quest({"distance_days": 2, "road": "fenn_road"}, off), off), "", "layers off")
