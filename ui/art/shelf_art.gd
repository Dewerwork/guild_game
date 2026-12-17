extends RefCounted
## The shelf under the desk (FIL-1), painted in code in the hall's palette:
## the inside of the cupboard, a shelf board, a folder standing on a shelf
## with a name tab, and the drawer at the bottom (which opens in L3). Each is
## painted at art size and shown at Pixel.SCALE. The same inputs always paint
## the same picture.

const Pixel := preload("res://ui/art/pixel.gd")
const P := preload("res://ui/art/palette.gd")

const FOLDER := Color("d9c08c")
const FOLDER_SHADE := Color("b89c64")
const FOLDER_EDGE := Color("7d6238")
const TAB := Color("efe4c9")

static var _cache: Dictionary = {}


static func _kept(key: String, painter: Callable) -> Texture2D:
	if not _cache.has(key):
		_cache[key] = Pixel.texture(Pixel.scaled(painter.call()))
	return _cache[key]


## The inside of the cupboard under the desk: dark boards, with the desk's
## underside along the top (Moves.UNDERSIDE). w and h are art pixels.
static func cupboard(w: int, h: int) -> Texture2D:
	return _kept("cupboard_%d_%d" % [w, h], func() -> Image:
		var img := Pixel.blank(w, h)
		# Dark grain first, then upright boards at the back.
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		Pixel.speckle(img, 0, 0, w, h, [P.WOOD_1, P.WOOD_0, P.WOOD_2.darkened(0.2)], rng, [0.9, 0.05, 0.05])
		var board := 22
		for x: int in range(0, w, board):
			Pixel.vline(img, x, 0, h, P.WOOD_0)
			Pixel.vline(img, x + 1, 0, h, P.WOOD_2.darkened(0.25))
		# The underside of the desk top, 12 rows deep: its boards end on, and
		# the front edge the desk's own front edge becomes in a tilt.
		Pixel.rect(img, 0, 0, w, 12, P.WOOD_2)
		for x: int in range(9, w, 37):
			Pixel.vline(img, x, 0, 10, P.WOOD_1)
		Pixel.hline(img, 0, 9, w, P.WOOD_4)
		Pixel.hline(img, 0, 10, w, P.WOOD_3)
		Pixel.hline(img, 0, 11, w, P.WOOD_0)
		Pixel.blend_rect(img, 0, 12, w, 4, Color(0, 0, 0, 0.35))
		return img)


## A shelf board with its front edge lit.
static func shelf_board(w: int) -> Texture2D:
	return _kept("shelf_%d" % w, func() -> Image:
		var img := Pixel.blank(w, 5)
		Pixel.rect(img, 0, 0, w, 5, P.WOOD_4)
		Pixel.hline(img, 0, 0, w, P.WOOD_5)
		Pixel.hline(img, 0, 4, w, P.WOOD_2)
		return img)


## A folder standing on the shelf: a manila cover with a pale tab along the
## top where the name is written. `shade` varies the cover a little by file.
static func folder(w: int, h: int, shade: int = 0) -> Texture2D:
	return _kept("folder_%d_%d_%d" % [w, h, shade], func() -> Image:
		var img := Pixel.blank(w, h)
		var cover := FOLDER.darkened(0.05 * (shade % 3))
		Pixel.blend_rect(img, 1, 1, w - 1, h - 1, Color(0, 0, 0, 0.3))
		Pixel.rect(img, 0, 3, w - 1, h - 4, cover)
		Pixel.vline(img, w - 2, 3, h - 4, FOLDER_SHADE)
		Pixel.frame(img, 0, 3, w - 1, h - 4, FOLDER_EDGE)
		# The tab, where the name is written.
		Pixel.rect(img, 2, 0, w - 5, 9, TAB)
		Pixel.frame(img, 2, 0, w - 5, 9, FOLDER_EDGE)
		# Papers peeking out at the top.
		Pixel.hline(img, 3, 10, w - 7, Color("f4ecd6"))
		return img)


## The drawer at the bottom of the cupboard, shut, with a brass pull.
static func drawer(w: int, h: int) -> Texture2D:
	return _kept("drawer_%d_%d" % [w, h], func() -> Image:
		var img := Pixel.blank(w, h)
		Pixel.rect(img, 0, 0, w, h, P.WOOD_3)
		Pixel.frame(img, 0, 0, w, h, P.WOOD_0)
		Pixel.hline(img, 1, 1, w - 2, P.WOOD_4)
		var cx := w / 2
		Pixel.rect(img, cx - 6, h / 2 - 1, 12, 3, P.BRASS_1)
		Pixel.hline(img, cx - 6, h / 2 - 1, 12, P.BRASS_2)
		Pixel.hline(img, cx - 6, h / 2 + 1, 12, P.BRASS_0)
		return img)
