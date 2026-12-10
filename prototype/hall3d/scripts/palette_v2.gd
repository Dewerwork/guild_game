@tool
extends RefCounted
## Palette v2, read from the art style guide's own file
## (art/palette/guild_palette_v2.gpl) so its colours are never typed out a
## second time. Everything in the 3D hall takes its colours from here by name:
## the placeholders' materials, the lights, and the style filter's palette lock.
##
## Names follow the file: a ramp's name and its step, darkest first, such as
## wood_0 to wood_5. outline is the line colour.

const PATH := "res://art/palette/guild_palette_v2.gpl"

## The colour a name that is not in the palette comes out as, so a typing
## mistake shows up loudly in the editor (the palette lock then snaps it).
const MISSING := Color(1.0, 0.0, 1.0)

## Path -> {"names": PackedStringArray, "colours": PackedColorArray}.
static var _cache := {}


## The palette in the file at `path`, in the file's order.
static func read(path: String = PATH) -> Dictionary:
	if _cache.has(path):
		return _cache[path]
	var names := PackedStringArray()
	var colours := PackedColorArray()
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		push_error("Hall 3D: cannot read the palette at %s" % path)
	for line: String in text.split("\n"):
		var row := line.strip_edges()
		if row.is_empty() or row.begins_with("#") or row.begins_with("GIMP") or row.contains(":"):
			continue
		var fields := row.replace("\t", " ").split(" ", false)
		if fields.size() < 4 or not (fields[0].is_valid_int() and fields[1].is_valid_int() and fields[2].is_valid_int()):
			continue
		colours.append(Color8(int(fields[0]), int(fields[1]), int(fields[2])))
		names.append(fields[3])
	var palette := {"names": names, "colours": colours}
	_cache[path] = palette
	return palette


## Forgets what was read, so the next call reads the file again.
static func reload() -> void:
	_cache.clear()


static func colour(colour_name: String, path: String = PATH) -> Color:
	var palette := read(path)
	var at := (palette["names"] as PackedStringArray).find(colour_name)
	if at < 0:
		push_error("Hall 3D: %s is not a colour in palette v2" % colour_name)
		return MISSING
	return (palette["colours"] as PackedColorArray)[at]


static func has(colour_name: String, path: String = PATH) -> bool:
	return (read(path)["names"] as PackedStringArray).has(colour_name)


static func names(path: String = PATH) -> PackedStringArray:
	return read(path)["names"]


## The ramp a colour belongs to: wood for wood_3, skin1 for skin1_main,
## hair_black for hair_black_2.
static func ramp_of(colour_name: String) -> String:
	var cut := colour_name.rfind("_")
	return colour_name if cut < 0 else colour_name.substr(0, cut)


## Every colour, with those in `excluded_ramps` left out: the set the palette
## lock snaps to.
static func lock_set(excluded_ramps: PackedStringArray = PackedStringArray(), path: String = PATH) -> Dictionary:
	var palette := read(path)
	var out_names := PackedStringArray()
	var out_colours := PackedColorArray()
	for i: int in (palette["names"] as PackedStringArray).size():
		var colour_name: String = palette["names"][i]
		if excluded_ramps.has(ramp_of(colour_name)):
			continue
		out_names.append(colour_name)
		out_colours.append(palette["colours"][i])
	return {"names": out_names, "colours": out_colours}


## A colour in OKLab, where the distance between two colours follows how
## different they look. The palette lock compares colours this way.
static func to_oklab(c: Color) -> Vector3:
	var r := _linear(c.r)
	var g := _linear(c.g)
	var b := _linear(c.b)
	var l := pow(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b, 1.0 / 3.0)
	var m := pow(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b, 1.0 / 3.0)
	var s := pow(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b, 1.0 / 3.0)
	return Vector3(
		0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
		1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
		0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s)


static func _linear(v: float) -> float:
	return v / 12.92 if v <= 0.04045 else pow((v + 0.055) / 1.055, 2.4)
