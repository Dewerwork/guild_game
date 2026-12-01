extends Button
## The quest board as the hall shows it, on the partition (L4; BRD-9): the
## slips pinned on it drawn small, in the same places and order as on the
## board itself, from the layout record. Lapsed slips are grey. Clicking it
## goes up to the board.

const UiKit := preload("res://ui/ui_kit.gd")
const Layout := preload("res://ui/layout.gd")

## The plaque's height, and where the cork starts below it, in the slot.
const PLAQUE_HEIGHT := 30.0
const CORK_TOP := 39.0

var _title: Label
var _slips: Control


func _init() -> void:
	name = "QuestBoard"
	flat = true
	focus_mode = Control.FOCUS_NONE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	tooltip_text = "The quest board. Click to go up to it."
	_title = UiKit.heading("Quest board", UiKit.TEXT)
	_title.add_theme_font_size_override("font_size", 19)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.custom_minimum_size = Vector2(0, PLAQUE_HEIGHT)
	_title.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_title)
	_slips = Control.new()
	_slips.name = "SmallSlips"
	_slips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_slips)


## Draws the board small: every slip pinned or lapsed, from the layout.
func show_board(layout: Layout, posted: int) -> void:
	_title.text = "Quest board  ·  %d posted" % posted if posted > 0 else "Quest board"
	UiKit.clear(_slips)
	var room := Vector2(size.x - 12.0, size.y - CORK_TOP - 6.0)
	var scale_by := minf(room.x / Layout.CORK_SIZE.x, room.y / Layout.CORK_SIZE.y)
	var origin := Vector2((size.x - Layout.CORK_SIZE.x * scale_by) / 2.0, CORK_TOP)
	var shown: Array[String] = layout.slips_in("live") + layout.slips_in("lapsed")
	shown.sort_custom(func(a: String, b: String) -> bool:
		return int(layout.slip(a)["order"]) < int(layout.slip(b)["order"]))
	for id: String in shown:
		var entry := layout.slip(id)
		var mini := ColorRect.new()
		mini.name = "Small_%s" % id.replace(":", "_")
		mini.color = Color(0.72, 0.70, 0.66) if str(entry["state"]) == "lapsed" else UiKit.PAPER
		mini.position = origin + Vector2(float(entry["x"]), float(entry["y"])) * scale_by
		mini.size = Layout.SLIP_SIZE * scale_by
		mini.pivot_offset = mini.size / 2.0
		mini.rotation_degrees = float(entry["tilt"])
		mini.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var pin := ColorRect.new()
		pin.color = UiKit.STAMP_RED
		pin.size = Vector2(4, 4)
		pin.position = Vector2(mini.size.x / 2.0 - 2.0, -1.0)
		pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mini.add_child(pin)
		_slips.add_child(mini)


## The small slip for an id, or null.
func small_slip(id: String) -> Control:
	return _slips.get_node_or_null("Small_%s" % id.replace(":", "_")) as Control
