extends RefCounted
## A small picture of each thing the guild can own (L6; VIS-5), 16 art pixels
## square: its drawing from item_pictures.json, painted in code and outlined.
## Each comes in three looks by wear (ARM-6): worn things are duller and
## nicked, fine things a touch brighter, with a glint. Every item and every
## furnishing has a drawing of its own (a test fails if one has none); a
## piece a plot's band brings back has the plot find's, and anything else is
## drawn as a crate.

const Pixel := preload("res://ui/art/pixel.gd")
const P := preload("res://ui/art/palette.gd")

const SIZE := 16
## The drawings: "pictures" by id, "plot_find" and "fallback", each {"key",
## "rows"} with its colours by their names in the palette.
const DRAWINGS := "res://ui/art/item_pictures.json"
## Where a worn thing is nicked: on its painted pixel nearest each of these.
const NICKS := [Vector2i(5, 6), Vector2i(10, 9), Vector2i(7, 11)]

static var _drawings: Dictionary = {}
static var _cache: Dictionary = {}


## Whether a thing has a drawing of its own: every item, furnishing and
## reagent, and any piece a plot's band brings back.
static func has_picture(item_id: String) -> bool:
	return pictures().has(item_id) or item_id.begins_with(PlotContent.LOOT_PREFIX)


## The picture of a thing in the state it is in: "worn", "sound" or "fine".
static func picture(item_id: String, wear: String = "sound") -> Texture2D:
	var key := "%s|%s" % [_drawing_id(item_id), wear]
	if not _cache.has(key):
		_cache[key] = Pixel.texture(Pixel.scaled(image(item_id, wear)))
	return _cache[key]


## The picture at art scale, for tests and for drawing outlines.
static func image(item_id: String, wear: String = "sound") -> Image:
	return _drawn(drawing(item_id), wear)


## The drawing a thing is painted from, {"key", "rows"}: its own, the plot
## find's for a piece a plot's band brings back, or the crate.
static func drawing(item_id: String) -> Dictionary:
	if pictures().has(item_id):
		return pictures()[item_id]
	if item_id.begins_with(PlotContent.LOOT_PREFIX):
		return _read()["plot_find"]
	return _read()["fallback"]


## Every thing's own drawing by id, its key's colours read from the palette.
static func pictures() -> Dictionary:
	return _read()["pictures"]


## The drawings, read once, each key's colour names turned to colours. A name
## the palette does not have is left out, so its letter paints nothing (and a
## test fails).
static func _read() -> Dictionary:
	if not _drawings.is_empty():
		return _drawings
	var colours := (P as Script).get_script_constant_map()
	var doc: Variant = JSON.parse_string(FileAccess.get_file_as_string(DRAWINGS))
	var source: Dictionary = doc if doc is Dictionary else {}
	var pictures_by_id := {}
	for item_id: String in source.get("pictures", {}):
		pictures_by_id[item_id] = _coloured(source["pictures"][item_id], colours)
	_drawings = {"pictures": pictures_by_id, "plot_find": _coloured(source.get("plot_find", {}), colours),
		"fallback": _coloured(source.get("fallback", {}), colours)}
	return _drawings


static func _coloured(entry: Dictionary, colours: Dictionary) -> Dictionary:
	var key := {}
	var names: Dictionary = entry.get("key", {})
	for letter: String in names:
		if colours.get(str(names[letter])) is Color:
			key[letter] = colours[str(names[letter])]
	return {"key": key, "rows": entry.get("rows", [])}


## The name a picture is kept under: every plot find shares one, and so does
## everything drawn as the crate.
static func _drawing_id(item_id: String) -> String:
	if pictures().has(item_id):
		return item_id
	if item_id.begins_with(PlotContent.LOOT_PREFIX):
		return PlotContent.LOOT_PREFIX
	return ""


## A drawing painted in one of the three looks, outline included. Every colour
## of a worn thing is darkened and greyed, and of a fine one lightened; "#",
## the outline drawn inside a thing, never changes.
static func _drawn(entry: Dictionary, wear: String) -> Image:
	var key := {"#": P.OUTLINE}
	for letter: String in entry["key"]:
		var colour: Color = entry["key"][letter]
		if wear == "worn":
			colour = colour.darkened(0.2).lerp(P.STONE_2, 0.2)
		elif wear == "fine":
			colour = colour.lightened(0.08)
		key[letter] = colour
	var rows: Array = entry["rows"]
	var img := Pixel.blank(SIZE, SIZE)
	Pixel.grid(img, rows, key)
	Pixel.outline(img, P.OUTLINE)
	# The painted pixels, top left first: by x + y, then by y.
	var painted: Array[Vector2i] = []
	for y: int in range(mini(rows.size(), SIZE)):
		var row := str(rows[y])
		for x: int in range(mini(row.length(), SIZE)):
			if row[x] != "." and row[x] != "#":
				painted.append(Vector2i(x, y))
	painted.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return a.x + a.y < b.x + b.y or (a.x + a.y == b.x + b.y and a.y < b.y))
	if painted.is_empty():
		return img
	if wear == "worn":
		# Nicks: the painted pixel nearest each of the three places.
		for at: Vector2i in NICKS:
			var best := painted[0]
			for p: Vector2i in painted:
				if (p - at).length_squared() < (best - at).length_squared():
					best = p
			Pixel.px(img, best.x, best.y, P.OUTLINE)
	elif wear == "fine":
		# A glint on the painted pixel nearest the top left, and its right and lower neighbours.
		var first := painted[0]
		for offset: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1)]:
			if painted.has(first + offset):
				Pixel.px(img, first.x + offset.x, first.y + offset.y, Color.WHITE)
	return img
