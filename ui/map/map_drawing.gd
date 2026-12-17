extends RefCounted
## The clerk's map drawn as a regular map (regional map M10, MAP-11, MAP-12):
## the drawing under the marks, at every size the map is shown. Soft washes
## of colour blend from one terrain into the next with no cell edges, scaled
## up from one pixel a cell; trees, dark pines, hills, peaks, reeds and broken
## walls are drawn from the back of the map to the front; lakes have a shore
## and rivers wind; roads are smooth edged lines, paths dashed and trails
## dotted, with bridges and fords marked; each place has a small picture of
## its kind and the home town is drawn on the guild's cell; names are in the
## book's serif, larger for larger places, and areas are lettered across in
## spaced capitals; and the frame is a double border with a compass rose and
## a scale of two days on foot.
##
## One drawing at every size, with less on it the smaller it is (MAP-12):
## below DETAILED pixels a cell, only villages and towns are drawn, as plain
## pictures, and nothing is named; names of the larger places come in at
## DETAILED, more of them at NAMED_MORE and all at NAMED_ALL; area names at
## AREA_NAMES, which the opened map and the form reach and the desk does
## not. No name is smaller than the game's smallest text. Under the drawing
## the map is still cells (MapView).
##
## It draws what it is given (RoutePlans.map_view) on the canvas item it is
## given, and keeps the boxes of what it drew so a later name keeps clear.

const UiKit := preload("res://ui/ui_kit.gd")

## Pixels a cell, on screen, at which more is drawn.
const DETAILED := 6.0
const AREA_NAMES := 9.0
const NAMED_MORE := 9.0
const NAMED_ALL := 14.0
## The map's inks.
const INK := Color8(74, 58, 42)
const LABEL := Color8(52, 40, 28)
const AREA := Color8(104, 80, 54)
const PAPER := Color8(239, 228, 201)
## A wash a terrain letter (RoutePlans.TERRAIN_LETTERS).
const WASH := {
	"p": Color8(226, 219, 176), "a": Color8(231, 214, 150), "f": Color8(176, 190, 128), "d": Color8(132, 158, 102),
	"h": Color8(214, 192, 145), "m": Color8(192, 178, 152), "s": Color8(186, 192, 150), "r": Color8(214, 214, 180),
	"l": Color8(160, 192, 200), "u": Color8(220, 210, 178),
}
## The ground with the terrain layer off: a plain sepia wash.
const SEPIA := Color8(140, 115, 77, 56)
const WATER := Color8(150, 186, 198)
const SHORE := Color8(84, 122, 140)
const RIPPLE := Color8(120, 158, 172)
const TREE := Color8(128, 152, 86)
const TREE_LIGHT := Color8(196, 210, 150)
const TREE_SMALL := Color8(108, 134, 72)
const PINE := Color8(82, 112, 70)
const FIELD := Color8(176, 156, 92, 210)
const REED := Color8(92, 110, 78, 230)
const GRASS := Color8(150, 150, 104, 170)
const HILL := Color8(222, 202, 156)
const SNOW_LIGHT := Color8(232, 222, 198)
const SNOW_SHADE := Color8(170, 154, 128)
const SNOW_CAP := Color8(252, 250, 244)
const ROOF := Color8(168, 86, 62)
const THATCH := Color8(150, 110, 70)
const SLATE := Color8(120, 110, 100)
const WALL := Color8(236, 226, 198)
const ROAD := Color8(120, 80, 50)
const TOWN_GROUND := Color8(230, 214, 178)
const FLAG := Color8(150, 40, 34)
const EARTH := Color8(150, 130, 100)
const DARK := Color8(40, 30, 24)
const MOUND := Color8(170, 176, 128)
const CANVAS := Color8(214, 190, 140)
const STONE := Color8(190, 180, 160)
const ROCK := Color8(180, 168, 144)
const MENHIR := Color8(196, 188, 170)
## The lie of the land (MAP-5) and the danger guess (MAP-8) as washes.
const LIE := Color(0.40, 0.28, 0.16)
const DANGER := Color8(163, 38, 26)
const DANGER_LETTERS := "FEDCBAS"
## How important a kind of place is, the most first: the larger the place,
## the larger its name and the smaller the map that still names it.
const RANK := {"town": 0, "village": 1, "manor": 2, "abbey": 2, "fort": 2, "hamlet": 3, "exit": 3, "tower": 4,
	"tomb": 4, "mine": 4, "cave": 5, "ruin": 5, "camp": 5, "chapel": 5, "shrine": 5, "cove": 5, "farm": 6,
	"bridge": 6, "pass": 6, "landmark": 7, "crag": 7, "cairn": 7}
## The scale bar's words.
const SCALE_WORDS := "Two days on foot"
## What a box on the map holds, beyond a place's picture (RANK).
const MARK := 8
const TAKEN := 9
## A line of text's height, and where its baseline sits, for its size: the
## glyphs, not the font's line spacing.
const LINE := 1.1
const BASELINE := 0.85

var _canvas: CanvasItem
var _map: Dictionary
var _origin: Vector2i
var _span: int
## A cell's side on screen.
var _side: float
var _layers: Dictionary
var _size: int
## What is drawn already, for the names to keep clear of: [Rect2, rank]: a
## place's picture with its kind's rank, a mark over the map MARK, a name or
## the frame's pieces TAKEN.
var _boxes: Array = []
## The names written, places' and areas', as written.
var named: Array[String] = []
## The textures of the washes, made once a map.
static var _washes := {}


func _init(canvas: CanvasItem, map: Dictionary, origin: Vector2i, span: int, side: float, layers: Dictionary) -> void:
	_canvas = canvas
	_map = map
	_origin = origin
	_span = span
	_side = side
	_layers = layers
	_size = int(map.get("size", 64))


## Draws the map. keep_clear: rects already taken on the map (the marks and
## routes drawn over it), which no name covers. framed: the double border,
## the compass and the scale, where there is room for them.
func draw(keep_clear: Array[Rect2] = [], framed: bool = true) -> void:
	for rect: Rect2 in keep_clear:
		_boxes.append([rect, MARK])
	_washes_drawn()
	_textures()
	_water()
	_symbols()
	_ways()
	var drawn := _places()
	if framed:
		_frame()
	_names(drawn, 7 if _side >= NAMED_ALL else (4 if _side >= NAMED_MORE else 1))
	_area_names()


func _shows(layer: String) -> bool:
	return bool(_layers.get(layer, true))


## A cell's middle on screen (fractions of a cell allowed).
func at(x: float, y: float) -> Vector2:
	return Vector2((x - _origin.x + 0.5) * _side, (y - _origin.y + 0.5) * _side)


func _letter(x: int, y: int) -> String:
	var rows: Array = _map.get("terrain", [])
	if y < 0 or y >= rows.size() or x < 0 or x >= str(rows[y]).length():
		return " "
	return str(rows[y])[x]


func _inside(x: float, y: float) -> bool:
	return x >= _origin.x and x < _origin.x + _span and y >= _origin.y and y < _origin.y + _span


## The cells shown, with one more round them, so what spills over the edge
## is drawn.
func _cells() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y: int in range(maxi(0, _origin.y - 1), mini(_size, _origin.y + _span + 1)):
		for x: int in range(maxi(0, _origin.x - 1), mini(_size, _origin.x + _span + 1)):
			out.append(Vector2i(x, y))
	return out


## A cell's own random numbers, the same every time it is drawn.
static func _random(x: int, y: int, key: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = x * 7919 + y * 104729 + key * 15485863
	return rng


# --- Washes ----------------------------------------------------------------------


## The washes, scaled up smoothly from a pixel a cell: the ground's colours
## (or plain sepia with the terrain layer off), then the lie of the land and
## the danger guess where they are shown.
func _washes_drawn() -> void:
	var ground := "ground" if _shows("terrain") else "sepia"
	_wash(ground)
	if _shows("lie") and _map.has("lie"):
		_wash("lie")
	if _shows("danger") and _map.has("danger"):
		_wash("danger")


func _wash(kind: String) -> void:
	var key := "%s|%d" % [kind, hash(_map.get(_wash_source(kind), []))]
	if not _washes.has(key):
		if _washes.size() > 24:
			_washes.clear()
		_washes[key] = ImageTexture.create_from_image(_wash_image(kind))
	var texture: Texture2D = _washes[key]
	_canvas.draw_texture_rect_region(texture, Rect2(Vector2.ZERO, Vector2(_span, _span) * _side),
		Rect2(Vector2(_origin), Vector2(_span, _span)))


static func _wash_source(kind: String) -> String:
	return {"lie": "lie", "danger": "danger"}.get(kind, "terrain")


func _wash_image(kind: String) -> Image:
	var image := Image.create(_size, _size, false, Image.FORMAT_RGBA8)
	var rows: Array = _map.get(_wash_source(kind), [])
	for y: int in range(_size):
		var row := str(rows[y]) if y < rows.size() else ""
		for x: int in range(_size):
			var letter := row[x] if x < row.length() else " "
			var colour := Color(0, 0, 0, 0)
			match kind:
				"ground":
					colour = _ground_colour(x, y, letter)
				"sepia":
					colour = SEPIA
				"lie":
					if letter != " " and letter != "0":
						colour = Color(LIE, 0.09 * float(int(letter)))
				"danger":
					colour = Color(DANGER, 0.07 * float(maxi(0, DANGER_LETTERS.find(letter))))
			image.set_pixel(x, y, colour)
	return image


## A river cell takes the colour of the land beside it, so the river's own
## line is drawn on the ground rather than on a band of its own.
func _ground_colour(x: int, y: int, letter: String) -> Color:
	if letter == "r" or letter == " ":
		for step: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
			var near := _letter(x + step.x, y + step.y)
			if not "rl ".contains(near):
				return WASH[near]
		return WASH["p"]
	return WASH.get(letter, WASH["p"])


# --- Small strokes: fields, reeds, grass ------------------------------------------


func _textures() -> void:
	if _side < DETAILED or not _shows("terrain"):
		return
	var side := _side
	var width := 1.0
	for cell: Vector2i in _cells():
		var letter := _letter(cell.x, cell.y)
		var middle := at(cell.x, cell.y)
		var rng := _random(cell.x, cell.y, 1)
		match letter:
			"a":
				var rows := [-0.3, -0.1, 0.1, 0.3] if side >= 10.0 else [-0.22, 0.0, 0.22]
				for k: float in rows:
					if (cell.x + cell.y) % 2 == 1:
						_line(middle + Vector2(-0.42, k) * side, middle + Vector2(0.42, k) * side, FIELD, width)
					else:
						_line(middle + Vector2(k, -0.42) * side, middle + Vector2(k, 0.42) * side, FIELD, width)
			"s":
				var clumps := 2 if side >= 9.0 else 1
				for k: int in range(clumps):
					var jx := middle.x + (rng.randf() - 0.5) * side * 0.4
					var jy := middle.y + ((float(k) - 0.5) * side * 0.45 if clumps == 2 else 0.0) + (rng.randf() - 0.5) * side * 0.1
					_line(Vector2(jx - side * 0.24, jy), Vector2(jx + side * 0.24, jy), REED, width)
					for t: float in [-0.13, 0.0, 0.13]:
						_line(Vector2(jx + t * side, jy), Vector2(jx + t * side * 1.4, jy - side * 0.18), REED, width)
			"p":
				if side >= 9.0 and rng.randf() < 0.25:
					var tuft := middle + Vector2(rng.randf() - 0.5, rng.randf() - 0.5) * side * 0.6
					_line(tuft + Vector2(-0.08, 0.0) * side, tuft + Vector2(-0.12, -0.16) * side, GRASS, width)
					_line(tuft + Vector2(0.03, 0.0) * side, tuft + Vector2(0.05, -0.18) * side, GRASS, width)


# --- Water --------------------------------------------------------------------------------


## Lakes with a shore line and the odd ripple; rivers as winding lines from
## cell to cell, edged, into the lakes they reach.
func _water() -> void:
	if not _shows("terrain"):
		return
	var side := _side
	var lakes: Array[Vector2i] = []
	var river := {}
	for cell: Vector2i in _cells():
		var letter := _letter(cell.x, cell.y)
		if letter == "l":
			lakes.append(cell)
		elif letter == "r":
			river[cell] = true
	for pair: Array in [[SHORE, 0.78], [WATER, 0.66]]:
		for cell: Vector2i in lakes:
			_canvas.draw_circle(at(cell.x, cell.y), side * float(pair[1]), pair[0], true, -1.0, true)
	if side >= DETAILED:
		for cell: Vector2i in lakes:
			var rng := _random(cell.x, cell.y, 3)
			if rng.randf() < 0.4:
				var middle := at(cell.x, cell.y)
				var jx := middle.x + (rng.randf() - 0.5) * side * 0.4
				_line(Vector2(jx - side * 0.2, middle.y), Vector2(jx + side * 0.2, middle.y), RIPPLE, 1.0)
	var lake := {}
	for cell: Vector2i in lakes:
		lake[cell] = true
	var runs: Array = []
	for cell: Vector2i in river:
		for step: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 0),
				Vector2i(0, -1), Vector2i(-1, -1), Vector2i(-1, 1)]:
			var next := cell + step
			if not river.has(next) and not lake.has(next):
				continue
			if step.x != 0 and step.y != 0 and (river.has(Vector2i(next.x, cell.y)) or river.has(Vector2i(cell.x, next.y))):
				continue
			if river.has(next) and (next.x < cell.x or (next.x == cell.x and next.y < cell.y)):
				continue
			runs.append([cell, next])
	var core := maxf(2.0, side * 0.3)
	var edge := core + maxf(1.6, side * 0.12)
	for pair: Array in [[SHORE, edge], [WATER, core]]:
		var colour: Color = pair[0]
		var width: float = pair[1]
		for run: Array in runs:
			var from := _jittered(run[0])
			var to: Vector2 = _jittered(run[1]) if river.has(run[1]) else at((run[1] as Vector2i).x, (run[1] as Vector2i).y)
			_canvas.draw_line(from, to, colour, width, true)
			_canvas.draw_circle(from, width / 2.0, colour, true, -1.0, true)
			_canvas.draw_circle(to, width / 2.0, colour, true, -1.0, true)


## A river cell's middle, moved a little its own way, so the river winds.
func _jittered(cell: Vector2i) -> Vector2:
	var rng := _random(cell.x, cell.y, 2)
	return at(cell.x + (rng.randf() - 0.5) * 0.44, cell.y + (rng.randf() - 0.5) * 0.44)


# --- Trees, hills, peaks, ruins ----------------------------------------------------------


func _symbols() -> void:
	if not _shows("terrain"):
		return
	var many := _side >= 14.0
	var items: Array = []
	for cell: Vector2i in _cells():
		var x := cell.x
		var y := cell.y
		var rng := _random(x, y, 4)
		match _letter(x, y):
			"f":
				var count := 2 if many else 1
				for k: int in range(count):
					var oy := (k * 0.45 - 0.2) if count == 2 else (rng.randf() - 0.5) * 0.3
					var ox := (rng.randf() - 0.5) * (0.7 if count == 2 else 0.35)
					items.append([y + oy, "tree", x + ox, y + oy, rng.randf(), count])
			"d":
				var count := 3 if many else (2 if _side >= DETAILED else 1)
				for k: int in range(count):
					var oy := (float(k) / maxf(1.0, count - 1.0) - 0.5) * 0.6 if count > 1 else 0.0
					var ox := (float(k % 2) - 0.5) * 0.5 if count > 1 else 0.0
					items.append([y + oy, "pine", x + ox + (rng.randf() - 0.5) * 0.25, y + oy + (rng.randf() - 0.5) * 0.1,
						rng.randf(), count])
			"h":
				if rng.randf() < 0.75:
					items.append([float(y), "hill", x + (rng.randf() - 0.5) * 0.4, y + (rng.randf() - 0.5) * 0.3, rng.randf(), 1])
			"m":
				if (x * 3 + y) % 2 == 0:
					items.append([y + 0.3, "peak", x + (rng.randf() - 0.5) * 0.4, y + (rng.randf() - 0.5) * 0.3, rng.randf(), 1])
			"u":
				if _side >= DETAILED:
					items.append([float(y), "ruin", float(x), float(y), rng.randf(), 1])
	items.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var small := _side < DETAILED
	var width := 0.75 if small else 1.0
	for item: Array in items:
		var middle := at(float(item[2]), float(item[3]))
		var lean := float(item[4])
		match str(item[1]):
			"tree":
				_tree(middle, lean, int(item[5]), small, width)
			"pine":
				_pine(middle, lean, int(item[5]), small, width)
			"hill":
				_hill(middle, small, width)
			"peak":
				_peak(middle, lean, small, width)
			"ruin":
				_broken_walls(middle, _side * 0.3, width)


func _tree(middle: Vector2, lean: float, count: int, small: bool, width: float) -> void:
	var radius := _side * ((0.3 if count == 2 else 0.42) + lean * 0.06)
	if small:
		_canvas.draw_circle(middle, _side * 0.5, TREE_SMALL, true, -1.0, true)
		return
	_line(middle, middle + Vector2(0, radius * 1.35), INK, width)
	_canvas.draw_circle(middle, radius, TREE, true, -1.0, true)
	_canvas.draw_circle(middle, radius, INK, false, width, true)
	if radius > 3.0:
		_canvas.draw_arc(middle, radius * 0.6, deg_to_rad(200), deg_to_rad(290), 8, TREE_LIGHT, width, true)


func _pine(middle: Vector2, lean: float, count: int, small: bool, width: float) -> void:
	var tall := _side * ((0.62 if count == 3 else (0.85 if count == 2 else 1.0)) + lean * 0.1)
	var half := tall * 0.38
	var shape := PackedVector2Array([middle + Vector2(0, -tall * 0.6), middle + Vector2(half, tall * (0.4 if small else 0.35)),
		middle + Vector2(-half, tall * (0.4 if small else 0.35))])
	if not small:
		_line(middle + Vector2(0, tall * 0.35), middle + Vector2(0, tall * 0.55), INK, width)
	_shape(shape, PINE, INK if not small else Color(0, 0, 0, 0), width)


func _hill(middle: Vector2, small: bool, width: float) -> void:
	var half := _side * 0.55
	var centre := middle + Vector2(0, _side * 0.05)
	var radii := Vector2(half, _side * 0.4)
	var top := _ellipse(centre, radii, 180, 360)
	_canvas.draw_colored_polygon(top, HILL)
	_canvas.draw_polyline(top, INK, width, true)
	if not small:
		for k: int in range(3):
			var hx := middle.x + half * (0.25 + k * 0.18)
			_line(Vector2(hx, middle.y + _side * 0.02), Vector2(hx - _side * 0.06, middle.y + _side * (0.04 - (0.18 - k * 0.05))),
				Color(INK, 150.0 / 255.0), width)


func _peak(middle: Vector2, lean: float, small: bool, width: float) -> void:
	var tall := _side * (1.25 + lean * 0.35)
	var half := _side * (0.85 + lean * 0.2)
	var top := middle + Vector2((lean - 0.5) * _side * 0.2, -tall * 0.62)
	var left := middle + Vector2(-half, tall * 0.38)
	var right := middle + Vector2(half, tall * 0.38)
	var base := middle + Vector2(_side * 0.1, tall * 0.38)
	_canvas.draw_colored_polygon(PackedVector2Array([top, left, right]), SNOW_LIGHT)
	_canvas.draw_colored_polygon(PackedVector2Array([top, base, right]), SNOW_SHADE)
	if not small:
		_canvas.draw_colored_polygon(PackedVector2Array([top, top + Vector2(-half * 0.28, tall * 0.28),
			top + Vector2(-half * 0.05, tall * 0.22), top + Vector2(half * 0.12, tall * 0.3),
			top + Vector2(half * 0.25, tall * 0.24)]), SNOW_CAP)
		_canvas.draw_polyline(PackedVector2Array([top, top + Vector2(_side * 0.08, tall * 0.35),
			top + Vector2(-_side * 0.02, tall * 0.6)]), Color(INK, 170.0 / 255.0), width, true)
	_canvas.draw_polyline(PackedVector2Array([left, top, right]), INK, width + (0.0 if small else 1.0), true)


func _broken_walls(middle: Vector2, b: float, width: float) -> void:
	_canvas.draw_polyline(PackedVector2Array([middle + Vector2(-b, b), middle + Vector2(-b, -b * 0.6),
		middle + Vector2(-b * 0.4, -b * 0.6), middle + Vector2(-b * 0.4, -b * 0.1)]), INK, width, true)
	_canvas.draw_polyline(PackedVector2Array([middle + Vector2(b * 0.1, b), middle + Vector2(b * 0.1, 0),
		middle + Vector2(b, -b * 0.4), middle + Vector2(b, b)]), INK, width, true)


# --- Ways ------------------------------------------------------------------------------------


## Roads as smooth edged lines, paths dashed, trails dotted; the bridges and
## fords on them.
func _ways() -> void:
	if not _shows("ways"):
		return
	var order := ["trail", "path", "road"]
	var ways: Array = (_map.get("ways", []) as Array).duplicate()
	ways.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return order.find(a["kind"]) < order.find(b["kind"]))
	for way: Dictionary in ways:
		var cells: Array = way["cells"]
		if cells.size() < 2:
			continue
		var points := PackedVector2Array()
		for cell: Array in cells:
			points.append(at(float(cell[0]), float(cell[1])))
		points = smoothed(points)
		match str(way["kind"]):
			"road":
				var core := maxf(1.6, _side * 0.17)
				_canvas.draw_polyline(points, Color(PAPER, 190.0 / 255.0), core + 2.2, true)
				_canvas.draw_polyline(points, ROAD, core, true)
			"path":
				dashed(_canvas, points, Color(ROAD, 240.0 / 255.0), 1.4, 6.0, 3.5)
			_:
				dashed(_canvas, points, Color(ROAD, 220.0 / 255.0), 1.2, 2.0, 3.0)
	if _side < DETAILED:
		return
	for crossing: Dictionary in _map.get("crossings", []):
		var middle := at(float(crossing["x"]), float(crossing["y"]))
		if str(crossing["kind"]) == "bridge":
			for k: int in [-1, 1]:
				var centre := middle + Vector2(0, k * _side * 0.24)
				var points := _ellipse(centre, Vector2(_side * 0.5, _side * 0.32), 200 if k < 0 else 20, 340 if k < 0 else 160)
				_canvas.draw_polyline(points, INK, 1.5, true)
		else:
			for k: float in [-0.3, 0.0, 0.3]:
				_canvas.draw_circle(middle + Vector2(k * _side, 0), maxf(_side * 0.09, 1.0), INK, true, -1.0, true)


## A line through cells, its corners cut twice (Chaikin), so it runs smooth.
static func smoothed(points: PackedVector2Array, times: int = 2) -> PackedVector2Array:
	for _time: int in range(times):
		if points.size() < 3:
			return points
		var out := PackedVector2Array([points[0]])
		for i: int in range(points.size() - 1):
			out.append(points[i].lerp(points[i + 1], 0.25))
			out.append(points[i].lerp(points[i + 1], 0.75))
		out.append(points[points.size() - 1])
		points = out
	return points


## A line drawn in dashes along points, the dashes running on round corners.
static func dashed(canvas: CanvasItem, points: PackedVector2Array, colour: Color, width: float, dash: float,
		gap: float) -> void:
	var on := true
	var left := dash
	for i: int in range(points.size() - 1):
		var a := points[i]
		var b := points[i + 1]
		var length := a.distance_to(b)
		var t := 0.0
		while t < length - 0.000001:
			var step := minf(left, length - t)
			if on:
				canvas.draw_line(a.lerp(b, t / length), a.lerp(b, (t + step) / length), colour, width, true)
			t += step
			left -= step
			if left <= 0.000001:
				on = not on
				left = dash if on else gap


# --- Places ---------------------------------------------------------------------------------


## The places' pictures, and the home town on the guild's cell; returns what
## was drawn, [place, its half size], for the names.
func _places() -> Array:
	var guild: Array = _map.get("guild", [32, 32])
	var shown: Array = []
	var small := _side < DETAILED
	for place: Dictionary in _map.get("places", []):
		if not _inside(float(place["x"]), float(place["y"])):
			continue
		if small and not ["village", "town", "hamlet"].has(str(place["kind"])):
			continue
		shown.append(place)
	var town := {"name": str(_map.get("town", "")), "kind": "town", "x": int(guild[0]), "y": int(guild[1]), "home": true}
	if _inside(town["x"], town["y"]):
		shown.append(town)
	shown.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["y"]) < int(b["y"]) or (int(a["y"]) == int(b["y"]) and int(a["x"]) < int(b["x"])))
	var drawn: Array = []
	for place: Dictionary in shown:
		var middle := at(float(place["x"]), float(place["y"]))
		var unit := (7.0 if place.has("home") else 6.0) if small else maxf(_side, 10.0)
		var half := picture(_canvas, str(place["kind"]), middle, unit, small)
		drawn.append([place, half])
		if half > 0.0:
			_boxes.append([Rect2(middle - Vector2(half, half), Vector2(half, half) * 2.0), int(RANK.get(place["kind"], 6))])
	return drawn


## Draws a place's picture at middle, to the unit given; returns its half
## size. A small map draws villages and towns as plain pictures.
static func picture(canvas: CanvasItem, kind: String, middle: Vector2, unit: float, small: bool = false) -> float:
	var width := 1.0
	var u := unit
	var c := middle
	match kind:
		"town":
			_shape_on(canvas, _ellipse(c, Vector2(u * 1.25, u * 1.1), 0, 360), TOWN_GROUND, INK, width + 1.0)
			for house: Array in [[-0.55, -0.25, 0.62], [0.45, -0.4, 0.6], [-0.1, 0.35, 0.7], [0.62, 0.4, 0.5], [-0.7, 0.45, 0.45]]:
				_house(canvas, c + Vector2(house[0], house[1]) * u, float(house[2]) * u, ROOF, width)
			if not small:
				var pole := c + Vector2(u * 0.05, -u * 0.95)
				canvas.draw_line(pole, pole + Vector2(0, -u * 0.9), INK, width, true)
				_shape_on(canvas, PackedVector2Array([pole + Vector2(0, -u * 0.9), pole + Vector2(u * 0.6, -u * 0.75),
					pole + Vector2(0, -u * 0.58)]), FLAG, INK, width)
			return u * 1.3
		"village":
			for house: Array in [[-0.3, -0.1, 0.55], [0.3, 0.05, 0.5], [0.0, 0.35, 0.45]]:
				_house(canvas, c + Vector2(house[0], house[1]) * u, float(house[2]) * u, ROOF, width)
			return u * 0.7
		"hamlet", "farm":
			_house(canvas, c, u * 0.55, THATCH if kind == "farm" else ROOF, width)
			if kind == "farm":
				canvas.draw_rect(Rect2(c + Vector2(0.35, 0.08) * u, Vector2(0.37, 0.24) * u), Color(INK, 170.0 / 255.0), false, width)
			return u * 0.45
		"manor":
			_house(canvas, c + Vector2(-u * 0.15, 0), u * 0.6, ROOF, width)
			_tower(canvas, c + Vector2(u * 0.35, u * 0.05), u * 0.28, u * 0.45, width)
			return u * 0.55
		"abbey", "chapel", "shrine":
			if kind == "abbey":
				_house(canvas, c + Vector2(-u * 0.12, u * 0.05), u * 0.55, SLATE, width)
			var k := u * (0.3 if kind != "shrine" else 0.24)
			var foot := c + (Vector2(u * 0.3, -u * 0.25) if kind == "abbey" else Vector2.ZERO)
			canvas.draw_line(foot + Vector2(0, -k), foot + Vector2(0, k), INK, width + 1.0, true)
			canvas.draw_line(foot + Vector2(-k * 0.6, -k * 0.35), foot + Vector2(k * 0.6, -k * 0.35), INK, width + 1.0, true)
			return u * 0.5
		"tower":
			_tower(canvas, c, u * 0.34, u * 0.5, width)
			return u * 0.4
		"fort":
			var b := u * 0.42
			_box(canvas, Rect2(c + Vector2(-b, -b * 0.7), Vector2(b * 2.0, b * 1.4)), WALL, width)
			for k: int in [-1, 0, 1]:
				_box(canvas, Rect2(c + Vector2(k * b * 0.7 - b * 0.15, -b), Vector2(b * 0.3, b * 0.3)), WALL, width)
			return u * 0.5
		"cave", "mine":
			var b := u * 0.36
			_shape_on(canvas, _ellipse(c + Vector2(0, b * 0.1), Vector2(b, b * 1.1), 180, 360), EARTH, INK, width)
			canvas.draw_colored_polygon(_ellipse(c + Vector2(0, b * 0.4), Vector2(b * 0.45, b * 0.6), 180, 360), DARK)
			if kind == "mine":
				canvas.draw_line(c + Vector2(-b, -b * 0.9), c + Vector2(b * 0.2, b * 0.1), INK, width, true)
				canvas.draw_line(c + Vector2(b, -b * 0.9), c + Vector2(-b * 0.2, b * 0.1), INK, width, true)
			return u * 0.4
		"tomb":
			var b := u * 0.42
			_shape_on(canvas, _ellipse(c + Vector2(0, b * 0.1), Vector2(b, b * 0.7), 180, 360), MOUND, INK, width)
			canvas.draw_rect(Rect2(c + Vector2(-b * 0.15, -b * 0.05), Vector2(b * 0.3, b * 0.15)), INK)
			return u * 0.45
		"camp":
			var b := u * 0.34
			_shape_on(canvas, PackedVector2Array([c + Vector2(0, -b), c + Vector2(b, b * 0.6), c + Vector2(-b, b * 0.6)]),
				CANVAS, INK, width)
			canvas.draw_line(c + Vector2(0, -b), c + Vector2(0, b * 0.6), INK, width, true)
			return u * 0.4
		"ruin":
			var b := u * 0.32
			canvas.draw_polyline(PackedVector2Array([c + Vector2(-b, b), c + Vector2(-b, -b * 0.7), c + Vector2(-b * 0.3, -b * 0.7),
				c + Vector2(-b * 0.3, -b * 0.1)]), INK, width + 1.0, true)
			canvas.draw_polyline(PackedVector2Array([c + Vector2(b * 0.1, b), c + Vector2(b * 0.1, 0), c + Vector2(b, -b * 0.5),
				c + Vector2(b, b)]), INK, width + 1.0, true)
			return u * 0.4
		"cairn":
			var b := u * 0.24
			for stone: Array in [[0.3, 0.3], [0.0, 0.22], [-0.26, 0.14]]:
				_shape_on(canvas, _ellipse(c + Vector2(0, float(stone[0]) * u), Vector2(float(stone[1]) * u, b * 0.45), 0, 360),
					STONE, INK, width)
			return u * 0.35
		"crag":
			var b := u * 0.24
			_shape_on(canvas, PackedVector2Array([c + Vector2(-b * 1.4, b), c + Vector2(-b * 0.4, -b * 1.2), c + Vector2(b * 0.2, -b * 0.2),
				c + Vector2(b * 0.8, -b * 0.9), c + Vector2(b * 1.4, b)]), ROCK, INK, width)
			return u * 0.35
		"pass":
			var b := u * 0.24
			canvas.draw_polyline(PackedVector2Array([c + Vector2(-b * 1.5, b), c + Vector2(-b * 0.6, -b), c + Vector2(-b * 0.2, b * 0.2)]),
				INK, width + 1.0, true)
			canvas.draw_polyline(PackedVector2Array([c + Vector2(b * 0.2, b * 0.2), c + Vector2(b * 0.6, -b), c + Vector2(b * 1.5, b)]),
				INK, width + 1.0, true)
			return u * 0.35
		"landmark":
			var b := u * 0.24
			_shape_on(canvas, PackedVector2Array([c + Vector2(-b * 0.5, b * 0.7), c + Vector2(-b * 0.42, -b * 0.9), c + Vector2(0, -b * 1.3),
				c + Vector2(b * 0.45, -b * 0.8), c + Vector2(b * 0.5, b * 0.7)]), MENHIR, INK, width)
			canvas.draw_line(c + Vector2(-b, b * 0.7), c + Vector2(b, b * 0.7), INK, width, true)
			return u * 0.35
		"cove":
			canvas.draw_arc(c, u * 0.3, deg_to_rad(20), deg_to_rad(160), 10, INK, width + 1.0, true)
			canvas.draw_line(c + Vector2(0, -u * 0.35), c + Vector2(0, u * 0.3), INK, width + 1.0, true)
			return u * 0.35
		"exit":
			return u * 0.4
	return 0.0


static func _house(canvas: CanvasItem, c: Vector2, w: float, roof: Color, width: float) -> void:
	_box(canvas, Rect2(c + Vector2(-w / 2.0, -w * 0.1), Vector2(w, w * 0.65)), WALL, width)
	_shape_on(canvas, PackedVector2Array([c + Vector2(-w * 0.62, -w * 0.08), c + Vector2(0, -w * 0.6),
		c + Vector2(w * 0.62, -w * 0.08)]), roof, INK, width)


static func _tower(canvas: CanvasItem, c: Vector2, w: float, tall: float, width: float) -> void:
	_box(canvas, Rect2(c + Vector2(-w / 2.0, -tall), Vector2(w, tall + w * 0.4)), WALL, width)
	for k: int in [-1, 1]:
		_box(canvas, Rect2(c + Vector2(k * w * 0.32 - w * 0.16, -tall - w * 0.3), Vector2(w * 0.32, w * 0.3)), WALL, width)
	canvas.draw_rect(Rect2(c + Vector2(-w * 0.12, -tall * 0.55), Vector2(w * 0.24, tall * 0.2)), INK)


static func _box(canvas: CanvasItem, rect: Rect2, fill: Color, width: float) -> void:
	canvas.draw_rect(rect, fill)
	canvas.draw_rect(rect, INK, false, width)


static func _shape_on(canvas: CanvasItem, points: PackedVector2Array, fill: Color, ink: Color, width: float) -> void:
	canvas.draw_colored_polygon(points, fill)
	if ink.a > 0.0:
		var closed := points.duplicate()
		closed.append(points[0])
		canvas.draw_polyline(closed, ink, width, true)


func _shape(points: PackedVector2Array, fill: Color, ink: Color, width: float) -> void:
	_shape_on(_canvas, points, fill, ink, width)


## Points round an ellipse from one angle to another, in degrees clockwise
## from three o'clock (y runs down the screen).
static func _ellipse(centre: Vector2, radii: Vector2, from_deg: float, to_deg: float, count: int = 20) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i: int in range(count + 1):
		var angle := deg_to_rad(lerpf(from_deg, to_deg, float(i) / float(count)))
		out.append(centre + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	return out


func _line(from: Vector2, to: Vector2, colour: Color, width: float) -> void:
	_canvas.draw_line(from, to, colour, width, true)


# --- Names ------------------------------------------------------------------------------------


## True when a box is clear of the map's edge and of what is drawn.
func _free(box: Rect2, rank: int = 9) -> bool:
	var edge := _span * _side
	if box.position.x < 4.0 or box.position.y < 4.0 or box.end.x > edge - 4.0 or box.end.y > edge - 4.0:
		return false
	for taken: Array in _boxes:
		# The home town's name may cross the marks and the pictures of
		# small places: the marks are drawn over it.
		if rank == 0 and int(taken[1]) >= 3 and int(taken[1]) != TAKEN:
			continue
		if (taken[0] as Rect2).intersects(box):
			return false
	return true


## Each place's name beside its picture where there is room (right, left,
## below, above), the larger places first; the most_rank kinds and larger.
func _names(drawn: Array, most_rank: int) -> void:
	if _side < DETAILED:
		return
	drawn.sort_custom(func(a: Array, b: Array) -> bool:
		return int(RANK.get(a[0]["kind"], 6)) < int(RANK.get(b[0]["kind"], 6)))
	for entry: Array in drawn:
		var place: Dictionary = entry[0]
		var half: float = entry[1]
		var rank := int(RANK.get(place["kind"], 6))
		if rank > most_rank or str(place["kind"]) == "bridge":
			continue
		var name := str(place["name"])
		if name.is_empty():
			continue
		name = name.left(1).to_upper() + name.substr(1)
		var font: Font = UiKit.HEADING_FONT if rank == 0 else (UiKit.bold_font() if rank == 1 else UiKit.BODY_FONT)
		var font_size := 24 if rank == 0 else UiKit.SMALLEST_TEXT
		var middle := at(float(place["x"]), float(place["y"]))
		# Small capitals have no descenders: a town's line is its size.
		var text := Vector2(font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x,
			font_size * (1.0 if rank == 0 else LINE))
		var gap := 3.0
		var spots: Array[Vector2] = [middle + Vector2(half + gap, -text.y / 2.0), middle + Vector2(-half - gap - text.x, -text.y / 2.0),
			middle + Vector2(-text.x / 2.0, half + gap), middle + Vector2(-text.x / 2.0, -half - gap - text.y)]
		if rank == 0:
			# A town is named somewhere near, whatever crowds it: beside it a
			# little higher or lower, or at a corner.
			for lift: float in [-0.6, 0.6]:
				spots.append(middle + Vector2(half + gap, -text.y / 2.0 + lift * text.y))
				spots.append(middle + Vector2(-half - gap - text.x, -text.y / 2.0 + lift * text.y))
			for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				spots.append(middle + Vector2(half * 0.5 * corner.x - (text.x if corner.x < 0 else 0.0),
					(half + gap) * corner.y - (text.y if corner.y < 0 else 0.0)))
		for spot: Vector2 in spots:
			var box := Rect2(spot - Vector2(2, 1), text + Vector2(4, 2))
			if not _free(box, rank):
				continue
			_boxes.append([box, TAKEN])
			write(_canvas, name, spot, font, font_size, LABEL, 3)
			named.append(name)
			break


## Text with its top-left at a point, edged in paper so it reads over the
## drawing.
static func write(canvas: CanvasItem, text: String, top_left: Vector2, font: Font, font_size: int, colour: Color,
		edge: int = 3, edge_colour: Color = Color(PAPER, 225.0 / 255.0)) -> void:
	var base := top_left + Vector2(0, font_size * BASELINE)
	if edge > 0:
		canvas.draw_string_outline(font, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, edge * 2, edge_colour)
	canvas.draw_string(font, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, colour)


## Each area's name in spaced capitals across the middle of its cells, where
## the cells are large enough; rivers are named by their places.
func _area_names() -> void:
	if _side < AREA_NAMES:
		return
	var font: Font = UiKit.HEADING_FONT
	var font_size := UiKit.SMALLEST_TEXT
	var spacing := 2.5
	for area: Dictionary in _map.get("areas", []):
		if str(area.get("kind", "")) == "river" or not _inside(float(area["x"]), float(area["y"])):
			continue
		var name := str(area["name"])
		if name.to_lower().begins_with("the "):
			name = name.substr(4)
		name = name.to_upper()
		var widths: Array[float] = []
		var across := 0.0
		for i: int in range(name.length()):
			var width := font.get_string_size(name[i], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
			widths.append(width)
			across += width + (spacing if i > 0 else 0.0)
		var tall := font_size * LINE
		var middle := at(float(area["x"]), float(area["y"]))
		var edge := _span * _side
		for shift: float in [0.0, -1.4, 1.4, -2.8, 2.8, -4.2, 4.2]:
			# Kept inside the map, across the edge of an area that runs off it.
			var spot := Vector2(clampf(middle.x - across / 2.0, 8.0, maxf(8.0, edge - across - 8.0)),
				middle.y - tall / 2.0 + shift * 10.0)
			var box := Rect2(spot - Vector2(2, 2), Vector2(across + 4, tall + 4))
			if not _free(box):
				continue
			_boxes.append([box, TAKEN])
			var x := spot.x
			for i: int in range(name.length()):
				write(_canvas, name[i], Vector2(x, spot.y), font, font_size, Color(AREA, 215.0 / 255.0), 2,
					Color(PAPER, 150.0 / 255.0))
				x += widths[i] + spacing
			named.append(name)
			break


# --- The frame, the compass and the scale ----------------------------------------------------


## A double border; on a map large enough, a compass rose at the top right
## and a scale of two days on foot at the bottom left.
func _frame() -> void:
	var edge := _span * _side
	_canvas.draw_rect(Rect2(Vector2(1, 1), Vector2(edge - 2, edge - 2)), INK, false, 1.5)
	_canvas.draw_rect(Rect2(Vector2(5, 5), Vector2(edge - 10, edge - 10)), Color(INK, 150.0 / 255.0), false, 0.75)
	if edge < 400.0:
		return
	var radius := edge * 0.05
	var centre := Vector2(edge - 16.0 - radius, 34.0 + radius)
	var star := PackedVector2Array()
	for k: int in range(16):
		var angle := -PI / 2.0 + k * PI / 8.0
		var reach := radius if k % 4 == 0 else (radius * 0.5 if k % 2 == 0 else radius * 0.26)
		star.append(centre + Vector2(cos(angle), sin(angle)) * reach)
	_shape(star, Color(PAPER, 235.0 / 255.0), INK, 1.0)
	for k: int in range(0, 16, 4):
		var angle := -PI / 2.0 + k * PI / 8.0
		_canvas.draw_colored_polygon(PackedVector2Array([centre + Vector2(cos(angle), sin(angle)) * radius,
			centre + Vector2(cos(angle + 0.5), sin(angle + 0.5)) * radius * 0.2, centre]), INK)
	_canvas.draw_circle(centre, radius * 0.09, PAPER, true, -1.0, true)
	_canvas.draw_circle(centre, radius * 0.09, INK, false, 1.0, true)
	var north_size := 20
	var north := Vector2(UiKit.HEADING_FONT.get_string_size("N", HORIZONTAL_ALIGNMENT_LEFT, -1, north_size).x, north_size * LINE)
	write(_canvas, "N", centre + Vector2(-north.x / 2.0, -radius - 3.0 - north.y), UiKit.HEADING_FONT, north_size, INK, 2,
		Color(PAPER, 200.0 / 255.0))
	_boxes.append([Rect2(centre - Vector2(radius, radius + 24.0), Vector2(radius * 2.0, radius * 2.0 + 24.0)), TAKEN])
	var per_day := 1.0 / float(_map.get("cell_days", 0.25))
	var segment := per_day * _side / 2.0
	var left := Vector2(16.0, edge - 18.0)
	for k: int in range(4):
		var rect := Rect2(left + Vector2(k * segment, 0), Vector2(segment, 4))
		_canvas.draw_rect(rect, INK if k % 2 == 0 else PAPER)
		_canvas.draw_rect(rect, INK, false, 0.75)
	var font: Font = UiKit.BODY_FONT
	var words := Vector2(font.get_string_size(SCALE_WORDS, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.SMALLEST_TEXT).x,
		UiKit.SMALLEST_TEXT * LINE)
	write(_canvas, SCALE_WORDS, left + Vector2(0, -4.0 - words.y), font, UiKit.SMALLEST_TEXT, INK, 2, Color(PAPER, 200.0 / 255.0))
	_boxes.append([Rect2(left + Vector2(0, -4.0 - words.y), Vector2(maxf(4.0 * segment, words.x), words.y + 9.0)), TAKEN])
