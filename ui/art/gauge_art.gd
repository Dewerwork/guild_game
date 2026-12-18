extends RefCounted
## The gauge's pictures (quest slip brief QS5; appendix B), painted at art
## size from the sketch's numbers (docs/design/quest-slip-pictures/
## gauge_sketch.py) and shown three times bigger, pixel for pixel. The gauge
## is 158 by 100 art pixels, its centre at (79, 60):
## - body(): the wooden plinth along the bottom, the brass housing, the
##   face, the band from red at the left to green at the right, the ticks,
##   the cross and the tick engraved under the band's ends, the rest pin and
##   a glint on the glass;
## - needle(degrees): the needle alone, at a whole degree, painted the first
##   time it is asked for and kept;
## - panel(): the dark wooden panel over the needle's foot, with its brass
##   edge and the boss over the pivot;
## - window(): a window's brass rim and the plate in it, for a line's state,
##   and shutter() for a window with no line.
## Angles are counted from the right, upward: the band runs from 165
## degrees (nothing covered) to 15 (every line met), the rest pin at 170.
## Looks only: nothing here reads the simulation.

const Pixel := preload("res://ui/art/pixel.gd")
const TagMarks := preload("res://ui/art/tag_marks.gd")

const SIZE := Vector2i(158, 100)
const CENTRE := Vector2i(79, 60)
## The band's ends, and the rest pin for a gauge with no line to measure.
const NOTHING := 165.0
const EVERYTHING := 15.0
const REST := 170.0
## The windows, set in the panel: with up to four lines, four 29 by 22,
## 35 apart from column 12; five or six, that many, narrower, spread over
## the same width (QB-4).
const WINDOW_ROW := 66
const WINDOW_LEFT := 12
const WINDOW_SPAN := 134
const WINDOW_HEIGHT := 22
const WINDOW_WIDTHS := {4: 29, 5: 24, 6: 19}

const BRASS := Color("c99a3a")
const BRASS_LIGHT := Color("e8c66e")
const BRASS_DARK := Color("9c7426")
const BRASS_LINE := Color("4f3810")
const FACE := Color("f3ead3")
const FACE_SHADE := Color("e2d5b7")
const INK := Color("281f17")
const WOOD := Color("5a3a22")
const WOOD_LIGHT := Color("7a5230")
const WOOD_LINE := Color("2b1a10")
const PANEL := Color("3b2a1e")
const PANEL_LINE := Color("1e140d")
const CROSS := Color("a8261f")
const TICK := Color("2f5f25")
const GLINT := Color("fffaf0")
## The band's ramp, left to right, in 15 steps.
const RAMP: Array[Color] = [Color8(168, 38, 31), Color8(204, 100, 31), Color8(217, 180, 58), Color8(150, 168, 58),
	Color8(78, 138, 62)]
const BAND_STEPS := 15
## A window's plate for each state: its fill, its edge (the line along its
## top, and the hatching on their word alone) and its mark. Not yet written
## has no mark.
const PLATES := {
	"covered": [Color("4e8a3e"), Color("24461b"), Color("f3ead3")],
	"short": [Color("efc94a"), Color("8a6614"), Color("281f17")],
	"nobody": [Color("a8261f"), Color("4f0f0a"), Color("f3ead3")],
	"unknown": [Color("a19a8b"), Color("5f594e"), Color("5f594e")],
	"empty": [Color("f3ead3"), Color("e2d5b7"), Color(0, 0, 0, 0)],
}

static var _body: Image = null
static var _panel: Image = null
static var _textures: Dictionary = {}


## Where the needle stands for this much of the band covered, 0 to 1.
static func angle_for(fraction: float) -> float:
	return NOTHING - (NOTHING - EVERYTHING) * clampf(fraction, 0.0, 1.0)


## The windows for this many lines: [Rect2i] in art pixels, four at least
## (those past the lines shuttered), six at most.
static func window_rects(lines: int) -> Array[Rect2i]:
	var count := clampi(lines, 4, 6)
	var wide: int = WINDOW_WIDTHS[count]
	var out: Array[Rect2i] = []
	for k: int in range(count):
		out.append(Rect2i(WINDOW_LEFT + roundi(float(k) * (WINDOW_SPAN - wide) / (count - 1)), WINDOW_ROW, wide, WINDOW_HEIGHT))
	return out


## The plinth, the housing, the face and all on it but the needle.
static func body_image() -> Image:
	if _body != null:
		return _body
	var image := Pixel.blank(SIZE.x, SIZE.y)
	# The plinth and its shadow.
	Pixel.blend_rect(image, 5, 97, 149, 3, Color(0, 0, 0, 90.0 / 255.0))
	Pixel.rect(image, 3, 90, 153, 8, WOOD)
	Pixel.frame(image, 3, 90, 153, 8, WOOD_LINE)
	Pixel.hline(image, 4, 91, 151, WOOD_LIGHT)
	for y: int in range(0, CENTRE.y + 1):
		for x: int in range(SIZE.x):
			var reach := _reach(x, y)
			var at := _angle_at(x, y)
			var color := Color(0, 0, 0, 0)
			if reach <= 58.5:
				color = BRASS_LINE
			if reach <= 57.5:
				color = BRASS
				# The housing's curve, lighter at the upper left, darker at the right.
				if reach > 53.5 and reach <= 55.5:
					if at >= 95.0 and at <= 160.0:
						color = BRASS_LIGHT
					elif at >= 15.0 and at <= 60.0:
						color = BRASS_DARK
			if reach <= 51.5:
				color = BRASS_LINE
			if reach <= 50.5:
				color = FACE
			if reach > 35.5 and reach <= 47.5 and at >= EVERYTHING and at <= NOTHING:
				var step := clampi(int((NOTHING - at) / (NOTHING - EVERYTHING) * BAND_STEPS), 0, BAND_STEPS - 1)
				color = _ramp((step + 0.5) / BAND_STEPS)
			if color.a > 0.0:
				image.set_pixel(x, y, color)
	# Ticks at the quarters.
	for q: int in range(5):
		var a := angle_for(q / 4.0)
		_line(image, _point(31.0, a), _point(47.0, a), INK)
	# The cross under the left end, the tick under the right.
	for dx: int in range(2):
		_line(image, Vector2(32 + dx, 52), Vector2(37 + dx, 57), CROSS)
		_line(image, Vector2(37 + dx, 52), Vector2(32 + dx, 57), CROSS)
		_line(image, Vector2(119 + dx, 54), Vector2(122 + dx, 57), TICK)
		_line(image, Vector2(122 + dx, 57), Vector2(127 + dx, 51), TICK)
	# The rest pin.
	var pin := _point(49.0, REST).round()
	Pixel.rect(image, int(pin.x) - 1, int(pin.y) - 1, 3, 3, BRASS_LINE)
	Pixel.px(image, int(pin.x), int(pin.y), BRASS_DARK)
	# A glint on the glass.
	for y: int in range(CENTRE.y - 50, CENTRE.y):
		for x: int in range(CENTRE.x - 50, CENTRE.x):
			var at := _angle_at(x, y)
			if absf(_reach(x, y) - 48.0) <= 0.5 and at >= 124.0 and at <= 138.0:
				image.set_pixel(x, y, GLINT)
	_body = image
	return image


## The panel over the needle's foot, its brass edge, and the boss over the
## pivot. The windows are set in it apart.
static func panel_image() -> Image:
	if _panel != null:
		return _panel
	var image := Pixel.blank(SIZE.x, SIZE.y)
	Pixel.rect(image, 6, CENTRE.y, 147, 31, PANEL)
	Pixel.frame(image, 6, CENTRE.y, 147, 31, PANEL_LINE)
	Pixel.hline(image, 7, CENTRE.y + 1, 145, BRASS)
	Pixel.hline(image, 7, CENTRE.y + 2, 145, BRASS_DARK)
	Pixel.ellipse(image, CENTRE.x + 0.5, CENTRE.y + 0.5, 5.5, 5.5, BRASS_LINE)
	Pixel.ellipse(image, CENTRE.x + 0.5, CENTRE.y + 0.5, 4.5, 4.5, BRASS)
	Pixel.px(image, CENTRE.x - 2, CENTRE.y - 2, BRASS_LIGHT)
	Pixel.px(image, CENTRE.x - 1, CENTRE.y - 2, BRASS_LIGHT)
	_panel = image
	return image


## The needle alone at a whole degree: from 6 art pixels behind the centre
## to 46 beyond it, 3 wide at the tail.
static func needle_image(degrees: int) -> Image:
	var image := Pixel.blank(SIZE.x, SIZE.y)
	var a := float(degrees)
	var tip := _point(46.0, a)
	var tail := _point(-6.0, a)
	var side := Vector2(cos(deg_to_rad(a + 90.0)), -sin(deg_to_rad(a + 90.0))) * 1.5
	var corners := PackedVector2Array([tip, tail + side, tail - side])
	var box := Rect2(tip, Vector2.ZERO).expand(tail + side).expand(tail - side).grow(1.0)
	for y: int in range(floori(box.position.y), ceili(box.end.y) + 1):
		for x: int in range(floori(box.position.x), ceili(box.end.x) + 1):
			if Geometry2D.is_point_in_polygon(Vector2(x, y), corners):
				Pixel.px(image, x, y, INK)
	# Its spine, so the thin end never breaks up.
	_line(image, tail, tip, INK)
	return image


## A window's rim and the plate in it: a line's tag, its state ("covered",
## "short", "nobody", "unknown" or "empty"), how many levels short (a pip
## each, `cap` at most) and whether it is on their word alone (hatched).
static func window_image(wide: int, tag_id: String, state: String, short: int = 0, unproven: bool = false,
		cap: int = 3) -> Image:
	var image := Pixel.blank(wide, WINDOW_HEIGHT)
	Pixel.rect(image, 0, 0, wide, WINDOW_HEIGHT, BRASS)
	var plate: Array = PLATES.get(state, PLATES["empty"])
	Pixel.rect(image, 1, 1, wide - 2, WINDOW_HEIGHT - 2, plate[0])
	if unproven and state in ["covered", "short"]:
		for y: int in range(1, WINDOW_HEIGHT - 1):
			for x: int in range(1, wide - 1):
				if (x + y) % 3 == 0:
					image.set_pixel(x, y, plate[1])
	Pixel.hline(image, 1, 1, wide - 2, plate[1])
	if state != "empty" and not tag_id.is_empty():
		var mark_y := 3 if state == "short" else (WINDOW_HEIGHT - TagMarks.SIZE) / 2
		TagMarks.paint(image, tag_id, (wide - TagMarks.SIZE) / 2, mark_y, plate[2])
	if state == "short":
		var pips := clampi(short, 1, maxi(cap, 1))
		var across := pips * 2 + (pips - 1) * 2
		for k: int in range(pips):
			Pixel.rect(image, (wide - across) / 2 + 4 * k, WINDOW_HEIGHT - 6, 2, 2, INK)
	return image


## A window with no line: its brass shutter closed.
static func shutter_image(wide: int) -> Image:
	var image := Pixel.blank(wide, WINDOW_HEIGHT)
	Pixel.rect(image, 0, 0, wide, WINDOW_HEIGHT, BRASS)
	Pixel.rect(image, 1, 1, wide - 2, WINDOW_HEIGHT - 2, BRASS_DARK)
	for y: int in range(3, WINDOW_HEIGHT - 2, 3):
		Pixel.hline(image, 2, y, wide - 4, BRASS)
	return image


## The slot the gauge rises out of (QB-16): a brass-lipped slit in the
## desk's back edge, art columns 231 to 385 of its top 2 rows, painted into
## the desk's boards.
static func paint_slot(boards: Image) -> void:
	Pixel.hline(boards, 231, 0, 155, Color("140d08"))
	Pixel.hline(boards, 231, 1, 155, BRASS)
	Pixel.hline(boards, 232, 1, 153, BRASS_LIGHT)
	for x: int in [231, 385]:
		Pixel.vline(boards, x, 0, 2, BRASS_DARK)


## The pictures as textures, kept once made: "body", "panel", "needle:<deg>",
## or a window's key (window_key()).
static func texture(key: String) -> Texture2D:
	if not _textures.has(key):
		var parts := key.split(":")
		var image: Image
		match parts[0]:
			"body":
				image = body_image()
			"panel":
				image = panel_image()
			"needle":
				image = needle_image(int(parts[1]))
			"shutter":
				image = shutter_image(int(parts[1]))
			_:
				image = window_image(int(parts[1]), parts[2], parts[3], int(parts[4]), parts[5] == "1", int(parts[6]))
		_textures[key] = Pixel.texture(Pixel.scaled(image))
	return _textures[key]


## A window's plate as a key for texture(): its width, the line's tag, its
## state, the levels short (capped) and whether on their word alone.
static func window_key(wide: int, tag_id: String, state: String, short: int, unproven: bool, cap: int) -> String:
	var shown_short := mini(short, cap) if state == "short" else 0
	return "window:%d:%s:%s:%d:%d:%d" % [wide, tag_id, state, shown_short, 1 if unproven and state in ["covered", "short"] else 0, cap]


static func _reach(x: int, y: int) -> float:
	return Vector2(x - CENTRE.x, y - CENTRE.y).length()


static func _angle_at(x: int, y: int) -> float:
	return fposmod(rad_to_deg(atan2(CENTRE.y - y, x - CENTRE.x)), 360.0)


static func _point(reach: float, degrees: float) -> Vector2:
	return Vector2(CENTRE.x + reach * cos(deg_to_rad(degrees)), CENTRE.y - reach * sin(deg_to_rad(degrees)))


static func _ramp(t: float) -> Color:
	var along := clampf(t, 0.0, 1.0) * (RAMP.size() - 1)
	var i := mini(int(along), RAMP.size() - 2)
	return RAMP[i].lerp(RAMP[i + 1], along - i)


## A one-pixel line from one point to another, sampled at every half pixel.
static func _line(image: Image, from: Vector2, to: Vector2, color: Color) -> void:
	var steps := maxi(1, ceili(from.distance_to(to) * 2.0))
	for k: int in range(steps + 1):
		var at := from.lerp(to, float(k) / steps).round()
		Pixel.px(image, int(at.x), int(at.y), color)
