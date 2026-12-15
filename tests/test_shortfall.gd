extends GutTest
## A short line's risk and its stake, stage K1 (docs/design/dispatch-puzzle-build-brief.md,
## 6.2 and 6.3): the chance table and its cap, a roll of each line's own,
## what each stake costs when its roll fails, the trip's tier from the
## stakes, and a claim resolved from the truth at dispatch.

const H := preload("res://tests/helpers.gd")
const PUZZLE := {"resolution.puzzle": true, "resolution.layers": true}
## Every short line fails.
const ALWAYS := {"shortfall.percent_per_level": 100, "shortfall.cap_percent": 100}

var _data: GameData


func before_all() -> void:
	_data = H.content_data()


func _covered(short: int, gap: bool = false, stake: String = "job", tag: String = "beasts") -> Dictionary:
	var line := Puzzle.line(tag, 3, "best", stake, "main")
	line["short"] = short
	line["gap"] = gap
	return line


func _ctx(data: GameData, party_id: int = 1) -> Dictionary:
	return {"seed": 7, "party_id": party_id, "data": data}


# --- The chance -----------------------------------------------------------------------


func test_each_level_short_adds_a_twelfth_up_to_a_quarter() -> void:
	var tuning := _data.tuning
	assert_eq(Shortfall.chance(_covered(0), tuning), 0.0, "a covered line cannot fail")
	assert_almost_eq(Shortfall.chance(_covered(1), tuning), 8.33, 0.001)
	assert_almost_eq(Shortfall.chance(_covered(2), tuning), 16.66, 0.001)
	assert_almost_eq(Shortfall.chance(_covered(3), tuning), 24.99, 0.001)
	assert_eq(Shortfall.chance(_covered(4), tuning), 25.0, "the cap")
	assert_eq(Shortfall.chance(_covered(6), tuning), 25.0)


func test_a_gap_is_at_the_cap() -> void:
	assert_eq(Shortfall.chance(_covered(3, true), _data.tuning), 25.0)


# --- The roll -------------------------------------------------------------------------


func test_a_covered_line_is_not_rolled() -> void:
	var rolled := Shortfall.roll(_covered(0), _ctx(_data))
	assert_eq(float(rolled["roll"]), -1.0)
	assert_false(bool(rolled["failed"]))


func test_each_line_rolls_from_a_generator_of_its_own() -> void:
	var once := Shortfall.roll(_covered(1), _ctx(_data))
	assert_eq(float(Shortfall.roll(_covered(1), _ctx(_data))["roll"]), float(once["roll"]), "the same line rolls the same")
	assert_eq(float(Shortfall.roll(_covered(2), _ctx(_data))["roll"]), float(once["roll"]),
		"how short it is changes the chance, not the roll")
	assert_ne(float(Shortfall.roll(_covered(1, false, "job", "undead"), _ctx(_data))["roll"]), float(once["roll"]))
	assert_ne(float(Shortfall.roll(_covered(1), _ctx(_data, 2))["roll"]), float(once["roll"]))
	assert_ne(float(Shortfall.roll(_covered(1), _ctx(_data), 1)["roll"]), float(once["roll"]),
		"a tag met twice in a layer rolls twice")


func test_a_roll_under_the_chance_fails() -> void:
	var data := H.content_data(ALWAYS)
	assert_true(bool(Shortfall.roll(_covered(1), _ctx(data))["failed"]))
	var never := H.content_data({"shortfall.percent_per_level": 0, "shortfall.cap_percent": 0})
	assert_false(bool(Shortfall.roll(_covered(3, true), _ctx(never))["failed"]))


func test_about_one_line_in_twelve_fails_one_level_short() -> void:
	var failed := 0
	for party_id: int in range(1, 1201):
		if bool(Shortfall.roll(_covered(1), _ctx(_data, party_id))["failed"]):
			failed += 1
	assert_between(failed, 70, 130, "8.33% of 1200 is 100")


# --- What a failed line costs ------------------------------------------------------------


func test_each_stake_adds_to_the_layer_cost() -> void:
	var rolled: Array[Dictionary] = []
	for stake: String in Puzzle.STAKES:
		var line := _covered(1, stake == "blood", stake)
		line["failed"] = true
		rolled.append(line)
	var passed := _covered(1, false, "time")
	passed["failed"] = false
	rolled.append(passed)
	var cost := Shortfall.costs(rolled, _data.tuning)
	assert_eq(int(cost["failed"]), 4)
	assert_eq(int(cost["days"]), _data.tuning.get_int("stake.time_days"), "a line that passed costs nothing")
	assert_eq(int(cost["rewards"]), 1)
	assert_eq((cost["blood"] as Array).size(), 1)
	assert_true(bool(cost["blood"][0]["gap"]))
	assert_true(bool(cost["job"]))
	assert_true(Shortfall.failed(cost))


func test_blood_hurts_one_member() -> void:
	var ids: Array[String] = ["a", "b", "c"]
	var harm := Shortfall.blood_harm([{"gap": false, "tag": "beasts"}], ids, {}, _rng(), _data.tuning)
	var struck := harm.values().filter(func(fate: Variant) -> bool: return str(fate) != Outcome.FATE_NONE)
	assert_eq(struck, [Outcome.FATE_HURT])


func test_blood_on_a_gap_hurts_badly_and_may_kill() -> void:
	var ids: Array[String] = ["a"]
	var lives := H.content_data({"stake.gap_death_percent": 0})
	assert_eq(str(Shortfall.blood_harm([{"gap": true, "tag": "x"}], ids, {}, _rng(), lives.tuning)["a"]), Outcome.FATE_BADLY_HURT)
	var dies := H.content_data({"stake.gap_death_percent": 100})
	assert_eq(str(Shortfall.blood_harm([{"gap": true, "tag": "x"}], ids, {}, _rng(), dies.tuning)["a"]), Outcome.FATE_DEAD)


func test_struck_twice_a_member_keeps_the_worse() -> void:
	var ids: Array[String] = ["a"]
	var lives := H.content_data({"stake.gap_death_percent": 0})
	var harm := Shortfall.blood_harm([{"gap": true, "tag": "x"}, {"gap": false, "tag": "y"}], ids, {}, _rng(), lives.tuning)
	assert_eq(str(harm["a"]), Outcome.FATE_BADLY_HURT)


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	return rng


# --- Through dispatch ----------------------------------------------------------------------


## q1 with this block, a town job unless the fields say otherwise, its road
## drawing no lines of its own; a1, a Fighter with these levels.
func _sim(lines: Array, levels: Dictionary, quest_fields: Dictionary = {}, overrides: Dictionary = {},
		sheet: Dictionary = {}) -> Simulation:
	var fields := {"distance_days": 0, "puzzle": {"tags": lines}, "road_tags": [], "return_tags": []}
	fields.merge(quest_fields, true)
	var all := PUZZLE.duplicate()
	all.merge(ALWAYS, true)
	all.merge(overrides, true)
	var a1 := {"skill_levels": levels}
	a1.merge(sheet, true)
	return H.quiet_sim(fields, [H.adventurer("a1", "Fighter", "D", a1)], all)


func _send(sim: Simulation) -> Party:
	H.post(sim, "q1", "D", 1)
	var sent := H.send(sim, "q1", ["a1"])
	assert_true(bool(sent["ok"]), str(sent.get("error", "")))
	return sim.find_party(int(sent.get("party_id", 0)))


func _line(stake: String, layer: String = "main", tag: String = "heavy_combat") -> Dictionary:
	return {"tag": tag, "level": 3, "stake": stake, "layer": layer}


func test_a_covered_slip_is_a_clean_success_with_nobody_hurt() -> void:
	var party := _send(_sim([_line("job"), _line("blood")], {"weapons": 3}))
	assert_eq(str(party.tier["id"]), "clean_success")
	assert_true(bool(party.tier["completed"]))
	assert_eq(str(party.fates["a1"]), Outcome.FATE_NONE)
	assert_eq(float(party.tier["pay_multiplier"]), 1.0)


func test_time_adds_days_and_makes_it_costly() -> void:
	var covered := _send(_sim([_line("job", "main", "arcane"), _line("time")], {"weapons": 3}, {}, {"shortfall.cap_percent": 0}))
	var short := _send(_sim([_line("job", "main", "arcane"), _line("time")], {"weapons": 1}, {}, {"shortfall.cap_percent": 0}))
	assert_eq(short.return_day, covered.return_day, "no line fails at a chance of 0")
	var late := _send(_sim([_line("job", "main", "flying"), _line("time")], {"weapons": 1, "archery": 3}))
	var prompt := _send(_sim([_line("job", "main", "flying"), _line("time")], {"weapons": 3, "archery": 3}))
	assert_eq(late.return_day - prompt.return_day, H.brief_tuning().get_int("stake.time_days"))
	assert_eq(str(late.tier["id"]), "costly_success")
	assert_eq(float(late.tier["pay_multiplier"]), 1.0, "time costs days, not pay")


func test_reward_halves_pay_and_loot() -> void:
	var party := _send(_sim([_line("job", "main", "flying"), _line("reward")], {"weapons": 1, "archery": 3}))
	assert_eq(str(party.tier["id"]), "costly_success")
	assert_almost_eq(float(party.tier["pay_multiplier"]), 0.5, 0.0001)
	assert_eq(int(party.tier["loot"]), 1, "two pieces halved")


func test_blood_hurts_and_a_gap_may_kill() -> void:
	var hurt := _send(_sim([_line("job", "main", "flying"), _line("blood")], {"weapons": 1, "archery": 3}))
	assert_eq(str(hurt.fates["a1"]), Outcome.FATE_HURT)
	assert_eq(str(hurt.tier["id"]), "costly_success")
	var gap := _send(_sim([_line("job", "main", "flying"), _line("blood", "main", "undead")], {"archery": 3}, {},
		{"stake.gap_death_percent": 0}))
	assert_eq(str(gap.fates["a1"]), Outcome.FATE_BADLY_HURT)
	var dead := _send(_sim([_line("job", "main", "flying"), _line("blood", "main", "undead")], {"archery": 3}, {},
		{"stake.gap_death_percent": 100}))
	assert_eq(str(dead.fates["a1"]), Outcome.FATE_DEAD)
	assert_eq(str(dead.tier["id"]), "disaster", "a Blood failure with a death is Disaster")


func test_the_job_failed_at_the_work_is_a_retreat() -> void:
	var party := _send(_sim([_line("job")], {"weapons": 1}))
	assert_eq(str(party.tier["id"]), "retreat")
	assert_false(bool(party.tier["completed"]))
	assert_eq(str(party.fates["a1"]), Outcome.FATE_NONE, "a Job stake hurts nobody")


func test_the_job_failed_on_the_road_out_turns_them_back() -> void:
	var party := _send(_sim([_line("job", "travel"), _line("job", "main", "flying")], {"weapons": 1, "archery": 3},
		{"distance_days": 1}))
	assert_false(party.reached_work)
	assert_eq(party.layers.size(), 1, "never reached the work")
	assert_eq(str(party.tier.get("road_tier", "")), "turned_back")
	assert_false(bool(party.tier["completed"]))


func test_the_job_failed_on_the_road_home_loses_the_loot() -> void:
	var lines := [_line("job", "main", "flying"), _line("job", "return")]
	var party := _send(_sim(lines, {"weapons": 1, "archery": 3}, {"distance_days": 1}))
	assert_eq(party.layers.size(), 3)
	assert_true(bool(party.tier["completed"]), "the job stands")
	assert_true(party.loot_lost)
	var fetched := _send(_sim(lines, {"weapons": 1, "archery": 3}, {"distance_days": 1, "retrieve": true}))
	assert_eq(str(fetched.tier["id"]), "retreat", "a job to bring something back fails")
	assert_true(bool(fetched.tier.get("lost_on_return", false)))


func test_a_claim_resolves_at_its_true_level() -> void:
	var sim := _sim([_line("job")], {"weapons": 1}, {}, {}, {"skills_claimed": {"weapons": 3}})
	var party := _send(sim)
	assert_eq(int(party.puzzle["gauge"]["short"]), 0, "the clerk was told 3")
	assert_eq(int(party.puzzle["gauge"]["unproven"]), 1)
	assert_eq(int(party.puzzle["rolled"][0]["short"]), 2, "it was 1")
	assert_eq(str(party.tier["id"]), "retreat")
