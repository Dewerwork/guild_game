class_name Roads
extends RefCounted
## The roads a party takes to the work and home again (quest resolution 5.3).
## Each road is a record in data/roads/: its name, how dangerous it is (a rank
## letter), its tags, what can be met on it, and what can raise its danger.
## for_quest is the road source: when the regional map lands, its body
## changes to read the cells a route crosses, and nothing else does. What
## raises a road's danger (RD-4) is added there; the clerk never sees it.

## What a road record must have.
const FIELDS: Array[String] = ["id", "name", "danger_rank", "tags", "encounters", "raised_by"]
## What it may also have.
const OTHER_FIELDS: Array[String] = ["draft", "about"]


## The road a quest's party takes, as road() gives it, or {} for a quest with
## no distance, which needs none. A quest that names no road takes the
## default for its distance. state is what can raise a road's danger in the
## campaign (RoadNotes.state; see raised_by).
static func for_quest(quest: Quest, data: GameData, state: Variant = null) -> Dictionary:
	if quest.distance_days <= 0:
		return {}
	var road_id := quest.road
	if road_id.is_empty():
		road_id = default_for(quest.distance_days, data.tuning)
	var out := road(road_id, data.road_def(road_id), data, state)
	if quest.road_tag_overrides.has("road_tags"):
		out["tags_out"] = quest.road_tag_overrides["road_tags"]
	if quest.road_tag_overrides.has("return_tags"):
		out["tags_back"] = quest.road_tag_overrides["return_tags"]
	return out


## With navigation (CHG-2, brief 8.6), the road a trip walked (Navigation):
## "danger_rank" the highest danger among the cells crossed on the way out,
## on the day each was crossed, and "danger_rank_back" the same on the way
## home, a data road's raised danger raising the cells of its way; the tags
## each way are the terrain's (region.terrain_tags) where region.tag_min_cells
## cells of it were crossed off the ways, and a data road's own where as many
## of its cells were; the encounters come from the cells crossed home, each
## cell its terrain's (region.terrain_encounters) or its data road's. The id
## and name are the data road walked furthest on the way out, or the slip's
## road when none was. A quest's own road tags still stand.
static func from_trip(trip: Dictionary, quest: Quest, data: GameData, state: Variant = null, depart_day: int = 1) -> Dictionary:
	var record := for_quest(quest, data, state)
	var cells: Array = trip.get("cells", [])
	var turn := clampi(int(trip.get("turn", 0)), 0, maxi(0, cells.size() - 1))
	var out := _walked(cells.slice(1, turn + 1), data, state, depart_day, quest.region_place)
	var home := _walked(cells.slice(turn + 1), data, state, depart_day, quest.region_place)
	var road_id := str(out["most"]) if not str(out["most"]).is_empty() else str(record.get("id", ""))
	var def := data.road_def(road_id)
	var raised: int = maxi(int(out["raised"]), int(home["raised"]))
	var threats: Array[String] = []
	for source: String in (out["threats"] as Array) + (home["threats"] as Array):
		if not threats.has(source):
			threats.append(source)
	threats.sort()
	var road := {
		"id": road_id,
		"name": str(def.get("name", record.get("name", road_id))),
		"danger_rank": int(out["danger"]) if int(out["cells"]) > 0 else int(record.get("danger_rank", 1)),
		"danger_rank_back": int(home["danger"]) if int(home["cells"]) > 0 else int(record.get("danger_rank", 1)),
		"raised": raised,
		"threats": threats,
		"tags_out": out["tags"],
		"tags_back": home["tags"],
		"encounters": home["encounters"] if int(home["cells"]) > 0 else out["encounters"],
		"trip": true,
	}
	if quest.road_tag_overrides.has("road_tags"):
		road["tags_out"] = quest.road_tag_overrides["road_tags"]
	if quest.road_tag_overrides.has("return_tags"):
		road["tags_back"] = quest.road_tag_overrides["return_tags"]
	return road


## The road home of a road from_trip gave: its danger the way home's.
static func home_of(road: Dictionary) -> Dictionary:
	if not road.has("danger_rank_back"):
		return road
	var home := road.duplicate()
	home["danger_rank"] = road["danger_rank_back"]
	return home


## What a stretch of a trip ([[x, y, day], ...]) crossed: {"cells", "danger",
## "raised", "threats", "tags", "encounters", "most" (the data road with the
## most cells, "" for none)}. A cell is as dangerous as its area and season
## make it, or as the troubles about it on the day (Seeding.danger_near,
## REG-5), not counting the job's own place, then whatever raised its road.
static func _walked(part: Array, data: GameData, state: Variant, depart_day: int, job_place: String = "") -> Dictionary:
	var region := Region.map()
	var tuning := data.tuning
	var terrain_tags: Dictionary = tuning.value("region.terrain_tags") if tuning.has("region.terrain_tags") else {}
	var terrain_encounters: Dictionary = tuning.value("region.terrain_encounters") \
		if tuning.has("region.terrain_encounters") else {}
	var at_least := tuning.get_int("region.tag_min_cells") if tuning.has("region.tag_min_cells") else 1
	var danger := 1
	var raised := 0
	var threats: Array[String] = []
	var by_terrain := {}
	var by_road := {}
	var weights := {}
	for entry: Array in part:
		var cell := Vector2i(int(entry[0]), int(entry[1]))
		var season := Navigation.season_on(depart_day + floori(float(entry[2])), tuning)
		var day := depart_day + floori(float(entry[2]))
		var cell_danger := maxi(Routes.danger_at(region, cell, season, data),
			Seeding.danger_near(state, cell, day, job_place, data))
		var on_road := ""
		for way_id: Variant in region.ways_at(cell):
			var def := data.road_def(str(way_id))
			if def.is_empty():
				continue
			var by := raised_by(str(way_id), def, state)
			if on_road.is_empty() or int(by["by"]) > 0:
				on_road = str(way_id)
			if int(by["by"]) > 0:
				cell_danger += int(by["by"])
				raised = maxi(raised, int(by["by"]))
				for source: String in by["sources"]:
					if not threats.has(source):
						threats.append(source)
		danger = maxi(danger, cell_danger)
		var met: Array = []
		if not on_road.is_empty():
			by_road[on_road] = int(by_road.get(on_road, 0)) + 1
			met = data.road_def(on_road).get("encounters", [])
		else:
			var terrain := region.terrain(cell)
			if region.way(cell).is_empty():
				by_terrain[terrain] = int(by_terrain.get(terrain, 0)) + 1
			met = terrain_encounters.get(terrain, [])
		for one: Dictionary in met:
			weights[str(one["tag"])] = int(weights.get(str(one["tag"]), 0)) + int(one.get("weight", 1))
	var tags: Array[String] = []
	for terrain: String in by_terrain:
		if int(by_terrain[terrain]) >= at_least:
			for tag: Variant in terrain_tags.get(terrain, []):
				if not tags.has(str(tag)):
					tags.append(str(tag))
	var most := ""
	for road_id: String in by_road:
		if most.is_empty() or int(by_road[road_id]) > int(by_road[most]) \
				or (int(by_road[road_id]) == int(by_road[most]) and road_id < most):
			most = road_id
		if int(by_road[road_id]) >= at_least:
			for tag: Variant in data.road_def(road_id).get("tags", []):
				if not tags.has(str(tag)):
					tags.append(str(tag))
	tags.sort()
	var names := weights.keys()
	names.sort()
	var encounters: Array = []
	for tag: Variant in names:
		encounters.append({"tag": str(tag), "weight": int(weights[tag])})
	return {"cells": part.size(), "danger": clampi(danger, 1, maxi(1, data.ranks.size())), "raised": raised,
		"threats": threats, "tags": tags, "encounters": encounters, "most": most}


## A road from its record: {"id", "name", "danger_rank" (a rank's number,
## with what has raised it), "raised" (the ranks it has been raised by),
## "threats" (the sources raising it, for RET-5's table), "tags_out",
## "tags_back", "encounters"}. None of it is for the screen (RD-5).
static func road(road_id: String, def: Dictionary, data: GameData, state: Variant = null) -> Dictionary:
	var tags: Array[String] = []
	tags.assign(def.get("tags", []))
	var raised := raised_by(road_id, def, state)
	var base := data.rank_value(str(def.get("danger_rank", "F"))) if not def.is_empty() else 1
	return {
		"id": road_id,
		"name": str(def.get("name", road_id)),
		"danger_rank": clampi(base + int(raised["by"]), 1, maxi(1, data.ranks.size())),
		"raised": int(raised["by"]),
		"threats": raised["sources"],
		"tags_out": tags,
		"tags_back": tags,
		"encounters": (def.get("encounters", []) as Array).duplicate(true),
	}


## RD-4: what has raised a road's danger, {"by": ranks in all, "sources":
## each source whose entries raise it}. The entries are the road's own
## raised_by and those the campaign has pushed (state's "raised_by": road id
## -> entries, RoadNotes.raise), each {"source", "by": ranks (less than 0
## brings it down), "from_day"}, counting from their day (state's "day").
## Without a state every entry in the road's own record counts, as there is
## no day to hold one back.
static func raised_by(road_id: String, def: Dictionary, state: Variant = null) -> Dictionary:
	var entries: Array = (def.get("raised_by", []) as Array).duplicate()
	var day := -1
	if state is Dictionary:
		day = int((state as Dictionary).get("day", -1))
		entries.append_array(((state as Dictionary).get("raised_by", {}) as Dictionary).get(road_id, []))
	var by := 0
	var by_source := {}
	for entry: Dictionary in entries:
		if day >= 0 and int(entry.get("from_day", 0)) > day:
			continue
		by += int(entry.get("by", 0))
		var source := str(entry.get("source", ""))
		by_source[source] = int(by_source.get(source, 0)) + int(entry.get("by", 0))
	var sources: Array[String] = []
	for source: String in by_source:
		if int(by_source[source]) > 0:
			sources.append(source)
	sources.sort()
	return {"by": by, "sources": sources}


## The road a quest of this many days out takes when its file names none:
## tuning's roads.default_by_distance, one for each distance from 1, the last
## for anything further.
static func default_for(distance_days: int, tuning: Tuning) -> String:
	var defaults := tuning.get_list("roads.default_by_distance")
	if defaults.is_empty():
		return ""
	return str(defaults[clampi(distance_days, 1, defaults.size()) - 1])


## What a road more dangerous than the party costs (RD-2): road.per_rank_short
## for each rank the road's danger is above the party's mean true rank. Only
## ever a cost: a strong party is no safer than the road lets it be.
static func rank_term(danger_rank: int, member_ranks: Array[int], tuning: Tuning) -> float:
	if member_ranks.is_empty():
		return 0.0
	var total := 0
	for rank: int in member_ranks:
		total += rank
	# Kept as one division, as Fit.breakdown's rank gap is, so halves stay exact.
	var short := float(danger_rank * member_ranks.size() - total) / float(member_ranks.size())
	return -tuning.get_float("road.per_rank_short") * maxf(0.0, short)


## Every problem with the roads in data/roads/, and with the roads the tuning
## names, in plain words for whoever wrote them.
static func validate(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	var seen := {}
	for road: Dictionary in data.roads:
		var label := str(road.get("id", "?"))
		if seen.has(label):
			problems.append("Road id %s is used twice." % label)
		seen[label] = true
		for field: String in FIELDS:
			if not road.has(field):
				problems.append("Road %s is missing %s." % [label, field])
		for field: Variant in road:
			if not FIELDS.has(str(field)) and not OTHER_FIELDS.has(str(field)):
				problems.append("Road %s has an unknown field, %s." % [label, field])
		if str(road.get("name", "")).is_empty():
			problems.append("Road %s has no name." % label)
		if not data.ranks.has(str(road.get("danger_rank", ""))):
			problems.append("Road %s has danger rank %s, which is not a rank letter." % [label, road.get("danger_rank", "")])
		var tags: Variant = road.get("tags", [])
		if not tags is Array:
			problems.append("Road %s: tags must be a list." % label)
		else:
			for tag: Variant in tags:
				if not data.tags.has(str(tag)):
					problems.append("Road %s lists unknown tag %s." % [label, tag])
		var encounters: Variant = road.get("encounters", [])
		if not encounters is Array:
			problems.append("Road %s: encounters must be a list of {\"tag\", \"weight\"}." % label)
		else:
			for entry: Variant in encounters:
				if not entry is Dictionary or not data.tags.has(str((entry as Dictionary).get("tag", ""))):
					problems.append("Road %s has an encounter with no known tag." % label)
				elif int(entry.get("weight", 0)) <= 0:
					problems.append("Road %s's %s encounter needs a weight above 0." % [label, entry["tag"]])
		var raised: Variant = road.get("raised_by", [])
		if not raised is Array:
			problems.append("Road %s: raised_by must be a list." % label)
		else:
			for entry: Variant in raised:
				if not entry is Dictionary or str((entry as Dictionary).get("source", "")).is_empty() \
						or not ((entry as Dictionary).get("by") is int or (entry as Dictionary).get("by") is float) \
						or int((entry as Dictionary).get("from_day", -1)) < 0:
					problems.append("Road %s: each raised_by entry needs a source, by (ranks) and from_day." % label)
		if road.has("draft") and not road["draft"] is bool:
			problems.append("Road %s: draft must be true or false." % label)
	problems.append_array(_validate_travel_tiers(data.tuning))
	for road_id: Variant in data.tuning.get_list("roads.default_by_distance"):
		if data.road_def(str(road_id)).is_empty():
			problems.append("Tuning's roads.default_by_distance names %s, which is not a road in data/roads/." % road_id)
	return problems


## tiers_travel: best first, the last catching everything below; a tier that
## stops the party short says which main tier it counts as (B45).
static func _validate_travel_tiers(tuning: Tuning) -> Array[String]:
	var problems: Array[String] = []
	var tiers := tuning.get_list("tiers_travel")
	if tiers.is_empty():
		return ["Tuning's tiers_travel lists no tiers."]
	var main_ids: Array[String] = []
	for tier: Variant in tuning.tiers():
		main_ids.append(str((tier as Dictionary).get("id", "")))
	for i: int in range(tiers.size()):
		var tier: Dictionary = tiers[i]
		var label := str(tier.get("id", "?"))
		if (tier.get("min_margin") == null) != (i == tiers.size() - 1):
			problems.append("Travel tier %s: only the last tier has no min_margin." % label)
		if not Outcome.HARMS.has(str(tier.get("harm", ""))):
			problems.append("Travel tier %s has unknown harm %s." % [label, tier.get("harm", "")])
		if not bool(tier.get("reaches_work", true)) and not main_ids.has(str(tier.get("counts_as", ""))):
			problems.append("Travel tier %s stops the party short but counts as no main tier." % label)
	return problems
