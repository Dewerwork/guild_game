extends GutTest
## Navigation (regional map M3; regional-map-build-brief.md section 8): the
## trip a party really walks, cell by cell, worked out at dispatch on its own
## generator. The Guide offers the next cell, the party takes it at its follow
## chance or drifts; it can be lost without knowing, set right by a way or a
## landmark, notice at a day's end, lose heart, or reach the wrong place. The
## road is then the cells it crossed, and a walk that never reached the work
## comes home as "Turned back" or "Found nothing there".

const H := preload("res://tests/helpers.gd")
const ON := {"region.enabled": true, "route.enabled": true, "nav.enabled": true, "resolution.layers": true}
## A village three days north, on the north road and off it.
const PLACE := "westcombe"
## Every clue taken: the follow chance held at 100.
const SURE := {"nav.follow_min": 100, "nav.follow_max": 100}
## Hardly a clue taken.
const BLIND := {"nav.follow_min": 1, "nav.follow_max": 1}


func _region() -> Region:
	return Region.map()


func _tuning(overrides: Dictionary = {}) -> Tuning:
	var all := ON.duplicate()
	all.merge(overrides, true)
	return H.brief_tuning(all)


func _person(id: String, fields: Dictionary = {}) -> Dictionary:
	var out := {"temperament": {"courage": 50, "ambition": 50, "discipline": 50}}
	out.merge(fields, true)
	return H.adventurer(id, "Fighter", "D", out)


## A sim with one quest at a region place, posted as q1, and a1 and a2.
func _sim(place: String = PLACE, overrides: Dictionary = {}, people: Array = [], quest_fields: Dictionary = {}) -> Simulation:
	var all := ON.duplicate()
	all.merge(overrides, true)
	if people.is_empty():
		people = [_person("a1"), _person("a2")]
	var fields := {"region_place": place, "party_size": people.size(), "visible_tags": []}
	fields.merge(quest_fields, true)
	var sim := H.quiet_sim(fields, people, all)
	H.post(sim, "q1", "D", people.size())
	return sim


func _members(sim: Simulation, ids: Array) -> Array[Adventurer]:
	var out: Array[Adventurer] = []
	for id: String in ids:
		out.append(sim.find_adventurer(id))
	return out


## The resolver's context for a party about to set out on q1, with the route
## it takes, as dispatch makes it.
func _ctx(sim: Simulation, ids: Array = ["a1", "a2"], party_id: int = 7) -> Dictionary:
	var quest: Quest = sim.quests["q1"]
	var members := _members(sim, ids)
	var party := Party.new()
	party.id = party_id
	RoutePlans.note_dispatch(sim, quest, party, members)
	var ctx := sim._resolve_context(quest, members, [], Talents.combine(members, sim.data), party_id)
	ctx["route"] = Navigation.route_of(sim, quest, party)
	return ctx


func _cell(entry: Array) -> Vector2i:
	return Vector2i(int(entry[0]), int(entry[1]))


func _cells(trip: Dictionary, from: int, to: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var cells: Array = trip["cells"]
	for i: int in range(from, to):
		out.append(_cell(cells[i]))
	return out


## The first cell on the map with this terrain, survey and no way.
func _off_way(terrain: String, survey: String) -> Vector2i:
	var region := _region()
	for y: int in range(region.size):
		for x: int in range(region.size):
			var cell := Vector2i(x, y)
			if region.terrain(cell) == terrain and region.survey(cell) == survey and region.way(cell).is_empty() \
					and not region.is_landmark(cell):
				return cell
	return RoutePlans.NO_CELL


## A trip a test fixes: out a step and back, ending as reached says.
func _fixed_trip(reached: String) -> Dictionary:
	var guild := _region().guild
	return {"cells": [[guild.x, guild.y, 0.0], [guild.x, guild.y - 1, 0.3], [guild.x, guild.y, 0.6]], "turn": 1,
		"out_days": 0.3, "back_days": 0.3, "out_unhurried": 0.3, "back_unhurried": 0.3, "reached": reached,
		"wrong_cell": [guild.x, guild.y - 1] if reached == Navigation.WRONG_PLACE else [], "lost_times": 1,
		"noticed_times": 0, "doubt": 0.0, "planned_out_days": 3.0, "planned_back_days": 3.0}


# --- The switch --------------------------------------------------------------------


func test_navigation_is_off_in_the_fixture_and_needs_the_routes() -> void:
	assert_false(Navigation.on(H.brief_tuning()))
	assert_true(Navigation.on(_tuning()))
	assert_false(Navigation.on(_tuning({"route.enabled": false})), "the walk follows a route planned at dispatch")


func test_with_navigation_off_no_trip_is_walked() -> void:
	var sim := _sim(PLACE, {"nav.enabled": false})
	sim.offer("q1", ["a1", "a2"], [])
	assert_true(sim.dispatch("q1", ["a1", "a2"], [])["ok"])
	assert_eq((sim.parties[0] as Party).trip, {})


# --- The follow chance (NAV-3) and realizing (ARR-2) -------------------------------


func test_the_follow_chance_reads_the_ground_the_party_and_the_map() -> void:
	var region := _region()
	var tuning := _tuning()
	var known := region.survey_states()
	var charted := _off_way("plains", "charted")
	var blank := _off_way("plains", "blank")
	assert_ne(charted, RoutePlans.NO_CELL)
	assert_ne(blank, RoutePlans.NO_CELL)
	assert_eq(Navigation.follow_chance(region, charted, known, "summer", 0.0, tuning), 95, "plains 85, charted +10")
	assert_eq(Navigation.follow_chance(region, blank, known, "summer", 0.0, tuning), 70, "plains 85, blank -15")
	assert_eq(Navigation.follow_chance(region, charted, known, "winter", 0.0, tuning), 85, "snow hides the way: -10")
	assert_eq(Navigation.follow_chance(region, charted, known, "summer", -30.0, tuning), 65, "the party's points")
	assert_eq(Navigation.follow_chance(region, blank, known, "summer", -60.0, tuning), 30, "never below nav.follow_min")
	var road := RoutePlans.NO_CELL
	for cell: Vector2i in [region.guild, region.guild + Vector2i(0, -1), region.guild + Vector2i(1, 0)]:
		if region.way(cell) == "road":
			road = cell
	assert_ne(road, RoutePlans.NO_CELL, "a road leaves the guild")
	assert_eq(Navigation.follow_chance(region, road, known, "winter", 0.0, tuning), 98, "a road, held at nav.follow_max")


func test_the_party_terms_count_skill_nerve_and_morale() -> void:
	var sim := _sim(PLACE, {}, [_person("a1", {"temperament": {"courage": 90, "ambition": 50, "discipline": 50}}),
		_person("a2", {"temperament": {"courage": 90, "ambition": 50, "discipline": 50}})])
	var terms := Navigation.party_terms(_members(sim, ["a1", "a2"]), sim.quests["q1"], sim.data)
	assert_almost_eq(float(terms["limit"]), 50.0 + 0.5 * 40.0, 0.001, "doubt.limit_base, more for Courage above the middle")
	assert_false(bool(terms["heroic"]), "nobody's life hangs on the job")


func test_the_chance_to_see_it_is_the_wrong_place() -> void:
	var tuning := _tuning()
	var terms := {"perception": 1, "survival": 2, "lore": 0}
	assert_eq(Navigation.realize_chance(terms, 0, tuning), 40 + 8 + 10)
	assert_eq(Navigation.realize_chance(terms, 5, tuning), 40 + 8 + 10 + 30, "the clerk's notes count, three at most")
	assert_eq(Navigation.realize_chance({"perception": -3, "survival": -3, "lore": -3}, 0, tuning), 5, "never below 5")


# --- The walk ----------------------------------------------------------------------


func test_a_party_that_takes_every_clue_walks_its_route_there_and_home() -> void:
	var sim := _sim(PLACE, SURE)
	var ctx := _ctx(sim)
	var route: Dictionary = ctx["route"]
	var trip := Navigation.walk(ctx)
	var turn := int(trip["turn"])
	assert_eq(str(trip["reached"]), Navigation.SITE)
	assert_eq(int(trip["lost_times"]), 0)
	assert_eq(_cells(trip, 0, turn + 1), route["out"] as Array[Vector2i], "out on the route taken")
	assert_eq(_cells(trip, turn, (trip["cells"] as Array).size()), route["back"] as Array[Vector2i], "home on the route home")
	var region := _region()
	var costs := Routes.table(region, sim.tuning, "spring",
		{"off_way": float(Navigation.party_terms(_members(sim, ["a1", "a2"]), sim.quests["q1"], sim.data)["off_way"])})
	assert_almost_eq(float(trip["out_unhurried"]), Routes.walk_days(region, route["out"], costs), 0.02,
		"each step its cell's days, in the season, for this party")


func test_every_step_is_to_a_neighbour_and_every_walk_comes_home() -> void:
	var region := _region()
	var reached := {}
	for place: String in [PLACE, "kell", "coldwater", "sallow"]:
		for seed: int in [1, 2, 3]:
			var sim := _sim(place, BLIND)
			sim.rng_seed = seed
			var trip := Navigation.walk(_ctx(sim))
			reached[str(trip["reached"])] = true
			var cells: Array = trip["cells"]
			assert_eq(_cell(cells[0]), region.guild)
			assert_eq(_cell(cells[cells.size() - 1]), region.guild, "home is found at the guild (%s)" % place)
			for i: int in range(1, cells.size()):
				var step := _cell(cells[i]) - _cell(cells[i - 1])
				assert_true(maxi(absi(step.x), absi(step.y)) == 1, "a step to a neighbour")
				assert_true(region.terrain(_cell(cells[i])) != "lake" or not region.places_at(_cell(cells[i])).is_empty(),
					"never into a lake")
				assert_true(float(cells[i][2]) >= float(cells[i - 1][2]), "the days only run on")
			assert_gt(int(trip["lost_times"]), 0, "a party that takes no clue goes astray")
	assert_true(reached.size() >= 1)


func test_the_walk_is_the_partys_own_and_the_same_each_time() -> void:
	var first := Navigation.walk(_ctx(_sim(PLACE, BLIND)))
	var again := Navigation.walk(_ctx(_sim(PLACE, BLIND)))
	assert_eq(JSON.stringify(first), JSON.stringify(again))
	var other := Navigation.walk(_ctx(_sim(PLACE, BLIND), ["a1", "a2"], 8))
	assert_ne(JSON.stringify(first), JSON.stringify(other), "another party walks its own way")


func test_doubt_past_its_limit_turns_them_for_home() -> void:
	var trip := Navigation.walk(_ctx(_sim(PLACE, {"doubt.limit_base": -1000.0})))
	assert_eq(str(trip["reached"]), Navigation.TURNED_BACK, "past the limit at the first day's end")
	assert_true(float(trip["out_days"]) >= 1.0 and float(trip["out_days"]) < 2.0, "turned the next morning")
	var cells: Array = trip["cells"]
	assert_eq(_cell(cells[cells.size() - 1]), _region().guild)


func test_a_heroic_member_goes_on_while_lives_are_at_stake() -> void:
	var sim := _sim(PLACE, {"doubt.limit_base": -1000.0}, [_person("a1", {"heroic": true}), _person("a2")],
		{"at_risk": true})
	var trip := Navigation.walk(_ctx(sim))
	assert_ne(str(trip["reached"]), Navigation.TURNED_BACK, "doubt is no matter to them")


# --- The road from the trip (CHG-2) ------------------------------------------------


func test_the_road_is_the_cells_walked() -> void:
	var sim := _sim(PLACE, SURE)
	var trip := Navigation.walk(_ctx(sim))
	var road := Roads.from_trip(trip, sim.quests["q1"], sim.data, null, 1)
	var region := _region()
	var cells: Array = trip["cells"]
	var turn := int(trip["turn"])
	var worst := 1
	var on_way := {}
	for i: int in range(1, turn + 1):
		var cell := _cell(cells[i])
		worst = maxi(worst, Routes.danger_at(region, cell, "spring", sim.data))
		for way_id: Variant in region.ways_at(cell):
			if not sim.data.road_def(str(way_id)).is_empty():
				on_way[str(way_id)] = true
	assert_eq(int(road["danger_rank"]), worst, "the worst cell crossed on the way out, in its season")
	assert_true(road.has("danger_rank_back"))
	assert_eq(int(Roads.home_of(road)["danger_rank"]), int(road["danger_rank_back"]), "the way home has its own")
	if not on_way.is_empty():
		assert_true(on_way.has(str(road["id"])), "named for the data road walked furthest")
	var weights := 0
	for entry: Dictionary in road["encounters"]:
		weights += int(entry["weight"])
	assert_gt(weights, 0, "what can be met comes from the cells crossed")


func test_terrain_gives_its_tags_where_enough_of_it_was_crossed() -> void:
	var sim := _sim(PLACE)
	var forest := _off_way("forest", "charted")
	var cells: Array = [[_region().guild.x, _region().guild.y, 0.0]]
	for i: int in range(4):
		cells.append([forest.x, forest.y, 0.1 * float(i + 1)])
	var trip := {"cells": cells, "turn": 4}
	var road := Roads.from_trip(trip, sim.quests["q1"], sim.data, null, 1)
	assert_has(road["tags_out"], "wilderness", "four forest cells off the ways: region.tag_min_cells")
	var short := {"cells": cells.slice(0, 4), "turn": 3}
	assert_does_not_have(Roads.from_trip(short, sim.quests["q1"], sim.data, null, 1)["tags_out"], "wilderness")


# --- At dispatch -------------------------------------------------------------------


func test_a_party_sent_walks_its_trip_and_keeps_it_hidden() -> void:
	var sim := _sim()
	sim.offer("q1", ["a1", "a2"], [])
	assert_true(sim.dispatch("q1", ["a1", "a2"], [])["ok"])
	var party: Party = sim.parties[0]
	assert_false(party.trip.is_empty(), "the trip is walked at dispatch")
	assert_eq(_cell((party.trip["cells"] as Array)[0]), _region().guild)
	assert_false(JSON.stringify(sim.view()).contains("\"turn\""), "no view shows the trip")
	var loaded := Simulation.from_save(sim.data, JSON.parse_string(JSON.stringify(sim.snapshot())))
	assert_eq(JSON.stringify((loaded.parties[0] as Party).trip), JSON.stringify(JSON.parse_string(JSON.stringify(party.trip))),
		"saved")


func test_the_walk_moves_no_draw_but_its_own() -> void:
	var states: Array = []
	for nav: bool in [true, false]:
		var sim := _sim(PLACE, {"nav.enabled": nav})
		sim.offer("q1", ["a1", "a2"], [])
		sim.dispatch("q1", ["a1", "a2"], [])
		states.append(sim.rng.state)
	assert_eq(states[0], states[1], "one main draw per dispatch, walked or not")


func test_lost_heart_never_reaches_the_work_and_says_so() -> void:
	var sim := _sim()
	sim.offer("q1", ["a1", "a2"], [])
	H.force_layer_rolls(sim, {"travel": 1})
	sim.forced_layer_rolls[0]["trip"] = _fixed_trip(Navigation.TURNED_BACK)
	assert_true(sim.dispatch("q1", ["a1", "a2"], [])["ok"])
	var party: Party = sim.parties[0]
	assert_false(party.reached_work)
	assert_eq(party.outcome_name(), "Turned back")
	assert_eq(str(party.tier["id"]), Resolver.RETREAT, "counted as a retreat")
	assert_eq(party.return_day, party.depart_day + 1, "home after the days walked, at least one")
	var said := _said(party, sim)
	assert_true((sim.data.debrief_layers["lost_heart"] as Array).any(func(text: String) -> bool: return said.has(text)),
		"the way there tells it")


func test_the_wrong_place_finds_nothing_and_says_so_honestly() -> void:
	var sim := _sim()
	sim.offer("q1", ["a1", "a2"], [])
	H.force_layer_rolls(sim, {"travel": 1})
	sim.forced_layer_rolls[0]["trip"] = _fixed_trip(Navigation.WRONG_PLACE)
	assert_true(sim.dispatch("q1", ["a1", "a2"], [])["ok"])
	var party: Party = sim.parties[0]
	assert_false(party.reached_work)
	assert_eq(party.outcome_name(), "Found nothing there")
	assert_eq(str(party.tier["id"]), Resolver.RETREAT)
	var said := _said(party, sim)
	assert_true((sim.data.debrief_layers["found_nothing"] as Array).any(func(text: String) -> bool: return said.has(text)))


func test_the_wrong_place_can_hold_something_else() -> void:
	var sim := _sim()
	sim.offer("q1", ["a1", "a2"], [])
	H.force_layer_rolls(sim, {"travel": 1})
	var trip := _fixed_trip(Navigation.WRONG_PLACE)
	trip["found"] = "seed:1"
	sim.forced_layer_rolls[0]["trip"] = trip
	assert_true(sim.dispatch("q1", ["a1", "a2"], [])["ok"])
	var party: Party = sim.parties[0]
	assert_eq(party.outcome_name(), "Found something else", "what the true map held there (ARR-3, M8)")
	assert_eq(str(party.tier["id"]), Resolver.RETREAT)
	var said := _said(party, sim)
	assert_true((sim.data.debrief_layers["found_other"] as Array).any(func(text: String) -> bool: return said.has(text)))
	assert_false((sim.data.debrief_layers["found_nothing"] as Array).any(func(text: String) -> bool: return said.has(text)))


func test_a_rough_road_still_turns_them_back_first() -> void:
	var sim := _sim()
	sim.offer("q1", ["a1", "a2"], [])
	H.force_layer_rolls(sim, {"travel": 100})
	sim.forced_layer_rolls[0]["trip"] = _fixed_trip(Navigation.SITE)
	assert_true(sim.dispatch("q1", ["a1", "a2"], [])["ok"])
	var party: Party = sim.parties[0]
	assert_ne(party.outcome_name(), "Found nothing there", "the road's own tier stands")


func _said(party: Party, sim: Simulation) -> Array[String]:
	var out: Array[String] = []
	var members: Array = []
	for id: String in party.member_ids:
		members.append(sim.find_adventurer(id))
	for part: Dictionary in DebriefLayers.parts(party, sim.quests[party.quest_id], members, sim.data, "test"):
		for line: Dictionary in part["lines"]:
			out.append(str(line["text"]))
	return out
