extends Control
## Speech bubbles (CTR-8): what someone says at the counter, at a table, or
## later in a room, written in a bubble beside them with a tail that points
## at them. A bubble sits to the right of whoever speaks, or to their left
## near the right edge, wraps at MAX_WIDTH, and is always inside the picture.
##
## The last three said stay, the newest in front and the older ones pushed up
## out of its way; anything older fades. The clerk's own lines rise from the
## desk edge, on tan paper. A line the clerk can think back on is clickable:
## it asks to recall what the clerk knows about it, as a transcript line does.
##
## A layer over the whole picture: only a bubble that can be clicked takes
## the mouse, so the hall behind can still be clicked.

signal recall_requested(line_index: int)

const UiKit := preload("res://ui/ui_kit.gd")
const UiArt := preload("res://ui/art/ui_art.gd")

const MAX_WIDTH := 570.0
## Bubbles over a table are smaller, as the people there are.
const TABLE_WIDTH := 360.0
const KEEP := 3
## Nothing is closer than this to the picture's edge.
const EDGE := 24.0
const GAP := 6.0
const PICTURE := Vector2(1920, 1080)
## The clerk's own words, on tan paper.
const CLERK_PAPER := Color(0.808, 0.741, 0.608)
const SPEECH_PAPER := Color("efe4c9")

## How long a bubble takes to fade. Tests may set 0.
var fade_seconds: float = 0.25

## The bubbles on show, oldest first: {"bubble": PanelContainer, "tail":
## TextureRect or null, "anchor": Vector2, "mine": bool, "small": bool}.
var _shown: Array[Dictionary] = []


func _init() -> void:
	name = "Bubbles"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Shows one line said. `anchor` is the top of the speaker's head, or for the
## clerk a point on the desk edge. `small` is for people at table scale.
## Returns the bubble.
func say(line: Dictionary, anchor: Vector2, mine: bool = false, small: bool = false) -> Control:
	var narration := str(line.get("speaker", "")) == "narrator"
	var bubble := _bubble(line, mine, narration, small)
	add_child(bubble)
	var tail: TextureRect = null
	if not narration:
		tail = UiKit.picture(UiArt.bubble_tail())
		tail.name = "Tail_%d" % int(line.get("index", -1))
		tail.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if mine:
			tail.modulate = Color(0.85, 0.78, 0.66)
		add_child(tail)
	_shown.append({"bubble": bubble, "tail": tail, "anchor": anchor, "mine": mine, "small": small,
		"narration": narration})
	while _shown.size() > KEEP:
		_fade(_shown.pop_front())
	_lay_out()
	return bubble


## Takes every bubble away at once.
func clear() -> void:
	for entry: Dictionary in _shown:
		_drop(entry)
	_shown.clear()


## The bubbles on show, oldest first.
func shown() -> Array[Control]:
	var out: Array[Control] = []
	for entry: Dictionary in _shown:
		out.append(entry["bubble"])
	return out


## The tail of a bubble on show, or null.
func tail_of(bubble: Control) -> Control:
	for entry: Dictionary in _shown:
		if entry["bubble"] == bubble:
			return entry["tail"]
	return null


## The words of every bubble on show, oldest first.
func texts() -> Array[String]:
	var out: Array[String] = []
	for bubble: Control in shown():
		var said := bubble.find_child("BubbleText", true, false) as Label
		out.append(said.text if said != null else "")
	return out


func _bubble(line: Dictionary, mine: bool, narration: bool, small: bool) -> PanelContainer:
	var index := int(line.get("index", -1))
	var bubble := PanelContainer.new()
	bubble.name = "Bubble_%d" % index
	var paper := CLERK_PAPER if mine else SPEECH_PAPER
	var box := UiKit.style(Color(paper, 0.94) if not narration else Color(0.11, 0.075, 0.05, 0.78),
		Color("1e140e"), 6 if small else 8)
	box.set_border_width_all(0 if narration else 2)
	box.set_corner_radius_all(8)
	bubble.add_theme_stylebox_override("panel", box)
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var column := UiKit.vbox(1)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble.add_child(column)
	var font_size := 13 if small else 15
	var text := str(line.get("text", ""))
	var said := UiKit.wrapped(text, UiKit.TEXT_FAINT if narration else UiKit.INK, font_size)
	said.name = "BubbleText"
	said.visible = not text.is_empty()
	said.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if str(line.get("mark", "")) == "italics":
		said.add_theme_font_override("font", UiKit.italic_font())
	column.add_child(said)
	var aside_text := str(line.get("aside", ""))
	if not aside_text.is_empty():
		var aside := UiKit.wrapped(aside_text, UiKit.TEXT_FAINT if narration else UiKit.INK_FAINT, font_size - 2)
		aside.name = "BubbleAside"
		aside.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(aside)
	# As wide as the words need, up to the most a bubble may be.
	var widest := TABLE_WIDTH if small else MAX_WIDTH
	var margin := box.content_margin_left + box.content_margin_right
	var font := UiKit.BODY_FONT
	var natural := maxf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x,
		font.get_string_size(aside_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 2).x) + margin + 4.0
	var width := clampf(natural, 60.0, widest)
	bubble.custom_minimum_size.x = width
	# The words wrap at the bubble's width from the start, so the bubble
	# knows its height before it is laid out.
	for label: Label in [said, column.get_node_or_null("BubbleAside") as Label]:
		if label != null:
			label.custom_minimum_size.x = width - margin
			label.size.x = width - margin
	if bool(line.get("can_recall", false)) and not mine:
		bubble.mouse_filter = Control.MOUSE_FILTER_STOP
		bubble.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		bubble.tooltip_text = "Click to remember what you know about this."
		bubble.gui_input.connect(func(event: InputEvent) -> void:
			var click := event as InputEventMouseButton
			if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
				recall_requested.emit(index))
	return bubble


## Puts each bubble beside its speaker, newest first; an older bubble that
## would overlap a newer one goes up above it. All stay inside the picture.
func _lay_out() -> void:
	var placed: Array[Rect2] = []
	for i: int in range(_shown.size() - 1, -1, -1):
		var entry: Dictionary = _shown[i]
		var bubble: PanelContainer = entry["bubble"]
		bubble.reset_size()
		var bubble_size := bubble.get_combined_minimum_size()
		var anchor: Vector2 = entry["anchor"]
		var at := _natural_place(anchor, bubble_size, entry["mine"], entry["narration"])
		var rect := Rect2(at, bubble_size)
		for other: Rect2 in placed:
			if rect.grow(GAP / 2.0).intersects(other.grow(GAP / 2.0)):
				rect.position.y = other.position.y - GAP - bubble_size.y
		rect.position.x = clampf(rect.position.x, EDGE, PICTURE.x - EDGE - bubble_size.x)
		rect.position.y = clampf(rect.position.y, EDGE, PICTURE.y - EDGE - bubble_size.y)
		placed.append(rect)
		bubble.position = rect.position.round()
		bubble.size = bubble_size
		var newest := i == _shown.size() - 1
		bubble.modulate.a = 1.0 if newest else 0.82
		var tail: TextureRect = entry["tail"]
		if tail != null:
			# The tail hangs from the bubble's bottom edge, as near the speaker as
			# the bubble allows, and only on the newest bubble from each speaker.
			var tail_size := tail.get_combined_minimum_size()
			var tail_x := clampf(anchor.x - tail_size.x / 2.0, rect.position.x + 10.0,
				rect.end.x - 10.0 - tail_size.x)
			tail.position = Vector2(roundf(tail_x), roundf(rect.end.y - 3.0))
			tail.visible = newest or _speaks_last(i)
			tail.modulate.a = bubble.modulate.a


## Whether the bubble at `index` is the latest from its speaker's place.
func _speaks_last(index: int) -> bool:
	var anchor: Vector2 = _shown[index]["anchor"]
	for j: int in range(index + 1, _shown.size()):
		if (_shown[j]["anchor"] as Vector2).distance_to(anchor) < 4.0:
			return false
	return true


## Beside the speaker's head: to their right, or to their left near the
## right edge, with its bottom a little below the top of their head so the
## tail points at them. The clerk's lines sit just above the desk edge.
## Narration sits centred over the anchor.
func _natural_place(anchor: Vector2, bubble_size: Vector2, mine: bool, narration: bool) -> Vector2:
	if narration:
		return Vector2(anchor.x - bubble_size.x / 2.0, anchor.y - bubble_size.y - 14.0)
	if mine:
		return Vector2(anchor.x - bubble_size.x / 2.0, anchor.y - bubble_size.y - 16.0)
	var x := anchor.x + 14.0
	if x + bubble_size.x > PICTURE.x - EDGE:
		x = anchor.x - 14.0 - bubble_size.x
	return Vector2(x, anchor.y - bubble_size.y + 6.0)


func _fade(entry: Dictionary) -> void:
	var bubble: Control = entry["bubble"]
	var tail: Control = entry["tail"]
	if fade_seconds <= 0.0 or not is_inside_tree():
		_drop(entry)
		return
	bubble.name = "Fading_%d" % bubble.get_instance_id()
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fade := bubble.create_tween().set_parallel(true)
	fade.tween_property(bubble, "modulate:a", 0.0, fade_seconds)
	if tail != null:
		fade.tween_property(tail, "modulate:a", 0.0, fade_seconds)
	fade.chain().tween_callback(func() -> void: _drop(entry))


func _drop(entry: Dictionary) -> void:
	for key: String in ["bubble", "tail"]:
		var node: Control = entry[key]
		if node != null and is_instance_valid(node):
			node.queue_free()
