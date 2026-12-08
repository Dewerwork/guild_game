extends GutTest
## Misfiled growth (quest resolution Q8: MIS-1 to MIS-3, FIT-5). With
## resolution.misfiled, someone filed in a class that does not suit them
## grows at half: they rise half the ranks from where they started to their
## potential, rounded down; their growth speed is a step slower; their
## attributes grow at half their chance, at a rank-up and in training. The
## fit penalty goes. Refiling them, or retraining them into the class on
## file, gives it all back. The yard log says they have stopped coming on.

const H := preload("res://tests/helpers.gd")

const ON := {"resolution.misfiled": true}
## Training on, everyone follows a request, and a three-month campaign.
const TRAINING := {"resolution.misfiled": true, "training.enabled": true, "requests.follow_base": 100,
	"calendar.months_in_campaign": 3}


## Bram, on the roster from day 1, filed as the Barbarian he claims to be
## (he is a Druid), with experience enough to rise as far as he can.
func _bram_sim(overrides: Dictionary = {}) -> Simulation:
	var bram: Dictionary = GameData.read_json("res://data/cast/bram_oxley.json")
	bram["arrives_day"] = 0
	var all := H.QUIET.merged({"growth.xp_completed": 5000, "calendar.months_in_campaign": 2})
	all.merge(overrides, true)
	var data := H.custom_data([H.quest("q1", {"title": "The Ridge Bandits", "visible_tags": ["heavy_combat"]})], [bram], all)
	var defaults: Dictionary = GameData.read_json("res://data/adventurers.json")
	data.default_reactions = defaults["default_reactions"]
	data.default_voice = defaults["default_voice"]
	data.injury_lines = defaults["injury_lines"]
	return Simulation.new(data, 7)


func _back_from_q1(sim: Simulation, ids: Array) -> void:
	var party_id := H.post_and_dispatch(sim, ids, 20)
	H.end_days_until(sim, sim.find_party(party_id).return_day)
	assert_true(sim.debrief(party_id)["ok"])


func _debug_row(sim: Simulation, adventurer_id: String) -> Dictionary:
	for row: Dictionary in sim.debug_view()["adventurers"]:
		if row["id"] == adventurer_id:
			return row
	return {}


## Someone filed in `filed` who is truly `best`, at `rank` with `potential`.
func _person(filed: String, best: String, rank: int, potential: int, speed: String = "steady") -> Adventurer:
	var adventurer := Adventurer.new()
	adventurer.id = "a1"
	adventurer.adventurer_class = filed
	adventurer.class_claimed = filed
	adventurer.class_best = best
	adventurer.true_rank = rank
	adventurer.potential = potential
	adventurer.growth_speed = speed
	return adventurer


# --- The ceiling (MIS-1, MIS-2) -----------------------------------------------------


func test_bram_stops_at_d_while_misfiled_and_goes_on_to_c_when_refiled() -> void:
	var sim := _bram_sim(ON)
	var bram := sim.find_adventurer("bram_oxley")
	assert_true(bram.is_misfiled(), "filed a Barbarian; a Druid at heart")
	assert_eq(_debug_row(sim, "bram_oxley")["ceiling"], "D", "half of E to C, rounded down")
	_back_from_q1(sim, ["bram_oxley"])
	assert_eq(sim.data.rank_letter(bram.true_rank), "D", "experience enough for C, but he stops at D")
	assert_gt(bram.xp, 0, "what he earned past D waits for him")
	var kept := bram.xp
	assert_eq(Growth.gain(bram, 5000, sim.rng_seed, sim.data), 0, "nothing more while misfiled")
	assert_eq(bram.xp, kept, "and nothing more banked")

	assert_true(sim.set_file("bram_oxley", "class", "Druid")["ok"])
	assert_false(bram.is_misfiled())
	assert_eq(_debug_row(sim, "bram_oxley")["ceiling"], "C", "refiled, his potential again (MIS-2)")
	assert_eq(Growth.gain(bram, 5000, sim.rng_seed, sim.data), 1)
	assert_eq(sim.data.rank_letter(bram.true_rank), "C")
	assert_true(bram.talent_ids().has("calm_the_herd"), "and C's milestone with it")


func test_with_the_switch_off_bram_grows_to_his_potential_as_before() -> void:
	var sim := _bram_sim({"resolution.misfiled": false})
	var bram := sim.find_adventurer("bram_oxley")
	assert_eq(_debug_row(sim, "bram_oxley")["ceiling"], "C")
	_back_from_q1(sim, ["bram_oxley"])
	assert_eq(sim.data.rank_letter(bram.true_rank), "C")


func test_the_ceiling_is_half_the_ranks_from_the_start_rounded_down() -> void:
	var data := H.content_data(ON)
	var r := func(letter: String) -> int: return data.rank_value(letter)
	var cases := [
		["E", "C", "D"],
		["F", "B", "D"],
		["F", "A", "D"],
		["E", "D", "E"],
		["D", "D", "D"],
	]
	for case: Array in cases:
		var adventurer := _person("Barbarian", "Druid", r.call(case[0]), r.call(case[1]))
		adventurer.sheet = {"true_rank": case[0]}
		assert_eq(data.rank_letter(Growth.ceiling(adventurer, data)), case[2], "%s with potential %s" % [case[0], case[1]])
	var risen := _person("Barbarian", "Druid", r.call("D"), r.call("B"))
	risen.sheet = {"true_rank": "F"}
	assert_eq(data.rank_letter(Growth.ceiling(risen, data)), "D",
		"counted from where they started, not from where they are")
	var suited := _person("Druid", "Druid", r.call("E"), r.call("C"))
	suited.sheet = {"true_rank": "E"}
	assert_eq(data.rank_letter(Growth.ceiling(suited, data)), "C", "filed right, their potential")


# --- Speed and attributes (MIS-1) ----------------------------------------------------


func test_growth_speed_is_a_step_slower_while_misfiled() -> void:
	var on := H.brief_tuning(ON)
	var off := H.brief_tuning()
	var expected := {
		"fast": on.get_float("growth.speed.steady"),
		"steady": on.get_float("growth.speed.slow"),
		"slow": on.get_float("growth.speed.slow") / 2.0,
	}
	for speed: String in expected:
		var misfiled := _person("Barbarian", "Druid", 2, 4, speed)
		assert_eq(Growth.speed_factor(misfiled, on), expected[speed], speed)
		assert_eq(Growth.speed_factor(misfiled, off), on.get_float("growth.speed." + speed), "%s, switch off" % speed)
		var suited := _person("Druid", "Druid", 2, 4, speed)
		assert_eq(Growth.speed_factor(suited, on), on.get_float("growth.speed." + speed), "%s, filed right" % speed)
	var steady := _person("Barbarian", "Druid", 2, 4)
	assert_eq(Growth.base_xp(steady, 2, true, on), Growth.base_xp(_person("Druid", "Druid", 2, 4), 2, true, on) / 2.0,
		"steady to slow halves a debrief's experience")


func test_attributes_grow_at_half_their_chance_at_a_rank_up() -> void:
	var data := H.content_data(ON)
	var misfiled := _person("Barbarian", "Druid", 2, 6)
	misfiled.sheet = {"attributes": {"strength": {"score": 10, "growth": 60}}}
	assert_eq(Growth.attribute_chance(misfiled, "strength", data.tuning), 30.0)
	assert_eq(Growth.attribute_chance(misfiled, "strength", H.brief_tuning()), 60.0, "switch off")
	var grew := {"misfiled": 0, "suited": 0}
	for i: int in range(60):
		for kind: String in grew:
			var adventurer := _person("Barbarian", "Druid" if kind == "misfiled" else "Barbarian", 2, 6)
			adventurer.id = "a%d" % i
			adventurer.sheet = {"attributes": {"strength": {"score": 10, "growth": 100}}}
			adventurer.attributes = {"strength": 10}
			Growth.rank_up(adventurer, 1, data)
			grew[kind] += int(adventurer.attributes["strength"]) - 10
	assert_eq(grew["suited"], 60, "a sure chance, filed right")
	assert_between(int(grew["misfiled"]), 15, 45, "a sure chance, halved")


func _training_sim(classes: Array, overrides: Dictionary = {}) -> Simulation:
	var all := TRAINING.duplicate()
	all.merge(overrides, true)
	var list: Array = []
	for i: int in range(classes.size()):
		list.append(H.adventurer("a%d" % (i + 1), "Barbarian", "D", {"class_best": classes[i],
			"attributes": {"strength": {"score": 10, "growth": 200}, "dexterity": 12, "constitution": 12, "intelligence": 12,
				"wisdom": 12, "charisma": 12}}))
	return H.with_reactions(H.quiet_sim({}, list, all))


func _to_week_end(sim: Simulation) -> void:
	var week := sim.calendar.week()
	while sim.calendar.week() == week and not sim.campaign_over:
		sim.end_day()


## Trains everyone in `ids` on `focus` for `weeks` weeks. Returns each one's
## results, a week at a time.
func _weeks(sim: Simulation, ids: Array, focus: String, weeks: int) -> Dictionary:
	for week: int in range(weeks):
		for id: String in ids:
			if sim.find_adventurer(id).training_focus.is_empty():
				assert_true(sim.send_to_room(id, "yard", "train", focus)["ok"])
		_to_week_end(sim)
	var results := {}
	for id: String in ids:
		results[id] = []
	for event: Dictionary in sim.events.events:
		if event["type"] == "trained_week":
			for id: String in ids:
				if (event["people"] as Dictionary).has(id) and str(event["people"][id]) == "trained":
					(results[id] as Array).append(str(event["facts"]["result"]))
	return results


func test_attributes_train_at_half_their_chance_while_misfiled() -> void:
	var sim := _training_sim(["Barbarian", "Druid"])
	var results := _weeks(sim, ["a1", "a2"], "attribute:strength", 8)
	assert_eq((results["a1"] as Array).count("same"), 0, "filed right, Jory's sure week is sure: %s" % [results["a1"]])
	assert_gt((results["a2"] as Array).count("same"), 0, "misfiled, half as sure: %s" % [results["a2"]])
	assert_gt((results["a2"] as Array).count("up"), 0, "but not never")


# --- Fit (FIT-5) ---------------------------------------------------------------------


func test_misfiling_costs_no_fit() -> void:
	var quest := {"true_rank": 4, "party_size": 2, "visible_tags": [], "hidden_hazards": []}
	var members: Array[Dictionary] = [{"skills": {"heavy_combat": 2}, "rank": 4, "hurt": false, "misfiled": true},
		{"skills": {}, "rank": 4, "hurt": false}]
	var on := Fit.breakdown(members, quest, H.content_data({"fit.per_misfiled_member": -5, "resolution.misfiled": true}))
	var off := Fit.breakdown(members, quest, H.content_data({"fit.per_misfiled_member": -5}))
	assert_eq(on["misfiled"], 0.0, "it costs growth instead")
	assert_eq(off["misfiled"], -5.0, "switch off, as before")
	assert_eq(int(on["fit"]) - int(off["fit"]), 5)
	assert_true(bool(Tuning.from_file("res://data/tuning.json").value("resolution.misfiled")), "the game plays with it")


# --- Signs (MIS-3) -------------------------------------------------------------------


func _yard(sim: Simulation, adventurer_id: String) -> Array:
	return sim.file_view(adventurer_id)["yard_log"]


func test_the_yard_log_says_a_misfiled_trainee_has_stopped_coming_on() -> void:
	var sim := _training_sim(["Barbarian", "Druid"])
	_weeks(sim, ["a1", "a2"], "attribute:strength", 1)
	assert_string_contains(str(_yard(sim, "a2")[0]["line"]), "Stopped coming on")
	assert_false(str(_yard(sim, "a1")[0]["line"]).contains("Stopped coming on"), "filed right")

	var off := _training_sim(["Druid"], {"resolution.misfiled": false})
	_weeks(off, ["a1"], "attribute:strength", 1)
	assert_false(str(_yard(off, "a1")[0]["line"]).contains("Stopped coming on"), "switch off")


func test_retraining_into_the_class_on_file_gives_their_growth_back() -> void:
	var sim := _training_sim(["Druid"])
	var adventurer := sim.find_adventurer("a1")
	adventurer.potential = sim.data.rank_value("B")
	assert_eq(sim.data.rank_letter(Growth.ceiling(adventurer, sim.data)), "C", "D to B, held at half")
	_weeks(sim, ["a1"], "class:Barbarian", 6)
	assert_false(adventurer.is_misfiled(), "a Barbarian now (R5-1)")
	assert_eq(sim.data.rank_letter(Growth.ceiling(adventurer, sim.data)), "B", "the whole way again (MIS-2)")
	assert_eq(Growth.speed_factor(adventurer, sim.tuning), sim.tuning.get_float("growth.speed.steady"))
	for entry: Dictionary in _yard(sim, "a1"):
		assert_false(str(entry["line"]).contains("Stopped coming on"), "retraining is not a sign: %s" % entry["line"])
