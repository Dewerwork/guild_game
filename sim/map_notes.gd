class_name MapNotes
extends RefCounted
## Stage M4 of the regional map (brief section 9): the clerk's map as it
## grows. It starts as the old survey has it. After a debrief, every cell the
## party crossed is charted and every cell beside one is at least sketchy
## (MAP-6, MB40), and the trip is drawn on it in pencil, with the route the
## clerk planned faint beside it (MAP-7). Places on the cells it shows are
## known. Kept in Simulation.map_notes:
##   "survey": {cell index (a string): Region.SURVEY index}, only where it
##   shows more than the old survey;
##   "trips": [{"party_id", "quest_id", "cells": [[x, y], ...] (the cells
##   walked, there and home), "planned": [[x, y], ...] (the route there shown
##   at dispatch), "day"}], the last map.pencil_most debriefed, oldest first.
## The map is what the clerk knows: what the parties saw, never the true
## state of a cell they did not cross or stand beside.

const SURVEY := "survey"
const TRIPS := "trips"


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


## Where a party should be today on the route the clerk planned (FIX-3,
## ROD-4), as the nearest place the clerk's map names: "near Westcombe", or
## "" with the map off, at the work, or with no route or place.
static func near(sim: Simulation, party: Party, quest: Quest, day: int) -> String:
	if not on(sim.tuning) or party.route_out.is_empty() or quest.distance_days <= 0:
		return ""
	var out_days := float(quest.distance_days)
	var since := float(day - party.depart_day) + 0.5
	var route: Array = party.route_out
	var fraction := since / out_days
	if since >= out_days:
		since -= out_days + float(quest.work_days)
		if since < 0.0 or party.route_back.is_empty():
			return ""
		route = party.route_back
		fraction = since / out_days
	var cells := RoutePlans.cells_of(route)
	var cell := cells[clampi(roundi(clampf(fraction, 0.0, 1.0) * float(cells.size() - 1)), 0, cells.size() - 1)]
	var name := _nearest_place(sim, cell)
	return "near %s" % name if not name.is_empty() else ""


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


static func _show(shown: Dictionary, old: PackedByteArray, at: int, state: int) -> void:
	if at < 0 or at >= old.size():
		return
	var now := mini(old[at], int(shown.get(str(at), old[at])))
	if state < now:
		shown[str(at)] = state
