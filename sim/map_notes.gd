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
##   "markers": [{"id", "about" (a road id, "job:<quest id>" for a job a
##   client posted, or "sight:<thing id>" for something a party saw off its
##   road, M7), "words", "x", "y", "reports": [{"source", "from",
##   "origin", "day"}, and for a posting "fee" and "rank"], "first_day",
##   "heard_day", "seen_day" (the day someone saw it where it is drawn, or 0
##   when nobody who told of it said where), "moves" (a thing that moves, MRK-7), "was": [{"x",
##   "y", "day"}] (where it was seen before, newest last), "struck", "raised"
##   (a level raised to by hand, or ""), and for a sighting "clear" (someone
##   saw what it was)}], what the desk has heard of the roads, the jobs posted
##   and what parties saw (stages M5 and M7, MRK-1, MRK-2), the last
##   map.markers_most;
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
## A client's job posted at the desk (MRK-2): a marker's source, and its
## about, with the quest's id.
const POSTING := "posting"
const JOB := "job:"
## How many earlier sightings a thing that moves keeps (MRK-7).
const MOVES_KEPT := 3
## The event a party's sighting on the road is (regional map M6): what it
## saw on a stretch of its road, which it remembers and gossip passes on.
const SIGHTING := "road_seen"
## Its size: small news, told while it is fresh (Gossip.told_below).
const SIGHTING_SIZE := 2
## Something a party saw off its road (regional map M7): a marker's about,
## with the thing's id.
const SIGHT := "sight:"
## A mission of the guild's own sent to a marker (regional map M9): a
## report's source that confirms the marker on its own, as a posting does
## (CUS-5).
const MISSION := "mission"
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
## beside them at least sketchy, and its trip in pencil; a job done is struck
## from the map (MRK-5). Nothing with the map off, or for a party that walked
## no trip.
static func after_debrief(sim: Simulation, party: Party, quest: Quest) -> void:
	if on(sim.tuning) and quest.status == Quest.Status.COMPLETED:
		job_done(sim, quest)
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
##   "plot": true, "level", "heard_day"}], the plot's facts that land on the
##   map (ClerkMap), a place each, each text with how sure, from whom and how
##   long ago (MAP-10: the map has them now, not the tracking book); then the
##   desk's own markers, as marker_view gives them;
##   "danger": a string per row, the desk's guess at each cell's danger
##   (MAP-8), as Region.DANGERS letters, " " for a blank cell: from its
##   terrain (route.estimate_by_terrain), raised by what the desk has been
##   told for certain (danger_from);
##   "notes": the clerk's notes, [{"x", "y", "text", "day"}];
##   "day": today, which the map's age filter counts back from (MRK-8).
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
			var about := PackedStringArray([str(marker.get("sure", ""))])
			if not str(marker.get("from", "")).is_empty():
				about.append(str(marker["from"]))
			about.append(str(marker.get("ago", "")))
			texts.append("%s (%s)" % [marker.get("text", ""), ", ".join(about)])
			stale = stale and bool(marker.get("stale", false))
			spread = maxi(spread, int(marker.get("spread", 0)))
		var newest: Array = place.get("markers", [])
		markers.append({"id": -1, "name": str(place.get("name", "")), "x": int(place["x"]), "y": int(place["y"]),
			"spread": spread, "texts": texts, "stale": stale, "plot": true,
			"level": str(newest[0].get("confidence", "")) if not newest.is_empty() else "",
			"heard_day": int(newest[0].get("day", 0)) if not newest.is_empty() else 0})
	var own: Array[Dictionary] = []
	for marker: Dictionary in sim.map_notes.get(MARKERS, []):
		own.append(marker_view(sim, marker))
	markers.append_array(own)
	out["markers"] = markers
	var by_terrain: Dictionary = sim.tuning.value("route.estimate_by_terrain")
	var raised := danger_from(sim, own)
	var danger: Array[String] = []
	for y: int in range(region.size):
		var row := ""
		for x: int in range(region.size):
			var cell := Vector2i(x, y)
			var guess := Region.DANGERS.find(str(by_terrain.get(region.terrain(cell), "F")))
			guess = maxi(guess, int(raised.get(cell, guess)))
			row += " " if survey[region.index(cell)] == Region.BLANK else Region.DANGERS[maxi(0, guess)]
		danger.append(row)
	out["danger"] = danger
	out["notes"] = (sim.map_notes.get(NOTES, []) as Array).duplicate(true)
	out["day"] = sim.calendar.day
	return out


## What the desk has been told for certain raises its danger guess (MAP-8),
## cell -> Region.DANGERS index: a job a client posted and paid for counts
## for a lot (MRK-2), so its place is guessed at least the rank stamped on it;
## a thing that moves (wolves, the dead, armed men), or something a party saw
## off its road (M7), reported or confirmed, one rank above the terrain's
## guess, over the cells it may be off. Struck
## and old markers raise nothing, and nor does hearsay; nor do words of the
## going ("quiet", "hard going"), which stay words.
static func danger_from(sim: Simulation, shown: Array[Dictionary]) -> Dictionary:
	var region := Region.map()
	var by_terrain: Dictionary = sim.tuning.value("route.estimate_by_terrain")
	var out := {}
	for mark: Dictionary in shown:
		if bool(mark["stale"]) or LEVELS.find(str(mark["level"])) < LEVELS.find("reported"):
			continue
		var job := str(mark["kind"]) == "job"
		if not job and not bool(mark["moves"]) and str(mark["kind"]) != "sight":
			continue
		var spread := int(mark["spread"])
		for dy: int in range(-spread, spread + 1):
			for dx: int in range(-spread, spread + 1):
				var cell := Vector2i(int(mark["x"]) + dx, int(mark["y"]) + dy)
				if not region.in_bounds(cell):
					continue
				var guess := Region.DANGERS.find(str(by_terrain.get(region.terrain(cell), "F")))
				var to := int(mark["rank"]) - 1 if job else mini(guess + 1, Region.DANGERS.size() - 1)
				out[cell] = maxi(int(out.get(cell, guess)), to)
	return out


# --- Markers from what the desk hears (stage M5) -----------------------------------


## What the desk has heard of a road, on the map (MRK-1, SRC-1): the same
## words of the same road add a report to the marker already there, unless
## it comes from a source already counted; other words make a new one, at
## `at` (where a party's trip went worst) or the middle of the road. A marker
## only heard of by word of mouth goes where it is first seen; a thing that
## moves (MRK-7) goes where it was seen last, keeping where it was seen
## before. seen_on is the day it was seen at `at`, when that was before today
## (a sighting passed on by word of mouth, M6): one older than the marker's
## last sighting moves nothing. Nothing with the map off.
static func hear_road(sim: Simulation, road_id: String, words: String, source: String, from: String, origin: String,
		at: Vector2i = RoutePlans.NO_CELL, moves: bool = false, seen_on: int = -1) -> void:
	var region := Region.map()
	if not on(sim.tuning) or not region.ways.has(road_id) or words.is_empty():
		return
	var seen := region.in_bounds(at)
	var when := sim.calendar.day if seen_on < 0 else seen_on
	var marker := {}
	for each: Dictionary in sim.map_notes.get(MARKERS, []):
		if str(each["about"]) == road_id and str(each["words"]) == words and not bool(each["struck"]):
			marker = each
	if marker.is_empty():
		var cells: Array = region.ways[road_id]["cells"]
		marker = _new_marker(sim, road_id, words, at if seen else cells[cells.size() / 2])
		marker["moves"] = moves
		marker["seen_day"] = when if seen else 0
	var last_seen := int(marker.get("seen_day", 0))
	var newer := when > last_seen or (seen_on < 0 and when >= last_seen)
	if seen and newer and Vector2i(int(marker["x"]), int(marker["y"])) != at \
			and (last_seen == 0 or bool(marker.get("moves", false))):
		if last_seen > 0:
			var was: Array = marker.get_or_add("was", [])
			was.append({"x": int(marker["x"]), "y": int(marker["y"]), "day": last_seen})
			while was.size() > MOVES_KEPT:
				was.pop_front()
		marker["x"] = at.x
		marker["y"] = at.y
	if seen and newer:
		marker["seen_day"] = when
	_report(sim, marker, {"source": source, "from": from, "origin": origin, "day": sim.calendar.day})


## A client's job posted at the desk (MRK-2): a marker at its place, for the
## client posting it counts as confirmed, with the fee they shook on and the
## rank stamped on it. Nothing for a job in town or with the map off.
static func posted(sim: Simulation, quest: Quest) -> void:
	var at := RoutePlans.site(quest)
	if not on(sim.tuning) or not Region.map().in_bounds(at):
		return
	var marker := _new_marker(sim, JOB + quest.id, quest.title, at)
	marker["seen_day"] = sim.calendar.day
	_report(sim, marker, {"source": POSTING, "from": quest.client_name, "origin": "client:%s" % quest.id,
		"day": sim.calendar.day, "fee": quest.agreed_reward, "rank": quest.player_rating})


## A job done is struck from the map (MRK-5): its marker crossed through,
## still readable. The clerk can take the line off by hand.
static func job_done(sim: Simulation, quest: Quest) -> void:
	for marker: Dictionary in sim.map_notes.get(MARKERS, []):
		if str(marker["about"]) == JOB + quest.id:
			marker["struck"] = true


# --- Markers from conversation (stage M6) -------------------------------------------


## What a party saw on each stretch of its road (RoadNotes.stretches), as an
## event its survivors remember and gossip passes on (SRC-2): the road, the
## words, the stretch, the cell where that stretch went worst and whether it
## moves, and the origin, the party, which is copied wherever it is told.
## The debrief reports the last stretch, which they count as told the
## clerk; the rest reaches the desk only by talk. Nothing with the map off.
static func sightings(sim: Simulation, party: Party, quest: Quest) -> void:
	var survivors := party.survivor_ids()
	if not on(sim.tuning) or party.road_id.is_empty() or survivors.is_empty():
		return
	var people := {}
	for member_id: String in survivors:
		people[member_id] = "saw"
	var said := RoadNotes.stretches(party.layers, sim.data)
	var debriefed := RoadNotes.debrief_words(party.layers, sim.data)
	for i: int in range(said.size()):
		var stretch: Dictionary = said[i]
		var at := stretch_cell(party, sim.data, str(stretch["layer"]))
		var event_id := sim._write_event(SIGHTING, SIGHTING_SIZE, people, {"road": party.road_id,
			"words": str(stretch["words"]), "stretch": str(stretch["stretch"]), "moves": bool(stretch["moves"]),
			"origin": "party:%d" % party.id, "x": at.x, "y": at.y}, survivors, quest.id, false)
		if i == said.size() - 1 and str(stretch["words"]) == debriefed:
			for member_id: String in survivors:
				sim.knowledge.note_told(member_id, event_id)


## The clerk is told of a sighting in conversation (Gossip.clerk_believes:
## asked in the hall, or overheard): on the map as hearsay from the teller,
## counted by the sighting's origin however many mouths it passed through
## (SRC-1, SRC-2), where and when it was seen (MRK-9: hearsay is drawn as a
## rough area). A member of staff who saw it themselves reports it (MRK-3).
## Nothing for other news or with the map off.
static func heard_in_talk(sim: Simulation, teller_id: String, event: Dictionary) -> void:
	if str(event.get("type", "")) != SIGHTING or not on(sim.tuning):
		return
	var facts: Dictionary = event["facts"]
	var teller := People.find(sim, teller_id)
	var saw := (event["people"] as Dictionary).has(teller_id)
	RoadNotes.hear(sim, str(facts.get("road", "")), str(facts.get("words", "")),
		RoadNotes.STAFF if teller is Staff and saw else RoadNotes.TALK, People.name_of(sim, teller_id),
		str(facts.get("origin", "")), Vector2i(int(facts.get("x", -1)), int(facts.get("y", -1))),
		bool(facts.get("moves", false)), int(event["day"]))


## Something a party saw off its road, told at the debrief when the clerk
## asked (regional map M7, ROD-3): a marker about the thing, where the one who
## saw it put it, with the day it was seen. Another report of the same thing
## adds to the marker already there, unless its origin is counted (SRC-1);
## one who saw clearly what it was moves a marker only guessed at to the
## thing, with their words; a thing that moves (M8) seen later goes where it
## was seen last, keeping where it was before (MRK-7). Nothing with the map
## off.
static func hear_sight(sim: Simulation, thing_id: String, words: String, clear: bool, source: String, from: String,
		origin: String, at: Vector2i, seen_on: int, moves: bool = false) -> void:
	if not on(sim.tuning) or not Region.map().in_bounds(at) or words.is_empty():
		return
	var marker := {}
	for each: Dictionary in sim.map_notes.get(MARKERS, []):
		if str(each["about"]) == SIGHT + thing_id and not bool(each["struck"]):
			marker = each
	if marker.is_empty():
		marker = _new_marker(sim, SIGHT + thing_id, words, at)
		marker["clear"] = false
		marker["moves"] = moves
		marker["seen_day"] = seen_on
	var here := Vector2i(int(marker["x"]), int(marker["y"]))
	if moves and seen_on > int(marker["seen_day"]) and here != at:
		var was: Array = marker.get_or_add("was", [])
		was.append({"x": here.x, "y": here.y, "day": int(marker["seen_day"])})
		while was.size() > MOVES_KEPT:
			was.pop_front()
		marker["x"] = at.x
		marker["y"] = at.y
	if clear and not bool(marker.get("clear", false)):
		marker["words"] = words
		if not moves:
			marker["x"] = at.x
			marker["y"] = at.y
		marker["clear"] = true
	marker["seen_day"] = maxi(int(marker["seen_day"]), seen_on)
	_report(sim, marker, {"source": source, "from": from, "origin": origin, "day": sim.calendar.day})


static func _new_marker(sim: Simulation, about: String, words: String, cell: Vector2i) -> Dictionary:
	var id := int(sim.map_notes.get(NEXT_MARKER, 1))
	sim.map_notes[NEXT_MARKER] = id + 1
	var marker := {"id": id, "about": about, "words": words, "x": cell.x, "y": cell.y, "reports": [],
		"first_day": sim.calendar.day, "heard_day": sim.calendar.day, "seen_day": 0, "moves": false, "was": [],
		"struck": false, "raised": ""}
	(sim.map_notes.get_or_add(MARKERS, []) as Array).append(marker)
	return marker


## Hears a report on a marker, unless its origin is counted already (SRC-1),
## and keeps the last map.markers_most heard of. An origin counted from
## hearsay that now reports officially counts as the report (MRK-1): a party
## talked of in the hall and then debriefed.
static func _report(sim: Simulation, marker: Dictionary, report: Dictionary) -> void:
	marker["heard_day"] = sim.calendar.day
	var reports: Array = marker["reports"]
	var counted := -1
	for i: int in range(reports.size()):
		if str(reports[i]["origin"]) == str(report["origin"]):
			counted = i
	if counted < 0:
		reports.append(report)
	elif _weight(str(report["source"])) > _weight(str(reports[counted]["source"])):
		reports[counted] = report
	var markers: Array = sim.map_notes[MARKERS]
	markers.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["heard_day"]) < int(b["heard_day"]) or (int(a["heard_day"]) == int(b["heard_day"]) and int(a["id"]) < int(b["id"])))
	while markers.size() > maxi(1, sim.tuning.get_int("map.markers_most")):
		markers.pop_front()


## How much a report from this source counts: a posting most, then an
## official report, then hearsay.
static func _weight(source: String) -> int:
	if source == POSTING:
		return 2
	return 1 if RoadNotes.OFFICIAL.has(source) else 0


## How sure the desk is of a marker (MRK-1, SRC-1): confirmed by a client
## posting a job about it (MRK-2), by a mission of the guild's own that found
## it (CUS-5, regional map M9), or by two independent official reports
## (a debrief, the searchers, staff, a coworker: MRK-3), reported by one,
## likely by hearsay from two sources, hearsay from one; or what the clerk
## raised it to by hand, if higher.
static func level(marker: Dictionary) -> String:
	var official := {}
	var heard := {}
	var posted := false
	for report: Dictionary in marker.get("reports", []):
		var source := str(report["source"])
		if source == POSTING or source == MISSION:
			posted = true
		elif RoadNotes.OFFICIAL.has(source):
			official[str(report["origin"])] = true
		else:
			heard[str(report["origin"])] = true
	var at := 0
	if posted or official.size() >= 2:
		at = 3
	elif official.size() == 1:
		at = 2
	elif heard.size() >= 2:
		at = 1
	return LEVELS[maxi(at, LEVELS.find(str(marker.get("raised", ""))))]


## A marker as the map draws it: {"id", "name", "x", "y", "spread" (cells it
## may be off, MRK-9), "texts", "level", "by_hand" (raised by the clerk, in
## their own ink), "struck", "old" (not heard of for map.marker_old_days,
## MRK-6), "stale" (struck or old), "heard_day", "first_day", "seen_day",
## "kind" ("road", "job", or "sight" for something a party saw, named by
## the nearest place the map shows), "moves", "was" (where a thing that moves was
## seen before, [{"x", "y", "day"}], MRK-7), "rank" (a job's stamped rank, or
## 0)}.
static func marker_view(sim: Simulation, marker: Dictionary) -> Dictionary:
	var at := level(marker)
	var old := sim.calendar.day - int(marker["heard_day"]) >= sim.tuning.get_int("map.marker_old_days")
	var about := str(marker["about"])
	var job := about.begins_with(JOB)
	var sight := about.begins_with(SIGHT)
	var seen_day := int(marker.get("seen_day", 0))
	var text := ""
	var rank := 0
	var name := ""
	if job:
		for report: Dictionary in marker["reports"]:
			if str(report["source"]) == POSTING:
				rank = int(report.get("rank", 0))
				text = "%s, posted day %d by %s for %d copper" % [marker["words"], int(report["day"]), report["from"],
					int(report.get("fee", 0))]
		var quest: Quest = sim.quests.get(about.trim_prefix(JOB))
		var region := Region.map()
		if quest != null and region.has_place(quest.region_place):
			var place: Dictionary = region.places[quest.region_place]
			name = str(place.get("name", quest.region_place))
	else:
		var from: Array[String] = []
		for report: Dictionary in marker["reports"]:
			if not from.has(str(report["from"])):
				from.append(str(report["from"]))
		text = "%s, %sheard day %d (%s)" % [marker["words"], "seen day %d, " % seen_day if seen_day > 0 else "",
			int(marker["heard_day"]), ", ".join(PackedStringArray(from))]
		name = RoadNotes.road_name(about, sim.data)
		if sight:
			name = _nearest_place(sim, Vector2i(int(marker["x"]), int(marker["y"])))
	return {"id": int(marker["id"]), "name": name, "x": int(marker["x"]), "y": int(marker["y"]),
		"spread": int(ClerkMap.SPREAD.get(at, 0)), "texts": [text] as Array[String], "level": at,
		"by_hand": not str(marker.get("raised", "")).is_empty(), "struck": bool(marker["struck"]), "old": old,
		"stale": bool(marker["struck"]) or old, "heard_day": int(marker["heard_day"]), "first_day": int(marker["first_day"]),
		"seen_day": seen_day, "kind": "job" if job else ("sight" if sight else "road"), "moves": bool(marker.get("moves", false)),
		"was": (marker.get("was", []) as Array).duplicate(true), "rank": rank}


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


## A marker by its id, or {}.
static func marker(sim: Simulation, marker_id: int) -> Dictionary:
	for each: Dictionary in sim.map_notes.get(MARKERS, []):
		if int(each["id"]) == marker_id:
			return each
	return {}


## The marker of a thing, not struck, by what it is about ("sight:<id>"), or {}.
static func marker_about(sim: Simulation, about: String) -> Dictionary:
	for each: Dictionary in sim.map_notes.get(MARKERS, []):
		if str(each["about"]) == about and not bool(each["struck"]):
			return each
	return {}


## What a mission of the guild's own found at a marker (CUS-5, regional map
## M9): something there confirms it, with the party's own words when it is
## new to the marker, and struck when it was dealt with; nothing there
## strikes it. Nothing for a marker gone from the map.
static func mission_back(sim: Simulation, marker_id: int, found: bool, dealt: bool, from: String, origin: String) -> void:
	var held := marker(sim, marker_id)
	if held.is_empty():
		return
	if found:
		_report(sim, held, {"source": MISSION, "from": from, "origin": origin, "day": sim.calendar.day})
	held["struck"] = dealt or not found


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
	if worst != LayerFit.TRAVEL and worst != LayerFit.RETURN:
		return _cell(cells[turn])
	return stretch_cell(party, data, worst)


## The most dangerous cell crossed on one stretch of a party's trip (the
## road out, LayerFit.TRAVEL, or home, LayerFit.RETURN), on the day it was
## crossed. RoutePlans.NO_CELL for a party that walked no trip.
static func stretch_cell(party: Party, data: GameData, layer: String) -> Vector2i:
	var cells: Array = party.trip.get("cells", [])
	if cells.is_empty():
		return RoutePlans.NO_CELL
	var turn := clampi(int(party.trip.get("turn", cells.size() - 1)), 0, cells.size() - 1)
	var part: Array = cells.slice(0, turn + 1) if layer == LayerFit.TRAVEL else cells.slice(turn)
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
	var place_id := nearest_place_id(sim, cell)
	return str(Region.map().places[place_id].get("name", place_id)) if not place_id.is_empty() else ""


## The id of the place nearest a cell among those the clerk's map shows, or
## "" when it shows none.
static func nearest_place_id(sim: Simulation, cell: Vector2i) -> String:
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
			best = place_id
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
