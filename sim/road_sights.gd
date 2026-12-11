class_name RoadSights
extends RefCounted
## Stage M7 of the regional map (brief section 10): on the road. Whatever the
## true map holds near a party's trip on the day it passed can be noticed
## (ROD-1, ROD-2), checked cell by cell against the true map as it stood the
## day each cell was crossed (FIX-2); noticing it changes nothing about the
## trip. The trip is looked over when the party is debriefed, since the true
## map keeps when each thing on it began and ended.
##
## What is on the true map: the plot's causes left open at a place of the
## region (Causes), each the size its rank gives, and with the world seeded
## (stage M8, Seeding) the regular jobs' causes still out there unknown, a
## mover where it was on the day.
##
## What a party noticed goes on its debrief report as "road_sights":
## [{"thing", "who" (the survivor who saw it), "clear" (saw what it was),
## "words", "place" (the place named), "x", "y" (where the marker goes: the
## thing itself when seen clearly, else where the party was), "day" (the day
## it was seen), "stretch" ("out" or "home"), "volunteered", "hint",
## "question", "detail", "found" (found at the wrong place, ARR-3), "hinted",
## "told", "marked"}]. The one who saw it hints at it in the debrief, unasked
## when they would tell the truth and are not reserved (or found it at the
## wrong place); otherwise only when the clerk asks how the road was. Asking
## what it was gives the detail, and the marker goes on the clerk's map
## (ROD-3). Static functions taking the simulation.

## A thing on the true map: a cause's id begins with this.
const CAUSE := "cause:"
## Whether it was seen on the way out or the way home.
const OUT := "out"
const HOME := "home"
## The lines for what a party found at the wrong place (ARR-3).
const FOUND := "found"


## True when parties notice things on the road (notice.enabled): needs the
## clerk's map to put them on (MapNotes.on).
static func on(tuning: Tuning) -> bool:
	return MapNotes.on(tuning) and tuning.has("notice.enabled") and bool(tuning.value("notice.enabled"))


## What is on the true map that a party could notice, each thing {"id", "x",
## "y", "size", "tags", "place" (the region place it is at), "from" (the day
## it began), "to" (the day it ended, or -1), and for a seeded cause
## "record", its Seeding record, for where it was on a day}: the plot's causes
## left open at a place of the region, whenever they opened, then the seeded
## causes that never reached the desk (Seeding: still out there, or ended
## unknown); every one, those whose clients walked in too. Each has its
## "rank" as well (rank_value, a grown cause the more).
static func things(sim: Simulation, every: bool = false) -> Array[Dictionary]:
	var out := plot_causes(sim)
	if not Seeding.on(sim.tuning):
		return out
	var sizes: Dictionary = sim.tuning.value("notice.size_by_rank")
	for record: Dictionary in Seeding.causes(sim):
		if int(record["x"]) < 0 or (not every and not str(record["quest_id"]).is_empty()):
			continue
		var def := sim.data.quest_def(str(record["def_id"]))
		var rank := str(def.get("true_rank", ""))
		out.append({"id": str(record["id"]), "x": int(record["x"]), "y": int(record["y"]),
			"size": int(sizes.get(rank, 1)) + int(record["grown"]),
			"rank": mini(sim.data.rank_value(rank) + int(record["grown"]), sim.data.ranks.size()),
			"tags": (def.get("visible_tags", []) as Array).duplicate(), "place": str(record["place"]),
			"from": int(record["begun"]), "to": int(record["closed_day"]), "record": record})
	return out


## Where a thing was on a day: a seeded cause that moves where it had got to.
static func cell_on(thing: Dictionary, day: int) -> Vector2i:
	if thing.has("record"):
		return Seeding.cell_on(thing["record"], day)
	return Vector2i(int(thing["x"]), int(thing["y"]))


## The plot's causes left open at a place of the region, as things.
static func plot_causes(sim: Simulation) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var world: PlotWorld = sim.plot_world
	if world == null:
		return out
	var region := Region.map()
	var sizes: Dictionary = sim.tuning.value("notice.size_by_rank")
	var keys: Array = world.causes.keys()
	keys.sort()
	for key: Variant in keys:
		var entry: Dictionary = world.causes[key]
		var record := Causes.cause(sim.data, str(key))
		var place := str(record.get("region_place", ""))
		if not region.has_place(place):
			continue
		var at: Dictionary = region.places[place]
		out.append({"id": CAUSE + str(key), "x": int(at["x"]), "y": int(at["y"]),
			"size": int(sizes.get(str(record.get("rank", "")), 1)),
			"rank": sim.data.rank_value(str(record.get("rank", "F"))), "tags": (record.get("tags", []) as Array).duplicate(),
			"place": place, "from": int(entry["opened"]),
			"to": int(entry["closed_day"]) if not str(entry["closed"]).is_empty() else -1})
	return out


## True when a thing was on the true map on a day.
static func there_on(thing: Dictionary, day: int) -> bool:
	return int(thing["from"]) <= day and (int(thing["to"]) < 0 or day < int(thing["to"]))


## What a party back from a trip noticed on the road (ROD-1, ROD-2, FIX-2),
## as road_sights' entries. Each thing nearer the trip than
## notice.within_cells on a day it was there, and not at the job itself, is
## noticed on one roll, from where the trip came closest to it: its size, how
## far off it was, and the party's pooled Survival, Perception and Stealth and
## its Wilderness strength. The roll is the party's and the thing's own, so
## nothing else moves. Whoever back has the best Perception saw it (ties to
## the lead, then the order sent), clearly at notice.clear_at or better.
## What a party at the wrong place found there instead (the trip's "found",
## ARR-3, Seeding.found) is seen clearly and for sure, where they stopped,
## and said unasked.
## [] with noticing off, for a party that walked no trip or with nobody back.
static func look(sim: Simulation, party: Party, quest: Quest, survivors: Array[Adventurer]) -> Array[Dictionary]:
	if not on(sim.tuning) or (party.trip.get("cells", []) as Array).is_empty() or survivors.is_empty():
		return [] as Array[Dictionary]
	var among := things(sim)
	var found := str(party.trip.get("found", ""))
	if not found.is_empty() and not among.any(func(thing: Dictionary) -> bool: return str(thing["id"]) == found):
		among.append_array(Seeding.troubles(sim).filter(func(thing: Dictionary) -> bool: return str(thing["id"]) == found))
	return look_among(sim, party, quest, survivors, among)


## What a party noticed, on its debrief report as road_sights, when it
## noticed anything.
static func report(sim: Simulation, party: Party, quest: Quest, survivors: Array[Adventurer]) -> void:
	var seen := look(sim, party, quest, survivors)
	if not seen.is_empty():
		party.report["road_sights"] = seen


## look, among these things.
static func look_among(sim: Simulation, party: Party, quest: Quest, survivors: Array[Adventurer],
		among: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var cells: Array = party.trip.get("cells", [])
	if not on(sim.tuning) or cells.is_empty() or survivors.is_empty() or among.is_empty():
		return out
	var tuning := sim.tuning
	var sent: Array[Adventurer] = []
	for member_id: String in party.member_ids:
		var member := sim.find_adventurer(member_id)
		if member != null:
			sent.append(member)
	var pools := FieldSkills.pools(sent, sim.data)
	var wilderness := int(RoutePlans.party_terms(sent, sim.data)["wilderness"])
	var within := tuning.get_int("notice.within_cells")
	var turn := clampi(int(party.trip.get("turn", cells.size() - 1)), 0, cells.size() - 1)
	var who := _sharpest(sim, survivors, party.lead_id)
	var found := str(party.trip.get("found", ""))
	for thing: Dictionary in among:
		if str(thing["id"]) == found:
			var stopped: Array = cells[turn]
			out.append(_sight(sim, thing, who, Vector2i(int(stopped[0]), int(stopped[1])),
				party.depart_day + floori(float(stopped[2])), OUT, _thing_rng(sim, party, thing), true))
			continue
		if str(thing["place"]) == quest.region_place:
			continue
		var closest := within + 1
		var nearest := -1
		for i: int in range(cells.size()):
			var entry: Array = cells[i]
			var day := party.depart_day + floori(float(entry[2]))
			var spot := cell_on(thing, day)
			var gap := maxi(absi(int(entry[0]) - spot.x), absi(int(entry[1]) - spot.y))
			if gap < closest and there_on(thing, day):
				closest = gap
				nearest = i
		if nearest < 0:
			continue
		var rng := _thing_rng(sim, party, thing)
		if rng.randi_range(1, 100) > chance(tuning, int(thing["size"]), closest, pools, wilderness):
			continue
		var passed: Array = cells[nearest]
		var seen_day := party.depart_day + floori(float(passed[2]))
		out.append(_sight(sim, thing, who, Vector2i(int(passed[0]), int(passed[1])), seen_day,
			OUT if nearest <= turn else HOME, rng))
	return out


## The party's own draw for a thing, so nothing else moves.
static func _thing_rng(sim: Simulation, party: Party, thing: Dictionary) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = ("%d|sight:%d:%s" % [sim.rng_seed, party.id, thing["id"]]).hash()
	return rng


## The chance in percent of noticing a thing (ROD-2): notice.base, more for
## its size, less for each cell it was off the path, more for the party's
## pooled Survival, Perception and Stealth and its Wilderness strength, held
## between notice.least and notice.most.
static func chance(tuning: Tuning, size: int, gap: int, pools: Dictionary, wilderness: int) -> int:
	var points := tuning.get_float("notice.base") + tuning.get_float("notice.per_size") * float(size) \
		- tuning.get_float("notice.per_cell_off") * float(gap) \
		+ tuning.get_float("notice.per_survival") * float(pools.get("survival", 0)) \
		+ tuning.get_float("notice.per_perception") * float(pools.get("perception", 0)) \
		+ tuning.get_float("notice.per_stealth") * float(pools.get("stealth", 0)) \
		+ tuning.get_float("notice.per_wilderness") * float(wilderness)
	return clampi(roundi(points), tuning.get_int("notice.least"), tuning.get_int("notice.most"))


## Whoever back has the best Perception: ties to the lead, then the order.
static func _sharpest(sim: Simulation, survivors: Array[Adventurer], lead_id: String) -> Adventurer:
	var best: Adventurer = null
	var best_rating := 0
	for member: Adventurer in survivors:
		var rating := FieldSkills.for_quest(member, "perception", sim.data)
		if best == null or rating > best_rating or (rating == best_rating and member.id == lead_id):
			best = member
			best_rating = rating
	return best


## One thing noticed, as road_sights holds it: seen clearly, its words by the
## first of its tags that road_notes.json's seen.clear names, and the marker
## at the thing; else the vague words, and the marker where the party was.
## The place named is the nearest to where the marker goes. What a party
## found at the wrong place it saw clearly, and says unasked, in the found
## lines ("found": true).
static func _sight(sim: Simulation, thing: Dictionary, who: Adventurer, passed: Vector2i, day: int, stretch: String,
		rng: RandomNumberGenerator, found: bool = false) -> Dictionary:
	var tuning := sim.tuning
	var seen: Dictionary = sim.data.road_notes.get("seen", {})
	var clear := found or FieldSkills.for_quest(who, "perception", sim.data) >= tuning.get_int("notice.clear_at")
	var words := str(seen.get("vague", ""))
	var at := passed
	if clear:
		at = cell_on(thing, day)
		words = clear_words(sim, thing["tags"], words)
	var place := place_near(at)
	var fill := {"place": place, "words": words, "Words": RoadNotes.capitalised(words)}
	var hints: Dictionary = seen.get("hint", {})
	var details: Dictionary = seen.get("detail", {})
	return {"thing": str(thing["id"]), "who": who.id, "clear": clear, "words": words, "place": place,
		"moves": bool((thing.get("record", {}) as Dictionary).get("moves", false)),
		"x": at.x, "y": at.y, "day": day, "stretch": stretch,
		"volunteered": found or (DebriefTalk.tells_true(who, tuning)
			and who.temperament("sociability", tuning) >= tuning.get_int("temperament.low")),
		"hint": _line(hints.get(FOUND if found else stretch, []), fill, rng),
		"question": _line([seen.get("question", "")], fill, rng),
		"detail": _line(details.get(FOUND if found else ("clear" if clear else "vague"), []), fill, rng),
		"found": found, "hinted": false, "told": false, "marked": false}


## What a thing is, seen clearly: the words of the first of its tags that
## road_notes.json's seen.clear names, else otherwise.
static func clear_words(sim: Simulation, tags: Array, otherwise: String) -> String:
	var by_tag: Dictionary = (sim.data.road_notes.get("seen", {}) as Dictionary).get("clear", {})
	for tag: Variant in by_tag:
		if tags.has(str(tag)):
			return str(by_tag[tag])
	return otherwise


## One of the lines, with its blanks filled, capitalised.
static func _line(lines: Variant, fill: Dictionary, rng: RandomNumberGenerator) -> String:
	var choices: Array = lines if lines is Array else [lines]
	if choices.is_empty():
		return ""
	return RoadNotes.capitalised(str(choices[rng.randi_range(0, choices.size() - 1)]).format(fill))


## The name of the region's place nearest a cell, as the party knows the
## country it walked.
static func place_near(cell: Vector2i) -> String:
	var region := Region.map()
	var best := ""
	var least := INF
	var ids := region.places.keys()
	ids.sort()
	for place_id: String in ids:
		var place: Dictionary = region.places[place_id]
		var gap := Vector2(Vector2i(int(place["x"]), int(place["y"])) - cell).length()
		if gap < least:
			least = gap
			best = str(place.get("name", place_id))
	return best


## Each sighting the clerk has asked about and been told goes on the clerk's
## map once (ROD-3): reported by the party, where the one who saw it put it,
## seen the day it was. A seeded cause told of is noticed (Seeding.noticed),
## and its client comes in. Called as the debrief goes on.
static func heard(sim: Simulation, party: Party) -> void:
	for sight: Dictionary in party.report.get("road_sights", []):
		if not bool(sight["told"]) or bool(sight["marked"]):
			continue
		sight["marked"] = true
		MapNotes.hear_sight(sim, str(sight["thing"]), str(sight["words"]), bool(sight["clear"]), RoadNotes.DEBRIEF,
			People.name_of(sim, str(sight["who"])), "party:%d" % party.id, Vector2i(int(sight["x"]), int(sight["y"])),
			int(sight["day"]), bool(sight.get("moves", false)))
		Seeding.noticed(sim, str(sight["thing"]))
