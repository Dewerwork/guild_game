class_name RoadNotes
extends RefCounted
## What the desk knows of the roads (quest resolution Q7: RD-4, RD-5, DEB-5,
## RET-5's hook). The regional map is not built, so the desk's knowledge is a
## ledger on the Simulation, which the map later turns into markers (B22):
##
## - Simulation.road_notes: road id -> {"words", "heard_day", "source" (one of
##   SOURCES), "from" (who said it)}, the last thing the desk heard of each
##   road it has heard of. Written after a debrief, from what the party says
##   of the road (Q9 gives the party its own words; until then, a line from
##   the tier of the last stretch they walked); from a client asked about the
##   road at the desk; and from a tradesperson's talk on a visit.
## - Simulation.road_raises: road id -> [{"source", "by": ranks, "from_day"}],
##   what has raised a road's danger since the campaign began (RD-4).
##   Roads.for_quest adds them to the road's own raised_by. No threat pushes
##   one yet (raise is the hook); a test pushes one by hand.
##
## The clerk never sees a danger rank (RD-5): a note is words and a day, and
## a road can have grown worse since it was last heard of. Everything here
## needs Q2's layers: with them off no road is walked, so nothing is heard.
## The words are data/road_notes.json's.

const DEBRIEF := "debrief"
const CLIENT := "client"
const TRADER := "trader"
const SOURCES: Array[String] = [DEBRIEF, CLIENT, TRADER]
## What road_notes.json may hold.
const FIELDS: Array[String] = ["about", "draft", "debrief", "heard", "worse", "client", "trader"]
## What its debrief part holds.
const DEBRIEF_FIELDS: Array[String] = ["travel", "home", "followed", "carrying"]


# --- What the desk heard -------------------------------------------------------------


## Writes what the desk has just heard of a road: the last word replaces any
## before it, whoever said it. With the clerk's map growing it is a marker
## on the map too (MapNotes.hear_road), counted once for each origin: who
## saw it, or what started the rumour (SRC-2); `from` when none is given.
static func hear(sim: Simulation, road_id: String, words: String, source: String, from: String, origin: String = "",
		at: Vector2i = Vector2i(-1, -1)) -> void:
	if road_id.is_empty() or words.is_empty():
		return
	sim.road_notes[road_id] = {"words": words, "heard_day": sim.calendar.day, "source": source, "from": from}
	MapNotes.hear_road(sim, road_id, words, source, from, origin if not origin.is_empty() else from, at)


## After a debrief: what the party says of the road, from the last stretch of
## it they walked. Nothing for a job in town or with the layers off.
static func after_debrief(sim: Simulation, party: Party, quest: Quest) -> void:
	if not Resolver.layers_on(sim.tuning) or party.road_id.is_empty():
		return
	var words := debrief_words(party.layers, sim.data)
	hear(sim, party.road_id, words, DEBRIEF, "the party back from “%s”" % quest.title, "party:%d" % party.id,
		MapNotes.trouble_cell(party, sim.data))


## What a party says of its road from its layers: the road home's, if they
## walked it (what followed them, or else how it went), or else the road
## out's, which turned them back. "" if they walked neither.
static func debrief_words(layers: Array, data: GameData) -> String:
	var said: Dictionary = data.road_notes.get("debrief", {})
	var words := ""
	for layer: Dictionary in layers:
		var tier_id := str((layer.get("tier", {}) as Dictionary).get("id", ""))
		match str(layer.get("layer", "")):
			LayerFit.TRAVEL:
				words = str((said.get("travel", {}) as Dictionary).get(tier_id, ""))
			LayerFit.RETURN:
				var encounter: Dictionary = layer.get("encounter", {})
				if encounter.is_empty():
					words = str((said.get("home", {}) as Dictionary).get(tier_id, ""))
				elif str(encounter.get("from", "")) == ReturnTrouble.FROM_LOOT:
					words = str(said.get("carrying", ""))
				else:
					words = str((said.get("followed", {}) as Dictionary).get(str(encounter.get("tag", "")), ""))
	return words


## What a client says of the road to the work when asked (Interview): {"road_id",
## "words", "line"}, or {} for a job in town or with the layers off. Drawn
## from the client's own generator, so asking twice gets the same answer.
static func client_talk(sim: Simulation, quest: Quest) -> Dictionary:
	if not Resolver.layers_on(sim.tuning) or quest.distance_days <= 0:
		return {}
	var road := Roads.for_quest(quest, sim.data, state(sim))
	var rng := RandomNumberGenerator.new()
	rng.seed = ("%d|road_talk:%s" % [sim.rng_seed, quest.id]).hash()
	return _talk(road, str(sim.data.road_notes.get(CLIENT, "")), rng, sim.data)


## Writes what a client said of the road, once the Interview has them say it.
static func from_client(sim: Simulation, interview: Interview) -> void:
	var said := interview.heard_road
	if said.is_empty():
		return
	hear(sim, str(said["road_id"]), str(said["words"]), CLIENT, interview.quest.client_name, "client:%s" % interview.quest.id)
	interview.heard_road = {}


## A tradesperson's talk on a visit: of one road, drawn from their own
## generator for the day; the desk notes it. Returns what they say, for their
## greeting, or "" with the layers off.
static func from_trader(sim: Simulation, trader: Market.Trader) -> String:
	if not Resolver.layers_on(sim.tuning) or sim.data.roads.is_empty():
		return ""
	var rng := RandomNumberGenerator.new()
	rng.seed = ("%d|road_talk:%s:%d" % [sim.rng_seed, trader.id, sim.calendar.day]).hash()
	var road_def: Dictionary = sim.data.roads[rng.randi_range(0, sim.data.roads.size() - 1)]
	var road := road_now(str(road_def.get("id", "")), sim)
	var talk := _talk(road, str(sim.data.road_notes.get(TRADER, "")), rng, sim.data)
	if talk.is_empty():
		return ""
	hear(sim, str(talk["road_id"]), str(talk["words"]), TRADER, "%s, the %s" % [trader.name, trader.trade],
		"trader:%s" % trader.id)
	return str(talk["line"])


## What someone who came by a road has heard of it: "worse" if a threat has
## made it worse, or else one thing met on it, by weight. {"road_id",
## "words", "line"}, or {} for no road.
static func _talk(road: Dictionary, line: String, rng: RandomNumberGenerator, data: GameData) -> Dictionary:
	if road.is_empty():
		return {}
	var words := ""
	if int(road.get("raised", 0)) > 0:
		words = str(data.road_notes.get("worse", ""))
	else:
		var heard: Dictionary = data.road_notes.get("heard", {})
		var tag := _weighted_tag(road.get("encounters", []), rng)
		words = str(heard.get(tag, ""))
	if words.is_empty():
		return {}
	var filled := line.replace("{road}", str(road["name"])).replace("{words}", capitalised(words))
	return {"road_id": str(road["id"]), "words": words, "line": filled}


static func _weighted_tag(encounters: Array, rng: RandomNumberGenerator) -> String:
	var total := 0
	for entry: Dictionary in encounters:
		total += int(entry.get("weight", 0))
	if total <= 0:
		return ""
	var at := rng.randi_range(1, total)
	for entry: Dictionary in encounters:
		at -= int(entry.get("weight", 0))
		if at <= 0:
			return str(entry.get("tag", ""))
	return ""


# --- Threats raise danger (RD-4) -----------------------------------------------------


## The hook a threat calls as it advances: raises a road's danger by `by`
## ranks (less than 0 brings it down) from today, for `source`.
static func raise(sim: Simulation, road_id: String, source: String, by: int) -> void:
	var entries: Array = sim.road_raises.get(road_id, [])
	entries.append({"source": source, "by": by, "from_day": sim.calendar.day})
	sim.road_raises[road_id] = entries


## What Roads.for_quest reads of the campaign: {"day", "raised_by"}.
static func state(sim: Simulation) -> Dictionary:
	return {"day": sim.calendar.day, "raised_by": sim.road_raises}


## A road as it is today, by id, as Roads.for_quest gives it.
static func road_now(road_id: String, sim: Simulation) -> Dictionary:
	var def := sim.data.road_def(road_id)
	if def.is_empty():
		return {}
	return Roads.road(road_id, def, sim.data, state(sim))


# --- What the screen shows -----------------------------------------------------------


## The tracking book's Roads page: each road the desk has heard of, by name,
## with its last words and the day: {"id", "name", "words", "heard_day",
## "source", "from", "line"}. Never its danger. A road nobody has spoken of
## is not on it.
static func view(sim: Simulation) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for road_id: Variant in sim.road_notes:
		var note: Dictionary = sim.road_notes[road_id]
		out.append({
			"id": str(road_id),
			"name": road_name(str(road_id), sim.data),
			"words": str(note["words"]),
			"heard_day": int(note["heard_day"]),
			"source": str(note["source"]),
			"from": str(note.get("from", "")),
			"line": note_line(str(road_id), sim),
		})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a["name"]) < str(b["name"]))
	return out


## A road's last note in a line, for the dispatch form: "The Fenn road: wolves
## in daylight, heard day 12", or "" if the desk has heard nothing of it.
static func note_line(road_id: String, sim: Simulation) -> String:
	var note: Dictionary = sim.road_notes.get(road_id, {})
	if note.is_empty():
		return ""
	return "%s: %s, heard day %d" % [road_name(road_id, sim.data), note["words"], int(note["heard_day"])]


## The last note on the road a quest's party would take, or "".
static func quest_note(quest: Quest, sim: Simulation) -> String:
	if not Resolver.layers_on(sim.tuning):
		return ""
	return note_line(str(Roads.for_quest(quest, sim.data).get("id", "")), sim)


## A road's name as it heads a line: "The Fenn road".
static func road_name(road_id: String, data: GameData) -> String:
	return capitalised(str(data.road_def(road_id).get("name", road_id)))


static func capitalised(words: String) -> String:
	return words.substr(0, 1).to_upper() + words.substr(1)


# --- Validation ----------------------------------------------------------------------


## Every problem with road_notes.json, in plain words: words for every road
## tier and every tier of the road home, for every tag that can follow a
## party home or be met on a road, and lines that name the road and the words.
static func validate(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	var notes := data.road_notes
	for field: Variant in notes:
		if not FIELDS.has(str(field)):
			problems.append("road_notes.json has an unknown field, %s." % field)
	var said: Variant = notes.get("debrief", {})
	if not said is Dictionary:
		problems.append("road_notes.json's debrief must hold travel, home, followed and carrying.")
		return problems
	for field: Variant in said:
		if not DEBRIEF_FIELDS.has(str(field)):
			problems.append("road_notes.json's debrief has an unknown field, %s." % field)
	var tiers := {"travel": [], "home": []}
	for tier: Variant in data.tuning.get_list("tiers_travel"):
		(tiers["travel"] as Array).append(str((tier as Dictionary).get("id", "")))
	for tier: Variant in data.tuning.tiers():
		(tiers["home"] as Array).append(str((tier as Dictionary).get("id", "")))
	for part: String in tiers:
		problems.append_array(_words_for("debrief." + part, said.get(part, {}), tiers[part]))
	problems.append_array(_words_for("debrief.followed", said.get("followed", {}), data.tags))
	problems.append_array(_words_for("heard", notes.get("heard", {}), data.tags))
	if str(notes.get("worse", "")).strip_edges().is_empty():
		problems.append("road_notes.json's worse has no words.")
	if str(said.get("carrying", "")).strip_edges().is_empty():
		problems.append("road_notes.json's debrief.carrying has no words.")
	for field: String in [CLIENT, TRADER]:
		var line := str(notes.get(field, ""))
		if not line.contains("{road}") or not line.contains("{words}"):
			problems.append("road_notes.json's %s line must hold {road} and {words}." % field)
	return problems


static func _words_for(label: String, table: Variant, ids: Array) -> Array[String]:
	if not table is Dictionary:
		return ["road_notes.json's %s must map each id to words." % label]
	var problems: Array[String] = []
	for id: Variant in ids:
		if str((table as Dictionary).get(str(id), "")).strip_edges().is_empty():
			problems.append("road_notes.json's %s has no words for %s." % [label, id])
	for id: Variant in table:
		if not ids.has(str(id)):
			problems.append("road_notes.json's %s names %s, which it cannot be." % [label, id])
	return problems
