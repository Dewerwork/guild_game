extends GutTest
## The clerk's map as it grows (regional map M4, first part;
## regional-map-build-brief.md section 9): a debriefed trip charts the cells
## crossed and sketches those beside them, and is drawn in pencil with the
## route planned faint beside it. The tracking book says where a party should
## be on the clerk's route, and a search looks along it. Nothing shows a cell
## nobody crossed or stood beside.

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
	assert_false(sim.map_notes.has(MapNotes.TRIPS) or sim.map_notes.has(MapNotes.SURVEY), "nothing until they are heard")
	H.end_days_until(sim, party.return_day)
	if not party.returns:
		pending("the party did not come home")
		return
	assert_true(bool(sim.debrief(party.id)["ok"]))
	assert_eq((sim.map_notes[MapNotes.TRIPS] as Array).size(), 1)
	if not party.road_id.is_empty():
		var reported := (sim.map_notes.get(MapNotes.MARKERS, []) as Array).filter(func(each: Dictionary) -> bool:
			return not str(each["about"]).begins_with(MapNotes.JOB))
		assert_eq(reported.size(), 1, "what they said of the road, marked")
		assert_eq(MapNotes.level(reported[0]), "reported")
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


# --- Searches along the clerk's route (brief 8.7) ------------------------------------


## A walk east of the guild to a wrong place eight cells off, far from the
## clerk's route north to Westcombe, and slow, so a search catches it away.
func _far_trip() -> Dictionary:
	var guild := _region().guild
	var cells: Array = []
	for i: int in range(9):
		cells.append([guild.x + i, guild.y, 0.75 * float(i)])
	for i: int in range(7, -1, -1):
		cells.append([guild.x + i, guild.y, 6.0 + 0.75 * float(8 - i)])
	return {"cells": cells, "turn": 8, "out_days": 6.0, "back_days": 6.0, "out_unhurried": 6.0,
		"back_unhurried": 6.0, "reached": Navigation.WRONG_PLACE, "wrong_cell": [guild.x + 8, guild.y],
		"lost_times": 1, "noticed_times": 0, "doubt": 0.0, "planned_out_days": 3.0, "planned_back_days": 3.0}


func test_the_trip_went_worst_where_the_worst_harm_was() -> void:
	var sim := _sim()
	var guild := _region().guild
	var party := _party(1, [guild, guild + Vector2i(1, 0), guild + Vector2i(2, 0), guild + Vector2i(3, 0)])
	party.trip["turn"] = 2
	assert_eq(MapNotes.trouble_cell(party, sim.data), guild + Vector2i(2, 0), "nobody hurt: where they turned")
	party.layers = [{"layer": LayerFit.TRAVEL, "harm": {"a1": Outcome.FATE_HURT}},
		{"layer": LayerFit.MAIN, "harm": {"a1": Outcome.FATE_BADLY_HURT}},
		{"layer": LayerFit.RETURN, "harm": {"a1": Outcome.FATE_HURT, "a2": Outcome.FATE_HURT}}]
	assert_eq(MapNotes.trouble_cell(party, sim.data), guild + Vector2i(2, 0), "the work: where they were at it")
	party.layers[1]["harm"] = {}
	var cell := MapNotes.trouble_cell(party, sim.data)
	assert_true(cell.x >= guild.x + 2, "on the way home: one of the cells crossed home")
	assert_eq(MapNotes.trouble_cell(Party.new(), sim.data), RoutePlans.NO_CELL, "no walk, no cell")


func test_a_search_looks_along_the_route_the_clerk_planned() -> void:
	var sim := _sim()
	var guild := _region().guild
	var party := _party(1, [guild, guild + Vector2i(0, -1), guild + Vector2i(0, -2)])
	party.trip["turn"] = 2
	assert_false(MapNotes.off_route(sim, party), "on the route")
	party.trip = _far_trip()
	assert_true(MapNotes.off_route(sim, party), "eight cells off it")
	party.trip["turn"] = 3
	assert_false(MapNotes.off_route(sim, party), "three cells off: search.off_route_cells")
	party.trip = _far_trip()
	assert_false(MapNotes.off_route(_sim({"map.enabled": false}), party), "with the map off, as before")


func test_a_news_run_finds_no_trace_of_a_party_gone_far_astray() -> void:
	var sim := H.quiet_sim({"region_place": PLACE, "party_size": 2, "visible_tags": []},
		[H.adventurer("a1", "Fighter", "D"), H.adventurer("a2", "Cleric", "D"), H.adventurer("a3", "Rogue", "D")], ON)
	H.post(sim, "q1", "D", 2)
	sim.offer("q1", ["a1", "a2"], [])
	H.force_layer_rolls(sim, {"travel": 1})
	sim.forced_layer_rolls[0]["trip"] = _far_trip()
	assert_true(sim.dispatch("q1", ["a1", "a2"], [])["ok"])
	var party: Party = sim.parties[0]
	assert_false(party.reached_work)
	sim.end_day()
	var sent := sim.send_search(party.id, "news", ["a3"])
	assert_true(bool(sent["ok"]), str(sent.get("error", "")))
	var runner := sim.find_party(int(sent["party_id"]))
	assert_eq(str(runner.finding["seen"]), Search.SEEN_NO_TRACE)
	H.end_days_until(sim, runner.return_day)
	var report: Dictionary = sim.debrief(runner.id)["report"]
	assert_string_contains(str(report["text"]), "no sign")
	assert_string_contains(party.news, "No trace of them")
	assert_eq(party.known_return_day, 0, "nobody knows when they will be back")


func test_a_search_for_a_party_home_already_still_says_so() -> void:
	var guild := _region().guild
	var party := _party(1, [guild])
	party.trip = _far_trip()
	party.return_day = 5
	assert_eq(str(Search.assess(party, 3, 8, true)["seen"]), Search.SEEN_GONE_HOME)
	assert_eq(str(Search.assess(party, 3, 4, true)["seen"]), Search.SEEN_NO_TRACE)


# --- The map on the wall, its layers (MAP-4, MAP-5) ----------------------------------


func test_the_wall_map_has_its_layers_and_none_with_the_map_off() -> void:
	var sim := _sim()
	var view := MapNotes.view(sim)
	for key: String in ["survey", "terrain", "ways", "places", "pencil", "lie", "away", "open", "markers"]:
		assert_true(view.has(key), key)
	assert_eq(MapNotes.view(_sim({"map.enabled": false})), {})
	assert_eq((view["open"] as Array).size(), 1, "the job posted, at its place")
	assert_eq(int(view["open"][0]["x"]), 28)


func test_the_lie_of_the_land_shows_only_what_the_map_shows() -> void:
	var sim := _sim()
	var region := _region()
	var lie: Array = MapNotes.view(sim)["lie"]
	var blank := _blank_cell()
	assert_eq(str(lie[blank.y])[blank.x], " ", "a blank cell has no lie")
	var guild := region.guild
	assert_eq(str(lie[guild.y])[guild.x], "0", "the guild's cell: a road")
	for y: int in range(region.size):
		for x: int in range(region.size):
			var grade := str(lie[y])[x]
			assert_true(grade == " " or (int(grade) >= 0 and int(grade) <= 4))


func test_a_party_away_is_drawn_where_it_should_be() -> void:
	var sim := _sim()
	sim.offer("q1", ["a1", "a2"], [])
	assert_true(sim.dispatch("q1", ["a1", "a2"], [])["ok"])
	var away: Array = MapNotes.view(sim)["away"]
	assert_eq(away.size(), 1)
	assert_string_contains(str(away[0]["where"]), "on the road out")
	assert_eq(Vector2i(int(away[0]["x"]), int(away[0]["y"])), MapNotes.spot(sim.parties[0], sim.quests["q1"], sim.calendar.day))


# --- The clerk's notes (MAP-3) and the danger guess (MAP-8) --------------------------


func test_the_clerk_writes_a_note_on_the_map_and_rubs_it_out() -> void:
	var sim := _sim()
	var slots := sim.calendar.slots_left
	assert_true(bool(sim.note_on_map(30, 30, "  Wolves seen here?  ")["ok"]))
	var notes: Array = MapNotes.view(sim)["notes"]
	assert_eq(notes.size(), 1)
	assert_eq(notes[0], {"x": 30, "y": 30, "text": "Wolves seen here?", "day": sim.calendar.day})
	assert_true(bool(sim.note_on_map(30, 30, "Wolves, twice now")["ok"]))
	assert_eq((MapNotes.view(sim)["notes"] as Array).size(), 1, "one note a cell: written over")
	assert_eq(str(MapNotes.view(sim)["notes"][0]["text"]), "Wolves, twice now")
	var loaded := Simulation.from_save(sim.data, JSON.parse_string(JSON.stringify(sim.snapshot())))
	assert_eq(str(MapNotes.view(loaded)["notes"][0]["text"]), "Wolves, twice now", "saved")
	assert_true(bool(sim.note_on_map(30, 30, "")["ok"]))
	assert_eq(MapNotes.view(sim)["notes"], [], "rubbed out")
	assert_false(bool(sim.note_on_map(99, 0, "Far off")["ok"]), "off the map")
	assert_eq(sim.calendar.slots_left, slots, "free")
	assert_false(bool(_sim({"map.enabled": false}).note_on_map(30, 30, "x")["ok"]), "no map to write on")


func test_a_note_is_one_line_and_short() -> void:
	var sim := _sim()
	sim.note_on_map(30, 30, "One\nTwo " + "x".repeat(100))
	var text := str(MapNotes.view(sim)["notes"][0]["text"])
	assert_false(text.contains("\n"))
	assert_eq(text.length(), MapNotes.NOTE_LENGTH)


func test_the_danger_guess_is_from_the_terrain_the_map_shows() -> void:
	var sim := _sim()
	var region := _region()
	var danger: Array = MapNotes.view(sim)["danger"]
	var blank := _blank_cell()
	assert_eq(str(danger[blank.y])[blank.x], " ", "nothing guessed of a blank cell")
	var guild := region.guild
	var by_terrain: Dictionary = sim.tuning.value("route.estimate_by_terrain")
	assert_eq(str(danger[guild.y])[guild.x], str(by_terrain[region.terrain(guild)]), "never the true danger")


# --- Markers from what the desk hears (stage M5; MRK-1, MRK-4 to MRK-6, SRC-1) --------


func _road(sim: Simulation) -> String:
	return str(sim.data.roads[0]["id"])


## The index-th marker of what the desk heard of a road (the job posted in
## _sim is a marker too, of another kind).
func _marker(sim: Simulation, index: int = 0) -> Dictionary:
	var own := _roads(sim)
	return own[index] if index < own.size() else {}


func _roads(sim: Simulation) -> Array:
	return (MapNotes.view(sim)["markers"] as Array).filter(func(mark: Dictionary) -> bool:
		return int(mark["id"]) >= 0 and str(mark["kind"]) == "road")


## The road marker of these words.
func _heard(sim: Simulation, words: String) -> Dictionary:
	for mark: Dictionary in _roads(sim):
		if str(mark["texts"][0]).begins_with(words + ","):
			return mark
	return {}


func _job_marker(sim: Simulation) -> Dictionary:
	var jobs := (MapNotes.view(sim).get("markers", []) as Array).filter(func(mark: Dictionary) -> bool:
		return str(mark.get("kind", "")) == "job")
	return jobs[0] if not jobs.is_empty() else {}


func test_a_road_heard_of_is_a_marker_on_its_road_and_hearsay_from_one() -> void:
	var sim := _sim()
	var road := _road(sim)
	RoadNotes.hear(sim, road, "wolves in daylight", RoadNotes.CLIENT, "Ma Tull", "client:q7")
	var mark := _marker(sim)
	assert_eq(str(mark["level"]), "hearsay")
	var cells: Array = _region().ways[road]["cells"]
	assert_eq(Vector2i(int(mark["x"]), int(mark["y"])), cells[cells.size() / 2], "the middle of the road")
	assert_eq(int(mark["spread"]), 3, "a rough area (MRK-9)")
	assert_string_contains(str(mark["texts"][0]), "wolves in daylight")
	RoadNotes.hear(sim, road, "wolves in daylight", RoadNotes.CLIENT, "Ma Tull", "client:q7")
	assert_eq(str(_marker(sim)["level"]), "hearsay", "the same source twice is one source (SRC-1)")
	RoadNotes.hear(sim, road, "wolves in daylight", RoadNotes.TRADER, "Jory, the tinker", "trader:jory")
	assert_eq(str(_marker(sim)["level"]), "likely", "hearsay from two")
	RoadNotes.hear(sim, road, "wolves in daylight", RoadNotes.DEBRIEF, "the party", "party:4")
	assert_eq(str(_marker(sim)["level"]), "reported", "an official report")
	RoadNotes.hear(sim, road, "wolves in daylight", RoadNotes.DEBRIEF, "another party", "party:5")
	assert_eq(str(_marker(sim)["level"]), "confirmed", "two different reports")
	RoadNotes.hear(sim, road, "quiet", RoadNotes.CLIENT, "Ma Tull", "client:q8")
	assert_string_contains(str(_marker(sim, 1)["texts"][0]), "quiet", "other words, another marker")


func test_the_clerk_raises_a_marker_in_their_own_ink_and_strikes_it() -> void:
	var sim := _sim()
	RoadNotes.hear(sim, _road(sim), "armed men on it", RoadNotes.CLIENT, "Ma Tull", "client:q7")
	var id := int(_marker(sim)["id"])
	assert_true(bool(sim.mark_on_map(id, "raise")["ok"]))
	var mark := _marker(sim)
	assert_eq(str(mark["level"]), "likely")
	assert_true(bool(mark["by_hand"]), "drawn in the clerk's ink (MB50)")
	sim.mark_on_map(id, "raise")
	sim.mark_on_map(id, "raise")
	assert_eq(str(_marker(sim)["level"]), "confirmed")
	assert_false(bool(sim.mark_on_map(id, "raise")["ok"]), "as sure as it can be")
	assert_true(bool(sim.mark_on_map(id, "strike")["ok"]))
	assert_true(bool(_marker(sim)["struck"]), "crossed through, still there (MRK-5)")
	RoadNotes.hear(sim, _road(sim), "armed men on it", RoadNotes.CLIENT, "Ma Tull", "client:q9")
	assert_eq(_roads(sim).size(), 2, "heard again after striking: a new marker")
	assert_false(bool(sim.mark_on_map(999, "strike")["ok"]))
	assert_false(bool(sim.mark_on_map(id, "burn")["ok"]))
	var loaded := Simulation.from_save(sim.data, JSON.parse_string(JSON.stringify(sim.snapshot())))
	assert_true(bool(_marker(loaded)["struck"]), "saved")


func test_a_marker_grows_old_and_the_last_few_are_kept() -> void:
	var sim := _sim({"map.marker_old_days": 3, "map.markers_most": 2})
	RoadNotes.hear(sim, _road(sim), "quiet", RoadNotes.CLIENT, "Ma Tull", "client:q7")
	assert_false(bool(_marker(sim)["old"]))
	H.end_days_until(sim, sim.calendar.day + 3)
	assert_true(bool(_marker(sim)["old"]), "not heard of for map.marker_old_days (MRK-6)")
	assert_true(bool(_marker(sim)["stale"]))
	RoadNotes.hear(sim, _road(sim), "hard going", RoadNotes.CLIENT, "Ma Tull", "client:q8")
	RoadNotes.hear(sim, _road(sim), "snares laid across it", RoadNotes.CLIENT, "Ma Tull", "client:q9")
	var own := (MapNotes.view(sim)["markers"] as Array).filter(func(mark: Dictionary) -> bool: return int(mark["id"]) >= 0)
	assert_eq(own.size(), 2, "map.markers_most, the oldest heard going first")
	assert_eq(_roads(sim).size(), 2, "the job posted first went first")


func test_with_the_map_off_the_road_is_only_noted() -> void:
	var sim := _sim({"map.enabled": false})
	RoadNotes.hear(sim, _road(sim), "quiet", RoadNotes.CLIENT, "Ma Tull", "client:q7")
	assert_true(sim.road_notes.has(_road(sim)), "the old ledger still has it")
	assert_false(sim.map_notes.has(MapNotes.MARKERS))


# --- The rest of stage M5: jobs posted, official sources, things that move ---------


func test_a_client_posting_a_job_puts_it_on_the_map_confirmed() -> void:
	var sim := _sim()
	var quest: Quest = sim.quests["q1"]
	var job := _job_marker(sim)
	assert_false(job.is_empty(), "the job posted is a marker (MRK-2)")
	assert_eq(str(job["level"]), "confirmed", "a client posting it counts as confirmed")
	assert_eq(Vector2i(int(job["x"]), int(job["y"])), _region().place_cell(PLACE), "at the job's place")
	assert_eq(int(job["spread"]), 0, "pinned to its cell")
	assert_string_contains(str(job["texts"][0]), "for %d copper" % quest.agreed_reward, "what they will pay")
	assert_eq(int(job["rank"]), quest.player_rating)
	assert_false(bool(job["by_hand"]))
	var site := _region().place_cell(PLACE)
	var danger: Array = MapNotes.view(sim)["danger"]
	assert_true(Region.DANGERS.find(str(danger[site.y])[site.x]) >= Region.DANGERS.find("D"),
		"the rank stamped on it is the guess at its place, at least")


func test_no_job_marker_for_a_job_in_town_or_with_the_map_off() -> void:
	assert_true(_job_marker(_sim({"map.enabled": false})).is_empty(), "the map off")
	var sim := H.quiet_sim({"party_size": 2, "visible_tags": []}, [H.adventurer("a1", "Fighter", "D")], ON)
	H.post(sim, "q1", "D", 2)
	assert_true(_job_marker(sim).is_empty(), "a job in town has no place on the map")


func test_a_job_done_is_struck_from_the_map() -> void:
	var sim := _sim()
	var quest: Quest = sim.quests["q1"]
	MapNotes.after_debrief(sim, Party.new(), quest)
	assert_false(bool(_job_marker(sim)["struck"]), "not while it is not done")
	quest.status = Quest.Status.COMPLETED
	MapNotes.after_debrief(sim, Party.new(), quest)
	assert_true(bool(_job_marker(sim)["struck"]), "struck through once done (MRK-5)")
	sim.mark_on_map(int(_job_marker(sim)["id"]), "strike")
	assert_false(bool(_job_marker(sim)["struck"]), "the clerk can take the line off")


func test_the_searchers_staff_and_coworkers_report_officially() -> void:
	var sim := _sim()
	var road := _road(sim)
	RoadNotes.hear(sim, road, "wolves in daylight", RoadNotes.SEARCH, "the searchers", "search:9")
	assert_eq(str(_marker(sim)["level"]), "reported", "a search party reports (MRK-1)")
	RoadNotes.hear(sim, road, "wolves in daylight", RoadNotes.STAFF, "the Yardmaster", "staff:yard_master")
	assert_eq(str(_marker(sim)["level"]), "confirmed", "staff report too (MRK-3): two different reports")
	RoadNotes.hear(sim, road, "armed men on it", RoadNotes.COWORKER, "the north desk", "coworker:north")
	assert_eq(str(_marker(sim, 1)["level"]), "reported", "and coworkers")


## A party back from a trip along the first cells of the road, with something
## following it home.
func _followed(sim: Simulation, tag: String) -> Party:
	var cells: Array = _region().ways[_road(sim)]["cells"]
	var walked: Array[Vector2i] = []
	for i: int in range(3):
		walked.append(cells[i])
	var party := _party(4, walked)
	party.road_id = _road(sim)
	party.layers.assign([{"layer": LayerFit.TRAVEL, "tier": {"id": "swift"}}, {"layer": LayerFit.MAIN, "tier": {"id": "triumph"}},
		{"layer": LayerFit.RETURN, "tier": {"id": "clean_success"}, "encounter": {"tag": tag, "from": ReturnTrouble.FROM_ROAD}}])
	return party


func test_the_searchers_say_what_the_road_did_and_the_party_makes_it_two() -> void:
	var sim := _sim()
	var target := _followed(sim, "beasts")
	var search := Party.new()
	search.id = 9
	search.finding = {"seen": Search.SEEN_NO_TRACE}
	RoadNotes.after_search(sim, search, target)
	assert_true(_roads(sim).is_empty(), "no trace, nothing to say")
	search.finding = {"seen": Search.SEEN_AFTER_WORK}
	RoadNotes.after_search(sim, search, target)
	var mark := _marker(sim)
	assert_eq(str(mark["level"]), "reported", "the searchers' own report")
	assert_string_contains(str(mark["texts"][0]), "wolves in daylight")
	assert_eq(Vector2i(int(mark["x"]), int(mark["y"])), MapNotes.trouble_cell(target, sim.data), "where it went worst")
	assert_true(bool(mark["moves"]), "wolves move about (MRK-7)")
	RoadNotes.after_debrief(sim, target, sim.quests["q1"])
	assert_eq(str(_marker(sim)["level"]), "confirmed", "the party's own words make two")


func test_a_thing_that_moves_is_drawn_where_it_was_seen_last() -> void:
	var sim := _sim()
	var road := _road(sim)
	var cells: Array = _region().ways[road]["cells"]
	var first_day := sim.calendar.day
	RoadNotes.hear(sim, road, "wolves in daylight", RoadNotes.DEBRIEF, "the party", "party:4", cells[0], true)
	H.end_days_until(sim, first_day + 2)
	RoadNotes.hear(sim, road, "wolves in daylight", RoadNotes.DEBRIEF, "another party", "party:5", cells[3], true)
	var mark := _heard(sim, "wolves in daylight")
	assert_eq(Vector2i(int(mark["x"]), int(mark["y"])), cells[3] as Vector2i, "its last known place (MRK-7)")
	assert_eq(int(mark["seen_day"]), first_day + 2, "and when")
	assert_string_contains(str(mark["texts"][0]), "seen day %d" % (first_day + 2))
	var was: Array = mark["was"]
	assert_eq(was.size(), 1)
	assert_eq([int(was[0]["x"]), int(was[0]["y"]), int(was[0]["day"])], [(cells[0] as Vector2i).x, (cells[0] as Vector2i).y, first_day],
		"where it was seen before")
	var loaded := Simulation.from_save(sim.data, JSON.parse_string(JSON.stringify(sim.snapshot())))
	assert_eq((_heard(loaded, "wolves in daylight")["was"] as Array).size(), 1, "saved")
	RoadNotes.hear(sim, road, "snares laid across it", RoadNotes.DEBRIEF, "the party", "party:4", cells[0])
	RoadNotes.hear(sim, road, "snares laid across it", RoadNotes.DEBRIEF, "another party", "party:5", cells[3])
	var snares := _heard(sim, "snares laid across it")
	assert_eq(Vector2i(int(snares["x"]), int(snares["y"])), cells[0] as Vector2i, "snares stay put")
	RoadNotes.hear(sim, road, "half washed out", RoadNotes.CLIENT, "Ma Tull", "client:q7")
	RoadNotes.hear(sim, road, "half washed out", RoadNotes.DEBRIEF, "the party", "party:4", cells[1])
	var placed := _heard(sim, "half washed out")
	assert_eq(Vector2i(int(placed["x"]), int(placed["y"])), cells[1] as Vector2i, "word of mouth goes where it is first seen")
	assert_true((placed["was"] as Array).is_empty())


func test_what_moves_is_whatever_followed_them_home_that_moves() -> void:
	var sim := _sim()
	assert_true(RoadNotes.moving(_followed(sim, "beasts").layers, sim.data))
	assert_false(RoadNotes.moving(_followed(sim, "traps").layers, sim.data))
	var loot := _followed(sim, "heavy_combat")
	(loot.layers[2]["encounter"] as Dictionary)["from"] = ReturnTrouble.FROM_LOOT
	assert_true(RoadNotes.moving(loot.layers, sim.data), "those after the loot")
	assert_false(RoadNotes.moving([{"layer": LayerFit.TRAVEL, "tier": {"id": "swift"}}], sim.data))


func test_what_the_desk_was_told_for_certain_raises_the_danger_guess() -> void:
	var sim := _sim()
	var road := _road(sim)
	var region := _region()
	var cells: Array = region.ways[road]["cells"]
	var cell: Vector2i = cells[0]
	assert_ne(MapNotes.known(sim)[region.index(cell)], Region.BLANK, "the road's first cell is on the map")
	sim.mark_on_map(int(_job_marker(sim)["id"]), "strike")
	var before := Region.DANGERS.find(str((MapNotes.view(sim)["danger"] as Array)[cell.y])[cell.x])
	RoadNotes.hear(sim, road, "wolves in daylight", RoadNotes.CLIENT, "Ma Tull", "client:q7", cell, true)
	RoadNotes.hear(sim, road, "quiet", RoadNotes.DEBRIEF, "the party", "party:4", cell)
	var now := Region.DANGERS.find(str((MapNotes.view(sim)["danger"] as Array)[cell.y])[cell.x])
	assert_eq(now, before, "hearsay and words of the going raise nothing")
	RoadNotes.hear(sim, road, "wolves in daylight", RoadNotes.DEBRIEF, "the party", "party:4", cell, true)
	now = Region.DANGERS.find(str((MapNotes.view(sim)["danger"] as Array)[cell.y])[cell.x])
	assert_eq(now, mini(before + 1, Region.DANGERS.size() - 1), "a thing that moves, reported: a rank worse (MAP-8)")
	sim.mark_on_map(int(_heard(sim, "wolves in daylight")["id"]), "strike")
	now = Region.DANGERS.find(str((MapNotes.view(sim)["danger"] as Array)[cell.y])[cell.x])
	assert_eq(now, before, "struck, it raises nothing")
	assert_eq(int(MapNotes.view(sim)["day"]), sim.calendar.day, "the day, for the age filter (MRK-8)")
