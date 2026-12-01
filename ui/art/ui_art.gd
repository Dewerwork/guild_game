extends RefCounted
## Pixel-art pieces for the interface: the frames the desk panels sit in, the
## icons in the top bar, tick boxes, and the pins that hold notes to the board.
## Each is painted once and kept.

const Pixel := preload("res://ui/art/pixel.gd")
const P := preload("res://ui/art/palette.gd")

static var _cache: Dictionary = {}


static func _kept(key: String, painter: Callable) -> Texture2D:
	if not _cache.has(key):
		_cache[key] = Pixel.texture(painter.call())
	return _cache[key]


## A nine-patch style from an art-size image. `margin` is in art pixels.
static func nine_patch(texture: Texture2D, margin: int, content: Vector4, tile: bool = false) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = texture
	box.set_texture_margin_all(margin * Pixel.SCALE)
	box.content_margin_left = content.x
	box.content_margin_top = content.y
	box.content_margin_right = content.z
	box.content_margin_bottom = content.w
	if tile:
		box.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
		box.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	return box


# --- Frames --------------------------------------------------------------------


## The wooden in-tray new slips land in.
static func tray() -> Texture2D:
	return _kept("tray", func() -> Image:
		var img := Pixel.blank(24, 24)
		img.fill(P.WOOD_4)
		Pixel.frame(img, 0, 0, 24, 24, P.WOOD_0)
		Pixel.hline(img, 1, 1, 22, P.WOOD_6)
		Pixel.vline(img, 1, 1, 22, P.WOOD_5)
		Pixel.hline(img, 1, 22, 22, P.WOOD_2)
		Pixel.vline(img, 22, 1, 22, P.WOOD_2)
		# The floor of the tray, in shadow under the rim.
		Pixel.rect(img, 5, 5, 14, 14, P.WOOD_1)
		Pixel.frame(img, 4, 4, 16, 16, P.WOOD_0)
		Pixel.hline(img, 5, 5, 14, P.WOOD_0)
		Pixel.vline(img, 5, 5, 14, P.WOOD_0)
		Pixel.hline(img, 4, 20, 16, P.WOOD_5)
		Pixel.vline(img, 20, 4, 17, P.WOOD_5)
		return Pixel.scaled(img))


## A leather-bound ledger page: a dark red cover showing round cream paper.
static func ledger() -> Texture2D:
	return _kept("ledger", func() -> Image:
		var img := Pixel.blank(24, 24)
		img.fill(P.RED_0)
		Pixel.frame(img, 0, 0, 24, 24, P.OUTLINE)
		Pixel.hline(img, 1, 1, 22, P.RED_1)
		Pixel.vline(img, 1, 1, 22, P.RED_1)
		# Gilt corners.
		for c: Vector2i in [Vector2i(2, 2), Vector2i(19, 2), Vector2i(2, 19), Vector2i(19, 19)]:
			Pixel.rect(img, c.x, c.y, 3, 3, P.BRASS_0)
			Pixel.px(img, c.x + 1, c.y + 1, P.BRASS_2)
		# The page.
		Pixel.rect(img, 4, 4, 16, 16, Color("efe4c9"))
		Pixel.hline(img, 4, 4, 16, Color("d8c9a6"))
		Pixel.vline(img, 4, 4, 16, Color("d8c9a6"))
		Pixel.hline(img, 4, 19, 16, Color("cbb98f"))
		Pixel.vline(img, 19, 4, 16, Color("cbb98f"))
		return Pixel.scaled(img))


## A notepad with a stitched binding along the top.
static func notepad() -> Texture2D:
	return _kept("notepad", func() -> Image:
		var img := Pixel.blank(18, 24)
		img.fill(Color("f2e9d3"))
		Pixel.rect(img, 0, 0, 18, 7, P.LEATHER_1)
		Pixel.hline(img, 0, 0, 18, P.LEATHER_2)
		Pixel.hline(img, 0, 6, 18, P.LEATHER_0)
		for x: int in range(1, 18, 3):
			Pixel.px(img, x, 3, P.CREAM_0)
		Pixel.hline(img, 0, 7, 18, Color("cdbf9f"))
		Pixel.vline(img, 17, 7, 17, Color("d6c8a6"))
		Pixel.hline(img, 0, 23, 18, Color("cdbf9f"))
		return Pixel.scaled(img))


# --- Small things ----------------------------------------------------------------


## A candle for a time slot: lit while the slot is left, a cold stub once used.
static func candle(lit: bool) -> Texture2D:
	return _kept("candle_%s" % lit, func() -> Image:
		var img := Pixel.blank(5, 10)
		if lit:
			Pixel.rect(img, 1, 3, 3, 6, P.CREAM_2)
			Pixel.vline(img, 3, 3, 6, P.CREAM_1)
			Pixel.px(img, 2, 2, P.WOOD_0)
			Pixel.px(img, 2, 1, P.FIRE_3)
			Pixel.px(img, 2, 0, P.FIRE_4)
			Pixel.px(img, 1, 1, P.FIRE_2)
		else:
			Pixel.rect(img, 1, 7, 3, 2, P.CREAM_0)
			Pixel.px(img, 2, 6, P.WOOD_0)
			Pixel.px(img, 2, 4, P.GREY_2)
			Pixel.px(img, 1, 2, P.GREY_1)
		Pixel.rect(img, 0, 9, 5, 1, P.BRASS_0)
		return Pixel.scaled(img))


static func icon(which: String) -> Texture2D:
	return _kept("icon_" + which, func() -> Image:
		var img := Pixel.blank(9, 9)
		match which:
			"calendar":
				Pixel.rect(img, 0, 1, 9, 8, P.CREAM_2)
				Pixel.rect(img, 0, 1, 9, 2, P.RED_1)
				Pixel.px(img, 2, 0, P.IRON_1)
				Pixel.px(img, 6, 0, P.IRON_1)
				for y: int in [4, 6]:
					for x: int in [1, 3, 5, 7]:
						Pixel.px(img, x, y, P.INK_PIXEL)
				Pixel.frame(img, 0, 1, 9, 8, P.OUTLINE)
			"chest":
				Pixel.rect(img, 0, 3, 9, 6, P.WOOD_4)
				Pixel.rect(img, 0, 1, 9, 3, P.WOOD_5)
				Pixel.hline(img, 0, 3, 9, P.BRASS_1)
				Pixel.vline(img, 4, 1, 8, P.BRASS_1)
				Pixel.px(img, 4, 4, P.BRASS_2)
				Pixel.frame(img, 0, 1, 9, 8, P.OUTLINE)
			"purse":
				Pixel.ellipse(img, 4.5, 5.5, 4.0, 3.5, P.LEATHER_2)
				Pixel.rect(img, 3, 1, 3, 2, P.LEATHER_2)
				Pixel.hline(img, 2, 3, 5, P.BRASS_1)
				Pixel.px(img, 3, 5, P.LEATHER_1)
				Pixel.px(img, 2, 4, Color("9a6a40"))
			"quota":
				Pixel.rect(img, 1, 0, 7, 9, P.CREAM_2)
				Pixel.frame(img, 1, 0, 7, 9, P.OUTLINE)
				for i: int in range(3):
					Pixel.px(img, 2 + i, 4 + i, P.RED_1)
				for i: int in range(3):
					Pixel.px(img, 5 + i, 5 - i, P.RED_1)
			"moon":
				Pixel.ellipse(img, 4.5, 4.5, 4.0, 4.0, P.CREAM_2)
				Pixel.ellipse(img, 6.0, 3.5, 3.5, 3.5, Color(0, 0, 0, 0))
				Pixel.px(img, 2, 4, P.CREAM_0)
		return Pixel.scaled(img))


## A red-headed drawing pin for notes on the board.
static func pin() -> Texture2D:
	return _kept("pin", func() -> Image:
		var img := Pixel.blank(5, 5)
		Pixel.ellipse(img, 2.5, 2.0, 2.5, 2.0, P.RED_1)
		Pixel.px(img, 1, 1, P.RED_2)
		Pixel.px(img, 2, 4, P.STEEL_0)
		Pixel.px(img, 3, 3, P.RED_0)
		return Pixel.scaled(img))


## A drawing pin in one of the tin's five colours (BRD-8).
static func pin_coloured(colour: int) -> Texture2D:
	var heads := [[P.RED_1, P.RED_2, P.RED_0], [Color("2f5d8a"), Color("5a8bbd"), Color("1d3a57")],
		[Color("3f7a3a"), Color("6aa860"), Color("244a22")], [P.BRASS_1, P.BRASS_2, P.BRASS_0],
		[Color("e8e2d4"), Color("ffffff"), Color("a8a090")]]
	var head: Array = heads[clampi(colour, 0, heads.size() - 1)]
	return _kept("pin_%d" % colour, func() -> Image:
		var img := Pixel.blank(5, 5)
		Pixel.ellipse(img, 2.5, 2.0, 2.5, 2.0, head[0])
		Pixel.px(img, 1, 1, head[1])
		Pixel.px(img, 2, 4, P.STEEL_0)
		Pixel.px(img, 3, 3, head[2])
		return Pixel.scaled(img))


## A tick box drawn in ink, empty or crossed.
static func tick_box(ticked: bool, faded: bool = false) -> Texture2D:
	return _kept("tick_%s_%s" % [ticked, faded], func() -> Image:
		var img := Pixel.blank(7, 7)
		var ink := Color(P.INK_PIXEL, 0.4 if faded else 1.0)
		Pixel.rect(img, 0, 0, 7, 7, Color(1, 1, 1, 0.35))
		Pixel.frame(img, 0, 0, 7, 7, ink)
		if ticked:
			for i: int in range(5):
				Pixel.px(img, 1 + i, 1 + i, P.RED_1)
				Pixel.px(img, 5 - i, 1 + i, P.RED_1)
		return Pixel.scaled(img, 2))


## A small down-pointing arrow under a speech bubble.
static func bubble_tail() -> Texture2D:
	return _kept("tail", func() -> Image:
		var img := Pixel.blank(7, 5)
		for i: int in range(4):
			Pixel.hline(img, i, i, 7 - i * 2, Color("efe4c9"))
			Pixel.px(img, i, i, P.OUTLINE)
			Pixel.px(img, 6 - i, i, P.OUTLINE)
		Pixel.px(img, 3, 4, P.OUTLINE)
		return Pixel.scaled(img))
