extends Control
## The clerk's map, drawn as on paper (regional map M2, MAP-9): blank cells
## bare, sketchy ones in a faint wash, charted ones in a stronger one, the
## terrain as hatching, the ways as lines (a road solid, a path dashed, a
## trail dotted), places as small marks, the guild as a filled square and
## the job's place ringed in red. On the dispatch form it carries the route
## there in ink and the route home dashed, with the days of each written
## beside it, the clerk's waypoints as small rings, and the party's own way
## in pencil once they have said they would rather take it.
##
## It shows the part of the map that matters: the country the survey shows,
## the routes and the job's place, with a margin, as a square.
##
## A click on a cell asks for a waypoint on the route there; with Shift, on
## the route home (cell_clicked). It draws only the views it is given
## (RoutePlans.map_view and RoutePlans.view, through Simulation.route_view)
## and asks the game nothing.

signal cell_clicked(cell: Vector2i, home: bool)

const UiKit := preload("res://ui/ui_kit.gd")

const WASH_SKETCHY := Color(0.55, 0.45, 0.30, 0.10)
const WASH_CHARTED := Color(0.55, 0.45, 0.30, 0.22)
const WATER := Color(0.36, 0.47, 0.55, 0.55)
const PENCIL := Color(0.42, 0.42, 0.42, 0.9)
const LABEL_SIZE := UiKit.SMALLEST_TEXT
## How far from a place a click still names it, in cells.
const NEAR := 1
## Cells of margin round what the map shows.
const MARGIN := 2
## Kinds of place drawn as a small triangle: what a lost party knows when it
## reaches it.
const LANDMARKS: Array[String] = ["landmark", "crag", "cairn", "pass", "bridge", "ford"]

var _map: Dictionary = {}
var _routes: Dictionary = {}
var _theirs := false
## The top-left cell shown, and how many cells across.
var _origin := Vector2i.ZERO
var _span := 64


func _init() -> void:
	name = "MapView"
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	custom_minimum_size = Vector2(320, 320)


## What to draw: the clerk's map, the routes on it (or {}), and whether the
## party's own way is drawn in pencil.
func show_map(map: Dictionary, routes: Dictionary = {}, theirs: bool = false) -> void:
	_map = map
	_routes = routes
	_theirs = theirs
	tooltip_text = " " if not map.is_empty() else ""
	_frame()
	queue_redraw()


func cells() -> int:
	return int(_map.get("size", 64))


## Fits the window to the country the survey shows, the routes and the
## job's place, with a margin; the whole map when there is none of them.
func _frame() -> void:
	var low := Vector2i(cells(), cells())
	var high := Vector2i(-1, -1)
	var states: Array = _map.get("survey", [])
	for y: int in range(states.size()):
		var row := str(states[y])
		for x: int in range(row.length()):
			if row[x] != "b":
				low = Vector2i(mini(low.x, x), mini(low.y, y))
				high = Vector2i(maxi(high.x, x), maxi(high.y, y))
	var marks: Array = []
	if not _routes.is_empty():
		marks.append(_routes["site"])
		for key: String in ["out", "back"]:
			marks.append_array((_routes[key] as Dictionary)["cells"])
		var theirs: Dictionary = _routes.get("theirs", {})
		for key: String in ["out", "back"]:
			marks.append_array(theirs.get(key, []))
	for mark: Array in marks:
		low = Vector2i(mini(low.x, int(mark[0])), mini(low.y, int(mark[1])))
		high = Vector2i(maxi(high.x, int(mark[0])), maxi(high.y, int(mark[1])))
	if high.x < 0:
		_origin = Vector2i.ZERO
		_span = cells()
		return
	low -= Vector2i(MARGIN, MARGIN)
	high += Vector2i(MARGIN, MARGIN)
	_span = mini(cells(), maxi(high.x - low.x, high.y - low.y) + 1)
	var middle := (low + high) / 2
	_origin = Vector2i(clampi(middle.x - _span / 2, 0, cells() - _span), clampi(middle.y - _span / 2, 0, cells() - _span))


## The side of a cell on screen.
func cell_size() -> float:
	return minf(size.x, size.y) / float(_span)


## The cell under a point, or (-1, -1) off what is shown.
func cell_at(point: Vector2) -> Vector2i:
	var side := cell_size()
	var cell := _origin + Vector2i(floori(point.x / side), floori(point.y / side))
	if point.x < 0 or point.y < 0 or cell.x >= _origin.x + _span or cell.y >= _origin.y + _span:
		return Vector2i(-1, -1)
	return cell


## The middle of a cell on screen.
func centre(cell: Vector2i) -> Vector2:
	var side := cell_size()
	return Vector2((cell.x - _origin.x + 0.5) * side, (cell.y - _origin.y + 0.5) * side)


## Days in the clerk's words, to the half day: "½ day", "1 day", "5½ days".
static func days_words(days: float) -> String:
	var halves := maxi(1, roundi(days * 2.0))
	var whole := halves / 2
	var text := ("%d" % whole if whole > 0 else "") + ("½" if halves % 2 == 1 else "")
	return "%s %s" % [text, "day" if halves <= 2 else "days"]


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT or _map.is_empty():
		return
	var cell := cell_at(click.position)
	if cell.x < 0:
		return
	accept_event()
	cell_clicked.emit(cell, click.shift_pressed)


## A place's name and what the old survey says of it, under the pointer.
func _get_tooltip(at_position: Vector2) -> String:
	var cell := cell_at(at_position)
	if cell.x < 0:
		return ""
	for place: Dictionary in _map.get("places", []):
		if absi(int(place["x"]) - cell.x) <= NEAR and absi(int(place["y"]) - cell.y) <= NEAR:
			var text := str(place.get("text", ""))
			return str(place["name"]) + ("\n" + text if not text.is_empty() else "")
	return ""


func _draw() -> void:
	if _map.is_empty():
		return
	var side := cell_size()
	draw_rect(Rect2(Vector2.ZERO, Vector2(_span, _span) * side), UiKit.PAPER_BORDER, false, 1.0)
	for y: int in range(_origin.y, mini(_origin.y + _span, (_map["survey"] as Array).size())):
		var states := str(_map["survey"][y])
		var terrain := str(_map["terrain"][y])
		for x: int in range(_origin.x, mini(_origin.x + _span, states.length())):
			if states[x] == "b":
				continue
			var rect := Rect2(Vector2(x - _origin.x, y - _origin.y) * side, Vector2(side, side))
			draw_rect(rect, WASH_CHARTED if states[x] == "c" else WASH_SKETCHY)
			_draw_terrain(terrain[x], rect, 0.7 if states[x] == "c" else 0.35)
	for way: Dictionary in _map.get("ways", []):
		_draw_way(way)
	for crossing: Dictionary in _map.get("crossings", []):
		_draw_crossing(crossing)
	_draw_pencil()
	for place: Dictionary in _map.get("places", []):
		_draw_place(place)
	var guild: Array = _map["guild"]
	var at := centre(Vector2i(int(guild[0]), int(guild[1])))
	draw_rect(Rect2(at - Vector2(side, side) * 0.6, Vector2(side, side) * 1.2), UiKit.INK)
	if not _routes.is_empty():
		_draw_routes()


## A cell's terrain as hatching, in ink as dark as the survey is sure.
func _draw_terrain(letter: String, rect: Rect2, strength: float) -> void:
	var ink := Color(UiKit.INK, strength)
	var mid := rect.get_center()
	var s := rect.size.x
	match letter:
		"a":
			draw_line(rect.position + Vector2(0.2, 0.8) * s, rect.position + Vector2(0.8, 0.2) * s, Color(ink, strength * 0.6))
		"f":
			draw_circle(mid, s * 0.18, Color(ink, strength * 0.8))
		"d":
			draw_circle(mid - Vector2(s * 0.2, 0), s * 0.16, ink)
			draw_circle(mid + Vector2(s * 0.2, 0), s * 0.16, ink)
		"h":
			draw_arc(mid + Vector2(0, s * 0.2), s * 0.3, PI, TAU, 6, ink, 1.0)
		"m":
			draw_polyline(PackedVector2Array([mid + Vector2(-0.38, 0.3) * s, mid + Vector2(0, -0.35) * s,
				mid + Vector2(0.38, 0.3) * s]), ink, 1.2)
		"s":
			draw_line(mid + Vector2(-0.3, -0.12) * s, mid + Vector2(0.3, -0.12) * s, ink)
			draw_line(mid + Vector2(-0.2, 0.15) * s, mid + Vector2(0.2, 0.15) * s, ink)
		"r", "l":
			draw_rect(rect, Color(WATER, WATER.a * strength / 0.7))
		"u":
			draw_rect(Rect2(mid - Vector2(s, s) * 0.2, Vector2(s, s) * 0.4), ink, false, 1.0)


func _draw_way(way: Dictionary) -> void:
	var points := PackedVector2Array()
	for cell: Array in way["cells"]:
		points.append(centre(Vector2i(int(cell[0]), int(cell[1]))))
	match str(way["kind"]):
		"road":
			draw_polyline(points, Color(UiKit.INK, 0.85), 2.0)
		"path":
			_dashed(points, Color(UiKit.INK, 0.75), 1.5, cell_size() * 0.8)
		_:
			_dashed(points, Color(UiKit.INK, 0.65), 1.0, cell_size() * 0.35)


func _draw_crossing(crossing: Dictionary) -> void:
	var at := centre(Vector2i(int(crossing["x"]), int(crossing["y"])))
	var s := cell_size()
	if str(crossing["kind"]) == "bridge":
		for side: float in [-0.35, 0.35]:
			draw_line(at + Vector2(-0.5, side) * s, at + Vector2(0.5, side) * s, UiKit.INK, 1.5)
	else:
		for dot: float in [-0.3, 0.0, 0.3]:
			draw_circle(at + Vector2(dot * s, 0), s * 0.1, UiKit.INK)


func _draw_place(place: Dictionary) -> void:
	var at := centre(Vector2i(int(place["x"]), int(place["y"])))
	var s := cell_size()
	if LANDMARKS.has(str(place["kind"])):
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, -0.4) * s, at + Vector2(0.35, 0.3) * s,
			at + Vector2(-0.35, 0.3) * s]), Color(UiKit.INK, 0.8))
	else:
		draw_circle(at, s * 0.3, Color(UiKit.INK, 0.8))


func _draw_routes() -> void:
	var s := cell_size()
	if _theirs and not (_routes.get("theirs", {}) as Dictionary).is_empty():
		var theirs: Dictionary = _routes["theirs"]
		draw_polyline(_points(theirs["out"]), PENCIL, 2.0)
		_dashed(_points(theirs["back"]), PENCIL, 2.0, s * 1.2)
	var out: Dictionary = _routes["out"]
	var back: Dictionary = _routes["back"]
	draw_polyline(_points(out["cells"]), UiKit.HAND_INK, 2.5)
	_dashed(_points(back["cells"]), UiKit.HAND_INK, 2.0, s * 1.2)
	for points: Array in [out["points"], back["points"]]:
		for point: Array in points:
			draw_arc(centre(Vector2i(int(point[0]), int(point[1]))), s * 0.8, 0, TAU, 16, UiKit.HAND_INK, 1.5)
	var site: Array = _routes["site"]
	var at := centre(Vector2i(int(site[0]), int(site[1])))
	draw_arc(at, s * 1.6, 0, TAU, 24, UiKit.STAMP_RED, 2.0)
	_write(str(_routes.get("place", "")), at + Vector2(s * 2.0, -s * 0.5), UiKit.STAMP_RED)
	_write_days(out, -1.0)
	_write_days(back, 1.0)


## The days of a route written beside its middle, above it for the route
## there and below for the way home.
func _write_days(route: Dictionary, below: float) -> void:
	var cells_of: Array = route["cells"]
	if cells_of.size() < 2:
		return
	var middle: Array = cells_of[cells_of.size() / 2]
	var at := centre(Vector2i(int(middle[0]), int(middle[1])))
	_write(days_words(float(route["days"])), at + Vector2(cell_size(), below * cell_size() * 1.5 + (LABEL_SIZE if below > 0 else 0)),
		UiKit.HAND_INK, UiKit.hand_font())


## Text on the map, on a patch of clean paper, kept inside it.
func _write(text: String, at: Vector2, color: Color, font: Font = UiKit.BODY_FONT) -> void:
	if text.is_empty():
		return
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_SIZE).x
	var edge := cell_size() * _span
	var spot := Vector2(clampf(at.x, 2.0, maxf(2.0, edge - wide - 2.0)), clampf(at.y, LABEL_SIZE, edge - 4.0))
	draw_rect(Rect2(spot - Vector2(2, LABEL_SIZE * 0.8), Vector2(wide + 4, LABEL_SIZE)), Color(UiKit.PAPER, 0.85))
	draw_string(font, spot, text, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_SIZE, color)


func _points(cells_of: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for cell: Array in cells_of:
		out.append(centre(Vector2i(int(cell[0]), int(cell[1]))))
	return out


## The trips debriefed, in pencil (regional map M4, MAP-7): the way each
## party really went, with the route the clerk planned faint beside it.
func _draw_pencil() -> void:
	var faint := Color(PENCIL, 0.25)
	for line: Dictionary in _map.get("pencil", []):
		var planned := _points(line.get("planned", []))
		if planned.size() > 1:
			_dashed(planned, faint, 1.0, cell_size() * 0.6)
		var walked := _points(line.get("cells", []))
		if walked.size() > 1:
			draw_polyline(walked, Color(PENCIL, 0.55), 1.2)


## A polyline drawn in dashes of about `dash` long.
func _dashed(points: PackedVector2Array, color: Color, width: float, dash: float) -> void:
	for i: int in range(1, points.size()):
		draw_dashed_line(points[i - 1], points[i], color, width, maxf(1.0, dash))
