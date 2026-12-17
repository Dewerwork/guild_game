extends RefCounted
## The lever, the hatch and the kits, painted in code in the hall's palette
## (desk build brief DS5; desk redesign DR-26 to DR-30): the brass plate of
## the lever and its handle, the hatch in its brass ring, and the reading
## kit's felt mat, its glass, its jars of reagents and the empty place of the
## book of enchantments; the alchemy kit's four tools, the heaps in their
## dishes and the materials' tray (K10). Each is painted at art size and shown at
## Pixel.SCALE; the same inputs always paint the same picture. Nothing here
## carries printed words: the stops are engraved with a letter each (DB-9).

const Pixel := preload("res://ui/art/pixel.gd")
const P := preload("res://ui/art/palette.gd")
const Runes := preload("res://ui/art/runes.gd")

## The lever's plate, in art pixels.
const PLATE := Vector2i(24, 76)
## Where each stop's notch is on the plate, in art rows, farthest first.
const NOTCHES := {"alchemy": 12, "reading": 36, "desk": 60}
## The slot the handle runs in, in art columns.
const SLOT_X := 7
const SLOT_W := 3
const HANDLE := Vector2i(16, 12)
const HATCH := Vector2i(56, 46)
const MAT := Vector2i(112, 100)
const GLASS_PARKED := Vector2i(30, 70)
const LENS := Vector2i(158, 48)
const JAR := Vector2i(18, 26)
const BOOK_PLACE := Vector2i(72, 110)
## The book of enchantments lying closed in its place (DS7).
const BOOK := Vector2i(60, 98)
const BOOK_IN_PLACE := Vector2i(6, 5)
## The most measures a jar shows by how full it is.
const JAR_LEVELS := 5

## The engraved letters under each stop, three art pixels by five.
const LETTERS := {
	"desk": ["XX.", "X.X", "X.X", "X.X", "XX."],
	"reading": ["XX.", "X.X", "XX.", "X.X", "X.X"],
	"alchemy": [".X.", "X.X", "XXX", "X.X", "X.X"],
}

static var _cache: Dictionary = {}


static func _kept(key: String, painter: Callable) -> Texture2D:
	if not _cache.has(key):
		_cache[key] = Pixel.texture(Pixel.scaled(painter.call()))
	return _cache[key]


## The lever's brass plate (DR-27): a slot down its middle with a notch for
## each stop, and a letter engraved beside each, D, R and A (DB-9).
static func lever_plate() -> Texture2D:
	return _kept("lever_plate", func() -> Image:
		var img := Pixel.blank(PLATE.x, PLATE.y)
		var w := PLATE.x - 1
		var h := PLATE.y - 1
		Pixel.blend_rect(img, 1, 1, w, h, Color(0, 0, 0, 0.3))
		Pixel.rect(img, 0, 0, w, h, P.BRASS_1)
		Pixel.hline(img, 1, 1, w - 2, P.BRASS_2)
		Pixel.vline(img, 1, 1, h - 2, P.BRASS_2)
		Pixel.frame(img, 0, 0, w, h, P.BRASS_0)
		for corner: Vector2i in [Vector2i(3, 3), Vector2i(w - 4, 3), Vector2i(3, h - 4), Vector2i(w - 4, h - 4)]:
			Pixel.px(img, corner.x, corner.y, P.IRON_1)
		Pixel.rect(img, SLOT_X, 8, SLOT_W, h - 15, P.IRON_0)
		Pixel.vline(img, SLOT_X + SLOT_W, 8, h - 15, P.BRASS_2)
		for stop: String in NOTCHES:
			var y: int = NOTCHES[stop]
			Pixel.rect(img, SLOT_X - 2, y - 1, SLOT_W + 4, 3, P.IRON_0)
			var rows: Array = LETTERS[stop]
			for row: int in range(rows.size()):
				var line := str(rows[row])
				for col: int in range(line.length()):
					if line[col] == "X":
						Pixel.px(img, 18 + col, y - 2 + row, P.BRASS_0)
		return img)


## The lever's handle seen from above: a brass knob on an iron bar.
static func lever_handle(held: bool = false) -> Texture2D:
	return _kept("lever_handle_%s" % held, func() -> Image:
		var img := Pixel.blank(HANDLE.x, HANDLE.y)
		Pixel.blend_rect(img, 2, 6, HANDLE.x - 2, 4, Color(0, 0, 0, 0.35 if not held else 0.2))
		Pixel.rect(img, 0, 4, HANDLE.x - 1, 3, P.IRON_1)
		Pixel.hline(img, 0, 4, HANDLE.x - 1, P.IRON_2)
		Pixel.ellipse(img, 7.5, 5.5, 4.6, 4.6, P.BRASS_0)
		Pixel.ellipse(img, 7.5, 5.0, 3.6, 3.6, P.BRASS_1)
		Pixel.ellipse(img, 6.5, 4.0, 1.6, 1.4, P.BRASS_2)
		return img)


## The pin in the notch of a stop whose switch is off (DB-10).
static func pin() -> Texture2D:
	return _kept("lever_pin", func() -> Image:
		var img := Pixel.blank(7, 7)
		Pixel.ellipse(img, 3.0, 3.0, 3.1, 3.1, P.IRON_0)
		Pixel.ellipse(img, 3.0, 3.0, 2.2, 2.2, P.STEEL_1)
		Pixel.px(img, 2, 2, P.STEEL_2)
		return img)


## The hatch in the middle of the desk (DR-28): a panel of the desk's boards
## inside a brass ring, flush; open, the dark well under it.
static func hatch(open: bool) -> Texture2D:
	return _kept("hatch_%s" % open, func() -> Image:
		var img := Pixel.blank(HATCH.x, HATCH.y)
		var w := HATCH.x
		var h := HATCH.y
		if open:
			Pixel.rect(img, 3, 3, w - 6, h - 6, P.WOOD_0)
			for row: int in range(6):
				Pixel.hline(img, 3, 3 + row, w - 6, P.OUTLINE.lerp(P.WOOD_0, row / 6.0))
		else:
			Pixel.rect(img, 3, 3, w - 6, h - 6, P.WOOD_3)
			var y := 3
			while y < h - 3:
				Pixel.hline(img, 3, y, w - 6, P.WOOD_4)
				Pixel.hline(img, 3, mini(y + 10, h - 4), w - 6, P.WOOD_2)
				y += 11
			# The seam down the middle, and a brass ring to lift it by.
			Pixel.vline(img, floori(w / 2.0), 3, h - 6, P.WOOD_1)
			Pixel.ellipse(img, w / 2.0 + 6.0, h / 2.0, 2.2, 2.2, P.BRASS_0)
			Pixel.ellipse(img, w / 2.0 + 6.0, h / 2.0, 1.2, 1.2, P.WOOD_3)
		Pixel.frame(img, 0, 0, w, h, P.BRASS_0)
		Pixel.frame(img, 1, 1, w - 2, h - 2, P.BRASS_1)
		Pixel.frame(img, 2, 2, w - 4, h - 4, P.BRASS_0)
		Pixel.hline(img, 1, 1, w - 2, P.BRASS_2)
		Pixel.vline(img, 1, 1, h - 2, P.BRASS_2)
		return img)


## The reading kit's mat: green felt in a stitched leather edge.
static func mat() -> Texture2D:
	return _kept("mat", func() -> Image:
		var rng := RandomNumberGenerator.new()
		rng.seed = 5101
		var img := Pixel.blank(MAT.x, MAT.y)
		var w := MAT.x - 1
		var h := MAT.y - 1
		Pixel.blend_rect(img, 1, 1, w, h, Color(0, 0, 0, 0.3))
		Pixel.rect(img, 0, 0, w, h, P.LEATHER_1)
		Pixel.frame(img, 0, 0, w, h, P.LEATHER_0)
		Pixel.rect(img, 4, 4, w - 8, h - 8, P.GREEN_1)
		Pixel.speckle(img, 4, 4, w - 8, h - 8, [P.GREEN_1, P.GREEN_0, P.GREEN_2], rng, [0.86, 0.07, 0.07])
		var x := 2
		while x < w - 2:
			Pixel.px(img, x, 2, P.LEATHER_2)
			Pixel.px(img, x, h - 3, P.LEATHER_2)
			x += 3
		var y := 2
		while y < h - 2:
			Pixel.px(img, 2, y, P.LEATHER_2)
			Pixel.px(img, w - 3, y, P.LEATHER_2)
			y += 3
		return img)


## The glass on its arm, swung aside beside the mat.
static func glass_parked() -> Texture2D:
	return _kept("glass_parked", func() -> Image:
		var img := Pixel.blank(GLASS_PARKED.x, GLASS_PARKED.y)
		Pixel.blend_rect(img, 12, 20, 5, 46, Color(0, 0, 0, 0.3))
		Pixel.rect(img, 11, 18, 4, 46, P.BRASS_0)
		Pixel.vline(img, 12, 18, 46, P.BRASS_2)
		Pixel.ellipse(img, 13.0, 63.0, 6.0, 4.0, P.BRASS_0)
		Pixel.ellipse(img, 13.0, 62.5, 4.6, 2.8, P.BRASS_1)
		Pixel.ellipse(img, 14.0, 12.0, 12.0, 11.0, P.BRASS_0)
		Pixel.ellipse(img, 14.0, 12.0, 10.0, 9.0, P.BRASS_1)
		Pixel.ellipse(img, 14.0, 12.0, 8.5, 7.5, Color(P.SKY_1, 1.0))
		Pixel.ellipse(img, 11.0, 9.0, 2.5, 2.0, P.SKY_2)
		return img)


## The glass swung over the mat: a long lens in a brass frame, through which
## the piece's runes show, one beside the next.
static func lens() -> Texture2D:
	return _kept("lens", func() -> Image:
		var img := Pixel.blank(LENS.x, LENS.y)
		var w := LENS.x
		var h := LENS.y
		Pixel.blend_rect(img, 3, 3, w - 4, h - 4, Color(0, 0, 0, 0.3))
		Pixel.rect(img, 1, 0, w - 4, h - 2, P.BRASS_0)
		Pixel.rect(img, 0, 1, w - 2, h - 4, P.BRASS_0)
		Pixel.rect(img, 2, 1, w - 6, h - 4, P.BRASS_1)
		Pixel.hline(img, 2, 1, w - 6, P.BRASS_2)
		Pixel.rect(img, 4, 4, w - 10, h - 10, Color(P.CREAM_2, 1.0))
		Pixel.blend_rect(img, 4, 4, w - 10, h - 10, Color(P.SKY_1, 0.35))
		for streak: int in [10, 14, 70]:
			for i: int in range(5):
				Pixel.blend_px(img, streak + i, 6 + i, Color(1, 1, 1, 0.6))
		Pixel.frame(img, 4, 4, w - 10, h - 10, P.BRASS_0)
		return img)


## A jar of one reagent on the rack: cork, glass, and the measures in store
## filling it from the bottom, in the reagent's colours. `level` is how many
## of JAR_LEVELS bands are full; -1 for a jar whose measures are not counted
## yet (corked, dim).
static func jar(fill: Color, shade: Color, level: int) -> Texture2D:
	return _kept("jar_%s_%s_%d" % [fill.to_html(), shade.to_html(), level], func() -> Image:
		var img := Pixel.blank(JAR.x, JAR.y)
		var w := JAR.x
		var h := JAR.y
		Pixel.blend_rect(img, 3, h - 3, w - 4, 2, Color(0, 0, 0, 0.35))
		Pixel.rect(img, 5, 0, w - 10, 4, P.CORK_1)
		Pixel.hline(img, 5, 0, w - 10, P.CORK_3)
		Pixel.rect(img, 4, 4, w - 8, 2, P.STEEL_1)
		Pixel.rect(img, 2, 6, w - 4, h - 8, Color(P.SKY_2, 0.55))
		var bands := maxi(level, 0)
		var band := floori((h - 10) / float(JAR_LEVELS))
		for i: int in range(bands):
			var y := h - 3 - band * (i + 1)
			Pixel.rect(img, 3, y, w - 6, band, fill)
			Pixel.hline(img, 3, y + band - 1, w - 6, shade)
		Pixel.frame(img, 2, 6, w - 4, h - 8, P.STEEL_0)
		Pixel.vline(img, 4, 8, h - 13, Color(1, 1, 1, 0.7))
		if level < 0:
			Pixel.blend_rect(img, 2, 6, w - 4, h - 8, Color(0, 0, 0, 0.25))
		return img)


## The board the jars stand on.
static func jar_rack(width: int) -> Texture2D:
	return _kept("jar_rack_%d" % width, func() -> Image:
		var img := Pixel.blank(width, 8)
		Pixel.blend_rect(img, 1, 2, width - 1, 6, Color(0, 0, 0, 0.3))
		Pixel.rect(img, 0, 0, width - 1, 6, P.WOOD_3)
		Pixel.hline(img, 0, 0, width - 1, P.WOOD_5)
		Pixel.hline(img, 0, 5, width - 1, P.WOOD_1)
		return img)


## Where the book of enchantments will stand (DR-30a): a book rest on a cloth,
## empty until the book is built (DS7).
static func book_place() -> Texture2D:
	return _kept("book_place", func() -> Image:
		var img := Pixel.blank(BOOK_PLACE.x, BOOK_PLACE.y)
		var w := BOOK_PLACE.x - 1
		var h := BOOK_PLACE.y - 1
		Pixel.blend_rect(img, 1, 1, w, h, Color(0, 0, 0, 0.25))
		Pixel.rect(img, 0, 0, w, h, P.RED_0)
		Pixel.frame(img, 0, 0, w, h, P.OUTLINE)
		Pixel.frame(img, 3, 3, w - 6, h - 6, P.RED_1)
		# The book rest: a sloped board with a lip along the front.
		Pixel.rect(img, 10, 14, w - 20, h - 32, P.WOOD_3)
		Pixel.frame(img, 10, 14, w - 20, h - 32, P.WOOD_1)
		Pixel.rect(img, 8, h - 20, w - 16, 5, P.WOOD_2)
		Pixel.hline(img, 8, h - 20, w - 16, P.WOOD_5)
		return img)


## The book of enchantments lying closed (desk build brief DS7;
## enchantments-book-requirements 3): deep blue cloth, the spine down its
## left with the seven aspect runes stamped in silver, a silver rule round
## the board and the seven runes in a ring on it, and the pages' edge.
static func enchantments_book() -> Texture2D:
	return _kept("enchantments_book", func() -> Image:
		var img := Pixel.blank(BOOK.x, BOOK.y)
		var w := BOOK.x - 3
		var h := BOOK.y - 3
		Pixel.blend_rect(img, 3, 3, w, h, Color(0, 0, 0, 0.3))
		# The pages' edge, showing along the foot and the fore-edge.
		Pixel.rect(img, 3, 2, w - 1, h, P.CREAM_2)
		for y: int in range(5, h + 1, 3):
			Pixel.hline(img, w - 1, y, 3, P.CREAM_0)
		Pixel.frame(img, 3, 2, w - 1, h, P.OUTLINE)
		# The boards, in blue cloth.
		Pixel.rect(img, 0, 0, w - 1, h - 1, P.BLUE_1)
		Pixel.dither(img, 12, 1, w - 14, h - 3, P.BLUE_1, Color(P.BLUE_1.darkened(0.08)))
		Pixel.frame(img, 0, 0, w - 1, h - 1, P.OUTLINE)
		# The spine, with its runes down it.
		Pixel.rect(img, 1, 1, 9, h - 3, P.BLUE_0)
		Pixel.vline(img, 1, 1, h - 3, P.BLUE_2)
		Pixel.vline(img, 10, 1, h - 3, P.OUTLINE)
		var step := (h - 12) / Runes.ASPECTS.size()
		for i: int in Runes.ASPECTS.size():
			_silver_rune(img, Runes.ASPECTS[i], 3, 7 + i * step, 5)
		# The rule round the board, and the ring of runes on it.
		Pixel.frame(img, 14, 4, w - 19, h - 9, P.STEEL_1)
		Pixel.frame(img, 16, 6, w - 23, h - 13, P.STEEL_0)
		var centre := Vector2(14 + (w - 19) / 2.0, h * 0.42)
		for i: int in Runes.ASPECTS.size():
			var at := centre + Vector2.from_angle(-PI / 2.0 + TAU * i / Runes.ASPECTS.size()) * 13.0
			_silver_rune(img, Runes.ASPECTS[i], roundi(at.x) - 2, roundi(at.y) - 2, 5)
		# The title's lines under the ring.
		Pixel.hline(img, int(centre.x) - 10, int(h * 0.72), 21, P.STEEL_2)
		Pixel.hline(img, int(centre.x) - 7, int(h * 0.72) + 3, 15, P.STEEL_1)
		return img)


## A rune stamped in silver, `across` pixels a side, with its shade.
static func _silver_rune(img: Image, rune: String, x: int, y: int, across: int) -> void:
	for at: Vector2i in Runes.pixels(rune, across):
		Pixel.px(img, x + at.x + 1, y + at.y + 1, P.STEEL_0)
	for at: Vector2i in Runes.pixels(rune, across):
		Pixel.px(img, x + at.x, y + at.y, P.STEEL_2)


# --- The alchemy kit (K10) ----------------------------------------------------------

## A tool of the alchemy kit, in art pixels.
const TOOL := Vector2i(48, 48)
## A heap of one stock in a tool's dish, in art pixels.
const HEAP := Vector2i(8, 9)
## The tools the kit can paint, by the name a process's "picture" gives.
const TOOLS: Array[String] = ["mortar", "kettle", "still", "crucible"]


## A tool of the alchemy kit by the drawing a process names (desk redesign
## section 7): the mortar and its pestle, the kettle over its fire, the still
## with its pipe and flask, the crucible in its brazier. Any other name is a
## plain stone slab.
static func tool(picture: String) -> Texture2D:
	return _kept("tool_" + picture, func() -> Image:
		var img := Pixel.blank(TOOL.x, TOOL.y)
		Pixel.blend_rect(img, 6, 43, 36, 3, Color(0, 0, 0, 0.3))
		match picture:
			"mortar":
				_paint_mortar(img)
			"kettle":
				_paint_kettle(img)
			"still":
				_paint_still(img)
			"crucible":
				_paint_crucible(img)
			_:
				Pixel.rect(img, 6, 30, 36, 12, P.STONE_1)
				Pixel.hline(img, 6, 30, 36, P.STONE_2)
		Pixel.outline(img, P.OUTLINE)
		return img)


static func _paint_mortar(img: Image) -> void:
	# The pestle stands in the bowl, leaning to the right.
	for i: int in range(18):
		var x := 27 + floori(i * 0.6)
		var y := 26 - i
		Pixel.rect(img, x, y, 3, 2, P.WOOD_3)
		Pixel.px(img, x, y, P.WOOD_5)
	Pixel.ellipse(img, 38.5, 8.5, 3.0, 3.0, P.WOOD_3)
	Pixel.ellipse(img, 37.5, 7.5, 1.5, 1.5, P.WOOD_5)
	Pixel.rect(img, 15, 39, 18, 4, P.STONE_0)
	Pixel.ellipse(img, 24.0, 29.0, 17.0, 12.0, P.STONE_1)
	Pixel.ellipse(img, 21.0, 27.0, 13.0, 9.0, P.STONE_2)
	Pixel.ellipse(img, 24.0, 22.0, 14.0, 4.0, P.STONE_0)
	Pixel.ellipse(img, 24.0, 22.5, 11.0, 2.5, P.OUTLINE)
	# The pestle again, over the far rim, where it goes into the bowl.
	Pixel.rect(img, 27, 19, 3, 4, P.WOOD_3)
	Pixel.px(img, 27, 19, P.WOOD_5)


static func _paint_kettle(img: Image) -> void:
	# The handle's arc, behind the pot.
	Pixel.ellipse(img, 24.0, 19.0, 15.0, 13.0, P.IRON_0)
	Pixel.ellipse(img, 24.0, 19.0, 13.0, 11.0, Color(0, 0, 0, 0))
	for x: int in [14, 24, 34]:
		Pixel.vline(img, x, 34, 10, P.IRON_0)
	for at: Vector2i in [Vector2i(18, 40), Vector2i(20, 38), Vector2i(28, 39), Vector2i(30, 41), Vector2i(23, 41)]:
		Pixel.rect(img, at.x, at.y, 2, 44 - at.y, P.FIRE_2)
		Pixel.px(img, at.x, at.y, P.FIRE_3)
	Pixel.ellipse(img, 24.0, 28.0, 16.0, 11.0, P.IRON_0)
	Pixel.ellipse(img, 22.0, 26.0, 12.0, 8.0, P.IRON_1)
	Pixel.rect(img, 11, 18, 26, 3, P.IRON_2)
	Pixel.hline(img, 11, 18, 26, P.STEEL_2)
	Pixel.ellipse(img, 24.0, 18.0, 11.0, 2.0, P.OUTLINE)
	Pixel.hline(img, 16, 18, 16, P.GREEN_0)
	for at: Vector2i in [Vector2i(20, 12), Vector2i(21, 9), Vector2i(27, 11), Vector2i(26, 7)]:
		Pixel.blend_px(img, at.x, at.y, Color(P.CREAM_0, 0.7))


static func _paint_still(img: Image) -> void:
	# The pipe from the pot's neck over to the flask, coiling down.
	Pixel.rect(img, 15, 7, 21, 2, P.ORANGE_0)
	Pixel.hline(img, 15, 7, 21, P.ORANGE_2)
	Pixel.rect(img, 34, 9, 2, 18, P.ORANGE_0)
	for y: int in [12, 16, 20]:
		Pixel.rect(img, 31, y, 8, 2, P.ORANGE_1)
	# The fire and the stand under the pot.
	for x: int in [8, 22]:
		Pixel.vline(img, x, 38, 6, P.IRON_0)
	for at: Vector2i in [Vector2i(12, 40), Vector2i(15, 39), Vector2i(18, 41)]:
		Pixel.rect(img, at.x, at.y, 2, 44 - at.y, P.FIRE_2)
		Pixel.px(img, at.x, at.y, P.FIRE_3)
	# The copper pot, its dome and neck.
	Pixel.rect(img, 13, 8, 4, 10, P.ORANGE_1)
	Pixel.ellipse(img, 15.0, 19.0, 6.0, 4.0, P.ORANGE_1)
	Pixel.ellipse(img, 15.0, 30.0, 11.0, 9.0, P.ORANGE_0)
	Pixel.ellipse(img, 13.5, 28.5, 8.0, 6.5, P.ORANGE_1)
	Pixel.ellipse(img, 11.0, 26.0, 2.5, 2.0, P.ORANGE_2)
	# The glass flask the essence drips into.
	Pixel.rect(img, 33, 27, 4, 5, Color(P.SKY_2, 0.8))
	Pixel.ellipse(img, 35.0, 37.0, 7.0, 6.5, Color(P.SKY_1, 0.9))
	Pixel.ellipse(img, 35.0, 39.5, 5.5, 3.5, P.MAGIC_1)
	Pixel.px(img, 32, 34, Color(1, 1, 1, 0.9))


static func _paint_crucible(img: Image) -> void:
	for x: int in [9, 38]:
		Pixel.vline(img, x, 36, 8, P.IRON_0)
	Pixel.ellipse(img, 24.0, 34.0, 18.0, 7.0, P.IRON_0)
	Pixel.ellipse(img, 24.0, 32.0, 16.0, 4.5, P.RED_0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7307
	for y: int in range(28, 37):
		for x: int in range(8, 41):
			var dx := (x + 0.5 - 24.0) / 16.0
			var dy := (y + 0.5 - 32.0) / 4.5
			if dx * dx + dy * dy <= 1.0 and rng.randf() < 0.6:
				Pixel.px(img, x, y, [P.FIRE_1, P.FIRE_3, P.RED_1][rng.randi_range(0, 2)])
	# The clay cup, narrowing to its foot among the coals.
	for y: int in range(14, 31):
		var half := 10 - floori((y - 14) / 4.0)
		Pixel.hline(img, 24 - half, y, half * 2, P.RED_0)
		Pixel.px(img, 24 - half + 1, y, P.ORANGE_0)
	Pixel.ellipse(img, 24.0, 14.5, 10.0, 2.5, P.OUTLINE)
	Pixel.ellipse(img, 24.0, 15.0, 7.0, 1.5, P.FIRE_3)
	for at: Vector2i in [Vector2i(20, 9), Vector2i(26, 7), Vector2i(23, 5)]:
		Pixel.blend_px(img, at.x, at.y, Color(P.FIRE_4, 0.6))


## A heap of a stock in a tool's dish, in the aspect's colours: a saucer,
## with a mound on it while the bench holds any.
static func heap(fill: Color, shade: Color, full: bool) -> Texture2D:
	return _kept("heap_%s_%s_%s" % [fill.to_html(), shade.to_html(), full], func() -> Image:
		var img := Pixel.blank(HEAP.x, HEAP.y)
		Pixel.ellipse(img, 4.0, 7.0, 4.0, 1.6, P.STONE_0)
		Pixel.hline(img, 1, 6, 6, P.STONE_2)
		if full:
			Pixel.ellipse(img, 4.0, 5.0, 3.0, 3.0, fill)
			Pixel.hline(img, 2, 6, 4, shade)
			Pixel.px(img, 3, 3, Color(1, 1, 1, 0.6))
		return img)


## The shallow wooden tray the materials lie in, `width` by `height` art
## pixels: a rim, a floor of boards, its shadow on the desk.
static func material_tray(width: int, height: int) -> Texture2D:
	return _kept("material_tray_%d_%d" % [width, height], func() -> Image:
		var img := Pixel.blank(width, height)
		Pixel.blend_rect(img, 2, 2, width - 2, height - 2, Color(0, 0, 0, 0.3))
		Pixel.rect(img, 0, 0, width - 2, height - 2, P.WOOD_2)
		Pixel.rect(img, 3, 3, width - 8, height - 8, P.WOOD_3)
		for y: int in range(3 + 10, height - 5, 10):
			Pixel.hline(img, 3, y, width - 8, P.WOOD_2)
		Pixel.hline(img, 0, 0, width - 2, P.WOOD_5)
		Pixel.hline(img, 3, height - 6, width - 8, P.WOOD_4)
		Pixel.frame(img, 0, 0, width - 2, height - 2, P.WOOD_0)
		return img)


## The bench board the alchemy tools stand on, over the hatch, `width` by
## `height` art pixels: light oak planks in a dark frame, scorched here and
## there, with its front edge and its shadow on the desk.
static func bench(width: int, height: int) -> Texture2D:
	return _kept("bench_%d_%d" % [width, height], func() -> Image:
		var img := Pixel.blank(width, height)
		var w := width - 2
		var h := height - 2
		Pixel.blend_rect(img, 2, 2, w, h, Color(0, 0, 0, 0.3))
		Pixel.rect(img, 0, 0, w, h, P.WOOD_1)
		Pixel.rect(img, 2, 2, w - 4, h - 9, P.WOOD_4)
		for y: int in range(2 + 12, h - 7, 12):
			Pixel.hline(img, 2, y, w - 4, P.WOOD_3)
			Pixel.hline(img, 2, y + 1, w - 4, P.WOOD_5)
		var rng := RandomNumberGenerator.new()
		rng.seed = width * 131 + height
		for i: int in range(maxi(2, floori(w * h / 2400.0))):
			var cx := rng.randi_range(10, w - 12)
			var cy := rng.randi_range(8, h - 16)
			var rx := rng.randi_range(3, 6)
			Pixel.ellipse(img, cx, cy, rx, 2.5, P.WOOD_3)
			Pixel.ellipse(img, cx, cy, rx - 2, 1.2, P.WOOD_2)
		Pixel.hline(img, 2, 2, w - 4, P.WOOD_6)
		Pixel.rect(img, 2, h - 7, w - 4, 5, P.WOOD_2)
		Pixel.hline(img, 2, h - 7, w - 4, P.WOOD_5)
		Pixel.frame(img, 0, 0, w, h, P.WOOD_0)
		return img)
