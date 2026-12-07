class_name Roads
extends RefCounted
## The roads a party takes to the work and home again (quest resolution 5.3).
## Each road is a record in data/roads/: its name, how dangerous it is (a rank
## letter), its tags, what can be met on it, and what can raise its danger.
## for_quest is the road source: when the regional map lands, its body
## changes to read the cells a route crosses, and nothing else does.

## What a road record must have.
const FIELDS: Array[String] = ["id", "name", "danger_rank", "tags", "encounters", "raised_by"]
## What it may also have.
const OTHER_FIELDS: Array[String] = ["draft", "about"]


## The road a quest's party takes: {"id", "name", "danger_rank" (a rank's
## number), "tags_out", "tags_back", "encounters"}, or {} for a quest with no
## distance, which needs none. A quest that names no road takes the default
## for its distance. state is for what can raise a road's danger (section 12),
## which nothing does yet.
static func for_quest(quest: Quest, data: GameData, _state: Variant = null) -> Dictionary:
	if quest.distance_days <= 0:
		return {}
	var road_id := quest.road
	if road_id.is_empty():
		road_id = default_for(quest.distance_days, data.tuning)
	var def := data.road_def(road_id)
	var tags: Array[String] = []
	tags.assign(def.get("tags", []))
	var out := {
		"id": road_id,
		"name": str(def.get("name", road_id)),
		"danger_rank": data.rank_value(str(def.get("danger_rank", "F"))) if not def.is_empty() else 1,
		"tags_out": tags,
		"tags_back": tags,
		"encounters": (def.get("encounters", []) as Array).duplicate(true),
	}
	if quest.road_tag_overrides.has("road_tags"):
		out["tags_out"] = quest.road_tag_overrides["road_tags"]
	if quest.road_tag_overrides.has("return_tags"):
		out["tags_back"] = quest.road_tag_overrides["return_tags"]
	return out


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
		if not road.get("raised_by", []) is Array:
			problems.append("Road %s: raised_by must be a list." % label)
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
