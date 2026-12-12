extends Control
## Speech bubbles in scenes (CTR-8; UX-C1 to UX-C5): what is said at the
## hall's tables, in a room, or in an exam, outside the talk view. (Talking
## face to face uses ui/talk/bubble_column.gd.)
##
## Fully opaque, in two styles: parchment for whoever speaks, tan for the
## clerk. Each speaker has a column of their own above their head, newest
## lowest, at most three; an older one leaves at the top. A bubble never
## moves away from its speaker to dodge another: one that would overlap
## another speaker's is narrowed, and if it still overlaps, the other
## speaker's go first. Every bubble keeps its tail. The clerk has no body in
## a scene: the clerk's lines stack at the right edge of the screen, above
## the stamp rack, with the tail pointing down and right. Name tags (the
## "name_tags" group) are hidden while a bubble covers them.
##
## A line the clerk can think back on is clickable: it asks to recall what
## the clerk knows about it. A layer over the whole picture: only a bubble
## that can be clicked takes the mouse.

signal recall_requested(line_index: int)

const UiKit := preload("res://ui/ui_kit.gd")

const MAX_WIDTH := 480.0
## Bubbles over a table are narrower, as the people there are nearer each other.
const TABLE_WIDTH := 330.0
const NARROW := 210.0
const KEEP := 3
## Nothing is closer than this to the picture's edge.
const EDGE := 24.0
const GAP := 9.0
const TAIL := 15.0
const PAD_X := 12.0
const PAD_Y := 6.0
const TEXT_SIZE := 22
const SMALL_TEXT := 18
const PICTURE := Vector2(1920, 1080)
## Where the clerk's lines stack: the right edge, above the stamp rack.
const CLERK_AT := Vector2(1896, 978)
const TAG_GROUP := "name_tags"

## Asked for what a speaker's bubbles must not lie on, as rectangles on
## screen (the hall's returned-party cards, which have a button): a column
## that would lie on one starts above it instead. Set by Main.
var keep_clear: Callable

## How long a bubble takes to leave. Tests may set 0.
var fade_seconds: float = 0.25

## The bubbles on show, oldest first: {"bubble": Panel or Label, "anchor":
## Vector2, "mine", "small", "narration", "line", "speaker": the column's key}.
var _shown: Array[Dictionary] = []


func _init() -> void:
	name = "Bubbles"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Shows one line said. `anchor` is the top of the speaker's head; the
## clerk's own (`mine`) go to the right edge wherever it is. `small` is for
## people at a table. Returns the bubble.
func say(line: Dictionary, anchor: Vector2, mine: bool = false, small: bool = false) -> Control:
	var narration := str(line.get("speaker", "")) == "narrator"
	if mine:
		anchor = CLERK_AT
	elif is_inside_tree():
		# A head is given as it is on screen. On a window taller than the
		# picture the stage, and this layer with it, starts lower down.
		anchor -= global_position
	var widest := TABLE_WIDTH if small else MAX_WIDTH
	var entry := {"anchor": anchor, "mine": mine, "small": small, "narration": narration, "line": line,
		"speaker": "clerk" if mine else "narrator" if narration else "%d:%d" % [roundi(anchor.x / 6.0), roundi(anchor.y / 6.0)]}
	entry["bubble"] = _bubble(line, mine, narration, widest)
	add_child(entry["bubble"])
	_shown.append(entry)
	# A speaker keeps three; the oldest leaves at the top.
	var mine_here := _shown.filter(func(other: Dictionary) -> bool: return other["speaker"] == entry["speaker"])
	while mine_here.size() > KEEP:
		var oldest: Dictionary = mine_here.pop_front()
		_shown.erase(oldest)
		_fade(oldest)
	_make_room(entry, widest)
	# A column taller than the room above the speaker's head loses its oldest.
	while _too_tall(str(entry["speaker"])):
		var above := _shown.filter(func(other: Dictionary) -> bool: return other["speaker"] == entry["speaker"])
		var oldest: Dictionary = above[0]
		_shown.erase(oldest)
		_fade(oldest)
	_lay_out()
	return entry["bubble"]


## Whether a speaker's column, more than one bubble of it, reaches past the
## top of the picture.
func _too_tall(speaker: String) -> bool:
	var above := _shown.filter(func(other: Dictionary) -> bool: return other["speaker"] == speaker)
	if above.size() < 2:
		return false
	var tall := 0.0
	for other: Dictionary in above:
		tall += (other["bubble"] as Control).size.y + GAP + (0.0 if bool(other["narration"]) else TAIL)
	return (above[0]["anchor"] as Vector2).y - tall < EDGE


## Takes every bubble away at once.
func clear() -> void:
	for entry: Dictionary in _shown:
		_drop(entry)
	_shown.clear()
	_show_tags()


## The bubbles on show, oldest first.
func shown() -> Array[Control]:
	var out: Array[Control] = []
	for entry: Dictionary in _shown:
		out.append(entry["bubble"])
	return out


## The tail of a bubble on show, or null.
func tail_of(bubble: Control) -> Control:
	return bubble.get_node_or_null("Tail") if bubble != null and is_instance_valid(bubble) else null


## The words of every bubble on show, oldest first.
func texts() -> Array[String]:
	var out: Array[String] = []
	for entry: Dictionary in _shown:
		out.append(str((entry["line"] as Dictionary).get("text", "")))
	return out


## A bubble is a panel with its words placed by hand: their sizes are worked
## out from the font, so its height is known at once.
func _bubble(line: Dictionary, mine: bool, narration: bool, widest: float) -> Control:
	var index := int(line.get("index", -1))
	var text := str(line.get("text", ""))
	if narration:
		# On a dark band as wide as its words, so it reads over any backdrop.
		var band := UiKit.narration_band()
		var font := UiKit.italic_font()
		var inner := minf(widest, ceilf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL_TEXT).x) + 2.0)
		var told := _words(text, font, SMALL_TEXT, Color("f1e7cf"), inner)
		told.name = "Bubble_%d" % index
		told.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		told.add_theme_stylebox_override("normal", band)
		told.size += Vector2(band.content_margin_left + band.content_margin_right, band.content_margin_top + band.content_margin_bottom)
		# Narration of something seen (a glimpse in the hall) can be recalled too.
		if bool(line.get("can_recall", false)) and not mine:
			told.mouse_filter = Control.MOUSE_FILTER_STOP
			told.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			told.tooltip_text = "What do you know about this?"
			told.gui_input.connect(func(event: InputEvent) -> void:
				var click := event as InputEventMouseButton
				if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
					recall_requested.emit(index))
		return told
	var bubble := Panel.new()
	bubble.name = "Bubble_%d" % index
	var box := StyleBoxFlat.new()
	box.bg_color = UiKit.CLERK_PAPER if mine else UiKit.SPEECH_PAPER
	box.border_color = UiKit.SPEECH_EDGE
	box.set_border_width_all(3)
	box.set_corner_radius_all(9)
	box.anti_aliasing = false
	bubble.add_theme_stylebox_override("panel", box)
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var font: Font = UiKit.italic_font() if str(line.get("mark", "")) == "italics" else UiKit.BODY_FONT
	var aside_text := str(line.get("aside", ""))
	var natural := maxf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT_SIZE).x,
		UiKit.BODY_FONT.get_string_size(aside_text, HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL_TEXT).x) + 2.0
	var inner := clampf(natural, 36.0, widest - 2.0 * PAD_X)
	var said := _words(text, font, TEXT_SIZE, UiKit.INK, inner)
	said.name = "BubbleText"
	said.visible = not text.is_empty()
	bubble.add_child(said)
	if not aside_text.is_empty():
		var aside := _words(aside_text, UiKit.BODY_FONT, SMALL_TEXT, UiKit.INK_FAINT, inner)
		aside.name = "BubbleAside"
		bubble.add_child(aside)
	var tail := _Tail.new()
	tail.name = "Tail"
	tail.mine = mine
	bubble.add_child(tail)
	_fit(bubble, inner)
	if bool(line.get("can_recall", false)) and not mine:
		bubble.mouse_filter = Control.MOUSE_FILTER_STOP
		bubble.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		bubble.tooltip_text = "What do you know about this?"
		bubble.gui_input.connect(func(event: InputEvent) -> void:
			var click := event as InputEventMouseButton
			if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
				recall_requested.emit(index))
	return bubble


## Wraps a bubble's words to a width and sizes the bubble about them.
func _fit(bubble: Control, inner: float) -> void:
	var y := PAD_Y
	for child: Node in bubble.get_children():
		var words := child as Label
		if words == null or not words.visible:
			continue
		var font: Font = words.get_theme_font("font")
		var font_size := words.get_theme_font_size("font_size")
		words.position = Vector2(PAD_X, y)
		words.size = Vector2(inner, UiKit.wrapped_height(words.text, font, font_size, inner))
		y += words.size.y
	bubble.size = Vector2(inner + 2.0 * PAD_X, y + PAD_Y)


func _words(text: String, font: Font, font_size: int, ink: Color, wide: float) -> Label:
	var out := Label.new()
	out.text = text
	out.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	out.add_theme_font_override("font", font)
	out.add_theme_font_size_override("font_size", font_size)
	out.add_theme_color_override("font_color", ink)
	out.add_theme_constant_override("line_spacing", UiKit.LINE_SPACING)
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	out.size = Vector2(wide, UiKit.wrapped_height(text, font, font_size, wide))
	return out


## Where a speaker's column of bubbles goes, newest lowest: {entry: Rect2}.
func _column(speaker: String) -> Dictionary:
	var out := {}
	var mine_here := _shown.filter(func(other: Dictionary) -> bool: return other["speaker"] == speaker)
	if mine_here.is_empty():
		return out
	var anchor: Vector2 = mine_here[0]["anchor"]
	var y := anchor.y - (0.0 if bool(mine_here[0]["narration"]) else TAIL)
	for i: int in range(mine_here.size() - 1, -1, -1):
		var entry: Dictionary = mine_here[i]
		var bubble: Control = entry["bubble"]
		var area := bubble.size
		y -= area.y
		var x := anchor.x - area.x / 2.0
		if bool(entry["mine"]):
			x = anchor.x - area.x
		x = clampf(x, EDGE, PICTURE.x - EDGE - area.x)
		out[entry] = Rect2(Vector2(x, y).round(), area)
		y -= GAP + (0.0 if bool(entry["narration"]) else TAIL)
	# Lifted, the whole column together, above anything it must not lie on.
	if not bool(mine_here[0]["mine"]) and keep_clear.is_valid():
		var areas: Array = keep_clear.call()
		for round: int in range(areas.size()):
			var lift := 0.0
			for rect: Rect2 in out.values():
				for area: Rect2 in areas:
					var kept := Rect2(area.position - (global_position if is_inside_tree() else Vector2.ZERO), area.size)
					if kept.grow(GAP).intersects(rect):
						lift = maxf(lift, rect.end.y - (kept.position.y - GAP - TAIL))
			if lift <= 0.0:
				break
			for key: Dictionary in out:
				var rect: Rect2 = out[key]
				out[key] = Rect2(rect.position - Vector2(0, roundf(lift)), rect.size)
	# Kept inside the picture, top and bottom, the whole column together.
	var top := INF
	var bottom := -INF
	for rect: Rect2 in out.values():
		top = minf(top, rect.position.y)
		bottom = maxf(bottom, rect.end.y)
	var shift := 0.0
	if top < EDGE:
		shift = EDGE - top
	elif bottom > PICTURE.y - EDGE:
		shift = PICTURE.y - EDGE - bottom
	if shift != 0.0:
		for key: Dictionary in out:
			var rect: Rect2 = out[key]
			out[key] = Rect2(rect.position + Vector2(0, roundf(shift)), rect.size)
	return out


## A new bubble that would overlap another speaker's is narrowed; if it
## still overlaps, the other speaker's bubbles in its way go first.
func _make_room(entry: Dictionary, widest: float) -> void:
	if bool(entry["narration"]):
		return
	var bubble: Control = entry["bubble"]
	for attempt: int in range(2):
		var mine_rect: Rect2 = _column(str(entry["speaker"])).get(entry, Rect2())
		var blocking: Array[Dictionary] = []
		for other: Dictionary in _shown:
			if other["speaker"] == entry["speaker"]:
				continue
			var rect: Rect2 = _column(str(other["speaker"])).get(other, Rect2())
			if rect.grow(GAP / 2.0).intersects(mine_rect.grow(GAP / 2.0)):
				blocking.append(other)
		if blocking.is_empty():
			return
		if attempt == 0 and bubble.size.x > NARROW + 2.0 * PAD_X:
			_fit(bubble, maxf(NARROW, (minf(widest, bubble.size.x) - 2.0 * PAD_X) * 0.6))
			continue
		for other: Dictionary in blocking:
			_shown.erase(other)
			_fade(other)
		return


## Puts each bubble in its speaker's column, with its tail, and hides the
## name tags a bubble covers.
func _lay_out() -> void:
	var speakers := {}
	for entry: Dictionary in _shown:
		speakers[str(entry["speaker"])] = true
	for speaker: String in speakers:
		var column := _column(speaker)
		for entry: Dictionary in column:
			var bubble: Control = entry["bubble"]
			var rect: Rect2 = column[entry]
			bubble.position = rect.position
			var tail := bubble.get_node_or_null("Tail") as _Tail
			if tail != null:
				tail.point_at((entry["anchor"] as Vector2).x - rect.position.x, rect.size.x, rect.size.y)
	_show_tags()


func _show_tags() -> void:
	if not is_inside_tree():
		return
	var covered: Array[Rect2] = []
	if is_visible_in_tree():
		for entry: Dictionary in _shown:
			covered.append((entry["bubble"] as Control).get_global_rect())
	for node: Node in get_tree().get_nodes_in_group(TAG_GROUP):
		var tag := node as Control
		if tag == null:
			continue
		var rect := tag.get_global_rect()
		tag.modulate.a = 0.0 if covered.any(func(area: Rect2) -> bool: return area.intersects(rect)) else 1.0


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		_show_tags()


func _fade(entry: Dictionary) -> void:
	var bubble: Control = entry["bubble"]
	if fade_seconds <= 0.0 or not is_inside_tree():
		_drop(entry)
		return
	bubble.name = "Leaving_%d" % bubble.get_instance_id()
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# It leaves at the top: up and out, staying opaque until it is gone.
	var leave := bubble.create_tween()
	leave.tween_property(bubble, "position:y", bubble.position.y - 36.0, fade_seconds)
	leave.tween_callback(func() -> void: _drop(entry))


func _drop(entry: Dictionary) -> void:
	var node: Control = entry["bubble"]
	if node != null and is_instance_valid(node):
		node.queue_free()


## A bubble's tail: a small triangle under it, in the bubble's own colours.
class _Tail extends Control:
	var mine: bool = false
	var _points: PackedVector2Array = []

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	## `toward` is where the speaker stands, across the bubble's own width.
	func point_at(toward: float, wide: float, tall: float) -> void:
		var root := clampf((wide - 48.0) if mine else toward - 12.0, 12.0, maxf(12.0, wide - 36.0))
		var tip := Vector2(wide + 9.0 if mine else clampf(toward, root - 18.0, root + 42.0), tall + 15.0)
		_points = PackedVector2Array([Vector2(root, tall - 3.0), Vector2(root + 24.0, tall - 3.0), tip])
		queue_redraw()

	func _draw() -> void:
		if _points.size() < 3:
			return
		draw_colored_polygon(_points, UiKit.CLERK_PAPER if mine else UiKit.SPEECH_PAPER)
		draw_line(_points[0], _points[2], UiKit.SPEECH_EDGE, 3.0)
		draw_line(_points[1], _points[2], UiKit.SPEECH_EDGE, 3.0)
