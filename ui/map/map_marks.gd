extends RefCounted
## The clerk's marks on the map (regional map M10; MRK-1's looks, MRK-10):
## made to read over a drawn map, each on a small halo of paper.
##
## - Hearsay: a hollow ring in pencil, with a dashed ring round the area it
##   could be in. Likely: a pencil dot, with a soft wash over its area.
##   Reported: an ink dot, with a soft wash over its area if it has one.
##   Confirmed: an ink dot in a stamped square, set a little askew.
## - Raised by hand (MRK-4): the same mark in the clerk's blue ink. Struck
##   (MRK-5): a slanted line through it. Old (MRK-6): faded. Seen moving
##   (MRK-7): a dotted trail through the earlier sightings, a small ring at
##   each, and an arrow to the latest.
## - A job posted: a bold X. A party away: a small blue flag on a staff. The
##   clerk's note: a small scrap of paper in blue ink. Pencil lines: graphite.
##
## The plot's facts look like any other (MAP-10, CHT-9). Sizes are screen
## pixels times a scale: 1 on the opened map and the form, about half on the
## map on the desk. Static functions only; they draw on the canvas item
## given.

const INK := Color8(40, 31, 23)
const PAPER := Color8(239, 228, 201)
## Pencil, for hearsay and likely.
const PENCIL := Color8(92, 92, 96)
## The clerk's own ink (MB50): judgement told apart from evidence.
const CLERK := Color8(31, 77, 133)
const PENNANT := Color8(52, 74, 140)
const SCRAP := Color8(250, 246, 232)
## The pencil lines of trips (MAP-7).
const GRAPHITE := Color8(78, 78, 84, 175)
const PLANNED := Color8(92, 92, 96, 90)
## The levels, least sure first (MapNotes.LEVELS).
const LEVELS: Array[String] = ["hearsay", "likely", "reported", "confirmed"]
## The key on the opened map: [kind, a sample, its words].
const KEY: Array = [
	["marker", {"level": "hearsay"}, "Hearsay"],
	["marker", {"level": "likely"}, "Likely: heard twice"],
	["marker", {"level": "reported"}, "Reported"],
	["marker", {"level": "confirmed"}, "Confirmed"],
	["marker", {"level": "reported", "by_hand": true}, "Raised by my hand"],
	["marker", {"level": "reported", "struck": true}, "Struck"],
	["trail", {"level": "reported"}, "Seen moving"],
	["open", {}, "A job posted"],
	["away", {}, "A party away"],
	["note", {}, "My note"],
	["pencil", {}, "A trip, in pencil"],
]


## A marker's ink and how strongly it shows.
static func ink(mark: Dictionary) -> Color:
	var level := str(mark.get("level", ""))
	var colour := INK
	if bool(mark.get("by_hand", false)):
		colour = CLERK
	elif level == "hearsay" or level == "likely":
		colour = PENCIL
	var strength: float = {"hearsay": 0.55, "likely": 0.95}.get(level, 1.0)
	if bool(mark.get("stale", false)):
		strength *= 0.45
	if bool(mark.get("struck", false)):
		strength *= 0.7
	return Color(colour, strength)


## The order to draw markers in: old ones under, then the surer over the
## less sure.
static func draw_order(a: Dictionary, b: Dictionary) -> bool:
	var a_key := (0 if bool(a.get("stale", false)) else 10) + LEVELS.find(str(a.get("level", "")))
	var b_key := (0 if bool(b.get("stale", false)) else 10) + LEVELS.find(str(b.get("level", "")))
	return a_key < b_key


## The rough area a marker may be in (MRK-9), under the marks: a dashed ring
## for hearsay, a soft wash edged in its ink otherwise.
static func area(canvas: CanvasItem, at: Vector2, mark: Dictionary, radius: float, scale: float) -> void:
	if radius <= 0.0:
		return
	var colour := ink(mark)
	if str(mark.get("level", "")) == "hearsay":
		var count := maxi(12, int(TAU * radius / (7.0 * scale)))
		for k: int in range(0, count, 2):
			canvas.draw_arc(at, radius, TAU * k / count, TAU * (k + 1) / count, 4, Color(colour, colour.a * 200.0 / 255.0),
				1.3, true)
	else:
		canvas.draw_circle(at, radius, Color(colour, colour.a * 28.0 / 255.0), true, -1.0, true)
		canvas.draw_arc(at, radius, 0.0, TAU, 48, Color(colour, colour.a * 170.0 / 255.0), 1.2, true)


## One marker at a point. was: where a thing that moves was seen before,
## oldest first, as points on screen (MRK-7).
static func marker(canvas: CanvasItem, at: Vector2, mark: Dictionary, scale: float = 1.0,
		was: PackedVector2Array = PackedVector2Array()) -> void:
	var colour := ink(mark)
	var strength := colour.a
	var level := str(mark.get("level", ""))
	var radius := 4.2 * scale
	if not was.is_empty():
		_trail(canvas, was, at, colour, radius, scale)
	if level == "hearsay":
		canvas.draw_circle(at, radius + 1.4 * scale, Color(PAPER, 200.0 / 255.0 * strength), true, -1.0, true)
		canvas.draw_circle(at, radius, colour, false, 1.5, true)
	else:
		canvas.draw_circle(at, radius + 1.6 * scale, Color(PAPER, 210.0 / 255.0 * strength), true, -1.0, true)
		canvas.draw_circle(at, radius, colour, true, -1.0, true)
	if level == "confirmed":
		# Ink and a stamp: a small square round the dot, set a little askew.
		for stamp: Array in [[9.0, 1.8, 1.0], [6.8, 0.9, 0.8]]:
			var half: float = float(stamp[0]) * scale
			var corners := PackedVector2Array()
			for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1)]:
				corners.append(at + (corner * half).rotated(deg_to_rad(8.0)))
			canvas.draw_polyline(corners, Color(colour, strength * float(stamp[2])), maxf(1.0, float(stamp[1]) * scale), true)
	if bool(mark.get("struck", false)):
		var reach := 13.0 * scale
		canvas.draw_line(at + Vector2(-reach, 2.0 * scale), at + Vector2(reach, -2.0 * scale), Color(INK, 230.0 / 255.0),
			maxf(1.0, 1.8 * scale), true)


## The trail of a thing that moves: through each earlier sighting, ringed,
## and an arrow on to the latest.
static func _trail(canvas: CanvasItem, was: PackedVector2Array, at: Vector2, colour: Color, radius: float,
		scale: float) -> void:
	var points := was.duplicate()
	points.append(at)
	var strength := colour.a
	canvas.draw_polyline(points, Color(PAPER, 160.0 / 255.0 * strength), 4.0 * scale, true)
	dashed(canvas, points, Color(colour, 235.0 / 255.0 * strength), maxf(1.0, 2.0 * scale), 4.0 * scale, 3.0 * scale)
	for i: int in range(points.size() - 1):
		canvas.draw_circle(points[i], 3.2 * scale, Color(PAPER, 200.0 / 255.0 * strength), true, -1.0, true)
		canvas.draw_circle(points[i], 3.2 * scale, Color(colour, 170.0 / 255.0 * strength), false, 1.2, true)
	var from := points[points.size() - 2]
	var way := (at - from).normalized() if at != from else Vector2.RIGHT
	var tip := at - way * (radius + 3.0 * scale)
	var wide := 4.0 * scale
	canvas.draw_colored_polygon(PackedVector2Array([tip, tip - way * wide * 1.6 + way.orthogonal() * wide,
		tip - way * wide * 1.6 - way.orthogonal() * wide]), Color(colour, 220.0 / 255.0 * strength))


## A job posted: a bold X.
static func job(canvas: CanvasItem, at: Vector2, scale: float = 1.0) -> void:
	var arm := 6.0 * scale
	for stroke: Array in [[4.5, Color(PAPER, 220.0 / 255.0)], [2.2, INK]]:
		var width := maxf(1.0, float(stroke[0]) * scale)
		canvas.draw_line(at - Vector2(arm, arm), at + Vector2(arm, arm), stroke[1], width, true)
		canvas.draw_line(at + Vector2(-arm, arm), at + Vector2(arm, -arm), stroke[1], width, true)


## A party away: a small blue flag on a staff, where it should be.
static func party(canvas: CanvasItem, at: Vector2, scale: float = 1.0) -> void:
	var top := at - Vector2(0, 16.0 * scale)
	canvas.draw_line(at, top, Color(PAPER, 220.0 / 255.0), maxf(1.0, 3.6 * scale), true)
	var flag := PackedVector2Array([top, top + Vector2(12.0, 3.5) * scale, top + Vector2(0, 7.0 * scale)])
	canvas.draw_colored_polygon(flag, PENNANT)
	var edge := flag.duplicate()
	edge.append(top)
	canvas.draw_polyline(edge, Color(PAPER, 230.0 / 255.0), 1.0, true)
	canvas.draw_line(at, top, INK, maxf(1.0, 1.6 * scale), true)
	canvas.draw_circle(at, 2.0 * scale, INK, true, -1.0, true)


## The clerk's note: a scrap of paper pinned there, written on in their ink.
static func note(canvas: CanvasItem, at: Vector2, scale: float = 1.0) -> void:
	var w := 10.0 * scale
	var h := 11.0 * scale
	var corner := at - Vector2(w, h) / 2.0
	var fold := 3.0 * scale
	var scrap := PackedVector2Array([corner, corner + Vector2(w - fold, 0), corner + Vector2(w, fold), corner + Vector2(w, h),
		corner + Vector2(0, h)])
	canvas.draw_colored_polygon(scrap, SCRAP)
	var edge := scrap.duplicate()
	edge.append(corner)
	canvas.draw_polyline(edge, CLERK, maxf(1.0, 1.2 * scale), true)
	for k: int in range(3):
		var y := corner.y + 3.5 * scale + k * 2.4 * scale
		canvas.draw_line(Vector2(corner.x + 2.0 * scale, y), Vector2(corner.x + w - 2.0 * scale, y), Color(CLERK, 200.0 / 255.0),
			maxf(1.0, 0.8 * scale), true)


## A trip in pencil (MAP-7): the route planned faint and dashed, the walk in
## graphite, a little aside so the two read apart.
static func pencil(canvas: CanvasItem, walked: PackedVector2Array, planned: PackedVector2Array, scale: float = 1.0) -> void:
	if planned.size() > 1:
		dashed(canvas, planned, PLANNED, 1.1, 4.0 * scale, 4.0 * scale)
	if walked.size() > 1:
		canvas.draw_polyline(walked, GRAPHITE, maxf(1.0, 1.5 * scale), true)


## The key's sample of a kind of mark, centred on a point.
static func sample(canvas: CanvasItem, kind: String, at: Vector2, mark: Dictionary) -> void:
	match kind:
		"marker":
			marker(canvas, at, mark)
		"trail":
			marker(canvas, at + Vector2(6, 0), mark, 1.0, PackedVector2Array([at + Vector2(-10, 0)]))
		"open":
			job(canvas, at)
		"away":
			party(canvas, at + Vector2(-4, 7))
		"note":
			note(canvas, at)
		"pencil":
			pencil(canvas, PackedVector2Array([at + Vector2(-12, 4), at + Vector2(-2, -3), at + Vector2(12, 2)]),
				PackedVector2Array())


## A line drawn in dashes along points.
static func dashed(canvas: CanvasItem, points: PackedVector2Array, colour: Color, width: float, dash: float, gap: float) -> void:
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
