class_name MapNotes
extends RefCounted
## Stage M4 of the regional map (brief section 9): the clerk's map as it
## grows. It starts as the old survey has it. After a debrief, every cell the
## party crossed is charted and every cell beside one is at least sketchy
## (MAP-6, MB40), and the trip is drawn on it in pencil, with the route the
## clerk planned faint beside it (MAP-7). Places on the cells it shows are
## known. A search sent after a party looks along the route the clerk
## planned. Kept in Simulation.map_notes:
##   "survey": {cell index (a string): Region.SURVEY index}, only where it
##   shows more than the old survey;
##   "trips": [{"party_id", "quest_id", "cells": [[x, y], ...] (the cells
##   walked, there and home), "planned": [[x, y], ...] (the route there shown
##   at dispatch), "day"}], the last map.pencil_most debriefed, oldest first;
##   "notes": [{"x", "y", "text", "day"}], the clerk's own (MAP-3), a cell
##   each;
##   "markers": [{"id", "about" (a road id), "words", "x", "y", "reports":
##   [{"source", "from", "origin", "day"}], "first_day", "heard_day",
##   "struck", "raised" (a level raised to by hand, or "")}], what the desk
##   has heard of the roads (stage M5, MRK-1), the last map.markers_most;
##   "next_marker": the next marker's id.
## The map is what the clerk knows: what the parties saw, never the true
## state of a cell they did not cross or stand beside.

const SURVEY := "survey"
const TRIPS := "trips"
const NOTES := "notes"
const MARKERS := "markers"
const NEXT_MARKER := "next_marker"
## A marker's four levels, least sure first (MRK-1), as the case notes have them.
const LEVELS: Array[String] = ["hearsay", "likely", "reported", "confirmed"]
## What the clerk can do to a marker by hand (MRK-4, MRK-5).
const MARKS: Array[String] = ["raise", "strike"]
## The longest note the clerk writes on the map.
const NOTE_LENGTH := 60
const HARM_WEIGHTS := {Outcome.FATE_HURT: 1, Outcome.FATE_BADLY_HURT: 2, Outcome.FATE_DEAD: 3}


## True when the map grows (map.enabled): needs trips walked (nav).
static func on(tuning: Tuning) -> bool:
	return Navigation.on(tuning) and tuning.has("map.enabled") and bool(tuning.value("map.enabled"))


## What the clerk's map shows of each cell, as Region.SURVEY indexes: the old
## survey's, and more where trips have filled it in.
static func known(sim: Simulation) -> PackedByteArray:
	var states := Region.map().survey_states()
	if not on(sim.tuning):
		return states
	var shown: Dictionary = sim.map_notes.get(SURVEY, {})
	for key: Variant in shown:
		var at := int(str(key))
		if at >= 0 and at < states.size():
			states[at] = mini(states[at], int(shown[key]))
	return states


## After a debrief (MAP-6, MAP-7): the cells the party crossed charted, those
## beside them at least sketchy, and its trip in pencil. Nothing with the map
## off, or for a party that walked no trip.
static func after_debrief(sim: Simulation, party: Party, quest: Quest) -> void:
	if not on(sim.tuning) or party.trip.is_empty():
		return
	var region := Region.map()
	var old := region.survey_states()
	var shown: Dictionary = sim.map_notes.get_or_add(SURVEY, {})
	var walked: Array = []
	for entry: Array in party.trip.get("cells", []):
		var cell := Vector2i(int(entry[0]), int(entry[1]))
		if walked.is_empty() or (walked[walked.size() - 1] as Array) != [cell.x, cell.y]:
			walked.append([cell.x, cell.y])
		_show(shown, old, region.index(cell), 0)
		for step: Vector2i in Routes.STEPS:
			_show(shown, old, region.index(cell + step), 1)
	var trips: Array = sim.map_notes.get_or_add(TRIPS, [])
	trips.append({"party_id": party.id, "quest_id": quest.id, "cells": walked,
		"planned": party.route_out.duplicate(true), "day": sim.calendar.day})
	var most := maxi(0, sim.tuning.get_int("map.pencil_most"))
	while trips.size() > most:
		trips.pop_front()


## The pencil lines for the map, newest last: [{"cells", "planned"}].
static func lines(sim: Simulation) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not on(sim.tuning):
		return out
	for trip: Dictionary in sim.map_notes.get(TRIPS, []):
		out.append({"cells": (trip["cells"] as Array).duplicate(true), "planned": (trip["planned"] as Array).duplicate(true)})
	return out


## The clerk's map as it hangs on the wall (MAP-4, MAP-5, MAP-9): what
## RoutePlans.map_view draws, and its layers:
##   "lie": a row a string per row of cells, how hard each cell the map shows
##   is to cross, "0" (open ground or a way) to "4" (three times open
##   ground), " " for a blank cell or one nobody can cross (MAP-5);
##   "away": [{"name", "x", "y", "where"}], each party away on the road,
##   where it should be on the clerk's route (FIX-3);
##   "open": [{"title", "x", "y"}], each job posted and not taken (on the
##   board or its slip on the desk), at its
##   place, where the map shows it;
##   "markers": [{"id", "name", "x", "y", "spread", "texts", "stale",
##   "plot": true, "level"}], the plot's facts that land on the map (ClerkMap), a
##   place each; then the desk's own markers, as marker_view gives them;
##   "danger": a string per row, the desk's guess at each cell's danger from
##   its terrain (route.estimate_by_terrain, MAP-8), as Region.DANGERS
##   letters, " " for a blank cell;
##   "notes": the clerk's notes, [{"x", "y", "text", "day"}].
## {} with the map off.
static func view(sim: Simulation) -> Dictionary:
	if not on(sim.tuning):
		return {}
	var out := RoutePlans.map_view(sim)
	var region := Region.map()
	var survey := known(sim)
	var costs := RoutePlans.costs(sim.tuning, survey)
	var lie: Array[String] = []
	for y: int in range(region.size):
		var row := ""
		for x: int in range(region.size):
			var at := region.index(Vector2i(x, y))
			var days := Routes.cell_days(region, at, costs) / region.cell_days
			row += " " if survey[at] == Region.BLANK or days <= 0.0 else str(clampi(ceili((days - 1.0) / 0.5 - 0.001), 0, 4))
		lie.append(row)
	out["lie"] = lie
	var away: Array[Dictionary] = []
	for party: Party in sim.parties:
		if party.state != Party.State.AWAY or party.is_search() or not sim.quests.has(party.quest_id):
			continue
		var quest: Quest = sim.quests[party.quest_id]
		var cell := spot(party, quest, sim.calendar.day)
		if cell != RoutePlans.NO_CELL and survey[region.index(cell)] != Region.BLANK:
			away.append({"name": quest.title, "x": cell.x, "y": cell.y,
				"where": Journeys.where(party, quest, sim.calendar.day, sim.tuning, sim)})
	out["away"] = away
	var open: Array[Dictionary] = []
	for quest_id: String in sim.board + sim.desk_slips:
		var quest: Quest = sim.quests[quest_id]
		var at := RoutePlans.site(quest)
		if at != RoutePlans.NO_CELL and survey[region.index(at)] != Region.BLANK:
			open.append({"title": quest.title, "x": at.x, "y": at.y})
	out["open"] = open
	var markers: Array[Dictionary] = []
	for place: Dictionary in ClerkMap.view(sim).get("places", []):
		var texts: Array[String] = []
		var stale := true
		var spread := 0
		for marker: Dictionary in place.get("markers", []):
			texts.append(str(marker.get("text", "")))
			stale = stale and bool(marker.get("stale", false))
			spread = maxi(spread, int(marker.get("spread", 0)))
		var newest: Array = place.get("markers", [])
		markers.append({"id": -1, "name": str(place.get("name", "")), "x": int(place["x"]), "y": int(place["y"]),
			"spread": spread, "texts": texts, "stale": stale, "plot": true,
			"level": str(newest[0].get("confidence", "")) if not newest.is_empty() else ""})
	for marker: Dictionary in sim.map_notes.get(MARKERS, []):
		markers.append(marker_view(sim, marker))
	out["markers"] = markers
	var by_terrain: Dictionary = sim.tuning.value("route.estimate_by_terrain")
	var danger: Array[String] = []
	for y: int in range(region.size):
		var row := ""
		for x: int in range(region.size):
			var cell := Vector2i(x, y)
			row += " " if survey[region.index(cell)] == Region.BLANK else str(by_terrain.get(region.terrain(cell), "F"))
		danger.append(row)
	out["danger"] = danger
	out["notes"] = (sim.map_notes.get(NOTES, []) as Array).duplicate(true)
	return out


# --- Markers from what the desk hears (stage M5) -----------------------------------


## What the desk has heard of a road, on the map (MRK-1, SRC-1): the same
## words of the same road add a report to the marker already there, unless
## it comes from a source already counted; other words make a new one, at
## `at` (where a party's trip went worst) or the middle of the road. Nothing
## with the map off.
static func hear_road(sim: Simulation, road_id: String, words: String, source: String, from: String, origin: String,
		at: Vector2i = RoutePlans.NO_CELL) -> void:
	var region := Region.map()
	if not on(sim.tuning) or not region.ways.has(road_id) or words.is_empty():
		return
	var markers: Array = sim.map_notes.get_or_add(MARKERS, [])
	var marker := {}
	for each: Dictionary in markers:
		if str(each["about"]) == road_id and str(each["words"]) == words and not bool(each["struck"]):
			marker = each
	if marker.is_empty():
		var cells: Array = region.ways[road_id]["cells"]
		var cell: Vector2i = at if region.in_bounds(at) else cells[cells.size() / 2]
		var id := int(sim.map_notes.get(NEXT_MARKER, 1))
		sim.map_notes[NEXT_MARKER] = id + 1
		marker = {"id": id, "about": road_id, "words": words, "x": cell.x, "y": cell.y, "reports": [],
			"first_day": sim.calendar.day, "heard_day": sim.calendar.day, "struck": false, "raised": ""}
		markers.append(marker)
	marker["heard_day"] = sim.calendar.day
	var reports: Array = marker["reports"]
	if not reports.any(func(report: Dictionary) -> bool: return str(report["origin"]) == origin):
		reports.append({"source": source, "from": from, "origin": origin, "day": sim.calendar.day})
	markers.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["heard_day"]) < int(b["heard_day"]) or (int(a["heard_day"]) == int(b["heard_day"]) and int(a["id"]) < int(b["id"])))
	while markers.size() > maxi(1, sim.tuning.get_int("map.markers_most")):
		markers.pop_front()


## How sure the desk is of a marker (MRK-1, SRC-1): confirmed by two
## independent reports, reported by one, likely by hearsay from two sources,
## hearsay from one; or what the clerk raised it to by hand, if higher.
static func level(marker: Dictionary) -> String:
	var official := {}
	var heard := {}
	for report: Dictionary in marker.get("reports", []):
		if str(report["source"]) == RoadNotes.DEBRIEF:
			official[str(report["origin"])] = true
		else:
			heard[str(report["origin"])] = true
	var at := 0
	if official.size() >= 2:
		at = 3
	elif official.size() == 1:
		at = 2
	elif heard.size() >= 2:
		at = 1
	return LEVELS[maxi(at, LEVELS.find(str(marker.get("raised", ""))))]


## A marker as the map draws it: {"id", "name", "x", "y", "spread" (cells it
## may be off, MRK-9), "texts", "level", "by_hand" (raised by the clerk, in
## their own ink), "struck", "old" (not heard of for map.marker_old_days,
## MRK-6), "stale" (struck or old), "heard_day", "first_day"}.
static func marker_view(sim: Simulation, marker: Dictionary) -> Dictionary:
	var at := level(marker)
	var old := sim.calendar.day - int(marker["heard_day"]) >= sim.tuning.get_int("map.marker_old_days")
	var from: Array[String] = []
	for report: Dictionary in marker["reports"]:
		if not from.has(str(report["from"])):
			from.append(str(report["from"]))
	var text := "%s, heard day %d (%s)" % [marker["words"], int(marker["heard_day"]), ", ".join(PackedStringArray(from))]
	return {"id": int(marker["id"]), "name": RoadNotes.road_name(str(marker["about"]), sim.data), "x": int(marker["x"]),
		"y": int(marker["y"]), "spread": int(ClerkMap.SPREAD.get(at, 0)), "texts": [text] as Array[String], "level": at,
		"by_hand": not str(marker.get("raised", "")).is_empty(), "struck": bool(marker["struck"]), "old": old,
		"stale": bool(marker["struck"]) or old, "heard_day": int(marker["heard_day"]), "first_day": int(marker["first_day"])}


## The clerk's hand on a marker (MRK-4, MRK-5): "raise" lifts it a level, as
## far as confirmed, drawn in the clerk's own ink (MB50); "strike" crosses it
## through, or a struck one back. Returns why it cannot be done, or "".
static func mark(sim: Simulation, marker_id: int, how: String) -> String:
	if not on(sim.tuning):
		return "There is no map to mark."
	if not MARKS.has(how):
		return "The clerk can raise a marker or strike it."
	for marker: Dictionary in sim.map_notes.get(MARKERS, []):
		if int(marker["id"]) != marker_id:
			continue
		if how == "strike":
			marker["struck"] = not bool(marker["struck"])
			return ""
		var now := LEVELS.find(level(marker))
		if now >= LEVELS.size() - 1:
			return "It is as sure as it can be."
		marker["raised"] = LEVELS[now + 1]
		return ""
	return "There is no such marker."


## Writes the clerk's note at a cell (MAP-3): a line in the clerk's hand with
## the day, in place of any note there; "" rubs the note there out. Returns
## why it cannot be written, or "".
static func write_note(sim: Simulation, cell: Vector2i, text: String) -> String:
	if not on(sim.tuning):
		return "There is no map to write on."
	if not Region.map().in_bounds(cell):
		return "That is off the map."
	var words := text.strip_edges().replace("\n", " ").left(NOTE_LENGTH)
	var notes: Array = sim.map_notes.get_or_add(NOTES, [])
	for i: int in range(notes.size() - 1, -1, -1):
		if int(notes[i]["x"]) == cell.x and int(notes[i]["y"]) == cell.y:
			notes.remove_at(i)
	if not words.is_empty():
		notes.append({"x": cell.x, "y": cell.y, "text": words, "day": sim.calendar.day})
	return ""


## Where a party should be today on the route the clerk planned (FIX-3,
## ROD-4), as the nearest place the clerk's map names: "near Westcombe", or
## "" with the map off, at the work, or with no route or place.
static func near(sim: Simulation, party: Party, quest: Quest, day: int) -> String:
	if not on(sim.tuning):
		return ""
	var cell := spot(party, quest, day)
	if cell == RoutePlans.NO_CELL:
		return ""
	var name := _nearest_place(sim, cell)
	return "near %s" % name if not name.is_empty() else ""


## The cell of the clerk's route where a party should be on a day: by the
## part of the slip's days gone, on the route there or the route home.
## RoutePlans.NO_CELL at the work, or with no route.
static func spot(party: Party, quest: Quest, day: int) -> Vector2i:
	if party.route_out.is_empty() or quest.distance_days <= 0:
		return RoutePlans.NO_CELL
	var out_days := float(quest.distance_days)
	var since := float(day - party.depart_day) + 0.5
	var route: Array = party.route_out
	if since >= out_days:
		since -= out_days + float(quest.work_days)
		if since < 0.0 or party.route_back.is_empty():
			return RoutePlans.NO_CELL
		route = party.route_back
	var cells := RoutePlans.cells_of(route)
	return cells[clampi(roundi(clampf(since / out_days, 0.0, 1.0) * float(cells.size() - 1)), 0, cells.size() - 1)]


## Where a party's trip went worst, on the true map (brief 8.7): in the layer
## whose harm was worst, the most dangerous cell crossed on that part of the
## walk, on the day it was crossed; the cell of the work for the work; the
## cell it turned at when nobody was hurt. RoutePlans.NO_CELL for a party
## that walked no trip.
static func trouble_cell(party: Party, data: GameData) -> Vector2i:
	var cells: Array = party.trip.get("cells", [])
	if cells.is_empty():
		return RoutePlans.NO_CELL
	var turn := clampi(int(party.trip.get("turn", cells.size() - 1)), 0, cells.size() - 1)
	var worst := ""
	var most := 0
	for layer: Dictionary in party.layers:
		var hurt := _harm_weight(layer.get("harm", {}))
		if hurt > most:
			most = hurt
			worst = str(layer.get("layer", ""))
	var part: Array = []
	match worst:
		LayerFit.TRAVEL:
			part = cells.slice(0, turn + 1)
		LayerFit.RETURN:
			part = cells.slice(turn)
		_:
			return _cell(cells[turn])
	var region := Region.map()
	var found := _cell(part[0])
	var highest := -1
	for entry: Array in part:
		var cell := _cell(entry)
		var season := Navigation.season_on(party.depart_day + floori(float(entry[2])), data.tuning)
		var danger := Routes.danger_at(region, cell, season, data)
		if danger > highest:
			highest = danger
			found = cell
	return found


## True when a search sent after the party, looking along the route the clerk
## planned there and home, finds no trace of it (ROD-5, MB34): the cell where
## its trip went worst is more than search.off_route_cells from that route.
## False with the map off, or for a party that walked no trip.
static func off_route(sim: Simulation, party: Party) -> bool:
	if not on(sim.tuning) or party.route_out.is_empty():
		return false
	var trouble := trouble_cell(party, sim.data)
	if trouble == RoutePlans.NO_CELL:
		return false
	var route := RoutePlans.cells_of(party.route_out)
	route.append_array(RoutePlans.cells_of(party.route_back))
	var least := Region.map().size
	for cell: Vector2i in route:
		least = mini(least, maxi(absi(cell.x - trouble.x), absi(cell.y - trouble.y)))
	return least > sim.tuning.get_int("search.off_route_cells")


## The name of the place nearest a cell among those the clerk's map shows.
static func _nearest_place(sim: Simulation, cell: Vector2i) -> String:
	var region := Region.map()
	var survey := known(sim)
	var best := ""
	var least := INF
	var ids := region.places.keys()
	ids.sort()
	for place_id: String in ids:
		var place: Dictionary = region.places[place_id]
		var at := Vector2i(int(place["x"]), int(place["y"]))
		if survey[region.index(at)] == Region.BLANK:
			continue
		var gap := Vector2(at - cell).length()
		if gap < least:
			least = gap
			best = str(place.get("name", place_id))
	return best


## How bad a layer's harm was: the worst fate, then how many it fell on.
static func _harm_weight(harm: Dictionary) -> int:
	var worst := 0
	var count := 0
	for fate: Variant in harm.values():
		var weight: int = HARM_WEIGHTS.get(str(fate), 0)
		if weight > 0:
			count += 1
		worst = maxi(worst, weight)
	return worst * 100 + count


static func _cell(entry: Array) -> Vector2i:
	return Vector2i(int(entry[0]), int(entry[1]))


static func _show(shown: Dictionary, old: PackedByteArray, at: int, state: int) -> void:
	if at < 0 or at >= old.size():
		return
	var now := mini(old[at], int(shown.get(str(at), old[at])))
	if state < now:
		shown[str(at)] = state
