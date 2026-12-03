extends RefCounted
## Art for the talk view (UXD-5), painted in code at art size: the hall wall
## seen close behind the counter, the counter top in front of whoever stands
## there, and the clipboard the clerk carries in a room.

const Pixel := preload("res://ui/art/pixel.gd")
const P := preload("res://ui/art/palette.gd")
const Picture := preload("res://ui/picture.gd")

static var _cache: Dictionary = {}


static func _kept(key: String, painter: Callable) -> Texture2D:
	if not _cache.has(key):
		_cache[key] = Pixel.texture(painter.call())
	return _cache[key]


## The hall's wall, close: plaster between timber posts over a wainscot, a
## sconce, and a strip of the ceiling's beam. `w` by `h` art pixels.
static func wall(w: int, h: int) -> Texture2D:
	return _kept("wall:%d:%d" % [w, h], func() -> Image:
		var rng := RandomNumberGenerator.new()
		rng.seed = 7741
		var img := Pixel.blank(w, h)
		var rail := h - 150
		Pixel.rect(img, 0, 0, w, rail, P.PLASTER_2)
		Pixel.speckle(img, 0, 0, w, rail, [P.PLASTER_2, P.PLASTER_1, P.PLASTER_3], rng, [10.0, 1.5, 1.0])
		Pixel.dither(img, 0, 0, w, 10, P.PLASTER_0, P.PLASTER_1)
		Pixel.dither(img, 0, 10, w, 8, P.PLASTER_1, P.PLASTER_2)
		# The beam under the ceiling.
		Pixel.rect(img, 0, 0, w, 14, P.WOOD_2)
		Pixel.hline(img, 0, 13, w, P.WOOD_0)
		Pixel.hline(img, 0, 1, w, P.WOOD_3)
		# Timber posts, wide because they are near.
		for x: int in [18, w - 42]:
			Pixel.rect(img, x, 14, 24, rail - 14, P.WOOD_2)
			Pixel.rect(img, x, 14, 3, rail - 14, P.WOOD_3)
			Pixel.rect(img, x + 21, 14, 3, rail - 14, P.WOOD_1)
			for i: int in range(18):
				Pixel.vline(img, x + rng.randi_range(4, 19), rng.randi_range(18, rail - 40), rng.randi_range(10, 34), P.WOOD_1)
		# Wainscot: a rail, then upright boards.
		Pixel.rect(img, 0, rail, w, h - rail, P.WOOD_3)
		for x: int in range(0, w, 22):
			Pixel.rect(img, x, rail + 8, 2, h - rail - 8, P.WOOD_2)
			Pixel.rect(img, x + 2, rail + 8, 2, h - rail - 8, P.WOOD_4)
		Pixel.rect(img, 0, rail, w, 6, P.WOOD_5)
		Pixel.rect(img, 0, rail + 6, w, 2, P.WOOD_1)
		# A sconce on each post.
		for x: int in [30, w - 30]:
			Pixel.rect(img, x - 6, 120, 12, 4, P.IRON_1)
			Pixel.rect(img, x - 2, 124, 4, 10, P.IRON_0)
			Pixel.rect(img, x - 3, 104, 6, 16, P.CREAM_1)
			Pixel.ellipse(img, x, 98.0, 3.0, 5.0, P.FIRE_2)
			Pixel.ellipse(img, x, 99.0, 1.5, 3.0, P.FIRE_4)
		return img)


## The counter top across the foot of the left half, drawn in front of the
## person: its edge, then its face.
static func counter(w: int, h: int) -> Texture2D:
	return _kept("counter:%d:%d" % [w, h], func() -> Image:
		var rng := RandomNumberGenerator.new()
		rng.seed = 7742
		var img := Pixel.blank(w, h)
		Pixel.rect(img, 0, 0, w, h, P.WOOD_4)
		Pixel.rect(img, 0, 0, w, 2, P.WOOD_0)
		Pixel.rect(img, 0, 2, w, 5, P.WOOD_6)
		Pixel.rect(img, 0, 7, w, 2, P.WOOD_5)
		Pixel.rect(img, 0, 9, w, 2, P.WOOD_2)
		for i: int in range(w * h / 60):
			Pixel.hline(img, rng.randi_range(0, w - 1), rng.randi_range(13, h - 2), rng.randi_range(8, 30),
				P.WOOD_3 if rng.randf() < 0.7 else P.WOOD_5)
		for x: int in range(44, w, 88):
			Pixel.vline(img, x, 11, h - 11, P.WOOD_2)
		return img)


## The clipboard carried in a room: a board with a brass clip at its head
## and a cord for the seal at its foot.
static func clipboard(w: int, h: int) -> Texture2D:
	return _kept("clip:%d:%d" % [w, h], func() -> Image:
		var img := Pixel.blank(w, h)
		Pixel.blend_rect(img, 3, 4, w - 3, h - 4, Color(0, 0, 0, 0.3))
		Pixel.rect(img, 0, 0, w - 3, h - 4, P.WOOD_3)
		Pixel.frame(img, 0, 0, w - 3, h - 4, P.WOOD_0)
		Pixel.rect(img, 1, 1, w - 5, 2, P.WOOD_5)
		for y: int in range(14, h - 8, 13):
			Pixel.hline(img, 2, y, w - 7, P.WOOD_2)
		var mid := (w - 3) / 2
		Pixel.rect(img, mid - 22, 0, 44, 9, P.BRASS_1)
		Pixel.rect(img, mid - 22, 0, 44, 2, P.BRASS_2)
		Pixel.frame(img, mid - 22, 0, 44, 9, P.BRASS_0)
		Pixel.rect(img, mid - 5, 2, 10, 4, P.IRON_0)
		return img)
