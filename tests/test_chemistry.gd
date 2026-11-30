extends GutTest
## Chemistry: how well people work together, and what it does to the fit.

const H := preload("res://tests/helpers.gd")


func _person(id: String, sheet: Dictionary = {}) -> Adventurer:
	var adventurer := Adventurer.new()
	adventurer.id = id
	adventurer.sheet = sheet
	return adventurer


func _tuning(overrides: Dictionary = {}) -> Tuning:
	return H.brief_tuning(overrides)


func test_a_pair_averages_how_each_feels_about_the_other() -> void:
	var a := _person("a", {"chemistry": {"b": 10}})
	var b := _person("b", {"chemistry": {"a": 4}})
	assert_eq(Chemistry.pair(a, b, Talents.empty(), _tuning()), 7.0)
	assert_eq(Chemistry.pair(b, a, Talents.empty(), _tuning()), 7.0, "the same either way round")


func test_strangers_get_on_by_their_sociability() -> void:
	var a := _person("a", {"temperament": {"sociability": 80}})
	var b := _person("b", {"temperament": {"sociability": 60}})
	assert_eq(Chemistry.feeling(a, b, _tuning()), 2.0, "(80 + 60) / 2 - 50, over 10")
	var plain := _person("c")
	var other := _person("d")
	assert_eq(Chemistry.pair(plain, other, Talents.empty(), _tuning()), 0.0, "no temperament means neutral")


func test_party_cohesion_is_the_average_over_every_pair() -> void:
	var a := _person("a", {"chemistry": {"b": 10, "c": -2}})
	var b := _person("b", {"chemistry": {"a": 10, "c": 0}})
	var c := _person("c", {"chemistry": {"a": -2, "b": 0}})
	var members: Array[Adventurer] = [a, b, c]
	assert_eq(Chemistry.party_cohesion(members, Talents.empty(), _tuning()), (10.0 - 2.0 + 0.0) / 3.0)
	var alone: Array[Adventurer] = [a]
	assert_eq(Chemistry.party_cohesion(alone, Talents.empty(), _tuning()), 0.0)


func test_finishing_a_quest_together_moves_liking_and_stared_at_doubles_it() -> void:
	var sim := H.quiet_sim({"party_size": 3}, [
		H.adventurer("a", "Fighter", "D", {"chemistry": {"b": -4, "c": -4}}),
		H.adventurer("b", "Cleric", "D", {"chemistry": {"a": -4, "c": 0}}),
		H.adventurer("c", "Rogue", "D", {"chemistry": {"a": -4, "b": 0}, "talents": ["stared_at"]}),
	])
	H.post(sim, "q1", "D", 3)
	H.force_margin(sim, "q1", ["a", "b", "c"], 20)
	var party_id := int(sim.dispatch("q1", ["a", "b", "c"])["party_id"])
	H.end_days_until(sim, sim.find_party(party_id).return_day)
	sim.debrief(party_id)
	var a := sim.find_adventurer("a")
	assert_eq(int(a.relations["b"]["liking"]), -40 + 3, "a clean success: +3 liking")
	assert_eq(int(a.relations["c"]["liking"]), -40 + 6, "twice as fast toward someone Stared at")
	assert_almost_eq(Chemistry.feeling(a, sim.find_adventurer("b"), sim.tuning), -3.7, 0.001, "and the fit reads it on the old scale")


func test_patter_suits_sociable_partners_and_grates_on_quiet_ones() -> void:
	var data := H.custom_data([], [])
	var ivo := _person("ivo", {"talents": ["patter"], "temperament": {"sociability": 50}})
	var chatty := _person("c", {"temperament": {"sociability": 50 + 30}})
	var quiet := _person("q", {"temperament": {"sociability": 50 - 20}})
	var members: Array[Adventurer] = [ivo, chatty, quiet]
	var combined := Talents.combine(members, data)
	var tuning := _tuning()
	assert_eq(Chemistry.talent_adjustment(ivo, chatty, combined, tuning), 3.0)
	assert_eq(Chemistry.talent_adjustment(ivo, quiet, combined, tuning), -2.0)


func test_cohesion_counts_in_the_fit_up_to_its_limit() -> void:
	var data := H.custom_data([], [], {"fit.per_cohesion_point": 0.5, "fit.cohesion_limit": 10})
	var members: Array[Dictionary] = [{"class": "Cleric", "rank": 4, "hurt": false}]
	var quest := {"true_rank": 4, "party_size": 1, "visible_tags": [], "hidden_hazards": []}
	assert_eq(Fit.breakdown(members, quest, data, {"cohesion": 8.0})["cohesion"], 4.0)
	assert_eq(Fit.breakdown(members, quest, data, {"cohesion": -40.0})["cohesion"], -10.0)


func test_finishing_a_quest_together_is_remembered() -> void:
	var sim := H.single_quest_sim({}, [H.adventurer("a1", "Cleric", "D"), H.adventurer("a2", "Cleric", "D")])
	var party_id := H.post_and_dispatch(sim, ["a1", "a2"], 20)
	H.end_days_until(sim, 4)
	sim.debrief(party_id)
	assert_eq(sim.quests_together, {Chemistry.pair_key("a1", "a2"): 1})


func test_tamsin_and_maren_work_well_together() -> void:
	var data := GameData.load_default()
	var tamsin := Adventurer.from_def(data.adventurer_def("tamsin_ferrow"), data)
	var maren := Adventurer.from_def(data.adventurer_def("maren_voss"), data)
	var hal := Adventurer.from_def(data.adventurer_def("hal_dray"), data)
	assert_eq(Chemistry.pair(tamsin, maren, Talents.empty(), data.tuning), 8.0, "10 and 6")
	assert_eq(Chemistry.pair(tamsin, hal, Talents.empty(), data.tuning), -4.0, "-4 both ways")
