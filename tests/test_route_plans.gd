extends GutTest
## The routes at dispatch (regional map M2; regional-map-build-brief.md
## section 7): the desk plans on what the clerk's map shows, through the
## clerk's waypoints; a party plans its own with what its Survival,
## Wilderness and nerve make of the ground, argues for it when it is better
## for them, and one draw at dispatch settles which it takes. The clerk's
## map never shows what a blank cell really holds.

const H := preload("res://tests/helpers.gd")
const ON := {"region.enabled": true, "route.enabled": true}
## A cautious party's own route keeps to the ways where the desk's leaves
## them (worked out on the real map).
const CAUTIOUS_PLACE := "coldwater"


func _region() -> Region:
	return Region.map()


func _tuning(overrides: Dictionary = {}) -> Tuning:
	var all := ON.duplicate()
	all.merge(overrides, true)
	return H.brief_tuning(all)


func _desk() -> Dictionary:
	return RoutePlans.costs(_tuning(), _region().survey_states())


## A sim with one quest at a region place and the people given, quiet.
func _sim(place: String, people: Array, overrides: Dictionary = {}) -> Simulation:
	var all := ON.duplicate()
	all.merge(overrides, true)
	return H.quiet_sim({"region_place": place, "party_size": people.size(), "visible_tags": []}, people, all)


func _timid(id: String) -> Dictionary:
	return H.adventurer(id, "Fighter", "D", {"temperament": {"courage": 20}})


func _bold(id: String, fields: Dictionary = {}) -> Dictionary:
	var out := {"temperament": {"courage": 60}}
	out.merge(fields, true)
	return H.adventurer(id, "Fighter", "D", out)


func _members(sim: Simulation, ids: Array) -> Array[Adventurer]:
	var out: Array[Adventurer] = []
	for id: String in ids:
		out.append(sim.find_adventurer(id))
	return out


## A blank cell with a way through it on the true map.
func _blank_way_cell() -> Vector2i:
	var region := _region()
	for y: int in range(region.size):
		for x: int in range(region.size):
			var cell := Vector2i(x, y)
			if region.survey(cell) == "blank" and not region.way(cell).is_empty():
				return cell
	return RoutePlans.NO_CELL


func test_the_desk_plans_on_what_its_map_shows() -> void:
	var region := _region()
	var cell := _blank_way_cell()
	assert_ne(cell, RoutePlans.NO_CELL, "the map has a way across country the survey left blank")
	var desk := _desk()
	assert_almost_eq(Routes.cell_days(region, region.index(cell), desk), 1.5 * region.cell_days, 0.0001,
		"a blank cell costs route.blank_days, whatever is there, with no way through it")
	var known := Vector2i(region.guild.x + 1, region.guild.y)
	assert_ne(region.survey(known), "blank")
	assert_almost_eq(Routes.cell_days(region, region.index(known), desk),
		Routes.cell_days(region, region.index(known), Routes.table(region, _tuning(), Routes.NO_SEASON)), 0.0001,
		"a charted cell costs what it costs")


func test_a_skilled_party_pays_less_off_the_ways_and_a_timid_one_is_cautious() -> void:
	var sim := _sim(CAUTIOUS_PLACE, [
		_bold("a1", {"field_skills": {"survival": 3}, "skills": {"wilderness": 3}}),
		_bold("a2"), _timid("a3"), _timid("a4")])
	var skilled := RoutePlans.party_terms(_members(sim, ["a1"]), sim.data)
	assert_almost_eq(float(skilled["off_way"]), 1.0 - 0.05 * 3 - 0.03 * 3, 0.0001)
	assert_false(skilled["cautious"])
	var plain := RoutePlans.party_terms(_members(sim, ["a2"]), sim.data)
	assert_almost_eq(float(plain["off_way"]), 1.0, 0.0001)
	var timid := RoutePlans.party_terms(_members(sim, ["a3", "a4"]), sim.data)
	assert_true(timid["cautious"], "mean Courage below temperament.low")
	sim.tuning = sim.tuning.with_overrides({"route.per_survival": 1.0})
	var held := RoutePlans.party_terms(_members(sim, ["a1"]), sim.data)
	assert_almost_eq(float(held["off_way"]), 0.6, 0.0001, "held at route.cross_least")


func test_a_route_through_waypoints_joins_the_shortest_legs() -> void:
	var region := _region()
	var desk := _desk()
	var to := region.place_cell("brindle")
	var point := Vector2i(region.guild.x, region.guild.y + 4)
	var straight := RoutePlans.through(desk, region.guild, to, [])
	var bent := RoutePlans.through(desk, region.guild, to, [[point.x, point.y]])
	assert_true((bent["cells"] as Array).has(point), "it passes through the waypoint")
	assert_eq(bent["cells"][0], region.guild)
	assert_eq(bent["cells"][(bent["cells"] as Array).size() - 1], to)
	var legs := float(Routes.shortest(region, region.guild, point, desk)["days"]) \
		+ float(Routes.shortest(region, point, to, desk)["days"])
	assert_almost_eq(float(bent["days"]), legs, 0.0001)
	assert_gte(float(bent["days"]), float(straight["days"]))
	assert_almost_eq(Routes.walk_days(region, bent["cells"], desk), float(bent["days"]), 0.0001)


func test_the_clerk_lays_waypoints_and_they_hold_until_the_party_is_sent() -> void:
	var sim := _sim("brindle", [_bold("a1")])
	H.post(sim, "q1", "D")
	var region := _region()
	var point := [region.guild.x, region.guild.y + 4]
	assert_true(sim.plan_route("q1", [point], [], false)["ok"])
	var view := sim.route_view("q1", ["a1"])
	assert_eq(view["out"]["points"], [point])
	assert_true((view["out"]["cells"] as Array).has(point))
	assert_eq(view["back"]["points"], [])
	assert_true(H.send(sim, "q1", ["a1"])["ok"])
	var party: Party = sim.parties[0]
	assert_true(party.route_out.has(point), "the plan shown is the clerk's")
	assert_eq(party.route_out[0], [region.guild.x, region.guild.y])
	var site := region.place_cell("brindle")
	assert_eq(party.route_out[party.route_out.size() - 1], [site.x, site.y])
	assert_eq(party.route_back[0], [site.x, site.y])
	assert_almost_eq(float(party.route_days["out"]), float(view["out"]["days"]), 0.01)
	assert_false(sim.route_plans.has("q1"), "the plan goes with them")


func test_a_plan_the_map_cannot_hold_is_refused() -> void:
	var sim := _sim("brindle", [_bold("a1")])
	assert_false(sim.plan_route("q1", [], [], false)["ok"], "not posted")
	H.post(sim, "q1", "D")
	assert_false(sim.plan_route("q1", [[-1, 3]], [], false)["ok"], "off the map")
	var many: Array = []
	for i: int in range(RoutePlans.MOST_POINTS + 1):
		many.append([30, 30])
	assert_false(sim.plan_route("q1", many, [], false)["ok"], "too many waypoints")
	var lake := _known_lake()
	assert_false(sim.plan_route("q1", [], [[lake.x, lake.y]], false)["ok"], "nobody can cross a lake the map shows")
	var theirs := sim.plan_route("q1", [], [], true)
	assert_false(theirs["ok"], "no party has offered a route of its own")
	assert_eq(sim.route_plans, {})


func _known_lake() -> Vector2i:
	var region := _region()
	for y: int in range(region.size):
		for x: int in range(region.size):
			if region.terrain(Vector2i(x, y)) == "lake" and region.survey(Vector2i(x, y)) != "blank" \
					and region.places_at(Vector2i(x, y)).is_empty():
				return Vector2i(x, y)
	return RoutePlans.NO_CELL


func test_a_cautious_party_argues_for_the_roads() -> void:
	var guide := _timid("a1")
	guide["voice"] = {"route_safer": ["Keep us on the road, clerk."]}
	var sim := _sim(CAUTIOUS_PLACE, [guide, _timid("a2")])
	H.post(sim, "q1", "D", 2)
	var offered := sim.offer("q1", ["a1", "a2"], [])
	assert_true(offered["ok"])
	var argued: Dictionary = offered["route"]
	assert_eq(argued["why"], "safer")
	assert_eq(argued["by"], "a1", "the one most skilled in Survival speaks, the first called on a tie")
	assert_eq(argued["line"], "Keep us on the road, clerk.", "in their own words")
	var view := sim.route_view("q1", ["a1", "a2"])
	assert_false((view["theirs"] as Dictionary).is_empty(), "their route is drawn beside the clerk's")
	assert_lt(RoutePlans.off_way_cells(RoutePlans.cells_of(view["theirs"]["out"])),
		RoutePlans.off_way_cells(RoutePlans.cells_of(view["out"]["cells"])), "it keeps to the ways more")
	assert_false(view["theirs"]["taken"])


func test_a_bold_party_content_with_the_plan_says_nothing() -> void:
	var sim := _sim(CAUTIOUS_PLACE, [_bold("a1"), _bold("a2")])
	H.post(sim, "q1", "D", 2)
	var offered := sim.offer("q1", ["a1", "a2"], [])
	assert_eq(offered["route"], {})
	assert_true(H.send(sim, "q1", ["a1", "a2"])["ok"])
	var party: Party = sim.parties[0]
	assert_true(party.route_kept)
	assert_eq(party.taken_out, party.route_out, "they take the clerk's route, with no draw")
	assert_eq(party.taken_back, party.route_back)


func test_the_clerk_can_take_their_route() -> void:
	var sim := _sim(CAUTIOUS_PLACE, [_timid("a1"), _timid("a2")])
	H.post(sim, "q1", "D", 2)
	var offered := sim.offer("q1", ["a1", "a2"], [])
	var argued: Dictionary = offered["route"]
	assert_true(sim.plan_route("q1", [], [], true)["ok"])
	var view := sim.route_view("q1", ["a1", "a2"])
	assert_true(view["theirs"]["taken"])
	assert_eq(view["argument"], {}, "nothing left to argue")
	assert_true(sim.dispatch("q1", ["a1", "a2"], [])["ok"])
	var party: Party = sim.parties[0]
	assert_true(party.route_theirs)
	assert_eq(party.route_out, view["theirs"]["out"], "the plan shown is theirs")
	assert_eq(party.taken_out, party.route_out)
	assert_almost_eq(float(party.route_days["out"]), float(argued["days_out"]), 0.01)


func test_a_party_that_would_rather_go_its_own_way_may_not_keep_to_the_plan() -> void:
	for keeps: bool in [true, false]:
		var chance := 100 if keeps else 0
		var sim := _sim(CAUTIOUS_PLACE, [_timid("a1"), _timid("a2")],
			{"route.keep_least": chance, "route.keep_most": chance})
		H.post(sim, "q1", "D", 2)
		var view := sim.route_view("q1", ["a1", "a2"])
		assert_true(H.send(sim, "q1", ["a1", "a2"])["ok"])
		var party: Party = sim.parties[0]
		assert_eq(party.route_kept, keeps)
		assert_eq(party.route_out, view["out"]["cells"], "the plan shown is the clerk's either way")
		assert_eq(party.taken_out, view["out"]["cells"] if keeps else view["theirs"]["out"])
		assert_eq(party.taken_back, view["back"]["cells"] if keeps else view["theirs"]["back"])


func test_the_draw_is_the_partys_own() -> void:
	var taken: Array = []
	var states: Array = []
	for routes: bool in [true, true, false]:
		var sim := _sim(CAUTIOUS_PLACE, [_timid("a1"), _timid("a2")], {"route.enabled": routes})
		H.post(sim, "q1", "D", 2)
		assert_true(H.send(sim, "q1", ["a1", "a2"])["ok"])
		taken.append((sim.parties[0] as Party).taken_out)
		states.append(sim.rng.state)
	assert_eq(taken[0], taken[1], "the same seed takes the same route")
	assert_eq(states[0], states[2], "and the draw never moves the main rolls")


func test_trust_and_discipline_keep_them_to_it_and_ambition_and_a_better_route_tempt_them_off() -> void:
	var sim := _sim(CAUTIOUS_PLACE, [_bold("a1"), _bold("a2", {"trust": 90}),
		_bold("a3", {"temperament": {"courage": 60, "discipline": 90}}),
		_bold("a4", {"temperament": {"courage": 60, "ambition": 90}})])
	var tuning := sim.tuning
	var base := RoutePlans.keep_chance(_members(sim, ["a1"]), 0.0, tuning)
	assert_eq(base, 60)
	assert_eq(RoutePlans.keep_chance(_members(sim, ["a2"]), 0.0, tuning), 60 + 20)
	assert_eq(RoutePlans.keep_chance(_members(sim, ["a3"]), 0.0, tuning), 60 + 16)
	assert_eq(RoutePlans.keep_chance(_members(sim, ["a4"]), 0.0, tuning), 60 - 16)
	assert_eq(RoutePlans.keep_chance(_members(sim, ["a1"]), 1.0, tuning), 50, "a day saved")
	assert_eq(RoutePlans.keep_chance(_members(sim, ["a1"]), 10.0, tuning), 5, "held at route.keep_least")


func test_the_desk_guesses_the_danger_from_the_map_it_has() -> void:
	var sim := _sim(CAUTIOUS_PLACE, [_bold("a1")])
	H.post(sim, "q1", "D")
	var view := sim.route_view("q1", ["a1"])
	var guess := str(view["out"]["guess"])
	assert_false(guess.is_empty())
	assert_string_contains(guess, "unmapped", "the route crosses blank country")
	var region := _region()
	var near := RoutePlans.danger_guess(sim, [region.guild])
	assert_eq(near, "Quiet country", "the guild's own fields")
	assert_eq(RoutePlans.danger_guess(sim, []), "")


func test_the_clerks_map_shows_nothing_of_a_blank_cell() -> void:
	var sim := _sim(CAUTIOUS_PLACE, [_bold("a1")])
	H.post(sim, "q1", "D")
	var map: Dictionary = sim.route_view("q1", ["a1"])["map"]
	var region := _region()
	assert_eq(map["size"], region.size)
	assert_eq(map["guild"], [region.guild.x, region.guild.y])
	for y: int in range(region.size):
		for x: int in range(region.size):
			var blank := region.survey(Vector2i(x, y)) == "blank"
			assert_eq(str(map["terrain"][y])[x] == " ", blank)
			if not blank:
				assert_eq(str(map["terrain"][y])[x], RoutePlans.TERRAIN_LETTERS[Region.TERRAINS.find(region.terrain(Vector2i(x, y)))])
	for place: Dictionary in map["places"]:
		assert_ne(region.survey(Vector2i(int(place["x"]), int(place["y"]))), "blank")
	for way: Dictionary in map["ways"]:
		for cell: Array in way["cells"]:
			assert_ne(region.survey(Vector2i(int(cell[0]), int(cell[1]))), "blank")
	# The writers' notes stay in the file.
	var text := JSON.stringify(map)
	var file: Dictionary = GameData.read_json(Region.MAP)
	for place: Dictionary in file["places"]:
		if str(place.get("notes", "")).length() > 20:
			assert_false(text.contains(str(place["notes"])), "%s's notes are never shown" % place["id"])


func test_with_routes_off_nothing_is_planned() -> void:
	var sim := _sim(CAUTIOUS_PLACE, [_timid("a1"), _timid("a2")], {"route.enabled": false})
	H.post(sim, "q1", "D", 2)
	var offered := sim.offer("q1", ["a1", "a2"], [])
	assert_false(offered.has("route"))
	assert_false(sim.plan_route("q1", [], [], true)["ok"])
	assert_eq(sim.route_view("q1", ["a1", "a2"]), {})
	assert_true(sim.dispatch("q1", ["a1", "a2"], [])["ok"])
	var party: Party = sim.parties[0]
	assert_eq(party.route_out, [])
	assert_eq(party.taken_out, [])
	assert_true(party.route_kept)


func test_a_job_with_no_place_on_the_map_has_no_route() -> void:
	var sim := H.quiet_sim({"party_size": 1}, [_bold("a1")], ON)
	H.post(sim, "q1", "D")
	assert_eq(sim.route_view("q1", ["a1"]), {})
	assert_false(sim.plan_route("q1", [], [], false)["ok"])


func test_the_day_ends_and_the_plan_with_it() -> void:
	var sim := _sim("brindle", [_bold("a1")])
	H.post(sim, "q1", "D")
	assert_true(sim.plan_route("q1", [[32, 36]], [], false)["ok"])
	sim.end_day()
	assert_false(sim.route_plans.has("q1"))


func test_a_plan_replays_and_the_routes_are_saved() -> void:
	var sim := _sim(CAUTIOUS_PLACE, [_timid("a1"), _timid("a2")])
	H.post(sim, "q1", "D", 2)
	sim.offer("q1", ["a1", "a2"], [])
	sim.plan_route("q1", [], [], true)
	sim.dispatch("q1", ["a1", "a2"], [])
	var replay := _sim(CAUTIOUS_PLACE, [_timid("a1"), _timid("a2")])
	for action: Dictionary in sim.action_log:
		replay.apply_action(action)
	assert_eq(JSON.stringify(replay.snapshot()), JSON.stringify(sim.snapshot()))
	var loaded := Simulation.from_save(sim.data, JSON.parse_string(JSON.stringify(sim.snapshot())))
	var party: Party = loaded.parties[0]
	var sent: Party = sim.parties[0]
	assert_true(party.route_theirs)
	assert_eq(RoutePlans.cells_of(party.route_out), RoutePlans.cells_of(sent.route_out))
	assert_eq(RoutePlans.cells_of(party.taken_back), RoutePlans.cells_of(sent.taken_back))
