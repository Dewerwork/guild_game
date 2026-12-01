extends RefCounted
## The rooms seen from just inside their doors (L6; ROM-1, ROM-7, VIS-5),
## painted in code at art scale. So far the two stores: the Armoury, with
## shelves, a weapon rack, pegs and a table; and the Cellar, with barrels,
## crates, hooks on a beam and a bench. Each piece of furniture is painted
## where its spot is, so what can be put down lies on it.

const Pixel := preload("res://ui/art/pixel.gd")
const P := preload("res://ui/art/palette.gd")

const W := 426
const H := 240
## Where the back wall meets the floor, in art pixels.
const FLOOR_Y := 190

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
		for y: int in range(0, FLOOR_Y, 10):
			Pixel.hline(img, 0, y, W, P.STONE_0)
			var offset := 0 if (y / 10) % 2 == 0 else 9
			for x: int in range(offset, W, 18):
				Pixel.vline(img, x, y, 10, P.STONE_0)
		_sprinkle(img, Rect2i(0, 0, W, FLOOR_Y), [P.STONE_2, P.STONE_0], rng, 0.05)
	else:
		_sprinkle(img, Rect2i(0, 0, W, FLOOR_Y), [P.PLASTER_2, P.PLASTER_0], rng, 0.04)
		for x: int in range(0, W, 106):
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
