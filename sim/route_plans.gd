class_name RoutePlans
extends RefCounted
## The routes at dispatch (regional map M2; regional-map-build-brief.md
## section 7). The desk plans the route there and the route home on what the
## clerk's map shows, the old survey's until M4 fills it in, through any
## waypoints the clerk lays (RTE-1 to RTE-3). The party plans its own on the
## same map with what its Survival, its Wilderness and its nerve make of the
## ground (RTE-4), argues for it at the counter when it is better for them
## (RTE-5), and one draw on its own generator at dispatch settles which it
## takes (RTE-6). Until M3 walks it, the route changes nothing about how a
## trip goes (brief, section 12).
##
## Simulation.route_plans holds the clerk's work on a quest's routes until the
## party is sent: quest id -> {"out": [[x, y], ...], "back": [[x, y], ...],
## the waypoints, "theirs": the sorted ids of the party whose own route the
## clerk took, or []}. Static functions taking the simulation.

const OUT := "out"
const BACK := "back"
const NO_CELL := Vector2i(-1, -1)
## The most waypoints either route may have.
const MOST_POINTS := 8
## Each terrain as one letter on the map's drawing, in Region.TERRAINS' order.
const TERRAIN_LETTERS := "pafdhmsrlu"
## The desk's guess at a route's danger, in words (MB12), by the worst rank
## the terrain it crosses suggests (route.estimate_by_terrain).
const GUESS_WORDS := {
	"F": "quiet country", "E": "mostly quiet country", "D": "rough country", "C": "dangerous country",
	"B": "very dangerous country", "A": "deadly country", "S": "deadly country",
}


## True when routes are planned at dispatch (M2's switch). Needs the map.
static func on(tuning: Tuning) -> bool:
	return Routes.on(tuning) and tuning.has("route.enabled") and bool(tuning.value("route.enabled"))


## A quest's site: its region place's cell, or NO_CELL for a job in town or
## one with no place on the map.
static func site(quest: Quest) -> Vector2i:
	var region := Region.map()
	return region.place_cell(quest.region_place) if region.has_place(quest.region_place) else NO_CELL


## What the clerk's map shows of each cell, as Region.SURVEY indexes: the
## old survey's, filled in by debriefed trips with the map growing (MapNotes).
static func known(sim: Simulation) -> PackedByteArray:
	return MapNotes.known(sim)


# --- Costs ---------------------------------------------------------------------------


## The costs of crossing what the clerk's map shows (MB11): the survey's
## terrain and ways on charted and sketchy cells, route.blank_days on a blank
## one, with no ways; no season. terms, a party's own (party_terms), change
## the ground off the ways for them, and a cautious party pays more off the
## ways and on blank cells (MB13).
static func costs(tuning: Tuning, known_cells: PackedByteArray, terms: Dictionary = {}) -> Dictionary:
	var region := Region.map()
	var cautious := tuning.get_float("route.cautious_off_way") if bool(terms.get("cautious", false)) else 1.0
	var out := Routes.table(region, tuning, Routes.NO_SEASON, {"off_way": float(terms.get("off_way", 1.0)) * cautious})
	out["survey"] = known_cells
	out["blank"] = tuning.get_float("route.blank_days") * cautious
	out["least"] = minf(float(out["least"]), float(out["blank"]) * region.cell_days)
	return out


## What a party makes of the ground off the ways (MB10, MB13): {"off_way":
## the factor on a cell's terrain away from the ways, "cautious": true when
## their mean Courage is below temperament.low, "survival" and "wilderness":
## their pooled ratings}.
static func party_terms(members: Array[Adventurer], data: GameData) -> Dictionary:
	var tuning := data.tuning
	var survival := Pooling.field(members, "survival", data)
	var ratings: Array[int] = []
	var courage := 0
	for adventurer: Adventurer in members:
		ratings.append(int(adventurer.effective_skills().get("wilderness", 0)))
		courage += adventurer.temperament("courage", tuning)
	var wilderness := Pooling.pool(ratings, tuning.get_int("pool.min"), tuning.get_int("pool.max"))
	var factor := 1.0 - tuning.get_float("route.per_survival") * survival \
		- tuning.get_float("route.per_wilderness") * wilderness
	return {
		"off_way": clampf(factor, tuning.get_float("route.cross_least"), tuning.get_float("route.cross_most")),
		"cautious": not members.is_empty() and float(courage) / members.size() < tuning.get_float("temperament.low"),
		"survival": survival,
		"wilderness": wilderness,
	}


# --- Plans ---------------------------------------------------------------------------


## The route from one cell to another through waypoints, each leg the
## shortest between its points (RTE-3): {"cells": Array[Vector2i], "days"},
## or {} when a leg has no way.
static func through(costs_now: Dictionary, from: Vector2i, to: Vector2i, points: Array) -> Dictionary:
	var region := Region.map()
	var stops: Array[Vector2i] = [from]
	stops.append_array(cells_of(points))
	stops.append(to)
	var cells: Array[Vector2i] = [from]
	var days := 0.0
	for i: int in range(1, stops.size()):
		var leg := Routes.shortest(region, stops[i - 1], stops[i], costs_now)
		if leg.is_empty():
			return {}
		var leg_cells: Array = leg["cells"]
		for j: int in range(1, leg_cells.size()):
			cells.append(leg_cells[j])
		days += float(leg["days"])
	return {"cells": cells, "days": days}


## The clerk's plan for a quest (MB11): {"out": the route there, "back": the
## route home}, each {"cells", "days", "points"}, through the waypoints the
## clerk has laid; {} for a quest with no site.
static func clerk_plan(sim: Simulation, quest: Quest) -> Dictionary:
	var to := site(quest)
	if to == NO_CELL:
		return {}
	var desk := costs(sim.tuning, known(sim))
	var kept: Dictionary = sim.route_plans.get(quest.id, {})
	return {OUT: _planned(desk, Region.map().guild, to, kept.get(OUT, [])),
		BACK: _planned(desk, to, Region.map().guild, kept.get(BACK, []))}


## A party's own routes there and home (MB13), planned on the clerk's map
## with its own costs: {"out", "back", each {"cells", "days"}, "terms"}; {}
## for a quest with no site or nobody to plan.
static func party_plan(sim: Simulation, quest: Quest, members: Array[Adventurer]) -> Dictionary:
	var to := site(quest)
	if to == NO_CELL or members.is_empty():
		return {}
	var terms := party_terms(members, sim.data)
	var theirs := costs(sim.tuning, known(sim), terms)
	return {OUT: through(theirs, Region.map().guild, to, []), BACK: through(theirs, to, Region.map().guild, []),
		"terms": terms}


## A route through points, or the shortest when the points leave no way
## (the map has changed under them).
static func _planned(costs_now: Dictionary, from: Vector2i, to: Vector2i, points: Array) -> Dictionary:
	var route := through(costs_now, from, to, points)
	if route.is_empty():
		route = through(costs_now, from, to, [])
		points = []
	if route.is_empty():
		route = {"cells": [from, to] as Array[Vector2i], "days": 0.0}
	route["points"] = (points as Array).duplicate(true)
	return route


## How many of a route's cells are off the ways.
static func off_way_cells(cells: Array) -> int:
	var region := Region.map()
	var count := 0
	for cell: Vector2i in cells:
		if region.way(cell).is_empty():
			count += 1
	return count


# --- The argument at the counter -----------------------------------------------------


## How a party weighs its own routes against the clerk's (MB13, MB14), on
## its own reckoning, there and home together: {"saves": the days its own
## save it, "safer": true when it is cautious and its own leave the ways for
## fewer cells, "prefers": true when its own save route.prefer_days or more,
## or are safer}. A route no better for them is no temptation, so a party
## content with the clerk's takes it without a draw.
static func weigh(sim: Simulation, plan: Dictionary, theirs: Dictionary) -> Dictionary:
	var out := {"saves": 0.0, "safer": false, "prefers": false}
	if plan.is_empty() or theirs.is_empty() or (theirs[OUT] as Dictionary).is_empty() \
			or (theirs[BACK] as Dictionary).is_empty():
		return out
	var region := Region.map()
	var terms: Dictionary = theirs["terms"]
	var their_costs := costs(sim.tuning, known(sim), terms)
	var shown := 0.0
	var own := 0.0
	var shown_off := 0
	var own_off := 0
	for key: String in [OUT, BACK]:
		shown += Routes.walk_days(region, (plan[key] as Dictionary)["cells"], their_costs)
		own += float((theirs[key] as Dictionary)["days"])
		shown_off += off_way_cells((plan[key] as Dictionary)["cells"])
		own_off += off_way_cells((theirs[key] as Dictionary)["cells"])
	out["saves"] = maxf(0.0, shown - own)
	out["safer"] = bool(terms["cautious"]) and own_off < shown_off
	out["prefers"] = float(out["saves"]) >= sim.tuning.get_float("route.prefer_days") or bool(out["safer"])
	return out


## What the party at the counter says for its own route (RTE-5, MB13), or {}
## when it is content with the clerk's: {"by": the member most skilled in
## Survival, "why": "shorter" when its own save route.argue_days or more,
## "safer" when it is cautious and its own keep to the ways more, "line",
## "days_out" and "days_back": its routes on the desk's reckoning}.
static func argument(sim: Simulation, quest: Quest, members: Array[Adventurer]) -> Dictionary:
	if not on(sim.tuning):
		return {}
	var plan := clerk_plan(sim, quest)
	var theirs := party_plan(sim, quest, members)
	if plan.is_empty() or theirs.is_empty() or _taken_theirs(sim, quest, members):
		return {}
	var weighed := weigh(sim, plan, theirs)
	var why := ""
	if float(weighed["saves"]) >= sim.tuning.get_float("route.argue_days"):
		why = "shorter"
	elif bool(weighed["safer"]):
		why = "safer"
	if why.is_empty():
		return {}
	var speaker := _guide(members, sim.data)
	var desk := costs(sim.tuning, known(sim))
	return {
		"by": speaker.id,
		"why": why,
		"line": _line(speaker, "route_" + why, quest, sim.data),
		"days_out": snappedf(Routes.walk_days(Region.map(), (theirs[OUT] as Dictionary)["cells"], desk), 0.01),
		"days_back": snappedf(Routes.walk_days(Region.map(), (theirs[BACK] as Dictionary)["cells"], desk), 0.01),
	}


## The member most skilled in Survival, the first called on a tie.
static func _guide(members: Array[Adventurer], data: GameData) -> Adventurer:
	var best: Adventurer = members[0]
	for adventurer: Adventurer in members:
		if FieldSkills.for_quest(adventurer, "survival", data) > FieldSkills.for_quest(best, "survival", data):
			best = adventurer
	return best


## Their own line for it, or the default, picked by the quest.
static func _line(adventurer: Adventurer, key: String, quest: Quest, data: GameData) -> String:
	var lines := adventurer.voice_lines(key)
	if lines.is_empty():
		lines = data.default_voice.get(key, [])
	if lines.is_empty():
		return ""
	return str(lines[absi(("%s:%s:%s" % [key, quest.id, adventurer.id]).hash()) % lines.size()])


## True when the clerk took this party's own route for the quest.
static func _taken_theirs(sim: Simulation, quest: Quest, members: Array[Adventurer]) -> bool:
	var kept: Dictionary = sim.route_plans.get(quest.id, {})
	var theirs: Array = kept.get("theirs", [])
	var ids := PackedStringArray()
	for adventurer: Adventurer in members:
		ids.append(adventurer.id)
	ids.sort()
	return not members.is_empty() and ",".join(PackedStringArray(theirs)) == ",".join(ids)


# --- The clerk's choices -------------------------------------------------------------


## Lays the clerk's waypoints for a quest's routes, or takes the route of the
## party offered the job today (theirs). Returns "" or why it cannot.
static func plan(sim: Simulation, quest: Quest, out_points: Array, back_points: Array, theirs: bool) -> String:
	var to := site(quest)
	if to == NO_CELL:
		return "That job has no place on the map."
	var region := Region.map()
	var desk := costs(sim.tuning, known(sim))
	for points: Array in [out_points, back_points]:
		if points.size() > MOST_POINTS:
			return "A route can pass through %d places at most." % MOST_POINTS
		for point: Variant in points:
			if not _is_pair(point) or not region.in_bounds(Vector2i(int(point[0]), int(point[1]))):
				return "That is not on the map."
			if Routes.cell_days(region, region.index(Vector2i(int(point[0]), int(point[1]))), desk) <= 0.0:
				return "Nobody can cross there."
	var kept := {OUT: _pairs_of(out_points), BACK: _pairs_of(back_points), "theirs": []}
	if theirs:
		var offered: Dictionary = sim.offers.get(quest.id, {})
		if offered.is_empty() or int(offered["day"]) != sim.calendar.day:
			return "Nobody at the counter has a route of their own."
		kept["theirs"] = (offered["members"] as Array).duplicate()
	if through(desk, region.guild, to, kept[OUT]).is_empty() or through(desk, to, region.guild, kept[BACK]).is_empty():
		return "There is no way through those places."
	sim.route_plans[quest.id] = kept
	return ""


static func _is_pair(value: Variant) -> bool:
	return value is Array and (value as Array).size() == 2 and typeof(value[0]) in [TYPE_INT, TYPE_FLOAT] \
		and typeof(value[1]) in [TYPE_INT, TYPE_FLOAT]


static func _pairs_of(points: Array) -> Array:
	var out: Array = []
	for point: Variant in points:
		out.append([int(point[0]), int(point[1])])
	return out


# --- What the Simulation asks ------------------------------------------------------


## An offer's answer with, when routes are planned, what the party says for
## its own route (RTE-5): "route", argument's.
static func with_argument(sim: Simulation, quest: Quest, members: Array[Adventurer], done: Dictionary) -> Dictionary:
	if on(sim.tuning):
		done["route"] = argument(sim, quest, members)
	return done


## Simulation.plan_route (RTE-3, RTE-5): lays the clerk's waypoints on a
## posted quest's route there and home, each leg then the shortest between
## its points, or, with theirs, takes the route of the party offered the job
## today. Free. The plan holds until they are sent or the day ends. "" when
## done, or why not.
static func plan_action(sim: Simulation, quest_id: String, out_points: Array, back_points: Array, theirs: bool) -> String:
	if not on(sim.tuning):
		return "The desk plans no routes."
	if not sim.board.has(quest_id) and not sim.desk_slips.has(quest_id):
		return "That quest is not posted."
	return plan(sim, sim.quests[quest_id], out_points, back_points, theirs)


## Simulation.route_view: a quest's routes for the dispatch form, for the
## people at the counter: view's, with "map", the clerk's map to draw them
## on (map_view); {} with routes off or for a job with no place on the map.
static func screen(sim: Simulation, quest_id: String, member_ids: Array[String]) -> Dictionary:
	if not sim.quests.has(quest_id):
		return {}
	var members: Array[Adventurer] = []
	for id: String in member_ids:
		var adventurer := sim.find_adventurer(id)
		if adventurer != null:
			members.append(adventurer)
	var out := view(sim, sim.quests[quest_id], members)
	if not out.is_empty():
		out["map"] = map_view(sim)
	return out


# --- At dispatch ---------------------------------------------------------------------


## At dispatch (MB14, RTE-6): stores the plan shown and the routes the party
## takes. A party that prefers its own (weigh) keeps to the clerk's with
## keep_chance, drawn on its own generator; one content with the clerk's, or
## whose own the clerk took, takes the plan. Nothing for a quest with no
## site, or with routes off.
static func note_dispatch(sim: Simulation, quest: Quest, party: Party, members: Array[Adventurer]) -> void:
	if not on(sim.tuning):
		return
	var plan := clerk_plan(sim, quest)
	var theirs := party_plan(sim, quest, members)
	var took_theirs := _taken_theirs(sim, quest, members)
	sim.route_plans.erase(quest.id)
	if plan.is_empty() or theirs.is_empty() or (theirs[OUT] as Dictionary).is_empty() \
			or (theirs[BACK] as Dictionary).is_empty():
		return
	var region := Region.map()
	var desk := costs(sim.tuning, known(sim))
	var shown := {OUT: (theirs[OUT] as Dictionary)["cells"], BACK: (theirs[BACK] as Dictionary)["cells"]} if took_theirs \
		else {OUT: (plan[OUT] as Dictionary)["cells"], BACK: (plan[BACK] as Dictionary)["cells"]}
	party.route_out = pairs(shown[OUT])
	party.route_back = pairs(shown[BACK])
	party.route_days = {OUT: snappedf(Routes.walk_days(region, shown[OUT], desk), 0.01),
		BACK: snappedf(Routes.walk_days(region, shown[BACK], desk), 0.01)}
	party.route_theirs = took_theirs
	var kept := true
	if not took_theirs:
		var weighed := weigh(sim, plan, theirs)
		if bool(weighed["prefers"]):
			var draw := Resolver._generator({"seed": sim.rng_seed, "party_id": party.id}, "route").randi_range(1, 100)
			kept = draw <= keep_chance(members, float(weighed["saves"]), sim.tuning)
	party.route_kept = kept
	party.taken_out = party.route_out.duplicate(true) if kept else pairs((theirs[OUT] as Dictionary)["cells"])
	party.taken_back = party.route_back.duplicate(true) if kept else pairs((theirs[BACK] as Dictionary)["cells"])


## The chance, in percent, that a party keeps to the clerk's route (MB14):
## route.keep_base, more for their trust in the clerk and their Discipline,
## less for their Ambition and each day their own route would save, held
## between route.keep_least and route.keep_most.
static func keep_chance(members: Array[Adventurer], days_saved: float, tuning: Tuning) -> int:
	if members.is_empty():
		return tuning.get_int("route.keep_base")
	var trust := 0.0
	var discipline := 0.0
	var ambition := 0.0
	for adventurer: Adventurer in members:
		trust += adventurer.trust
		discipline += adventurer.temperament("discipline", tuning)
		ambition += adventurer.temperament("ambition", tuning)
	var n := float(members.size())
	var middle := tuning.get_float("temperament.default")
	var chance := tuning.get_float("route.keep_base") \
		+ tuning.get_float("route.keep_per_trust") * (trust / n - tuning.get_float("bond.trust_start")) \
		+ tuning.get_float("route.keep_per_discipline") * (discipline / n - middle) \
		- tuning.get_float("route.keep_per_ambition") * (ambition / n - middle) \
		- tuning.get_float("route.keep_per_day_saved") * days_saved
	return clampi(SimMath.round_half_up(chance), tuning.get_int("route.keep_least"), tuning.get_int("route.keep_most"))


# --- What the desk shows --------------------------------------------------------------


## Cells as [[x, y], ...], for saves and views.
static func pairs(cells: Array) -> Array:
	var out: Array = []
	for cell: Vector2i in cells:
		out.append([cell.x, cell.y])
	return out


## [[x, y], ...] as cells.
static func cells_of(points: Array) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for point: Variant in points:
		if point is Vector2i:
			out.append(point)
		else:
			out.append(Vector2i(int(point[0]), int(point[1])))
	return out


## The desk's guess at a route's danger, in words (MB12, MAP-8): from the
## terrain the survey shows along it, never the true danger, with what the
## desk has heard of any road it follows. "" for no route.
static func danger_guess(sim: Simulation, cells: Array) -> String:
	if cells.is_empty():
		return ""
	var region := Region.map()
	var survey := known(sim)
	var by_terrain: Dictionary = sim.tuning.value("route.estimate_by_terrain")
	var worst := ""
	var blank := 0
	var roads: Array[String] = []
	for cell: Vector2i in cells:
		var at := region.index(cell)
		if survey[at] == Region.BLANK:
			blank += 1
			continue
		var guess := str(by_terrain.get(region.terrain(cell), "F"))
		if worst.is_empty() or Region.DANGERS.find(guess) > Region.DANGERS.find(worst):
			worst = guess
		var way_id := region.way(cell)
		if not way_id.is_empty() and not roads.has(way_id) and sim.road_notes.has(way_id):
			roads.append(way_id)
	var words := str(GUESS_WORDS.get(worst, "")) if not worst.is_empty() else ""
	if blank > 0:
		words = ("%s, and some of it unmapped" % words) if not words.is_empty() else "unmapped country"
	var heard: Array[String] = []
	for road_id: String in roads:
		heard.append(RoadNotes.note_line(road_id, sim))
	if not heard.is_empty():
		words += ". " + ". ".join(heard)
	return RoadNotes.capitalised(words)


## What the dispatch form shows of a quest's routes for the party at the
## counter (Simulation.route_view): {"site": [x, y], "place": its name,
## "out" and "back": {"cells", "days", "points", "guess"}, "theirs": {"out",
## "back": cells, "days_out", "days_back", "taken"} when the party would
## rather go its own way or the clerk took its route, "argument" as
## argument() gives it}; {} with routes off or for a quest with no site.
static func view(sim: Simulation, quest: Quest, members: Array[Adventurer]) -> Dictionary:
	if not on(sim.tuning):
		return {}
	var plan := clerk_plan(sim, quest)
	if plan.is_empty():
		return {}
	var region := Region.map()
	var to := site(quest)
	var out := {"site": [to.x, to.y], "place": str(region.places[quest.region_place]["name"]), "theirs": {},
		"argument": {}}
	for key: String in [OUT, BACK]:
		var route: Dictionary = plan[key]
		out[key] = {"cells": pairs(route["cells"]), "days": snappedf(float(route["days"]), 0.01),
			"points": route["points"], "guess": danger_guess(sim, route["cells"])}
	var theirs := party_plan(sim, quest, members)
	if theirs.is_empty() or (theirs[OUT] as Dictionary).is_empty() or (theirs[BACK] as Dictionary).is_empty():
		return out
	var taken := _taken_theirs(sim, quest, members)
	if taken or bool(weigh(sim, plan, theirs)["prefers"]):
		var desk := costs(sim.tuning, known(sim))
		out["theirs"] = {OUT: pairs((theirs[OUT] as Dictionary)["cells"]), BACK: pairs((theirs[BACK] as Dictionary)["cells"]),
			"days_out": snappedf(Routes.walk_days(region, (theirs[OUT] as Dictionary)["cells"], desk), 0.01),
			"days_back": snappedf(Routes.walk_days(region, (theirs[BACK] as Dictionary)["cells"], desk), 0.01),
			"taken": taken}
	out["argument"] = argument(sim, quest, members)
	return out


## The clerk's map to draw (MAP-9), as the survey shows it: {"size",
## "cell_days", "guild": [x, y], "terrain": a string a row, one letter a cell
## (TERRAIN_LETTERS), a space where the map is blank, "survey": a string a
## row, "c", "s" or "b", "ways": [{"kind", "cells"}] for each run of a way
## the map shows, "crossings": [{"kind", "x", "y"}], "places": [{"name",
## "kind", "x", "y", "text": what the survey says of it}] on charted and
## sketchy cells, "pencil": the trips debriefed, as MapNotes.lines}. Never
## the truth of a blank cell, nor a writer's note.
static func map_view(sim: Simulation) -> Dictionary:
	var region := Region.map()
	var survey := known(sim)
	var terrain: Array[String] = []
	var states: Array[String] = []
	for y: int in range(region.size):
		var row := ""
		var state := ""
		for x: int in range(region.size):
			var at := region.index(Vector2i(x, y))
			var blank := survey[at] == Region.BLANK
			row += " " if blank else TERRAIN_LETTERS[region.terrain_index(at)]
			state += Region.SURVEY[survey[at]].left(1)
		terrain.append(row)
		states.append(state)
	var ways: Array[Dictionary] = []
	var crossings: Array[Dictionary] = []
	var way_ids := region.ways.keys()
	way_ids.sort()
	for way_id: String in way_ids:
		var way: Dictionary = region.ways[way_id]
		var run: Array = []
		for cell: Vector2i in way["cells"]:
			if survey[region.index(cell)] == Region.BLANK:
				if run.size() > 1:
					ways.append({"kind": way["kind"], "cells": run})
				run = []
				continue
			run.append([cell.x, cell.y])
			var crossing := region.crossing(cell)
			if not crossing.is_empty() and not crossings.any(func(c: Dictionary) -> bool:
					return int(c["x"]) == cell.x and int(c["y"]) == cell.y):
				crossings.append({"kind": crossing, "x": cell.x, "y": cell.y})
		if run.size() > 1:
			ways.append({"kind": way["kind"], "cells": run})
	var places: Array[Dictionary] = []
	var place_ids := region.places.keys()
	place_ids.sort()
	for place_id: String in place_ids:
		var place: Dictionary = region.places[place_id]
		if survey[region.index(Vector2i(int(place["x"]), int(place["y"])))] == Region.BLANK:
			continue
		places.append({"name": place["name"], "kind": place["kind"], "x": place["x"], "y": place["y"],
			"text": place["survey"]})
	return {"size": region.size, "cell_days": region.cell_days, "guild": [region.guild.x, region.guild.y],
		"terrain": terrain, "survey": states, "ways": ways, "crossings": crossings, "places": places,
		"pencil": MapNotes.lines(sim)}
