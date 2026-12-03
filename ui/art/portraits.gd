extends RefCounted
## Talk portraits (UXD-14): the person the clerk is talking to, seen close.
##
## A drawn portrait is loaded from res://art/portraits/<id>.png (128 by 160
## art pixels) when there is one; an optional <id>.json beside it gives
## {"bust": [x, y, 64, 64]}, the square cut for a file and for side figures,
## and {"head": [x, y]}, where a bandage is drawn over it. With no file, a
## stand-in is built from the hall figure, so every character has a face
## from the first day: the sprite's top rows scaled up by a whole number.

const Figures := preload("res://ui/art/figures.gd")
const Pixel := preload("res://ui/art/pixel.gd")
const P := preload("res://ui/art/palette.gd")

## Art pixels.
const SIZE := Vector2i(128, 160)
const BUST := Vector2i(64, 64)
const FOLDER := "res://art/portraits/"
## Where the bust is cut from a portrait with no json.
const DEFAULT_BUST := Rect2i(32, 8, 64, 64)
## How many of the sprite's rows a stand-in shows, from the top.
const STAND_IN_ROWS := 40

## Where drawn portraits are looked for. Tests point it at their fixtures.
static var folder: String = FOLDER:
	set(value):
		folder = value
		_cache.clear()

static var _cache: Dictionary = {}


## Whether a drawn portrait exists for this id.
static func has_drawn(id: String) -> bool:
	return not id.is_empty() and (ResourceLoader.exists(folder + id + ".png") or FileAccess.file_exists(folder + id + ".png"))


## The portrait for the talk view, SIZE big. `figure` is the hall figure a
## stand-in is built from (a class, or a townsperson).
static func talk(id: String, look: int, condition: String = "Healthy", figure: String = "") -> Texture2D:
	var key := "talk:%s:%d:%s:%s" % [id, look, condition, figure]
	if not _cache.has(key):
		_cache[key] = Pixel.texture(talk_image(id, look, condition, figure))
	return _cache[key]


## The square head-and-shoulders cut, BUST big: for files and side figures.
static func bust(id: String, look: int, condition: String = "Healthy", figure: String = "") -> Texture2D:
	var key := "bust:%s:%d:%s:%s" % [id, look, condition, figure]
	if not _cache.has(key):
		var whole := talk_image(id, look, condition, figure)
		var cut := DEFAULT_BUST
		var notes := _notes(id)
		var given: Array = notes.get("bust", [])
		if given.size() == 4:
			cut = Rect2i(int(given[0]), int(given[1]), int(given[2]), int(given[3]))
		elif not has_drawn(id):
			cut = _stand_in_bust()
		var image := whole.get_region(cut.intersection(Rect2i(Vector2i.ZERO, SIZE)))
		if image.get_size() != BUST:
			image.resize(BUST.x, BUST.y, Image.INTERPOLATE_NEAREST)
		_cache[key] = Pixel.texture(image)
	return _cache[key]


static func talk_image(id: String, look: int, condition: String, figure: String) -> Image:
	if has_drawn(id):
		var drawn := _drawn(id)
		if drawn.get_format() != Image.FORMAT_RGBA8:
			drawn.convert(Image.FORMAT_RGBA8)
		if drawn.get_size() != SIZE:
			drawn.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_NEAREST)
		var head: Array = _notes(id).get("head", [])
		if head.size() == 2 and condition in ["Badly hurt", "head_bandage"]:
			# A bandage round the head, over a drawn portrait.
			Pixel.rect(drawn, int(head[0]) - 20, int(head[1]), 40, 6, Color(0.93, 0.91, 0.86))
		return drawn
	return _stand_in(figure if not figure.is_empty() else "Fighter", look, condition)


## The drawn file as an image: imported with the game, or read as it lies.
static func _drawn(id: String) -> Image:
	var path := folder + id + ".png"
	if ResourceLoader.exists(path):
		var texture := load(path) as Texture2D
		if texture != null:
			return texture.get_image()
	return Image.load_from_file(ProjectSettings.globalize_path(path))


## The hall figure's top rows, scaled by a whole number to fit the frame,
## centred at the foot, on transparency.
static func _stand_in(figure: String, look: int, condition: String) -> Image:
	var sprite := Figures.image(figure, look, condition)
	var rows := mini(STAND_IN_ROWS, sprite.get_height())
	var top := sprite.get_region(Rect2i(0, 0, sprite.get_width(), rows))
	var factor := maxi(1, mini(SIZE.x / top.get_width(), SIZE.y / top.get_height()))
	top.resize(top.get_width() * factor, top.get_height() * factor, Image.INTERPOLATE_NEAREST)
	var out := Pixel.blank(SIZE.x, SIZE.y)
	out.blit_rect(top, Rect2i(Vector2i.ZERO, top.get_size()), Vector2i((SIZE.x - top.get_width()) / 2, SIZE.y - top.get_height()))
	return out


## Where a stand-in's head and shoulders are: the top of the scaled sprite.
static func _stand_in_bust() -> Rect2i:
	var factor := maxi(1, mini(SIZE.x / Figures.WIDTH, SIZE.y / mini(STAND_IN_ROWS, Figures.HEIGHT)))
	var height := mini(STAND_IN_ROWS, Figures.HEIGHT) * factor
	var side := mini(Figures.WIDTH * factor, 16 * factor)
	return Rect2i((SIZE.x - side) / 2, SIZE.y - height, side, side)


static func _notes(id: String) -> Dictionary:
	var path := folder + id + ".json"
	if id.is_empty() or not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}
