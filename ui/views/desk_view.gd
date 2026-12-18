extends "res://ui/views/view.gd"
## The base view (UXD-1, UXD-2; desk build brief DS2, DR-1, DR-3): the guild
## hall across the counter in the top three fifths, and the clerk's desk in
## the bottom two, the working surface where everything at hand lies.
##
## - In the hall: the quest board on the left wall, too small to read until
##   the clerk walks up to it; the calendar and the tally slate on the back
##   wall beside the door (B1), read close by clicking.
## - On the desk (`DeskSurface`, the desk's space: x 0 to 1920, y 0 at the
##   back edge to 432 at the front):
##   - along the back edge, a band where whatever arrives lands, left to
##     right, piling at its right end (DR-19), and the things the simulation
##     leaves on the counter (DB-8); at its left end the Bestiary and the
##     Book of Perils in bookends (DR-19a);
##   - under the books, the morning tray, the slip tray and the spike; at
##     the front left, the snuffer and the candles; the folded map left of
##     the middle; the stamp rack at the front right (Main lays it there);
##   - in the middle, the clerk's workspace: a form put aside while people
##     are called over (B8) rests there, and so does a file put down, as a
##     folder with the sheet card on its front (DB-5);
##   - a job being dispatched (DS6; DR-8): its slip laid readable in the
##     middle (`job_slip`), the party row's four places beside it, two each
##     side (ROW_PLACES), and the pieces' cards lying on it (DB-12). The
##     view leans in over it (quest slip brief QS4): the slip is as tall as
##     the leaned-in desk allows, and is shown only while leaned in for it.
##
## Things lying on the desk slide, bump and can be thrown, and a piece pushed
## off the front edge falls under the desk (ui/desk/desk_motion.gd). That is
## looks only (rule 3): where a thing lies is kept in the layout record's
## `desk`, and nothing in the simulation reads it. A click on anything does
## what it did before: a piece to hand, a folder lifted, a tray opened.
##
## Leaning in (DS4; DR-21 to DR-23) happens here, not as a move between
## views: the hall slides up until only its bottom 108 rows show, a strip
## with the counter, who waits at it and the door, while the desk spreads
## over the 252 rows below. Each thing keeps its place in the desk's space;
## leaned in, the places are drawn spread down the taller desk (y times
## 7/4, on the art grid), with the pictures unchanged, and nothing on the
## desk moves until the view levels again (DB-2). A click in the strip, or
## on the desk outside what was leaned in for, levels the view first
## (`level_pressed`; DB-6).
##
## At the desk's right end stands the lever (DS5; DR-26, DR-27): Desk,
## Reading and Alchemy. In the middle of the desk is the hatch its kits rise
## through (DR-28): before it opens, whatever lies on it is pushed off to the
## sides (`clear_hatch`). What a stop brings up is Main's.
##
## Nothing here carries printed words but the sheet cards (UX-B2). Under the
## desk is a look down (shelf_view.gd).

signal end_day_pressed
## The board in the hall was clicked: go up to it.
signal board_pressed
## The calendar or the tally slate on the wall was clicked: read it close.
signal calendar_pressed
signal quota_pressed
## The form resting on the desk was clicked: take it up again.
signal waiting_form_pressed
## A thing lying at the desk or the counter was clicked: pick it up (L6).
signal thing_clicked(uid: int)
## Something to say with nobody to say it: Main puts it in a bubble (UX-B5).
signal message(text: String)
signal tray_pressed
signal month_summary_pressed
## A slip in the slip tray was clicked.
signal slip_clicked(quest_id: String, around: Rect2)
## The slip tray itself was clicked: a slip in hand is laid down in it.
signal slip_tray_pressed
## The desk's surface was clicked: put the thing in hand down there. `at` is
## the place in the desk's space, or (-1, -1) for the next free place in the
## back band.
signal desk_edge_pressed(at: Vector2)
## The clerk's map lying on the desk was clicked: it is opened out big.
signal map_pressed
## A book in the bookends was clicked: "bestiary" or "perils".
signal clerk_book_pressed(book: String)
## A folder resting on the desk was clicked: its file is lifted.
signal folder_pressed(adventurer_id: String)
## A piece went off the desk's front edge: it lies under the desk now.
signal thing_fell(uid: int)
## Leaned in for close work ("map"), or level again ("").
signal leaning_changed(what: String)
## Leaned in, the strip of hall or the desk outside the open map was
## clicked: the view levels (DB-6).
signal level_pressed
## A piece, folder, card or slip was let go after a drag, its footprint then
## in the desk's space (DS6): Main decides whether that put it in the party
## row or on the job's slip. The motion's own nudges never say so (rule 3).
signal piece_dropped(key: String, footprint: Rect2)

const UiKit := preload("res://ui/ui_kit.gd")
const HallScene := preload("res://ui/hall_scene.gd")
const SmallBoard := preload("res://ui/small_board.gd")
const HallArt := preload("res://ui/art/hall_art.gd")
const Pixel := preload("res://ui/art/pixel.gd")
const Picture := preload("res://ui/picture.gd")
const DeskArt := preload("res://ui/art/desk_art.gd")
const DeskObject := preload("res://ui/desk/desk_object.gd")
const DeskPiece := preload("res://ui/desk/desk_piece.gd")
const DeskMotion := preload("res://ui/desk/desk_motion.gd")
const SheetCard := preload("res://ui/desk/sheet_card.gd")
const ItemArt := preload("res://ui/art/item_art.gd")
const Figures := preload("res://ui/art/figures.gd")
const MapView := preload("res://ui/map/map_view.gd")
const MapPaper := preload("res://ui/map/map_paper.gd")
const Layout := preload("res://ui/layout.gd")
const P := preload("res://ui/art/palette.gd")
const KitArt := preload("res://ui/art/kit_art.gd")
const Lever := preload("res://ui/desk/lever.gd")
const Hatch := preload("res://ui/desk/hatch.gd")
const DeskSlip := preload("res://ui/desk/desk_slip.gd")
const DeskGauge := preload("res://ui/desk/desk_gauge.gd")
const GaugeArt := preload("res://ui/art/gauge_art.gd")

const S := Pixel.SCALE
## Where the desk starts on screen: the counter's near edge, three fifths
## down (DR-3). The desk's space is DESK's size, from there.
const DESK_TOP := HallScene.HEIGHT
const DESK := Rect2(0, DESK_TOP, Picture.BASE.x, Picture.BASE.y - DESK_TOP)

## Places in the desk's space (section 4 of the desk build brief).
## The back band, where arrivals land: a slot every BAND_STEP from BAND_FIRST.
const BAND_DEEP := 90.0
const BAND_FIRST := Vector2(228, 21)
const BAND_STEP := 60.0
const BAND_SLOTS := 26
## A piece lying on the desk: its picture's size (16 art pixels).
const THING := Vector2(48, 48)
## The bookends at the band's left end, and the two books between them.
const BOOKENDS_AT := Vector2(18, 3)
const BOOK_ART := Vector2i(22, 28)
## The trays and the spike under the books; the snuffer and the candles at
## the front left, each candle CANDLE_STEP across.
const TRAY_SIZE := Vector2i(92, 60)
const TRAY_AT := Vector2(18, 102)
const SLIP_TRAY_AT := Vector2(312, 102)
const SPIKE_AT := Vector2(606, 117)
## The spike's slips fan out up over the hall from here, to be read.
const SPIKE_FAN := Vector2(60, -480)
const SNUFFER_AT := Vector2(18, 342)
const CANDLES_AT := Vector2(78, 342)
const CANDLE_STEP := 36.0
## The clerk's map, folded small, left of the middle; the map drawn inside
## its margin.
const MAP_AT := Vector2(672, 108)
const MAP_ART := Vector2i(64, 56)
const MAP_MARGIN := 9.0
## The stamp rack's place, which Main draws over every paper (StampRack.RECT).
const RACK := Rect2(1480, 354, 424, 62)
## A slip seen small in the tray.
const SMALL_SLIP := Vector2i(26, 34)
## A form resting: half its page (DB-4). Put aside, it first lies in the
## open stretch between the map and the second folder's place.
const RESTING_FORM := Vector2i(90, 125)
const FORM_AT := Vector2(876, 27)
## The margin at the desk's sides and front that takes no click (the
## screen's own edge).
const EDGE_MARGIN := 18.0
## A folder resting closed, the sheet card on its front, and where folders
## go when put down: the workspace from the right, short of the lever. At
## most FOLDERS_KEPT lie on the desk; the oldest goes back to the shelf.
const FOLDER_ART := Vector2i(124, 142)
const FOLDER_SLOTS := [Vector2(1455, 3), Vector2(1122, 3), Vector2(354, 3), Vector2(18, 3)]
const FOLDERS_KEPT := 4
## A job being dispatched (DS6; DR-8): its slip's corner in the middle of
## the workspace, and the party row's places, left to right, two each side
## of it, the folders' own places (FOLDER_SLOTS). A folder let go with its
## corner within ROW_SNAP of a place goes into it. Leaned in for the job
## (quest slip QB-12) the slip lies 6 art rows below the back edge, each
## file over the one to its left by 12 or 13 art pixels, and the right
## outer file ends an art pixel short of the lever.
const WORK_AT := Vector2(729, 10)
const ROW_PLACES := [Vector2(18, 3), Vector2(354, 3), Vector2(1122, 3), Vector2(1455, 3)]
const ROW_SNAP := 90.0
## A piece's card (DB-12), lifted from the stock ledger onto the job's slip,
## with the piece's picture on it at CARD_PICTURE.
const CARD_ART := Vector2i(22, 26)
const CARD_PICTURE := Vector2(9, 21)
## Where the outgoing clerk stands through the tutorial week: at the desk's
## far right, beyond its back edge.
const GUIDE_AT := Vector2(1806, 60)
## Leaned in (section 4 of the desk build brief, DB-1, DB-2): the hall's
## strip is its bottom 108 rows, the desk the 252 below, and the desk's
## places are spread down it by SPREAD. Both ways take LEAN_SECONDS.
const STRIP := 108 * S
const LEANED_DESK := Picture.BASE.y - STRIP
const SPREAD := LEANED_DESK / DESK.size.y
const LEAN_SECONDS := 0.4
## Where the clerk's map lies opened out, on the leaned-in desk: over the
## middle, clear of the candles and the stamp rack (DR-32, DR-35).
const MAP_OPEN_AT := Vector2(381, 6)
## The lever at the desk's right end, and the hatch in its middle (DS5).
const LEVER_AT := Vector2(1830, 96)
const HATCH_AT := Vector2(876, 147)
## How far past the hatch's rim a thing pushed off it comes to rest.
const HATCH_CLEAR := 9.0
## Where the gauge stands (quest slip QB-16): art columns 229 to 387, its
## middle over the job's slip's, its foot on the desk's back edge.
const GAUGE_AT_X := 229.0 * S

var hall: HallScene
var board: SmallBoard
## The things on the wall and the desk, by their node names.
var calendar: DeskObject
var quota: DeskObject
var candles: Control
var end_day: DeskObject
var waiting_form: DeskPiece
var surface: Control
var tray: DeskObject
var month_summary: DeskObject
var slip_tray: DeskObject
var spike: DeskObject
## The clerk's map lying on the desk, and the map drawn on it.
var desk_map: DeskObject
var desk_map_view: MapView
## Gives the clerk's map to draw small, as region_map_view().
var map_for: Callable
## Papers waiting in the morning tray. Main keeps the count.
var tray_papers: int = 0
## The Bestiary and the Book of Perils in their bookends, by book.
var clerk_books: Dictionary = {}
## The outgoing clerk at the desk's far edge, through the tutorial week.
var guide_at_edge: TextureRect = null
## Where things lie at the desk. Main sets it.
var layout: Layout = Layout.new()
## The desk's motion: every piece, paper and fixture on it.
var motion := DeskMotion.new()
## Whether the evening's candlelight is on (DR-20).
var evening: bool = false
## What the view is leaned in for: "", "map", a kit ("reading" or
## "alchemy"), or "dispatch", the job's slip (quest slip QB-13); one at a
## time (DR-23). The map or a kit takes the job's place for a while and
## gives it back (Main leans in for it again).
var leaning: String = ""
## How far leaned in the view is drawn, from 0 (level) to 1 (leaned in).
var lean_amount: float = 0.0:
	set(value):
		lean_amount = clampf(value, 0.0, 1.0)
		_lay_lean()
## Leaning in and out, the lever and the hatch are cuts when moves are
## skipped (SCR-7).
var skip_moves: bool = false:
	set(value):
		skip_moves = value
		if lever != null:
			lever.skip_moves = value
		if hatch != null:
			hatch.skip_moves = value
		if gauge != null:
			gauge.skip_moves = value
## The lever (DS5; DR-26, DR-27) and the hatch (DR-28).
var lever: Lever
var hatch: Hatch
## The stamp rack, which Main lays over everything at the desk's front
## right: leaned in, it lies at its own spread place.
var rack: Control = null
## The slip of the job being dispatched, laid in the workspace (DS6). Main
## fills it and opens or closes it.
var job_slip: DeskSlip
## The gauge behind the job's slip (quest slip QS5): Main gives it the
## row's cover; it rises once the view has leaned in over the slip and
## sinks before it levels or the slip is put by.
var gauge: DeskGauge

var _days: Control
var _tally: Control
var _pieces: Control
var _tray_slips: Control
var _job_holder: Control
var _spike_fan: Control
var _spiked: Array = []
var _evening_light: ColorRect
var _slots_shown: int = -1
## The pieces on the desk by key, and the uid each thing's key is for.
var _by_key: Dictionary = {}
var _edge: Button
var _edge_press := Vector2(-1, -1)
var _boards: TextureRect
var _bookends: Control
var _lean: Tween
## Leaned in: the hall's strip, under everything that takes a click in the
## hall, and a cover over the desk under what was leaned in for.
var _strip: Control
var _cover: Control
## The gauge's holder, clipped at the desk's back edge so the gauge comes
## up out of it; and whether the view waits for the gauge to sink before it
## levels.
var _gauge_holder: Control
var _gauge_first: bool = false
## Whether the desk keeps a map, to lie small on it when nothing is leaned
## over it.
var _map_kept: bool = false
## What was last said with nobody to say it, for whoever asks.
var last_message: String = ""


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
	name = "Desk"
	hall = HallScene.new()
	add_child(hall)
	board = SmallBoard.new()
	board.pressed.connect(func() -> void: board_pressed.emit())
	hall.board_slot.add_child(board)
	_build_wall()
	# Leaned in, a click on the strip of hall that nothing there takes levels
	# the view; it counts as a paper's tool, so the open map stays open until
	# the view levels for whoever was clicked in the strip.
	_strip = _catcher("HallStrip", Vector2(Picture.BASE.x, DESK_TOP + Picture.EXTRA_TOP))
	_strip.position = Vector2(0, -Picture.EXTRA_TOP)
	_strip.add_to_group("paper_tools")
	hall.add_child(_strip)
	hall.move_child(_strip, 1)
	_evening_light = ColorRect.new()
	_evening_light.name = "EveningLight"
	_evening_light.color = Color(0.08, 0.05, 0.14, 0.0)
	_evening_light.position = Vector2(0, -Picture.EXTRA_TOP)
	_evening_light.size = Vector2(Picture.BASE.x, DESK_TOP + Picture.EXTRA_TOP)
	_evening_light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_evening_light)
	_build_desk()
	# Over the hall's strip and anyone in it, under any paper lifted over
	# the screen, the tags and the dialogs, which are Main's (QS5).
	_gauge_holder = Control.new()
	_gauge_holder.name = "GaugeHolder"
	_gauge_holder.clip_contents = true
	_gauge_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gauge_holder.size = Vector2(DeskGauge.SIZE.x, DeskGauge.SIZE.y + DeskGauge.OVERSHOOT)
	_gauge_holder.position = Vector2(GAUGE_AT_X, DESK_TOP - _gauge_holder.size.y)
	add_child(_gauge_holder)
	gauge = DeskGauge.new()
	_gauge_holder.add_child(gauge)
	motion.fell.connect(_on_fell)


# --- Building -----------------------------------------------------------------------

func _object(node_name: String, at: Vector2, art_size: Vector2i, texture: Texture2D, tip: String, into: Control = null) -> DeskObject:
	var object := DeskObject.new(node_name, at, Vector2(art_size) * S)
	object.set_picture(texture)
	object.tooltip_text = UiKit.tip(tip)
	(into if into != null else surface).add_child(object)
	return object


## The calendar and the tally slate, hanging on the hall's back wall beside
## the door (B1): pictures only, behind anyone who stands in front of them.
func _build_wall() -> void:
	calendar = _object("Calendar", Vector2(HallArt.CALENDAR.position) * S, HallArt.CALENDAR.size,
		DeskArt.calendar(HallArt.CALENDAR.size.x, HallArt.CALENDAR.size.y), "The calendar", hall.wall_slot)
	calendar.pressed.connect(func() -> void: calendar_pressed.emit())
	_days = Control.new()
	_days.name = "Days"
	_days.position = Vector2(9, 36)
	_days.mouse_filter = Control.MOUSE_FILTER_IGNORE
	calendar.add_child(_days)
	quota = _object("Quota", Vector2(HallArt.SLATE.position) * S, HallArt.SLATE.size,
		DeskArt.slate(HallArt.SLATE.size.x, HallArt.SLATE.size.y), "The tally slate", hall.wall_slot)
	quota.pressed.connect(func() -> void: quota_pressed.emit())
	_tally = Control.new()
	_tally.name = "Tally"
	_tally.position = Vector2(12, 12)
	_tally.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quota.add_child(_tally)


## The desk's surface and the fixtures on it, each also a fixture in the
## motion, so a sliding piece stops against it.
func _build_desk() -> void:
	surface = Control.new()
	surface.name = "DeskSurface"
	surface.position = DESK.position
	surface.size = DESK.size
	surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(surface)
	_boards = TextureRect.new()
	_boards.name = "DeskBoards"
	# Painted as deep as the leaned-in desk: level, its top 144 rows show.
	# The gauge's slot is in its back edge (QB-16).
	var boards := HallArt.desk(ceili(DESK.size.x / S), ceili(LEANED_DESK / S))
	GaugeArt.paint_slot(boards)
	_boards.texture = Pixel.texture(boards)
	_boards.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_boards.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_boards.stretch_mode = TextureRect.STRETCH_TILE
	# A taller window's extra rows go above the stage, to the hall.
	_boards.size = DESK.size
	_boards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	surface.add_child(_boards)
	# The surface takes a thing put down, all but a margin at the sides and
	# the front, where nothing on screen takes a click; what lies on it is
	# above.
	_edge = Button.new()
	_edge.name = "DeskEdge"
	_edge.flat = true
	_edge.focus_mode = Control.FOCUS_NONE
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		_edge.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_edge.position = Vector2(EDGE_MARGIN, 0)
	_edge.size = DESK.size - Vector2(EDGE_MARGIN * 2.0, EDGE_MARGIN)
	_edge.tooltip_text = "The desk"
	_edge.mouse_default_cursor_shape = Control.CURSOR_ARROW
	_edge.gui_input.connect(func(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			_edge_press = _edge.position + click.position)
	_edge.pressed.connect(func() -> void:
		var at := _edge_press
		_edge_press = Vector2(-1, -1)
		desk_edge_pressed.emit(at))
	surface.add_child(_edge)
	# The hatch, flush with the desk top, under whatever lies on it.
	hatch = Hatch.new()
	hatch.position = HATCH_AT
	surface.add_child(hatch)
	_build_bookends()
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
	desk_map = _object("DeskMap", MAP_AT, MAP_ART, DeskArt.desk_map(MAP_ART.x, MAP_ART.y), "The clerk's map")
	desk_map.visible = false
	desk_map.pressed.connect(func() -> void: map_pressed.emit())
	desk_map_view = MapView.new()
	desk_map_view.whole = true
	desk_map_view.framed = false
	for layer: String in MapPaper.OFF_AT_FIRST:
		desk_map_view.layers[layer] = false
	desk_map_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	desk_map_view.custom_minimum_size = Vector2.ZERO
	desk_map_view.position = Vector2(MAP_MARGIN, MAP_MARGIN)
	desk_map_view.size = Vector2(MAP_ART - Vector2i.ONE) * S - Vector2(MAP_MARGIN, MAP_MARGIN) * 2.0
	desk_map.add_child(desk_map_view)
	end_day = _object("EndDay", SNUFFER_AT, Vector2i(14, 22), DeskArt.snuffer(), "Snuffer: ends the day")
	end_day.pressed.connect(func() -> void: end_day_pressed.emit())
	candles = Control.new()
	candles.name = "Candles"
	candles.position = CANDLES_AT
	candles.size = Vector2(CANDLE_STEP * 8, 66)
	candles.mouse_filter = Control.MOUSE_FILTER_STOP
	candles.tooltip_text = "Candles: the time left today"
	surface.add_child(candles)
	# The job's slip lies under whatever is put on it or beside it.
	_job_holder = Control.new()
	_job_holder.name = "JobSlip"
	_job_holder.size = DESK.size
	_job_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Shown leaned in for the job (QS4).
	_job_holder.visible = false
	surface.add_child(_job_holder)
	job_slip = DeskSlip.new()
	_job_holder.add_child(job_slip)
	job_slip.lay_at(WORK_AT)
	# What lies on the desk and moves: pieces, resting papers and folders,
	# drawn in their layers over the fixtures.
	_pieces = Control.new()
	_pieces.name = "DeskThings"
	_pieces.size = DESK.size
	_pieces.mouse_filter = Control.MOUSE_FILTER_IGNORE
	surface.add_child(_pieces)
	waiting_form = DeskPiece.new("paper:form", DeskArt.resting_paper(RESTING_FORM.x, RESTING_FORM.y, P.RED_1, true),
		Vector2(RESTING_FORM) * S)
	waiting_form.name = "WaitingForm"
	waiting_form.tooltip_text = UiKit.tip("The form, waiting")
	waiting_form.visible = false
	waiting_form.pressed.connect(func() -> void:
		if not waiting_form.take_drag():
			waiting_form_pressed.emit())
	_handle(waiting_form, DeskMotion.PAPER)
	_pieces.add_child(waiting_form)
	_spike_fan = Control.new()
	_spike_fan.name = "SpikeFan"
	# Fanned up over the hall, to be read.
	_spike_fan.position = SPIKE_AT + SPIKE_FAN
	_spike_fan.visible = false
	_spike_fan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	surface.add_child(_spike_fan)
	# Leaned in, a click on the desk outside what was leaned in for only
	# levels the view: nothing on the desk is taken or moved meanwhile.
	_cover = _catcher("LeanedDesk", DESK.size, "map")
	surface.add_child(_cover)
	# The lever stands over everything on the desk, in reach leaned in too;
	# it counts as a paper's tool, so a press on it leaves the map open
	# until the lever folds it (DR-34).
	lever = Lever.new()
	lever.position = LEVER_AT
	lever.add_to_group("paper_tools")
	surface.add_child(lever)
	for fixture: Array in [["fixture:books", Rect2(BOOKENDS_AT, Vector2(192, 84))],
			["fixture:tray", Rect2(TRAY_AT, Vector2(TRAY_SIZE) * S)],
			["fixture:slip_tray", Rect2(SLIP_TRAY_AT, Vector2(TRAY_SIZE) * S)],
			["fixture:spike", Rect2(SPIKE_AT, Vector2(14, 30) * S)],
			["fixture:map", Rect2(MAP_AT, Vector2(MAP_ART) * S)],
			["fixture:candles", Rect2(SNUFFER_AT, Vector2(CANDLES_AT.x - SNUFFER_AT.x + CANDLE_STEP * 8, 66))],
			["fixture:rack", RACK],
			["fixture:lever", Rect2(LEVER_AT, lever.size)]]:
		motion.add(str(fixture[0]), DeskMotion.FIXTURE, fixture[1])


## A clear surface that takes a click while the view is leaned in, and asks
## for the view to level: whatever it is leaned in for, or only `only_for`.
## Leaned in for a kit, a click on the desk outside it does nothing: the
## lever, Esc or a click in the strip levels the view.
func _catcher(node_name: String, catch_size: Vector2, only_for: String = "") -> Control:
	var catcher := Control.new()
	catcher.name = node_name
	catcher.size = catch_size
	catcher.visible = false
	catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	catcher.gui_input.connect(func(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			catcher.accept_event()
			if only_for.is_empty() or leaning == only_for:
				level_pressed.emit())
	return catcher


## The Bestiary and the Book of Perils standing between two bookends at the
## back band's left end (DR-19a): fixed, not props. Shown with the facts on.
func _build_bookends() -> void:
	var ends := Control.new()
	_bookends = ends
	ends.name = "Bookends"
	ends.position = BOOKENDS_AT
	ends.mouse_filter = Control.MOUSE_FILTER_IGNORE
	surface.add_child(ends)
	for x: float in [0.0, 168.0]:
		var end := TextureRect.new()
		end.texture = DeskArt.bookend()
		end.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		end.position = Vector2(x, 0)
		end.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ends.add_child(end)
	var x := 27.0
	for which: String in ["bestiary", "perils"]:
		var book := DeskObject.new("BestiaryBook" if which == "bestiary" else "PerilsBook", Vector2(x, 0), Vector2(BOOK_ART) * S)
		book.set_picture(DeskArt.standing_book(BOOK_ART.x, BOOK_ART.y, "hide" if which == "bestiary" else "black"))
		book.tooltip_text = UiKit.tip("The Bestiary" if which == "bestiary" else "The Book of Perils")
		book.visible = false
		book.pressed.connect(func() -> void: clerk_book_pressed.emit(which))
		ends.add_child(book)
		clerk_books[which] = book
		x += BOOK_ART.x * S + 3.0


## Wires a piece's hand to the motion: a drag lifts it, carries it and lets
## it go, thrown.
func _handle(piece: DeskPiece, kind: String) -> void:
	piece.set_meta("kind", kind)
	piece.drag_started.connect(func(_p: Button) -> void:
		if not motion.has(piece.key):
			return
		motion.hold(piece.key)
		piece.lifted = kind == DeskMotion.HEAVY
		_pieces.move_child(piece, -1))
	piece.dragged.connect(func(_p: Button, corner: Vector2, seconds: float) -> void:
		if not motion.has(piece.key):
			return
		# Leaned in (over the job's slip), the corner drawn is spread down
		# the deeper desk: the motion has it in the desk's own space.
		motion.drag(piece.key, Vector2(corner.x, corner.y / spread()), seconds)
		piece.position = _snapped(corner))
	piece.dropped.connect(func(_p: Button, seconds: float) -> void:
		if not motion.has(piece.key):
			return
		motion.let_go(piece.key, seconds)
		piece.lifted = false
		set_process(true)
		piece_dropped.emit(piece.key, motion.footprint(piece.key)))


static func _snapped(at: Vector2) -> Vector2:
	return (at / S).round() * S


# --- What lies on the desk ----------------------------------------------------------

## The things lying at the desk and on the counter, from the stock ledger's
## rows (room "desk" or "counter"; DB-8). Each lies where the layout record
## keeps it; one that has just arrived takes the first free place in the
## back band, left to right, or piles at its right end (DR-19). One that
## fell or was put in the drawer lies under the desk. Those in hand show
## dimmed where they lie.
func show_things(rows: Array, held: Array = []) -> void:
	var here := {}
	var arrived: Array[String] = []
	for row: Dictionary in rows:
		if not row["in_store"] or not str(row["room"]) in ["desk", "counter"]:
			continue
		var key := "item:%d" % int(row["uid"])
		here[key] = row
		if not layout.desk.has(key):
			arrived.append(key)
	# A thing gone from the desk is forgotten there.
	for key: String in layout.desk.keys():
		if key.begins_with("item:") and not here.has(key):
			layout.forget_at_desk(key)
	for key: String in _by_key.keys():
		if key.begins_with("item:") and (not here.has(key) or not str(layout.desk_place(key)["under"]).is_empty()):
			_drop_piece(key)
	for key: String in arrived:
		var at := band_place(key)
		layout.put_at_desk(key, at.x, at.y, layout.top_desk_layer() + 1)
	var added := false
	for key: String in here:
		var place := layout.desk_place(key)
		if not str(place["under"]).is_empty():
			continue
		var row: Dictionary = here[key]
		var uid := int(row["uid"])
		var piece: DeskPiece = _by_key.get(key)
		var node_name := ("CounterThing_%d" if str(row["room"]) == "counter" else "DeskThing_%d") % uid
		if piece == null:
			piece = DeskPiece.new(key, ItemArt.picture(str(row["item"]), str(row.get("wear", "sound"))), THING)
			piece.shadow = Rect2(6, 39, 36, 9)
			piece.pressed.connect(func() -> void:
				if not piece.take_drag():
					thing_clicked.emit(uid))
			_handle(piece, DeskMotion.HEAVY)
			_pieces.add_child(piece)
			_by_key[key] = piece
			motion.add(key, DeskMotion.HEAVY, Rect2(Vector2(float(place["x"]), float(place["y"])), THING), int(place["layer"]))
			added = true
		piece.name = node_name
		piece.set_picture(ItemArt.picture(str(row["item"]), str(row.get("wear", "sound"))))
		piece.tooltip_text = str(row["name"]).left(40)
		piece.modulate = Color(0.55, 0.5, 0.45) if held.has(uid) else Color.WHITE
	if added:
		settle()
	_lay_pieces()


## Where a thing that has just arrived lands: the first place in the back
## band that nothing lies on, from the books rightward; with none free, the
## band's right end, where they pile (DR-19).
func band_place(key: String = "") -> Vector2:
	for i: int in range(BAND_SLOTS):
		var slot := Rect2(BAND_FIRST + Vector2(i * BAND_STEP, 0), THING)
		var taken := false
		for other: String in motion.keys():
			if other == key or other.begins_with("fixture:") or motion.under(other) != "":
				continue
			if motion.footprint(other).grow(-3.0).intersects(slot) and not other.begins_with("file:") \
					and not other.begins_with("paper:"):
				taken = true
				break
		if not taken:
			return slot.position
	return BAND_FIRST + Vector2((BAND_SLOTS - 1) * BAND_STEP, 0)


## Runs the motion until what was just laid down overlapping has been pushed
## clear, at once rather than over the next frames, and keeps the places.
func settle(ticks: int = 30) -> void:
	for i: int in range(ticks):
		motion.tick()
	_keep_places()
	_lay_pieces()
	set_process(not motion.is_still())


## Puts a piece back on the desk from under it (the floor) or anywhere, at
## a place in the desk's space: the layout record keeps it, and the next
## show_things lays it there.
func put_back(key: String, at: Vector2) -> void:
	layout.put_at_desk(key, at.x, at.y, layout.top_desk_layer() + 1)
	if motion.has(key):
		motion.move_to(key, at)


## Takes a piece off the desk at once: it has gone into the drawer.
func forget_piece(key: String) -> void:
	_keep_places()
	_drop_piece(key)


func _drop_piece(key: String) -> void:
	var piece: Control = _by_key.get(key)
	_by_key.erase(key)
	if motion.has(key):
		motion.remove(key)
	if piece != null:
		_pieces.remove_child(piece)
		piece.queue_free()


## Lets go of every piece drawn, so the next show_things lays them again
## from the layout record: after a campaign is read back.
func forget_pieces() -> void:
	for key: String in _by_key.keys():
		_drop_piece(key)


## Draws every piece where the motion has it, in its layers.
func _lay_pieces() -> void:
	var order := motion.in_layers()
	for key: String in order:
		var piece: Control = waiting_form if key == "paper:form" else _by_key.get(key)
		if piece == null:
			continue
		if not motion.is_held(key):
			piece.position = on_desk(motion.footprint(key).position)
		_pieces.move_child(piece, -1)
	_light_pieces()


## Keeps where everything on the desk lies in the layout record.
func _keep_places() -> void:
	var places := motion.places()
	for key: String in places:
		var place: Dictionary = places[key]
		layout.put_at_desk(key, float(place["x"]), float(place["y"]), int(place["layer"]), str(place["under"]))


func _process(delta: float) -> void:
	if motion.step(delta) > 0:
		_keep_places()
		_lay_pieces()
	if motion.is_still() and not motion.keys().any(func(key: String) -> bool: return motion.is_held(key)):
		set_process(false)


## A piece went over the front edge: a short drop, and it lies on the floor
## under the desk (DR-15, DR-39).
func _on_fell(key: String) -> void:
	_keep_places()
	var piece: Control = _by_key.get(key)
	_by_key.erase(key)
	motion.remove(key)
	if piece != null:
		# Its name is free at once for the piece laid when it comes back up.
		piece.name = "Falling"
		var drop := piece.create_tween()
		drop.tween_property(piece, "position:y", piece.position.y + 60.0, 0.18)
		drop.parallel().tween_property(piece, "modulate:a", 0.0, 0.18)
		drop.tween_callback(piece.queue_free)
	if key.begins_with("item:"):
		thing_fell.emit(int(key.get_slice(":", 1)))


## The shadows lie a little below each thing; in the evening they lengthen,
## away from the candles (DR-20).
func _light_pieces() -> void:
	var flame := CANDLES_AT + Vector2(CANDLE_STEP * 2.0, 12.0)
	for key: String in _by_key:
		var piece: DeskPiece = _by_key[key]
		if not evening:
			piece.shadow_offset = Vector2.ZERO
		else:
			var away := (piece.position + piece.size / 2.0 - flame).normalized()
			piece.shadow_offset = _snapped(away * 9.0)
		piece.queue_redraw()


# --- Leaning in ----------------------------------------------------------------------

## Leans the view in over the desk for close work (DR-21, DR-22): "map", or
## with DS5 a kit. Only one thing at a time (DR-23): leaning in for another
## takes the place of the first. Returns once leaned in.
func lean_in(what: String) -> void:
	if what.is_empty():
		await lean_out()
		return
	var was := leaning
	leaning = what
	fan_spike(false)
	# The map unfolded is not also lying small (DR-33); folded under a kit,
	# it lies hidden by it. Over the job's slip it still lies there, its
	# left edge clear of the slip, to be unfolded (QB-13).
	desk_map.visible = _map_kept and what == "dispatch"
	# The slip is put by for the map or a kit: the gauge sinks (QS5).
	if what != "dispatch":
		gauge.sink(skip_moves)
	if was != what:
		leaning_changed.emit(what)
	_lean_to(1.0)
	await lean_settled()
	# Once leaned in over the slip, the gauge rises behind it (QB-17).
	if leaning == "dispatch" and is_equal_approx(lean_amount, 1.0) and job_slip.visible:
		gauge.rise(skip_moves)


## Levels the view again, the same way back (DR-21); `cut` at once. Returns
## once level.
func lean_out(cut: bool = false) -> void:
	var was := leaning
	leaning = ""
	desk_map.visible = _map_kept
	if not was.is_empty():
		leaning_changed.emit("")
	# The gauge sinks before the view levels (QB-17).
	if gauge.is_up() or gauge.is_moving():
		_gauge_first = true
		await gauge.sink(cut or skip_moves)
		_gauge_first = false
		if not leaning.is_empty():
			return
	if not was.is_empty() or cut:
		_lean_to(0.0, cut)
	await lean_settled()


## Whether the view is on its way in or out, the gauge sinking first
## included.
func is_leaning_moving() -> bool:
	return _gauge_first or (_lean != null and _lean.is_valid() and _lean.is_running())


## Returns once the view has stopped leaning in or out.
func lean_settled() -> void:
	while is_leaning_moving() and is_inside_tree():
		await get_tree().process_frame


## Goes to a lean, over LEAN_SECONDS along the same curve each way, or at
## once with moves skipped (SCR-7).
func _lean_to(amount: float, cut: bool = false) -> void:
	if _lean != null and _lean.is_valid():
		_lean.kill()
	_lean = null
	if cut or skip_moves or Input.is_key_pressed(KEY_SHIFT) or not is_inside_tree() or is_equal_approx(lean_amount, amount):
		lean_amount = amount
		return
	_strip.visible = true
	# Leaned in over the job's slip, the desk is worked on: nothing covers it.
	_cover.visible = leaning != "dispatch"
	_lean = create_tween()
	_lean.tween_property(self, "lean_amount", amount, LEAN_SECONDS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


## Where a place in the desk's space is drawn on the desk as it is leaned
## now: spread down the taller desk, on the art grid (DB-2).
func on_desk(at: Vector2) -> Vector2:
	return _snapped(Vector2(at.x, at.y * spread()))


## How far the desk's places are spread down it as it is leaned now.
func spread() -> float:
	return 1.0 + (SPREAD - 1.0) * lean_amount


## Lays the hall, the desk and everything on it for the lean drawn now: the
## hall up toward its strip, the desk up and deeper, each thing at its
## spread place. The catchers stay until the view is level again.
func _lay_lean() -> void:
	var rise := roundf((DESK_TOP - STRIP) * lean_amount / S) * S
	# The hall keeps its own lift (its ceiling above the stage) as it rises.
	hall.position.y = HallScene.TOP_LEFT.y - rise
	_evening_light.position.y = -Picture.EXTRA_TOP - rise
	surface.position.y = DESK_TOP - rise
	surface.size.y = DESK.size.y + rise
	_boards.size.y = surface.size.y
	_pieces.size.y = surface.size.y
	_cover.size.y = surface.size.y
	if _gauge_holder != null:
		_gauge_holder.position.y = surface.position.y - _gauge_holder.size.y
	# The job's slip is out only leaned in for it, riding the lean like
	# everything on the desk (QS4); the map or a kit puts it out of the way.
	_job_holder.visible = leaning == "dispatch"
	job_slip.lay_at(on_desk(WORK_AT))
	for fixture: Array in [[_bookends, BOOKENDS_AT], [tray, TRAY_AT], [slip_tray, SLIP_TRAY_AT], [spike, SPIKE_AT],
			[desk_map, MAP_AT], [end_day, SNUFFER_AT], [candles, CANDLES_AT], [_spike_fan, SPIKE_AT + SPIKE_FAN],
			[lever, LEVER_AT], [hatch, HATCH_AT]]:
		(fixture[0] as Control).position = on_desk(fixture[1])
	if guide_at_edge != null:
		guide_at_edge.position = on_desk(GUIDE_AT - Vector2(0, guide_at_edge.texture.get_height()))
	if rack != null:
		rack.position.y = surface.position.y + on_desk(RACK.position).y
	_lay_pieces()
	var leaned := not leaning.is_empty() or lean_amount > 0.0
	_strip.visible = leaned
	_cover.visible = leaned and leaning != "dispatch"


# --- The hatch ----------------------------------------------------------------------

## The hatch's lid, in the desk's space.
func hatch_rect() -> Rect2:
	return Rect2(HATCH_AT, hatch.size)


## Pushes whatever lies on the hatch off to the nearer side (DR-28): props
## and papers alike slide clear of its rim and stop. Looks only: nothing is
## put anywhere it was not (rule 3). Returns once all is still.
func clear_hatch() -> void:
	var lid := hatch_rect()
	var pushed := false
	for key: String in motion.keys():
		if key.begins_with("fixture:") or motion.under(key) != "" or motion.is_held(key):
			continue
		var at := motion.footprint(key)
		if not at.intersects(lid):
			continue
		var way := _way_off_hatch(key, at, lid)
		# The speed that slides it that far before it stops (desk_motion.gd).
		var keep: float = DeskMotion.KEEP[motion.kind(key)]
		var reach := 1.0 / (DeskMotion.RATE * (1.0 - pow(keep, DeskMotion.TICK)))
		motion.push(key, Vector2(signf(way) * (absf(way) / reach + DeskMotion.STOP_SPEED * 2.0), 0.0))
		pushed = true
	if pushed:
		if skip_moves or Input.is_key_pressed(KEY_SHIFT) or not is_inside_tree():
			settle(DeskMotion.RATE * 3)
		else:
			set_process(true)
			var waited := 0.0
			while not motion.is_still() and waited < 2.0 and is_inside_tree():
				waited += get_process_delta_time()
				await get_tree().process_frame
	# Whatever a bump stopped short is set clear of the rim.
	for key: String in motion.keys():
		if key.begins_with("fixture:") or motion.under(key) != "" or motion.is_held(key):
			continue
		var at := motion.footprint(key)
		if at.intersects(lid):
			motion.move_to(key, at.position + Vector2(_way_off_hatch(key, at, lid), 0.0))
	_keep_places()
	_lay_pieces()


## How far across a thing lying on the hatch goes to be clear of it: to the
## nearer side, unless a prop would land on a fixture there (the folded map
## beside the hatch) and the other side is free.
func _way_off_hatch(key: String, at: Rect2, lid: Rect2) -> float:
	var left := -(at.end.x - lid.position.x + HATCH_CLEAR)
	var right := lid.end.x - at.position.x + HATCH_CLEAR
	var nearer := left if -left <= right else right
	var ways: Array[float] = [nearer, right if nearer == left else left]
	if motion.kind(key) != DeskMotion.HEAVY:
		return nearer
	for way: float in ways:
		var landing := Rect2(at.position + Vector2(way, 0.0), at.size)
		if landing.position.x >= 0.0 and landing.end.x <= DESK.size.x and not motion.keys().any(func(other: String) -> bool:
				return other.begins_with("fixture:") and motion.footprint(other).intersects(landing)):
			return way
	return nearer


## Clears the hatch and opens it; open, it is a fixture of the desk, so
## nothing slides into it. Returns once open.
func open_hatch() -> void:
	if hatch.is_open:
		return
	await clear_hatch()
	motion.add("fixture:hatch", DeskMotion.FIXTURE, hatch_rect())
	settle(DeskMotion.PASSES)
	await hatch.open_lid()


## Shuts the hatch again; `cut` at once. Returns once shut.
func close_hatch(cut: bool = false) -> void:
	if not hatch.is_open:
		return
	await hatch.close_lid(cut)
	if motion.has("fixture:hatch"):
		motion.remove("fixture:hatch")


# --- Papers resting on the desk -----------------------------------------------------

## Shows or hides the form resting on the desk while people are called over
## for it (B8): a small picture of its page, lifted by a click.
func show_waiting_form(on: bool) -> void:
	if on == waiting_form.visible:
		return
	waiting_form.visible = on
	if not on:
		if motion.has("paper:form"):
			_keep_places()
			motion.remove("paper:form")
		return
	if not layout.desk.has("paper:form"):
		layout.put_at_desk("paper:form", FORM_AT.x, FORM_AT.y, layout.top_desk_layer() + 1)
	var place := layout.desk_place("paper:form")
	motion.add("paper:form", DeskMotion.PAPER, Rect2(Vector2(float(place["x"]), float(place["y"])), Vector2(RESTING_FORM) * S),
		layout.top_desk_layer() + 1)
	settle(1)


## The folders lying closed on the desk (DB-5), from adventurer_view() for
## each: the sheet card on the front of each. A click lifts the file.
func show_folders(files: Array) -> void:
	var wanted := {}
	for file: Dictionary in files:
		wanted["file:%s" % file["id"]] = file
	for key: String in _by_key.keys():
		if key.begins_with("file:") and not wanted.has(key):
			_drop_piece(key)
	for key: String in wanted:
		var file: Dictionary = wanted[key]
		var id := str(file["id"])
		var piece: DeskPiece = _by_key.get(key)
		if piece == null:
			piece = DeskPiece.new(key, DeskArt.folder_on_desk(FOLDER_ART.x, FOLDER_ART.y, id.hash() & 3), Vector2(FOLDER_ART) * S)
			piece.name = "DeskFolder_%s" % id
			piece.tooltip_text = str(file.get("name", "")).left(40)
			var card := SheetCard.new()
			card.position = Vector2(6, 21)
			piece.add_child(card)
			piece.pressed.connect(func() -> void:
				if not piece.take_drag():
					folder_pressed.emit(id))
			_handle(piece, DeskMotion.PAPER)
			_pieces.add_child(piece)
			_by_key[key] = piece
			var place := layout.desk_place(key)
			motion.add(key, DeskMotion.PAPER, Rect2(Vector2(float(place["x"]), float(place["y"])), Vector2(FOLDER_ART) * S),
				int(place["layer"]))
		(piece.get_node("SheetCard") as SheetCard).show_adventurer(file)
	_lay_pieces()


## Where a folder put down goes: the workspace's first free place from the
## right, else on top of the first. The places are the party row's (DS6).
func folder_place(key: String) -> Vector2:
	for slot: Vector2 in FOLDER_SLOTS:
		var free := true
		for other: String in motion.keys():
			if other != key and other.begins_with("file:") and motion.footprint(other).position.distance_to(slot) < 60.0:
				free = false
				break
		if free:
			return slot
	return FOLDER_SLOTS[0]


## The papers and pieces on the desk, by key, as drawn: for tests and the
## guide's marks.
func piece_for(key: String) -> Control:
	return waiting_form if key == "paper:form" else _by_key.get(key)


# --- A job at the desk (DS6) ---------------------------------------------------------

## The job's slip, where it lies in the desk's space: as tall there as it is
## drawn on the desk as now leaned.
func job_rect() -> Rect2:
	var sheet := job_slip.sheet_size()
	return Rect2(WORK_AT, Vector2(sheet.x, sheet.y / spread()))


## The party row's place a folder let go with this footprint goes into, or
## -1: the place whose corner is nearest, within ROW_SNAP.
static func row_place_at(footprint: Rect2) -> int:
	var best := -1
	var least := ROW_SNAP
	for i: int in range(ROW_PLACES.size()):
		var gap := footprint.position.distance_to(ROW_PLACES[i])
		if gap <= least:
			least = gap
			best = i
	return best


## Whether a footprint was let go on the job's slip: its middle over it.
func on_job_slip(footprint: Rect2) -> bool:
	return job_slip.visible and job_rect().has_point(footprint.get_center())


## Whether a footprint was let go over the slip tray: its middle over it.
func over_slip_tray(footprint: Rect2) -> bool:
	return Rect2(SLIP_TRAY_AT, Vector2(TRAY_SIZE) * S).has_point(footprint.get_center())


## Moves a piece to a corner at once and stops it there: a folder snapped
## into its place in the row, a piece kept where it was let go.
func snap(key: String, corner: Vector2) -> void:
	if not motion.has(key):
		return
	motion.move_to(key, corner)
	_keep_places()
	_lay_pieces()


## A point on screen, in the desk's space as it lies level.
func desk_point(on_screen: Vector2) -> Vector2:
	var local := _pieces.get_global_transform().affine_inverse() * on_screen
	return Vector2(local.x, local.y / spread())


## The pieces' cards lying on the job's slip (DB-12): {uid, name, item}, each
## a stiff tag with the piece's picture, where the layout record keeps it.
## A card no longer wanted goes, and is forgotten.
func show_cards(cards: Array) -> void:
	var wanted := {}
	for card: Dictionary in cards:
		wanted["card:%d" % int(card["uid"])] = card
	for key: String in _by_key.keys():
		if key.begins_with("card:") and not wanted.has(key):
			_drop_piece(key)
	for key: String in layout.desk.keys():
		if key.begins_with("card:") and not wanted.has(key):
			layout.forget_at_desk(key)
	for key: String in wanted:
		var card: Dictionary = wanted[key]
		var piece: DeskPiece = _by_key.get(key)
		if piece == null:
			piece = DeskPiece.new(key, DeskArt.piece_card(CARD_ART.x, CARD_ART.y), Vector2(CARD_ART) * S)
			piece.name = "DeskCard_%d" % int(card["uid"])
			var face := TextureRect.new()
			face.name = "Piece"
			face.texture = ItemArt.picture(str(card.get("item", "")))
			face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			face.position = CARD_PICTURE
			face.mouse_filter = Control.MOUSE_FILTER_IGNORE
			piece.add_child(face)
			_handle(piece, DeskMotion.PAPER)
			_pieces.add_child(piece)
			_by_key[key] = piece
			var place := layout.desk_place(key)
			motion.add(key, DeskMotion.PAPER, Rect2(Vector2(float(place["x"]), float(place["y"])), Vector2(CARD_ART) * S),
				int(place["layer"]))
		piece.tooltip_text = str(card.get("name", "")).left(40)
	_lay_pieces()


## The slips lying loose on the desk (DS6; DR-7): a posting's slip lands in
## the back band, and lies where the clerk leaves it until it is laid in the
## slip tray, taken in hand or laid out as a job. Each is a small slip with
## its rating stamp, carried like a paper; a click opens its tags.
func show_lying_slips(rows: Array) -> void:
	var wanted := {}
	for row: Dictionary in rows:
		wanted["slip:%s" % row["id"]] = row
	for key: String in _by_key.keys():
		if key.begins_with("slip:") and not wanted.has(key):
			_drop_piece(key)
	var slip_size := Vector2(SMALL_SLIP) * S
	for key: String in wanted:
		var row: Dictionary = wanted[key]
		var id := str(row["id"])
		var piece: DeskPiece = _by_key.get(key)
		if piece == null:
			piece = DeskPiece.new(key, DeskArt.small_slip(SMALL_SLIP.x, SMALL_SLIP.y), slip_size)
			piece.name = "DeskSlip_%s" % id
			var mark := RatingMark.new(str(row["rating"]))
			mark.position = Vector2(slip_size.x - 36.0, slip_size.y - 39.0)
			piece.add_child(mark)
			piece.pressed.connect(func() -> void:
				if not piece.take_drag():
					slip_clicked.emit(id, piece.get_global_rect()))
			_handle(piece, DeskMotion.PAPER)
			_pieces.add_child(piece)
			_by_key[key] = piece
			var place := layout.desk_place(key)
			motion.add(key, DeskMotion.PAPER, Rect2(Vector2(float(place["x"]), float(place["y"])), slip_size),
				int(place["layer"]))
		piece.tooltip_text = str(row["title"]).left(40)
		(piece.get_node("Rating") as RatingMark).letter = str(row["rating"])
	_lay_pieces()


# --- The trays, the spike and the map --------------------------------------------------

## The clerk's map, small on the desk: the whole of it as region_map_view()
## gives it, with no words; nothing lies there while the desk keeps no map
## ({}). The layers and how far back the markers go are those ticked on the
## big sheet when it was put down, kept as they were when not given. A click
## unfolds it and leans the view in over it (Main's open_map).
func show_map(map: Dictionary, layers: Dictionary = {}, within: int = -1) -> void:
	# Unfolded, or under a kit, it is not also lying small on the desk.
	_map_kept = not map.is_empty()
	desk_map.visible = _map_kept and leaning in ["", "dispatch"]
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


## Shows the outgoing clerk standing at the desk's far edge, from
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
		surface.add_child(guide_at_edge)
		surface.move_child(guide_at_edge, _pieces.get_index())
	guide_at_edge.texture = Figures.bust(str(guide.get("figure", "")), Figures.look_for(str(guide["id"])), "Healthy", 3)
	guide_at_edge.position = on_desk(GUIDE_AT - Vector2(0, guide_at_edge.texture.get_height()))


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


func left() -> void:
	fan_spike(false)


## The tray shows a stack, one paper for each waiting; once the campaign is
## over it holds the summary.
func show_tray(view: Dictionary) -> void:
	tray.set_picture(DeskArt.tray(TRAY_SIZE.x, TRAY_SIZE.y, tray_papers))
	month_summary.visible = view["campaign_over"]


# --- Showing the view ---------------------------------------------------------------

func show_view(view: Dictionary) -> void:
	hall.show_view(view)
	_show_calendar(view)
	show_slots(view)
	_show_quota(view)
	show_tray(view)
	show_map(map_for.call() if bool(view.get("map_kept", false)) and map_for.is_valid() else {})
	# The two books stand in their bookends while the facts are on (K5b).
	for which: String in clerk_books:
		(clerk_books[which] as Control).visible = view.has("books")
	end_day.disabled = view["campaign_over"]
	end_day.visible = not view["campaign_over"]
	show_evening(is_evening(view))
	if view["campaign_over"]:
		show_message("The campaign is over.")


## Whether the day is in its evening (DR-20): with the day in segments, the
## last of them; without, the last third of the day's slots.
static func is_evening(view: Dictionary) -> bool:
	var segments: Dictionary = view.get("segments", {})
	if not segments.is_empty():
		return int(segments["index"]) >= (segments["names"] as Array).size() - 1
	return int(view["slots_left"]) * 3 <= int(view["slots_per_day"])


## The evening's candlelight: the hall a step darker, the desk's shadows
## longer, away from the candles.
func show_evening(on: bool) -> void:
	evening = on
	_evening_light.color.a = 0.18 if on else 0.0
	_light_pieces()


## The calendar: a mark for each of the month's days, today's in red, the
## days gone crossed off, and, while the visiting examiner's visit is
## announced, her days ringed in red (D12). No words: clicking it reads it.
func _show_calendar(view: Dictionary) -> void:
	var examiner: Dictionary = view["examiner"]
	var per_month := int(view["days_in_month"])
	var today := int(view["day_of_month"])
	var ringed := {}
	if examiner["announced"]:
		var visit_month := (int(examiner["start_day"]) - 1) / per_month + 1
		if visit_month == int(view["month"]):
			for day: int in range(int(examiner["start_day_of_month"]), int(examiner["end_day_of_month"]) + 1):
				ringed[day] = true
	UiKit.clear(_days)
	for day: int in range(1, per_month + 1):
		var at := Vector2(((day - 1) % 7) * 18, floori((day - 1) / 7.0) * 21)
		var mark := ColorRect.new()
		mark.name = "Day_%d" % day
		mark.color = UiKit.STAMP_RED if day == today else (UiKit.PAPER_BORDER if day < today else UiKit.INK_FAINT)
		mark.size = Vector2(9, 9) if day >= today else Vector2(9, 3)
		mark.position = at + (Vector2(3, 6) if day >= today else Vector2(3, 9))
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_days.add_child(mark)
		if ringed.has(day):
			var ring := TextureRect.new()
			ring.name = "Ring_%d" % day
			ring.texture = DeskArt.ring()
			ring.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			ring.position = at + Vector2(-2, 0)
			ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_days.add_child(ring)


## One candle per time slot, lit while it is left and burnt down once used.
## The candle that has just gone out gives a puff of smoke. With the day in
## segments (K7) there is one candle for each, and the tooltip names the
## segment the day is in.
func show_slots(view: Dictionary) -> void:
	var left_now := int(view["slots_left"])
	var total := int(view["slots_per_day"])
	var segments: Dictionary = view.get("segments", {})
	candles.tooltip_text = "Candles: the time left today" if segments.is_empty() \
		else "Candles: %s. %s" % [segments["now"], segments["tooltip"]]
	var puff := _slots_shown > left_now and _slots_shown <= total
	UiKit.clear(candles)
	candles.size = Vector2(CANDLE_STEP * total, 66)
	for i: int in range(total):
		var candle := TextureRect.new()
		candle.name = "Candle_%d" % i
		candle.texture = DeskArt.candle(i < left_now)
		candle.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		candle.position = Vector2(i * CANDLE_STEP, 0)
		candle.mouse_filter = Control.MOUSE_FILTER_IGNORE
		candles.add_child(candle)
	if puff and left_now >= 0 and left_now < total:
		_smoke(left_now)
	_slots_shown = left_now


func _smoke(index: int) -> void:
	var smoke := TextureRect.new()
	smoke.name = "Smoke"
	smoke.texture = DeskArt.smoke()
	smoke.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Over the candles, not among them, so redrawing them does not clear it.
	smoke.position = candles.position + Vector2(index * CANDLE_STEP - 3, 18)
	smoke.mouse_filter = Control.MOUSE_FILTER_IGNORE
	surface.add_child(smoke)
	var rise := smoke.create_tween()
	rise.tween_property(smoke, "position:y", candles.position.y - 10.0, 0.6)
	rise.parallel().tween_property(smoke, "modulate:a", 0.0, 0.6)
	rise.tween_callback(smoke.queue_free)


## Chalk tally marks, in fives: quests completed this week. The figures are
## on the notice the slate opens.
func _show_quota(view: Dictionary) -> void:
	var done := int(view["completed_this_week"])
	UiKit.clear(_tally)
	var left_over := done
	var group := 0
	while left_over > 0 and group < 6:
		var marks := TextureRect.new()
		marks.name = "Marks_%d" % group
		marks.texture = DeskArt.tally(mini(left_over, 5))
		marks.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		marks.position = Vector2((group % 3) * 32, floori(group / 3.0) * 27)
		marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tally.add_child(marks)
		left_over -= 5
		group += 1


## Something to say with nobody to say it, such as why an action was
## refused. Main says it in a bubble; "" says nothing (UX-B5).
func show_message(text: String) -> void:
	last_message = text
	message.emit(text)
