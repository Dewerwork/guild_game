extends RefCounted
## A small picture of each thing the guild can own (L6; VIS-5), painted in
## code, 16 art pixels square: the shape the thing is, in its own colours.
## Each comes in three looks by wear (ARM-6): worn things are duller and
## nicked, fine things catch the light. A test fails if any item in
## data/items.json has no picture.

const Pixel := preload("res://ui/art/pixel.gd")
const P := preload("res://ui/art/palette.gd")

const SIZE := 16
## Each item's shape and its two colours: [shape, main, second].
const PICTURES := {
	"guild_shield": ["shield", P.BLUE_1, P.BRASS_1],
	"silvered_blade": ["blade", P.STEEL_2, P.LEATHER_1],
	"boar_spear": ["spear", P.STEEL_1, P.WOOD_4],
	"heavy_shield": ["shield", P.WOOD_3, P.IRON_1],
	"grappling_kit": ["grapple", P.IRON_2, P.CREAM_0],
	"yew_longbow": ["bow", P.WOOD_4, P.CREAM_1],
	"warding_charm": ["charm", P.PURPLE_2, P.LEATHER_1],
	"blessed_amulet": ["charm", P.BRASS_2, P.CREAM_1],
	"silver_tongue_ring": ["ring", P.STEEL_2, P.BLUE_2],
	"pathfinder_compass": ["compass", P.BRASS_1, P.RED_2],
	"surgeons_kit": ["bag", P.LEATHER_2, P.RED_2],
	"healing_draught": ["bottle", P.RED_2, P.CREAM_1],
	"holy_water": ["bottle", P.SKY_1, P.BRASS_2],
	"antivenom": ["bottle", P.GREEN_2, P.CREAM_1],
	"dispelling_chalk": ["chalk", P.CREAM_2, P.CREAM_0],
	"fire_oil": ["flask", P.ORANGE_2, P.FIRE_3],
	"smoked_rations": ["bundle", P.LEATHER_2, P.CREAM_0],
	"wolf_pelts": ["pelt", P.STONE_2, P.STONE_3],
	"boar_tusks": ["tusks", P.CREAM_2, P.CREAM_0],
	"bear_hide": ["pelt", P.LEATHER_1, P.LEATHER_2],
	"venom_sac": ["sac", P.GREEN_2, P.GREEN_0],
	"wing_membrane": ["wing", P.PURPLE_1, P.STONE_1],
	"griffin_feathers": ["feathers", P.ORANGE_2, P.CREAM_2],
	"harpy_talons": ["talons", P.IRON_1, P.CREAM_1],
	"grave_goods": ["urn", P.BRASS_0, P.BRASS_2],
	"ectoplasm": ["jar", P.SKY_2, P.GREEN_2],
	"wight_ring": ["ring", P.IRON_2, P.SKY_1],
	"spell_scrolls": ["scrolls", P.CREAM_1, P.RED_1],
	"crystal_shards": ["crystals", P.SKY_1, P.PURPLE_2],
	"clockwork_parts": ["cogs", P.BRASS_1, P.BRASS_0],
	"old_lockwork": ["lock", P.IRON_2, P.IRON_0],
	"dented_arms": ["helm", P.STEEL_1, P.STEEL_0],
	"bandit_steel": ["bars", P.STEEL_1, P.STEEL_2],
	"rare_herbs": ["herbs", P.GREEN_2, P.GREEN_1],
	"deepwood_mushrooms": ["mushrooms", P.RED_2, P.CREAM_1],
	"river_amber": ["gem", P.ORANGE_2, P.FIRE_3],
	"silver_trinkets": ["coins", P.STEEL_2, P.STEEL_1],
	"wooden_hand": ["hand", P.WOOD_5, P.WOOD_3],
	"iron_hook": ["hook", P.IRON_2, P.LEATHER_1],
	"wooden_leg": ["leg", P.WOOD_5, P.LEATHER_1],
	# The clerk's furnishings (L7).
	"wolf_rug": ["pelt", P.STONE_2, P.STONE_3],
	"brass_lamp": ["lamp", P.BRASS_1, P.FIRE_3],
	"iron_chair": ["chair", P.IRON_1, P.WOOD_3],
	"painted_view": ["picture", P.WOOD_3, P.SKY_1],
	"shelf_of_books": ["books", P.WOOD_3, P.RED_1],
	"patched_quilt": ["quilt", P.RED_1, P.CREAM_1],
	"potted_rosemary": ["plant", P.ORANGE_1, P.GREEN_2],
	"washstand": ["washstand", P.IRON_1, P.CREAM_1],
}

static var _cache: Dictionary = {}


static func has_picture(item_id: String) -> bool:
	return PICTURES.has(item_id)


## The picture of a thing in the state it is in: "worn", "sound" or "fine".
static func picture(item_id: String, wear: String = "sound") -> Texture2D:
	var key := "%s|%s" % [item_id, wear]
	if not _cache.has(key):
		_cache[key] = Pixel.texture(Pixel.scaled(image(item_id, wear)))
	return _cache[key]


## The picture at art scale, for tests and for drawing outlines.
static func image(item_id: String, wear: String = "sound") -> Image:
	var spec: Array = PICTURES.get(item_id, ["crate", P.WOOD_4, P.WOOD_2])
	var main: Color = spec[1]
	var second: Color = spec[2]
	if wear == "worn":
		main = main.darkened(0.25).lerp(P.STONE_2, 0.25)
		second = second.darkened(0.2)
	var img := Pixel.blank(SIZE, SIZE)
	_paint(img, str(spec[0]), main, second)
	Pixel.outline(img, P.OUTLINE)
	if wear == "worn":
		# Nicks and scuffs.
		for at: Vector2i in [Vector2i(5, 6), Vector2i(10, 9), Vector2i(7, 11)]:
			if img.get_pixel(at.x, at.y).a > 0.5:
				Pixel.px(img, at.x, at.y, P.OUTLINE)
	elif wear == "fine":
		# A glint, and a faint shine.
		for at: Vector2i in [Vector2i(4, 3), Vector2i(5, 2), Vector2i(3, 4)]:
			if img.get_pixel(at.x, at.y).a > 0.5:
				Pixel.px(img, at.x, at.y, Color.WHITE)
	return img


static func _line(img: Image, a: Vector2i, b: Vector2i, colour: Color, width: int = 1) -> void:
	var steps := maxi(absi(b.x - a.x), absi(b.y - a.y))
	for i: int in range(steps + 1):
		var t := float(i) / maxf(1.0, steps)
		var x := roundi(lerpf(a.x, b.x, t))
		var y := roundi(lerpf(a.y, b.y, t))
		Pixel.rect(img, x, y, width, width, colour)


static func _paint(img: Image, shape: String, main: Color, second: Color) -> void:
	match shape:
		"shield":
			Pixel.ellipse(img, 7.5, 7.0, 6.0, 6.5, main)
			Pixel.rect(img, 3, 2, 10, 6, main)
			Pixel.ellipse(img, 7.5, 7.5, 1.6, 1.6, second)
			_line(img, Vector2i(7, 1), Vector2i(7, 14), second)
		"blade":
			_line(img, Vector2i(3, 13), Vector2i(12, 2), main, 2)
			_line(img, Vector2i(2, 10), Vector2i(6, 14), P.BRASS_1)
			_line(img, Vector2i(1, 14), Vector2i(3, 12), second, 2)
		"spear":
			_line(img, Vector2i(1, 15), Vector2i(11, 4), second, 1)
			_line(img, Vector2i(10, 5), Vector2i(14, 1), main, 2)
			_line(img, Vector2i(8, 5), Vector2i(11, 8), main)
		"grapple":
			Pixel.ellipse(img, 6.0, 10.0, 4.5, 3.5, second)
			Pixel.ellipse(img, 6.0, 10.0, 2.0, 1.4, Color(0, 0, 0, 0))
			_line(img, Vector2i(11, 2), Vector2i(11, 8), main)
			_line(img, Vector2i(8, 3), Vector2i(11, 6), main)
			_line(img, Vector2i(14, 3), Vector2i(11, 6), main)
		"bow":
			for y: int in range(1, 15):
				var bend := roundi(4.0 * sin(PI * float(y - 1) / 13.0))
				Pixel.rect(img, 4 + bend, y, 2, 1, main)
			_line(img, Vector2i(5, 1), Vector2i(5, 14), second)
		"charm":
			_line(img, Vector2i(3, 1), Vector2i(7, 8), second)
			_line(img, Vector2i(12, 1), Vector2i(8, 8), second)
			Pixel.ellipse(img, 7.5, 11.0, 3.5, 3.5, main)
			Pixel.px(img, 7, 11, P.CREAM_2)
		"ring":
			Pixel.ellipse(img, 7.5, 9.0, 5.0, 4.5, main)
			Pixel.ellipse(img, 7.5, 9.5, 2.8, 2.4, Color(0, 0, 0, 0))
			Pixel.rect(img, 6, 3, 4, 3, second)
		"compass":
			Pixel.ellipse(img, 7.5, 8.0, 6.0, 6.0, main)
			Pixel.ellipse(img, 7.5, 8.0, 4.4, 4.4, P.CREAM_2)
			_line(img, Vector2i(7, 4), Vector2i(8, 8), second)
			_line(img, Vector2i(8, 8), Vector2i(7, 12), P.INK_PIXEL)
		"bag":
			Pixel.rect(img, 2, 5, 12, 9, main)
			Pixel.rect(img, 5, 2, 6, 3, main.darkened(0.2))
			Pixel.rect(img, 6, 8, 4, 1, second)
			Pixel.rect(img, 7, 7, 2, 3, second)
		"bottle":
			Pixel.rect(img, 6, 1, 4, 2, P.WOOD_4)
			Pixel.rect(img, 6, 3, 4, 3, P.SKY_2.darkened(0.2))
			Pixel.ellipse(img, 7.5, 10.5, 5.0, 4.5, main)
			Pixel.rect(img, 5, 9, 6, 3, second)
		"flask":
			Pixel.rect(img, 7, 1, 2, 3, P.CREAM_1)
			Pixel.rect(img, 5, 4, 6, 10, main)
			Pixel.rect(img, 6, 6, 2, 6, second)
		"chalk":
			for i: int in range(3):
				_line(img, Vector2i(2 + i * 4, 13), Vector2i(5 + i * 4, 3), main, 2)
			Pixel.rect(img, 1, 13, 14, 2, second)
		"bundle":
			Pixel.ellipse(img, 7.5, 9.0, 6.5, 4.5, main)
			_line(img, Vector2i(7, 4), Vector2i(7, 13), second)
			_line(img, Vector2i(3, 9), Vector2i(12, 9), second)
		"pelt":
			Pixel.ellipse(img, 7.5, 8.0, 6.0, 5.5, main)
			for at: Vector2i in [Vector2i(1, 3), Vector2i(12, 3), Vector2i(1, 12), Vector2i(12, 12)]:
				Pixel.rect(img, at.x, at.y, 3, 2, main)
			for y: int in range(4, 13, 3):
				Pixel.hline(img, 4, y, 8, second)
		"tusks":
			for x0: int in [3, 9]:
				for y: int in range(2, 14):
					var curve := roundi(2.5 * sin(PI * float(y - 2) / 12.0))
					Pixel.rect(img, x0 + curve, y, 2 if y < 12 else 1, 1, main)
				Pixel.rect(img, x0, 2, 2, 2, second)
		"sac":
			Pixel.ellipse(img, 7.5, 9.0, 5.5, 5.5, main)
			Pixel.rect(img, 7, 2, 2, 3, second)
			Pixel.px(img, 5, 7, main.lightened(0.4))
		"wing":
			for i: int in range(5):
				_line(img, Vector2i(2, 3), Vector2i(4 + i * 2, 13), second)
			for y: int in range(4, 13):
				Pixel.hline(img, 3, y, mini(12, y), main)
		"feathers":
			for i: int in range(3):
				_line(img, Vector2i(3 + i * 3, 14), Vector2i(7 + i * 3, 2), second)
				_line(img, Vector2i(2 + i * 3, 12), Vector2i(6 + i * 3, 3), main, 2)
		"talons":
			for i: int in range(3):
				for y: int in range(3, 13):
					var hook := roundi(2.0 * pow(float(y - 3) / 10.0, 2.0))
					Pixel.rect(img, 2 + i * 4 + hook, y, 2, 1, main)
			Pixel.rect(img, 1, 2, 13, 2, second)
		"urn":
			Pixel.ellipse(img, 7.5, 9.0, 5.0, 5.0, main)
			Pixel.rect(img, 5, 2, 6, 3, main)
			Pixel.rect(img, 4, 1, 8, 1, second)
			Pixel.hline(img, 3, 9, 10, second)
		"jar":
			Pixel.rect(img, 4, 2, 8, 2, P.WOOD_3)
			Pixel.rect(img, 3, 4, 10, 10, main)
			Pixel.ellipse(img, 7.5, 9.0, 3.0, 3.0, second)
		"scrolls":
			for i: int in range(3):
				Pixel.rect(img, 2 + i * 2, 3 + i * 4, 11, 3, main)
				Pixel.rect(img, 12 + i * 2 - 2, 3 + i * 4, 2, 3, main.darkened(0.2))
			Pixel.rect(img, 7, 3, 1, 11, second)
		"crystals":
			_line(img, Vector2i(5, 14), Vector2i(4, 3), main, 3)
			_line(img, Vector2i(9, 14), Vector2i(11, 5), second, 2)
			_line(img, Vector2i(7, 14), Vector2i(8, 7), main.lightened(0.3), 2)
		"cogs":
			for c: Vector3 in [Vector3(5, 6, 4), Vector3(11, 11, 3)]:
				Pixel.ellipse(img, c.x, c.y, c.z, c.z, main)
				Pixel.ellipse(img, c.x, c.y, 1.2, 1.2, second)
				for k: int in range(8):
					var a := TAU * k / 8.0
					Pixel.px(img, roundi(c.x + cos(a) * (c.z + 1)), roundi(c.y + sin(a) * (c.z + 1)), main)
		"lock":
			Pixel.ellipse(img, 7.5, 5.0, 4.0, 4.0, main)
			Pixel.ellipse(img, 7.5, 5.0, 2.2, 2.2, Color(0, 0, 0, 0))
			Pixel.rect(img, 3, 7, 10, 7, main)
			Pixel.rect(img, 7, 9, 2, 3, second)
		"helm":
			Pixel.ellipse(img, 7.5, 8.0, 6.0, 5.5, main)
			Pixel.rect(img, 2, 8, 12, 5, main)
			Pixel.rect(img, 4, 8, 8, 2, second)
			_line(img, Vector2i(10, 3), Vector2i(12, 6), second)
		"bars":
			for i: int in range(3):
				Pixel.rect(img, 2 + (i % 2) * 3, 3 + i * 4, 10, 3, main if i % 2 == 0 else second)
		"herbs":
			_line(img, Vector2i(7, 14), Vector2i(7, 6), second)
			for at: Vector2i in [Vector2i(4, 4), Vector2i(10, 4), Vector2i(3, 8), Vector2i(11, 8), Vector2i(7, 2)]:
				Pixel.ellipse(img, at.x, at.y, 2.0, 1.5, main)
			Pixel.rect(img, 5, 11, 5, 2, P.LEATHER_1)
		"mushrooms":
			for c: Vector2 in [Vector2(5, 6), Vector2(11, 9)]:
				Pixel.rect(img, int(c.x) - 1, int(c.y), 2, 6, second)
				Pixel.ellipse(img, c.x, c.y, 3.5, 2.5, main)
				Pixel.px(img, int(c.x), int(c.y) - 1, P.CREAM_2)
		"gem":
			Pixel.ellipse(img, 7.5, 8.5, 5.0, 5.5, main)
			Pixel.ellipse(img, 6.5, 7.0, 2.0, 2.0, second)
		"coins":
			for c: Vector2 in [Vector2(5, 10), Vector2(10, 11), Vector2(8, 6)]:
				Pixel.ellipse(img, c.x, c.y, 3.0, 2.2, main)
				Pixel.px(img, int(c.x), int(c.y), second)
		"hand":
			Pixel.rect(img, 4, 7, 8, 6, main)
			for i: int in range(4):
				Pixel.rect(img, 4 + i * 2, 2 + (i % 2), 1, 5, main)
			Pixel.rect(img, 11, 5, 2, 3, main)
			Pixel.rect(img, 5, 13, 6, 2, second)
		"hook":
			Pixel.rect(img, 5, 10, 6, 5, second)
			_line(img, Vector2i(8, 10), Vector2i(8, 4), main)
			_line(img, Vector2i(8, 4), Vector2i(11, 2), main)
			_line(img, Vector2i(11, 2), Vector2i(12, 5), main)
		"leg":
			Pixel.rect(img, 4, 1, 8, 4, second)
			_line(img, Vector2i(8, 5), Vector2i(8, 14), main, 2)
			Pixel.rect(img, 6, 14, 5, 1, main.darkened(0.3))
		"lamp":
			Pixel.rect(img, 5, 12, 6, 2, main)
			Pixel.ellipse(img, 7.5, 9.5, 3.5, 2.5, main)
			Pixel.rect(img, 6, 3, 4, 5, second.lightened(0.3))
			Pixel.rect(img, 7, 5, 2, 2, second)
		"chair":
			Pixel.rect(img, 4, 2, 2, 12, main)
			Pixel.rect(img, 4, 8, 8, 2, second)
			Pixel.rect(img, 10, 10, 2, 4, main)
			Pixel.rect(img, 4, 2, 6, 2, main)
		"picture":
			Pixel.rect(img, 2, 3, 12, 10, main)
			Pixel.rect(img, 3, 4, 10, 8, second)
			Pixel.rect(img, 3, 9, 10, 3, P.GREEN_1)
			Pixel.ellipse(img, 10.5, 6.5, 1.2, 1.2, P.FIRE_3)
		"books":
			Pixel.rect(img, 1, 13, 14, 2, main)
			for k: int in range(6):
				Pixel.rect(img, 2 + k * 2, 5 + (k % 3), 2, 8 - (k % 3), [second, P.BLUE_1, P.GREEN_1][k % 3])
		"quilt":
			Pixel.rect(img, 2, 4, 12, 9, main)
			for k: int in range(3):
				Pixel.rect(img, 2 + k * 4, 4 + (k % 2) * 4, 4, 4, second)
				Pixel.rect(img, 6 + k * 2, 9 - (k % 2) * 4, 2, 2, P.BLUE_1)
		"plant":
			Pixel.rect(img, 5, 10, 6, 5, main)
			_line(img, Vector2i(8, 10), Vector2i(8, 3), second)
			_line(img, Vector2i(8, 6), Vector2i(5, 4), second)
			_line(img, Vector2i(8, 7), Vector2i(11, 4), second)
		"washstand":
			Pixel.rect(img, 3, 6, 2, 8, main)
			Pixel.rect(img, 11, 6, 2, 8, main)
			Pixel.ellipse(img, 7.5, 6.0, 5.5, 2.0, second)
			Pixel.rect(img, 3, 12, 10, 1, main)
		_:
			Pixel.rect(img, 2, 4, 12, 10, main)
			Pixel.frame(img, 2, 4, 12, 10, second)
