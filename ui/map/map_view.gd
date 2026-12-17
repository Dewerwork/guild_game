extends Control
## The clerk's map, drawn as a regular map (regional map M10, MAP-11,
## MAP-12): the ground in its colours, woods, hills and mountains drawn as
## trees and peaks, the rivers winding, the roads as lines, each place as a
## small picture with its name beside it and the areas named across them;
## a compass and a scale where there is room (MapDrawing draws all that).
## The whole map is charted from the start (MAP-6, CHT-1). On the dispatch
## form it carries the route there in ink and the route home dashed, with
## the days of each written beside it, the clerk's waypoints as small rings,
## the job's place ringed in red, and the party's own way in pencil once
## they have said they would rather take it.
##
## It shows the part of the map that matters: the routes and the job's
## place, with a margin, as a square; or the whole map.
##
## A click on a cell asks for a waypoint on the route there; with Shift, on
## the route home (cell_clicked). It draws only the views it is given
## (RoutePlans.map_view and RoutePlans.view, through Simulation.route_view)
## and asks the game nothing.
##
## As the clerk's own map (regional map M4, MAP-4, MAP-5), it draws the
## whole map with the layers MapNotes.view adds, each shown unless `layers`
## says false: "terrain", "ways", "lie" (the lie of the land as a wash,
## darker for harder ground), "pencil" (the trips, in graphite), "open" (the
## jobs posted), "away" (parties where they should be), "markers" (the
## plot's facts and the desk's own, drawn alike, with where a thing that
## moves was seen before; only those heard of within `within_days`, MRK-8),
## "danger" (the desk's guess, a red wash darker for worse) and "notes" (the
## clerk's own). The marks look as MapMarks draws them (MRK-1, MRK-10),
## about half size on the small map on the desk. `picked` rings the cell
## the clerk is writing a note at.

signal cell_clicked(cell: Vector2i, home: bool)

const UiKit := preload("res://ui/ui_kit.gd")
const MapDrawing := preload("res://ui/map/map_drawing.gd")
const MapMarks := preload("res://ui/map/map_marks.gd")

const PENCIL := Color(0.42, 0.42, 0.42, 0.9)
## The least the marks are scaled to, on the small map on the desk.
const SMALL_MARKS := 0.55
const LABEL_SIZE := UiKit.SMALLEST_TEXT
## How far from a place a click still names it, in cells.
const NEAR := 1
## Cells of margin round what the map shows.
const MARGIN := 2

var _map: Dictionary = {}
var _routes: Dictionary = {}
var _theirs := false
## The top-left cell shown, and how many cells across.
var _origin := Vector2i.ZERO
var _span := 64
## Which layers show: a layer is drawn unless its name maps to false.
var layers: Dictionary = {}
## The whole map, not the country around what is drawn.
var whole := false
## The double border, the compass and the scale, where there is room.
var framed := true
## The cell being written at, ringed, or (-1, -1).
var picked := Vector2i(-1, -1)
## The names written on the map when it was last drawn: places' and areas'.
var named: Array[String] = []
## Markers heard of within this many days of the map's day show; 0 shows
## them all (MRK-8: a cluster of sightings over four weeks).
var within_days := 0


func _init() -> void:
	name = "MapView"
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	custom_minimum_size = Vector2(320, 320)
	# The washes are scaled up smoothly from a pixel a cell (MAP-12).
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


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


## Fits the window to the routes and the job's place, with a margin; the
## whole map when there are none.
func _frame() -> void:
	if whole:
		_origin = Vector2i.ZERO
		_span = cells()
		return
	var low := Vector2i(cells(), cells())
	var high := Vector2i(-1, -1)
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


## True when a layer is drawn.
func shows(layer: String) -> bool:
	return bool(layers.get(layer, true))


## A place's name and what the old survey says of it, under the pointer; on
## the wall map, a party away, a job or a marker there first.
func _get_tooltip(at_position: Vector2) -> String:
	var cell := cell_at(at_position)
	if cell.x < 0:
		return ""
	var said: Array[String] = []
	for key: String in ["notes", "away", "open", "markers"]:
		if not shows(key):
			continue
		for mark: Dictionary in _map.get(key, []):
			if key == "markers" and not heard_within(mark):
				continue
			if absi(int(mark["x"]) - cell.x) <= NEAR and absi(int(mark["y"]) - cell.y) <= NEAR:
				said.append(_mark_words(key, mark))
	if not said.is_empty():
		return "\n".join(PackedStringArray(said))
	for place: Dictionary in _map.get("places", []):
		if absi(int(place["x"]) - cell.x) <= NEAR and absi(int(place["y"]) - cell.y) <= NEAR:
			var text := str(place.get("text", ""))
			return str(place["name"]) + ("\n" + text if not text.is_empty() else "")
	return ""


func _draw() -> void:
	if _map.is_empty():
		return
	var drawing := MapDrawing.new(self, _map, _origin, _span, cell_size(), layers)
	drawing.draw(_keep_clear(), framed)
	named = drawing.named
	if shows("pencil"):
		_draw_pencil()
	_draw_marks()
	if not _routes.is_empty():
		_draw_routes()


## Where the marks and routes go over the drawing, which the names keep
## clear of.
func _keep_clear() -> Array[Rect2]:
	var side := cell_size()
	var out: Array[Rect2] = []
	for key: String in ["markers", "open", "away", "notes"]:
		if not shows(key):
			continue
		for mark: Dictionary in _map.get(key, []):
			out.append(Rect2(centre(Vector2i(int(mark["x"]), int(mark["y"]))) - Vector2(side, side) * 0.8, Vector2(side, side) * 1.6))
	if not _routes.is_empty():
		for key: String in ["out", "back"]:
			for cell: Array in (_routes[key] as Dictionary)["cells"]:
				out.append(Rect2(centre(Vector2i(int(cell[0]), int(cell[1]))) - Vector2(side, side) * 0.4, Vector2(side, side) * 0.8))
		var site: Array = _routes["site"]
		out.append(Rect2(centre(Vector2i(int(site[0]), int(site[1]))) - Vector2(side, side) * 1.7, Vector2(side, side) * 3.4))
	return out


## The wall map's marks (MAP-4, MRK-1, MRK-10): the jobs on the board, the
## parties away, the clerk's notes and the markers, each in the look
## MapMarks gives it; old markers under, the surer over the less sure.
func _draw_marks() -> void:
	var side := cell_size()
	var scale := mark_scale()
	var markers: Array = []
	if shows("markers"):
		for mark: Dictionary in _map.get("markers", []):
			if heard_within(mark):
				markers.append(mark)
		markers.sort_custom(MapMarks.draw_order)
		for mark: Dictionary in markers:
			MapMarks.area(self, _at(mark), mark, side * (float(mark.get("spread", 0)) + 0.5) if int(mark.get("spread", 0)) > 0 else 0.0,
				scale)
	if shows("open"):
		for mark: Dictionary in _map.get("open", []):
			MapMarks.job(self, _at(mark), scale)
	for mark: Dictionary in markers:
		MapMarks.marker(self, _at(mark), mark, scale, _was(mark))
	if shows("away"):
		for mark: Dictionary in _map.get("away", []):
			MapMarks.party(self, _at(mark), scale)
	if shows("notes"):
		for mark: Dictionary in _map.get("notes", []):
			MapMarks.note(self, _at(mark) + Vector2(0.3, -0.3) * side, scale)
	if picked.x >= 0:
		draw_arc(centre(picked), side * 1.2, 0.0, TAU, 20, UiKit.INK, 1.0, true)


## How big the marks are drawn: whole on the opened map and the form, about
## half on the small map on the desk.
func mark_scale() -> float:
	return clampf(cell_size() / 8.0, SMALL_MARKS, 1.0)


func _at(mark: Dictionary) -> Vector2:
	return centre(Vector2i(int(mark["x"]), int(mark["y"])))


## True when a marker was heard of within the days the map shows (MRK-8).
func heard_within(mark: Dictionary) -> bool:
	return within_days <= 0 or int(_map.get("day", 0)) - int(mark.get("heard_day", 0)) < within_days


## Where a thing that moves was seen before (MRK-7), oldest first, on screen.
func _was(mark: Dictionary) -> PackedVector2Array:
	var out := PackedVector2Array()
	for spot: Dictionary in mark.get("was", []):
		out.append(_at(spot))
	return out


## What a mark says under the pointer.
static func _mark_words(key: String, mark: Dictionary) -> String:
	match key:
		"away":
			return "%s: %s" % [mark["name"], mark.get("where", "")]
		"open":
			return "Posted: %s" % mark["title"]
		"notes":
			return "Day %d: %s" % [int(mark["day"]), mark["text"]]
		_:
			var said := "%s: %s" % [mark["name"], "; ".join(PackedStringArray(mark.get("texts", [])))]
			if mark.has("level"):
				said += ". " + str(mark["level"]).capitalize() + (", by my hand" if bool(mark.get("by_hand", false)) else "") \
					+ (", struck" if bool(mark.get("struck", false)) else "")
			return said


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
	var aside := Vector2(0.12, 0.12) * cell_size()
	for line: Dictionary in _map.get("pencil", []):
		var walked := _points(line.get("cells", []))
		for i: int in range(walked.size()):
			walked[i] += aside
		MapMarks.pencil(self, walked, _points(line.get("planned", [])), mark_scale())


## A polyline drawn in dashes of about `dash` long.
func _dashed(points: PackedVector2Array, color: Color, width: float, dash: float) -> void:
	for i: int in range(1, points.size()):
		draw_dashed_line(points[i - 1], points[i], color, width, maxf(1.0, dash))
