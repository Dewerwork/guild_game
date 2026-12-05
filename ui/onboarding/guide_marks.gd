extends Control
## The outgoing clerk's marks: what she points at is ringed in chalk, big
## enough to be seen across the hall, and the ring breathes so the eye finds
## it. A paper or a book takes a wax tag on its corner instead. A thing in
## another view is marked by a chalk arrow at the edge of the screen that
## leads there, with the key that goes that way drawn beside it. A mark
## fades in over 0.3 seconds and goes when its step is done or the view
## changes. Nothing here takes a click, and nothing else on screen dims.
##
## (The first build kept to a small static tick and no arrows, as the brief
## asked. Nobody could find it. README decision O34.)

const UiKit := preload("res://ui/ui_kit.gd")

const FADE_SECONDS := 0.3
const BREATH_SECONDS := 0.7
const BREATH := 1.08
const CHALK := Color(0.98, 0.97, 0.9)
const CHALK_SHADE := Color(0.1, 0.07, 0.05, 0.55)
const WAX := Color("a8322a")
const WAX_DARK := Color("6e1c18")
const STRING := Color("d8c9a0")
const TAG_SIZE := Vector2(66, 66)
const ARROW_SIZE := Vector2(190, 84)
## How far a ring stands off the thing it is round, and how big it may grow.
const RING_ROOM := 16.0
const RING_MOST := Vector2(420, 330)
const RING_LEAST := Vector2(84, 72)

## Skips the fade and the breathing: tests and screenshots.
var quick: bool = false
var _marks: Dictionary = {}


## One mark: a chalk ring ("tick"), a wax tag, or an arrow on the way.
class Mark:
	extends Control
	## "tick" (chalk, round the thing) or "tag" (wax, on a paper's corner).
	var mark: String = "tick"
	## True when it marks the way to another view: an arrow, not a ring.
	var way: bool = false
	## The key that goes that way ("Down", "Esc"), or "" for a click.
	var key: String = ""
	## Which way the arrow points: "down", "up", "left" or "right".
	var heading: String = "down"

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if way:
			_draw_arrow()
		elif mark == "tag":
			# A wax tag on a short string, tied to the paper's corner.
			var s := size.x / 42.0
			draw_line(Vector2(6, 6) * s, Vector2(18, 16) * s, STRING, 3.0 * s)
			var tag := PackedVector2Array([Vector2(14, 16) * s, Vector2(24, 10) * s, Vector2(38, 22) * s, Vector2(36, 36) * s, Vector2(22, 38) * s])
			draw_colored_polygon(tag, WAX)
			draw_polyline(tag + PackedVector2Array([tag[0]]), WAX_DARK, 2.0 * s)
			draw_circle(Vector2(20, 18) * s, 2.5 * s, WAX_DARK)
		else:
			# A ring in chalk, drawn twice by a hurried hand, over a soft
			# shadow so it shows on pale plaster as on dark wood.
			_ring(Rect2(Vector2(5, 5), size - Vector2(10, 10)), CHALK_SHADE, 11.0)
			_ring(Rect2(Vector2(5, 5), size - Vector2(10, 10)), CHALK, 6.0)
			_ring(Rect2(Vector2(10, 8), size - Vector2(17, 18)), Color(CHALK, 0.55), 2.5)

	func _ring(box: Rect2, ink: Color, wide: float) -> void:
		var points := PackedVector2Array()
		for i: int in range(49):
			var turn := TAU * i / 48.0
			points.append(box.get_center() + Vector2(cos(turn) * box.size.x, sin(turn) * box.size.y) * 0.5)
		draw_polyline(points, ink, wide, true)

	func _draw_arrow() -> void:
		var font := UiKit.bold_font()
		var font_size := UiKit.fs(22)
		var words := key if not key.is_empty() else "Click"
		var cap := Vector2(maxf(72.0, font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 28.0), 46.0)
		var cap_at := Vector2(0, (size.y - cap.y) / 2.0)
		var from := Vector2(cap.x + 12.0, size.y / 2.0)
		var to := Vector2(size.x - 8.0, size.y / 2.0)
		if heading == "left":
			cap_at.x = size.x - cap.x
			from = Vector2(size.x - cap.x - 12.0, size.y / 2.0)
			to = Vector2(8.0, size.y / 2.0)
		elif heading in ["down", "up"]:
			cap_at = Vector2(0, (size.y - cap.y) / 2.0)
			var x := cap.x + (size.x - cap.x) / 2.0
			from = Vector2(x, 8.0 if heading == "down" else size.y - 8.0)
			to = Vector2(x, size.y - 8.0 if heading == "down" else 8.0)
		# The key, as a keycap chalked on the wood.
		draw_rect(Rect2(cap_at, cap), CHALK_SHADE, true)
		draw_rect(Rect2(cap_at, cap), CHALK, false, 4.0)
		draw_string(font, cap_at + Vector2(14.0, cap.y / 2.0 + font_size * 0.36), words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, CHALK)
		# The arrow: a shaft and a head, with the same shadow.
		var along := (to - from).normalized()
		var across := Vector2(-along.y, along.x)
		for pass_at: int in range(2):
			var ink := CHALK_SHADE if pass_at == 0 else CHALK
			var wide := 13.0 if pass_at == 0 else 7.0
			draw_line(from, to, ink, wide, true)
			draw_line(to, to - along * 26.0 + across * 20.0, ink, wide, true)
			draw_line(to, to - along * 26.0 - across * 20.0, ink, wide, true)


func _init() -> void:
	name = "GuideMarks"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Shows these marks and no others: [{"key", "rect" (on screen), "mark",
## "way", "press" (the key to press, for a way), "heading"}]. A mark already
## up moves with its thing; a new one fades in.
func show_marks(wanted: Array) -> void:
	var kept := {}
	for row: Dictionary in wanted:
		var key := str(row["key"])
		kept[key] = true
		var mark: Mark = _marks.get(key)
		if mark == null or not is_instance_valid(mark):
			mark = Mark.new()
			mark.name = "Mark_%s" % key.replace(":", "_")
			add_child(mark)
			_marks[key] = mark
			if not quick and is_inside_tree():
				# A new mark lands big and settles, so a change of place is seen.
				mark.modulate.a = 0.0
				mark.scale = Vector2(1.6, 1.6)
				var land := mark.create_tween().set_parallel(true)
				land.tween_property(mark, "modulate:a", 1.0, FADE_SECONDS)
				land.tween_property(mark, "scale", Vector2.ONE, FADE_SECONDS).set_trans(Tween.TRANS_SINE)
				var breath := mark.create_tween().set_loops()
				breath.tween_interval(FADE_SECONDS)
				breath.tween_property(mark, "scale", Vector2(BREATH, BREATH), BREATH_SECONDS).set_trans(Tween.TRANS_SINE)
				breath.tween_property(mark, "scale", Vector2.ONE, BREATH_SECONDS).set_trans(Tween.TRANS_SINE)
		var way := bool(row["way"])
		var press := str(row.get("press", ""))
		var heading := str(row.get("heading", "down"))
		if mark.mark != str(row["mark"]) or mark.way != way or mark.key != press or mark.heading != heading:
			mark.mark = str(row["mark"])
			mark.way = way
			mark.key = press
			mark.heading = heading
			mark.queue_redraw()
		var place := _place(row["rect"], mark)
		if mark.size != place.size:
			mark.size = place.size
			mark.pivot_offset = place.size / 2.0
			mark.queue_redraw()
		mark.global_position = place.position
		mark.set_meta("rect", row["rect"])
	for key: String in _marks.keys():
		if not kept.has(key):
			var gone: Mark = _marks[key]
			_marks.erase(key)
			if is_instance_valid(gone):
				gone.queue_free()


## Flashes every mark, big to small, so the eye is drawn to it.
func flash() -> void:
	if quick or not is_inside_tree():
		return
	for mark: Mark in _marks.values():
		if not is_instance_valid(mark):
			continue
		var pop := mark.create_tween()
		for _i: int in range(2):
			pop.tween_property(mark, "modulate", Color(1.0, 0.85, 0.3), 0.01)
			pop.tween_property(mark, "scale", Vector2(1.7, 1.7), 0.12).set_trans(Tween.TRANS_SINE)
			pop.tween_property(mark, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_SINE)
		pop.tween_property(mark, "modulate", Color.WHITE, 0.2)


## Takes every mark away.
func clear() -> void:
	show_marks([])


## The marks on show, by key.
func shown() -> Dictionary:
	return _marks.duplicate()


## Where a mark goes for its thing: a ring round it (no bigger than a
## window, no smaller than a hand), a tag hanging from its top right corner,
## an arrow centred on the place the way lies; always inside the picture.
func _place(rect: Rect2, mark: Mark) -> Rect2:
	var room := get_viewport_rect().size if is_inside_tree() else Vector2(1920, 1080)
	var out := Rect2()
	if mark.way:
		out = Rect2(rect.get_center() - ARROW_SIZE / 2.0, ARROW_SIZE)
	elif mark.mark == "tag":
		out = Rect2(rect.position + Vector2(rect.size.x - 46.0, -20.0), TAG_SIZE)
	else:
		var ring := (rect.size + Vector2(RING_ROOM, RING_ROOM) * 2.0).clamp(RING_LEAST, RING_MOST)
		out = Rect2(rect.get_center() - ring / 2.0, ring)
	out.position = Vector2(clampf(out.position.x, 6.0, maxf(6.0, room.x - out.size.x - 6.0)),
		clampf(out.position.y, 6.0, maxf(6.0, room.y - out.size.y - 6.0))).round()
	return out
