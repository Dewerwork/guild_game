extends Control
## What is said in the talk view (UXD-10): a column of speech bubbles over
## the left half, above the person's head. The newest sits at the bottom;
## each new one pushes the others up, and one that passes the top is gone
## from the screen (it is on the transcript).
##
## Their lines lean left, with the tail at the bottom left pointing down at
## whoever said it; the clerk's lean right, with the tail pointing toward the
## desk. One opaque style a side. Narration is a centred line in italics on
## a dark band across the column, with no bubble. Clicking one of their bubbles asks to recall
## what the clerk knows about it (REC-1), and so does clicking narration that
## can be recalled.

signal recall_requested(line_index: int)

const UiKit := preload("res://ui/ui_kit.gd")

const LEFT := 120.0
const RIGHT := 840.0
const TOP := 24.0
const MAX_WIDTH := 480.0
const TEXT_SIZE := 22
const SMALL_TEXT := 18
const TAIL := 15.0
const PAD_X := 15.0
const PAD_Y := 9.0
const GAP := 9.0

## How long a bubble takes to slide up. Tests may set 0.
var slide_seconds: float = 0.15
## Where the newest bubble's tail ends: just above the head.
var foot: float = 468.0

var _shown: Array[Control] = []


func _init() -> void:
	name = "BubbleColumn"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Says a line: {"speaker", "name", "text", "index"} and perhaps "aside",
## "mark" and "can_recall", as conversation_view() gives them. `mine` is the
## clerk's own. `tail_x` is where whoever said it stands; `named` prints
## their name above the words, when several people are there.
func say(line: Dictionary, mine: bool = false, tail_x: float = 480.0, named: bool = false) -> Control:
	var narration := str(line.get("speaker", "")) == "narrator"
	var bubble := _narration(line) if narration else _bubble(line, mine, named)
	bubble.set_meta("mine", mine)
	bubble.set_meta("narration", narration)
	bubble.set_meta("tail_x", tail_x)
	add_child(bubble)
	_shown.append(bubble)
	_lay_out(bubble)
	return bubble


func clear() -> void:
	for bubble: Control in _shown:
		if is_instance_valid(bubble):
			bubble.queue_free()
	_shown.clear()


## The bubbles showing, oldest first.
func shown() -> Array[Control]:
	var out: Array[Control] = []
	for bubble: Control in _shown:
		if is_instance_valid(bubble) and not bubble.is_queued_for_deletion():
			out.append(bubble)
	return out


## The words showing, oldest first.
func texts() -> Array[String]:
	var out: Array[String] = []
	for bubble: Control in shown():
		out.append(str(bubble.get_meta("text", "")))
	return out


func _narration(line: Dictionary) -> Control:
	# A dark band across the column, so it reads over a room's wall as well
	# as the hall's; still a line of print, not a bubble.
	var band := UiKit.narration_band()
	var inner := RIGHT - LEFT - band.content_margin_left - band.content_margin_right
	var said := _words(str(line["text"]), UiKit.italic_font(), SMALL_TEXT, Color("f1e7cf"), inner)
	said.name = "Narration"
	said.set_meta("text", str(line["text"]))
	said.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	said.add_theme_stylebox_override("normal", band)
	said.size = Vector2(RIGHT - LEFT, said.size.y + band.content_margin_top + band.content_margin_bottom)
	said.set_meta("wide", RIGHT - LEFT)
	said.set_meta("tall", said.size.y)
	# Narration of something seen (a glimpse in the hall) can be recalled too.
	if line.get("can_recall", false):
		var index := int(line.get("index", -1))
		said.name = "Bubble_%d" % index
		said.mouse_filter = Control.MOUSE_FILTER_STOP
		said.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		said.tooltip_text = "What do you know about this?"
		said.gui_input.connect(func(event: InputEvent) -> void:
			var click := event as InputEventMouseButton
			if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
				recall_requested.emit(index))
	return said


## A bubble is a panel with its words placed by hand: their sizes are worked
## out from the font, so the bubble's height is known at once.
func _bubble(line: Dictionary, mine: bool, named: bool) -> Control:
	var bubble := Panel.new()
	bubble.name = "Bubble"
	bubble.set_meta("text", str(line["text"]))
	var box := StyleBoxFlat.new()
	box.bg_color = UiKit.CLERK_PAPER if mine else UiKit.SPEECH_PAPER
	box.border_color = UiKit.SPEECH_EDGE
	box.set_border_width_all(3)
	box.set_corner_radius_all(9)
	box.anti_aliasing = false
	bubble.add_theme_stylebox_override("panel", box)
	var font: Font = UiKit.italic_font() if str(line.get("mark", "")) == "italics" else UiKit.BODY_FONT
	# What goes in it: [words, font, size, ink, node name].
	var parts: Array = []
	if named and not mine and not str(line.get("name", "")).is_empty():
		parts.append([str(line["name"]), UiKit.bold_font(), SMALL_TEXT, UiKit.INK_FAINT, "Who"])
	if not str(line["text"]).is_empty():
		parts.append([str(line["text"]), font, TEXT_SIZE, UiKit.INK, "Words"])
	# Asides and lie markers go under the line, inside the bubble (CTR-7).
	if not str(line.get("aside", "")).is_empty():
		parts.append([str(line["aside"]), UiKit.BODY_FONT, SMALL_TEXT, UiKit.INK_FAINT, "Aside"])
	# As wide as the words need, and no wider than the column allows.
	var widest := 24.0
	for part: Array in parts:
		widest = maxf(widest, (part[1] as Font).get_string_size(str(part[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(part[2])).x)
	var inner := minf(MAX_WIDTH - 2.0 * PAD_X, ceilf(widest) + 2.0)
	var y := PAD_Y
	for part: Array in parts:
		var words := _words(str(part[0]), part[1], int(part[2]), part[3], inner)
		words.name = str(part[4])
		words.position = Vector2(PAD_X, y)
		bubble.add_child(words)
		y += words.size.y
	bubble.set_meta("wide", inner + 2.0 * PAD_X)
	bubble.set_meta("tall", y + PAD_Y)
	bubble.size = Vector2(inner + 2.0 * PAD_X, y + PAD_Y)
	if line.get("can_recall", false) and not mine:
		var index := int(line.get("index", -1))
		bubble.name = "Bubble_%d" % index
		bubble.mouse_filter = Control.MOUSE_FILTER_STOP
		bubble.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		bubble.tooltip_text = "What do you know about this?"
		bubble.gui_input.connect(func(event: InputEvent) -> void:
			var click := event as InputEventMouseButton
			if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
				recall_requested.emit(index))
	else:
		bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tail := _Tail.new()
	tail.name = "Tail"
	tail.mine = mine
	bubble.add_child(tail)
	return bubble


## Words wrapped to a width, sized from the font at once.
func _words(text: String, font: Font, font_size: int, ink: Color, wide: float) -> Label:
	var out := Label.new()
	out.text = text
	out.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	out.add_theme_font_override("font", font)
	out.add_theme_font_size_override("font_size", font_size)
	out.add_theme_color_override("font_color", ink)
	out.add_theme_constant_override("line_spacing", UiKit.LINE_SPACING)
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# With the space between lines, so the last of many is clear of the foot.
	out.size = Vector2(wide, UiKit.wrapped_height(text, font, font_size, wide))
	return out


## Puts the new bubble at the foot and slides the rest up.
func _lay_out(newest: Control) -> void:
	var y := foot
	var live := shown()
	for i: int in range(live.size() - 1, -1, -1):
		var bubble := live[i]
		var narration := bool(bubble.get_meta("narration", false))
		var wide := float(bubble.get_meta("wide", 0.0))
		var tall := float(bubble.get_meta("tall", 0.0))
		y -= tall + (0.0 if narration else TAIL)
		var x := LEFT
		if not narration and bool(bubble.get_meta("mine", false)):
			x = RIGHT - wide
		var tail := bubble.get_node_or_null("Tail") as _Tail
		if tail != null:
			tail.point_at(float(bubble.get_meta("tail_x", 480.0)) - x, wide, tall)
		var target := Vector2(x, y).round()
		if y < TOP:
			# Past the top of the column: gone from the screen.
			_shown.erase(bubble)
			bubble.queue_free()
			continue
		if bubble == newest or slide_seconds <= 0.0 or not is_inside_tree():
			bubble.position = target
		else:
			bubble.create_tween().tween_property(bubble, "position", target, slide_seconds)
		y -= GAP


## A bubble's tail: a small triangle under it, in the bubble's own colours.
class _Tail extends Control:
	var mine: bool = false
	var _points: PackedVector2Array = []

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	## `toward` is where the speaker stands, across the bubble's own width.
	func point_at(toward: float, wide: float, tall: float) -> void:
		# Theirs leaves the bottom left and leans to whoever said it; the
		# clerk's leaves the bottom right and leans to the desk.
		var root := wide - 54.0 if mine else 30.0
		root = clampf(root, 18.0, maxf(18.0, wide - 42.0))
		var tip := Vector2(wide + 12.0 if mine else clampf(toward, root - 30.0, root + 60.0), tall + 15.0)
		_points = PackedVector2Array([Vector2(root, tall - 3.0), Vector2(root + 24.0, tall - 3.0), tip])
		queue_redraw()

	func _draw() -> void:
		if _points.size() < 3:
			return
		var paper := UiKit.CLERK_PAPER if mine else UiKit.SPEECH_PAPER
		draw_colored_polygon(_points, paper)
		draw_line(_points[0], _points[2], UiKit.SPEECH_EDGE, 3.0)
		draw_line(_points[1], _points[2], UiKit.SPEECH_EDGE, 3.0)
