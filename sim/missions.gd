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
## strikes the marker. With missions on, every request of the guild's own
## counts toward the quota whatever comes of it (CUS-7), its loot is bought
## at its appraised value without haggling (CUS-3), and anyone sent into
## danger mission.beyond_ranks or more above their file goes in the inquiry
## record (CUS-8).
##
## What a request's entry (PlotWorld.custom) holds besides Causes' fields:
## "marker" (the marker's id), "trouble" ({} for nothing there, or {"id",
## "rank", "tags", "words"}), "thanks_day" (-1 for none) and "thanks" (""
## until word came: "paid" or "thanked"). Static functions taking the
## simulation.

## Where a form row's place begins when it is a marker.
const PREFIX := "marker:"
## How word of thanks came.
const PAID := "paid"
const THANKED := "thanked"
## The inquiry record's kind for a mission into danger beyond the party.
const BEYOND := "mission_beyond"


## True with missions on (mission.enabled): needs the clerk's map.
static func on(tuning: Tuning) -> bool:
	return MapNotes.on(tuning) and tuning.has("mission.enabled") and bool(tuning.value("mission.enabled"))


## Whether a request's entry is a mission to a marker.
static func is_mission(entry: Dictionary) -> bool:
	return entry.has("marker")


## The form's rows for the markers (CUS-1): [{"place": "marker:<id>",
## "name": "<words>, near <place>"}], by marker; [] with missions off.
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
	return out


## Writes a mission to a marker onto the desk, as Causes.write: done with
## {"quest_id"}, or refused. The form has been checked.
static func write(sim: Simulation, target: String, kind: String) -> Dictionary:
	var held := MapNotes.marker(sim, int(target.trim_prefix(PREFIX)))
	if held.is_empty():
		return sim._refuse("Name a marker on the map.")
	var place := MapNotes.nearest_place_id(sim, Vector2i(int(held["x"]), int(held["y"])))
	var world: PlotWorld = sim.plot_world
	var quest_id := "%s%d" % [Causes.PREFIX, world.custom.size() + 1]
	var cause_key := Causes.open_at(sim, place)
	var entry := {"place": place, "kind": kind, "day": sim.calendar.day, "cause": cause_key, "known": [], "band": "",
		"marker": int(held["id"]), "trouble": trouble_at(sim, place) if cause_key.is_empty() else {}, "thanks_day": -1,
		"thanks": ""}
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
	if found.is_empty():
		return {}
	var tags: Array = (found["tags"] as Array).duplicate()
	var vague := str((sim.data.road_notes.get("seen", {}) as Dictionary).get("vague", ""))
	return {"id": str(found["id"]), "rank": int(found["rank"]), "tags": tags,
		"words": RoadSights.clear_words(sim, tags, vague)}


## A mission's quest, from its entry, as Causes.quest_for builds it: sent to
## deal with it, what is there sets its true rank and its hidden tags; sent
## to look, they keep clear of it (CUS-2), and only the road is dangerous.
static func shape(quest: Quest, entry: Dictionary) -> void:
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
	if trouble.is_empty():
		return false
	var arrived := party.depart_day + ceili(float(party.trip.get("out_days", 0.0)))
	for record: Dictionary in Seeding.causes(sim):
		if str(record["id"]) == str(trouble["id"]):
			return int(record["closed_day"]) < 0 or int(record["closed_day"]) > arrived
	return false


## What a party's trip on a mission with no plot cause comes to, once it got
## there: "nothing" (nothing there), "gone" (ended before they came),
## "looked" (go and look), or "done" or "failed" (deal with it, by the main
## tier).
static func result(sim: Simulation, party: Party, entry: Dictionary) -> String:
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
	var parts: Array[String] = []
	var deaths: Array = outcome.get("deaths", [])
	if not deaths.is_empty():
		parts.append("We lost %s." % Debrief._join_names(deaths))
	parts.append(RoadSights._line(lines.get("nothing" if got == "gone" else got, []), fill, rng))
	out["plot_opening"] = " ".join(PackedStringArray(parts.filter(func(part: String) -> bool:
		return not part.strip_edges().is_empty())))
	return out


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
