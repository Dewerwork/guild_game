extends RefCounted
## Paints the guild hall as the clerk sees it from behind the front desk: the
## quest board on the partition at the left, the hall beyond with its windows,
## hearth, and door, the tables, and the near edge of the counter. Also paints
## the desk top the paperwork lies on.
##
## Everything is painted at art size (one art pixel = Pixel.SCALE screen pixels).
## The layers are separate images so people can stand between them: the
## backdrop, then people at the tables, then the tables, then people at the
## counter, then the counter.

const Pixel := preload("res://ui/art/pixel.gd")
const P := preload("res://ui/art/palette.gd")

## The whole scene in art pixels.
const WIDTH := 427
const HEIGHT := 104

## The rows the top bar covers.
const CEILING := 13
## Where the hall's back wall meets the floor.
const FLOOR_TOP := 62
## The far edge of the counter. Anyone standing behind it is hidden below this.
const COUNTER_TOP := 99

## The partition at the left that holds the quest board.
const PARTITION_RIGHT := 170
## The cork the notes are pinned to, in art pixels.
const CORK := Rect2i(11, 28, 150, 70)
## The plaque at the top of the board frame.
const PLAQUE := Rect2i(48, 15, 76, 10)

const WINDOWS := [Rect2i(184, 21, 22, 26), Rect2i(312, 21, 22, 26)]
const HEARTH := Rect2i(240, 14, 50, 48)
const FIREBOX := Rect2i(252, 46, 26, 16)
const DOOR := Rect2i(381, 22, 32, 40)
## Tables people sit behind: the top surface's rectangle.
const TABLES := [Rect2i(186, 82, 50, 4), Rect2i(300, 82, 52, 4)]


static func backdrop() -> Image:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1873
	var img := Pixel.blank(WIDTH, HEIGHT)
	_ceiling(img, rng)
	_wall(img, rng)
	_floor(img, rng)
	for window: Rect2i in WINDOWS:
		_window(img, window)
	_banner(img, 216, 16)
	_hearth(img, rng)
	_shelves(img, rng)
	_door(img)
	_sconce(img, 231, 30)
	_sconce(img, 372, 30)
	_rug(img)
	_sunlight(img)
	_partition(img, rng)
	return img


## Tables and the things on them, over the people sitting behind them.
static func tables() -> Image:
	var img := Pixel.blank(WIDTH, HEIGHT)
	for table: Rect2i in TABLES:
		_table(img, table)
	# Things left on the tables.
	_tankard(img, 195, 79)
	_tankard(img, 224, 79)
	_plate(img, 207, 81)
	_candle(img, 333, 76)
	_tankard(img, 312, 79)
	_map_scroll(img, 318, 80)
	return img


## The near counter edge, across the whole width, and what stands on it.
static func counter() -> Image:
	var img := Pixel.blank(WIDTH, HEIGHT)
	var y := COUNTER_TOP
	Pixel.hline(img, 0, y, WIDTH, P.WOOD_0)
	Pixel.hline(img, 0, y + 1, WIDTH, P.WOOD_6)
	Pixel.rect(img, 0, y + 2, WIDTH, HEIGHT - y - 2, P.WOOD_5)
	Pixel.hline(img, 0, y + 3, WIDTH, P.WOOD_4)
	# The bell customers ring.
	var bx := 395
	Pixel.rect(img, bx - 3, y - 1, 7, 1, P.WOOD_1)
	Pixel.ellipse(img, bx + 0.5, y - 1.5, 3.0, 3.0, P.BRASS_1)
	Pixel.rect(img, bx - 3, y - 1, 7, 1, P.BRASS_0)
	Pixel.px(img, bx - 1, y - 4, P.BRASS_2)
	Pixel.px(img, bx, y - 5, P.BRASS_2)
	Pixel.px(img, bx, y - 6, P.BRASS_0)
	# Ink and quill by the board.
	Pixel.rect(img, 178, y - 4, 5, 4, P.IRON_1)
	Pixel.hline(img, 178, y - 4, 5, P.IRON_2)
	Pixel.rect(img, 179, y - 5, 3, 1, P.IRON_0)
	for i: int in range(7):
		Pixel.px(img, 181 + i, y - 6 - i, P.CREAM_2 if i > 2 else P.CREAM_1)
		Pixel.px(img, 182 + i, y - 6 - i, P.CREAM_1)
	return img


## The desk top the paperwork lies on: long boards with grain, at art size.
static func desk(width: int, height: int) -> Image:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6012
	var img := Pixel.blank(width, height)
	img.fill(P.WOOD_4)
	var board_height := 11
	var y := 0
	var row := 0
	while y < height:
		var base: Color = [P.WOOD_4, Color("825432"), Color("90603a")][row % 3]
		Pixel.rect(img, 0, y, width, board_height, base)
		# Grain: long thin streaks a shade darker or lighter.
		for i: int in range(floori(width * board_height / 40.0)):
			var gx := rng.randi_range(0, width - 1)
			var gy := y + rng.randi_range(1, board_height - 2)
			var length := rng.randi_range(6, 26)
			var tone := base.darkened(0.12) if rng.randf() < 0.7 else base.lightened(0.06)
			Pixel.hline(img, gx, gy, length, tone)
		# Board ends, staggered.
		var joint := rng.randi_range(20, 120)
		while joint < width:
			Pixel.vline(img, joint, y, board_height, P.WOOD_2)
			Pixel.vline(img, joint + 1, y, board_height, base.lightened(0.08))
			joint += rng.randi_range(110, 190)
		# An occasional knot.
		if rng.randf() < 0.7:
			var kx := rng.randi_range(10, width - 10)
			Pixel.ellipse(img, kx, y + board_height / 2.0, 3.0, 1.6, base.darkened(0.25))
			Pixel.px(img, kx, y + floori(board_height / 2.0), P.WOOD_1)
		Pixel.hline(img, 0, y + board_height - 1, width, P.WOOD_2)
		Pixel.hline(img, 0, y, width, base.lightened(0.07))
		y += board_height
		row += 1
	return img


# --- The fire and the cat, which move ------------------------------------------


## Flames for the hearth, one image per frame.
static func fire_frames() -> Array[Image]:
	var frames: Array[Image] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	for f: int in range(4):
		var img := Pixel.blank(FIREBOX.size.x, FIREBOX.size.y)
		# Logs.
		Pixel.rect(img, 3, 13, 20, 2, P.WOOD_1)
		Pixel.rect(img, 5, 12, 16, 1, P.WOOD_2)
		Pixel.hline(img, 4, 15, 18, P.FIRE_0)
		# Flame columns.
		for x: int in range(5, 21):
			var middle := 1.0 - absf(x - 13.0) / 9.0
			var height := int(3 + middle * 9 + rng.randi_range(-2, 2))
			for y: int in range(height):
				var heat := float(y) / maxf(1.0, height)
				var color := P.FIRE_1
				if heat < 0.25:
					color = P.FIRE_4 if middle > 0.5 else P.FIRE_3
				elif heat < 0.5:
					color = P.FIRE_3 if middle > 0.3 else P.FIRE_2
				elif heat < 0.8:
					color = P.FIRE_2
				Pixel.px(img, x, 12 - y, color)
		# A spark or two.
		for i: int in range(2):
			Pixel.px(img, rng.randi_range(7, 19), rng.randi_range(0, 3), P.FIRE_3)
		frames.append(img)
	return frames


## A ginger cat asleep by the hearth, with its tail up or down.
static func cat_frames() -> Array[Image]:
	var rows := [
		"....................",
		"..oo................",
		".oaaoooooo..........",
		".oaeaaaaaaoo........",
		"oaaaaaAAaaaao.......",
		"oaaAaaaaaAaaao......",
		".ooaaaaaaaaaaoTTo...",
		"...ooooooooooo......",
	]
	var palette := {"o": P.OUTLINE, "a": P.ORANGE_2, "A": P.ORANGE_1, "e": P.WOOD_0, "T": P.ORANGE_1}
	var frames: Array[Image] = []
	for f: int in range(2):
		var img := Pixel.blank(20, 8)
		Pixel.grid(img, rows, palette)
		if f == 1:
			# Tail flicks up.
			Pixel.px(img, 14, 6, Color(0, 0, 0, 0))
			Pixel.px(img, 15, 6, Color(0, 0, 0, 0))
			Pixel.px(img, 16, 6, Color(0, 0, 0, 0))
			Pixel.px(img, 14, 5, P.OUTLINE)
			Pixel.px(img, 15, 4, P.ORANGE_1)
			Pixel.px(img, 16, 3, P.ORANGE_1)
			Pixel.px(img, 16, 2, P.OUTLINE)
		frames.append(img)
	return frames


## The warm light the fire throws on the floor.
static func hearth_glow() -> Image:
	var img := Pixel.blank(110, 34)
	for y: int in range(34):
		for x: int in range(110):
			var dx := (x - 55.0) / 55.0
			var dy := (y - 2.0) / 32.0
			var d := sqrt(dx * dx + dy * dy)
			if d < 1.0:
				# Banded, not smooth, to keep the pixel look.
				var band := floorf((1.0 - d) * 4.0) / 4.0
				img.set_pixel(x, y, Color(1.0, 0.6, 0.25, 0.10 * band))
	return img


# --- The room ------------------------------------------------------------------


static func _ceiling(img: Image, rng: RandomNumberGenerator) -> void:
	Pixel.rect(img, 0, 0, WIDTH, CEILING + 1, P.WOOD_1)
	Pixel.speckle(img, 0, 0, WIDTH, CEILING, [P.WOOD_1, P.WOOD_0, P.WOOD_2], rng, [6.0, 2.0, 1.0])
	Pixel.hline(img, 0, CEILING, WIDTH, P.WOOD_3)
	Pixel.hline(img, 0, CEILING + 1, WIDTH, P.WOOD_0)


static func _wall(img: Image, rng: RandomNumberGenerator) -> void:
	var left := PARTITION_RIGHT
	var top := CEILING + 2
	var wainscot := 50
	# Plaster, darker up under the ceiling.
	Pixel.rect(img, left, top, WIDTH - left, wainscot - top, P.PLASTER_2)
	Pixel.speckle(img, left, top, WIDTH - left, wainscot - top, [P.PLASTER_2, P.PLASTER_1, P.PLASTER_3], rng, [10.0, 1.5, 1.0])
	Pixel.dither(img, left, top, WIDTH - left, 2, P.PLASTER_0, P.PLASTER_1)
	Pixel.dither(img, left, top + 2, WIDTH - left, 2, P.PLASTER_1, P.PLASTER_2)
	# Timber posts.
	for x: int in [174, 296, 374, 421]:
		Pixel.rect(img, x, top, 4, wainscot - top, P.WOOD_2)
		Pixel.vline(img, x, top, wainscot - top, P.WOOD_3)
		Pixel.vline(img, x + 3, top, wainscot - top, P.WOOD_1)
	# Wainscot: a rail, then upright boards.
	Pixel.rect(img, left, wainscot, WIDTH - left, FLOOR_TOP - wainscot, P.WOOD_3)
	for x: int in range(left, WIDTH, 7):
		Pixel.vline(img, x, wainscot + 2, FLOOR_TOP - wainscot - 3, P.WOOD_2)
		Pixel.vline(img, x + 1, wainscot + 2, FLOOR_TOP - wainscot - 3, P.WOOD_4)
	Pixel.hline(img, left, wainscot, WIDTH - left, P.WOOD_5)
	Pixel.hline(img, left, wainscot + 1, WIDTH - left, P.WOOD_2)
	Pixel.hline(img, left, FLOOR_TOP - 1, WIDTH - left, P.WOOD_1)


static func _floor(img: Image, rng: RandomNumberGenerator) -> void:
	var left := PARTITION_RIGHT
	var y := FLOOR_TOP
	var plank := 4
	var row := 0
	while y < HEIGHT:
		var base: Color = [P.WOOD_3, Color("74492a"), Color("67412a")][row % 3]
		Pixel.rect(img, left, y, WIDTH - left, plank, base)
		for i: int in range(floori((WIDTH - left) / 9.0)):
			Pixel.hline(img, rng.randi_range(left, WIDTH), y + rng.randi_range(1, plank - 2),
				rng.randi_range(4, 14), base.darkened(0.1))
		var joint := left + rng.randi_range(5, 60)
		while joint < WIDTH:
			Pixel.vline(img, joint, y, plank, P.WOOD_1)
			joint += rng.randi_range(50, 95)
		Pixel.hline(img, left, y + plank - 1, WIDTH - left, P.WOOD_1)
		Pixel.hline(img, left, y, WIDTH - left, base.lightened(0.06))
		y += plank
		plank += 1 if row % 2 == 1 else 0
		row += 1
	# Shadow along the foot of the wall.
	Pixel.blend_rect(img, left, FLOOR_TOP, WIDTH - left, 2, Color(0, 0, 0, 0.25))


static func _window(img: Image, r: Rect2i) -> void:
	var radius := r.size.x / 2.0
	var cx := r.position.x + radius
	var arch_bottom := r.position.y + int(radius)
	# Frame, then glass with sky and hills.
	Pixel.ellipse(img, cx, arch_bottom, radius + 2, radius + 2, P.WOOD_1)
	Pixel.rect(img, r.position.x - 2, arch_bottom, r.size.x + 4, r.end.y - arch_bottom + 1, P.WOOD_1)
	Pixel.ellipse(img, cx, arch_bottom, radius, radius, P.SKY_0)
	Pixel.rect(img, r.position.x, arch_bottom, r.size.x, r.end.y - arch_bottom, P.SKY_1)
	for y: int in range(r.position.y, r.end.y):
		for x: int in range(r.position.x, r.end.x):
			var c := img.get_pixel(x, y)
			if c == P.SKY_0 or c == P.SKY_1:
				var t := float(y - r.position.y) / r.size.y
				var sky := P.SKY_0 if t < 0.3 else (P.SKY_1 if t < 0.65 else P.SKY_2)
				if t > 0.55 and t < 0.7 and (x + y) % 2 == 0:
					sky = P.SKY_1
				img.set_pixel(x, y, sky)
	# Far hills and a tree line.
	for x: int in range(r.position.x, r.end.x):
		var hill := r.end.y - 4 - int(2.0 * sin((x - r.position.x) * 0.35))
		Pixel.vline(img, x, hill, r.end.y - hill, P.GREEN_2)
		Pixel.px(img, x, hill, Color("7fa055"))
	Pixel.hline(img, r.position.x, r.end.y - 2, r.size.x, P.GREEN_1)
	Pixel.hline(img, r.position.x, r.end.y - 1, r.size.x, P.GREEN_0)
	# Leading: the cross bars and a diamond lattice hint.
	Pixel.vline(img, int(cx) - 1, r.position.y, r.size.y, P.WOOD_1)
	Pixel.vline(img, int(cx), r.position.y, r.size.y, P.WOOD_2)
	Pixel.hline(img, r.position.x, arch_bottom + 4, r.size.x, P.WOOD_1)
	# Glint.
	for i: int in range(4):
		Pixel.px(img, r.position.x + 3 + i, arch_bottom + 2 - i, P.SKY_2)
	# Sill.
	Pixel.rect(img, r.position.x - 3, r.end.y + 1, r.size.x + 6, 2, P.WOOD_4)
	Pixel.hline(img, r.position.x - 3, r.end.y + 1, r.size.x + 6, P.WOOD_5)
	Pixel.hline(img, r.position.x - 3, r.end.y + 3, r.size.x + 6, P.WOOD_1)
	# A pot of herbs on the second sill.
	if r.position.x > 300:
		Pixel.rect(img, r.position.x + 2, r.end.y - 3, 5, 4, P.ORANGE_0)
		Pixel.hline(img, r.position.x + 2, r.end.y - 3, 5, P.ORANGE_1)
		for i: int in range(5):
			Pixel.px(img, r.position.x + 2 + i, r.end.y - 4 - (i % 2), P.GREEN_2)
		Pixel.px(img, r.position.x + 4, r.end.y - 6, P.GREEN_2)


static func _banner(img: Image, x: int, y: int) -> void:
	Pixel.hline(img, x - 2, y, 18, P.WOOD_1)
	Pixel.px(img, x - 3, y, P.BRASS_1)
	Pixel.px(img, x + 16, y, P.BRASS_1)
	Pixel.rect(img, x, y + 1, 14, 24, P.RED_1)
	Pixel.vline(img, x, y + 1, 24, P.RED_2)
	Pixel.vline(img, x + 13, y + 1, 24, P.RED_0)
	# Swallow-tail end.
	for i: int in range(4):
		Pixel.hline(img, x + 7 - i, y + 25 + i, 1 + i * 0, Color(0, 0, 0, 0))
		Pixel.hline(img, x, y + 25 + i, 7 - i - 1, P.RED_1)
		Pixel.hline(img, x + 8 + i, y + 25 + i, 6 - i, P.RED_1)
	# The guild crest: a gold shield with crossed quills.
	Pixel.rect(img, x + 4, y + 6, 6, 6, P.BRASS_1)
	Pixel.hline(img, x + 5, y + 12, 4, P.BRASS_1)
	Pixel.hline(img, x + 6, y + 13, 2, P.BRASS_1)
	Pixel.rect(img, x + 5, y + 7, 4, 4, P.RED_0)
	Pixel.px(img, x + 6, y + 8, P.BRASS_2)
	Pixel.px(img, x + 7, y + 9, P.BRASS_2)
	Pixel.hline(img, x + 2, y + 3, 10, P.BRASS_0)
	Pixel.hline(img, x + 2, y + 17, 10, P.BRASS_0)


static func _hearth(img: Image, rng: RandomNumberGenerator) -> void:
	var r := HEARTH
	var breast := Rect2i(r.position.x + 6, r.position.y, r.size.x - 12, 26)
	_stones(img, breast, rng)
	# Mantel shelf.
	var mantel_y := breast.end.y
	Pixel.rect(img, r.position.x - 2, mantel_y, r.size.x + 4, 3, P.WOOD_3)
	Pixel.hline(img, r.position.x - 2, mantel_y, r.size.x + 4, P.WOOD_5)
	Pixel.hline(img, r.position.x - 2, mantel_y + 3, r.size.x + 4, P.WOOD_1)
	# Surround and the dark firebox.
	var surround := Rect2i(r.position.x, mantel_y + 4, r.size.x, FLOOR_TOP + 2 - mantel_y - 4)
	_stones(img, surround, rng)
	var fb := FIREBOX
	Pixel.ellipse(img, fb.position.x + fb.size.x / 2.0, fb.position.y + 4, fb.size.x / 2.0, 5, P.IRON_0)
	Pixel.rect(img, fb.position.x, fb.position.y + 4, fb.size.x, fb.size.y - 4, P.IRON_0)
	Pixel.dither(img, fb.position.x + 2, fb.end.y - 6, fb.size.x - 4, 5, P.IRON_0, P.FIRE_0)
	# Hearthstone.
	Pixel.rect(img, r.position.x - 3, FLOOR_TOP + 2, r.size.x + 6, 3, P.STONE_2)
	Pixel.hline(img, r.position.x - 3, FLOOR_TOP + 2, r.size.x + 6, P.STONE_3)
	Pixel.hline(img, r.position.x - 3, FLOOR_TOP + 4, r.size.x + 6, P.STONE_0)
	# Antlers above the mantel.
	var ax := r.position.x + floori(r.size.x / 2.0)
	var ay := r.position.y + 10
	Pixel.ellipse(img, ax + 0.5, ay + 3, 3, 3, P.WOOD_2)
	Pixel.rect(img, ax - 1, ay + 1, 3, 4, P.FUR_1)
	for side: int in [-1, 1]:
		for i: int in range(9):
			Pixel.px(img, ax + side * (2 + i), ay + 1 - floori(i / 2.0), P.CREAM_1)
		Pixel.px(img, ax + side * 5, ay - 3, P.CREAM_1)
		Pixel.px(img, ax + side * 5, ay - 4, P.CREAM_0)
		Pixel.px(img, ax + side * 8, ay - 5, P.CREAM_1)
		Pixel.px(img, ax + side * 8, ay - 6, P.CREAM_0)
	# Candles and a jug on the mantel.
	for cx: int in [r.position.x + 2, r.end.x - 4]:
		Pixel.rect(img, cx, mantel_y - 4, 2, 4, P.CREAM_2)
		Pixel.px(img, cx, mantel_y - 5, P.FIRE_3)
		Pixel.px(img, cx + 1, mantel_y - 6, P.FIRE_4)
	Pixel.rect(img, r.position.x + 10, mantel_y - 4, 3, 4, P.BLUE_1)
	Pixel.px(img, r.position.x + 11, mantel_y - 5, P.BLUE_2)


static func _stones(img: Image, r: Rect2i, rng: RandomNumberGenerator) -> void:
	Pixel.rect(img, r.position.x, r.position.y, r.size.x, r.size.y, P.STONE_0)
	var y := r.position.y
	var row := 0
	while y < r.end.y:
		var x := r.position.x - (3 if row % 2 == 1 else 0)
		while x < r.end.x:
			var w := rng.randi_range(5, 8)
			var tone: Color = [P.STONE_1, P.STONE_2, P.STONE_2, P.STONE_3][rng.randi_range(0, 3)]
			var bx := maxi(x, r.position.x)
			var bw := mini(x + w - 1, r.end.x) - bx
			if bw > 0:
				Pixel.rect(img, bx, y, bw, 3, tone)
				Pixel.hline(img, bx, y, bw, tone.lightened(0.12))
			x += w
		y += 4
		row += 1


static func _shelves(img: Image, rng: RandomNumberGenerator) -> void:
	for shelf_y: int in [33, 43]:
		Pixel.rect(img, 340, shelf_y, 30, 2, P.WOOD_4)
		Pixel.hline(img, 340, shelf_y + 2, 30, P.WOOD_1)
		Pixel.px(img, 342, shelf_y + 3, P.WOOD_2)
		Pixel.px(img, 367, shelf_y + 3, P.WOOD_2)
	# Books on the top shelf.
	var x := 342
	for spine: Color in [P.RED_1, P.BLUE_1, P.GREEN_1, P.CREAM_0, P.RED_0, P.PURPLE_1]:
		var h := rng.randi_range(5, 7)
		Pixel.rect(img, x, 33 - h, 2, h, spine)
		Pixel.px(img, x, 33 - h + 1, P.BRASS_1)
		x += 2
	Pixel.rect(img, x + 1, 29, 5, 4, P.STONE_3)
	Pixel.px(img, x + 2, 30, P.STONE_0)
	Pixel.px(img, x + 4, 30, P.STONE_0)
	# Bottles and jars on the lower shelf.
	for b: Array in [[343, P.GREEN_1], [347, P.BLUE_1], [351, P.RED_1], [357, P.CREAM_0], [362, P.GREEN_2]]:
		var bx: int = b[0]
		Pixel.rect(img, bx, 39, 3, 4, b[1])
		Pixel.px(img, bx + 1, 38, b[1])
		Pixel.px(img, bx + 1, 37, P.WOOD_2)
		Pixel.px(img, bx, 40, (b[1] as Color).lightened(0.3))


static func _door(img: Image) -> void:
	var r := DOOR
	var radius := r.size.x / 2.0
	var cx := r.position.x + radius
	var arch := r.position.y + int(radius)
	# Stone surround.
	Pixel.ellipse(img, cx, arch, radius + 3, radius + 3, P.STONE_2)
	Pixel.rect(img, r.position.x - 3, arch, r.size.x + 6, r.end.y - arch, P.STONE_2)
	Pixel.ellipse(img, cx, arch, radius + 1, radius + 1, P.STONE_0)
	# Planks.
	Pixel.ellipse(img, cx, arch, radius, radius, P.WOOD_3)
	Pixel.rect(img, r.position.x, arch, r.size.x, r.end.y - arch, P.WOOD_3)
	for y: int in range(r.position.y, r.end.y):
		for x: int in range(r.position.x, r.end.x):
			if img.get_pixel(x, y) != P.WOOD_3:
				continue
			var plank := (x - r.position.x) % 5
			if plank == 0:
				img.set_pixel(x, y, P.WOOD_1)
			elif plank == 1:
				img.set_pixel(x, y, P.WOOD_4)
	Pixel.vline(img, int(cx), r.position.y, r.size.y, P.WOOD_0)
	# Iron straps and studs.
	for y: int in [arch + 2, r.end.y - 8]:
		Pixel.hline(img, r.position.x, y, r.size.x, P.IRON_1)
		Pixel.hline(img, r.position.x, y + 1, r.size.x, P.IRON_0)
		for x: int in range(r.position.x + 2, r.end.x, 4):
			Pixel.px(img, x, y, P.IRON_2)
	# Ring handles.
	for side: int in [-4, 3]:
		Pixel.frame(img, int(cx) + side, arch + 9, 3, 4, P.BRASS_1)
	# Light under the door.
	Pixel.hline(img, r.position.x + 1, r.end.y - 1, r.size.x - 2, P.FIRE_3.darkened(0.2))
	# A mat in front.
	Pixel.rect(img, r.position.x + 2, FLOOR_TOP + 1, r.size.x - 4, 3, P.RED_0)
	Pixel.hline(img, r.position.x + 2, FLOOR_TOP + 1, r.size.x - 4, P.RED_1)


static func _sconce(img: Image, x: int, y: int) -> void:
	Pixel.rect(img, x, y + 3, 3, 1, P.IRON_1)
	Pixel.vline(img, x + 1, y + 4, 3, P.IRON_0)
	Pixel.rect(img, x, y, 3, 3, P.CREAM_2)
	Pixel.px(img, x + 1, y - 1, P.FIRE_3)
	Pixel.px(img, x + 1, y - 2, P.FIRE_4)
	# Warm halo on the wall.
	for i: int in range(1, 6):
		var a := 0.07 * (6 - i) / 5.0
		Pixel.blend_rect(img, x + 1 - i, y - 2 - i, 1 + i * 2, 1 + i * 2, Color(1.0, 0.8, 0.45, a))


static func _rug(img: Image) -> void:
	var r := Rect2i(232, 88, 70, 11)
	Pixel.rect(img, r.position.x, r.position.y, r.size.x, r.size.y, P.RED_1)
	Pixel.frame(img, r.position.x + 1, r.position.y + 1, r.size.x - 2, r.size.y - 2, P.BRASS_0)
	for x: int in range(r.position.x + 4, r.end.x - 4, 6):
		Pixel.px(img, x, r.position.y + 5, P.BRASS_1)
		Pixel.px(img, x + 1, r.position.y + 4, P.CREAM_1)
		Pixel.px(img, x + 1, r.position.y + 6, P.CREAM_1)
		Pixel.px(img, x + 2, r.position.y + 5, P.BRASS_1)
	Pixel.hline(img, r.position.x, r.position.y, r.size.x, P.RED_2)
	Pixel.hline(img, r.position.x, r.end.y - 1, r.size.x, P.RED_0)
	for x: int in range(r.position.x, r.end.x, 2):
		Pixel.px(img, x, r.position.y - 1, P.CREAM_0)


## Slanting light from the windows across the wainscot and floor.
static func _sunlight(img: Image) -> void:
	for window: Rect2i in WINDOWS:
		for y: int in range(window.end.y + 4, HEIGHT):
			var shift := int((y - window.end.y) * 0.9)
			var x0 := window.position.x + 4 + shift
			Pixel.blend_rect(img, x0, y, window.size.x - 4, 1, P.SUNLIGHT)


static func _table(img: Image, top: Rect2i) -> void:
	var x := top.position.x
	var y := top.position.y
	var w := top.size.x
	# Legs.
	for lx: int in [x + 2, x + w - 5]:
		Pixel.rect(img, lx, y + 6, 3, 9, P.WOOD_2)
		Pixel.vline(img, lx, y + 6, 9, P.WOOD_3)
		Pixel.vline(img, lx + 2, y + 6, 9, P.WOOD_1)
	# Top surface and the front edge.
	Pixel.rect(img, x, y, w, top.size.y, P.WOOD_4)
	Pixel.hline(img, x, y, w, P.WOOD_5)
	Pixel.hline(img, x + 4, y + 2, w - 12, Color("925f38"))
	Pixel.rect(img, x - 1, y + top.size.y, w + 2, 3, P.WOOD_3)
	Pixel.hline(img, x - 1, y + top.size.y, w + 2, P.WOOD_6)
	Pixel.hline(img, x - 1, y + top.size.y + 3, w + 2, P.WOOD_1)
	# Its shadow on the floor.
	Pixel.blend_rect(img, x + 1, y + 15, w - 2, 2, Color(0, 0, 0, 0.25))


static func _tankard(img: Image, x: int, y: int) -> void:
	Pixel.rect(img, x, y, 4, 4, P.STEEL_1)
	Pixel.vline(img, x, y, 4, P.STEEL_2)
	Pixel.hline(img, x, y, 4, P.CREAM_2)
	Pixel.px(img, x + 4, y + 1, P.STEEL_0)
	Pixel.px(img, x + 5, y + 2, P.STEEL_0)
	Pixel.px(img, x + 4, y + 3, P.STEEL_0)


static func _plate(img: Image, x: int, y: int) -> void:
	Pixel.rect(img, x, y + 1, 9, 2, P.CREAM_1)
	Pixel.hline(img, x + 1, y, 7, P.CREAM_2)
	Pixel.rect(img, x + 2, y, 3, 1, P.ORANGE_1)
	Pixel.rect(img, x + 5, y - 1, 2, 2, P.BRASS_1)


static func _candle(img: Image, x: int, y: int) -> void:
	Pixel.rect(img, x - 1, y + 5, 5, 1, P.BRASS_0)
	Pixel.rect(img, x, y + 1, 3, 4, P.CREAM_2)
	Pixel.px(img, x + 1, y, P.FIRE_3)
	Pixel.px(img, x + 1, y - 1, P.FIRE_4)


static func _map_scroll(img: Image, x: int, y: int) -> void:
	Pixel.rect(img, x, y, 10, 2, P.CREAM_1)
	Pixel.hline(img, x, y, 10, P.CREAM_2)
	Pixel.px(img, x + 3, y + 1, P.RED_1)
	Pixel.px(img, x + 6, y, P.BLUE_1)
	Pixel.vline(img, x - 1, y - 1, 3, P.WOOD_4)
	Pixel.vline(img, x + 10, y - 1, 3, P.WOOD_4)


## The clerk's side: a panelled partition with the quest board on it.
static func _partition(img: Image, rng: RandomNumberGenerator) -> void:
	var top := CEILING + 2
	Pixel.rect(img, 0, top, PARTITION_RIGHT, HEIGHT - top, P.WOOD_2)
	for x: int in range(0, PARTITION_RIGHT, 9):
		Pixel.vline(img, x, top, HEIGHT - top, P.WOOD_1)
		Pixel.vline(img, x + 1, top, HEIGHT - top, P.WOOD_3)
	Pixel.speckle(img, 0, top, PARTITION_RIGHT, 1, [P.WOOD_1, P.WOOD_0], rng)
	# The post at its end.
	Pixel.rect(img, PARTITION_RIGHT - 3, top, 6, HEIGHT - top, P.WOOD_3)
	Pixel.vline(img, PARTITION_RIGHT - 3, top, HEIGHT - top, P.WOOD_5)
	Pixel.vline(img, PARTITION_RIGHT + 2, top, HEIGHT - top, P.WOOD_0)
	Pixel.blend_rect(img, PARTITION_RIGHT + 3, top, 3, FLOOR_TOP - top, Color(0, 0, 0, 0.18))

	# Board frame.
	var frame := Rect2i(CORK.position.x - 5, PLAQUE.end.y - 2, CORK.size.x + 10, CORK.end.y + 5 - (PLAQUE.end.y - 2))
	Pixel.blend_rect(img, frame.position.x + 2, frame.position.y + 2, frame.size.x, frame.size.y, Color(0, 0, 0, 0.3))
	Pixel.rect(img, frame.position.x, frame.position.y, frame.size.x, frame.size.y, P.WOOD_4)
	Pixel.frame(img, frame.position.x, frame.position.y, frame.size.x, frame.size.y, P.WOOD_1)
	Pixel.hline(img, frame.position.x + 1, frame.position.y + 1, frame.size.x - 2, P.WOOD_6)
	Pixel.vline(img, frame.position.x + 1, frame.position.y + 1, frame.size.y - 2, P.WOOD_5)
	Pixel.frame(img, CORK.position.x - 1, CORK.position.y - 1, CORK.size.x + 2, CORK.size.y + 2, P.WOOD_1)
	# Cork.
	Pixel.speckle(img, CORK.position.x, CORK.position.y, CORK.size.x, CORK.size.y,
		[P.CORK_2, P.CORK_1, P.CORK_3, P.CORK_0], rng, [6.0, 3.0, 1.5, 1.0])
	Pixel.blend_rect(img, CORK.position.x, CORK.position.y, CORK.size.x, 2, Color(0, 0, 0, 0.2))
	Pixel.blend_rect(img, CORK.position.x, CORK.position.y, 2, CORK.size.y, Color(0, 0, 0, 0.15))
	# Old pin holes and a torn corner of a notice long gone.
	for i: int in range(26):
		Pixel.px(img, CORK.position.x + rng.randi_range(2, CORK.size.x - 3),
			CORK.position.y + rng.randi_range(2, CORK.size.y - 3), P.CORK_0.darkened(0.3))
	Pixel.rect(img, CORK.end.x - 9, CORK.end.y - 6, 5, 3, P.CREAM_0)
	Pixel.px(img, CORK.end.x - 7, CORK.end.y - 7, P.RED_1)
	# The plaque the board's name is written on.
	Pixel.rect(img, PLAQUE.position.x, PLAQUE.position.y, PLAQUE.size.x, PLAQUE.size.y, P.WOOD_1)
	Pixel.frame(img, PLAQUE.position.x, PLAQUE.position.y, PLAQUE.size.x, PLAQUE.size.y, P.BRASS_0)
	Pixel.hline(img, PLAQUE.position.x + 1, PLAQUE.position.y + 1, PLAQUE.size.x - 2, P.WOOD_2)
	for corner: Vector2i in [PLAQUE.position + Vector2i(2, 2), PLAQUE.position + Vector2i(PLAQUE.size.x - 3, 2),
			PLAQUE.position + Vector2i(2, PLAQUE.size.y - 3), PLAQUE.end - Vector2i(3, 3)]:
		Pixel.px(img, corner.x, corner.y, P.BRASS_2)
