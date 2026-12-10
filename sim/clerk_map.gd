class_name ClerkMap
extends RefCounted
## The clerk's map (plot P11 brief; MAP-1, MAP-2, MAP-10, MRK-1, MRK-5,
## MRK-6, MRK-9): the plot facts the clerk knows that land on the map, as
## markers at their places. Worked out from what the clerk knows each time
## it is asked, so it keeps itself up to date, and draws no conclusions.
##
## A marker sits at its fact's region_place, on that place's cell of the
## region map, or at a town place, on the guild's cell. Each carries how
## sure the clerk is (the four levels), who it came from and how long ago,
## whether it has gone stale (struck through, still readable), and how far
## from its place it may really be: a rough area for hearsay, the cell
## itself once confirmed.
##
## Until the regional map's stages draw it (M4, M5), the tracking book
## writes the map's markers out place by place. Static functions taking the
## simulation; nothing here runs without a plot.

## How far from its place a marker may be, in cells, by how sure the clerk
## is (MRK-9).
const SPREAD := {"hearsay": 3, "likely": 2, "reported": 1, "confirmed": 0}


## The map, as view()["clerk_map"]: {"guild": {"x", "y"}, "places": [{"id",
## "name", "x", "y", "survey", "markers": [{"text", "sure", "confidence",
## "from", "ago", "day", "stale", "spread"}]}]}, only places with a marker,
## newest first within a place, and places by their newest.
static func view(sim: Simulation) -> Dictionary:
	var region := PlotContent.region_map()
	var out := {"guild": (region["guild"] as Dictionary).duplicate(), "places": []}
	var world: PlotWorld = sim.plot_world
	if world == null:
		return out
	var spots := {}
	for key: Variant in world.known:
		var entry: Dictionary = world.known[key]
		var each := CaseNotes.fact(sim.data, str(key))
		if each.is_empty() or not CaseNotes.on_map(each):
			continue
		var spot := spot_of(sim.data, each)
		if spot.is_empty():
			continue
		var at := "%s:%d:%d" % [spot["id"], spot["x"], spot["y"]]
		if not spots.has(at):
			spot["markers"] = []
			spots[at] = spot
		var confidence := str(entry["confidence"])
		(spots[at]["markers"] as Array).append({"text": str(each["text"]), "sure": CaseNotes.sure_words(confidence),
			"confidence": confidence, "from": CaseNotes.from_words(sim, entry),
			"ago": CaseNotes.ago_words(sim.calendar.day - int(entry["day"])), "day": int(entry["day"]),
			"stale": bool(entry["stale"]), "spread": int(SPREAD.get(confidence, 0))})
	var places: Array = spots.values()
	for spot: Dictionary in places:
		(spot["markers"] as Array).sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _newer(a, b))
	places.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _newer_place(a, b))
	out["places"] = places
	return out


## Where a fact's marker goes: {"id", "name", "x", "y", "survey"} for its
## region_place, else for its town place, on the guild's cell; {} for
## neither.
static func spot_of(data: GameData, each: Dictionary) -> Dictionary:
	var region := PlotContent.region_map()
	var region_place := str(each.get("region_place", ""))
	var places: Dictionary = region["places"]
	if places.has(region_place):
		var place: Dictionary = places[region_place]
		return {"id": region_place, "name": str(place["name"]), "x": int(place["x"]), "y": int(place["y"]),
			"survey": str(place["survey"])}
	var town_place := str(each.get("place", ""))
	var def := data.place_def(town_place)
	if def.is_empty():
		return {}
	var guild: Dictionary = region["guild"]
	return {"id": town_place, "name": str(def.get("name", "")), "x": int(guild["x"]), "y": int(guild["y"]), "survey": ""}


static func _newer(a: Dictionary, b: Dictionary) -> bool:
	return int(a["day"]) > int(b["day"]) or (int(a["day"]) == int(b["day"]) and str(a["text"]) < str(b["text"]))


static func _newer_place(a: Dictionary, b: Dictionary) -> bool:
	var a_day := int(a["markers"][0]["day"])
	var b_day := int(b["markers"][0]["day"])
	return a_day > b_day or (a_day == b_day and str(a["name"]) < str(b["name"]))
