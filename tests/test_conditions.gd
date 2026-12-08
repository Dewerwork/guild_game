extends GutTest
## Named conditions: what fates become, what they cost, how they heal, and
## how they get worse.

const H := preload("res://tests/helpers.gd")

## Fates give named conditions, as in the game. Requests always followed.
const NAMED := {"conditions.named": 1, "requests.follow_base": 100}


func _sim(fields: Dictionary = {}, overrides: Dictionary = {}, extras: Dictionary = {}) -> Simulation:
	var all := NAMED.duplicate()
	all.merge(overrides, true)
	return H.quiet_sim(fields, [H.adventurer("a1", "Fighter", "D")], all, extras)


## Gives an adventurer a condition, known unless told otherwise.
static func give(sim: Simulation, adventurer_id: String, cond_id: String, known: bool = true) -> Dictionary:
	var adventurer := sim.find_adventurer(adventurer_id)
	var def := sim.data.condition_def(cond_id)
	var cond := adventurer.add_condition(def, str((def["places"] as Array)[0]), sim.calendar.day, "own")
	sim.knowledge.set_condition_filed(cond, known)
	cond["aware"] = true
	sim.changed()  # changed directly, not by an action: tell the view cache
	return cond


## The game's conditions, with one entry changed.
static func conditions_with(cond_id: String, changes: Dictionary) -> Dictionary:
	var doc: Dictionary = GameData.read_json("res://data/conditions.json")
	for def: Dictionary in doc["conditions"]:
		if def["id"] == cond_id:
			def.merge(changes, true)
	return doc


func test_a_hurt_fate_becomes_a_named_condition_chosen_by_the_quests_tags() -> void:
	var sim := _sim({"visible_tags": ["heavy_combat"]})
	var party_id := H.post_and_dispatch(sim, ["a1"], 5)
	assert_eq(sim.find_party(party_id).fates["a1"], Outcome.FATE_HURT)
	H.end_days_until(sim, sim.find_party(party_id).return_day)
	var conditions := sim.find_adventurer("a1").conditions
	assert_eq(conditions.size(), 1)
	var def := sim.data.condition_def(str(conditions[0]["id"]))
	assert_true((def["from"]["tags"] as Array).has("heavy_combat"), "%s comes from heavy combat" % def["id"])
	assert_true((def["from"]["fates"] as Array).has("hurt"))
	assert_between(int(conditions[0]["severity"]), 1, 2)
	assert_eq(conditions[0]["source"], "quest:%d" % party_id)


func test_a_badly_hurt_fate_gives_a_serious_condition_that_bars_going_out() -> void:
	var sim := _sim({"visible_tags": ["beasts"]}, {"tiers.4.death_chance_percent": 0})
	var party_id := H.post_and_dispatch(sim, ["a1"], -30)
	H.end_days_until(sim, sim.find_party(party_id).return_day)
	sim.debrief(party_id)
	var adventurer := sim.find_adventurer("a1")
	assert_eq(adventurer.condition, Adventurer.Condition.BADLY_HURT)
	assert_eq(int(adventurer.conditions[0]["severity"]), 3)
	assert_false(adventurer.is_available())


func test_with_named_conditions_off_a_fate_gives_the_general_hurt_as_before() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D")])
	var party_id := H.post_and_dispatch(sim, ["a1"], 5)
	H.end_days_until(sim, sim.find_party(party_id).return_day)
	assert_eq(sim.find_adventurer("a1").conditions[0]["id"], "hurt")


func test_severities_map_to_the_old_three_and_lasting_harm_does_not_count() -> void:
	var sim := _sim()
	var adventurer := sim.find_adventurer("a1")
	give(sim, "a1", "old_knees")
	assert_eq(adventurer.condition, Adventurer.Condition.HEALTHY, "lasting harm is not an injury")
	give(sim, "a1", "cracked_ribs")
	assert_eq(adventurer.condition, Adventurer.Condition.HURT, "severity 2")
	give(sim, "a1", "broken_arm")
	assert_eq(adventurer.condition, Adventurer.Condition.BADLY_HURT, "severity 3")
	assert_eq(adventurer.heal_days_left, 14, "the slowest to heal")


func test_effects_reach_fit_attributes_and_skills() -> void:
	var sim := _sim({"visible_tags": ["heavy_combat"]})
	H.post(sim, "q1", "D")
	var adventurer := sim.find_adventurer("a1")
	var healthy := int(sim.debug_fit_preview("q1", ["a1"])["fit"])
	var constitution := adventurer.attribute("constitution", sim.tuning)
	assert_eq(adventurer.skill("heavy_combat"), 1)
	give(sim, "a1", "cracked_ribs")
	assert_eq(adventurer.attribute("constitution", sim.tuning), constitution - 2)
	assert_eq(adventurer.skill("heavy_combat"), 0)
	assert_lt(int(sim.debug_fit_preview("q1", ["a1"])["fit"]), healthy - 5,
		"five off for the ribs, and more for the lost skill")


func test_conditions_heal_in_town_and_lasting_harm_and_losses_never_do() -> void:
	var sim := _sim()
	var adventurer := sim.find_adventurer("a1")
	give(sim, "a1", "concussion")
	give(sim, "a1", "old_knees")
	give(sim, "a1", "lost_fingers")
	H.end_days(sim, 3)
	assert_eq(adventurer.conditions.size(), 3, "a concussion takes four days")
	sim.end_day()
	var left: Array[String] = []
	for cond: Dictionary in adventurer.conditions:
		left.append(str(cond["id"]))
	assert_eq(left, ["old_knees", "lost_fingers"] as Array[String])
	H.end_days(sim, 20)
	assert_eq(adventurer.conditions.size(), 2)


func test_the_old_calls_still_work() -> void:
	var sim := _sim()
	var adventurer := sim.find_adventurer("a1")
	adventurer.injure(Adventurer.Condition.BADLY_HURT, sim.tuning, "", 0, sim.knowledge)
	assert_eq(adventurer.condition, Adventurer.Condition.BADLY_HURT)
	assert_eq(adventurer.heal_days_left, 7)
	assert_true(sim.knowledge.knows_condition(adventurer.conditions[0]), "a general injury is known")
	assert_true(adventurer.injure(Adventurer.Condition.HURT, sim.tuning).is_empty(), "lighter never replaces worse")
	assert_eq(adventurer.conditions.size(), 1)


func test_turning_fates_into_conditions_never_moves_the_main_rolls() -> void:
	var states: Array[int] = []
	for named: int in [0, 1]:
		var sim := H.quiet_sim({"visible_tags": ["heavy_combat"]}, [H.adventurer("a1", "Fighter", "D")],
			{"conditions.named": named, "conditions.loss_percent": 100, "conditions.mind_after_death_percent": 100})
		var party_id := H.post_and_dispatch(sim, ["a1"], -30)
		H.end_days_until(sim, sim.find_party(party_id).return_day + 2)
		states.append(sim.rng.state)
	assert_eq(states[0], states[1])


func test_a_badly_hurt_fate_can_cost_a_limb_and_undead_can_leave_grave_cold() -> void:
	var sim := _sim({"visible_tags": ["undead", "heavy_combat"]},
		{"tiers.4.death_chance_percent": 0, "conditions.loss_percent": 100, "conditions.grave_cold_percent": 100})
	var party_id := H.post_and_dispatch(sim, ["a1"], -30)
	H.end_days_until(sim, sim.find_party(party_id).return_day)
	var kinds: Array[String] = []
	for cond: Dictionary in sim.find_adventurer("a1").conditions:
		kinds.append(str(cond["kind"]))
		if cond["id"] == "grave_cold":
			assert_false(cond["aware"], "nobody feels grave-cold")
			assert_false(sim.knowledge.knows_condition(cond))
	assert_true(kinds.has("loss"))
	assert_true(kinds.has("magical"))


func test_a_death_can_leave_the_survivors_with_a_hurt_of_the_mind_nobody_admits() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Rogue", "F"), H.adventurer("a2", "Wizard", "F")],
		{"conditions.named": 1, "conditions.mind_after_death_percent": 100})
	var party_id := H.post_and_dispatch(sim, ["a1", "a2"], -50)
	var party := sim.find_party(party_id)
	H.end_days_until(sim, party.return_day)
	var survivor := sim.find_adventurer(party.survivor_ids()[0])
	var minds := survivor.conditions.filter(func(cond: Dictionary) -> bool: return cond["kind"] == "mind")
	assert_eq(minds.size(), 1)
	assert_false(sim.knowledge.knows_condition(minds[0]))


func test_an_untreated_condition_gets_worse_on_its_own_generator() -> void:
	var sim := _sim({}, {}, {"conditions": conditions_with("cracked_ribs", {"untreated": {"after_days": 4, "chance_percent": 100, "becomes": "punctured_lung"}})})
	var cond := give(sim, "a1", "cracked_ribs")
	H.end_days(sim, 3)
	assert_eq(cond["id"], "cracked_ribs")
	sim.end_day()
	assert_eq(cond["id"], "punctured_lung", "worse after four days untreated")
	assert_true(sim.find_adventurer("a1").is_barred(sim.knowledge))
	assert_true(sim.day_log.any(func(line: String) -> bool: return line.contains("has got worse")))
	var quiet := _sim()
	H.end_days(quiet, 4)
	assert_eq(sim.rng.state, quiet.rng.state, "worsening never draws from the main generator")


func test_a_treated_condition_does_not_get_worse() -> void:
	var sim := _sim({}, {}, {"conditions": conditions_with("cracked_ribs", {"untreated": {"after_days": 1, "chance_percent": 100, "becomes": "punctured_lung"}})})
	var cond := give(sim, "a1", "cracked_ribs")
	assert_true(sim.treat("a1", int(cond["uid"]), "rest")["ok"])
	H.end_days(sim, 3)
	assert_eq(cond["id"], "cracked_ribs")


func test_a_grave_condition_left_untreated_can_kill_in_town() -> void:
	var sim := _sim({}, {"conditions.grave_untreated_death_percent": 100})
	give(sim, "a1", "septic_wound")
	H.end_days(sim, 2)
	var adventurer := sim.find_adventurer("a1")
	assert_false(adventurer.alive)
	assert_false(adventurer.on_roster)
	assert_eq(sim.deaths_seen.size(), 1)
	var notices := sim.take_notices().filter(func(notice: Dictionary) -> bool: return notice["type"] == "died_in_town")
	assert_eq(notices.size(), 1)
	assert_eq(notices[0]["cause"], "wound gone bad (torso)")
