extends Button
## The quest board as the hall shows it (UXD-2; BRD-9): hanging on the left
## wall, going away, too small to read. Each slip pinned on it is a fleck of
## its paper's colour, in the same place and order as on the board itself,
## from the layout record; lapsed slips are grey. No words. Clicking it goes
## up to the board.

const UiKit := preload("res://ui/ui_kit.gd")
const Layout := preload("res://ui/layout.gd")
const HallArt := preload("res://ui/art/hall_art.gd")
const Pixel := preload("res://ui/art/pixel.gd")

const S := Pixel.SCALE
## A fleck: two art pixels across and three down.
const FLECK := Vector2(2, 3) * S

var _slips: Control


func _init() -> void:
	name = "QuestBoard"
	flat = true
	focus_mode = Control.FOCUS_NONE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	tooltip_text = "The quest board"
	_slips = Control.new()
	_slips.name = "SmallSlips"
	_slips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_slips)


## Draws the board small: a fleck for every slip pinned or lapsed, from the
## layout. `_posted` is not shown: the board up close says how many.
func show_board(layout: Layout, _posted: int) -> void:
	UiKit.clear(_slips)
	var corner := Vector2(HallArt.BOARD[0]) * S
	var shown: Array[String] = layout.slips_in("live") + layout.slips_in("lapsed")
	shown.sort_custom(func(a: String, b: String) -> bool:
		return int(layout.slip(a)["order"]) < int(layout.slip(b)["order"]))
	for id: String in shown:
		var entry := layout.slip(id)
		var fleck := ColorRect.new()
		fleck.name = "Small_%s" % id.replace(":", "_")
		fleck.color = Color(0.72, 0.70, 0.66) if str(entry["state"]) == "lapsed" else UiKit.PAPER
		var u := clampf((float(entry["x"]) + Layout.SLIP_SIZE.x / 2.0) / Layout.CORK_SIZE.x, 0.0, 1.0)
		var v := clampf((float(entry["y"]) + Layout.SLIP_SIZE.y / 2.0) / Layout.CORK_SIZE.y, 0.0, 1.0)
		var at := (HallArt.on_cork(u, v).floor()) * S - corner
		fleck.position = at - Vector2(FLECK.x / 2.0, FLECK.y / 2.0).floor()
		fleck.size = FLECK
		fleck.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_slips.add_child(fleck)


## The small slip for an id, or null.
func small_slip(id: String) -> Control:
	return _slips.get_node_or_null("Small_%s" % id.replace(":", "_")) as Control
