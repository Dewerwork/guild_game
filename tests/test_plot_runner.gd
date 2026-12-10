extends GutTest
## The plot runner (plot build brief, 12 and 15.3): the sample plot played
## with nobody at the desk, and the sample changed one way where a rule needs
## a case the sample does not reach on its own.

const PlotHelpers := preload("res://tests/plot_helpers.gd")

## The night the sample's finale is set and played, for seed 1 (pinned).
const SEED := 1
const FINALE_DAY := 57


## A campaign on the sample changed by change (taking PlotHelpers.fixture()).
func _sim_with(change: Callable, seed: int = SEED, overrides: Dictionary = {}) -> Simulation:
	var settings := {"calendar.months_in_campaign": 6}
	settings.merge(overrides, true)
	var data := PlotHelpers.plot_content_with(change, PlotHelpers.plot_data(settings))
	return Simulation.new(data, seed)


func _world(sim: Simulation) -> PlotWorld:
	return sim.plot_world


func _track(sim: Simulation, track: String) -> Dictionary:
	return PlotHelpers.running(sim)["tracks"][track]


func _beat(sim: Simulation, beat: String) -> Dictionary:
	return PlotHelpers.running(sim)["beats"][beat]


func _facts(events: Array[Dictionary]) -> Array:
	return events.map(func(event: Dictionary) -> Dictionary: return event["facts"])


## The days of a type's events.
func _days(sim: Simulation, type: String) -> Array:
	return PlotHelpers.plot_events(sim, type).map(func(event: Dictionary) -> int: return int(event["day"]))


## Fills every track of the running plot, so the finale is set next morning.
func _fill_tracks(sim: Simulation) -> void:
	var plot := PlotContent.plot(sim.data, str(PlotHelpers.running(sim)["plot"]))
	for track: Dictionary in plot["tracks"]:
		_track(sim, str(track["id"]))["value"] = int(track["threshold"])


## Changes a track's threshold in the sample.
func _threshold(content: Dictionary, plot: String, track: String, threshold: int) -> void:
	for each: Dictionary in PlotHelpers.plot_in(content, plot)["tracks"]:
		if each["id"] == track:
			each["threshold"] = threshold


## No finale in the first plot: both tracks too long to fill.
func _no_finale(content: Dictionary) -> void:
	_threshold(content, "barrow_rising", "risen_dead", 999)
	_threshold(content, "barrow_rising", "binding_power", 999)


# --- Starting -----------------------------------------------------------------


func test_the_first_plot_starts_on_day_1_with_its_tracks_empty_and_routes_chosen() -> void:
	var sim := PlotHelpers.plot_sim(SEED)
	assert_not_null(sim.plot_world)
	var running := PlotHelpers.running(sim)
	assert_eq([running["plot"], running["start_day"], running["worse_percent"]], ["barrow_rising", 1, 0])
	assert_eq(_track(sim, "risen_dead"), {"value": 0, "by_route": {}, "route": "hollin_dead", "route_day": 1})
	assert_eq(_track(sim, "binding_power"), {"value": 0, "by_route": {}, "route": "stolen_stones", "route_day": 1})
	assert_eq([running["stage"], running["progress"]], ["first_signs", 0])
	var started := PlotHelpers.plot_events(sim, "plot_started")
	assert_eq(started.size(), 1)
	assert_eq(started[0]["facts"], {"plot": "barrow_rising", "worse_percent": 0,
		"routes": {"risen_dead": "hollin_dead", "binding_power": "stolen_stones"}})
	assert_eq(_world(sim).agents, {"absalom_grieve": "unseen"})
	assert_eq([_world(sim).awareness, _world(sim).hunt], [0, "closed"])


func test_plot_content_added_to_a_running_campaign_starts_its_first_plot_next_morning() -> void:
	var data := PlotHelpers.plot_data({"calendar.months_in_campaign": 6})
	var plots := data.plots.duplicate()
	data.plots.clear()
	var sim := Simulation.new(data, SEED)
	PlotHelpers.play_days(sim, 3)
	assert_null(sim.plot_world, "no plots, no plot state")
	data.plots.assign(plots)
	sim.end_day()
	assert_eq([PlotHelpers.running(sim)["plot"], PlotHelpers.running(sim)["start_day"]], ["barrow_rising", 5])
	var day := int(_beat(sim, "hollin_graves")["day"])
	assert_between(day, 10, 14, "its days count from its own start: plot days 6 to 10 are days 10 to 14")


# --- Routes, the deadline and growth ------------------------------------------


func test_a_block_moves_a_track_to_its_next_route_and_says_why() -> void:
	var sim := PlotHelpers.plot_sim(SEED)
	PlotHelpers.play_to(sim, 3)
	_world(sim).flags["hollin_graves_salted"] = 3
	sim.end_day()
	assert_eq([_track(sim, "risen_dead")["route"], _track(sim, "risen_dead")["route_day"]], ["dead_livestock", 4])
	var changed := PlotHelpers.plot_events(sim, "route_changed")
	assert_eq(_facts(changed), [{"plot": "barrow_rising", "track": "risen_dead", "from": "hollin_dead",
		"to": "dead_livestock", "why": "blocked"}])
	assert_eq(changed[0]["day"], 4)
	_world(sim).flags["stones_all_taken"] = 4
	sim.end_day()
	assert_eq(_track(sim, "binding_power")["route"], "old_bones", "either of a route's blocks blocks it")


func test_with_every_other_route_blocked_the_fallback_is_used() -> void:
	var sim := _sim_with(func(content: Dictionary) -> void:
		var track: Dictionary = PlotHelpers.plot_in(content, "barrow_rising")["tracks"][1]
		var middle: Dictionary = (track["routes"][0] as Dictionary).duplicate(true)
		middle["id"] = "buried_stones"
		middle["blocked_by"] = ["stones_all_taken"]
		(track["routes"] as Array).insert(1, middle))
	assert_eq(_track(sim, "binding_power")["route"], "stolen_stones")
	_world(sim).flags["standing_stones_guarded"] = 1
	sim.end_day()
	assert_eq(_track(sim, "binding_power")["route"], "buried_stones", "the first route no flag blocks")
	_world(sim).flags["stones_all_taken"] = 2
	sim.end_day()
	assert_eq(_track(sim, "binding_power")["route"], "old_bones")
	assert_eq(_facts(PlotHelpers.plot_events(sim, "route_changed")).map(func(f: Dictionary) -> String: return f["why"]),
		["blocked", "blocked"])


func test_after_the_deadline_each_track_takes_its_fallback() -> void:
	var sim := _sim_with(_no_finale)
	PlotHelpers.play_to(sim, 56)
	assert_eq(_track(sim, "risen_dead")["route"], "hollin_dead", "plot day 56 is the deadline, not past it")
	sim.end_day()
	assert_eq([_track(sim, "risen_dead")["route"], _track(sim, "risen_dead")["route_day"]], ["dead_livestock", 57])
	var by_deadline := PlotHelpers.plot_events(sim, "route_changed").filter(
		func(event: Dictionary) -> bool: return event["facts"]["why"] == "deadline")
	assert_eq(_facts(by_deadline).map(func(f: Dictionary) -> String: return f["track"]), ["risen_dead", "binding_power"],
		"progress never reached 25, so the stones never blocked stolen_stones")
	assert_eq(by_deadline[0]["day"], 57)


func test_at_the_weeks_end_only_the_active_route_grows() -> void:
	var sim := PlotHelpers.plot_sim(SEED)
	PlotHelpers.play_to(sim, 7)
	assert_eq(_track(sim, "risen_dead")["value"], 0, "growth comes at the week's end")
	sim.end_day()
	assert_eq(_track(sim, "risen_dead"), {"value": 1, "by_route": {"hollin_dead": 1}, "route": "hollin_dead", "route_day": 1})
	assert_eq(_track(sim, "binding_power")["value"], 0, "stolen_stones has no growth")
	_world(sim).flags["hollin_graves_salted"] = 8
	PlotHelpers.play_to(sim, 15)
	assert_eq(_track(sim, "risen_dead")["by_route"], {"hollin_dead": 1, "dead_livestock": 1},
		"the route in use grows, into its own amount")
	assert_eq(_track(sim, "risen_dead")["value"], 2)


# --- Progress and the stage ---------------------------------------------------


func test_progress_is_the_average_of_each_tracks_share_rounded_down() -> void:
	var plot := PlotContent.plot(PlotHelpers.plot_data(), "barrow_rising")
	var with := func(risen: int, binding: int) -> int:
		return Plots.progress(plot, {"tracks": {"risen_dead": {"value": risen}, "binding_power": {"value": binding}}})
	assert_eq(with.call(0, 0), 0)
	assert_eq(with.call(6, 2), 37, "50% and 25%")
	assert_eq(with.call(1, 1), 10, "8.3% and 12.5% make 10.4%, rounded down")
	assert_eq(with.call(30, 0), 50, "a track counts no more than full")
	assert_eq(with.call(12, 8), 100)


func test_the_stage_turns_at_40_and_75_and_never_goes_back() -> void:
	var sim := _sim_with(_no_finale)
	var running := PlotHelpers.running(sim)
	_track(sim, "risen_dead")["value"] = 800  # 80.08% of one track, 0 of the other: 40.04%
	sim.end_day()
	assert_eq([running["progress"], running["stage"], running["stage_day"]], [40, "the_dead_walk", 2])
	_track(sim, "risen_dead")["value"] = 0
	sim.end_day()
	assert_eq([running["progress"], running["best_progress"], running["stage"]], [0, 40, "the_dead_walk"],
		"a track falling does not turn the stage back")
	_track(sim, "risen_dead")["value"] = 999
	_track(sim, "binding_power")["value"] = 500
	sim.end_day()
	assert_eq(running["stage"], "the_rising")
	assert_eq(_facts(PlotHelpers.plot_events(sim, "stage_changed")), [
		{"plot": "barrow_rising", "stage": "the_dead_walk", "progress": 40},
		{"plot": "barrow_rising", "stage": "the_rising", "progress": 75}])


# --- Beat days ----------------------------------------------------------------


func test_beat_days_count_from_the_start_or_the_anchor_and_slide_past_the_tutorial_week() -> void:
	assert_eq(Plots.beat_days([6, 10], 1, -1, 8), [8, 12] as Array[int], "plot days 6 to 10 slide to 8 to 12")
	assert_eq(Plots.beat_days([12, 14], 1, -1, 8), [12, 14] as Array[int])
	assert_eq(Plots.beat_days([6, 10], 30, -1, 8), [35, 39] as Array[int], "plot day d is the start day plus d less 1")
	assert_eq(Plots.beat_days([2, 4], 1, 20, 8), [22, 24] as Array[int], "from an anchor, its day plus d")
	assert_eq(Plots.beat_days([0, 3], 1, 3, 8), [8, 11] as Array[int], "an anchored range slides too, keeping its width")


func test_a_beats_day_is_drawn_in_its_range_the_same_for_a_seed_and_spread_over_seeds() -> void:
	var data := PlotHelpers.plot_data({"calendar.months_in_campaign": 6})
	var days := {}
	for seed: int in range(1, 25):
		var sim := Simulation.new(data, seed)
		var day := int(_beat(sim, "hollin_graves")["day"])
		assert_between(day, 8, 12)
		assert_between(int(_beat(sim, "mill_lights")["day"]), 12, 14)
		days[day] = true
		if seed <= 2:
			assert_eq(int(_beat(Simulation.new(data, seed), "hollin_graves")["day"]), day, "the same seed draws the same day")
	assert_gte(days.size(), 4, "different seeds spread over the range")


func test_flag_and_progress_anchors_count_from_their_day() -> void:
	var sim := PlotHelpers.plot_sim(SEED)
	assert_eq([_beat(sim, "drowned_bell")["day"], _beat(sim, "standing_stones")["day"]], [-1, -1], "not anchored yet")
	PlotHelpers.play_to(sim, 9)
	_world(sim).flags["hollin_left_alone"] = 9
	_track(sim, "risen_dead")["value"] = 6
	sim.end_day()
	assert_eq(_beat(sim, "drowned_bell")["anchor_day"], 9, "the day the flag was set")
	assert_between(int(_beat(sim, "drowned_bell")["day"]), 11, 13)
	assert_eq(_beat(sim, "standing_stones")["anchor_day"], 10, "the morning progress reached 25")
	assert_between(int(_beat(sim, "standing_stones")["day"]), 10, 13)


# --- Beats appearing ----------------------------------------------------------


func test_a_beat_appears_on_its_day_once_and_takes_its_group() -> void:
	var sim := PlotHelpers.plot_sim(SEED)
	var day := int(_beat(sim, "hollin_graves")["day"])
	PlotHelpers.play_to(sim, day - 1)
	assert_eq(_beat(sim, "hollin_graves")["appeared"], -1)
	sim.end_day()
	assert_eq(_beat(sim, "hollin_graves")["appeared"], day)
	assert_eq(PlotHelpers.running(sim)["groups"], {"first_sign": "hollin_graves"})
	PlotHelpers.play_to(sim, 30)
	var appeared: Array = _facts(PlotHelpers.plot_events(sim, "beat_appeared")).map(
		func(f: Dictionary) -> String: return f["beat"])
	assert_eq(appeared.count("hollin_graves"), 1, "a beat never appears twice")
	assert_false(appeared.has("mill_lights"), "its group went to hollin_graves")
	assert_eq(_beat(sim, "mill_lights")["appeared"], -1)


func test_on_the_same_morning_the_lowest_priority_of_a_group_appears() -> void:
	var same_day := func(content: Dictionary, mill_priority: int) -> void:
		PlotHelpers.beat_in(content, "barrow_rising", "hollin_graves")["appear"]["days"] = [9, 9]
		PlotHelpers.beat_in(content, "barrow_rising", "mill_lights")["appear"]["days"] = [9, 9]
		PlotHelpers.beat_in(content, "barrow_rising", "mill_lights")["priority"] = mill_priority
	var sim := _sim_with(same_day.bind(2))
	PlotHelpers.play_to(sim, 9)
	assert_eq(PlotHelpers.running(sim)["groups"], {"first_sign": "hollin_graves"})
	sim = _sim_with(same_day.bind(0))
	PlotHelpers.play_to(sim, 9)
	assert_eq(PlotHelpers.running(sim)["groups"], {"first_sign": "mill_lights"})
	PlotHelpers.play_to(sim, 15)
	assert_eq(_beat(sim, "hollin_graves")["appeared"], -1, "the rest of the group never appears")


func test_a_beat_waits_for_its_flags() -> void:
	var sim := _sim_with(func(content: Dictionary) -> void:
		var mill := PlotHelpers.beat_in(content, "barrow_rising", "mill_lights")
		mill["variant_group"] = ""
		mill["requires"] = ["mill_watch_kept"]
		mill["excludes"] = ["mill_burned"])
	PlotHelpers.play_to(sim, 16)
	assert_eq(_beat(sim, "mill_lights")["appeared"], -1, "its day has passed, but a flag it needs is not set")
	_world(sim).flags["mill_watch_kept"] = 16
	sim.end_day()
	assert_eq(_beat(sim, "mill_lights")["appeared"], 17)
	sim = _sim_with(func(content: Dictionary) -> void:
		var mill := PlotHelpers.beat_in(content, "barrow_rising", "mill_lights")
		mill["variant_group"] = ""
		mill["excludes"] = ["mill_burned"])
	_world(sim).flags["mill_burned"] = 1
	PlotHelpers.play_to(sim, 20)
	assert_eq(_beat(sim, "mill_lights")["appeared"], -1, "a flag it excludes is set")


func test_a_route_beat_waits_past_its_day_until_its_route_is_in_use() -> void:
	var sim := _sim_with(func(content: Dictionary) -> void:
		var mill := PlotHelpers.beat_in(content, "barrow_rising", "mill_lights")
		mill["variant_group"] = ""
		mill["route"] = "dead_livestock")
	PlotHelpers.play_to(sim, 16)
	assert_eq(_beat(sim, "mill_lights")["appeared"], -1)
	_world(sim).flags["hollin_graves_salted"] = 16
	sim.end_day()
	assert_eq(_beat(sim, "mill_lights")["appeared"], 17, "the morning its route came into use")


func test_a_visit_appears_on_its_day_and_a_ripple_entry_appears_with_nothing_to_post() -> void:
	var sim := PlotHelpers.plot_sim(SEED)
	PlotHelpers.play_to(sim, 40)
	var appeared := PlotHelpers.plot_events(sim, "beat_appeared")
	var stranger := appeared.filter(func(event: Dictionary) -> bool: return event["facts"]["beat"] == "quiet_stranger")
	assert_eq(stranger.size(), 1, "the visit comes once (P6)")
	assert_eq(_beat(sim, "quiet_stranger")["appeared"], _beat(sim, "quiet_stranger")["day"], "on its drawn day")
	assert_eq(_beat(sim, "quiet_stranger")["slips"], {}, "a visit posts nothing")
	var ripple := appeared.filter(func(event: Dictionary) -> bool: return event["facts"]["beat"] == "whispers_at_the_mill")
	assert_eq(ripple.size(), 1)
	assert_eq(ripple[0]["facts"]["entry"], "ripple")
	assert_eq(_beat(sim, "whispers_at_the_mill")["slips"], {}, "nothing to post, so nothing resolves")
	assert_false(PlotHelpers.plot_events(sim, "beat_resolved").any(
		func(event: Dictionary) -> bool: return event["facts"]["beat"] == "whispers_at_the_mill"))


# --- Windows and the ignored band ---------------------------------------------


func test_when_a_window_closes_each_slip_resolves_as_ignored() -> void:
	var sim := PlotHelpers.plot_sim(SEED)
	var appeared := int(_beat(sim, "hollin_graves")["day"])
	PlotHelpers.play_to(sim, appeared + 11)
	assert_eq(_beat(sim, "hollin_graves")["slips"], {}, "the window is open")
	var risen := int(_track(sim, "risen_dead")["value"])
	sim.end_day()
	var closed := appeared + 12
	assert_eq(_beat(sim, "hollin_graves")["slips"], {"graves": {"band": "ignored", "day": closed},
		"bells": {"band": "ignored", "day": closed}}, "each slip on its own")
	assert_eq(_world(sim).flags["hollin_left_alone"], closed)
	assert_eq(_without_the_stranger(PlotHelpers.running(sim)["flags_set"]), ["hollin_left_alone"])
	assert_eq(int(_track(sim, "risen_dead")["value"]), risen + 4, "2 for each slip")
	assert_eq(int(_track(sim, "risen_dead")["by_route"]["hollin_dead"]), risen + 4, "to the beat's own route")
	assert_eq(_world(sim).awareness, 2)
	assert_eq(_world(sim).reactions_fired, [2])
	var resolved := PlotHelpers.plot_events(sim, "beat_resolved")
	assert_eq(resolved.size(), 2)
	assert_eq(resolved[0]["day"], closed)
	assert_eq(resolved[0]["facts"], {"plot": "barrow_rising", "beat": "hollin_graves", "slip": "graves", "band": "ignored",
		"flags": ["hollin_left_alone"], "tracks": {"risen_dead": 2}, "awareness": 1})


func test_a_change_to_a_track_the_beat_has_no_route_on_goes_to_its_route_in_use() -> void:
	var sim := _sim_with(func(content: Dictionary) -> void:
		var slip := PlotHelpers.slip_in(content, "barrow_rising", "hollin_graves", "graves")
		slip["bands"]["ignored"]["tracks"] = {"binding_power": 3, "risen_dead": -50})
	var appeared := int(_beat(sim, "hollin_graves")["day"])
	_world(sim).flags["stones_all_taken"] = 1
	PlotHelpers.play_to(sim, appeared + 12)
	assert_eq(int(_track(sim, "binding_power")["by_route"]["old_bones"]) >= 3, true, "to old_bones, the route in use")
	assert_false((_track(sim, "binding_power")["by_route"] as Dictionary).has("stolen_stones"))
	assert_eq(int(_track(sim, "risen_dead")["by_route"]["hollin_dead"]), 2, "0 after the fall, then the bells' 2")


func test_a_track_never_falls_below_zero() -> void:
	var sim := _sim_with(func(content: Dictionary) -> void:
		for slip: String in ["graves", "bells"]:
			PlotHelpers.slip_in(content, "barrow_rising", "hollin_graves", slip)["bands"]["ignored"]["tracks"] = {"risen_dead": -50})
	var appeared := int(_beat(sim, "hollin_graves")["day"])
	PlotHelpers.play_to(sim, appeared + 12)
	assert_eq([_track(sim, "risen_dead")["value"], _track(sim, "risen_dead")["by_route"]["hollin_dead"]], [0, 0])


func test_awareness_is_held_between_0_and_100_and_each_reaction_fires_once() -> void:
	var sim := PlotHelpers.plot_sim(SEED)
	Plots._add_awareness(sim, 3)
	assert_eq(_world(sim).reactions_fired, [2])
	Plots._add_awareness(sim, -3)
	Plots._add_awareness(sim, 3)
	assert_eq(_world(sim).reactions_fired, [2], "reaching 2 again fires nothing")
	Plots._add_awareness(sim, 500)
	assert_eq([_world(sim).awareness, _world(sim).reactions_fired], [100, [2, 4]])
	Plots._add_awareness(sim, -500)
	assert_eq(_world(sim).awareness, 0)


# --- The finale ---------------------------------------------------------------


func test_the_sample_played_with_nobody_at_the_desk_is_lost_with_both_its_places() -> void:
	var sim := PlotHelpers.plot_sim(SEED)
	PlotHelpers.play_to(sim, FINALE_DAY)
	assert_eq(PlotHelpers.running(sim)["finale"], {"set_day": FINALE_DAY, "night": FINALE_DAY},
		"set the morning every track is full, for tonight")
	assert_eq(_facts(PlotHelpers.plot_events(sim, "finale_set")), [{"plot": "barrow_rising", "night": FINALE_DAY}])
	sim.end_day()
	assert_eq(PlotHelpers.running(sim), {})
	assert_eq(sim.fallen_places, {"temple": {"plot": "barrow_rising", "day": FINALE_DAY},
		"market_square": {"plot": "barrow_rising", "day": FINALE_DAY}})
	assert_eq(_facts(PlotHelpers.plot_events(sim, "place_fell")), [
		{"plot": "barrow_rising", "place": "temple", "part": "graveyard_host"},
		{"plot": "barrow_rising", "place": "market_square", "part": "bone_circle"}])
	assert_eq(_facts(PlotHelpers.plot_events(sim, "plot_ended")), [{"plot": "barrow_rising", "result": "town_broken",
		"places_lost": ["temple", "market_square"]}])
	assert_eq(_world(sim).flags["barrow_took_thornwick"], FINALE_DAY)
	assert_eq(_world(sim).awareness, 5, "2 from the Hollin slips, 1 from the stones, 2 from the result")
	var ended: Dictionary = _world(sim).history[0]
	assert_eq([ended["plot"], ended["start_day"], ended["end_day"], ended["result"], ended["lessons"]],
		["barrow_rising", 1, FINALE_DAY, "town_broken", []])
	assert_has(ended["flags"], "grieve_let_go", "the stranger nobody heard was let go (P6)")
	assert_eq(_without_the_stranger(ended["flags"]), ["hollin_left_alone", "stones_all_taken", "barrow_took_thornwick"])


func test_a_finale_set_early_stops_beats_and_ends_that_night_with_open_slips_ignored() -> void:
	var sim := PlotHelpers.plot_sim(SEED)
	var appeared := int(_beat(sim, "hollin_graves")["day"])
	PlotHelpers.play_to(sim, appeared + 1)
	_fill_tracks(sim)
	var risen := int(_track(sim, "risen_dead")["value"])
	sim.end_day()
	assert_eq(PlotHelpers.running(sim)["finale"]["night"], appeared + 2)
	assert_eq(_beat(sim, "mill_lights")["appeared"], -1)
	assert_eq(_track(sim, "risen_dead")["value"], risen)
	sim.end_day()
	var resolved := PlotHelpers.plot_events(sim, "beat_resolved")
	assert_eq(_facts(resolved).map(func(f: Dictionary) -> String: return f["slip"]), ["graves", "bells"])
	assert_eq(_facts(resolved).map(func(f: Dictionary) -> Dictionary: return f["tracks"]), [{}, {}],
		"its track changes are dropped: the tracks are done with")
	assert_true(_world(sim).has_flag("hollin_left_alone"), "its flags still apply")
	assert_eq(_world(sim).awareness, 4, "and its awareness: 1 and 1, and 2 from the result")
	assert_has(_world(sim).history[0]["flags"], "hollin_left_alone")
	assert_false(PlotHelpers.plot_events(sim, "beat_appeared").any(
		func(event: Dictionary) -> bool: return int(event["day"]) > appeared + 1), "no beat appears once the finale is set")


func test_a_removing_flag_spares_its_place_and_the_result_follows_the_places_lost() -> void:
	var sim := PlotHelpers.plot_sim(SEED)
	PlotHelpers.play_to(sim, 3)
	_world(sim).flags["stones_broken"] = 3
	_fill_tracks(sim)
	PlotHelpers.play_days(sim, 2)
	assert_eq(sim.fallen_places.keys(), ["temple"])
	assert_eq(_world(sim).history[0]["result"], "town_scarred")
	assert_eq(_world(sim).awareness, 1)
	sim = _sim_with(func(content: Dictionary) -> void:
		PlotHelpers.plot_in(content, "barrow_rising")["finale"]["parts"][0]["removed_by"] = ["hollin_graves_salted"])
	_world(sim).flags["stones_broken"] = 1
	_world(sim).flags["hollin_graves_salted"] = 1
	_fill_tracks(sim)
	PlotHelpers.play_days(sim, 2)
	assert_eq(sim.fallen_places, {})
	assert_eq(_world(sim).history[0]["result"], "town_held")
	assert_eq(_facts(PlotHelpers.plot_events(sim, "plot_ended"))[0]["places_lost"], [])


# --- The next plot ------------------------------------------------------------


func test_the_next_plot_starts_after_its_gap_and_modifiers_and_worse() -> void:
	var sim := PlotHelpers.plot_sim(SEED)
	PlotHelpers.play_to(sim, FINALE_DAY + 1)
	var expected_day := FINALE_DAY + 1 + 14 - 7 + 3
	assert_eq(_world(sim).next, {"plot": "cold_harvest", "day": expected_day, "worse_percent": 20},
		"after town_broken, 7 days sooner and 20% worse; with hollin_left_alone set, 3 days later")
	PlotHelpers.play_to(sim, expected_day - 1)
	assert_eq(PlotHelpers.running(sim), {})
	sim.end_day()
	assert_eq([PlotHelpers.running(sim)["plot"], PlotHelpers.running(sim)["start_day"]], ["cold_harvest", expected_day])
	assert_eq(_world(sim).next, {})
	assert_eq(_track(sim, "blighted_fields")["value"], 2, "20% of 6, rounded down, and its first morning: a clock grows each morning")
	assert_eq(_track(sim, "blighted_fields")["by_route"], {"rotting_barns": 2}, "given to its first route")
	assert_eq(_facts(PlotHelpers.plot_events(sim, "plot_started"))[1]["worse_percent"], 20)
	assert_eq(_world(sim).awareness, 5, "awareness carries over as it is")


func test_a_modifier_whose_condition_fails_does_nothing() -> void:
	var sim := PlotHelpers.plot_sim(SEED)
	PlotHelpers.play_to(sim, 3)
	_world(sim).flags["stones_broken"] = 3
	_fill_tracks(sim)
	PlotHelpers.play_days(sim, 2)
	assert_eq(_world(sim).history[0]["result"], "town_scarred")
	assert_eq(_world(sim).history[0]["end_day"], 4)
	assert_eq(_world(sim).next, {"plot": "cold_harvest", "day": 4 + 1 + 14, "worse_percent": 0},
		"neither modifier holds: not town_broken, and hollin_left_alone is not set")


func test_a_plot_never_starts_before_the_next_day_and_worse_is_held_at_the_cap() -> void:
	var sim := _sim_with(func(content: Dictionary) -> void:
		var start: Dictionary = PlotHelpers.plot_in(content, "cold_harvest")["start"]
		start["gap_days"] = 0
		start["modifiers"][0]["days"] = -30
		start["modifiers"][0]["result"] = ""
		start["modifiers"][0]["worse_percent"] = 60
		start["modifiers"][1]["flags"] = []
		start["modifiers"][1]["days"] = 0
		start["modifiers"][1]["worse_percent"] = 50)
	PlotHelpers.play_to(sim, 3)
	_fill_tracks(sim)
	sim.end_day()
	sim.end_day()
	assert_eq(_world(sim).history[0]["end_day"], 4)
	var running := PlotHelpers.running(sim)
	assert_eq([running["plot"], running["start_day"], running["worse_percent"]], ["cold_harvest", 5, 90],
		"30 days sooner is no sooner than the next day; 60% and 50% worse are held at 90%")
	assert_eq(_track(sim, "blighted_fields")["value"], 6, "90% of 6, rounded down, and its first morning")


func test_with_no_plot_to_follow_none_runs() -> void:
	var sim := PlotHelpers.plot_sim(SEED)
	PlotHelpers.play_to(sim, FINALE_DAY + 12)
	_fill_tracks(sim)
	PlotHelpers.play_days(sim, 2)
	assert_eq(_world(sim).history.map(func(ended: Dictionary) -> String: return ended["plot"]),
		["barrow_rising", "cold_harvest"])
	assert_eq([_world(sim).next, _world(sim).running], [{}, {}])
	var count := PlotHelpers.plot_events(sim).size()
	PlotHelpers.play_days(sim, 10)
	assert_eq(PlotHelpers.plot_events(sim).size(), count, "nothing more happens")


# --- The switch and the content -----------------------------------------------


func test_with_plots_off_nothing_happens() -> void:
	var sim := PlotHelpers.plot_sim(SEED, {"plots.enabled": false})
	PlotHelpers.play_days(sim, 20)
	assert_null(sim.plot_world)
	assert_eq(PlotHelpers.plot_events(sim), [] as Array[Dictionary])
	assert_eq(Plots.saved(sim), {})


func test_turning_plots_off_mid_plot_pauses_it() -> void:
	var sim := PlotHelpers.plot_sim(SEED)
	PlotHelpers.play_to(sim, 10)
	var before := JSON.stringify(SaveState.write(sim.plot_world), "", true)
	var count := PlotHelpers.plot_events(sim).size()
	sim.tuning = sim.tuning.with_overrides({"plots.enabled": false})
	PlotHelpers.play_days(sim, 20)
	assert_eq(JSON.stringify(SaveState.write(sim.plot_world), "", true), before, "its state is kept as it was")
	assert_eq(PlotHelpers.plot_events(sim).size(), count)


func test_the_loaded_plots_are_the_same_after_a_whole_plot() -> void:
	var sim := PlotHelpers.plot_sim(SEED)
	var before := JSON.stringify(sim.data.plots, "", true)
	PlotHelpers.play_to(sim, FINALE_DAY + 1)
	assert_eq(JSON.stringify(sim.data.plots, "", true), before)
	assert_true((sim.data.plots[0]["tracks"] as Array).is_read_only(), "and read-only still")


## The flags set, without the let-go flag of the stranger who comes to the
## desk on a day of his own (P6), which falls among them by the seed.
func _without_the_stranger(flags: Array) -> Array:
	return flags.filter(func(flag: Variant) -> bool: return str(flag) != "grieve_let_go")
