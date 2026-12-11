extends "res://ui/views/view.gd"
## The desk top (UXD-3), a look down from the base view: the whole desk
## surface from above, with only what is in use on it. The morning tray, the
## slip tray with the slips posted and not pinned (L4), the spike with this
## week's filed slips, the crate, the things that have landed on the desk
## (CAR-1), the clerk's map once the desk keeps one (regional map M4), and
## whatever paper is laid down outside a conversation.
##
## The things lying here are pictures only: nothing on the desk carries
## printed words (UX-B2). A tray shows its stack; past what fits, things
## pile, never "+3 more" (UX-B4). What a thing is called is its hover; what
## it holds is read by picking it up or opening it.
##
## Up or Esc goes back to the base view; down goes under the desk.

signal tray_pressed
signal month_summary_pressed
## A slip in the slip tray was clicked.
signal slip_clicked(quest_id: String, around: Rect2)
## The slip tray itself was clicked: a slip in hand is laid down in it.
signal slip_tray_pressed
## A thing lying on the desk was clicked: pick it up (L6).
signal thing_clicked(uid: int)
## The crate was clicked: take everything up in it, or put it back.
signal crate_pressed
## The desk's surface was clicked: put down the thing in hand there.
signal desk_edge_pressed
## The clerk's map lying on the desk was clicked: it is opened out big.
signal map_pressed

const UiKit := preload("res://ui/ui_kit.gd")
const HallArt := preload("res://ui/art/hall_art.gd")
const Pixel := preload("res://ui/art/pixel.gd")
const Picture := preload("res://ui/picture.gd")
const DeskArt := preload("res://ui/art/desk_art.gd")
const DeskObject := preload("res://ui/desk/desk_object.gd")
const DeskView := preload("res://ui/views/desk_view.gd")
const Figures := preload("res://ui/art/figures.gd")
const MapView := preload("res://ui/map/map_view.gd")
const MapPaper := preload("res://ui/map/map_paper.gd")

const S := Pixel.SCALE
const TRAY_SIZE := Vector2i(92, 60)
const TRAY_AT := Vector2(72, 84)
const SLIP_TRAY_AT := Vector2(72, 330)
const SPIKE_AT := Vector2(402, 372)
const CRATE_AT := Vector2(1770, 930)
## Where things lie: the right of the desk, in rows.
const THINGS := Rect2(1404, 96, 444, 780)
const THING_SIZE := 66.0
## Where a paper lies on the desk top: the clear middle.
const PAPER_PLACE := Rect2(450, 48, 900, 936)
## A slip seen small in the tray.
const SMALL_SLIP := Vector2i(26, 34)
## The clerk's map, small, below the slip tray; the map drawn inside its
## margin.
const MAP_AT := Vector2(72, 570)
const MAP_ART := Vector2i(110, 110)
const MAP_MARGIN := 12.0

var tray: DeskObject
var month_summary: DeskObject
var slip_tray: DeskObject
var spike: DeskObject
var crate: DeskObject
## The clerk's map lying on the desk, and the map drawn on it.
var desk_map: DeskObject
var desk_map_view: MapView
## Gives the clerk's map to draw small, as region_map_view(): asked only
## while the desk top is in view or being turned to, for it is not cheap.
var map_for: Callable
## Papers waiting in the morning tray. Main keeps the count.
var tray_papers: int = 0

var _desk_things: Control
## The outgoing clerk at the desk's far edge, through the tutorial week.
var guide_at_edge: TextureRect = null
const GUIDE_AT := Vector2(1764, 0)
var _tray_slips: Control
var _spike_fan: Control
var _spiked: Array = []


## A slip's rating stamp, drawn as a mark rather than set as words.
class RatingMark:
	extends Control
	var letter: String = ""

	func _init(rating: String) -> void:
		letter = rating
		name = "Rating"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2(30, 30)

	func _draw() -> void:
		if letter.is_empty():
			return
		draw_arc(size / 2.0, 13.0, 0.0, TAU, 24, UiKit.STAMP_RED, 2.0)
		var font := UiKit.bold_font()
		var text_size := font.get_string_size(letter, HORIZONTAL_ALIGNMENT_CENTER, -1, 18)
		draw_string(font, Vector2((size.x - text_size.x) / 2.0, size.y / 2.0 + 7.0), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UiKit.STAMP_RED)


func _init() -> void:
	super()
	name = "DeskTop"
	back_to = "desk"
	back_move = "tilt_up"
	var boards := TextureRect.new()
	boards.name = "DeskBoards"
	boards.texture = Pixel.texture(HallArt.desk(Picture.GRID.x, Picture.GRID.y + Picture.EXTRA_ROWS))
	boards.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	boards.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	boards.stretch_mode = TextureRect.STRETCH_TILE
	boards.position = Vector2(0, -Picture.EXTRA_TOP)
	boards.size = Picture.BASE + Vector2(0, Picture.EXTRA_TOP)
	boards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(boards)
	# The whole surface takes a thing put down; what lies on it is above.
	var edge := Button.new()
	edge.name = "DeskEdge"
	edge.flat = true
	edge.focus_mode = Control.FOCUS_NONE
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		edge.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	edge.position = THINGS.position - Vector2(24, 24)
	edge.size = THINGS.size + Vector2(48, 48)
	edge.tooltip_text = "The desk"
	edge.mouse_default_cursor_shape = Control.CURSOR_ARROW
	edge.pressed.connect(func() -> void: desk_edge_pressed.emit())
	add_child(edge)
	tray = _object("MorningTray", TRAY_AT, TRAY_SIZE, DeskArt.tray(TRAY_SIZE.x, TRAY_SIZE.y, 0), "The morning tray")
	tray.pressed.connect(func() -> void: tray_pressed.emit())
	month_summary = DeskObject.new("MonthSummary", Vector2(180, 24), Vector2(28, 36) * S)
	month_summary.set_picture(DeskArt.summary_paper(28, 36))
	month_summary.tooltip_text = "The campaign's summary"
	month_summary.visible = false
	month_summary.pressed.connect(func() -> void: month_summary_pressed.emit())
	tray.add_child(month_summary)
	slip_tray = _object("SlipTray", SLIP_TRAY_AT, TRAY_SIZE, DeskArt.tray(TRAY_SIZE.x, TRAY_SIZE.y, 0), "The slip tray")
	slip_tray.pressed.connect(func() -> void: slip_tray_pressed.emit())
	_tray_slips = Control.new()
	_tray_slips.name = "TraySlips"
	_tray_slips.position = Vector2(18, 30)
	_tray_slips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slip_tray.add_child(_tray_slips)
	spike = _object("Spike", SPIKE_AT, Vector2i(14, 30), DeskArt.spike(0), "The spike")
	spike.pressed.connect(func() -> void: fan_spike(not _spike_fan.visible))
	_spike_fan = Control.new()
	_spike_fan.name = "SpikeFan"
	_spike_fan.position = SPIKE_AT + Vector2(60, -12)
	_spike_fan.visible = false
	_spike_fan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_spike_fan)
	desk_map = _object("DeskMap", MAP_AT, MAP_ART, DeskArt.desk_map(MAP_ART.x, MAP_ART.y), "The clerk's map")
	desk_map.visible = false
	desk_map.pressed.connect(func() -> void: map_pressed.emit())
	desk_map_view = MapView.new()
	desk_map_view.whole = true
	for layer: String in MapPaper.OFF_AT_FIRST:
		desk_map_view.layers[layer] = false
	desk_map_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	desk_map_view.custom_minimum_size = Vector2.ZERO
	desk_map_view.position = Vector2(MAP_MARGIN, MAP_MARGIN)
	desk_map_view.size = Vector2(MAP_ART - Vector2i.ONE) * S - Vector2(MAP_MARGIN, MAP_MARGIN) * 2.0
	desk_map.add_child(desk_map_view)
	_desk_things = Control.new()
	_desk_things.name = "DeskThings"
	_desk_things.position = THINGS.position
	_desk_things.size = THINGS.size
	_desk_things.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_desk_things)
	crate = _object("Crate", CRATE_AT, Vector2i(18, 16), DeskArt.crate(false), "The crate")
	crate.pressed.connect(func() -> void: crate_pressed.emit())


func _object(node_name: String, at: Vector2, art_size: Vector2i, texture: Texture2D, tip: String) -> DeskObject:
	var object := DeskObject.new(node_name, at, Vector2(art_size) * S)
	object.set_picture(texture)
	object.tooltip_text = UiKit.tip(tip)
	add_child(object)
	return object


func left() -> void:
	fan_spike(false)


## The things lying on the desk, from the stock ledger's rows (room "desk"),
## in rows; those in hand show lifted. More than fit pile closer (UX-B4).
func show_things(rows: Array, held: Array = []) -> void:
	UiKit.clear(_desk_things)
	var on_desk := rows.filter(func(row: Dictionary) -> bool: return row["in_store"] and str(row["room"]) == "desk")
	var across := int(THINGS.size.x / (THING_SIZE + 8.0))
	var down := ceili(on_desk.size() / float(across))
	var step_y := minf(THING_SIZE + 8.0, (THINGS.size.y - THING_SIZE) / maxf(1.0, down - 1.0))
	for i: int in range(on_desk.size()):
		var thing := DeskView.thing_button(on_desk[i], "DeskThing_%d", int(THING_SIZE), held)
		thing.position = Vector2((i % across) * (THING_SIZE + 8.0), roundf(floori(i / float(across)) * step_y))
		var uid := int(on_desk[i]["uid"])
		thing.pressed.connect(func() -> void: thing_clicked.emit(uid))
		_desk_things.add_child(thing)
	crate.set_picture(DeskArt.crate(not on_desk.is_empty() or rows.any(func(row: Dictionary) -> bool:
		return row["in_store"] and str(row["room"]) == "counter")))


## The clerk's map, small on the desk: the whole of it as region_map_view()
## gives it, with no words; nothing lies there while the desk keeps no map
## ({}). The layers and how far back the markers go are those ticked on the
## big sheet when it was put down, kept as they were when not given. A click
## opens it out big.
func show_map(map: Dictionary, layers: Dictionary = {}, within: int = -1) -> void:
	desk_map.visible = not map.is_empty()
	if not layers.is_empty():
		desk_map_view.layers = layers.duplicate()
	if within >= 0:
		desk_map_view.within_days = within
	desk_map_view.show_map(map)


## The slips lying in the tray, not held: each a small paper showing its
## rating stamp, to click. Past four they pile (UX-B4).
func show_desk_slips(rows: Array) -> void:
	UiKit.clear(_tray_slips)
	var slip_size := Vector2(SMALL_SLIP) * S
	var room := TRAY_SIZE.x * S - 36.0 - slip_size.x
	var step := minf(slip_size.x - 18.0, room / maxf(1.0, rows.size() - 1.0))
	for i: int in range(rows.size()):
		var row: Dictionary = rows[i]
		var id := str(row["id"])
		var slip := DeskObject.new("DeskSlip_%s" % id, Vector2(roundf(i * step), (i % 2) * 6.0), slip_size)
		slip.set_picture(DeskArt.small_slip(SMALL_SLIP.x, SMALL_SLIP.y))
		slip.tooltip_text = str(row["title"]).left(40)
		var mark := RatingMark.new(str(row["rating"]))
		mark.position = Vector2(slip_size.x - 36.0, slip_size.y - 39.0)
		slip.add_child(mark)
		slip.pressed.connect(func() -> void: slip_clicked.emit(id, slip.get_global_rect()))
		_tray_slips.add_child(slip)


## Shows the outgoing clerk standing at the desk's edge, from
## onboarding_view()["guide"], while she is at the desk; otherwise nobody.
func show_guide(guide: Dictionary) -> void:
	var here := str(guide.get("at", "gone")) == "desk" and not str(guide.get("id", "")).is_empty()
	if not here:
		if guide_at_edge != null:
			guide_at_edge.queue_free()
			guide_at_edge = null
		return
	if guide_at_edge == null:
		guide_at_edge = TextureRect.new()
		guide_at_edge.name = "GuideAtEdge"
		guide_at_edge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		guide_at_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		guide_at_edge.position = GUIDE_AT
		add_child(guide_at_edge)
	guide_at_edge.texture = Figures.bust(str(guide.get("figure", "")), Figures.look_for(str(guide["id"])), "Healthy", 5)


## The slips on the spike: this week's filed debriefs. Clicking the spike
## fans them out to be read (UX-F2).
func show_spike(titles: Array) -> void:
	_spiked = titles.duplicate()
	spike.set_picture(DeskArt.spike(titles.size()))
	if _spike_fan.visible:
		fan_spike(true)


## Fans the spike's slips out beside it, or gathers them back.
func fan_spike(on: bool) -> void:
	UiKit.clear(_spike_fan)
	_spike_fan.visible = on and not _spiked.is_empty()
	if not _spike_fan.visible:
		return
	var step := minf(48.0, 420.0 / maxf(1.0, _spiked.size()))
	for i: int in range(_spiked.size()):
		var slip := PanelContainer.new()
		slip.name = "Spiked_%d" % i
		var box := UiKit.paper_style(6, DeskArt.PAPER)
		box.set_corner_radius_all(0)
		slip.add_theme_stylebox_override("panel", box)
		slip.position = Vector2(i * 9.0, i * step)
		slip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slip.add_child(UiKit.label(str(_spiked[i]), UiKit.INK, UiKit.SMALL_SIZE))
		_spike_fan.add_child(slip)


func is_spike_fanned() -> bool:
	return _spike_fan.visible


func show_view(view: Dictionary) -> void:
	show_tray(view)
	show_map(map_for.call() if bool(view.get("map_kept", false)) and map_for.is_valid() else {})


## The tray shows a stack, one paper for each waiting; once the campaign is
## over it holds the summary.
func show_tray(view: Dictionary) -> void:
	tray.set_picture(DeskArt.tray(TRAY_SIZE.x, TRAY_SIZE.y, tray_papers))
	month_summary.visible = view["campaign_over"]
