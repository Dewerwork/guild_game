class_name CaseNotes
extends RefCounted
## The clerk's case notes (plot P3 brief, section 9): the plot facts the
## clerk has learned, how sure the clerk is of each, who said it and when,
## and the page of the tracking book they are written on.
##
## What the clerk knows is a clerk table of PlotWorld's, known (PB57): fact
## key ("plot/fact", or "villain/fact") -> {"how", "from", "day",
## "confidence", "sources": [from ids], "stale": false}. In P3 a fact comes
## from what a party noticed (reported) and from appraising a piece a party
## brought back (confirmed); in P4 from a client's answers at the desk (heard,
## at the question's confidence); in P5 from ripples, at their clarity's
## confidence: overheard in the hall, read in the morning notices, and by
## the ways above; in P6 from a visit, seen at the desk or in a chase, and
## from a caught agent's questioning.
##
## In P11 the page became the field notes: it holds the facts that land in
## the notes, and those that land on the map are markers on the clerk's map
## (ClerkMap). What the clerk knows is the same either way (FCT-8).
##
## Static functions taking the simulation, as Plots' are. Nothing here runs
## without a plot: with no PlotWorld, learn() does nothing and the view is
## never asked for.

## How sure the clerk is of a fact, from least to most (FCT-3).
const LEVELS: Array[String] = ["hearsay", "likely", "reported", "confirmed"]
## How a fact came to the clerk.
const NOTICED := "noticed"
const APPRAISED := "appraised"
## From a plot client's answer at the desk (PlotInterview): from the client's
## id, or "quest:<id>" for someone seen only once.
const HEARD := "heard"
## From a ripple's gossip, heard at the counter end of the hall, and from a
## ripple's morning notice (plot P5 brief, 6.4; PB96): from the ripple.
const OVERHEARD := "overheard"
const READ := "read"
## From a visit (plot P6 brief, 6.2 and 6.3; PB108): seen at the desk, from
## "visit:<plot>:<beat>", or in a chase, from the one who gave chase.
const SAW := "saw"
## From a caught agent's questioning, from "held:<agent>" (VIS-8; PB112).
const QUESTIONED := "questioned"
## The source of an appraisal: the Magic Room's warden.
const APPRAISAL := "appraisal"
## The scope of the villain's facts and their agents'.
const VILLAIN := "villain"


## The clerk learns a fact (FCT-2, FCT-3): a new fact at the confidence
## given; the same fact from a source not yet counted goes up a level, from
## hearsay to likely, and from reported to confirmed once two different
## sources have reported it. A lower confidence never lowers it. Each
## learning writes plot_fact_learned. where: the place the source was back
## from, in words, for the page.
static func learn(sim: Simulation, key: String, how: String, from: String, confidence: String,
		where: String = "") -> void:
	var world: PlotWorld = sim.plot_world
	if world == null or fact(sim.data, key).is_empty():
		return
	var given := maxi(0, LEVELS.find(confidence))
	var entry: Dictionary = world.known.get(key, {})
	if entry.is_empty():
		entry = {"how": how, "from": from, "day": sim.calendar.day, "confidence": LEVELS[given], "sources": [from],
			"stale": false, "where": where}
		world.known[key] = entry
	else:
		var level := maxi(LEVELS.find(str(entry["confidence"])), given)
		var sources: Array = entry["sources"]
		if not sources.has(from):
			sources.append(from)
			var was := LEVELS.find(str(entry["confidence"]))
			if was == LEVELS.find("hearsay"):
				level = maxi(level, LEVELS.find("likely"))
			elif was >= LEVELS.find("reported") and given >= LEVELS.find("reported"):
				level = LEVELS.find("confirmed")
		entry["confidence"] = LEVELS[level]
	if not str(fact(sim.data, key).get("stale_after", "")).is_empty() and world.has_flag(str(fact(sim.data, key)["stale_after"])):
		entry["stale"] = true
	var parts := key.split("/")
	Plots._event(sim, "plot_fact_learned", {"plot": parts[0], "fact": parts[1], "how": how,
		"confidence": str(entry["confidence"])})


## Each morning (FCT-6): a known fact whose stale_after flag is set is
## stale, and the page strikes it through.
static func morning(sim: Simulation) -> void:
	var world: PlotWorld = sim.plot_world
	if world == null:
		return
	for key: Variant in world.known:
		var flag := str(fact(sim.data, str(key)).get("stale_after", ""))
		if not flag.is_empty() and world.has_flag(flag):
			(world.known[key] as Dictionary)["stale"] = true


## Whether the clerk knows a fact.
static func knows(sim: Simulation, key: String) -> bool:
	return sim.plot_world != null and (sim.plot_world as PlotWorld).known.has(key)


## An item laid in the Magic Room's circle and appraised: a piece a plot's
## band brought back teaches its fact, confirmed (DEB-5); a ripple's find, at
## its clarity's confidence (PB95).
static func appraised(sim: Simulation, item: Dictionary) -> void:
	var key := str(item.get("plot_fact", ""))
	if not key.is_empty():
		learn(sim, key, APPRAISED, APPRAISAL, str(item.get("plot_confidence", "confirmed")))


# ---------------------------------------------------------------------------
# Facts and their keys


## A fact's key in the case notes: "plot/fact" for a plot's own facts and
## its beats', "villain/fact" for the villain's and the agents'.
static func key_for(data: GameData, plot_id: String, fact_id: String) -> String:
	return PlotContent.fact_key(data, plot_id, fact_id)


## The fact a key names, or {}.
static func fact(data: GameData, key: String) -> Dictionary:
	var parts := key.split("/")
	if parts.size() != 2:
		return {}
	var lists: Array = []
	if parts[0] == VILLAIN:
		var the_villain := PlotContent.villain(data)
		lists.append(the_villain.get("facts", []))
		for agent: Dictionary in the_villain.get("agents", []):
			lists.append(agent.get("facts", []))
	else:
		var plot := PlotContent.plot(data, parts[0])
		lists.append(plot.get("facts", []))
		for beat: Dictionary in plot.get("beats", []):
			lists.append(beat.get("facts", []))
	for list: Variant in lists:
		for each: Dictionary in list:
			if str(each["id"]) == parts[1]:
				return each
	return {}


## The facts of the running plot that warn of its finale night, that the
## clerk knows (FIN-1, FIN-2): [fact], most days' warning first.
static func warnings_known(sim: Simulation, plot: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var world: PlotWorld = sim.plot_world
	if world == null:
		return out
	for key: Variant in world.known:
		var parts := str(key).split("/")
		if parts[0] != str(plot["id"]) and parts[0] != VILLAIN:
			continue
		var each := fact(sim.data, str(key))
		if int(each.get("warns_days", 0)) > 0:
			out.append(each)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["warns_days"]) > int(b["warns_days"]))
	return out


# ---------------------------------------------------------------------------
# The page (9.3; FCT-5, SCR-3)


## Whether a fact is written in the field notes (FCT-4): it lands in the
## notes, or both.
static func in_notes(each: Dictionary) -> bool:
	return str(each.get("lands", PlotContent.LANDS_NOTES)) != PlotContent.LANDS_MAP


## Whether a fact is a marker on the clerk's map (FCT-4, MAP-10): it lands
## on the map, or both.
static func on_map(each: Dictionary) -> bool:
	return [PlotContent.LANDS_MAP, PlotContent.LANDS_BOTH].has(str(each.get("lands", PlotContent.LANDS_NOTES)))


## The Field notes page (the Case notes page until P11), as
## view()["case_notes"]: [{"place", "lines": [{"text", "sure", "from", "ago",
## "day", "stale"}]}], grouped by place, newest first within a place, and
## places by their newest. [] until a fact that lands in the notes is known.
static func view(sim: Simulation) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var world: PlotWorld = sim.plot_world
	if world == null:
		return out
	var places := {}
	for key: Variant in world.known:
		var entry: Dictionary = world.known[key]
		var each := fact(sim.data, str(key))
		if each.is_empty() or not in_notes(each):
			continue
		var place := place_words(sim.data, each)
		if not places.has(place):
			places[place] = []
		(places[place] as Array).append({"text": str(each["text"]), "sure": sure_words(str(entry["confidence"])),
			"from": from_words(sim, entry), "ago": ago_words(sim.calendar.day - int(entry["day"])),
			"day": int(entry["day"]), "stale": bool(entry["stale"])})
	for place: Variant in places:
		var lines: Array = places[place]
		lines.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return int(a["day"]) > int(b["day"]) or (int(a["day"]) == int(b["day"]) and str(a["text"]) < str(b["text"])))
		out.append({"place": str(place), "lines": lines, "newest": int(lines[0]["day"])})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["newest"]) > int(b["newest"]) or (int(a["newest"]) == int(b["newest"]) and str(a["place"]) < str(b["place"])))
	for group: Dictionary in out:
		group.erase("newest")
	return out


## Where a fact is, for the page's heading: the region map's name for its
## region_place, else its town place's name, else "Not placed".
static func place_words(data: GameData, each: Dictionary) -> String:
	var region := str(each.get("region_place", ""))
	if not region.is_empty():
		var named := str(PlotContent.region_places().get(region, ""))
		if not named.is_empty():
			return named
	var place := str(each.get("place", ""))
	if not place.is_empty():
		var named := str(data.place_def(place).get("name", ""))
		if not named.is_empty():
			return named
	return "Not placed"


## How sure, in words.
static func sure_words(confidence: String) -> String:
	match confidence:
		"hearsay":
			return "Hearsay"
		"likely":
			return "Likely"
		"reported":
			return "Reported"
		"confirmed":
			return "Confirmed"
	return ""


## Who it is from and how: "Tamsin Reed, back from Upper Hennet",
## "Appraised in the Magic Room", "Anne Fairlie, at the desk", "Overheard in
## the hall", "In the morning notices", "Seen at the desk", "Seen by Tamsin
## Reed, giving chase" or "Questioned at the desk".
static func from_words(sim: Simulation, entry: Dictionary) -> String:
	match str(entry["how"]):
		APPRAISED:
			return "Appraised in the Magic Room"
		NOTICED:
			var who := sim.find_adventurer(str(entry["from"]))
			var name := who.name if who != null else "A party"
			var where := str(entry.get("where", ""))
			return "%s, back from %s" % [name, where] if not where.is_empty() else name
		HEARD:
			return "%s, at the desk" % _client_name(sim, str(entry["from"]))
		OVERHEARD:
			return "Overheard in the hall"
		READ:
			return "In the morning notices"
		SAW:
			var chaser := sim.find_adventurer(str(entry["from"]))
			return "Seen by %s, giving chase" % chaser.name if chaser != null else "Seen at the desk"
		QUESTIONED:
			return "Questioned at the desk"
	return ""


## The name of the client a fact was heard from: someone seen only once
## ("quest:<id>") by their quest, anyone else from the town or the staff.
static func _client_name(sim: Simulation, from: String) -> String:
	if from.begins_with("quest:"):
		var quest: Quest = sim.quests.get(from.trim_prefix("quest:"))
		return quest.client_name if quest != null else "A client"
	var person: Variant = sim.town.get(from, sim.staff.get(from))
	return (person as Person).name if person is Person else "A client"


## How long ago, in words: "today", "yesterday", "three days ago".
static func ago_words(days: int) -> String:
	if days <= 0:
		return "today"
	if days == 1:
		return "yesterday"
	if days < Debrief.COUNT_WORDS.size():
		return "%s days ago" % Debrief.COUNT_WORDS[days]
	if days < 14:
		return "%d days ago" % days
	return "%d weeks ago" % (days / 7)
