class_name Routes
extends RefCounted
## What crossing the region costs, and the shortest way between two cells
## (regional map M1; regional-map-build-brief.md 6.2, 6.3, 6.6). A step into a
## cell takes its terrain's days, or its way's when it holds one and that is
## quicker (REG-4), each changed by the season (REG-7), times the map's days
## for a cell of open ground, times 1.414 for a diagonal step. A lake, a cell
## of a place the season closes, cannot be crossed; a route's destination can
## always be reached, whatever its cell. A diagonal step may not slip between
## two water cells, so a river drawn corner to corner is crossed, not jumped,
## unless both ends of the step are on a way (the bridges).
##
## A cost table (table()) is worked out once for a season and a party and
## passed to the searches. A plan on the clerk's map (RoutePlans, M2) has no
## season, and its table holds what the map shows: a blank cell costs the
## same whatever is really there, with no way through it. Static functions
## only.

## How much longer a diagonal step is.
const DIAGONAL := 1.41421356
## The season a quest's distance is reckoned in: the baseline (15.1).
const BASELINE := "summer"
## No season: the ground as the map shows it, unchanged.
const NO_SEASON := ""
## The eight neighbours of a cell, straight steps first.
const STEPS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0),
	Vector2i(1, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(-1, -1)]
## Terrain a diagonal step may not slip between.
const WATER: Array[String] = ["river", "lake"]

## Days from the guild to every cell in the baseline, by map path and costs.
static var _from_guild := {}


## True when quests are placed on the map and their distances come from it
## (M1's switch).
static func on(tuning: Tuning) -> bool:
	return tuning.has("region.enabled") and bool(tuning.value("region.enabled"))


## A season's rules (region.seasons): {"days", "follow", "danger", "closed"},
## each empty when the season changes nothing.
static func season_rules(tuning: Tuning, season: String) -> Dictionary:
	var path := "region.seasons.%s" % season
	var rules: Variant = tuning.value(path) if season != NO_SEASON and tuning.has(path) else {}
	var out := {"days": {}, "follow": {}, "danger": {}, "closed": []}
	if rules is Dictionary:
		for key: String in out:
			if (rules as Dictionary).has(key):
				out[key] = rules[key]
	return out


## The costs of crossing the region in a season, for a party: {"terrain":
## days per terrain index (0 for none), "way": days per way kind index,
## "crossing": factor per crossing kind, "closed": {cell index: true},
## "least": the least days a step can take}. party may hold "off_way", a
## factor on terrain away from the ways (M2). A plan on the clerk's map adds
## "survey" (what the map shows of each cell, Region.SURVEY indexes) and
## "blank" (what a blank cell costs, in multiples of open ground).
static func table(region: Region, tuning: Tuning, season: String = BASELINE, party: Dictionary = {}) -> Dictionary:
	var rules := season_rules(tuning, season)
	var factors: Dictionary = rules["days"]
	var off_way := float(party.get("off_way", 1.0))
	var terrain_days: Dictionary = tuning.value("region.terrain_days")
	var way_days: Dictionary = tuning.value("region.way_days")
	var terrain := PackedFloat64Array()
	for kind: String in Region.TERRAINS:
		terrain.append(maxf(0.0, float(terrain_days.get(kind, 0.0))) * float(factors.get(kind, 1.0)) * off_way)
	var way := PackedFloat64Array()
	for kind: String in Region.WAY_KINDS:
		way.append(maxf(0.0, float(way_days.get(kind, 1.0))) * float(factors.get(kind, 1.0)))
	var crossing := {}
	for kind: String in Region.CROSSING_KINDS:
		crossing[kind] = float(factors.get(kind, 1.0))
	var closed := {}
	for at: int in region.cells_of_kinds(rules["closed"]):
		closed[at] = true
	var least := INF
	for days: float in terrain + way:
		if days > 0.0:
			least = minf(least, days)
	for kind: String in crossing:
		least = minf(least, least * minf(1.0, float(crossing[kind])))
	return {"terrain": terrain, "way": way, "crossing": crossing, "closed": closed,
		"least": (least if least < INF else 1.0) * region.cell_days}


## The days a straight step into a cell takes; 0 when it cannot be crossed.
static func cell_days(region: Region, at: int, costs: Dictionary) -> float:
	if (costs["closed"] as Dictionary).has(at):
		return 0.0
	if _blank(at, costs):
		return float(costs["blank"]) * region.cell_days
	var terrain_days: float = (costs["terrain"] as PackedFloat64Array)[region.terrain_index(at)]
	var days := terrain_days
	var way := region.way_at(at)
	if not way.is_empty():
		var way_days: float = (costs["way"] as PackedFloat64Array)[Region.WAY_KINDS.find(way)]
		days = way_days if terrain_days <= 0.0 else minf(terrain_days, way_days)
	if days <= 0.0:
		return 0.0
	var crossing := region.crossing_at(at)
	if not crossing.is_empty():
		days *= float((costs["crossing"] as Dictionary).get(crossing, 1.0))
	return days * region.cell_days


## The days a step from one cell to the next takes, or 0 when it cannot be
## taken. goal is the route's destination, which can always be stepped onto.
static func step_days(region: Region, from: Vector2i, to: Vector2i, costs: Dictionary, goal: Vector2i = Vector2i(-1, -1)) -> float:
	var at := region.index(to)
	if at < 0:
		return 0.0
	var days := cell_days(region, at, costs)
	if days <= 0.0:
		if to != goal:
			return 0.0
		days = region.cell_days
	if from.x != to.x and from.y != to.y:
		if _squeezed(region, from, to, costs):
			return 0.0
		days *= DIAGONAL
	return days


## The shortest way from one cell to another: {"cells": [from, ..., to],
## "days"}, or {} when there is none.
static func shortest(region: Region, from: Vector2i, to: Vector2i, costs: Dictionary) -> Dictionary:
	if not region.in_bounds(from) or not region.in_bounds(to):
		return {}
	if from == to:
		return {"cells": [from], "days": 0.0}
	var n := region.size * region.size
	var best := PackedFloat64Array()
	best.resize(n)
	best.fill(INF)
	var came := PackedInt32Array()
	came.resize(n)
	came.fill(-1)
	var done := PackedByteArray()
	done.resize(n)
	var least := float(costs["least"])
	var heap := _Heap.new()
	var start := region.index(from)
	var goal := region.index(to)
	best[start] = 0.0
	heap.push(_guess(from, to, least), start)
	while not heap.is_empty():
		var at := heap.pop()
		if done[at] == 1:
			continue
		done[at] = 1
		if at == goal:
			break
		var cell := region.cell_of(at)
		for step: Vector2i in STEPS:
			var next := cell + step
			var next_at := region.index(next)
			if next_at < 0 or done[next_at] == 1:
				continue
			var days := step_days(region, cell, next, costs, to)
			if days <= 0.0:
				continue
			var total := best[at] + days
			if total < best[next_at] - 0.0000001:
				best[next_at] = total
				came[next_at] = at
				heap.push(total + _guess(next, to, least), next_at)
	if best[goal] == INF:
		return {}
	var cells: Array[Vector2i] = []
	var back := goal
	while back != -1:
		cells.append(region.cell_of(back))
		back = came[back]
	cells.reverse()
	return {"cells": cells, "days": best[goal]}


## The days a list of cells takes to walk, step by step; -1 when a step cannot
## be taken.
static func walk_days(region: Region, cells: Array, costs: Dictionary) -> float:
	var total := 0.0
	for i: int in range(1, cells.size()):
		var days := step_days(region, cells[i - 1], cells[i], costs, cells[cells.size() - 1])
		if days <= 0.0:
			return -1.0
		total += days
	return total


## Days from the guild to every cell in the baseline season, for no party in
## particular (INF where there is no way), kept for the map and these costs.
static func from_guild(region: Region, tuning: Tuning) -> PackedFloat64Array:
	var key := "%s|%s|%s|%s" % [region.path, JSON.stringify(tuning.value("region.terrain_days")),
		JSON.stringify(tuning.value("region.way_days")), JSON.stringify(season_rules(tuning, BASELINE))]
	if not _from_guild.has(key):
		_from_guild[key] = _all_from(region, region.guild, table(region, tuning, BASELINE))
	return _from_guild[key]


## The days the shortest way from the guild to a place takes in the
## baseline (brief 6.6); -1 for a place not on the map or out of reach.
static func survey_days(region: Region, place_id: String, tuning: Tuning) -> float:
	if not region.has_place(place_id):
		return -1.0
	var days: float = from_guild(region, tuning)[region.index(region.place_cell(place_id))]
	return days if days < INF else -1.0


## A quest's distance in days (MB5, MB6): with the map on, a region place's is
## the shortest way there in the baseline, rounded half up, at least 1; a
## job at a town place has none; anything else keeps the distance written.
## With the map off, the distance written.
static func distance_days(data: GameData, region_place: String, town_place: String, written: int) -> int:
	if not on(data.tuning):
		return written
	if not region_place.is_empty():
		var days := survey_days(Region.map(), region_place, data.tuning)
		if days >= 0.0:
			return maxi(1, SimMath.round_half_up(days))
		return written
	if not town_place.is_empty() and not data.place_def(town_place).is_empty():
		return 0
	return written


## A cell's danger on a day of a season (MB7): its area's rank, as a rank's
## number, plus the season's steps for its terrain or its crossing, the more
## of the two (region.seasons' "danger").
static func danger_at(region: Region, cell: Vector2i, season: String, data: GameData) -> int:
	var steps: Dictionary = season_rules(data.tuning, season)["danger"]
	var by := maxi(int(steps.get(region.terrain(cell), 0)), int(steps.get(region.crossing(cell), 0)))
	return data.rank_value(region.base_danger(cell)) + by


## Days from a cell to every cell (INF where there is no way): Dijkstra over
## the whole map, for a guide who knows the true map (Navigation).
static func all_from(region: Region, from: Vector2i, costs: Dictionary) -> PackedFloat64Array:
	return _all_from(region, from, costs)


## Dijkstra over the whole map from one cell, in days (INF where unreached).
static func _all_from(region: Region, from: Vector2i, costs: Dictionary) -> PackedFloat64Array:
	var n := region.size * region.size
	var best := PackedFloat64Array()
	best.resize(n)
	best.fill(INF)
	var done := PackedByteArray()
	done.resize(n)
	var heap := _Heap.new()
	var start := region.index(from)
	if start < 0:
		return best
	best[start] = 0.0
	heap.push(0.0, start)
	while not heap.is_empty():
		var at := heap.pop()
		if done[at] == 1:
			continue
		done[at] = 1
		var cell := region.cell_of(at)
		for step: Vector2i in STEPS:
			var next := cell + step
			var next_at := region.index(next)
			if next_at < 0 or done[next_at] == 1:
				continue
			var days := step_days(region, cell, next, costs)
			if days <= 0.0:
				# A place on a cell nobody can cross is still reached: from its edge.
				if not region.places_at(next).is_empty() and not _squeezed(region, cell, next, costs):
					days = region.cell_days * (DIAGONAL if step.x != 0 and step.y != 0 else 1.0)
					if best[at] + days < best[next_at]:
						best[next_at] = best[at] + days
				continue
			var total := best[at] + days
			if total < best[next_at] - 0.0000001:
				best[next_at] = total
				heap.push(total, next_at)
	return best


## True when a diagonal step slips between two water cells, and is not a way
## running on (both ends on a way). On the clerk's map, only water it shows.
static func _squeezed(region: Region, from: Vector2i, to: Vector2i, costs: Dictionary = {}) -> bool:
	for side: Vector2i in [Vector2i(to.x, from.y), Vector2i(from.x, to.y)]:
		if not WATER.has(region.terrain(side)) or _blank(region.index(side), costs):
			return false
	return region.way(from).is_empty() or region.way(to).is_empty()


## True when a plan on the clerk's map has a cell blank.
static func _blank(at: int, costs: Dictionary) -> bool:
	return costs.has("survey") and at >= 0 and (costs["survey"] as PackedByteArray)[at] == Region.BLANK


## The least days left from a cell to the goal: the octile distance at the
## quickest step, so the search never overestimates.
static func _guess(from: Vector2i, to: Vector2i, least: float) -> float:
	var dx := absi(to.x - from.x)
	var dy := absi(to.y - from.y)
	return least * (float(maxi(dx, dy) - mini(dx, dy)) + DIAGONAL * float(mini(dx, dy)))


## A binary heap of cell indexes by days, least first.
class _Heap:
	var _keys := PackedFloat64Array()
	var _values := PackedInt32Array()

	func is_empty() -> bool:
		return _keys.is_empty()

	func push(key: float, value: int) -> void:
		_keys.append(key)
		_values.append(value)
		var i := _keys.size() - 1
		while i > 0:
			var parent := (i - 1) / 2
			if _keys[parent] < key or (_keys[parent] == key and _values[parent] <= value):
				break
			_keys[i] = _keys[parent]
			_values[i] = _values[parent]
			i = parent
		_keys[i] = key
		_values[i] = value

	func pop() -> int:
		var top := _values[0]
		var last := _keys.size() - 1
		var key := _keys[last]
		var value := _values[last]
		_keys.resize(last)
		_values.resize(last)
		if last == 0:
			return top
		var i := 0
		while true:
			var child := 2 * i + 1
			if child >= last:
				break
			if child + 1 < last and (_keys[child + 1] < _keys[child]
					or (_keys[child + 1] == _keys[child] and _values[child + 1] < _values[child])):
				child += 1
			if _keys[child] > key or (_keys[child] == key and _values[child] >= value):
				break
			_keys[i] = _keys[child]
			_values[i] = _values[child]
			i = child
		_keys[i] = key
		_values[i] = value
		return top
