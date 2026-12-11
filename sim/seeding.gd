class_name Seeding
extends RefCounted
## Stage M8 of the regional map (brief section 10): seeding the world. With
## seed.enabled, a regular job drawn from the pool does not walk in at once:
## its cause is put on the true map at the job's place (SEE-2), and how it
## reaches the desk is its reporting mode (SEE-3, SEE-4), by the kind of its
## place (seed.mode_by_kind; a quest's own "reporting" says otherwise):
##   walks_in: its client walks in after seed.walk_in_days (a job in town);
##   either: its client walks in after seed.either_days, or the day after
##   somebody notices it, whichever is first (a village, a farm, an abbey);
##   noticed: it becomes a job only once somebody notices it, a party on the
##   road (RoadSights) or someone passing (seed.passing_*), and the day
##   after its client walks in (a cave, a tomb, a cairn).
## Nobody noticing makes it worse (SEE-6): after seed.grow_days it grows a
## rank, and a cause that must be noticed and never is strikes on its own
## after seed.strike_days, its client walking in with the aftermath, a rank
## harder than the job was written. Some end on their own first (SEE-7,
## seed.end_percent). A cause that moves (seed.moving_tags, at a peopled
## place) comes from seed.move_cells away and reaches the place the day its
## client walks in (SEE-5), on a path set by the seed. Its stages: starting,
## growing, struck (its client walked in), ended. A struck cause ends when
## its job is done with, or expires.
##
## The pacing rule (SEE-9): whenever fewer than seed.work_least jobs wait at
## the desk, on the desk or on the board, one more is seeded from the pool to
## walk in today; and every draw from the pool is weighted toward the places
## near a plot in play (seed.plot_area_*) and toward low-rank work in town
## (seed.town_low_*).
##
## Kept in Simulation.seeded: {"causes": [record], "next": the next id}.
## A record: {"id" ("seed:<n>"), "def_id", "place", "x", "y" (-1 for a job in
## town), "mode", "moves", "start_x", "start_y" (where a mover set out),
## "begun", "walk_day" (-1 while it waits to be noticed), "grow_day",
## "strike_day", "end_day" (-1 for none), "noticed" (the day somebody noticed
## it, or -1), "grown", "stage", "quest_id", "closed_day" (-1 while it is
## there)}. The true map is hidden from the clerk: nothing here is shown.
## Static functions taking the simulation.

const PREFIX := "seed:"
## A plot's job in play, as a trouble on the true map.
const JOB := "job:"
const CAUSES := "causes"
const NEXT := "next"
## The reporting modes (SEE-4).
const WALKS_IN := "walks_in"
const EITHER := "either"
const NOTICED := "noticed"
const MODES: Array[String] = [WALKS_IN, EITHER, NOTICED]
## Its stages (SEE-5): starting and growing while it is out there unknown,
## struck once its client walked in, ended when it is over.
const STARTING := "starting"
const GROWING := "growing"
const STRUCK := "struck"
const ENDED := "ended"


## True when the world is seeded (seed.enabled): needs the region map.
static func on(tuning: Tuning) -> bool:
	return Routes.on(tuning) and tuning.has("seed.enabled") and bool(tuning.value("seed.enabled"))


static func causes(sim: Simulation) -> Array:
	return sim.seeded.get(CAUSES, [])


## The causes still out there unknown (starting or growing).
static func waiting(sim: Simulation) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for record: Dictionary in causes(sim):
		if [STARTING, GROWING].has(str(record["stage"])):
			out.append(record)
	return out


## The def ids of the jobs whose causes are out there unknown: kept out of
## the pool until they walk in or end.
static func waiting_defs(sim: Simulation) -> Array[String]:
	var out: Array[String] = []
	for record: Dictionary in waiting(sim):
		out.append(str(record["def_id"]))
	return out


## Puts a regular job's cause on the true map (SEE-2), as its reporting mode
## and a generator of its own say; one due today walks in at once. Returns
## the record.
static func plant(sim: Simulation, def_id: String, mode: String = "") -> Dictionary:
	var tuning := sim.tuning
	var def := sim.data.quest_def(def_id)
	var region := Region.map()
	var id := int(sim.seeded.get(NEXT, 1))
	sim.seeded[NEXT] = id + 1
	var rng := _rng(sim, id)
	var place := str(def.get("region_place", ""))
	var at := RoutePlans.NO_CELL
	var kind := ""
	if region.has_place(place):
		var spot: Dictionary = region.places[place]
		at = Vector2i(int(spot["x"]), int(spot["y"]))
		kind = str(spot.get("kind", ""))
	else:
		place = str(def.get("place", ""))
	if mode.is_empty():
		mode = mode_of(tuning, def, kind, region.in_bounds(at))
	var today := sim.calendar.day
	var record := {"id": PREFIX + str(id), "def_id": def_id, "place": place, "x": at.x, "y": at.y, "mode": mode,
		"moves": false, "start_x": at.x, "start_y": at.y, "begun": today, "walk_day": -1,
		"grow_day": today + tuning.get_int("seed.grow_days"), "strike_day": -1, "end_day": -1, "noticed": -1,
		"grown": 0, "stage": STARTING, "quest_id": "", "closed_day": -1}
	match mode:
		WALKS_IN:
			record["walk_day"] = today + _between(rng, tuning.get_list("seed.walk_in_days"))
		EITHER:
			record["walk_day"] = today + _between(rng, tuning.get_list("seed.either_days"))
		_:
			record["strike_day"] = today + _between(rng, tuning.get_list("seed.strike_days"))
			if rng.randi_range(1, 100) <= tuning.get_int("seed.end_percent"):
				record["end_day"] = rng.randi_range(today + 1, int(record["strike_day"]) - 1)
	var arrive := int(record["walk_day"])
	if mode == EITHER and region.in_bounds(at) and _moves(tuning, def) and arrive > today:
		var angle := rng.randf_range(0.0, TAU)
		var reach := float(tuning.get_int("seed.move_cells"))
		var from := at + Vector2i(roundi(cos(angle) * reach), roundi(sin(angle) * reach))
		from = Vector2i(clampi(from.x, 0, region.size - 1), clampi(from.y, 0, region.size - 1))
		record.merge({"moves": true, "start_x": from.x, "start_y": from.y}, true)
	(sim.seeded.get_or_add(CAUSES, []) as Array).append(record)
	if arrive >= 0 and arrive <= today:
		_walk_in(sim, record)
	return record


## A cause's reporting mode: the quest's own "reporting", else walks_in for
## a job in town, else by the kind of its place (seed.mode_by_kind), noticed
## where none is written.
static func mode_of(tuning: Tuning, def: Dictionary, kind: String, on_map: bool) -> String:
	var own := str(def.get("reporting", ""))
	if MODES.has(own):
		return own
	if not on_map:
		return WALKS_IN
	return str((tuning.value("seed.mode_by_kind") as Dictionary).get(kind, NOTICED))


static func _moves(tuning: Tuning, def: Dictionary) -> bool:
	var moving: Array = tuning.get_list("seed.moving_tags")
	return (def.get("visible_tags", []) as Array).any(func(tag: Variant) -> bool: return moving.has(str(tag)))


## Where a cause is on a day (SEE-5): a mover on the straight way from where
## it set out to its place, there on its walk day; anything else at its place.
static func cell_on(record: Dictionary, day: int) -> Vector2i:
	var at := Vector2i(int(record["x"]), int(record["y"]))
	if not bool(record.get("moves", false)):
		return at
	var from := Vector2i(int(record["start_x"]), int(record["start_y"]))
	var span := float(int(record["walk_day"]) - int(record["begun"]))
	if span <= 0.0:
		return at
	var part := clampf(float(day - int(record["begun"])) / span, 0.0, 1.0)
	return Vector2i(roundi(lerpf(from.x, at.x, part)), roundi(lerpf(from.y, at.y, part)))


## Each morning: what ended more than seed.keep_days ago is forgotten (no
## trip is out that long) unless it made a job a rank harder (after_load);
## what has ended ends, what nobody noticed grows, someone passing may notice
## what waits, and whatever is due walks in.
static func morning(sim: Simulation) -> void:
	if not on(sim.tuning) or causes(sim).is_empty():
		return
	var today := sim.calendar.day
	var keep := sim.tuning.get_int("seed.keep_days")
	sim.seeded[CAUSES] = causes(sim).filter(func(record: Dictionary) -> bool:
		return str(record["stage"]) != ENDED or today - int(record["closed_day"]) <= keep \
			or (int(record["grown"]) > 0 and not str(record["quest_id"]).is_empty()))
	for record: Dictionary in causes(sim):
		var stage := str(record["stage"])
		if stage == STRUCK:
			var quest: Quest = sim.quests.get(str(record["quest_id"]))
			if quest == null or not [Quest.Status.IN_TRAY, Quest.Status.POSTED, Quest.Status.AWAY].has(quest.status):
				_end(record, today)
			continue
		if stage == ENDED:
			continue
		if int(record["end_day"]) >= 0 and today >= int(record["end_day"]):
			_end(record, today)
			continue
		if int(record["noticed"]) < 0 and today >= int(record["grow_day"]) and int(record["grown"]) == 0:
			record["grown"] = 1
			record["stage"] = GROWING
		if int(record["noticed"]) < 0 and _passed_by(sim, record):
			noticed(sim, str(record["id"]))
		var walk := int(record["walk_day"])
		var strike := int(record["strike_day"])
		if (walk >= 0 and today >= walk) or (strike >= 0 and today >= strike):
			_walk_in(sim, record)


## Somebody passing a cause that waits to be noticed sees it, on a draw of
## its own: within seed.passing_cells of a way, seed.passing_base percent a
## day and seed.passing_per_size more for each step of its size.
static func _passed_by(sim: Simulation, record: Dictionary) -> bool:
	if str(record["mode"]) == WALKS_IN or int(record["x"]) < 0:
		return false
	var tuning := sim.tuning
	var region := Region.map()
	var at := cell_on(record, sim.calendar.day)
	var reach := tuning.get_int("seed.passing_cells")
	var near := false
	for dy: int in range(-reach, reach + 1):
		for dx: int in range(-reach, reach + 1):
			var cell := at + Vector2i(dx, dy)
			if region.in_bounds(cell) and not region.ways_at(cell).is_empty():
				near = true
	if not near:
		return false
	var rng := RandomNumberGenerator.new()
	rng.seed = ("%d|%s|passed:%d" % [sim.rng_seed, record["id"], sim.calendar.day]).hash()
	var chance := tuning.get_int("seed.passing_base") + tuning.get_int("seed.passing_per_size") * size_of(sim, record)
	return rng.randi_range(1, 100) <= chance


## How easy a cause is to notice: notice.size_by_rank for its job's rank, and
## a step more for each rank it grew.
static func size_of(sim: Simulation, record: Dictionary) -> int:
	var rank := str(sim.data.quest_def(str(record["def_id"])).get("true_rank", "F"))
	var sizes: Dictionary = sim.tuning.value("notice.size_by_rank") if sim.tuning.has("notice.size_by_rank") else {}
	return int(sizes.get(rank, 1)) + int(record["grown"])


## Somebody noticed a cause (a party told the clerk of it, or someone
## passing saw it): nobody noticing it no longer makes it worse, and its
## client walks in tomorrow if they were not coming sooner. Nothing for a
## cause that has walked in or ended, or for another kind of thing.
static func noticed(sim: Simulation, thing_id: String) -> void:
	for record: Dictionary in waiting(sim):
		if str(record["id"]) != thing_id or int(record["noticed"]) >= 0:
			continue
		record["noticed"] = sim.calendar.day
		var walk := int(record["walk_day"])
		record["walk_day"] = sim.calendar.day + 1 if walk < 0 else mini(walk, sim.calendar.day + 1)


## Its client walks in with the job (SEE-3), a rank harder for each it grew
## (SEE-6). A job already in play takes the cause over, and one a running
## plot holds back ends it (PlotDesk.withdrawn).
static func _walk_in(sim: Simulation, record: Dictionary) -> void:
	var def_id := str(record["def_id"])
	if PlotDesk.withdrawn(sim).has(def_id):
		_end(record, sim.calendar.day)
		return
	for quest: Quest in sim.quests.values():
		if quest.def_id == def_id and [Quest.Status.IN_TRAY, Quest.Status.POSTED, Quest.Status.AWAY].has(quest.status):
			record["stage"] = STRUCK
			record["quest_id"] = quest.id
			return
	var quest_id := Quest.instance_id(def_id, sim.calendar.month())
	if sim.quests.has(quest_id):
		_end(record, sim.calendar.day)
		return
	sim.quest_pool.erase(def_id)
	DeskVisits.receive_slip(sim, def_id)
	record["stage"] = STRUCK
	record["quest_id"] = quest_id
	_grow(sim, record)


## A job a grown cause brought in is the harder for it, held at the top rank.
static func _grow(sim: Simulation, record: Dictionary) -> void:
	var quest: Quest = sim.quests.get(str(record["quest_id"]))
	if quest != null and int(record["grown"]) > 0:
		quest.true_rank = mini(sim.data.rank_value(str(sim.data.quest_def(quest.def_id)["true_rank"])) + int(record["grown"]),
			sim.data.ranks.size())


## A party dealt with a cause (a mission of the guild's own, regional map
## M9): it ends today, and its client never comes. Nothing for one ended.
static func resolve(sim: Simulation, thing_id: String) -> void:
	for record: Dictionary in causes(sim):
		if str(record["id"]) == thing_id and str(record["stage"]) != ENDED:
			_end(record, sim.calendar.day)


static func _end(record: Dictionary, day: int) -> void:
	record["stage"] = ENDED
	record["closed_day"] = day


## After a load: a job a grown cause brought in is the harder for it again,
## since a quest's rank is content and comes back from its file.
static func after_load(sim: Simulation) -> void:
	for record: Dictionary in causes(sim):
		if not str(record["quest_id"]).is_empty():
			_grow(sim, record)


## The pacing rule (SEE-9): while fewer than seed.work_least jobs wait at
## the desk, on the desk or on the board, one more walks in today, drawn from
## the pool as WorldEffects.pick draws.
static func pace(sim: Simulation) -> void:
	if not on(sim.tuning):
		return
	var least := sim.tuning.get_int("seed.work_least")
	for i: int in range(least):
		if sim.intake.size() + sim.desk_slips.size() + sim.board.size() >= least or sim.quest_pool.is_empty():
			return
		var index := WorldEffects.pick(sim)
		var def_id := sim.quest_pool[index]
		sim.quest_pool.remove_at(index)
		var record := plant(sim, def_id, WALKS_IN)
		if str(record["stage"]) != STRUCK:
			record["walk_day"] = sim.calendar.day
			_walk_in(sim, record)


## How much more likely a job is to be drawn from the pool, in percent
## (SEE-9): 100, times seed.plot_area_weight near a plot in play, times
## seed.town_low_weight for a job in town at seed.town_low_rank or under.
static func weight(sim: Simulation, def: Dictionary, areas: Array[Vector2i]) -> int:
	var tuning := sim.tuning
	var percent := 100
	var region := Region.map()
	var place := str(def.get("region_place", ""))
	if region.has_place(place):
		var at := Vector2i(int(region.places[place]["x"]), int(region.places[place]["y"]))
		var reach := tuning.get_int("seed.plot_area_cells")
		if areas.any(func(cell: Vector2i) -> bool: return maxi(absi(cell.x - at.x), absi(cell.y - at.y)) <= reach):
			percent = percent * tuning.get_int("seed.plot_area_weight") / 100
	else:
		var low := sim.data.rank_value(str(tuning.value("seed.town_low_rank")))
		if sim.data.rank_value(str(def.get("true_rank", "F"))) > low:
			return percent
		percent = percent * tuning.get_int("seed.town_low_weight") / 100
	return percent


## Where the plots are at work: the places of plot jobs in play and of the
## plot's causes left open.
static func plot_areas(sim: Simulation) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var region := Region.map()
	var places: Array[String] = []
	for quest: Quest in sim.quests.values():
		if Quest.is_plot_def(quest.def_id) and [Quest.Status.IN_TRAY, Quest.Status.POSTED, Quest.Status.AWAY].has(quest.status):
			places.append(quest.region_place)
	for thing: Dictionary in RoadSights.plot_causes(sim):
		places.append(str(thing["place"]))
	for place: String in places:
		if region.has_place(place):
			out.append(Vector2i(int(region.places[place]["x"]), int(region.places[place]["y"])))
	return out


## What makes the country dangerous for a trip (REG-5), for the walk's state
## (RoadNotes.state's "troubles"): everything on the true map, the plot's
## causes left open and the seeded causes, their clients come in or not,
## as RoadSights.things gives them (every), and the plot's jobs in play at
## their places, placed there as they appear (SEE-8), "job:<quest id>".
## [] with seeding off.
static func troubles(sim: Simulation) -> Array[Dictionary]:
	if not on(sim.tuning):
		return [] as Array[Dictionary]
	var out := RoadSights.things(sim, true)
	var region := Region.map()
	var sizes: Dictionary = sim.tuning.value("notice.size_by_rank")
	var ids := sim.quests.keys()
	ids.sort()
	for quest_id: String in ids:
		var quest: Quest = sim.quests[quest_id]
		if not Quest.is_plot_def(quest.def_id) or not region.has_place(quest.region_place) \
				or not [Quest.Status.IN_TRAY, Quest.Status.POSTED, Quest.Status.AWAY].has(quest.status):
			continue
		var spot: Dictionary = region.places[quest.region_place]
		var letter := sim.data.rank_letter(clampi(quest.true_rank, 1, sim.data.ranks.size()))
		out.append({"id": JOB + quest_id, "x": int(spot["x"]), "y": int(spot["y"]), "size": int(sizes.get(letter, 1)),
			"rank": quest.true_rank, "tags": quest.visible_tags.duplicate(), "place": quest.region_place,
			"from": quest.arrived_day, "to": -1})
	return out


## How dangerous the troubles about a cell make it on a day (REG-5): within
## seed.danger_cells of it, the worst one's rank less seed.danger_less, a
## rank more for each other one, held at the top rank; 0 for none. Not the
## job's own place, whose danger is the work's.
static func danger_near(state: Variant, cell: Vector2i, day: int, job_place: String, data: GameData) -> int:
	if not state is Dictionary or not (state as Dictionary).has("troubles"):
		return 0
	var tuning := data.tuning
	var reach := tuning.get_int("seed.danger_cells")
	var worst := 0
	var count := 0
	for thing: Dictionary in (state as Dictionary)["troubles"]:
		if str(thing["place"]) == job_place or not RoadSights.there_on(thing, day):
			continue
		var at := RoadSights.cell_on(thing, day)
		if maxi(absi(at.x - cell.x), absi(at.y - cell.y)) > reach:
			continue
		worst = maxi(worst, int(thing["rank"]))
		count += 1
	if count == 0:
		return 0
	return clampi(worst - tuning.get_int("seed.danger_less") + count - 1, 0, data.ranks.size())


## What a party at the wrong place finds there instead (ARR-3): the nearest
## trouble within arrive.found_within_cells of where it stopped, on the day
## it stopped, not the job's own; its id goes on the trip as "found". Nothing
## for a trip that reached the site or turned back.
static func found(trip: Dictionary, state: Variant, job_place: String, data: GameData, depart_day: int) -> void:
	var wrong: Array = trip.get("wrong_cell", [])
	if wrong.size() < 2 or not state is Dictionary or not (state as Dictionary).has("troubles"):
		return
	var cells: Array = trip.get("cells", [])
	var turn := clampi(int(trip.get("turn", 0)), 0, maxi(0, cells.size() - 1))
	var day := depart_day + (floori(float((cells[turn] as Array)[2])) if not cells.is_empty() else 0)
	var stopped := Vector2i(int(wrong[0]), int(wrong[1]))
	var best := data.tuning.get_int("arrive.found_within_cells") + 1
	for thing: Dictionary in (state as Dictionary)["troubles"]:
		if str(thing["place"]) == job_place or not RoadSights.there_on(thing, day):
			continue
		var at := RoadSights.cell_on(thing, day)
		var gap := maxi(absi(at.x - stopped.x), absi(at.y - stopped.y))
		if gap < best:
			best = gap
			trip["found"] = str(thing["id"])


static func _between(rng: RandomNumberGenerator, span: Array) -> int:
	if span.is_empty():
		return 0
	return rng.randi_range(int(span[0]), int(span[span.size() - 1]))


static func _rng(sim: Simulation, id: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = ("%d|seed:%d" % [sim.rng_seed, id]).hash()
	return rng
