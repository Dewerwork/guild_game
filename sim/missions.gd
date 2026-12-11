class_name Missions
extends RefCounted
## Stage M9 of the regional map (brief section 10): custom missions, built
## on the request of the guild's own (Causes). With mission.enabled and the
## clerk's map growing, a request can be aimed at a marker on the clerk's
## map (CUS-1): the form offers each marker the map shows, not struck and
## not a client's job, by its words and the place the map shows nearest it.
## "Go and look" scouts it, to look and report and keep clear (CUS-2); "Deal
## with it" investigates and resolves, to find out what is there and deal
## with whatever they can.
##
## What is there is what the true map holds within mission.search_cells of
## that place on the day they should get there, as it stands when the
## request is written, since a request nobody is sent on is torn up the next
## morning: a seeded cause still out there unknown (Seeding), its rank and
## tags kept on the request, hidden from the clerk, so sending the right
## party is a judgement call (CUS-4) and the quest is built the same again on
## load. A plot's cause left open at the place is dealt with as Causes deals
## with one.
##
## When the party is back: something there confirms the marker (CUS-5) and
## counts as noticed (its client comes in); dealt with, its cause ends, the
## marker is struck, and a peopled place (mission.thanks_kinds) sends word of
## thanks after mission.thanks_days, with money for the desk budget at
## mission.pays_percent (CUS-6); nothing there, or gone before they came,
## strikes the marker.
##
## A patrol (CUS-2) walks a road the desk has heard of, as far as the place
## along it farthest from the guild: whatever the true map holds within
## mission.patrol_cells of the road is what it meets, hidden from the clerk
## as for a marker. Back from it at a success, it has put an end to those
## and held off whatever has raised the road's danger for
## mission.patrol_days; beaten, those count as noticed. With missions on,
## every request of the guild's own
## counts toward the quota whatever comes of it (CUS-7), its loot is bought
## at its appraised value without haggling (CUS-3), and anyone sent into
## danger mission.beyond_ranks or more above their file goes in the inquiry
## record (CUS-8).
##
## What a request's entry (PlotWorld.custom) holds besides Causes' fields:
## "marker" (the marker's id), "trouble" ({} for nothing there, or {"id",
## "rank", "tags", "words"}), "thanks_day" (-1 for none) and "thanks" (""
## until word came: "paid" or "thanked"); a patrol's, "road" (the road's
## id) and "troubles" (each as "trouble") in place of "marker" and
## "trouble". Static functions taking the simulation.

## Where a form row's place begins when it is a marker.
const PREFIX := "marker:"
## Where a form row's place begins when it is a road to patrol.
const ROAD := "road:"
## The kind of request that patrols a road (CUS-2), and its words on the form.
const PATROL := "patrol"
const PATROL_WORDS := "Patrol it"
## The source of a patrol's hold on a road's danger, before the request's id.
const CALM := "patrol:"
## How word of thanks came.
const PAID := "paid"
const THANKED := "thanked"
## The inquiry record's kind for a mission into danger beyond the party.
const BEYOND := "mission_beyond"


## True with missions on (mission.enabled): needs the clerk's map.
static func on(tuning: Tuning) -> bool:
	return MapNotes.on(tuning) and tuning.has("mission.enabled") and bool(tuning.value("mission.enabled"))


## Whether a request's entry is a mission: to a marker, or a patrol.
static func is_mission(entry: Dictionary) -> bool:
	return entry.has("marker") or entry.has("road")


## Whether a request's entry is a patrol.
static func is_patrol(entry: Dictionary) -> bool:
	return entry.has("road")


## Whether a kind of request is a patrol the desk can write.
static func patrols(tuning: Tuning, kind: String) -> bool:
	return on(tuning) and kind == PATROL


## The form's rows for the markers (CUS-1): [{"place": "marker:<id>",
## "name": "<words>, near <place>"}], by marker; then the roads the desk has
## heard of that a patrol can walk, [{"place": "road:<id>", "name"}], by
## name (CUS-2); [] with missions off.
static func rows(sim: Simulation) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not on(sim.tuning):
		return out
	var region := Region.map()
	for marker: Dictionary in sim.map_notes.get(MapNotes.MARKERS, []):
		if bool(marker["struck"]) or str(marker["about"]).begins_with(MapNotes.JOB):
			continue
		var place := MapNotes.nearest_place_id(sim, Vector2i(int(marker["x"]), int(marker["y"])))
		if place.is_empty():
			continue
		out.append({"place": PREFIX + str(marker["id"]),
			"name": "%s, near %s" % [marker["words"], region.places[place].get("name", place)]})
	var roads: Array[Dictionary] = []
	for road_id: Variant in sim.road_notes:
		if not along(sim, str(road_id)).is_empty():
			roads.append({"place": ROAD + str(road_id), "name": RoadNotes.road_name(str(road_id), sim.data)})
	roads.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a["name"]) < str(b["name"]))
	out.append_array(roads)
	return out


## The form's kinds past go and look and deal with it: patrol it, when the
## rows offer a road.
static func kinds(rows: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if rows.any(func(row: Dictionary) -> bool: return str(row["place"]).begins_with(ROAD)):
		out.append({"kind": PATROL, "name": PATROL_WORDS})
	return out


## The place a patrol walks a road to: of the places within
## mission.patrol_cells of it, the farthest from the guild, short of a way
## out of the region; "" for a road not on the map.
static func along(sim: Simulation, road_id: String) -> String:
	var region := Region.map()
	var way: Dictionary = region.ways.get(road_id, {})
	if way.is_empty():
		return ""
	var reach := sim.tuning.get_int("mission.patrol_cells")
	var best := ""
	var far := -1
	var ids: Array = region.places.keys()
	ids.sort()
	for place_id: Variant in ids:
		var spot: Dictionary = region.places[place_id]
		if str(spot.get("kind", "")) == Region.EXIT:
			continue
		var at := Vector2i(int(spot["x"]), int(spot["y"]))
		var out := maxi(absi(at.x - region.guild.x), absi(at.y - region.guild.y))
		if out > far and _gap(at, way["cells"]) <= reach:
			far = out
			best = str(place_id)
	return best


## How far a cell is from the nearest of some cells, in cells.
static func _gap(at: Vector2i, cells: Array) -> int:
	var best := -1
	for cell: Vector2i in cells:
		var gap := maxi(absi(cell.x - at.x), absi(cell.y - at.y))
		if best < 0 or gap < best:
			best = gap
	return best if best >= 0 else 1 << 30


## Writes a mission to a marker onto the desk, as Causes.write: done with
## {"quest_id"}, or refused. The form has been checked.
static func write(sim: Simulation, target: String, kind: String) -> Dictionary:
	var held := MapNotes.marker(sim, int(target.trim_prefix(PREFIX)))
	if held.is_empty():
		return sim._refuse("Name a marker on the map.")
	if kind == PATROL:
		return sim._refuse("Ring a road to patrol it, or a place to go and look or deal with it.")
	var place := MapNotes.nearest_place_id(sim, Vector2i(int(held["x"]), int(held["y"])))
	var world: PlotWorld = sim.plot_world
	var quest_id := "%s%d" % [Causes.PREFIX, world.custom.size() + 1]
	var cause_key := Causes.open_at(sim, place)
	var entry := {"place": place, "kind": kind, "day": sim.calendar.day, "cause": cause_key, "known": [], "band": "",
		"marker": int(held["id"]), "trouble": trouble_at(sim, place) if cause_key.is_empty() else {}, "thanks_day": -1,
		"thanks": ""}
	return _post(sim, quest_id, entry)


## Writes a patrol onto the desk (CUS-2), as write: a road ringed, and
## patrol it.
static func write_patrol(sim: Simulation, target: String, kind: String) -> Dictionary:
	if kind != PATROL or not target.begins_with(ROAD):
		return sim._refuse("Ring a road to patrol it, or a place to go and look or deal with it.")
	var road_id := target.trim_prefix(ROAD)
	var place := along(sim, road_id)
	if place.is_empty():
		return sim._refuse("Name a road the desk has heard of.")
	var world: PlotWorld = sim.plot_world
	var quest_id := "%s%d" % [Causes.PREFIX, world.custom.size() + 1]
	var entry := {"place": place, "kind": PATROL, "day": sim.calendar.day, "cause": "", "known": [], "band": "",
		"road": road_id, "troubles": troubles_along(sim, road_id, place), "thanks_day": -1, "thanks": ""}
	return _post(sim, quest_id, entry)


static func _post(sim: Simulation, quest_id: String, entry: Dictionary) -> Dictionary:
	var world: PlotWorld = sim.plot_world
	world.custom[quest_id] = entry
	var quest := Causes.quest_for(sim.data, quest_id, entry)
	quest.status = Quest.Status.POSTED
	sim.quests[quest_id] = quest
	sim.desk_slips.append(quest_id)
	sim._log("Wrote a request of the guild's own: \"%s\"." % quest.title)
	return sim._done({"quest_id": quest_id})


## What the true map holds at a place on the day a party sent today should
## get there: the nearest seeded cause within mission.search_cells, as
## {"id", "rank", "tags", "words"}, or {}.
static func trouble_at(sim: Simulation, place: String) -> Dictionary:
	var region := Region.map()
	if not region.has_place(place):
		return {}
	var at := Vector2i(int(region.places[place]["x"]), int(region.places[place]["y"]))
	var day := sim.calendar.day + Routes.distance_days(sim.data, place, "", 1)
	var best := sim.tuning.get_int("mission.search_cells") + 1
	var found := {}
	for thing: Dictionary in RoadSights.things(sim):
		if str(thing["id"]).begins_with(RoadSights.CAUSE) or not RoadSights.there_on(thing, day):
			continue
		var cell := RoadSights.cell_on(thing, day)
		var gap := maxi(absi(cell.x - at.x), absi(cell.y - at.y))
		if gap < best:
			best = gap
			found = thing
	return {} if found.is_empty() else _trouble(sim, found)


## What a patrol of a road meets (CUS-2): every seeded cause within
## mission.patrol_cells of it on the day a party sent today should reach its
## place, each as trouble_at gives it.
static func troubles_along(sim: Simulation, road_id: String, place: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var way: Dictionary = Region.map().ways.get(road_id, {})
	if way.is_empty():
		return out
	var day := sim.calendar.day + Routes.distance_days(sim.data, place, "", 1)
	var reach := sim.tuning.get_int("mission.patrol_cells")
	for thing: Dictionary in RoadSights.things(sim):
		if str(thing["id"]).begins_with(RoadSights.CAUSE) or not RoadSights.there_on(thing, day):
			continue
		if _gap(RoadSights.cell_on(thing, day), way["cells"]) <= reach:
			out.append(_trouble(sim, thing))
	return out


static func _trouble(sim: Simulation, thing: Dictionary) -> Dictionary:
	var tags: Array = (thing["tags"] as Array).duplicate()
	var vague := str((sim.data.road_notes.get("seen", {}) as Dictionary).get("vague", ""))
	return {"id": str(thing["id"]), "rank": int(thing["rank"]), "tags": tags,
		"words": RoadSights.clear_words(sim, tags, vague)}


## A mission's quest, from its entry, as Causes.quest_for builds it: sent to
## deal with it, what is there sets its true rank and its hidden tags; sent
## to look, they keep clear of it (CUS-2), and only the road is dangerous; a
## patrol takes the worst of what is along its road, and all their tags.
static func shape(data: GameData, quest: Quest, entry: Dictionary) -> void:
	if is_patrol(entry):
		var road_id := str(entry["road"])
		var road := str(data.road_def(road_id).get("name", road_id))
		quest.title = "%s: %s" % [PATROL_WORDS, RoadNotes.capitalised(road)]
		quest.client_text = "A request of the guild's own, to walk %s as far as %s and deal with whatever troubles it." % [
			road, Causes.place_name(data, str(entry["place"]))]
		quest.road = road_id
		for trouble: Dictionary in entry["troubles"]:
			quest.true_rank = maxi(quest.true_rank, int(trouble["rank"]))
			for tag: Variant in trouble["tags"]:
				if not quest.hidden_hazards.has(str(tag)):
					quest.hidden_hazards.append(str(tag))
		return
	var trouble: Dictionary = entry.get("trouble", {})
	if trouble.is_empty() or str(entry.get("kind", "")) != Causes.DEAL:
		return
	quest.true_rank = int(trouble["rank"])
	for tag: Variant in trouble["tags"]:
		if not quest.hidden_hazards.has(str(tag)):
			quest.hidden_hazards.append(str(tag))


## Whether what a mission went after was still there when the party got
## there: its cause not ended before the day they reached the place.
static func present(sim: Simulation, party: Party, entry: Dictionary) -> bool:
	var trouble: Dictionary = entry.get("trouble", {})
	return not trouble.is_empty() and _still_there(sim, str(trouble["id"]), _arrived(party))


## What a patrol met that was still there when it got there.
static func met(sim: Simulation, party: Party, entry: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for trouble: Dictionary in entry.get("troubles", []):
		if _still_there(sim, str(trouble["id"]), _arrived(party)):
			out.append(trouble)
	return out


static func _arrived(party: Party) -> int:
	return party.depart_day + ceili(float(party.trip.get("out_days", 0.0)))


static func _still_there(sim: Simulation, thing_id: String, day: int) -> bool:
	for record: Dictionary in Seeding.causes(sim):
		if str(record["id"]) == thing_id:
			return int(record["closed_day"]) < 0 or int(record["closed_day"]) > day
	return false


## What a party's trip on a mission with no plot cause comes to, once it got
## there: "nothing" (nothing there), "gone" (ended before they came),
## "looked" (go and look), or "done" or "failed" (deal with it, by the main
## tier; a patrol, always so).
static func result(sim: Simulation, party: Party, entry: Dictionary) -> String:
	if is_patrol(entry):
		return "done" if Causes.SUCCESSES.has(str(party.tier.get("id", ""))) else "failed"
	if (entry.get("trouble", {}) as Dictionary).is_empty():
		return "nothing"
	if not present(sim, party, entry):
		return "gone"
	if str(entry["kind"]) == Causes.LOOK:
		return "looked"
	return "done" if Causes.SUCCESSES.has(str(party.tier.get("id", ""))) else "failed"


## Once the lead is known, for a mission with no plot cause: the first time,
## the marker confirmed or struck (CUS-5) and what is there noticed or ended,
## with word of thanks to come (CUS-6), if anyone came home to tell it; and
## the lead's words: {"plot_opening", "plot_loot", "plot_held"}.
static func settle(sim: Simulation, party: Party, outcome: Dictionary, entry: Dictionary, got: String,
		first: bool) -> Dictionary:
	var out := {"plot_opening": "", "plot_loot": [], "plot_held": []}
	if got == "turned_back":
		return out
	var home := party.member_ids.any(func(id: String) -> bool: return str(party.fates.get(id, "")) != Outcome.FATE_DEAD)
	if is_patrol(entry):
		return _settle_patrol(sim, party, outcome, entry, got, first and home)
	var trouble: Dictionary = entry.get("trouble", {})
	if first and home:
		var found := got == "looked" or got == "done" or got == "failed"
		MapNotes.mission_back(sim, int(entry["marker"]), found, got == "done", People.name_of(sim, party.lead_id),
			"party:%d" % party.id)
		if got == "done":
			Seeding.resolve(sim, str(trouble["id"]))
			if _peopled(sim, str(entry["place"])):
				entry["thanks_day"] = sim.calendar.day + sim.tuning.get_int("mission.thanks_days")
		elif found:
			Seeding.noticed(sim, str(trouble["id"]))
	var lines: Dictionary = sim.data.road_notes.get("mission", {})
	var place := Causes.place_name(sim.data, str(entry["place"]))
	var words := str(trouble.get("words", ""))
	var fill := {"place": place, "words": words, "Words": RoadNotes.capitalised(words)}
	var rng := RandomNumberGenerator.new()
	rng.seed = ("%d|mission:%d" % [sim.rng_seed, party.id]).hash()
	out["plot_opening"] = _opening(outcome, [RoadSights._line(lines.get("nothing" if got == "gone" else got, []), fill, rng)])
	return out


## A patrol back (CUS-2), as settle: the first time, with anyone home, what
## it met put an end to and the road's danger held off at a success, or
## noticed when beaten, the markers of them confirmed, and struck when dealt
## with; and the lead's words.
static func _settle_patrol(sim: Simulation, party: Party, outcome: Dictionary, entry: Dictionary, got: String,
		telling: bool) -> Dictionary:
	var road_id := str(entry["road"])
	var there := met(sim, party, entry)
	if telling:
		for trouble: Dictionary in there:
			var held := MapNotes.marker_about(sim, MapNotes.SIGHT + str(trouble["id"]))
			if not held.is_empty():
				MapNotes.mission_back(sim, int(held["id"]), true, got == "done", People.name_of(sim, party.lead_id),
					"party:%d" % party.id)
			if got == "done":
				Seeding.resolve(sim, str(trouble["id"]))
			else:
				Seeding.noticed(sim, str(trouble["id"]))
		if got == "done":
			calm(sim, road_id, party.quest_id)
	var worst := {}
	for trouble: Dictionary in there:
		if worst.is_empty() or int(trouble["rank"]) > int(worst["rank"]):
			worst = trouble
	var words := str(worst.get("words", ""))
	var fill := {"road": str(sim.data.road_def(road_id).get("name", road_id)),
		"place": Causes.place_name(sim.data, str(entry["place"])), "words": words, "Words": RoadNotes.capitalised(words)}
	var rng := RandomNumberGenerator.new()
	rng.seed = ("%d|mission:%d" % [sim.rng_seed, party.id]).hash()
	var lines: Dictionary = (sim.data.road_notes.get("mission", {}) as Dictionary).get("patrol", {})
	var said := "quiet" if there.is_empty() else got
	return {"plot_opening": _opening(outcome, [RoadSights._line(lines.get(said, []), fill, rng)]), "plot_loot": [],
		"plot_held": []}


## The lead's opening: a death said first, then the words.
static func _opening(outcome: Dictionary, words: Array) -> String:
	var parts: Array[String] = []
	var deaths: Array = outcome.get("deaths", [])
	if not deaths.is_empty():
		parts.append("We lost %s." % Debrief._join_names(deaths))
	for part: Variant in words:
		parts.append(str(part))
	return " ".join(PackedStringArray(parts.filter(func(part: String) -> bool: return not part.strip_edges().is_empty())))


## A road patrolled (CUS-2): whatever has raised its danger is held off for
## mission.patrol_days, by an entry against it from today and one putting it
## back after (RoadNotes.raise). Nothing for a road nothing has raised.
static func calm(sim: Simulation, road_id: String, quest_id: String) -> void:
	var def := sim.data.road_def(road_id)
	if def.is_empty():
		return
	var by := int(Roads.raised_by(road_id, def, {"day": sim.calendar.day, "raised_by": sim.road_raises})["by"])
	if by <= 0:
		return
	RoadNotes.raise(sim, road_id, CALM + quest_id, -by)
	(sim.road_raises[road_id] as Array).append({"source": CALM + quest_id, "by": by,
		"from_day": sim.calendar.day + sim.tuning.get_int("mission.patrol_days")})


static func _peopled(sim: Simulation, place: String) -> bool:
	var region := Region.map()
	return region.has_place(place) and sim.tuning.get_list("mission.thanks_kinds").has(str(region.places[place].get("kind", "")))


## A party is sent on a request of the guild's own: anyone sent into danger
## mission.beyond_ranks or more above their file goes in the inquiry record
## (CUS-8), the clerk not knowing it.
static func note_dispatch(sim: Simulation, quest: Quest, party: Party) -> void:
	if not on(sim.tuning) or not Causes.is_request(quest.def_id):
		return
	var far: Array[String] = []
	for member_id: String in party.member_ids:
		var member := sim.find_adventurer(member_id)
		if member != null and quest.true_rank - member.rank_on_file >= sim.tuning.get_int("mission.beyond_ranks"):
			far.append(member_id)
	if far.is_empty():
		return
	var names: Array[String] = []
	for member_id: String in far:
		names.append(People.name_of(sim, member_id))
	sim.inquiry_record.append({"day": sim.calendar.day, "kind": BEYOND, "who": far,
		"detail": "Sent on the guild's own \"%s\", into danger beyond %s." % [quest.title, Debrief._join_names(names)],
		"refs": {"party": party.id, "quest": quest.id}})


## Whether a request counts toward the quota whatever comes of it (CUS-7).
static func counts_anyway(sim: Simulation, quest: Quest) -> bool:
	return on(sim.tuning) and Causes.is_request(quest.def_id)


## Whether a party's loot is bought at its appraised value, without haggling
## (CUS-3): back from a request of the guild's own, with missions on.
static func appraised_only(party: Party, tuning: Tuning) -> bool:
	return on(tuning) and Causes.is_request(party.quest_id)


## What these pieces are worth as they truly are: each its value at its true
## wear, at least 1.
static func appraised(party: Party, picks: Array, data: GameData) -> int:
	var total := 0
	for index: Variant in picks:
		var i := int(index)
		var wear := party.loot_wear[i] if i < party.loot_wear.size() else "sound"
		total += maxi(1, SimMath.round_half_up(Market.value_of(data.item_def(party.loot[i]), data.tuning)
			* Market.wear_value(wear, data.tuning) / 100.0))
	return total


## Each morning: word of thanks from a place a mission dealt with (CUS-6),
## on a draw of its own: money for the desk budget at mission.pays_percent,
## mission.pays_by_rank for what was dealt with, else thanks alone.
static func morning(sim: Simulation) -> void:
	var world: PlotWorld = sim.plot_world
	if world == null or not on(sim.tuning):
		return
	var lines: Dictionary = (sim.data.road_notes.get("mission", {}) as Dictionary).get("thanks", {})
	var ids: Array = world.custom.keys()
	ids.sort()
	for quest_id: Variant in ids:
		var entry: Dictionary = world.custom[quest_id]
		if int(entry.get("thanks_day", -1)) != sim.calendar.day or not str(entry.get("thanks", "")).is_empty():
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = ("%d|thanks:%s" % [sim.rng_seed, quest_id]).hash()
		var amount := 0
		if rng.randi_range(1, 100) <= sim.tuning.get_int("mission.pays_percent"):
			var rank := sim.data.rank_letter(clampi(int((entry["trouble"] as Dictionary).get("rank", 1)), 1, sim.data.ranks.size()))
			amount = int((sim.tuning.value("mission.pays_by_rank") as Dictionary).get(rank, 0))
		entry["thanks"] = PAID if amount > 0 else THANKED
		if amount > 0:
			sim.money.earn(amount)
			sim._current_week().earnings += amount
		var place := Causes.place_name(sim.data, str(entry["place"]))
		sim._log(RoadSights._line(lines.get(entry["thanks"], []), {"place": place, "amount": amount}, rng))
