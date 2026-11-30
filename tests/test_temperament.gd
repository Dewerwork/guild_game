extends GutTest
## Temperament: courage, discipline, empathy and honesty at work.

const H := preload("res://tests/helpers.gd")


func _brave(courage: int) -> Dictionary:
	return {"temperament": {"courage": courage}}


func test_a_brave_party_presses_on_from_a_retreat_and_pays_for_it() -> void:
	var sim := H.single_quest_sim({}, [H.adventurer("a1", "Fighter", "D", _brave(100))],
		{"temperament.press_on_percent_per_point": 100})
	var party_id := H.post_and_dispatch(sim, ["a1"], -10)
	var party := sim.find_party(party_id)
	assert_eq(str(party.tier["id"]), "costly_success", "pressed on")
	assert_eq(party.pressed_on_by, "a1")
	assert_eq(party.fates["a1"], Outcome.FATE_BADLY_HURT, "and came back badly hurt")
	H.end_days_until(sim, party.return_day)
	var report: Dictionary = sim.debrief(party_id)["report"]
	assert_string_contains(report["text"], "Adventurer a1 wouldn't hear of it")
	assert_eq(report["result"], "completed")


func test_nobody_presses_on_without_the_courage_or_the_tuning() -> void:
	var timid := H.single_quest_sim({}, [H.adventurer("a1", "Fighter", "D", _brave(50))],
		{"temperament.press_on_percent_per_point": 100})
	assert_eq(str(timid.find_party(H.post_and_dispatch(timid, ["a1"], -10)).tier["id"]), "retreat")
	var off := H.single_quest_sim({}, [H.adventurer("a1", "Fighter", "D", _brave(100))])
	assert_eq(str(off.find_party(H.post_and_dispatch(off, ["a1"], -10)).tier["id"]), "retreat")


func test_pressing_on_never_moves_the_main_rolls() -> void:
	var sim := H.single_quest_sim({}, [H.adventurer("a1", "Fighter", "D", _brave(100))],
		{"temperament.press_on_percent_per_point": 100})
	var other := H.single_quest_sim({}, [H.adventurer("a1", "Fighter", "D", _brave(50))],
		{"temperament.press_on_percent_per_point": 100})
	H.post_and_dispatch(sim, ["a1"], -10)
	H.post_and_dispatch(other, ["a1"], -10)
	assert_eq(sim.rng.state, other.rng.state)


func test_an_undisciplined_member_costs_fit_on_a_long_job() -> void:
	var sheet := {"temperament": {"discipline": 30}}
	var overrides := {"fit.per_undisciplined_member_long_job": -5}
	var long := H.single_quest_sim({"work_days": 3}, [H.adventurer("a1", "Monk", "D", sheet)], overrides)
	var short := H.single_quest_sim({"work_days": 2}, [H.adventurer("a1", "Monk", "D", sheet)], overrides)
	assert_eq(long.debug_fit_preview("q1", ["a1"])["discipline"], -5.0)
	assert_eq(short.debug_fit_preview("q1", ["a1"])["discipline"], 0.0)


func test_empathy_scales_how_hard_a_friends_injury_hits_by_default() -> void:
	var defaults := {"party_member_hurt": {"morale": -4}}
	var options := {"empathy": 100, "empathy_norm": 50}
	var soft := Adventurer.new()
	soft.morale = 50
	Reactions.fire(soft, "party_member_hurt", defaults, options)
	assert_eq(soft.morale, 42, "twice as hard at empathy 100")
	var own := Adventurer.new()
	own.morale = 50
	own.sheet = {"reactions": {"party_member_hurt": {"morale": -4}}}
	Reactions.fire(own, "party_member_hurt", defaults, options)
	assert_eq(own.morale, 46, "a sheet's own number is used as written")


func test_a_party_with_nobody_honest_keeps_quiet_about_hidden_hazards() -> void:
	var overrides := {"temperament.honest_at": 50}
	var quest := {"hidden_hazards": ["arcane"]}
	var liars := H.single_quest_sim(quest, [H.adventurer("a1", "Bard", "D", {"temperament": {"honesty": 30}})], overrides)
	var honest := H.single_quest_sim(quest, [H.adventurer("a1", "Bard", "D", {"temperament": {"honesty": 80}})], overrides)
	for sim: Simulation in [liars, honest]:
		var party_id := H.post_and_dispatch(sim, ["a1"], 20)
		H.end_days_until(sim, sim.find_party(party_id).return_day)
		sim.debrief(party_id)
		assert_false((sim.quests["q1"] as Quest).hazards_reported, "nothing is reported until asked")
		H.ask(sim, party_id, ["ask_rank", "ask_hazards"])
	var quiet: Dictionary = liars.conversation_view(Simulation.debrief_key(1))["sheet"]
	assert_eq(quiet["hidden_hazards"], [])
	assert_false(H.said(liars, 1).contains("magic"), "no word of the magic")
	assert_eq(quiet["true_rank"], "D", "the true rank still comes out")
	assert_false((liars.quests["q1"] as Quest).hazards_reported)
	var spoken: Dictionary = honest.conversation_view(Simulation.debrief_key(1))["sheet"]
	assert_eq(spoken["hidden_hazards"], ["Arcane"])
	assert_true((honest.quests["q1"] as Quest).hazards_reported)


func test_an_unreported_hazard_stays_off_the_slip() -> void:
	var sim := H.single_quest_sim({"hidden_hazards": ["arcane"]},
		[H.adventurer("a1", "Bard", "D", {"temperament": {"honesty": 30}})], {"temperament.honest_at": 50})
	var party_id := H.post_and_dispatch(sim, ["a1"], -10)
	H.end_days_until(sim, sim.find_party(party_id).return_day)
	sim.debrief(party_id)
	assert_false(sim.view()["board"][0].has("true_rank"), "nothing on the slip until they are asked")
	H.ask(sim, party_id, ["ask_rank", "ask_hazards"])
	var slip: Dictionary = sim.view()["board"][0]
	assert_eq(slip["true_rank"], "D")
	assert_eq(slip["hidden_hazards"], [])
	assert_false(slip["hazards_reported"])
