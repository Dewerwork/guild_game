extends GutTest
## Fatigue: it rises with days away, falls with rest, and costs by band.

const H := preload("res://tests/helpers.gd")

## The game's fit by band, which the fixture keeps at nothing.
const BANDS_COST := {"fatigue.fit": [0, -2, -5, -10]}


func _sim(overrides: Dictionary = {}) -> Simulation:
	return H.quiet_sim({"distance_days": 3, "work_days": 2}, [H.adventurer("a1", "Fighter", "D"), H.adventurer("a2", "Cleric", "D")], overrides)


func test_it_rises_with_each_day_away() -> void:
	var sim := _sim()
	var party_id := H.post_and_dispatch(sim, ["a1"], 20)
	var party := sim.find_party(party_id)
	H.end_days_until(sim, party.return_day)
	var days := party.return_day - party.depart_day
	assert_eq(sim.find_adventurer("a1").fatigue, days * sim.tuning.get_int("fatigue.per_quest_day"))
	assert_eq(sim.find_adventurer("a2").fatigue, 0, "nobody tires at home")


func test_it_falls_each_day_in_town_and_faster_in_a_bed() -> void:
	var sim := _sim({"requests.follow_base": 100})
	var resting := sim.find_adventurer("a1")
	var abed := sim.find_adventurer("a2")
	resting.fatigue = 70
	abed.fatigue = 70
	var cond := abed.add_condition(sim.data.condition_def("cracked_ribs"), "torso", 1, "own")
	sim.knowledge.file_condition(cond)
	assert_true(sim.treat("a2", int(cond["uid"]), "care")["ok"])
	sim.end_day()
	assert_eq(resting.fatigue, 60)
	assert_eq(abed.fatigue, 50)


func test_the_bands_and_the_words_on_the_file() -> void:
	var sim := _sim()
	var adventurer := sim.find_adventurer("a1")
	var expected := {0: "Rested", 29: "Rested", 30: "Tired", 59: "Tired", 60: "Worn out", 79: "Worn out", 80: "Exhausted", 100: "Exhausted"}
	for amount: int in expected:
		adventurer.fatigue = amount
		assert_eq(sim.adventurer_view(adventurer)["fatigue"], expected[amount], "fatigue %d" % amount)


func test_each_band_costs_fit() -> void:
	var sim := _sim(BANDS_COST)
	H.post(sim, "q1", "D")
	var adventurer := sim.find_adventurer("a1")
	var rested := int(sim.debug_fit_preview("q1", ["a1"])["fit"])
	for case: Array in [[30, -2], [60, -5], [80, -10]]:
		adventurer.fatigue = int(case[0])
		assert_eq(int(sim.debug_fit_preview("q1", ["a1"])["fit"]), rested + int(case[1]), "fatigue %d" % case[0])


func test_exhausted_they_lose_heart_each_day_and_refuse_sooner() -> void:
	var sim := _sim({"fatigue.exhausted_morale": -1, "fatigue.exhausted_refusal_morale": 15})
	H.post(sim, "q1", "D")
	var adventurer := sim.find_adventurer("a1")
	adventurer.morale = sim.tuning.get_int("refusal.morale_at") + 10
	adventurer.morale_base = adventurer.morale
	assert_eq(sim._refusal_line(adventurer, sim.quests["q1"]), "", "rested, they go")
	adventurer.fatigue = 100
	assert_ne(sim._refusal_line(adventurer, sim.quests["q1"]), "", "exhausted, they will not")
	var morale := adventurer.morale
	sim.end_day()
	assert_eq(adventurer.morale, morale - 1, "a day exhausted costs a point")


func test_a_worn_out_member_is_likelier_to_be_the_one_hurt() -> void:
	var ids: Array[String] = ["a1", "a2"]
	var tier := {"harm": "one_hurt"}
	var hits := 0
	for i: int in range(200):
		var rng := RandomNumberGenerator.new()
		rng.seed = i
		if Outcome.roll_harm(ids, tier, rng, {"a1": 100, "a2": 300})["a2"] == Outcome.FATE_HURT:
			hits += 1
	assert_between(hits, 130, 170, "about three in four")


func test_even_weights_draw_exactly_as_no_weights_did() -> void:
	var ids: Array[String] = ["a1", "a2", "a3"]
	for i: int in range(20):
		var plain := RandomNumberGenerator.new()
		var weighed := RandomNumberGenerator.new()
		plain.seed = i
		weighed.seed = i
		var a := Outcome.roll_harm(ids, {"harm": "one_hurt"}, plain)
		var b := Outcome.roll_harm(ids, {"harm": "one_hurt"}, weighed, {"a1": 100, "a2": 100, "a3": 100})
		assert_eq(a, b)
		assert_eq(plain.state, weighed.state)
