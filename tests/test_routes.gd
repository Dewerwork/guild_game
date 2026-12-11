extends GutTest
## Crossing the region, and a quest's distance from the map (regional map
## M1; regional-map-build-brief.md 6.2, 6.3, 6.5, 6.6): roads are quicker
## than open ground, a lake is never crossed, a river is crossed where a way
## crosses it, the destination is always reached, the seasons change the
## ground, and with region.enabled a placed quest's distance is the map's.

const H := preload("res://tests/helpers.gd")
const SMALL := "res://tests/fixtures/region/small.json"
const ON := {"region.enabled": true}


func _small() -> Region:
	return Region.map(SMALL)


func _tuning() -> Tuning:
	return H.brief_tuning(ON)


func _days(cell: Vector2i, season: String = Routes.BASELINE) -> float:
	var region := _small()
	return Routes.cell_days(region, region.index(cell), Routes.table(region, _tuning(), season))


func _route(from: Vector2i, to: Vector2i, season: String = Routes.BASELINE) -> Dictionary:
	var region := _small()
	return Routes.shortest(region, from, to, Routes.table(region, _tuning(), season))


func test_a_cell_costs_its_terrain_or_its_way() -> void:
	assert_almost_eq(_days(Vector2i(0, 1)), 0.25, 0.0001, "a cell of open ground is a quarter day")
	assert_almost_eq(_days(Vector2i(2, 0)), 0.2, 0.0001, "a road is quicker")
	assert_almost_eq(_days(Vector2i(1, 7)), 0.375, 0.0001, "forest is slower")
	assert_almost_eq(_days(Vector2i(4, 4)), 0.75, 0.0001, "a river can be waded, slowly")
	assert_almost_eq(_days(Vector2i(4, 5)), 0.225, 0.0001, "a bridge costs its path")
	assert_eq(_days(Vector2i(2, 2)), 0.0, "a lake cannot be crossed")


func test_a_diagonal_step_is_longer() -> void:
	var region := _small()
	var costs := Routes.table(region, _tuning())
	assert_almost_eq(Routes.step_days(region, Vector2i(0, 1), Vector2i(1, 2), costs), 0.25 * Routes.DIAGONAL, 0.0001)
	assert_almost_eq(Routes.step_days(region, Vector2i(0, 1), Vector2i(1, 1), costs), 0.25, 0.0001)


func test_a_diagonal_step_never_slips_between_water() -> void:
	var region := _small()
	var costs := Routes.table(region, _tuning())
	assert_eq(Routes.step_days(region, Vector2i(3, 4), Vector2i(4, 3), costs), 0.0,
		"between the river and the lake")


func test_the_road_is_taken_when_it_is_quicker() -> void:
	var route := _route(Vector2i(0, 1), Vector2i(7, 1))
	assert_false(route.is_empty())
	assert_true((route["cells"] as Array).any(func(cell: Vector2i) -> bool: return cell.y == 0), "along the top road")
	assert_eq(route["cells"][0], Vector2i(0, 1))
	assert_eq(route["cells"][-1], Vector2i(7, 1))
	assert_almost_eq(float(route["days"]), Routes.walk_days(_small(), route["cells"], Routes.table(_small(), _tuning())),
		0.0001, "a route's days are its steps' days")


func test_a_lake_is_gone_round() -> void:
	var route := _route(Vector2i(1, 2), Vector2i(4, 3))
	assert_false(route.is_empty())
	for cell: Vector2i in route["cells"]:
		assert_ne(_small().terrain(cell), "lake")


func test_the_destination_is_always_reached() -> void:
	var route := _route(Vector2i(1, 1), Vector2i(3, 3))
	assert_false(route.is_empty(), "the sunk chapel, in the lake, is reached from its shore")
	var cells: Array = route["cells"]
	for i: int in range(cells.size() - 1):
		assert_ne(_small().terrain(cells[i]), "lake", "only the last cell is in the lake")


func test_a_river_is_crossed_where_a_way_crosses_it() -> void:
	var summer := _route(Vector2i(2, 6), Vector2i(6, 6))
	assert_true((summer["cells"] as Array).has(Vector2i(4, 6)), "in summer, over the ford")
	for cell: Vector2i in summer["cells"]:
		if _small().terrain(cell) == "river":
			assert_ne(_small().crossing(cell), "", "never waded")


func test_spring_runs_the_fords_deep() -> void:
	assert_almost_eq(_days(Vector2i(4, 6), "spring"), 2.0 * _days(Vector2i(4, 6)), 0.0001, "a ford takes twice as long")
	assert_almost_eq(_days(Vector2i(4, 5), "spring"), _days(Vector2i(4, 5)), 0.0001, "a bridge does not")
	var spring := _route(Vector2i(2, 6), Vector2i(6, 6), "spring")
	assert_true((spring["cells"] as Array).has(Vector2i(4, 5)), "in spring, over the bridge")


func test_winter_closes_the_pass_and_slows_the_hills() -> void:
	assert_almost_eq(_days(Vector2i(4, 1)), 0.375, 0.0001, "the pass is open hills in summer")
	assert_eq(_days(Vector2i(4, 1), "winter"), 0.0, "and closed in winter")
	assert_almost_eq(_days(Vector2i(5, 1), "winter"), 1.1 * 0.25, 0.0001, "open ground takes longer in winter")
	assert_almost_eq(_days(Vector2i(2, 0), "winter"), 1.1 * 0.2, 0.0001, "roads a little longer")
	assert_almost_eq(_days(Vector2i(2, 0), "autumn"), 0.2, 0.0001, "autumn leaves the roads")


func test_the_seasons_follow_the_months() -> void:
	assert_eq(Calendar.season_of_month(1), "spring")
	assert_eq(Calendar.season_of_month(3), "spring")
	assert_eq(Calendar.season_of_month(4), "summer")
	assert_eq(Calendar.season_of_month(7), "autumn")
	assert_eq(Calendar.season_of_month(10), "winter")
	assert_eq(Calendar.season_of_month(13), "spring", "and round again")
	var calendar := Calendar.new(_tuning())
	assert_eq(calendar.season_on(1), "spring")
	assert_eq(calendar.season_on(3 * calendar.days_in_month + 1), "summer")
	calendar.day = 6 * calendar.days_in_month + 1
	assert_eq(calendar.season(), "autumn")


func test_survey_days_are_from_the_guild() -> void:
	var region := _small()
	var days := Routes.survey_days(region, "test_village", _tuning())
	var route := Routes.shortest(region, region.guild, region.place_cell("test_village"), Routes.table(region, _tuning()))
	assert_almost_eq(days, float(route["days"]), 0.0001, "the search from the guild and the single route agree")
	assert_eq(Routes.survey_days(region, "atlantis", _tuning()), -1.0)


func test_a_placed_quest_takes_its_distance_from_the_map() -> void:
	var on := H.content_data(ON)
	var off := H.content_data()
	var def := on.quest_def("q033")
	var days := Routes.survey_days(Region.map(), "barrow_on_gallows_hill", on.tuning)
	assert_gt(days, 0.0)
	assert_eq(Quest.from_def(def, on, 1).distance_days, maxi(1, SimMath.round_half_up(days)), "the map's, rounded")
	assert_eq(Quest.from_def(def, off, 1).distance_days, int(def["distance_days"]), "the file's with the map off")
	assert_eq(Quest.from_def(def, on, 1).region_place, "barrow_on_gallows_hill")


func test_a_job_in_town_has_no_travel() -> void:
	var on := H.content_data(ON)
	var def := on.quest_def("q006")
	assert_eq(str(def["place"]), "barley_mow")
	assert_eq(Quest.from_def(def, on, 1).distance_days, 0, "rats in the brewery are in town")
	assert_eq(Quest.from_def(def, H.content_data(), 1).distance_days, int(def["distance_days"]))


func test_the_map_makes_country_trips_longer() -> void:
	var on := H.content_data(ON)
	var longer := 0
	for def: Dictionary in on.quests:
		if str(def.get("region_place", "")).is_empty():
			continue
		var distance := Quest.from_def(def, on, 1).distance_days
		assert_between(distance, 1, 12, "%s is a sensible walk" % def["id"])
		if distance > int(def["distance_days"]):
			longer += 1
	assert_gt(longer, 20, "most country jobs are further than their slips said (RGN-6)")


func test_no_deadline_falls_short_of_the_trip() -> void:
	var on := H.content_data(ON)
	var short := Quest.validate(on).filter(func(problem: String) -> bool: return problem.contains("shorter than the trip"))
	assert_eq(short, [], "every deadline leaves time for the walk and the work")


func test_a_deadline_too_short_for_the_map_is_named() -> void:
	var data := H.custom_data([H.quest("q900", {"region_place": "glass_monastery", "deadline_days": 3,
		"work_days": 1})], [], ON)
	var problems := Quest.validate(data)
	assert_true(problems.any(func(problem: String) -> bool: return problem.begins_with(
		"Quest q900's deadline of 3 days is shorter than the trip there on the region map")))


func test_a_slip_takes_its_region_place_distance() -> void:
	var on := H.content_data(ON)
	assert_eq(Routes.distance_days(on, "hollin", "", 1),
		maxi(1, SimMath.round_half_up(Routes.survey_days(Region.map(), "hollin", on.tuning))))
	assert_eq(Routes.distance_days(on, "", "", 3), 3, "a slip in town keeps the distance written")
	assert_eq(Routes.distance_days(on, "", "barley_mow", 2), 0, "a quest file's town place has none")
	assert_eq(Routes.distance_days(H.content_data(), "hollin", "", 1), 1, "with the map off, the distance written")


func test_a_request_of_the_guilds_own_goes_by_the_map() -> void:
	var on := H.content_data(ON)
	var quest := Causes.quest_for(on, "custom:1", {"place": "hollin", "kind": Causes.LOOK, "day": 1, "cause": ""})
	assert_eq(quest.distance_days, Routes.distance_days(on, "hollin", "", 1))
	assert_eq(quest.region_place, "hollin")
