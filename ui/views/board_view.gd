extends "res://ui/views/view.gd"
## The quest board close up (L4; BRD-1 to BRD-13), reached by clicking the
## board in the hall: a cork board with a corner for notices, a tin of pins,
## and a basket for lapsed slips.
##
## With a slip in hand, a click on the cork pins it there (BRD-4); it gets a
## tilt of up to four degrees either way, from its id. Slips overlap. Drag one
## to move it, and it goes on top; a right click sends it to the back; they
## stay wholly on the cork (BRD-6). Hovering lifts a slip to the front and
## shows the whole slip (BRD-7). Clicking a slip's pin steps through the
## tin's five colours (BRD-8). Clicking a slip offers Take down and Dispatch
## (BRD-10); a lapsed slip is grey and goes in the basket (BRD-11). Notices
## are pinned in their corner and move like slips (BRD-13).
##
## Where everything is lies in the layout record, never in the simulation.

signal pin_requested(at: Vector2)
signal slip_clicked(id: String, around: Rect2)
signal changed

const UiKit := preload("res://ui/ui_kit.gd")
const UiArt := preload("res://ui/art/ui_art.gd")
const Pixel := preload("res://ui/art/pixel.gd")
const P := preload("res://ui/art/palette.gd")
const Layout := preload("res://ui/layout.gd")
const QuestSlip := preload("res://ui/desk/quest_slip.gd")

## The cork, on screen.
const CORK := Rect2(Vector2(60, 78), Layout.CORK_SIZE)
## The corner of the cork kept for notices, in the cork's own pixels.
const NOTICES := Rect2(1290, 12, 348, 450)
## A drag shorter than this is a click.
const DRAG_START := 5.0

## Where the slips and notices go. Main sets it.
var layout: Layout = Layout.new()
## Each slip's row, as the view gave it, kept for slips no longer posted
## (a lapsed slip still shows what it said). Main keeps it.
var slip_rows: Dictionary = {}

var _cork: Control
var _pinned: Control
var _title: Label
var _basket: Label
var _today: int = 1
var _notices: Dictionary = {}
var _drag_id: String = ""
var _drag_from: Vector2 = Vector2.ZERO
var _drag_corner: Vector2 = Vector2.ZERO
var _dragging: bool = false


func _init() -> void:
	super()
	name = "Board"
	back_to = "desk"
	back_move = "pull_out"
	var wall := ColorRect.new()
	wall.color = P.WOOD_1
	wall.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wall.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(wall)
	_title = UiKit.heading("Quest board", UiKit.TEXT)
	_title.add_theme_font_size_override("font_size", UiKit.fs(22))
	_title.position = Vector2(CORK.position.x, 15)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_title)
	var hint := UiKit.label("Pin a slip from your hand with a click. Drag to move, right click to send to the back. Esc: back to the desk.",
		UiKit.TEXT_FAINT, 12)
	hint.position = Vector2(CORK.position.x, CORK.end.y + 21)
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hint)

	_cork = Control.new()
	_cork.name = "Cork"
	_cork.position = CORK.position
	_cork.size = CORK.size
	_cork.clip_contents = true
	_cork.mouse_filter = Control.MOUSE_FILTER_STOP
	_cork.gui_input.connect(_on_cork_input)
	add_child(_cork)
	var cork_art := TextureRect.new()
	cork_art.texture = _cork_texture()
	cork_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cork_art.stretch_mode = TextureRect.STRETCH_TILE
	cork_art.size = CORK.size
	cork_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cork.add_child(cork_art)
	var corner := ColorRect.new()
	corner.name = "NoticesCorner"
	corner.color = Color(1, 1, 1, 0.06)
	corner.position = NOTICES.position
	corner.size = NOTICES.size
	corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cork.add_child(corner)
	var corner_label := UiKit.label("Notices", UiKit.TEXT_FAINT, 12)
	corner_label.position = NOTICES.position + Vector2(12, NOTICES.size.y - 30)
	corner_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cork.add_child(corner_label)
	_pinned = Control.new()
	_pinned.name = "Pinned"
	_pinned.size = CORK.size
	_pinned.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cork.add_child(_pinned)

	# The tin of pins, and the basket, beside the board.
	var tin := Control.new()
	tin.name = "PinTin"
	tin.position = Vector2(CORK.end.x + 24, CORK.position.y + 12)
	tin.size = Vector2(135, 105)
	tin.tooltip_text = "The tin of pins: red, blue, green, brass and white. Click a slip's pin to change its colour."
	tin.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(tin)
	var tin_box := ColorRect.new()
	tin_box.color = P.IRON_1
	tin_box.size = Vector2(126, 60)
	tin_box.position = Vector2(0, 36)
	tin_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tin.add_child(tin_box)
	for i: int in range(Layout.PIN_COLOURS):
		var pin := UiKit.picture(UiArt.pin_coloured(i))
		pin.position = Vector2(9 + i * 22.5, 45)
		pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tin.add_child(pin)
	var tin_label := UiKit.label("Pins", UiKit.TEXT_FAINT, 12)
	tin_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tin.add_child(tin_label)
	_basket = UiKit.label("Basket\n0", UiKit.TEXT_FAINT, 12)
	_basket.name = "Basket"
	_basket.position = Vector2(CORK.end.x + 24, CORK.end.y - 180)
	_basket.tooltip_text = "Lapsed slips go in the basket."
	_basket.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_basket)


## Shows the board: the slips posted (from the view, placed by the layout),
## any lapsed slips, and the notices.
func show_view(view: Dictionary) -> void:
	_today = int(view.get("day", 1))
	for row: Dictionary in view.get("board", []):
		slip_rows[str(row["id"])] = row
	var posted: Array = view.get("board", [])
	var taken := layout.slips_in("taken").size()
	_title.text = "Quest board  ·  %d posted" % posted.size() if not posted.is_empty() else "Quest board"
	if taken > 0:
		_title.text += "  ·  %d taken to the counter" % taken
	redraw()


## Draws every slip and notice on the cork, bottom of the pile first.
func redraw() -> void:
	UiKit.clear(_pinned)
	var shown: Array[String] = []
	for state: String in ["live", "lapsed"]:
		shown.append_array(layout.slips_in(state))
	shown.sort_custom(func(a: String, b: String) -> bool:
		return int(layout.slip(a)["order"]) < int(layout.slip(b)["order"]))
	var binned := 0
	for id: String in layout.slips:
		if str(layout.slips[id]["state"]) == "binned":
			binned += 1
	_basket.text = "Basket\n%d" % binned
	for id: String in shown:
		var paper: Control = null
		if id.begins_with("notice:"):
			if not _notices.has(id):
				continue
			paper = _notice_paper(id)
		elif slip_rows.has(id):
			paper = QuestSlip.make(slip_rows[id], _today, str(layout.slip(id)["state"]) == "lapsed")
		if paper == null:
			continue
		_pinned.add_child(_pinned_slip(id, paper))


## A slip on the cork, by its id, or null.
func slip_on_cork(id: String) -> Control:
	return _pinned.get_node_or_null("Pinned_%s" % id.replace(":", "_")) as Control


## The ids on the cork, bottom of the pile first.
func pile() -> Array[String]:
	var out: Array[String] = []
	for child: Node in _pinned.get_children():
		if not child.is_queued_for_deletion():
			out.append(str(child.get_meta("slip_id")))
	return out


## Pins a notice in the corner: the examiner's visit, her seat list, and
## later charter names. It moves like a slip.
func add_notice(id: String, title: String, text: String) -> void:
	var key := "notice:" + id
	_notices[key] = {"title": title, "text": text}
	var fresh := not layout.slips.has(key)
	var entry := layout.slip(key)
	if fresh:
		entry["x"] = NOTICES.position.x + 12.0 + float(_notices.size() - 1) * 21.0
		entry["y"] = NOTICES.position.y + 12.0 + float(_notices.size() - 1) * 27.0
	entry["state"] = "live"
	redraw()


## The words of every pinned notice, by its key, for a save.
func notices() -> Dictionary:
	return _notices.duplicate(true)


## Pins the notices a save held; where each sits is in the layout.
func use_notices(saved: Dictionary) -> void:
	_notices = saved.duplicate(true)
	redraw()


func has_notice(id: String) -> bool:
	return _notices.has("notice:" + id)


## A drag on a slip, as the mouse would do it: from one point on the cork
## to another, in the cork's own pixels. For the tests and the drag itself.
func drag_slip(id: String, by: Vector2) -> void:
	var entry := layout.slip(id)
	layout.move_slip(id, Vector2(float(entry["x"]), float(entry["y"])) + by)
	redraw()
	changed.emit()


func _pinned_slip(id: String, paper: Control) -> Control:
	var entry := layout.slip(id)
	var holder := Control.new()
	holder.name = "Pinned_%s" % id.replace(":", "_")
	holder.set_meta("slip_id", id)
	holder.position = Vector2(float(entry["x"]), float(entry["y"]))
	holder.size = Layout.SLIP_SIZE
	holder.pivot_offset = Layout.SLIP_SIZE / 2.0
	holder.rotation_degrees = float(entry["tilt"])
	holder.mouse_filter = Control.MOUSE_FILTER_STOP
	holder.tooltip_text = paper.tooltip_text
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.size = Layout.SLIP_SIZE
	holder.add_child(paper)
	var pin := TextureButton.new()
	pin.name = "Pin_%s" % id.replace(":", "_")
	pin.texture_normal = UiArt.pin_coloured(int(entry["pin"]))
	pin.position = Vector2(Layout.SLIP_SIZE.x / 2.0 - 7.0, -8.0)
	pin.tooltip_text = "Click to change the pin's colour."
	pin.pressed.connect(func() -> void:
		layout.next_pin(id)
		pin.texture_normal = UiArt.pin_coloured(int(layout.slip(id)["pin"]))
		changed.emit())
	holder.add_child(pin)
	# Hovering lifts it to the front of the pile while the pointer is on it.
	holder.mouse_entered.connect(func() -> void: holder.z_index = 50)
	holder.mouse_exited.connect(func() -> void: holder.z_index = 0)
	holder.gui_input.connect(func(event: InputEvent) -> void: _on_slip_input(id, holder, event))
	return holder


func _notice_paper(key: String) -> Control:
	var notice: Dictionary = _notices[key]
	var paper := PanelContainer.new()
	paper.name = "Notice_%s" % key.trim_prefix("notice:")
	var box := UiKit.paper_style(6, Color(0.96, 0.94, 0.88))
	box.shadow_color = Color(0, 0, 0, 0.35)
	box.shadow_size = 3
	paper.add_theme_stylebox_override("panel", box)
	paper.custom_minimum_size = Layout.SLIP_SIZE
	paper.tooltip_text = "%s\n%s" % [notice["title"], notice["text"]]
	var column := UiKit.vbox(2)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.add_child(column)
	var title := UiKit.wrapped(str(notice["title"]), UiKit.INK, 13)
	title.add_theme_font_override("font", UiKit.bold_font())
	column.add_child(title)
	column.add_child(UiKit.wrapped(str(notice["text"]), UiKit.INK_FAINT, 11))
	return paper


func _on_cork_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		pin_requested.emit(click.position)


func _on_slip_input(id: String, holder: Control, event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.button_index == MOUSE_BUTTON_RIGHT and click.pressed:
		layout.send_to_back(id)
		redraw()
		changed.emit()
		holder.accept_event()
		return
	if click != null and click.button_index == MOUSE_BUTTON_LEFT:
		if click.pressed:
			_drag_id = id
			_drag_from = _cork.get_local_mouse_position()
			_drag_corner = holder.position
			_dragging = false
		elif _drag_id == id:
			if _dragging:
				layout.move_slip(id, holder.position)
				redraw()
				changed.emit()
			else:
				slip_clicked.emit(id, holder.get_global_rect())
			_drag_id = ""
			_dragging = false
		holder.accept_event()
		return
	var motion := event as InputEventMouseMotion
	if motion != null and _drag_id == id and (motion.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		var by := _cork.get_local_mouse_position() - _drag_from
		if by.length() >= DRAG_START:
			_dragging = true
		if _dragging:
			holder.position = Vector2(clampf(_drag_corner.x + by.x, 0.0, Layout.CORK_SIZE.x - Layout.SLIP_SIZE.x),
				clampf(_drag_corner.y + by.y, 0.0, Layout.CORK_SIZE.y - Layout.SLIP_SIZE.y))
			holder.z_index = 60


## The cork, speckled.
static func _cork_texture() -> Texture2D:
	var img := Pixel.blank(64, 64)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	Pixel.speckle(img, 0, 0, 64, 64, [P.CORK_1, P.CORK_2, P.CORK_0, P.CORK_3], rng, [0.55, 0.25, 0.1, 0.1])
	return Pixel.texture(Pixel.scaled(img))
