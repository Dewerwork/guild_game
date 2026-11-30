extends GutTest
## Attributes and field skills: what a strong, quick, hardy, clever, wise or
## charming adventurer brings, and what an expert's field skills do. Also
## Hob's knees.

const H := preload("res://tests/helpers.gd")

const TUNED := {
	"attributes.loot_percent_per_strength": 1, "attributes.fit_per_point": 1, "attributes.max_fit": 5,
	"attributes.hardy_at": 15, "attributes.hazard_relief_per_wisdom": 5, "attributes.charisma_per_point": 0.25,
	"field_skills.expert_at": 3,
}


func _scores(scores: Dictionary) -> Dictionary:
	var out := {}
	for name_of: String in scores:
		out[name_of] = {"score": scores[name_of], "growth": 0}
	return {"attributes": out}


func test_strength_brings_back_more_loot() -> void:
	var sim := H.single_quest_sim({"reward": 400}, [H.adventurer("a1", "Fighter", "D", _scores({"strength": 17}))], TUNED)
	var party_id := H.post_and_dispatch(sim, ["a1"], 20)
	H.end_days_until(sim, 4)
	assert_eq(sim.debrief(party_id)["report"]["share"], floori(360.0 * 1.05))


func test_dexterity_helps_with_traps_shown_or_hidden_up_to_a_cap() -> void:
	var nimble := [H.adventurer("a1", "Rogue", "D", _scores({"dexterity": 15})), H.adventurer("a2", "Rogue", "D", _scores({"dexterity": 30}))]
	var shown := H.single_quest_sim({"visible_tags": ["traps"]}, nimble, TUNED)
	assert_eq(shown.debug_fit_preview("q1", ["a1"])["attributes"], 3.0)
	assert_eq(shown.debug_fit_preview("q1", ["a2"])["attributes"], 5.0, "capped")
	var hidden := H.single_quest_sim({"visible_tags": [], "hidden_hazards": ["traps"]}, nimble, TUNED)
	assert_eq(hidden.debug_fit_preview("q1", ["a1"])["attributes"], 3.0)
	var none := H.single_quest_sim({"visible_tags": ["beasts"]}, nimble, TUNED)
	assert_eq(none.debug_fit_preview("q1", ["a1"])["attributes"], 0.0)


func test_intelligence_counts_on_arcane_work_only_for_spellcasters() -> void:
	var sim := H.single_quest_sim({"visible_tags": ["arcane"]}, [
		H.adventurer("a1", "Wizard", "D", _scores({"intelligence": 16})),
		H.adventurer("a2", "Fighter", "D", _scores({"intelligence": 16}))], TUNED)
	assert_eq(sim.debug_fit_preview("q1", ["a1"])["attributes"], 4.0)
	assert_eq(sim.debug_fit_preview("q1", ["a2"])["attributes"], 0.0, "a Fighter does not rate in arcane")


func test_a_hardy_constitution_heals_a_day_faster() -> void:
	var hardy := H.single_quest_sim({}, [H.adventurer("a1", "Fighter", "D", _scores({"constitution": 16}))], TUNED)
	var plain := H.single_quest_sim({}, [H.adventurer("a1", "Fighter", "D")], TUNED)
	for sim: Simulation in [hardy, plain]:
		var party := sim.find_party(H.post_and_dispatch(sim, ["a1"], -10))
		H.end_days_until(sim, party.return_day)
	assert_eq(hardy.find_adventurer("a1").heal_days_left, 2)
	assert_eq(plain.find_adventurer("a1").heal_days_left, 3)


func test_wisdom_takes_something_off_every_hidden_hazard() -> void:
	var sim := H.single_quest_sim({"visible_tags": [], "hidden_hazards": ["arcane"]},
		[H.adventurer("a1", "Cleric", "D", _scores({"wisdom": 16})), H.adventurer("a2", "Cleric", "D")], TUNED)
	assert_eq(sim.debug_fit_preview("q1", ["a1"])["surprise"], -8.0, "20% off")
	assert_eq(sim.debug_fit_preview("q1", ["a2"])["surprise"], -10.0)


func test_charisma_warms_strangers() -> void:
	var tuning := H.brief_tuning(TUNED)
	var a := Adventurer.new()
	a.id = "a"
	var charming := Adventurer.new()
	charming.id = "b"
	charming.attributes = {"charisma": 16}
	assert_eq(Chemistry.feeling(a, charming, tuning), 1.0, "(16 - 12) * 0.25")
	assert_eq(Chemistry.feeling(charming, a, tuning), 0.0)


func test_an_expert_field_skill_halves_a_hidden_hazard_and_wisdom_adds_to_it() -> void:
	var sim := H.single_quest_sim({"visible_tags": [], "hidden_hazards": ["traps"]}, [
		H.adventurer("a1", "Rogue", "D", {"field_skills": {"locks_and_devices": 3}}),
		H.adventurer("a2", "Rogue", "D", {"field_skills": {"locks_and_devices": 2}}),
		H.adventurer("a3", "Cleric", "D", _scores({"wisdom": 16}))], TUNED)
	assert_eq(sim.debug_fit_preview("q1", ["a1"])["surprise"], -5.0)
	assert_eq(sim.debug_fit_preview("q1", ["a2"])["surprise"], -10.0, "2 is not expert")
	assert_almost_eq(float(sim.debug_fit_preview("q1", ["a1", "a3"])["surprise"]), -3.0, 0.0001, "50% and 20%")


func test_every_relieving_field_skill_maps_to_real_tags() -> void:
	var data := GameData.load_default()
	for skill_name: String in FieldSkills.TAGS:
		assert_has(FieldSkills.ALL, skill_name)
		for tag: String in FieldSkills.TAGS[skill_name]:
			assert_has(data.tags, tag)


func test_a_medic_in_the_party_speeds_everyones_healing() -> void:
	var sim := H.single_quest_sim({}, [
		H.adventurer("a1", "Cleric", "D", {"field_skills": {"medicine": 3}}), H.adventurer("a2", "Fighter", "D")], TUNED)
	var party := sim.find_party(H.post_and_dispatch(sim, ["a1", "a2"], 20))
	party.fates = {"a1": Outcome.FATE_NONE, "a2": Outcome.FATE_BADLY_HURT}
	H.end_days_until(sim, party.return_day)
	assert_eq(sim.find_adventurer("a2").heal_days_left, 6)


func test_hobs_knees_slow_long_trips_and_he_comes_back_sore() -> void:
	var knees := {"trip_penalty": {"from_distance": 3, "extra_days": 1, "comes_back": "hurt"}}
	var far := H.single_quest_sim({"distance_days": 3}, [H.adventurer("a1", "Ranger", "C", knees)])
	var far_plain := H.single_quest_sim({"distance_days": 3}, [H.adventurer("a1", "Ranger", "C")])
	var near := H.single_quest_sim({"distance_days": 2}, [H.adventurer("a1", "Ranger", "C", knees)])
	var hob := far.find_party(H.post_and_dispatch(far, ["a1"], 20))
	var plain := far_plain.find_party(H.post_and_dispatch(far_plain, ["a1"], 20))
	var short := near.find_party(H.post_and_dispatch(near, ["a1"], 20))
	assert_eq(hob.fates["a1"], Outcome.FATE_HURT)
	assert_eq(hob.return_day, plain.return_day + 2, "a day for his knees, a day for coming back hurt")
	assert_eq(short.fates["a1"], Outcome.FATE_NONE, "a short trip is fine")
