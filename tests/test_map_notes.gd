extends GutTest
## The clerk's map as it grows (regional map M4, first part;
## regional-map-build-brief.md section 9): a debriefed trip charts the cells
## crossed and sketches those beside them, and is drawn in pencil with the
## route planned faint beside it. The tracking book says where a party should
## be on the clerk's route. Nothing shows a cell nobody crossed or stood
## beside.

const H := preload("res://tests/helpers.gd")
const ON := {"region.enabled": true, "route.enabled": true, "nav.enabled": true, "map.enabled": true,
	"resolution.layers": true}
## A village three days north.
const PLACE := "westcombe"


func _region() -> Region:
	return Region.map()


func _sim(overrides: Dictionary = {}) -> Simulation:
	var all := ON.duplicate()
	all.merge(overrides, true)
	var sim := H.quiet_sim({"region_place": PLACE, "party_size": 2, "visible_tags": []},
		[H.adventurer("a1", "Fighter", "D"), H.adventurer("a2", "Cleric", "D")], all)
	H.post(sim, "q1", "D", 2)
	return sim


## The first blank cell with a known cell beside it.
func _blank_cell() -> Vector2i:
	var region := _region()
	for y: int in range(1, region.size - 1):
		for x: int in range(1, region.size - 1):
			var cell := Vector2i(x, y)
			if region.survey(cell) == "blank" and region.terrain(cell) != "lake":
				return cell
	return RoutePlans.NO_CELL


## A party back from a trip through these cells, with a route planned.
func _party(id: int, cells: Array[Vector2i]) -> Party:
	var party := Party.new()
	party.id = id
	party.quest_id = "q1"
	var walked: Array = []
	for i: int in range(cells.size()):
		walked.append([cells[i].x, cells[i].y, 0.25 * float(i)])
	party.trip = {"cells": walked, "turn": cells.size() - 1}
	party.route_out = RoutePlans.pairs(cells)
	return party


func test_the_map_grows_only_with_its_switch_and_the_walks() -> void:
	assert_false(MapNotes.on(H.brief_tuning()))
	var on := ON.duplicate()
	assert_true(MapNotes.on(H.brief_tuning(on)))
	on["nav.enabled"] = false
	assert_false(MapNotes.on(H.brief_tuning(on)), "only walked trips fill it in")


func test_a_debriefed_trip_charts_its_cells_and_sketches_those_beside() -> void:
	var sim := _sim()
	var region := _region()
	var blank := _blank_cell()
	assert_ne(blank, RoutePlans.NO_CELL)
	var beside := blank + Vector2i(1, 0)
	var before := MapNotes.known(sim)
	assert_eq(before[region.index(blank)], Region.BLANK)
	MapNotes.after_debrief(sim, _party(1, [blank]), sim.quests["q1"])
	var after := MapNotes.known(sim)
	assert_eq(after[region.index(blank)], 0, "crossed: charted")
	assert_true(after[region.index(beside)] <= 1, "beside: at least sketchy")
	assert_eq(RoutePlans.known(sim), after, "the routes are planned on it")
	var view := RoutePlans.map_view(sim)
	assert_eq(str(view["survey"][blank.y])[blank.x], "c")
	assert_ne(str(view["terrain"][blank.y])[blank.x], " ", "its terrain is drawn now")
	var far := blank + Vector2i(3, 3)
	if region.in_bounds(far):
		assert_eq(after[region.index(far)], before[region.index(far)], "nothing further off changes")


func test_a_charted_cell_is_never_made_sketchy() -> void:
	var sim := _sim()
	var guild := _region().guild
	assert_eq(MapNotes.known(sim)[_region().index(guild)], 0)
	MapNotes.after_debrief(sim, _party(1, [guild + Vector2i(1, 0)]), sim.quests["q1"])
	assert_eq(MapNotes.known(sim)[_region().index(guild)], 0)


func test_the_trips_are_kept_in_pencil_the_last_few() -> void:
	var sim := _sim({"map.pencil_most": 2})
	var guild := _region().guild
	for id: int in [1, 2, 3]:
		MapNotes.after_debrief(sim, _party(id, [guild, guild + Vector2i(0, -id)]), sim.quests["q1"])
	var lines := MapNotes.lines(sim)
	assert_eq(lines.size(), 2, "map.pencil_most")
	assert_eq(lines[1]["cells"], [[guild.x, guild.y], [guild.x, guild.y - 3]], "newest last")
	assert_eq(lines[1]["planned"], [[guild.x, guild.y], [guild.x, guild.y - 3]], "with the route planned")
	assert_eq((RoutePlans.map_view(sim)["pencil"] as Array).size(), 2, "drawn on the map")


func test_with_the_map_off_nothing_is_kept() -> void:
	var sim := _sim({"map.enabled": false})
	MapNotes.after_debrief(sim, _party(1, [_blank_cell()]), sim.quests["q1"])
	assert_eq(sim.map_notes, {})
	assert_eq(MapNotes.known(sim), _region().survey_states())


func test_a_party_home_and_heard_fills_in_the_map() -> void:
	var sim := _sim()
	sim.offer("q1", ["a1", "a2"], [])
	assert_true(sim.dispatch("q1", ["a1", "a2"], [])["ok"])
	var party: Party = sim.parties[0]
	assert_eq(sim.map_notes, {}, "nothing until they are heard")
	H.end_days_until(sim, party.return_day)
	if not party.returns:
		pending("the party did not come home")
		return
	assert_true(bool(sim.debrief(party.id)["ok"]))
	assert_eq((sim.map_notes[MapNotes.TRIPS] as Array).size(), 1)
	var loaded := Simulation.from_save(sim.data, JSON.parse_string(JSON.stringify(sim.snapshot())))
	assert_eq(MapNotes.known(loaded), MapNotes.known(sim), "saved")


func test_the_tracking_book_says_where_they_should_be() -> void:
	var sim := _sim()
	sim.offer("q1", ["a1", "a2"], [])
	assert_true(sim.dispatch("q1", ["a1", "a2"], [])["ok"])
	var party: Party = sim.parties[0]
	var quest: Quest = sim.quests["q1"]
	var where := Journeys.where(party, quest, party.depart_day + 1, sim.tuning, sim)
	assert_string_starts_with(where, "on the road out, near ")
	assert_eq(Journeys.where(party, quest, party.depart_day + 1, sim.tuning), "on the road out", "as before without the sim")
	var off := _sim({"map.enabled": false})
	off.offer("q1", ["a1", "a2"], [])
	off.dispatch("q1", ["a1", "a2"], [])
	assert_eq(Journeys.where(off.parties[0], off.quests["q1"], party.depart_day + 1, off.tuning, off), "on the road out")
