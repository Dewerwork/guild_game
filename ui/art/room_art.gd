extends RefCounted
## The rooms seen from just inside their doors (L6; ROM-1, ROM-7, VIS-5),
## painted in code at art scale. So far the two stores: the Armoury, with
## shelves, a weapon rack, pegs and a table; and the Cellar, with barrels,
## crates, hooks on a beam and a bench. Each piece of furniture is painted
## where its spot is, so what can be put down lies on it.

const Pixel := preload("res://ui/art/pixel.gd")
const P := preload("res://ui/art/palette.gd")

const W := 640
const H := 360
## Where the back wall meets the floor, in art pixels.
const FLOOR_Y := 285

static var _cache: Dictionary = {}


## A store's backdrop: "armoury" or "cellar", with its spots, each
## {"id", "kind", "rect"} in screen pixels.
static func store(kind: String, spots: Array) -> Texture2D:
	if not _cache.has(kind):
		var img := Pixel.blank(W, H)
		var cellar := kind == "cellar"
		_room(img, cellar)
		for spot: Dictionary in spots:
			var r: Rect2 = spot["rect"]
			var a := Rect2i(Vector2i(r.position / Pixel.SCALE), Vector2i((r.size / Pixel.SCALE).ceil()))
			match str(spot["kind"]):
				"shelf":
					_shelf(img, a)
				"rack":
					_rack(img, a)
				"pegs", "hooks":
					_beam(img, a, str(spot["kind"]) == "hooks")
				"table", "bench":
					_table(img, a, str(spot["kind"]) == "bench")
				"barrels":
					_barrels(img, a)
				"crates":
					_crates(img, a)
		_cache[kind] = Pixel.texture(Pixel.scaled(img))
	return _cache[kind]


## Walls and floor: plaster and timber in the Armoury, stone in the Cellar.
static func _room(img: Image, cellar: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7 if cellar else 3
	var wall := P.STONE_1 if cellar else P.PLASTER_1
	Pixel.rect(img, 0, 0, W, FLOOR_Y, wall)
	if cellar:
		# Courses of stone.
		for y: int in range(0, FLOOR_Y, 15):
			Pixel.hline(img, 0, y, W, P.STONE_0)
			var offset := 0 if (y / 15) % 2 == 0 else 14
			for x: int in range(offset, W, 27):
				Pixel.vline(img, x, y, 15, P.STONE_0)
		_sprinkle(img, Rect2i(0, 0, W, FLOOR_Y), [P.STONE_2, P.STONE_0], rng, 0.05)
	else:
		_sprinkle(img, Rect2i(0, 0, W, FLOOR_Y), [P.PLASTER_2, P.PLASTER_0], rng, 0.04)
		for x: int in range(0, W, 159):
			Pixel.rect(img, x, 0, 5, FLOOR_Y, P.WOOD_2)
		Pixel.rect(img, 0, 0, W, 6, P.WOOD_1)
	Pixel.rect(img, 0, FLOOR_Y, W, H - FLOOR_Y, P.STONE_2 if cellar else P.WOOD_3)
	for y: int in range(FLOOR_Y, H, 8):
		Pixel.hline(img, 0, y, W, P.STONE_1 if cellar else P.WOOD_2)
	Pixel.hline(img, 0, FLOOR_Y, W, P.WOOD_1)


## A few pixels of other colours over an area: `share` of them, at places
## from the given generator, so the painting is the same every time.
static func _sprinkle(img: Image, area: Rect2i, colours: Array, rng: RandomNumberGenerator, share: float) -> void:
	for i: int in range(int(area.size.x * area.size.y * share)):
		Pixel.px(img, area.position.x + rng.randi_range(0, area.size.x - 1), area.position.y + rng.randi_range(0, area.size.y - 1),
			colours[rng.randi_range(0, colours.size() - 1)])


static func _shelf(img: Image, a: Rect2i) -> void:
	# A board under the slots, on two brackets.
	Pixel.rect(img, a.position.x - 2, a.end.y, a.size.x + 4, 3, P.WOOD_4)
	Pixel.hline(img, a.position.x - 2, a.end.y + 3, a.size.x + 4, P.WOOD_1)
	for x: int in [a.position.x + 4, a.end.x - 6]:
		Pixel.rect(img, x, a.end.y + 3, 2, 5, P.IRON_1)


static func _rack(img: Image, a: Rect2i) -> void:
	# Two rails across and posts between the places.
	Pixel.rect(img, a.position.x - 3, a.position.y - 2, a.size.x + 6, 3, P.WOOD_3)
	Pixel.rect(img, a.position.x - 3, a.end.y, a.size.x + 6, 3, P.WOOD_3)
	Pixel.rect(img, a.position.x - 3, a.position.y + a.size.y / 2, a.size.x + 6, 2, P.WOOD_2)
	for x: int in range(a.position.x - 3, a.end.x + 4, maxi(1, a.size.x / 5)):
		Pixel.rect(img, x, a.position.y - 2, 2, a.size.y + 5, P.WOOD_2)


static func _beam(img: Image, a: Rect2i, hooks: bool) -> void:
	Pixel.rect(img, a.position.x - 4, a.position.y - 4, a.size.x + 8, 4, P.WOOD_2)
	Pixel.hline(img, a.position.x - 4, a.position.y, a.size.x + 8, P.WOOD_0)
	var step := maxi(1, a.size.x / maxi(1, a.size.x / 18))
	for x: int in range(a.position.x + step / 2, a.end.x, step):
		if hooks:
			Pixel.vline(img, x, a.position.y, 3, P.IRON_2)
			Pixel.px(img, x + 1, a.position.y + 3, P.IRON_2)
		else:
			Pixel.rect(img, x, a.position.y, 2, 3, P.WOOD_5)


static func _table(img: Image, a: Rect2i, bench: bool) -> void:
	var top := a.end.y - 2
	Pixel.rect(img, a.position.x - 4, a.position.y + 2, a.size.x + 8, a.size.y, P.WOOD_4 if not bench else P.WOOD_3)
	Pixel.frame(img, a.position.x - 4, a.position.y + 2, a.size.x + 8, a.size.y, P.WOOD_1)
	Pixel.rect(img, a.position.x - 4, top, a.size.x + 8, 4, P.WOOD_2)
	for x: int in [a.position.x, a.end.x - 4]:
		Pixel.rect(img, x, top + 4, 3, mini(20, H - top - 6), P.WOOD_1)


static func _barrels(img: Image, a: Rect2i) -> void:
	var count := maxi(1, a.size.x / 19)
	var w := a.size.x / count
	for i: int in range(count):
		var x := a.position.x + i * w
		Pixel.rect(img, x + 1, a.position.y + 6, w - 2, a.size.y + 22, P.WOOD_3)
		for band: int in [a.position.y + 9, a.end.y + 12]:
			Pixel.hline(img, x + 1, band, w - 2, P.IRON_1)
		Pixel.ellipse(img, x + w / 2.0, a.position.y + 6, w / 2.0 - 1, 3, P.WOOD_2)


static func _crates(img: Image, a: Rect2i) -> void:
	var count := maxi(1, a.size.x / 19)
	var w := a.size.x / count
	for row: int in range(2):
		for i: int in range(count):
			var x := a.position.x + i * w
			var y := a.position.y + row * a.size.y / 2
			Pixel.rect(img, x + 1, y + 4, w - 2, a.size.y / 2 - 2, P.WOOD_4)
			Pixel.frame(img, x + 1, y + 4, w - 2, a.size.y / 2 - 2, P.WOOD_1)
			ItemArtLines.cross(img, x + 1, y + 4, w - 2, a.size.y / 2 - 2)


## Plank lines across a crate's face.
class ItemArtLines:
	static func cross(img: Image, x: int, y: int, w: int, h: int) -> void:
		for i: int in range(mini(w, h)):
			Pixel.px(img, x + i * w / maxi(1, mini(w, h)), y + i * h / maxi(1, mini(w, h)), P.WOOD_2)


## The Infirmary (ROM-5): whitewashed walls, a window, a bed for each of
## `beds` along the floor at `bed_rects` (screen pixels), and Sister Thole's
## table by the far wall at `table` (screen pixels).
static func infirmary(bed_rects: Array, table: Rect2) -> Texture2D:
	var key := "infirmary_%d" % bed_rects.size()
	if not _cache.has(key):
		var img := Pixel.blank(W, H)
		Pixel.rect(img, 0, 0, W, FLOOR_Y, P.CREAM_1)
		Pixel.rect(img, 0, 0, W, 9, P.WOOD_2)
		Pixel.rect(img, 0, FLOOR_Y, W, H - FLOOR_Y, P.WOOD_3)
		for y: int in range(FLOOR_Y, H, 11):
			Pixel.hline(img, 0, y, W, P.WOOD_2)
		Pixel.hline(img, 0, FLOOR_Y, W, P.WOOD_1)
		# A tall window, and a cross over the table.
		Pixel.rect(img, 255, 33, 60, 84, P.WOOD_1)
		Pixel.rect(img, 260, 38, 51, 75, P.SKY_1)
		Pixel.vline(img, 285, 38, 75, P.WOOD_1)
		Pixel.hline(img, 260, 75, 51, P.WOOD_1)
		var t := Rect2i(Vector2i(table.position / Pixel.SCALE), Vector2i(table.size / Pixel.SCALE))
		Pixel.rect(img, t.position.x + t.size.x / 2 - 1, 45, 5, 24, P.RED_1)
		Pixel.rect(img, t.position.x + t.size.x / 2 - 9, 53, 20, 5, P.RED_1)
		for bed: Rect2 in bed_rects:
			var b := Rect2i(Vector2i(bed.position / Pixel.SCALE), Vector2i(bed.size / Pixel.SCALE))
			_shadow_box(img, b.position.x + 2, b.end.y - 2, b.size.x - 2, 6)
			Pixel.rect(img, b.position.x, b.position.y + 15, b.size.x, b.size.y - 21, P.CREAM_2)
			Pixel.rect(img, b.position.x, b.position.y + b.size.y / 2, b.size.x, b.size.y / 2 - 6, P.BLUE_1)
			Pixel.frame(img, b.position.x, b.position.y + 15, b.size.x, b.size.y - 21, P.WOOD_1)
			Pixel.rect(img, b.position.x - 2, b.position.y, 5, b.size.y, P.IRON_1)
			Pixel.rect(img, b.end.x - 1, b.position.y + 9, 5, b.size.y - 9, P.IRON_1)
			Pixel.rect(img, b.position.x + 5, b.position.y + 18, 18, 9, Color.WHITE)
		# Her table, with jars and a ledger.
		Pixel.rect(img, t.position.x, t.position.y, t.size.x, 8, P.WOOD_4)
		Pixel.rect(img, t.position.x + 5, t.position.y + 8, 5, t.size.y - 8, P.WOOD_1)
		Pixel.rect(img, t.end.x - 9, t.position.y + 8, 5, t.size.y - 8, P.WOOD_1)
		for k: int in range(3):
			Pixel.rect(img, t.position.x + 9 + k * 12, t.position.y - 11, 8, 11, [P.GREEN_2, P.SKY_1, P.ORANGE_2][k])
		Pixel.rect(img, t.end.x - 33, t.position.y - 5, 21, 5, P.RED_1)
		_cache[key] = Pixel.texture(Pixel.scaled(img))
	return _cache[key]


## The Testing Room: panelled walls, the proctor's long table at the back, a
## bench, and a slate on a stand where the margin is chalked.
static func testing_room() -> Texture2D:
	if not _cache.has("testing"):
		var img := Pixel.blank(W, H)
		Pixel.rect(img, 0, 0, W, FLOOR_Y, P.WOOD_3)
		for x: int in range(0, W, 36):
			Pixel.rect(img, x + 2, 30, 30, FLOOR_Y - 60, P.WOOD_2)
			Pixel.frame(img, x + 2, 30, 30, FLOOR_Y - 60, P.WOOD_1)
		Pixel.rect(img, 0, FLOOR_Y, W, H - FLOOR_Y, P.STONE_2)
		for y: int in range(FLOOR_Y, H, 14):
			Pixel.hline(img, 0, y, W, P.STONE_1)
		Pixel.hline(img, 0, FLOOR_Y, W, P.WOOD_0)
		# The long table and its chair.
		Pixel.rect(img, 180, 192, 210, 9, P.WOOD_5)
		Pixel.rect(img, 186, 201, 6, 60, P.WOOD_1)
		Pixel.rect(img, 378, 201, 6, 60, P.WOOD_1)
		Pixel.rect(img, 270, 156, 30, 36, P.RED_1)
		Pixel.frame(img, 270, 156, 30, 36, P.WOOD_0)
		# A bench in front, and a banner.
		Pixel.rect(img, 90, 300, 165, 8, P.WOOD_4)
		Pixel.rect(img, 96, 308, 6, 21, P.WOOD_1)
		Pixel.rect(img, 243, 308, 6, 21, P.WOOD_1)
		Pixel.rect(img, 45, 45, 39, 72, P.BLUE_1)
		Pixel.rect(img, 57, 66, 15, 15, P.BRASS_1)
		_cache["testing"] = Pixel.texture(Pixel.scaled(img))
	return _cache["testing"]


## The Training Yard: sky over the wall, packed earth, a weapon rack, posts
## and the archery butts.
static func yard() -> Texture2D:
	if not _cache.has("yard"):
		var img := Pixel.blank(W, H)
		Pixel.rect(img, 0, 0, W, 90, P.SKY_1)
		Pixel.rect(img, 0, 60, W, 30, P.SKY_0)
		Pixel.rect(img, 0, 90, W, 105, P.STONE_2)
		for y: int in range(90, 195, 15):
			Pixel.hline(img, 0, y, W, P.STONE_1)
			var offset := 0 if (y / 15) % 2 == 0 else 17
			for x: int in range(offset, W, 33):
				Pixel.vline(img, x, y, 15, P.STONE_1)
		Pixel.rect(img, 0, 195, W, H - 195, P.ORANGE_0.lerp(P.STONE_2, 0.4))
		var rng := RandomNumberGenerator.new()
		rng.seed = 17
		_sprinkle(img, Rect2i(0, 195, W, H - 195), [P.ORANGE_1.lerp(P.STONE_2, 0.5), P.STONE_1], rng, 0.05)
		# The weapon rack against the wall.
		Pixel.rect(img, 45, 144, 90, 6, P.WOOD_3)
		for x: int in range(51, 135, 15):
			Pixel.vline(img, x, 114, 33, P.STEEL_1)
		# Posts, and the butts with their rings.
		for x: int in [225, 285]:
			Pixel.rect(img, x, 150, 9, 75, P.WOOD_3)
			Pixel.rect(img, x - 9, 168, 27, 6, P.WOOD_4)
		for x: int in [495, 555]:
			Pixel.ellipse(img, x, 168, 21, 21, P.CREAM_1)
			Pixel.ellipse(img, x, 168, 14, 14, P.RED_2)
			Pixel.ellipse(img, x, 168, 6, 6, P.BRASS_2)
			Pixel.rect(img, x - 2, 189, 6, 36, P.WOOD_2)
		_cache["yard"] = Pixel.texture(Pixel.scaled(img))
	return _cache["yard"]


## The Magic Room: dark walls lined with books, a chalk circle on the floor,
## candles and a lectern.
static func magic_room() -> Texture2D:
	if not _cache.has("magic"):
		var img := Pixel.blank(W, H)
		Pixel.rect(img, 0, 0, W, FLOOR_Y, P.PURPLE_0)
		var colours := [P.RED_1, P.BLUE_1, P.GREEN_1, P.LEATHER_2, P.PURPLE_2, P.BRASS_0]
		for shelf: int in range(3):
			var y := 39 + shelf * 51
			Pixel.rect(img, 30, y + 39, 225, 5, P.WOOD_3)
			Pixel.rect(img, 384, y + 39, 225, 5, P.WOOD_3)
			for k: int in range(54):
				var x := 33 + k * 6 if k < 27 else 387 + (k - 27) * 6
				Pixel.rect(img, x, y + 9 + (k * 11) % 8, 5, 30 - (k * 11) % 8, colours[k % colours.size()])
		Pixel.rect(img, 0, FLOOR_Y, W, H - FLOOR_Y, P.STONE_1)
		Pixel.hline(img, 0, FLOOR_Y, W, P.STONE_0)
		# The circle, chalked on the floor.
		for a: int in range(0, 360, 2):
			var r := deg_to_rad(a)
			Pixel.px(img, roundi(320 + cos(r) * 105), roundi(321 + sin(r) * 27), P.CREAM_2)
			Pixel.px(img, roundi(320 + cos(r) * 87), roundi(321 + sin(r) * 21), P.CREAM_1)
		# Candles, and the lectern.
		for x: int in [210, 429]:
			Pixel.rect(img, x, 294, 6, 15, P.CREAM_2)
			Pixel.rect(img, x + 1, 288, 2, 6, P.FIRE_3)
		Pixel.rect(img, 308, 180, 24, 6, P.WOOD_4)
		Pixel.rect(img, 317, 186, 6, 60, P.WOOD_2)
		Pixel.rect(img, 305, 174, 30, 6, P.CREAM_1)
		# The Font: a stone basin on its pedestal, the water in it (R7).
		Pixel.rect(img, 123, 246, 18, 39, P.STONE_2)
		Pixel.vline(img, 123, 246, 39, P.STONE_3)
		Pixel.rect(img, 117, 282, 30, 5, P.STONE_3)
		Pixel.ellipse(img, 132, 240, 23, 8, P.STONE_3)
		Pixel.ellipse(img, 132, 239, 18, 5, P.BLUE_1)
		Pixel.hline(img, 123, 237, 12, P.BLUE_2)
		# The Lantern: the mirror on its stand, under its cloth.
		Pixel.rect(img, 495, 264, 5, 21, P.WOOD_3)
		Pixel.rect(img, 525, 264, 5, 21, P.WOOD_3)
		Pixel.rect(img, 489, 180, 45, 87, P.WOOD_2)
		Pixel.rect(img, 494, 185, 36, 78, P.STEEL_1)
		Pixel.rect(img, 486, 174, 51, 75, P.PURPLE_1)
		for k: int in range(5):
			Pixel.vline(img, 491 + k * 11, 177, 69 + (k % 2) * 5, P.PURPLE_2)
		Pixel.hline(img, 486, 174, 51, P.PURPLE_2)
		_cache["magic"] = Pixel.texture(Pixel.scaled(img))
	return _cache["magic"]


## Your room upstairs (L7): a sloped ceiling, the door on the left with the
## strongbox by it, a window on the back wall (its glass left blank: the view
## paints the season into it), a shelf, and the bed on the right.
static func own_room() -> Texture2D:
	if not _cache.has("own_room"):
		var img := Pixel.blank(W, H)
		Pixel.rect(img, 0, 0, W, FLOOR_Y, P.PLASTER_1)
		# The slope of the roof, and its beams.
		for x: int in range(W):
			var low := 45 - absi(x - W / 2) / 12
			Pixel.rect(img, x, 0, 1, maxi(6, low), P.WOOD_2)
		for x: int in [90, 225, 414, 549]:
			Pixel.rect(img, x, 0, 9, 60 - absi(x - W / 2) / 12, P.WOOD_1)
		Pixel.rect(img, 0, FLOOR_Y, W, H - FLOOR_Y, P.WOOD_3)
		for y: int in range(FLOOR_Y, H, 9):
			Pixel.hline(img, 0, y, W, P.WOOD_2)
		Pixel.hline(img, 0, FLOOR_Y, W, P.WOOD_1)
		# The door, on the left.
		Pixel.rect(img, 18, 105, 66, 180, P.WOOD_1)
		Pixel.rect(img, 23, 110, 57, 176, P.WOOD_3)
		Pixel.rect(img, 71, 195, 5, 5, P.BRASS_1)
		# The window: frame and sill; the glass is the view's.
		Pixel.rect(img, 219, 69, 117, 99, P.WOOD_1)
		Pixel.rect(img, 210, 165, 135, 8, P.WOOD_4)
		# The shelf, with its brackets.
		Pixel.rect(img, 375, 99, 120, 5, P.WOOD_4)
		Pixel.rect(img, 381, 104, 2, 9, P.WOOD_1)
		Pixel.rect(img, 486, 104, 2, 9, P.WOOD_1)
		# The bed.
		_shadow_box(img, 438, 294, 174, 9)
		Pixel.rect(img, 435, 225, 9, 72, P.WOOD_1)
		Pixel.rect(img, 606, 243, 9, 54, P.WOOD_1)
		Pixel.rect(img, 444, 249, 162, 33, P.CREAM_2)
		Pixel.rect(img, 444, 258, 162, 24, P.BLUE_1)
		Pixel.rect(img, 447, 240, 33, 12, Color.WHITE)
		Pixel.rect(img, 444, 282, 162, 6, P.WOOD_2)
		_cache["own_room"] = Pixel.texture(Pixel.scaled(img))
	return _cache["own_room"]


static func _shadow_box(img: Image, x: int, y: int, w: int, h: int) -> void:
	for yy: int in range(y, y + h):
		for xx: int in range(x, x + w):
			Pixel.blend_px(img, xx, yy, Color(0, 0, 0, 0.25))
