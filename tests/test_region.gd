extends GutTest
## The true map (regional map M1; regional-map-build-brief.md 6.1, 6.7): the
## region read from data/region/map.json, cell by cell, with its places, ways
## and areas, the writers' notes dropped, and the checks of region-map.md.
## A small map in tests/fixtures/region/ stands in where a rule needs exact
## cells; broken.json holds one of each mistake the checks name.

const H := preload("res://tests/helpers.gd")
const SMALL := "res://tests/fixtures/region/small.json"
const BROKEN := "res://tests/fixtures/region/broken.json"


func _small() -> Region:
	return Region.map(SMALL)


func test_the_game_map_loads_whole() -> void:
	var region := Region.map()
	assert_eq(region.size, 64)
	assert_almost_eq(region.cell_days, 0.25, 0.0001)
	assert_eq(region.guild, Vector2i(32, 32), "the guild and Thornwick are the cell 32, 32")
	assert_eq(region.places.size(), 92, "87 places and 5 ways out")
	assert_eq(region.ways.size(), 31)
	assert_eq(region.areas.size(), 21)
	assert_eq(region.problems, [] as Array[String], "the game's map has nothing wrong with it")


func test_the_game_map_at_known_cells() -> void:
	var region := Region.map()
	assert_eq(region.place_cell("hennet_bridge"), Vector2i(31, 29))
	assert_eq(region.terrain(Vector2i(31, 29)), "river")
	assert_eq(region.crossing(Vector2i(31, 29)), "bridge", "the Hennet bridge is a crossing")
	assert_true(region.ways_at(Vector2i(31, 29)).has("north_road"))
	assert_eq(region.way(Vector2i(31, 29)), "road")
	assert_eq(region.survey(Vector2i(32, 32)), "charted", "the guild's own cell is charted")
	assert_eq(region.survey(Vector2i(0, 0)), "blank", "the corners are blank")
	assert_eq(region.place_cell("lord_fennicks_tomb"), Vector2i(44, 41))
	assert_eq(str(region.places["lord_fennicks_tomb"]["area"]), "dark_forest")
	assert_eq(region.base_danger(Vector2i(44, 41)), "D", "the Dark Forest is D")
	assert_eq(region.base_danger(Vector2i(32, 32)), "F", "outside any area: F")


func test_every_data_road_is_a_way_on_the_map() -> void:
	var data := H.content_data()
	for road: Dictionary in data.roads:
		assert_true(Region.map().ways.has(str(road["id"])), "%s is drawn on the map" % road["id"])
	assert_eq(Region.validate(data), [] as Array[String])


func test_every_quest_is_placed() -> void:
	var data := H.content_data()
	for quest: Dictionary in data.quests:
		var region_place := str(quest.get("region_place", ""))
		var place := str(quest.get("place", ""))
		assert_false(region_place.is_empty() and place.is_empty(), "quest %s is placed" % quest["id"])
		assert_false(not region_place.is_empty() and not place.is_empty(), "quest %s is in one place" % quest["id"])
		if not region_place.is_empty():
			assert_true(Region.map().has_place(region_place), "%s's place is on the map" % quest["id"])


func test_cells_of_the_small_map() -> void:
	var region := _small()
	assert_eq(region.problems, [] as Array[String])
	assert_eq(region.guild, Vector2i(1, 1))
	assert_eq(region.terrain(Vector2i(2, 2)), "lake")
	assert_eq(region.terrain(Vector2i(4, 4)), "river")
	assert_eq(region.terrain(Vector2i(5, 2)), "mountains")
	assert_eq(region.terrain(Vector2i(9, 9)), "", "off the map")
	assert_eq(region.survey(Vector2i(0, 0)), "charted")
	assert_eq(region.survey(Vector2i(3, 3)), "sketchy")
	assert_eq(region.survey(Vector2i(7, 7)), "blank")
	assert_eq(str(region.area(Vector2i(6, 3)).get("id", "")), "grey_peaks")
	assert_eq(region.area(Vector2i(0, 0)), {})
	assert_eq(region.base_danger(Vector2i(6, 3)), "C")
	assert_eq(region.base_danger(Vector2i(0, 0)), "F")
	assert_eq(region.way(Vector2i(2, 0)), "road")
	assert_eq(region.way(Vector2i(4, 5)), "path")
	assert_eq(region.way(Vector2i(2, 2)), "")
	assert_eq(region.crossing(Vector2i(4, 5)), "bridge")
	assert_eq(region.crossing(Vector2i(4, 6)), "ford")
	assert_eq(region.ways_at(Vector2i(4, 5)), ["bridge_path"])
	assert_eq(region.places_at(Vector2i(6, 6)), ["test_village"])
	assert_eq(str(region.places["test_village"]["survey"]), "A village east of the river.")


func test_landmarks_are_ways_and_landmark_places() -> void:
	var region := _small()
	assert_true(region.is_landmark(Vector2i(2, 0)), "a way")
	assert_true(region.is_landmark(Vector2i(0, 7)), "a standing stone")
	assert_true(region.is_landmark(Vector2i(4, 1)), "a pass")
	assert_false(region.is_landmark(Vector2i(6, 6)), "a village is not a landmark")
	assert_false(region.is_landmark(Vector2i(6, 4)), "open ground")


func test_writers_notes_are_never_kept() -> void:
	var region := _small()
	var kept := var_to_str(region.places) + var_to_str(region.areas) + var_to_str(region.ways)
	assert_false(kept.contains("secret"), "a place's and an area's notes are dropped")
	assert_false(kept.contains("Writers only"), "a way's about is dropped")
	assert_false((region.places["test_village"] as Dictionary).has("tags"), "free tags are not read")
	for place_id: String in Region.map().places:
		assert_false((Region.map().places[place_id] as Dictionary).has("notes"))


func test_the_plots_read_the_map_through_the_region() -> void:
	var read := PlotContent.region_map()
	assert_eq(read["guild"], {"x": 32, "y": 32})
	assert_eq(read["places"]["hollin"], {"name": "Hollin", "x": 17, "y": 19,
		"survey": str(Region.map().places["hollin"]["survey"])})
	assert_eq(PlotContent.region_places().size(), 92)


func test_the_checks_name_each_mistake() -> void:
	var problems := Region.map(BROKEN).problems
	for expected: String in [
		"Row 2 of the region map's rows is 7 long, not 8.",
		"The region map's rows use z, which its terrain_keys do not name.",
		"The region map's area_rows use 9, which is no area's key.",
		"Area grey_peaks has danger X, which is not a rank letter.",
		"The guild's cell 2, 2 is water.",
		"Place id test_village on the region map is empty or used twice.",
		"Place lost_exit is a way out of the region but is not on the map's edge.",
		"Place odd_place is of kind palace, which is not a kind of place.",
		"Place far_place at 12, 4 is not on the region map.",
		"Way gappy jumps from 1, 4 to 3, 4; its cells must run step by step.",
		"Way bad_kind is of kind canal; a way is a road, a path or a trail.",
		"The bridge at 1, 4 is not on a river cell.",
		"The ford at 4, 7 names way top_road, which does not run through it.",
	]:
		assert_true(problems.has(expected), "the checks say: %s" % expected)


func test_a_missing_map_is_a_problem_not_a_crash() -> void:
	var region := Region.map("res://tests/fixtures/region/nowhere.json")
	assert_eq(region.places, {})
	assert_eq(region.problems.size(), 1)


func test_a_quest_placed_off_the_map_is_named() -> void:
	var data := H.custom_data([H.quest("q900", {"region_place": "atlantis"})], [])
	assert_true(Region.validate(data).has("Quest q900 is set at atlantis, which is not a place on the region map."))


func test_a_quest_cannot_be_in_town_and_out_of_it() -> void:
	var data := H.custom_data([H.quest("q900", {"region_place": "hollin", "place": "homes"})], [])
	assert_true(Quest.validate(data).has(
		"Quest q900 names both a town place and a region place; a job is in town or outside it, not both."))
