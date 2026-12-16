extends RefCounted
## Paints the guild hall as the clerk sees it from behind the front desk
## (UXD-1, UXD-2): the back wall with its hearth, windows and door; a side
## wall at the left, going away, with the quest board hanging on it; tables
## in the middle distance; and the near edge of the counter along the bottom.
## Also paints the desk's boards. A placeholder for a drawn scene: the marks
## (the rectangles below, and the spots in hall_scene.gd) are what a drawn
## hall has to keep.
##
## Everything is painted at art size (one art pixel = Pixel.SCALE screen
## pixels) on the stage's 640-wide grid, with Picture.EXTRA_ROWS more rows of
## ceiling above the stage for a taller window. The layers are separate
## images so people can stand between them: the backdrop, then people at the
## tables, then the tables, then people at the counter, then the counter.

const Pixel := preload("res://ui/art/pixel.gd")
const P := preload("res://ui/art/palette.gd")
const Picture := preload("res://ui/picture.gd")

## Rows painted above the stage's top edge.
const TOP := Picture.EXTRA_ROWS
## The whole scene in art pixels: the hall takes 216 rows of the stage, three
## fifths of it, and the desk the rest (desk redesign DR-3). The back wall is
## as tall as ever; the floor is shallower, the tables forward. The counter and
## the lower half of the door lie in the bottom 108 rows, the strip a lean
## onto the desk leaves (desk build brief, DB-3).
const WIDTH := 640
const STAGE_ROWS := 216
const HEIGHT := TOP + STAGE_ROWS

## The ceiling's beams come down to here.
const CEILING := TOP + 20
## Where the hall's back wall meets the floor.
const FLOOR_TOP := TOP + 150
## The rail along the top of the wainscot.
const WAINSCOT := TOP + 122
## The far edge of the counter. Anyone standing behind it is hidden below this.
const COUNTER_TOP := TOP + 200

## The side wall at the left runs from the picture's edge back to the corner
## at this x, where it meets the back wall.
const CORNER := 84
## How far the side wall's ceiling and floor lines climb and fall between the
## corner and the picture's left edge.
const SIDE_RISE := 26
const SIDE_FALL := 62
## The quest board on the side wall, going away (UXD-2): its frame's four
## corners, and the box round its cork, about 40 by 28.
const BOARD := [Vector2i(16, TOP + 78), Vector2i(64, TOP + 86), Vector2i(64, TOP + 122), Vector2i(16, TOP + 130)]
const CORK := Rect2i(20, TOP + 86, 40, 36)

const WINDOWS := [Rect2i(116, TOP + 46, 36, 58), Rect2i(372, TOP + 46, 36, 58)]
const HEARTH := Rect2i(214, TOP + 40, 92, 110)
const FIREBOX := Rect2i(240, TOP + 110, 40, 40)
const DOOR := Rect2i(566, TOP + 66, 52, 84)
## Where the calendar and the tally slate hang, beside the door (B1).
const CALENDAR := Rect2i(500, TOP + 50, 48, 54)
const SLATE := Rect2i(446, TOP + 58, 38, 26)
## Tables people sit behind: the top surface's rectangle.
const TABLES := [Rect2i(168, TOP + 178, 118, 7), Rect2i(392, TOP + 178, 118, 7)]


static func backdrop() -> Image:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1873
	var img := Pixel.blank(WIDTH, HEIGHT)
	_wall(img, rng)
	_floor(img, rng)
	for window: Rect2i in WINDOWS:
		_window(img, window)
	_banner(img, 178, TOP + 40)
	_hearth(img, rng)
	_shelves(img, rng)
	_door(img)
	_sconce(img, 196, TOP + 70)
	_sconce(img, 330, TOP + 70)
	_sconce(img, 428, TOP + 70)
	_rug(img)
	_sunlight(img)
	_side_wall(img, rng)
	_ceiling(img, rng)
	return img


## Tables and the things on them, over the people sitting behind them.
static func tables() -> Image:
	var img := Pixel.blank(WIDTH, HEIGHT)
	for table: Rect2i in TABLES:
		_table(img, table)
	# Things left on the tables.
	var a: Rect2i = TABLES[0]
	var b: Rect2i = TABLES[1]
	_tankard(img, a.position.x + 12, a.position.y - 3)
	_tankard(img, a.position.x + 84, a.position.y - 3)
	_plate(img, a.position.x + 44, a.position.y - 1)
	_candle(img, b.position.x + 78, b.position.y - 6)
	_tankard(img, b.position.x + 18, b.position.y - 3)
	_map_scroll(img, b.position.x + 40, b.position.y - 2)
	return img


## The near counter edge, across the whole width, and what stands on it.
static func counter() -> Image:
	var img := Pixel.blank(WIDTH, HEIGHT)
	var y := COUNTER_TOP
	Pixel.hline(img, 0, y, WIDTH, P.WOOD_0)
	Pixel.rect(img, 0, y + 1, WIDTH, 2, P.WOOD_6)
	Pixel.rect(img, 0, y + 3, WIDTH, HEIGHT - y - 3, P.WOOD_5)
	Pixel.hline(img, 0, y + 5, WIDTH, P.WOOD_4)
	Pixel.hline(img, 0, HEIGHT - 1, WIDTH, P.WOOD_2)
	# The bell customers ring.
	var bx := 600
	Pixel.rect(img, bx - 5, y - 1, 11, 1, P.WOOD_1)
	Pixel.ellipse(img, bx + 0.5, y - 2.5, 5.0, 5.0, P.BRASS_1)
	Pixel.rect(img, bx - 5, y - 1, 11, 2, P.BRASS_0)
	Pixel.rect(img, bx - 1, y - 7, 2, 2, P.BRASS_2)
	Pixel.px(img, bx, y - 9, P.BRASS_0)
	# Ink and quill at the left end.
	Pixel.rect(img, 30, y - 6, 8, 6, P.IRON_1)
	Pixel.hline(img, 30, y - 6, 8, P.IRON_2)
	Pixel.rect(img, 32, y - 8, 4, 2, P.IRON_0)
	for i: int in range(11):
		Pixel.px(img, 35 + i, y - 9 - i, P.CREAM_2 if i > 3 else P.CREAM_1)
		Pixel.px(img, 36 + i, y - 9 - i, P.CREAM_1)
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
	var w := FIREBOX.size.x
	var h := FIREBOX.size.y
	for f: int in range(4):
		var img := Pixel.blank(w, h)
		# Logs.
		Pixel.rect(img, 5, h - 5, w - 10, 3, P.WOOD_1)
		Pixel.rect(img, 8, h - 7, w - 16, 2, P.WOOD_2)
		Pixel.hline(img, 6, h - 2, w - 12, P.FIRE_0)
		# Flame columns.
		for x: int in range(7, w - 7):
			var middle := 1.0 - absf(x - w / 2.0) / (w / 2.0 - 6.0)
			var height := int(5 + middle * 17 + rng.randi_range(-3, 3))
			for y: int in range(height):
				var heat := float(y) / maxf(1.0, height)
				var color := P.FIRE_1
				if heat < 0.25:
					color = P.FIRE_4 if middle > 0.5 else P.FIRE_3
				elif heat < 0.5:
					color = P.FIRE_3 if middle > 0.3 else P.FIRE_2
				elif heat < 0.8:
					color = P.FIRE_2
				Pixel.px(img, x, h - 7 - y, color)
		# A spark or two.
		for i: int in range(3):
			Pixel.px(img, rng.randi_range(10, w - 10), rng.randi_range(4, 12), P.FIRE_3)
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
	var img := Pixel.blank(180, 56)
	for y: int in range(56):
		for x: int in range(180):
			var dx := (x - 90.0) / 90.0
			var dy := (y - 3.0) / 53.0
			var d := sqrt(dx * dx + dy * dy)
			if d < 1.0:
				# Banded, not smooth, to keep the pixel look.
				var band := floorf((1.0 - d) * 4.0) / 4.0
				img.set_pixel(x, y, Color(1.0, 0.6, 0.25, 0.10 * band))
	return img


# --- The room ------------------------------------------------------------------

## The beams over the hall, drawn last so the walls run up under them.
static func _ceiling(img: Image, rng: RandomNumberGenerator) -> void:
	Pixel.rect(img, 0, 0, WIDTH, CEILING + 1, P.WOOD_1)
	Pixel.speckle(img, 0, 0, WIDTH, CEILING, [P.WOOD_1, P.WOOD_0, P.WOOD_2], rng, [6.0, 2.0, 1.0])
	# Cross beams going away, and the one along the back wall.
	for x: int in range(40, WIDTH, 120):
		Pixel.rect(img, x, 0, 8, CEILING, P.WOOD_2)
		Pixel.vline(img, x, 0, CEILING, P.WOOD_3)
		Pixel.vline(img, x + 7, 0, CEILING, P.WOOD_0)
	Pixel.rect(img, 0, CEILING - 3, WIDTH, 3, P.WOOD_2)
	Pixel.hline(img, 0, CEILING, WIDTH, P.WOOD_3)
	Pixel.hline(img, 0, CEILING + 1, WIDTH, P.WOOD_0)


static func _wall(img: Image, rng: RandomNumberGenerator) -> void:
	var left := CORNER
	var top := CEILING + 2
	var wainscot := WAINSCOT
	# Plaster, darker up under the ceiling.
	Pixel.rect(img, left, top, WIDTH - left, wainscot - top, P.PLASTER_2)
	Pixel.speckle(img, left, top, WIDTH - left, wainscot - top, [P.PLASTER_2, P.PLASTER_1, P.PLASTER_3], rng, [10.0, 1.5, 1.0])
	Pixel.dither(img, left, top, WIDTH - left, 3, P.PLASTER_0, P.PLASTER_1)
	Pixel.dither(img, left, top + 3, WIDTH - left, 3, P.PLASTER_1, P.PLASTER_2)
	# Timber posts.
	for x: int in [CORNER, 168, 350, 432, 556, 630]:
		Pixel.rect(img, x, top, 6, wainscot - top, P.WOOD_2)
		Pixel.vline(img, x, top, wainscot - top, P.WOOD_3)
		Pixel.vline(img, x + 5, top, wainscot - top, P.WOOD_1)
	# Wainscot: a rail, then upright boards.
	Pixel.rect(img, left, wainscot, WIDTH - left, FLOOR_TOP - wainscot, P.WOOD_3)
	for x: int in range(left, WIDTH, 9):
		Pixel.vline(img, x, wainscot + 3, FLOOR_TOP - wainscot - 4, P.WOOD_2)
		Pixel.vline(img, x + 1, wainscot + 3, FLOOR_TOP - wainscot - 4, P.WOOD_4)
	Pixel.rect(img, left, wainscot, WIDTH - left, 2, P.WOOD_5)
	Pixel.hline(img, left, wainscot + 2, WIDTH - left, P.WOOD_2)
	Pixel.hline(img, left, FLOOR_TOP - 1, WIDTH - left, P.WOOD_1)


static func _floor(img: Image, rng: RandomNumberGenerator) -> void:
	var y := FLOOR_TOP
	var plank := 5
	var row := 0
	while y < HEIGHT:
		var base: Color = [P.WOOD_3, Color("74492a"), Color("67412a")][row % 3]
		Pixel.rect(img, 0, y, WIDTH, plank, base)
		for i: int in range(floori(WIDTH / 9.0)):
			Pixel.hline(img, rng.randi_range(0, WIDTH), y + rng.randi_range(1, plank - 2),
				rng.randi_range(4, 18), base.darkened(0.1))
		var joint := rng.randi_range(5, 80)
		while joint < WIDTH:
			Pixel.vline(img, joint, y, plank, P.WOOD_1)
			joint += rng.randi_range(70, 130)
		Pixel.hline(img, 0, y + plank - 1, WIDTH, P.WOOD_1)
		Pixel.hline(img, 0, y, WIDTH, base.lightened(0.06))
		y += plank
		plank += 1 if row % 2 == 1 else 0
		row += 1
	# Shadow along the foot of the wall.
	Pixel.blend_rect(img, CORNER, FLOOR_TOP, WIDTH - CORNER, 3, Color(0, 0, 0, 0.25))


## The y of the side wall's top and foot at x, between the picture's left
## edge and the corner: the lines run to a vanishing point off to the right.
static func side_top(x: int) -> int:
	return CEILING + 2 - roundi(SIDE_RISE * (1.0 - float(x) / CORNER))


static func side_foot(x: int) -> int:
	return FLOOR_TOP + roundi(SIDE_FALL * (1.0 - float(x) / CORNER))


## The side wall at the left, going away to the corner, panelled, with the
## quest board hanging on it (UXD-2).
static func _side_wall(img: Image, rng: RandomNumberGenerator) -> void:
	for x: int in range(CORNER):
		var top := side_top(x)
		var foot := side_foot(x)
		var rail := top + roundi((foot - top) * 0.72)
		Pixel.vline(img, x, top, rail - top, P.PLASTER_1 if x % 2 == 0 else P.PLASTER_0)
		Pixel.vline(img, x, rail, foot - rail, P.WOOD_2)
		Pixel.px(img, x, rail, P.WOOD_4)
		Pixel.px(img, x, foot - 1, P.WOOD_0)
		# Posts, wider the nearer they are.
		if x in [0, 1, 2, 3, 4, 5, 6, 40, 41, 42, 43, 72, 73, 74]:
			Pixel.vline(img, x, top, foot - top, P.WOOD_2 if x not in [0, 40, 72] else P.WOOD_3)
	Pixel.speckle(img, 0, FLOOR_TOP + SIDE_FALL, 1, 1, [P.WOOD_1], rng)
	# The corner post.
	Pixel.rect(img, CORNER - 2, CEILING + 2, 5, FLOOR_TOP - CEILING - 2, P.WOOD_2)
	Pixel.vline(img, CORNER + 2, CEILING + 2, FLOOR_TOP - CEILING - 2, P.WOOD_0)
	Pixel.blend_rect(img, CORNER + 3, CEILING + 2, 4, FLOOR_TOP - CEILING - 2, Color(0, 0, 0, 0.18))
	# The board: a frame and its cork, each column a little shorter than the last.
	var near_top: Vector2i = BOARD[0]
	var far_top: Vector2i = BOARD[1]
	var far_foot: Vector2i = BOARD[2]
	var near_foot: Vector2i = BOARD[3]
	for x: int in range(near_top.x, far_top.x + 1):
		var t := float(x - near_top.x) / float(far_top.x - near_top.x)
		var y0 := roundi(lerpf(near_top.y, far_top.y, t))
		var y1 := roundi(lerpf(near_foot.y, far_foot.y, t))
		Pixel.blend_px(img, x + 2, y1 + 1, Color(0, 0, 0, 0.3))
		Pixel.vline(img, x, y0, y1 - y0, P.WOOD_4)
		if x - near_top.x >= 3 and far_top.x - x >= 3:
			for y: int in range(y0 + 3, y1 - 3):
				var grain := rng.randf()
				Pixel.px(img, x, y, P.CORK_2 if grain < 0.55 else (P.CORK_1 if grain < 0.8 else (P.CORK_3 if grain < 0.92 else P.CORK_0)))
			Pixel.px(img, x, y0 + 2, P.WOOD_1)
			Pixel.px(img, x, y1 - 3, P.WOOD_1)
		Pixel.px(img, x, y0, P.WOOD_6)
		Pixel.px(img, x, y1 - 1, P.WOOD_1)
	Pixel.vline(img, near_top.x, near_top.y, near_foot.y - near_top.y, P.WOOD_1)
	Pixel.vline(img, far_top.x, far_top.y, far_foot.y - far_top.y, P.WOOD_1)


## Where a point on the board's cork is on screen, in art pixels: (0, 0) is
## the cork's near top corner and (1, 1) its far bottom corner.
static func on_cork(u: float, v: float) -> Vector2:
	var near_top := Vector2(BOARD[0]) + Vector2(4, 4)
	var far_top := Vector2(BOARD[1]) + Vector2(-4, 4)
	var far_foot := Vector2(BOARD[2]) + Vector2(-4, -4)
	var near_foot := Vector2(BOARD[3]) + Vector2(4, -4)
	return near_top.lerp(far_top, u).lerp(near_foot.lerp(far_foot, u), v)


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
	if r.position.x > 300 and false:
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
	var breast := Rect2i(r.position.x + 10, CEILING + 2, r.size.x - 20, r.position.y + 44 - CEILING - 2)
	_stones(img, breast, rng)
	# Mantel shelf.
	var mantel_y := breast.end.y
	Pixel.rect(img, r.position.x - 3, mantel_y, r.size.x + 6, 5, P.WOOD_3)
	Pixel.hline(img, r.position.x - 3, mantel_y, r.size.x + 6, P.WOOD_5)
	Pixel.hline(img, r.position.x - 3, mantel_y + 5, r.size.x + 6, P.WOOD_1)
	# Surround and the dark firebox.
	var surround := Rect2i(r.position.x, mantel_y + 6, r.size.x, FLOOR_TOP + 2 - mantel_y - 6)
	_stones(img, surround, rng)
	var fb := FIREBOX
	Pixel.ellipse(img, fb.position.x + fb.size.x / 2.0, fb.position.y + 8, fb.size.x / 2.0, 9, P.IRON_0)
	Pixel.rect(img, fb.position.x, fb.position.y + 8, fb.size.x, fb.size.y - 8, P.IRON_0)
	Pixel.dither(img, fb.position.x + 3, fb.end.y - 9, fb.size.x - 6, 8, P.IRON_0, P.FIRE_0)
	# Hearthstone.
	Pixel.rect(img, r.position.x - 5, FLOOR_TOP + 2, r.size.x + 10, 5, P.STONE_2)
	Pixel.hline(img, r.position.x - 5, FLOOR_TOP + 2, r.size.x + 10, P.STONE_3)
	Pixel.hline(img, r.position.x - 5, FLOOR_TOP + 6, r.size.x + 10, P.STONE_0)
	# Antlers above the mantel.
	var ax := r.position.x + floori(r.size.x / 2.0)
	var ay := mantel_y - 22
	Pixel.ellipse(img, ax + 0.5, ay + 5, 5, 5, P.WOOD_2)
	Pixel.rect(img, ax - 2, ay + 2, 5, 7, P.FUR_1)
	for side: int in [-1, 1]:
		for i: int in range(16):
			Pixel.px(img, ax + side * (3 + i), ay + 2 - floori(i / 2.0), P.CREAM_1)
			Pixel.px(img, ax + side * (3 + i), ay + 3 - floori(i / 2.0), P.CREAM_0)
		for tine: int in [8, 13]:
			Pixel.vline(img, ax + side * tine, ay - 8 - tine / 4, 6, P.CREAM_1)
	# Candles and a jug on the mantel.
	for cx: int in [r.position.x + 4, r.end.x - 7]:
		Pixel.rect(img, cx, mantel_y - 7, 3, 7, P.CREAM_2)
		Pixel.px(img, cx + 1, mantel_y - 8, P.FIRE_3)
		Pixel.px(img, cx + 1, mantel_y - 9, P.FIRE_4)
	Pixel.rect(img, r.position.x + 18, mantel_y - 7, 5, 7, P.BLUE_1)
	Pixel.rect(img, r.position.x + 19, mantel_y - 9, 3, 2, P.BLUE_2)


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
	var left := 318
	for shelf_y: int in [TOP + 82, TOP + 100]:
		Pixel.rect(img, left, shelf_y, 30, 2, P.WOOD_4)
		Pixel.hline(img, left, shelf_y + 2, 30, P.WOOD_1)
		Pixel.px(img, left + 2, shelf_y + 3, P.WOOD_2)
		Pixel.px(img, left + 27, shelf_y + 3, P.WOOD_2)
	# Books on the top shelf.
	var x := left + 2
	var top_shelf := TOP + 82
	for spine: Color in [P.RED_1, P.BLUE_1, P.GREEN_1, P.CREAM_0, P.RED_0, P.PURPLE_1]:
		var h := rng.randi_range(7, 10)
		Pixel.rect(img, x, top_shelf - h, 3, h, spine)
		Pixel.px(img, x + 1, top_shelf - h + 2, P.BRASS_1)
		x += 3
	Pixel.rect(img, x + 2, top_shelf - 5, 6, 5, P.STONE_3)
	Pixel.px(img, x + 3, top_shelf - 4, P.STONE_0)
	Pixel.px(img, x + 6, top_shelf - 4, P.STONE_0)
	# Bottles and jars on the lower shelf.
	var low := TOP + 100
	for b: Array in [[left + 3, P.GREEN_1], [left + 8, P.BLUE_1], [left + 13, P.RED_1], [left + 19, P.CREAM_0], [left + 24, P.GREEN_2]]:
		var bx: int = b[0]
		Pixel.rect(img, bx, low - 6, 4, 6, b[1])
		Pixel.rect(img, bx + 1, low - 8, 2, 2, b[1])
		Pixel.px(img, bx + 1, low - 9, P.WOOD_2)
		Pixel.px(img, bx, low - 5, (b[1] as Color).lightened(0.3))


static func _door(img: Image) -> void:
	var r := DOOR
	var radius := r.size.x / 2.0
	var cx := r.position.x + radius
	var arch := r.position.y + int(radius)
	# Stone surround.
	Pixel.ellipse(img, cx, arch, radius + 4, radius + 4, P.STONE_2)
	Pixel.rect(img, r.position.x - 4, arch, r.size.x + 8, r.end.y - arch, P.STONE_2)
	Pixel.ellipse(img, cx, arch, radius + 1, radius + 1, P.STONE_0)
	# Planks.
	Pixel.ellipse(img, cx, arch, radius, radius, P.WOOD_3)
	Pixel.rect(img, r.position.x, arch, r.size.x, r.end.y - arch, P.WOOD_3)
	for y: int in range(r.position.y, r.end.y):
		for x: int in range(r.position.x, r.end.x):
			if img.get_pixel(x, y) != P.WOOD_3:
				continue
			var plank := (x - r.position.x) % 7
			if plank == 0:
				img.set_pixel(x, y, P.WOOD_1)
			elif plank == 1:
				img.set_pixel(x, y, P.WOOD_4)
	Pixel.vline(img, int(cx), r.position.y, r.size.y, P.WOOD_0)
	# Iron straps and studs.
	for y: int in [arch + 4, r.end.y - 16]:
		Pixel.rect(img, r.position.x, y, r.size.x, 2, P.IRON_1)
		Pixel.hline(img, r.position.x, y + 2, r.size.x, P.IRON_0)
		for x: int in range(r.position.x + 3, r.end.x, 6):
			Pixel.px(img, x, y, P.IRON_2)
	# Ring handles.
	for side: int in [-7, 3]:
		Pixel.frame(img, int(cx) + side, arch + 20, 5, 6, P.BRASS_1)
	# Light under the door.
	Pixel.hline(img, r.position.x + 1, r.end.y - 1, r.size.x - 2, P.FIRE_3.darkened(0.2))
	# A mat in front.
	Pixel.rect(img, r.position.x + 3, FLOOR_TOP + 2, r.size.x - 6, 5, P.RED_0)
	Pixel.hline(img, r.position.x + 3, FLOOR_TOP + 2, r.size.x - 6, P.RED_1)


static func _rug(img: Image) -> void:
	var r := Rect2i(292, TOP + 182, 94, 14)
	Pixel.rect(img, r.position.x, r.position.y, r.size.x, r.size.y, P.RED_1)
	Pixel.frame(img, r.position.x + 2, r.position.y + 2, r.size.x - 4, r.size.y - 4, P.BRASS_0)
	for x: int in range(r.position.x + 7, r.end.x - 7, 9):
		Pixel.px(img, x, r.position.y + 11, P.BRASS_1)
		Pixel.px(img, x + 1, r.position.y + 10, P.CREAM_1)
		Pixel.px(img, x + 1, r.position.y + 12, P.CREAM_1)
		Pixel.px(img, x + 2, r.position.y + 11, P.BRASS_1)
	Pixel.hline(img, r.position.x, r.position.y, r.size.x, P.RED_2)
	Pixel.hline(img, r.position.x, r.end.y - 1, r.size.x, P.RED_0)
	for x: int in range(r.position.x, r.end.x, 2):
		Pixel.px(img, x, r.position.y - 1, P.CREAM_0)


## Slanting light from the windows across the wainscot and floor.
static func _sunlight(img: Image) -> void:
	for window: Rect2i in WINDOWS:
		for y: int in range(window.end.y + 6, COUNTER_TOP):
			var shift := int((y - window.end.y) * 0.9)
			var x0 := window.position.x + 6 + shift
			Pixel.blend_rect(img, x0, y, window.size.x - 6, 1, P.SUNLIGHT)


static func _table(img: Image, top: Rect2i) -> void:
	var x := top.position.x
	var y := top.position.y
	var w := top.size.x
	# Legs.
	for lx: int in [x + 4, x + w - 9]:
		Pixel.rect(img, lx, y + 10, 5, 20, P.WOOD_2)
		Pixel.vline(img, lx, y + 10, 20, P.WOOD_3)
		Pixel.vline(img, lx + 4, y + 10, 20, P.WOOD_1)
	# Top surface and the front edge.
	Pixel.rect(img, x, y, w, top.size.y, P.WOOD_4)
	Pixel.hline(img, x, y, w, P.WOOD_5)
	Pixel.hline(img, x + 6, y + 3, w - 18, Color("925f38"))
	Pixel.rect(img, x - 2, y + top.size.y, w + 4, 5, P.WOOD_3)
	Pixel.hline(img, x - 2, y + top.size.y, w + 4, P.WOOD_6)
	Pixel.hline(img, x - 2, y + top.size.y + 5, w + 4, P.WOOD_1)
	# Its shadow on the floor.
	Pixel.blend_rect(img, x + 2, y + 30, w - 4, 3, Color(0, 0, 0, 0.25))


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
