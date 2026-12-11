class_name Region
extends RefCounted
## The true map (regional map M1; regional-map-build-brief.md 6.1): the 64 by
## 64 cells round Thornwick, each with its terrain, what the old survey shows
## of it on day one, its named area, the quickest way through it and any river
## crossing; and the places, ways and areas on it. Read once from
## data/region/map.json (docs/content/region-map.md) and kept.
##
## Writers' notes (a place's or area's "notes", a way's "about") and a place's
## free tags are dropped as the file is read, so nothing can show them (the
## scramble test). A cell is a Vector2i, x west to east, y north to south.
## What the file gets wrong is kept in problems, for GameData.validate().

const MAP := "res://data/region/map.json"
const FORMAT := "guild-region-map"
const VERSION := 2
## The terrain a cell can have, as the file's terrain_keys name them.
const TERRAINS: Array[String] = ["plains", "farmland", "forest", "deep_forest", "hills", "mountains", "marsh",
	"river", "lake", "ruins"]
## What the old survey can show of a cell (MAP-6).
const SURVEY: Array[String] = ["charted", "sketchy", "blank"]
## A blank cell's index in SURVEY.
const BLANK := 2
## The kinds of way, quickest first.
const WAY_KINDS: Array[String] = ["road", "path", "trail"]
## Where a way crosses a river.
const CROSSING_KINDS: Array[String] = ["bridge", "ford"]
## The kinds of place (RGN-4).
const PLACE_KINDS: Array[String] = ["town", "village", "hamlet", "farm", "manor", "mine", "tomb", "abbey", "chapel",
	"shrine", "tower", "fort", "ruin", "cave", "camp", "cove", "landmark", "crag", "cairn", "pass", "bridge", "ford",
	"exit"]
## Places a lost party knows when it reaches them (NAV-7; RGN-4).
const LANDMARK_KINDS: Array[String] = ["landmark", "crag", "cairn", "pass", "bridge", "ford"]
## A way out of the region, which sits on the map's edge.
const EXIT := "exit"
## The kinds of area.
const AREA_KINDS: Array[String] = ["wood", "forest", "moor", "fen", "marsh", "hills", "mountains", "vale", "downs",
	"coast", "lake", "river", "march", "farmland", "other"]
## The danger ranks an area can have (REG-6).
const DANGERS: Array[String] = ["F", "E", "D", "C", "B", "A", "S"]
## Terrain no party stands on: the guild's cell is never one.
const WATER: Array[String] = ["river", "lake"]

static var _maps := {}

## Where it was read from.
var path: String = ""
var size: int = 0
## Days to cross a cell of open ground.
var cell_days: float = 0.25
var guild: Vector2i = Vector2i.ZERO
## Each area: {"id", "name", "kind", "danger" (a rank letter), "survey"}.
var areas: Array[Dictionary] = []
## Place id -> {"id", "name", "kind", "x", "y", "survey", "area" (its area's
## id, or "")}.
var places: Dictionary = {}
## Way id -> {"id", "name", "kind", "cells": Array[Vector2i]}.
var ways: Dictionary = {}
## What is wrong with the file, in plain words.
var problems: Array[String] = []

# One entry per cell, at y * size + x.
var _terrain := PackedByteArray()
var _survey := PackedByteArray()
var _area := PackedInt32Array()
## 0 for no way, else 1 + the quickest way kind's index in WAY_KINDS.
var _way := PackedByteArray()
## cell index -> crossing kind.
var _crossings := {}
## cell index -> Array of way ids.
var _ways_at := {}
## cell index -> Array of place ids.
var _places_at := {}


## The map at path, read once.
static func map(at: String = MAP) -> Region:
	if not _maps.has(at):
		var region := Region.new()
		region._read(at)
		_maps[at] = region
	return _maps[at]


## Every problem with the game's map, and with what names it: the roads in
## data/roads/ (each a way on the map) and the quests (each region_place a
## place on it), in plain words.
static func validate(data: GameData) -> Array[String]:
	var region := map()
	var out: Array[String] = []
	out.append_array(region.problems)
	for road: Dictionary in data.roads:
		if not region.ways.has(str(road.get("id", ""))):
			out.append("Road %s is not a way on the region map." % road.get("id", "?"))
	for quest: Dictionary in data.quests:
		var place := str(quest.get("region_place", ""))
		if not place.is_empty() and not region.places.has(place):
			out.append("Quest %s is set at %s, which is not a place on the region map." % [quest.get("id", "?"), place])
	return out


func in_bounds(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < size and cell.y < size


## The index a cell is kept at; -1 off the map.
func index(cell: Vector2i) -> int:
	return cell.y * size + cell.x if in_bounds(cell) else -1


func cell_of(at: int) -> Vector2i:
	return Vector2i(at % size, at / size)


## A cell's terrain, or "" off the map.
func terrain(cell: Vector2i) -> String:
	var at := index(cell)
	return TERRAINS[_terrain[at]] if at >= 0 else ""


## The terrain's index in TERRAINS, for the routes' tables.
func terrain_index(at: int) -> int:
	return _terrain[at]


## What the old survey shows of a cell on day one: charted, sketchy or blank.
func survey(cell: Vector2i) -> String:
	var at := index(cell)
	return SURVEY[_survey[at]] if at >= 0 else SURVEY[BLANK]


## What the old survey shows of every cell, as SURVEY indexes by cell index:
## a copy, for the clerk's map to fill in (M2, M4).
func survey_states() -> PackedByteArray:
	return _survey.duplicate()


## The area a cell is in, or {}.
func area(cell: Vector2i) -> Dictionary:
	var at := index(cell)
	if at < 0 or _area[at] < 0:
		return {}
	return areas[_area[at]]


## The quickest way kind through a cell, or "".
func way(cell: Vector2i) -> String:
	var at := index(cell)
	return way_at(at)


func way_at(at: int) -> String:
	return WAY_KINDS[_way[at] - 1] if at >= 0 and _way[at] > 0 else ""


## The ids of every way through a cell.
func ways_at(cell: Vector2i) -> Array:
	return _ways_at.get(index(cell), [])


## The river crossing at a cell, bridge or ford, or "".
func crossing(cell: Vector2i) -> String:
	return crossing_at(index(cell))


func crossing_at(at: int) -> String:
	return str(_crossings.get(at, ""))


## The ids of the places on a cell.
func places_at(cell: Vector2i) -> Array:
	return _places_at.get(index(cell), [])


func has_place(place_id: String) -> bool:
	return places.has(place_id)


## A place's cell; the guild's for a place not on the map.
func place_cell(place_id: String) -> Vector2i:
	var place: Dictionary = places.get(place_id, {})
	return Vector2i(int(place["x"]), int(place["y"])) if not place.is_empty() else guild


## True where a lost party knows where it is: on a way, or at a landmark
## (NAV-7).
func is_landmark(cell: Vector2i) -> bool:
	if not way(cell).is_empty():
		return true
	for place_id: Variant in places_at(cell):
		if LANDMARK_KINDS.has(str(places[place_id]["kind"])):
			return true
	return false


## A cell's base danger as a rank letter: its area's, or F outside any (REG-5;
## brief 6.4). The season's steps and what raises a road are added by Routes.
func base_danger(cell: Vector2i) -> String:
	var at := index(cell)
	if at < 0 or _area[at] < 0:
		return DANGERS[0]
	return str(areas[_area[at]]["danger"])


## The cells of every place of the given kinds, as indexes.
func cells_of_kinds(kinds: Array) -> Array[int]:
	var out: Array[int] = []
	for place_id: Variant in places:
		var place: Dictionary = places[place_id]
		if kinds.has(str(place["kind"])):
			var at := index(Vector2i(int(place["x"]), int(place["y"])))
			if at >= 0 and not out.has(at):
				out.append(at)
	return out


# ---------------------------------------------------------------------------
# Reading the file, and what can be wrong with it (brief 6.7)


func _read(at: String) -> void:
	path = at
	if not FileAccess.file_exists(at):
		problems.append("The region map %s is missing." % at)
		return
	var doc: Variant = JSON.parse_string(FileAccess.get_file_as_string(at))
	if not doc is Dictionary:
		problems.append("The region map %s is not a JSON object." % at)
		return
	var file: Dictionary = doc
	if str(file.get("format", "")) != FORMAT or int(file.get("version", 0)) != VERSION:
		problems.append("The region map's format is %s version %s; it should be %s version %d." % [
			file.get("format", "?"), file.get("version", "?"), FORMAT, VERSION])
	size = int(file.get("size", 0))
	cell_days = float(file.get("cell_days", 0.25))
	if size <= 0:
		problems.append("The region map's size must be above 0.")
		return
	if cell_days <= 0.0:
		problems.append("The region map's cell_days must be above 0.")
		cell_days = 0.25
	var cells := size * size
	_terrain.resize(cells)
	_survey.resize(cells)
	_area.resize(cells)
	_area.fill(-1)
	_way.resize(cells)
	_survey.fill(BLANK)
	_read_areas(file)
	_read_letters(file, "rows", "terrain_keys", TERRAINS, _terrain, "terrain")
	_read_letters(file, "survey_rows", "survey_keys", SURVEY, _survey, "survey")
	_read_area_rows(file)
	_read_guild(file)
	_read_places(file)
	_read_ways(file)
	_read_crossings(file)


## Reads one of the letter grids: rows of size letters, each a key that the
## keys object turns into one of names.
func _read_letters(file: Dictionary, field: String, keys_field: String, names: Array[String], into: PackedByteArray,
		what: String) -> void:
	var keys: Variant = file.get(keys_field)
	var by_letter := {}
	if not keys is Dictionary:
		problems.append("The region map has no %s." % keys_field)
	else:
		for letter: Variant in keys:
			var named := str(keys[letter])
			if not names.has(named):
				problems.append("The region map's %s names %s, which is no %s it knows." % [keys_field, named, what])
			else:
				by_letter[str(letter)] = names.find(named)
	var rows: Variant = file.get(field)
	if not rows is Array or (rows as Array).size() != size:
		problems.append("The region map's %s must be %d rows." % [field, size])
		return
	var unknown := {}
	for y: int in range(size):
		var row := str(rows[y])
		if row.length() != size:
			problems.append("Row %d of the region map's %s is %d long, not %d." % [y, field, row.length(), size])
		for x: int in range(mini(size, row.length())):
			var letter := row[x]
			if by_letter.has(letter):
				into[y * size + x] = int(by_letter[letter])
			else:
				unknown[letter] = true
	for letter: Variant in unknown:
		problems.append("The region map's %s use %s, which its %s do not name." % [field, letter, keys_field])


func _read_areas(file: Dictionary) -> void:
	var seen := {}
	for record: Variant in _list(file, "areas"):
		if not record is Dictionary:
			problems.append("An area on the region map is not an object.")
			continue
		var area_id := str(record.get("id", ""))
		if area_id.is_empty() or seen.has(area_id):
			problems.append("Area id %s on the region map is empty or used twice." % area_id)
		seen[area_id] = true
		if not AREA_KINDS.has(str(record.get("kind", ""))):
			problems.append("Area %s is of kind %s, which is not a kind of area." % [area_id, record.get("kind", "")])
		if not DANGERS.has(str(record.get("danger", ""))):
			problems.append("Area %s has danger %s, which is not a rank letter." % [area_id, record.get("danger", "")])
		areas.append({"id": area_id, "name": str(record.get("name", "")), "kind": str(record.get("kind", "")),
			"danger": str(record.get("danger", "F")) if DANGERS.has(str(record.get("danger", ""))) else "F",
			"survey": str(record.get("survey_text", "")), "key": str(record.get("key", ""))})


func _read_area_rows(file: Dictionary) -> void:
	var by_key := {}
	for i: int in range(areas.size()):
		var key := str(areas[i]["key"])
		if key.length() != 1 or key == "." or by_key.has(key):
			problems.append("Area %s's key %s must be one character, not \".\", and its own." % [areas[i]["id"], key])
		by_key[key] = i
	for area_record: Dictionary in areas:
		area_record.erase("key")
	var rows: Variant = file.get("area_rows")
	if not rows is Array or (rows as Array).size() != size:
		problems.append("The region map's area_rows must be %d rows." % size)
		return
	var unknown := {}
	for y: int in range(size):
		var row := str(rows[y])
		if row.length() != size:
			problems.append("Row %d of the region map's area_rows is %d long, not %d." % [y, row.length(), size])
		for x: int in range(mini(size, row.length())):
			var key := row[x]
			if key == ".":
				continue
			if by_key.has(key):
				_area[y * size + x] = int(by_key[key])
			else:
				unknown[key] = true
	for key: Variant in unknown:
		problems.append("The region map's area_rows use %s, which is no area's key." % key)


func _read_guild(file: Dictionary) -> void:
	var record: Variant = file.get("guild")
	if not record is Dictionary:
		problems.append("The region map has no guild cell.")
		return
	guild = Vector2i(int(record.get("x", -1)), int(record.get("y", -1)))
	if not in_bounds(guild):
		problems.append("The guild's cell %d, %d is not on the region map." % [guild.x, guild.y])
	elif WATER.has(terrain(guild)):
		problems.append("The guild's cell %d, %d is water." % [guild.x, guild.y])


func _read_places(file: Dictionary) -> void:
	for record: Variant in _list(file, "places"):
		if not record is Dictionary:
			problems.append("A place on the region map is not an object.")
			continue
		var place_id := str(record.get("id", ""))
		if place_id.is_empty() or places.has(place_id):
			problems.append("Place id %s on the region map is empty or used twice." % place_id)
			continue
		var kind := str(record.get("kind", ""))
		if not PLACE_KINDS.has(kind):
			problems.append("Place %s is of kind %s, which is not a kind of place." % [place_id, kind])
		var cell := Vector2i(int(record.get("x", -1)), int(record.get("y", -1)))
		if not in_bounds(cell):
			problems.append("Place %s at %d, %d is not on the region map." % [place_id, cell.x, cell.y])
			continue
		if kind == EXIT and cell.x != 0 and cell.y != 0 and cell.x != size - 1 and cell.y != size - 1:
			problems.append("Place %s is a way out of the region but is not on the map's edge." % place_id)
		var in_area := area(cell)
		places[place_id] = {"id": place_id, "name": str(record.get("name", "")), "kind": kind, "x": cell.x,
			"y": cell.y, "survey": str(record.get("survey_text", "")), "area": str(in_area.get("id", ""))}
		var at := index(cell)
		if not _places_at.has(at):
			_places_at[at] = []
		(_places_at[at] as Array).append(place_id)


func _read_ways(file: Dictionary) -> void:
	for record: Variant in _list(file, "ways"):
		if not record is Dictionary:
			problems.append("A way on the region map is not an object.")
			continue
		var way_id := str(record.get("id", ""))
		if way_id.is_empty() or ways.has(way_id) or places.has(way_id):
			problems.append("Way id %s on the region map is empty or used twice." % way_id)
			continue
		var kind := str(record.get("kind", ""))
		if not WAY_KINDS.has(kind):
			problems.append("Way %s is of kind %s; a way is a road, a path or a trail." % [way_id, kind])
			kind = WAY_KINDS[WAY_KINDS.size() - 1]
		var cells: Array[Vector2i] = []
		var raw: Variant = record.get("cells", [])
		for pair: Variant in (raw if raw is Array else []):
			if not pair is Array or (pair as Array).size() != 2:
				problems.append("Way %s has a cell that is not [x, y]." % way_id)
				continue
			var cell := Vector2i(int(pair[0]), int(pair[1]))
			if not in_bounds(cell):
				problems.append("Way %s runs off the region map at %d, %d." % [way_id, cell.x, cell.y])
				continue
			if not cells.is_empty():
				var step := cell - cells[cells.size() - 1]
				if maxi(absi(step.x), absi(step.y)) != 1:
					problems.append("Way %s jumps from %d, %d to %d, %d; its cells must run step by step." % [way_id,
						cells[cells.size() - 1].x, cells[cells.size() - 1].y, cell.x, cell.y])
			cells.append(cell)
		if cells.size() < 2:
			problems.append("Way %s needs at least two cells." % way_id)
		ways[way_id] = {"id": way_id, "name": str(record.get("name", "")), "kind": kind, "cells": cells}
		var rank := WAY_KINDS.find(kind) + 1
		for cell: Vector2i in cells:
			var at := index(cell)
			if _way[at] == 0 or rank < _way[at]:
				_way[at] = rank
			if not _ways_at.has(at):
				_ways_at[at] = []
			if not (_ways_at[at] as Array).has(way_id):
				(_ways_at[at] as Array).append(way_id)


func _read_crossings(file: Dictionary) -> void:
	for record: Variant in _list(file, "crossings"):
		if not record is Dictionary:
			problems.append("A crossing on the region map is not an object.")
			continue
		var cell := Vector2i(int(record.get("x", -1)), int(record.get("y", -1)))
		var kind := str(record.get("kind", ""))
		var label := "The %s at %d, %d" % [kind if not kind.is_empty() else "crossing", cell.x, cell.y]
		if not CROSSING_KINDS.has(kind):
			problems.append("%s is of kind %s; a crossing is a bridge or a ford." % [label, kind])
			continue
		if not in_bounds(cell):
			problems.append("%s is not on the region map." % label)
			continue
		if terrain(cell) != "river":
			problems.append("%s is not on a river cell." % label)
		var named: Variant = record.get("ways", [])
		for way_id: Variant in (named if named is Array else []):
			if not ways.has(str(way_id)):
				problems.append("%s names way %s, which is not on the map." % [label, way_id])
			elif not (ways_at(cell)).has(str(way_id)):
				problems.append("%s names way %s, which does not run through it." % [label, way_id])
		_crossings[index(cell)] = kind


func _list(file: Dictionary, field: String) -> Array:
	var value: Variant = file.get(field, [])
	if not value is Array:
		problems.append("The region map's %s must be a list." % field)
		return []
	return value
