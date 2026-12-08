extends GutTest
## Pushing on or turning back (quest resolution Q4, TMP-1 to TMP-5, HAZ-3,
## B13): each member's lean, the heroic, a party that goes on or turns back in
## each layer, a heroic member who goes on alone with lives at stake, a split
## party's fit, and what the pushed_on event leaves behind.

const H := preload("res://tests/helpers.gd")
const HAZARDS := {"resolution.layers": true, "roll.max_drops_tier": true, "resolution.pooling": true,
	"resolution.hazards": true, "sheet.field_min": -3}
const NOBODY_DIES := {"tiers.4.death_chance_percent": 0, "harm.stacked_death_percent": 0}
## No noticing skill at all, whatever a class's sheet might give.
const BLIND := {"perception": 0, "lore": 0, "animal_handling": 0, "locks_and_devices": 0}
## A Fighter who covers neither Undead nor anything that notices it.
const UNDEAD_JOB := {"visible_tags": ["heavy_combat"], "hidden_hazards": ["undead"], "distance_days": 0}

var _data: GameData


func before_each() -> void:
	_data = H.content_data(HAZARDS)


func _member(id: String, fields: Dictionary = {}) -> Adventurer:
	var all := {"field_skills": BLIND.duplicate()}
	all.merge(fields, true)
	return Adventurer.from_def(GameData._complete_sheet(H.adventurer(id, "Fighter", "D", all), _data.classes), _data)


func _temper(courage: int, ambition: int, discipline: int, empathy: int = 50) -> Dictionary:
	return {"temperament": {"courage": courage, "ambition": ambition, "discipline": discipline, "empathy": empathy}}


func _heroic(fields: Dictionary = {}) -> Dictionary:
	var out := {"heroic": true}
	out.merge(fields, true)
	return out


## The context the resolver reads. rolls: {"travel", "main", "return"} and any
## of "discover", "push" and "follow" (Hazards.meet).
func _ctx(quest_fields: Dictionary, members: Array, rolls: Dictionary = {}, kit: Array[String] = []) -> Dictionary:
	var typed: Array[Adventurer] = []
	typed.assign(members)
	var quest := Quest.from_def(H.quest("q1", quest_fields), _data, 1)
	var talents := Talents.combine(typed, _data)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var layer_rolls := rolls.duplicate(true)
	layer_rolls.erase("main")
	return {"quest": quest, "members": typed, "kit": kit, "talents": talents,
		"extras": Resolver.party_extras(typed, quest, talents, _data), "rival_pairs": 0, "day": 1, "seed": 3,
		"party_id": 1, "main_roll": int(rolls.get("main", 5)), "rng": rng, "onboarding": null, "data": _data,
		"layer_rolls": layer_rolls}


func _layer(result: Dictionary, layer_name: String) -> Dictionary:
	for layer: Dictionary in result["layers"]:
		if str(layer["layer"]) == layer_name:
			return layer
	return {}


func _hazard(result: Dictionary, layer_name: String) -> Dictionary:
	return (_layer(result, layer_name)["hazards"] as Array)[0]


# --- Lean and the heroic (TMP-3, TMP-4) ------------------------------------------------------


func test_a_lean_is_the_average_of_courage_and_ambition_less_a_tenth_of_discipline() -> void:
	assert_eq(Hazards.lean(_member("a1", _temper(80, 60, 40)), _data.tuning), 66)
	assert_eq(Hazards.lean(_member("a1"), _data.tuning), 45, "50, less 5")
	var quarter := _data.tuning.with_overrides({"temperament.discipline_weight": 0.25})
	assert_eq(Hazards.lean(_member("a1"), quarter), 38, "the brief's quarter: 50, less 12.5, rounded")
	assert_eq(Hazards.lean(_member("a1", _temper(10, 0, 100)), _data.tuning), 0, "never below 0")
	assert_eq(Hazards.lean(_member("a1", _temper(100, 100, 0)), _data.tuning), 100)


func test_heroic_is_the_sheets_word_or_high_courage_and_empathy() -> void:
	var tuning := _data.tuning
	assert_true(Hazards.is_heroic(_member("a1", _heroic(_temper(20, 20, 50, 20))), tuning), "the writer said so")
	assert_false(Hazards.is_heroic(_member("a1", {"heroic": false, "temperament": {"courage": 90, "empathy": 90}}), tuning))
	assert_true(Hazards.is_heroic(_member("a1", _temper(75, 50, 50, 75)), tuning))
	assert_false(Hazards.is_heroic(_member("a1", _temper(75, 50, 50, 74)), tuning))


func test_the_partys_lean_is_the_mean_plus_twenty_for_each_heroic_member() -> void:
	var tuning := _data.tuning
	var keen := _member("a1", _temper(80, 60, 40))
	var plain := _member("a2")
	assert_eq(Hazards.party_lean([keen, plain] as Array[Adventurer], tuning), 56, "66 and 45, rounded")
	var hero := _member("a1", _heroic(_temper(80, 60, 40)))
	assert_eq(Hazards.party_lean([hero, plain] as Array[Adventurer], tuning), 76)
	var bold := _member("a1", _heroic(_temper(100, 100, 0)))
	assert_eq(Hazards.party_lean([bold, bold] as Array[Adventurer], tuning), 100, "held at 100")
	assert_eq(Hazards.party_lean([] as Array[Adventurer], tuning), 0)


# --- The whole party (TMP-3, HAZ-3) ------------------------------------------------------------


func test_a_party_that_pushes_on_goes_together_and_pays_five() -> void:
	var ctx := _ctx(UNDEAD_JOB, [_member("a1", _temper(80, 60, 40)), _member("a2")],
		{"main": 5, "discover": {"main": true}, "push": {"main": true}})
	var result := Resolver.resolve(ctx)
	var seen := _hazard(result, LayerFit.MAIN)
	assert_eq(str(seen["choice"]), Hazards.PUSHED_ON)
	assert_eq(seen["pushed_by"], ["a1", "a2"] as Array[String])
	assert_eq(str(seen["led"]), "a1", "whoever leans furthest")
	assert_eq(seen["held_back"], [])
	assert_eq(float(result["fit"]["surprise"]), -5.0)


func test_turning_back_at_the_work_is_a_safe_retreat() -> void:
	_data.tuning = _data.tuning.with_overrides({"temperament.press_on_percent_per_point": 2})
	var ctx := _ctx(UNDEAD_JOB, [_member("a1", _temper(100, 0, 100)), _member("a2")],
		{"main": 100, "discover": {"main": true}, "push": {"main": false}})
	var result := Resolver.resolve(ctx)
	assert_eq(str(result["tier"]["id"]), Resolver.RETREAT)
	assert_eq(str(result["tier"]["harm"]), "none")
	assert_true(bool(result["tier"]["hazard_turned_back"]))
	assert_eq(result["fates"], {"a1": Outcome.FATE_NONE, "a2": Outcome.FATE_NONE}, "nobody hurt, whatever the roll")
	assert_eq(str(result["pressed_on_by"]), "", "nobody presses on from a hazard the party chose to leave")
	assert_true(bool(result["returns"]))
	assert_eq(str(_hazard(result, LayerFit.MAIN)["choice"]), Hazards.TURNED_BACK)


func test_turning_back_on_the_road_out_never_reaches_the_work() -> void:
	var ctx := _ctx({"visible_tags": ["heavy_combat"], "distance_days": 2,
		"road_hazards": [{"tag": "undead", "layer": "travel"}]}, [_member("a1"), _member("a2")],
		{"travel": 100, "discover": {"travel": true}, "push": {"travel": false}})
	var result := Resolver.resolve(ctx)
	assert_eq(result["layers"].size(), 1, "the road out only")
	var travel_tier: Dictionary = _layer(result, LayerFit.TRAVEL)["tier"]
	assert_false(bool(travel_tier["reaches_work"]))
	assert_eq(str(travel_tier["harm"]), "none")
	assert_false(bool(result["reached_work"]))
	assert_eq(str(result["tier"]["id"]), Resolver.RETREAT, "counted as a Retreat: back on the board")
	assert_eq(result["fates"], {"a1": Outcome.FATE_NONE, "a2": Outcome.FATE_NONE})


func test_turning_back_on_the_way_home_takes_the_long_way_round() -> void:
	var ctx := _ctx({"visible_tags": ["heavy_combat"], "distance_days": 2, "retrieve": true,
		"road_hazards": [{"tag": "undead", "layer": "return"}]}, [_member("a1"), _member("a2")],
		{"travel": 5, "main": 5, "return": 100, "discover": {"return": true}, "push": {"return": false}})
	var result := Resolver.resolve(ctx)
	var home: Dictionary = _layer(result, LayerFit.RETURN)
	var home_tier: Dictionary = home["tier"]
	assert_eq(str(home_tier["id"]), Resolver.RETREAT)
	assert_eq(str(home_tier["harm"]), "none")
	assert_eq(int(home["days"]), Resolver.road_days(2, home, _data) + int(home_tier["late_days"])
		+ _data.tuning.get_int("travel.return_retreat_days"), "the long way round")
	assert_true(bool(result["tier"]["completed"]), "the work stands")
	assert_false(bool(result["tier"].get("lost_on_return", false)), "and what they went for comes home with them")
	assert_false(bool(result["loot_lost"]))


# --- The heroic, with lives at stake (TMP-4) ---------------------------------------------------


func test_a_heroic_member_goes_on_when_lives_are_at_stake_and_the_rest_follow_by_lean() -> void:
	var job := UNDEAD_JOB.duplicate()
	job["at_risk"] = true
	var members := [_member("a1", _heroic()), _member("a2"), _member("a3")]
	var rolls := {"main": 5, "discover": {"main": true}, "push": {"main": false}, "follow": {"a2": true, "a3": false}}
	var result := Resolver.resolve(_ctx(job, members, rolls))
	var seen := _hazard(result, LayerFit.MAIN)
	assert_eq(str(seen["choice"]), Hazards.PUSHED_ON)
	assert_eq(str(seen["led"]), "a1")
	assert_eq(seen["pushed_by"], ["a1", "a2"] as Array[String])
	assert_eq(seen["held_back"], ["a3"] as Array[String])
	assert_eq(result["held_back"], {"a3": LayerFit.MAIN})
	assert_true(bool(result["tier"]["completed"]), "those who went on did the job")

	job["at_risk"] = false
	result = Resolver.resolve(_ctx(job, members, rolls))
	assert_eq(str(_hazard(result, LayerFit.MAIN)["choice"]), Hazards.TURNED_BACK, "with nobody at risk, all turn back")


func test_a_split_partys_fit_is_the_fit_of_those_who_went_on() -> void:
	var job := UNDEAD_JOB.duplicate()
	job["at_risk"] = true
	var hero := _member("a1", _heroic())
	var follower := _member("a2", {"skills": {"heavy_combat": 3}})
	var stay := _member("a3", {"field_skills": {"athletics": 3}})
	var ctx := _ctx(job, [hero, follower, stay], {"discover": {"main": true}, "push": {"main": false},
		"follow": {"a2": true, "a3": false}})
	var state := {"fates": {"a1": Outcome.FATE_NONE, "a2": Outcome.FATE_NONE, "a3": Outcome.FATE_NONE}, "carried": {},
		"spent": {}, "held_back": {}}
	Hazards.meet(LayerFit.MAIN, ctx, state)
	var split := LayerFit.breakdown(LayerFit.MAIN, ctx, {}, state)
	var two := ctx.duplicate()
	two["members"] = [hero, follower] as Array[Adventurer]
	var alone := LayerFit.breakdown(LayerFit.MAIN, two, {}, {"fates": {"a1": Outcome.FATE_NONE,
		"a2": Outcome.FATE_NONE}, "carried": {}, "spent": {}, "hazards": state["hazards"]})
	assert_eq(float(split["raw"]), float(alone["raw"]))
	assert_eq(split["pools"], alone["pools"], "a3's Athletics went home with them")


func test_those_who_held_back_come_home_safe_whatever_becomes_of_the_rest() -> void:
	var job := UNDEAD_JOB.duplicate()
	job["at_risk"] = true
	var rolls := {"main": 100, "discover": {"main": true}, "push": {"main": false},
		"follow": {"a2": false, "a3": false}}
	var result := Resolver.resolve(_ctx(job, [_member("a1", _heroic()), _member("a2"), _member("a3")], rolls))
	assert_eq(str(result["fates"]["a2"]), Outcome.FATE_NONE)
	assert_eq(str(result["fates"]["a3"]), Outcome.FATE_NONE)
	assert_true(bool(result["returns"]), "they come home, whatever the one who went on met")


func test_a_heroic_member_with_lives_at_stake_always_presses_on_from_a_retreat() -> void:
	var job := UNDEAD_JOB.duplicate()
	job["at_risk"] = true
	var members: Array[Adventurer] = [_member("a1"), _member("a2", _heroic(_temper(10, 10, 90)))]
	var ctx := _ctx(job, members)
	var out := {"tier": Outcome.tier_by_id(Resolver.RETREAT, _data.tuning), "pressed_on_by": ""}
	Resolver._press_on(out, members, ctx)
	assert_eq(str(out["tier"]["id"]), "costly_success")
	assert_eq(str(out["pressed_on_by"]), "a2")
	for change: Array in [["at_risk", false], ["hazards", false]]:
		var quest_fields := job.duplicate()
		if change[0] == "at_risk":
			quest_fields["at_risk"] = false
		else:
			_data.tuning = _data.tuning.with_overrides({"resolution.hazards": false})
		out = {"tier": Outcome.tier_by_id(Resolver.RETREAT, _data.tuning), "pressed_on_by": ""}
		Resolver._press_on(out, members, _ctx(quest_fields, members))
		assert_eq(str(out["tier"]["id"]), Resolver.RETREAT, "not without %s" % change[0])


func test_the_gear_case_a_silvered_blade_deals_with_a_seen_undead_hazard_and_they_carry_on() -> void:
	var blade: Array[String] = ["silvered_blade"]
	var ctx := _ctx(UNDEAD_JOB, [_member("a1"), _member("a2")], {"main": 5, "discover": {"main": true},
		"push": {"main": false}}, blade)
	var result := Resolver.resolve(ctx)
	var seen := _hazard(result, LayerFit.MAIN)
	assert_eq(str(seen["choice"]), "", "covered: nothing to decide, though this party would turn back")
	assert_true(bool(result["tier"]["completed"]))
	assert_eq(float(result["fit"]["surprise"]), 0.0)


# --- In the campaign (TMP-5) -----------------------------------------------------------------


func _sim(quest_fields: Dictionary, adventurer_list: Array) -> Simulation:
	var all := HAZARDS.duplicate()
	all.merge(NOBODY_DIES, true)
	return H.quiet_sim(quest_fields, adventurer_list, all)


func test_a_party_that_turns_back_at_the_work_comes_home_safe_with_the_quest_back_on_the_board() -> void:
	var sim := _sim({"visible_tags": ["heavy_combat"], "hidden_hazards": ["undead"]},
		[H.adventurer("a1", "Fighter", "D"), H.adventurer("a2", "Fighter", "D")])
	H.post(sim, "q1", "D", 2)
	H.force_margins(sim, "q1", ["a1", "a2"], {"travel": 20, "main": -40, "return": 20})
	H.force_discovery(sim, {"main": true})
	H.force_push_on(sim, {"main": false})
	var sent := H.send(sim, "q1", ["a1", "a2"])
	var party := sim.find_party(int(sent["party_id"]))
	assert_eq(str(party.tier["id"]), Resolver.RETREAT)
	assert_eq(party.fates, {"a1": Outcome.FATE_NONE, "a2": Outcome.FATE_NONE})
	H.end_days_until(sim, party.return_day)
	assert_true(bool(sim.debrief(party.id)["ok"]))
	assert_eq((sim.quests["q1"] as Quest).status, Quest.Status.POSTED, "the quest is back on the board")
	assert_true(sim.board.has("q1"))
	assert_string_contains(str(party.report["text"]), "so we turned back")


func test_a_heroic_member_goes_on_and_those_who_held_back_remember_it() -> void:
	var sim := _sim({"visible_tags": ["heavy_combat"], "hidden_hazards": ["undead"], "at_risk": true},
		[H.adventurer("a1", "Fighter", "D", {"heroic": true}), H.adventurer("a2", "Fighter", "D"),
		H.adventurer("a3", "Fighter", "D")])
	H.post(sim, "q1", "D", 3)
	H.force_margins(sim, "q1", ["a1", "a2", "a3"], {"travel": 20, "main": 20, "return": 20})
	H.force_discovery(sim, {"main": true})
	H.force_push_on(sim, {"main": false}, {"a2": true, "a3": false})
	var sent := H.send(sim, "q1", ["a1", "a2", "a3"])
	var party := sim.find_party(int(sent["party_id"]))
	var seen: Dictionary = (party.layers[1]["hazards"] as Array)[0]
	assert_eq(seen["held_back"], ["a3"] as Array[String])
	H.end_days_until(sim, party.return_day)
	assert_true(bool(sim.debrief(party.id)["ok"]))
	var events := sim.events.events.filter(func(e: Dictionary) -> bool: return str(e["type"]) == "pushed_on")
	assert_eq(events.size(), 1)
	var event: Dictionary = events[0]
	assert_eq_deep(event["people"], {"a1": "led", "a2": "followed", "a3": "held_back"})
	assert_eq(event["facts"]["went_badly"], false)
	var memory: Array = sim.find_adventurer("a3").memories.filter(
		func(m: Dictionary) -> bool: return int(m["event"]) == int(event["id"]))
	assert_eq(memory.size(), 1, "a3 remembers being left behind")
	assert_lt(int(memory[0]["valence"]), 0, "and it stings")
	var text := str(party.report["text"])
	assert_string_contains(text, "I went on, and Adventurer a3 turned back", "the lead tells it (Q9)")
	assert_string_contains(text, "Adventurer a3: “", "and whoever held back speaks for themselves")
