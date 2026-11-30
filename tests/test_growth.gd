extends GutTest
## Growth: experience from debriefs, rank-ups up to potential, milestones,
## attributes, and rank tests that go stale.

const H := preload("res://tests/helpers.gd")

const GROWING := {"growth.xp_completed": 20, "growth.xp_failed": 8}


func _grower(id: String, rank: String, fields: Dictionary = {}) -> Dictionary:
	var out := {"potential": "B", "growth": "steady"}
	out.merge(fields, true)
	return H.adventurer(id, "Fighter", rank, out)


## Sends the party on q1 with the given margin and debriefs it. Returns the report.
func _quest(sim: Simulation, ids: Array, margin: int = 20) -> Dictionary:
	var party_id := H.post_and_dispatch(sim, ids, margin)
	H.end_days_until(sim, sim.find_party(party_id).return_day)
	return sim.debrief(party_id)["report"]


func test_experience_depends_on_outcome_rank_gap_and_growth_speed() -> void:
	var tuning := H.brief_tuning(GROWING)
	var steady := Adventurer.new()
	steady.true_rank = 4
	assert_eq(Growth.base_xp(steady, 4, true, tuning), 20.0)
	assert_eq(Growth.base_xp(steady, 5, true, tuning), 30.0, "a rank above counts half again")
	assert_eq(Growth.base_xp(steady, 3, true, tuning), 10.0)
	assert_eq(Growth.base_xp(steady, 4, false, tuning), 8.0)
	assert_eq(Growth.base_xp(steady, 1, true, tuning), 5.0, "never below a quarter")
	var fast := Adventurer.new()
	fast.true_rank = 4
	fast.growth_speed = "fast"
	assert_eq(Growth.base_xp(fast, 4, true, tuning), 30.0)


func test_a_debrief_gives_survivors_experience_and_a_mentor_helps_partners() -> void:
	var sim := H.single_quest_sim({}, [
		_grower("a1", "D", {"talents": ["mentor"]}), _grower("a2", "D"), _grower("a3", "D", {"talents": ["quick_study"]})], GROWING)
	_quest(sim, ["a1", "a2", "a3"])
	assert_eq(sim.find_adventurer("a1").xp, 20, "the mentor learns as usual")
	assert_eq(sim.find_adventurer("a2").xp, 25, "a partner learns a quarter more")
	assert_eq(sim.find_adventurer("a3").xp, 35, "quick study and the mentor: 20 * 1.75")


func test_enough_experience_lifts_the_true_rank_and_the_surplus_carries_over() -> void:
	var sim := H.single_quest_sim({"true_rank": "F", "claimed_rank": "F"}, [_grower("a1", "F")],
		{"growth.xp_completed": 120})
	_quest(sim, ["a1"])
	var adventurer := sim.find_adventurer("a1")
	assert_eq(sim.data.rank_letter(adventurer.true_rank), "E")
	assert_eq(adventurer.xp, 20)
	assert_eq(sim.data.rank_letter(adventurer.rank_on_file), "F", "the file does not change by itself")


func test_nobody_grows_past_their_potential() -> void:
	var sim := H.single_quest_sim({"true_rank": "F", "claimed_rank": "F"}, [_grower("a1", "F", {"potential": "E"})],
		{"growth.xp_completed": 400})
	_quest(sim, ["a1"])
	var adventurer := sim.find_adventurer("a1")
	assert_eq(sim.data.rank_letter(adventurer.true_rank), "E")
	assert_eq(adventurer.xp, 0, "nothing banked past the ceiling")


func test_the_starting_six_never_grow() -> void:
	var data := H.content_data()
	for def: Dictionary in data.adventurers:
		if int(def["arrives_day"]) == 0:
			var adventurer := Adventurer.from_def(def, data)
			assert_eq(adventurer.potential, adventurer.true_rank, str(def["id"]))


func test_a_rank_up_applies_its_milestone() -> void:
	var milestones := {"E": {
		"skills": {"heavy_combat": 2, "beasts": 0},
		"talents": ["pack_mule"],
		"temperament": {"ambition": 70},
		"voice": {"failure": ["My fault, but I'll be quicker."]},
		"dreads_remove": ["undead"],
		"when_filed": {"class": "Monk", "temperament": {"discipline": 90}},
	}}
	var sim := H.single_quest_sim({"true_rank": "F", "claimed_rank": "F"}, [
		_grower("a1", "F", {"milestone_effects": milestones, "dreads": ["undead"], "skills": {"heavy_combat": 1, "beasts": 1}})],
		{"growth.xp_completed": 100})
	_quest(sim, ["a1"])
	var adventurer := sim.find_adventurer("a1")
	assert_eq(adventurer.skill("heavy_combat"), 2)
	assert_eq(adventurer.skill("beasts"), 1, "a milestone never lowers a skill")
	assert_has(adventurer.talent_ids(), "pack_mule")
	assert_eq(adventurer.temperament("ambition", sim.tuning), 70)
	assert_eq(adventurer.voice_lines("failure"), ["My fault, but I'll be quicker."])
	assert_false(adventurer.dreads.has("undead"))
	assert_eq(adventurer.temperament("discipline", sim.tuning), 50, "filed as a Fighter, not a Monk")
	var shared: Dictionary = sim.data.adventurer_def("a1")
	assert_false(shared.has("temperament"), "the shared sheet is never written to")


func test_a_class_milestone_applies_only_if_filed_in_that_class() -> void:
	var milestones := {"E": {"when_filed": {"class": "Fighter", "temperament": {"discipline": 90}}}}
	var sim := H.single_quest_sim({"true_rank": "F", "claimed_rank": "F"}, [_grower("a1", "F", {"milestone_effects": milestones})],
		{"growth.xp_completed": 100})
	_quest(sim, ["a1"])
	assert_eq(sim.find_adventurer("a1").temperament("discipline", sim.tuning), 90)


func test_attributes_grow_by_their_chance_the_same_way_every_time() -> void:
	var attributes := {"strength": {"score": 12, "growth": 100}, "wisdom": {"score": 12, "growth": 0}}
	var runs: Array[Dictionary] = []
	for i: int in range(2):
		var sim := H.single_quest_sim({"true_rank": "F", "claimed_rank": "F"}, [_grower("a1", "F", {"attributes": attributes})],
			{"growth.xp_completed": 100})
		_quest(sim, ["a1"])
		runs.append(sim.find_adventurer("a1").attributes)
	assert_eq(runs[0], {"strength": 13, "wisdom": 12})
	assert_eq(runs[0], runs[1])


func test_growing_shows_in_the_debrief_without_naming_the_rank() -> void:
	var sim := H.single_quest_sim({"true_rank": "F", "claimed_rank": "F"},
		[_grower("a1", "F", {"voice": {"grown": ["That came easier than I thought."]}})], {"growth.xp_completed": 100})
	var report := _quest(sim, ["a1"])
	assert_string_contains(report["text"], "Adventurer a1: “That came easier than I thought.”")


func test_a_rank_test_goes_stale_and_can_be_taken_again_another_day() -> void:
	var sim := H.single_quest_sim({"true_rank": "F", "claimed_rank": "F"}, [_grower("a1", "F")], {"growth.xp_completed": 100})
	assert_true(sim.rank_test("a1")["ok"])
	assert_false(sim.rank_test("a1")["ok"], "not twice in one day")
	_quest(sim, ["a1"])
	var file := sim.adventurer_view(sim.find_adventurer("a1"))
	assert_eq(file["tested_rank"], "F", "the old result stands")
	assert_eq(file["tested_day"], 1)
	var retest := sim.rank_test("a1")
	assert_true(retest["ok"])
	assert_eq(retest["rank"], "E")
	assert_eq(sim.adventurer_view(sim.find_adventurer("a1"))["tested_day"], sim.calendar.day)


func test_every_cast_milestone_is_valid_and_tamsin_gains_shoulder_to_the_door_at_d() -> void:
	var data := GameData.load_default()
	assert_eq(data.validate(), [] as Array[String])
	var tamsin := Adventurer.from_def(data.adventurer_def("tamsin_ferrow"), data)
	Growth.rank_up(tamsin, 1, data)
	Growth.rank_up(tamsin, 1, data)
	assert_eq(data.rank_letter(tamsin.true_rank), "D")
	assert_has(tamsin.talent_ids(), "shoulder_to_the_door")
	assert_eq(tamsin.skill("heavy_combat"), 2, "from her E milestone")
