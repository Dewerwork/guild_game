extends GutTest
## Quests in three layers (quest resolution brief, Q2, 7.6): the road out, the
## work and the road home, each with its own fit, roll, tier and harm.

const H := preload("res://tests/helpers.gd")
const LAYERS := {"resolution.layers": true, "roll.max_drops_tier": true}
## Nobody dies of a bad failure or of harm on harm, so a test knows who comes home.
const NOBODY_DIES := {"tiers.4.death_chance_percent": 0, "harm.stacked_death_percent": 0}


func _sim(quest_fields: Dictionary = {}, overrides: Dictionary = {}) -> Simulation:
	var all := LAYERS.duplicate()
	all.merge(NOBODY_DIES, true)
	all.merge(overrides, true)
	return H.quiet_sim(quest_fields, [H.adventurer("a1", "Fighter", "D"), H.adventurer("a2", "Cleric", "D")], all)


## Posts q1 and sends a1 and a2 with these margins (H.force_margins).
func _send(sim: Simulation, margins: Dictionary, kit: Array = []) -> Party:
	if not sim.board.has("q1"):
		H.post(sim, "q1", "D", 2)
	H.force_margins(sim, "q1", ["a1", "a2"], margins, kit)
	var sent := H.send(sim, "q1", ["a1", "a2"], kit)
	assert_true(bool(sent["ok"]), str(sent.get("error", "")))
	return sim.find_party(int(sent.get("party_id", 0)))


func _layer_names(party: Party) -> Array[String]:
	var out: Array[String] = []
	for layer: Dictionary in party.layers:
		out.append(str(layer["layer"]))
	return out


## Home and debriefed.
func _debrief(sim: Simulation, party: Party) -> void:
	H.end_days_until(sim, party.return_day)
	assert_eq(party.state, Party.State.WAITING_DEBRIEF, "home on the day the layers said")
	assert_true(bool(sim.debrief(party.id)["ok"]))


## The context the simulation would give the resolver for a1 and a2 on q1.
func _ctx(sim: Simulation, kit: Array[String] = []) -> Dictionary:
	var members: Array[Adventurer] = [sim.find_adventurer("a1"), sim.find_adventurer("a2")]
	return sim._resolve_context(sim.quests["q1"], members, kit, Talents.combine(members, sim.data), 99)


# --- Order ------------------------------------------------------------------------


func test_a_quest_with_a_distance_goes_out_works_and_comes_home_in_that_order() -> void:
	var sim := _sim()
	var party := _send(sim, {"travel": 20, "main": 20, "return": 20})
	assert_eq(_layer_names(party), ["travel", "main", "return"] as Array[String])
	assert_eq(str(party.layers[0]["tier"]["id"]), "smooth")
	assert_eq(str(party.layers[1]["tier"]["id"]), "clean_success")
	assert_eq(str(party.tier["id"]), "clean_success", "the party's tier is the main layer's")
	assert_eq(party.road_id, "north_road", "a quest that names no road takes the default for its distance")
	assert_true(party.reached_work)


func test_a_town_job_has_only_the_work() -> void:
	var sim := _sim({"distance_days": 0})
	var party := _send(sim, {"main": 20})
	assert_eq(_layer_names(party), ["main"] as Array[String])
	assert_eq(party.road_id, "")


# --- Turned back on the road (B39, B45, B47) ----------------------------------------


func test_turned_back_on_the_road_skips_the_work_and_the_way_home() -> void:
	var sim := _sim()
	var party := _send(sim, {"travel": -5})
	assert_eq(_layer_names(party), ["travel"] as Array[String])
	assert_false(party.reached_work)
	assert_eq(str(party.tier["id"]), "retreat", "it counts as the main tier the table names (B45)")
	assert_eq(party.outcome_name(), "Turned back", "and is named by its road tier (B47)")
	assert_eq(party.work_days, 0)
	assert_eq(party.return_day, party.depart_day + 1, "away the one-way distance, at least a day")
	_debrief(sim, party)
	var quest: Quest = sim.quests["q1"]
	assert_eq(quest.status, Quest.Status.POSTED, "the quest is back on the board")
	assert_true(sim.board.has("q1"))
	assert_false(quest.debriefed, "they never saw the job, so tell nothing of it (B47)")
	assert_eq(party.loot, [] as Array[String], "and bring nothing back from it")
	assert_eq(str(party.report["outcome"]), "Turned back")
	assert_string_contains(str(party.report["text"]), "The north road")
	var history: Array = sim.find_adventurer("a1").history
	assert_eq(str(history[history.size() - 1]["outcome"]), "Turned back")


func test_a_trip_that_ended_on_the_road_offers_no_questions_about_the_job() -> void:
	var sim := _sim()
	var party := _send(sim, {"travel": -5})
	_debrief(sim, party)
	var view := sim.conversation_view(Simulation.debrief_key(party.id))
	var ids: Array = []
	for choice: Dictionary in view.get("choices", []):
		ids.append(str(choice["id"]))
	assert_false(ids.has("about_job"), "nothing to ask of a job they never reached")
	assert_true(ids.has("about_party"))


func test_ambushed_on_the_road_is_away_three_days_more_with_no_injury_day() -> void:
	var sim := _sim({"distance_days": 2})
	var party := _send(sim, {"travel": -50})
	assert_eq(str(party.layers[0]["tier"]["id"]), "ambushed")
	assert_eq(str(party.tier["id"]), "bad_failure")
	var hurt := party.fates.values().filter(func(fate: Variant) -> bool: return fate != Outcome.FATE_NONE)
	assert_eq(hurt.size(), 2, "one badly hurt, the rest hurt")
	assert_eq(party.return_day, party.depart_day + 2 + 3, "the distance and the tier's days, and nothing for the hurt")


# --- The way home --------------------------------------------------------------------


func test_a_bad_way_home_never_undoes_a_job_done_but_loses_the_loot() -> void:
	var sim := _sim()
	var party := _send(sim, {"travel": 20, "main": 20, "return": -35})
	assert_eq(str(party.layers[2]["tier"]["id"]), "bad_failure")
	assert_true(bool(party.tier["completed"]), "the job stays done")
	assert_true(party.loot_lost)
	_debrief(sim, party)
	assert_eq((sim.quests["q1"] as Quest).status, Quest.Status.COMPLETED)
	assert_eq(party.loot, [] as Array[String], "what they found is lost on the road")


func test_a_retrieval_job_lost_on_the_way_home_fails_as_a_retreat() -> void:
	var sim := _sim({"retrieve": true})
	var party := _send(sim, {"travel": 20, "main": 20, "return": -35})
	assert_eq(str(party.tier["id"]), "retreat")
	assert_true(bool(party.tier.get("lost_on_return", false)))
	_debrief(sim, party)
	assert_eq((sim.quests["q1"] as Quest).status, Quest.Status.POSTED, "the client still wants it")
	var text := str(party.report["text"])
	assert_true(text.contains("lost it on the way home") or text.contains("the road home took it"), text)


func test_a_retrieval_job_brought_home_is_done() -> void:
	var sim := _sim({"retrieve": true})
	var party := _send(sim, {"travel": 20, "main": 20, "return": 5})
	assert_eq(str(party.tier["id"]), "clean_success")
	_debrief(sim, party)
	assert_eq((sim.quests["q1"] as Quest).status, Quest.Status.COMPLETED)


# --- Days (5.6) --------------------------------------------------------------------------


func test_the_days_add_up_layer_by_layer() -> void:
	var sim := _sim()
	var party := _send(sim, {"travel": 20, "main": 20, "return": 20})
	assert_eq(party.return_day, party.expected_return_day, "a smooth trip is home when the slip said")
	var sim2 := _sim()
	var slow := _send(sim2, {"travel": 5, "main": 20, "return": -12})
	assert_eq(str(slow.layers[0]["tier"]["id"]), "hard_going")
	assert_eq(str(slow.layers[2]["tier"]["id"]), "retreat")
	# Out 1 + 1 hard going, the work 1, home 1 + 2 the long way round, and a day for the hurt.
	assert_eq(slow.return_day, slow.depart_day + 2 + 1 + 3 + 1)
	assert_eq(slow.expected_return_day, slow.depart_day + 3, "the date the clerk sees does not move (TIM-4)")
	assert_eq(slow.road_fatigue.values(), [sim2.tuning.get_int("fatigue.hard_going")], "hard going tires one of them")


# --- Fit (FIT-4, FIT-9) ------------------------------------------------------------------


func test_fit_above_100_is_kept_with_layers_on() -> void:
	var sim := _sim()
	var ctx := _ctx(sim)
	ctx["extras"]["bonus"] = 100.0
	var main := LayerFit.breakdown(LayerFit.MAIN, ctx, {}, {})
	assert_gt(int(main["fit"]), 100, "no ceiling")
	var off := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D")])
	var members: Array[Adventurer] = [off.find_adventurer("a1")]
	var extras := off._fit_extras(members, off.quests["q1"], Talents.combine(members, off.data))
	extras["bonus"] = 100.0
	assert_eq(int(Resolver.fit({"quest": off.quests["q1"], "members": members, "extras": extras, "data": off.data})["fit"]),
		off.tuning.get_int("fit.max"), "with layers off the ceiling holds")


func test_a_roll_of_100_drops_a_tier_in_each_table() -> void:
	var tuning := H.content_data(LAYERS).tuning
	var main := tuning.tiers()
	var travel := tuning.get_list("tiers_travel")
	assert_eq(str(Outcome.tier_after_roll(main, 50, 100, tuning)["id"]), "clean_success")
	assert_eq(str(Outcome.tier_after_roll(main, 50, 99, tuning)["id"]), "triumph")
	assert_eq(str(Outcome.tier_after_roll(travel, 50, 100, tuning)["id"]), "smooth")
	assert_eq(str(Outcome.tier_after_roll(main, -500, 100, tuning)["id"]), "wipe_out", "the last tier stays")
	var off := H.content_data().tuning
	assert_eq(str(Outcome.tier_after_roll(off.tiers(), 50, 100, off)["id"]), "triumph", "off, as before")


func test_the_party_terms_count_in_every_layer() -> void:
	var sim := _sim({"party_size": 3, "work_days": 5}, {"fit.per_cohesion_point": 0.5, "fit.per_member_short": -4})
	var ctx := _ctx(sim)
	ctx["extras"]["cohesion"] = 6.0
	ctx["extras"]["bonus"] = 4.0  # rivals, the map drill and kit tended in town
	ctx["extras"]["kit"] = -3.0  # flawed kit
	var road := Roads.for_quest(sim.quests["q1"], sim.data)
	for term: String in ["cohesion", "bonus", "kit", "size", "morale", "discipline"]:
		var values: Array = []
		for layer: String in [LayerFit.TRAVEL, LayerFit.MAIN, LayerFit.RETURN]:
			values.append(float(LayerFit.breakdown(layer, ctx, road, {})[term]))
		assert_eq(values[0], values[1], "%s counts out and at the work" % term)
		assert_eq(values[1], values[2], "%s counts at the work and home" % term)
	assert_eq(float(LayerFit.breakdown(LayerFit.TRAVEL, ctx, road, {})["cohesion"]), 3.0)
	assert_eq(float(LayerFit.breakdown(LayerFit.TRAVEL, ctx, road, {})["size"]), -4.0)


func test_the_road_has_its_own_base_and_rank_term() -> void:
	var sim := _sim({"distance_days": 3, "true_rank": "A"})
	var ctx := _ctx(sim)
	var road := Roads.for_quest(sim.quests["q1"], sim.data)
	var travel := LayerFit.breakdown(LayerFit.TRAVEL, ctx, road, {})
	assert_eq(float(travel["base"]), sim.tuning.get_float("road.base") - sim.tuning.get_float("road.per_day") * 3.0,
		"road.base less road.per_day for each day of the slip's distance")
	assert_eq(float(travel["rank_gap"]), 0.0, "a D party on the D hill path loses nothing to the road")
	assert_eq(float(travel["misfiled"]), 0.0, "misfiling counts only at the work")
	assert_lt(float(LayerFit.breakdown(LayerFit.MAIN, ctx, road, {})["rank_gap"]), 0.0, "the A-rank job is another matter")


# --- Harm across layers (5.5, B8, B37, B38, B48) ------------------------------------------


func test_harm_stacks_from_layer_to_layer() -> void:
	for percent: int in [100, 0]:
		var data := H.content_data({"harm.stacked_death_percent": percent})
		var state := {"fates": {"a": "hurt", "b": "badly_hurt", "c": "none", "d": "badly_hurt"}, "harm_layer": {},
			"stack": RandomNumberGenerator.new(), "dressed": {}, "carried": {}, "spent": {}, "used": []}
		Resolver._stack(state, {"a": "hurt", "b": "hurt", "c": "hurt", "d": "dead"}, {"data": data, "onboarding": null},
			{"layer": "return", "tier": {"returns": true}, "treated": []}, ["undead"])
		assert_eq(state["fates"]["a"], "badly_hurt", "hurt again is badly hurt")
		assert_eq(state["fates"]["b"], "dead" if percent == 100 else "badly_hurt", "badly hurt again may die (%d%%)" % percent)
		assert_eq(state["fates"]["c"], "hurt")
		assert_eq(state["fates"]["d"], "dead")
		assert_eq(state["harm_layer"]["a"], ["undead"], "the tags of the layer where the worst harm happened")


func test_earlier_harm_is_charged_and_a_badly_hurt_member_is_carried() -> void:
	var sim := _sim()
	var ctx := _ctx(sim, ["silvered_blade"])
	var road := Roads.for_quest(sim.quests["q1"], sim.data)
	var fresh := LayerFit.breakdown(LayerFit.MAIN, ctx, road, {"carried": {"a2": "silvered_blade"}, "spent": {}})
	var later := LayerFit.breakdown(LayerFit.MAIN, ctx, road, {"fates": {"a1": "hurt", "a2": "badly_hurt"},
		"carried": {"a2": "silvered_blade"}, "spent": {}})
	assert_eq(float(later["carried"]), -15.0, "-5 for the hurt, -10 for the badly hurt (B38)")
	assert_eq(float(fresh["coverage"]) - float(later["coverage"]), 15.0,
		"the badly hurt cleric no longer covers undead: +5 becomes -10")
	assert_eq(float(later["gear"]), float(fresh["gear"]), "their blade still counts: someone picks it up (B48)")
	assert_eq(float(later["rank_gap"]), float(fresh["rank_gap"]), "and they still count in the mean rank")
	var say := Resolver._with_a_say(ctx, {"fates": {"a1": "hurt", "a2": "badly_hurt"}})
	assert_eq(say.size(), 1, "but have no say in pressing on")
	assert_eq(say[0].id, "a1")


func test_harm_talents_work_once_in_each_layer() -> void:
	var sim := _sim()
	var ctx := _ctx(sim)
	var talents: Dictionary = (ctx["talents"] as Dictionary).duplicate(true)
	talents["injury_guards"] = [{"id": "a1", "tags": []}]
	ctx["talents"] = talents
	var road := Roads.for_quest(sim.quests["q1"], sim.data)
	var travel_fit := int(LayerFit.breakdown(LayerFit.TRAVEL, ctx, road, {})["fit"])
	var main_fit := int(LayerFit.breakdown(LayerFit.MAIN, ctx, road, {})["fit"])
	var home_fit := int(LayerFit.breakdown(LayerFit.RETURN, ctx, road, {"fates": {"a1": "badly_hurt", "a2": "none"}})["fit"])
	ctx["main_roll"] = main_fit + 35
	ctx["layer_rolls"] = {"travel": travel_fit - 20, "return": home_fit + 35}  # a Smooth road out
	ctx["day"] = 1
	var result := Resolver.resolve(ctx)
	assert_eq(str(result["layers"][1]["tier"]["id"]), "bad_failure")
	assert_eq(str(result["layers"][2]["tier"]["id"]), "bad_failure")
	assert_eq(result["layers"][1]["spared"], [{"holder": "a1", "spared": "a2", "life": false}], "once at the work")
	assert_eq(result["layers"][2]["spared"], [{"holder": "a1", "spared": "a2", "life": false}], "and once on the way home")
	assert_eq((result["spared"] as Array).size(), 2)
	assert_eq(result["fates"]["a2"], "none")


# --- Draws ----------------------------------------------------------------------------


func test_the_main_generator_moves_the_same_whatever_the_road_does() -> void:
	var states: Array = []
	for travel: int in [50, -5]:
		var sim := _sim()
		H.post(sim, "q1", "D", 2)
		H.force_margins(sim, "q1", ["a1", "a2"], {"travel": travel})
		assert_true(bool(sim.offer("q1", ["a1", "a2"])["all_agree"]))
		var before := sim.rng.state
		assert_true(bool(sim.dispatch("q1", ["a1", "a2"])["ok"]))
		states.append([before, sim.rng.state])
	assert_eq(states[0][0], states[1][0], "the same before")
	assert_eq(states[0][1], states[1][1], "and after, whether the party reached the work or turned back")


func test_who_carries_what_survives_the_offer_and_the_dispatch() -> void:
	var sim := _sim()
	var blade := H.stock(sim, "silvered_blade")
	var party := _send(sim, {"travel": 20, "main": 20, "return": 20}, [0, blade])
	assert_eq(party.carried, {"a2": "silvered_blade"}, "a2 carries the blade, a1 nothing (B46)")
	var sent: Dictionary = sim.action_log.filter(func(entry: Dictionary) -> bool: return entry["action"] == "dispatch")[0]
	assert_eq(sent["args"][2], [0, blade], "the record keeps the pairing, so a replay keeps it too")
	assert_eq(str(party.layers[1]["gear_used"][0]["item"]), "silvered_blade", "and it counts at the work")


# --- The switch -----------------------------------------------------------------------


func test_with_the_switch_off_there_is_one_roll_as_before() -> void:
	var data := H.content_data()
	var members: Array[Adventurer] = [Adventurer.from_def(data.adventurer_def("hob_garrity"), data)]
	var quest := Quest.from_def(data.quest_def("q024"), data, 1)
	var talents := Talents.combine(members, data)
	var result := Resolver.resolve({"quest": quest, "members": members, "kit": [], "talents": talents,
		"extras": Resolver.party_extras(members, quest, talents, data), "day": 1, "seed": 1, "party_id": 1,
		"main_roll": 50, "rng": RandomNumberGenerator.new(), "onboarding": null, "data": data})
	assert_false(result.has("layers"))
	var q019 := Quest.from_def(data.quest_def("q019"), data, 1)
	assert_true(q019.hidden_hazards.has("flying"), "off, a hazard on the road is a hidden hazard, as before roads")
	var layered := H.content_data(LAYERS)
	assert_false(Quest.from_def(layered.quest_def("q019"), layered, 1).hidden_hazards.has("flying"), "on, it waits on the road")
