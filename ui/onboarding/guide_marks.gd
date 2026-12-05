extends Control
## The outgoing clerk's marks (onboarding build brief 8.2): what she points
## at is marked in the fiction, with a small chalk tick drawn beside a thing
## in the room, or a wax tag tied to a paper or a book. A mark fades in over
## 0.3 seconds and goes when its lesson is done or the view changes. There
## are no arrows, no outlines, no dimming and no pop-ups: nothing here takes
## a click, and nothing else on screen changes.

const UiKit := preload("res://ui/ui_kit.gd")

const FADE_SECONDS := 0.3
const CHALK := Color(0.96, 0.95, 0.88)
const WAX := Color("a8322a")
const WAX_DARK := Color("6e1c18")
const STRING := Color("d8c9a0")
const MARK_SIZE := Vector2(42, 42)

## Skips the fade: tests and screenshots.
var quick: bool = false
var _marks: Dictionary = {}


## One mark: a chalk tick or a wax tag.
class Mark:
	extends Control
	var mark: String = "tick"
	var way: bool = false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = MARK_SIZE

	func _draw() -> void:
		if mark == "tag":
			# A wax tag on a short string, tied to the paper's corner.
			draw_line(Vector2(6, 6), Vector2(18, 16), STRING, 3.0)
			var tag := PackedVector2Array([Vector2(14, 16), Vector2(24, 10), Vector2(38, 22), Vector2(36, 36), Vector2(22, 38)])
			draw_colored_polygon(tag, WAX)
			draw_polyline(tag + PackedVector2Array([tag[0]]), WAX_DARK, 2.0)
			draw_circle(Vector2(20, 18), 2.5, WAX_DARK)
		else:
			# A tick in chalk: two strokes, the long one a little rough.
			draw_line(Vector2(6, 22), Vector2(16, 34), CHALK, 5.0)
			draw_line(Vector2(16, 34), Vector2(36, 6), CHALK, 5.0)
			draw_line(Vector2(8, 21), Vector2(15, 30), Color(CHALK, 0.5), 2.0)


func _init() -> void:
	name = "GuideMarks"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Shows these marks and no others: [{"key", "rect" (on screen), "mark",
## "way"}]. A mark already up moves with its thing; a new one fades in.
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
				mark.modulate.a = 0.0
				mark.create_tween().tween_property(mark, "modulate:a", 1.0, FADE_SECONDS)
		if mark.mark != str(row["mark"]) or mark.way != bool(row["way"]):
			mark.mark = str(row["mark"])
			mark.way = bool(row["way"])
			mark.queue_redraw()
		mark.global_position = _beside(row["rect"], mark.mark)
	for key: String in _marks.keys():
		if not kept.has(key):
			var gone: Mark = _marks[key]
			_marks.erase(key)
			if is_instance_valid(gone):
				gone.queue_free()


## Takes every mark away.
func clear() -> void:
	show_marks([])


## The marks on show, by key.
func shown() -> Dictionary:
	return _marks.duplicate()


## Where a mark sits by its thing: a tick just off its top right corner, a
## tag hanging from the corner itself; always inside the picture.
func _beside(rect: Rect2, mark: String) -> Vector2:
	var at := rect.position + Vector2(rect.size.x, 0.0) + (Vector2(-30, -12) if mark == "tag" else Vector2(3, -24))
	var room := get_viewport_rect().size if is_inside_tree() else Vector2(1920, 1080)
	return Vector2(clampf(at.x, 6.0, room.x - MARK_SIZE.x - 6.0), clampf(at.y, 6.0, room.y - MARK_SIZE.y - 6.0)).round()
