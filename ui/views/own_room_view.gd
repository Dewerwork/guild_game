extends "res://ui/views/room_view.gd"
## Your room upstairs (L7; OWN-1 to OWN-8), up the stairs at the end of the
## hallway: a bed, a strongbox by the door, a window, a shelf, and marked
## spots on the floor and walls for furnishings.
##
## The bed asks "Turn in for the night?" and ends the day (OWN-3). The
## strongbox shows the purse, what is due and when, and any arrears, with a
## Pay button; a paper on the door says the same in a line. The window shows
## the season from the calendar's month. The shelf shows the letters the
## clerk has been sent; the simulation keeps none yet, so it is empty
## (L7-4). A furnishing carried up is put down on a spot, and stays there.

## The bed was clicked and the night agreed to.
signal turn_in_requested
## The strongbox was clicked.
signal strongbox_clicked
## A spot for a furnishing was clicked.
signal spot_clicked(spot: String)

const RoomArt := preload("res://ui/art/room_art.gd")
const ItemArt := preload("res://ui/art/item_art.gd")
const Pixel := preload("res://ui/art/pixel.gd")

## The window's glass, the bed, the strongbox, and the shelf, on screen.
const GLASS := Rect2(675, 225, 315, 261)
const BED := Rect2(1305, 675, 540, 216)
const STRONGBOX := Rect2(279, 738, 144, 108)
const SHELF := Rect2(1125, 225, 360, 75)
## The marked spots for furnishings, by id: where each sits on screen.
const SPOTS := {"wall": Vector2(444, 354), "sill": Vector2(780, 447), "corner": Vector2(1146, 750),
	"floor_left": Vector2(495, 915), "floor_mid": Vector2(840, 924), "foot": Vector2(1200, 933)}
const SPOT_SIZE := 96.0
## Spots larger than the rest: the middle of the floor takes a rug.
const SPOT_SIZES := {"floor_mid": 168.0}
## Where each spot is, in words, for its hover text and for what is said
## when an empty one is clicked empty handed.
const SPOT_WORDS := {"wall": "on the wall", "sill": "on the window sill", "corner": "in the corner",
	"floor_left": "on the floor", "floor_mid": "in the middle of the floor", "foot": "at the foot of the bed"}
const SEASONS: Array[String] = ["Spring", "Summer", "Autumn", "Winter"]

## The season in the window now.
var season: String = "Spring"
## Spot id -> the furnishing standing there: {"uid", "id", "name"}.
var placed: Dictionary = {}

var _glass: Control
var _bed: Button
var _strongbox: Button
var _door_note: Label
var _shelf: Label
var _spots: Dictionary = {}
var _ask: PanelContainer


func _init() -> void:
	super("stairs", RoomArt.own_room(), "Your room")
	looks = false
	_glass = Control.new()
	_glass.name = "Window"
	_glass.position = GLASS.position
	_glass.size = GLASS.size
	_glass.mouse_filter = Control.MOUSE_FILTER_STOP
	_glass.draw.connect(_draw_season)
	add_child(_glass)
	move_child(_glass, 1)
	visibility_changed.connect(_glass.queue_redraw)
	_bed = _flat_button("Bed", BED, "Your bed. Click to turn in for the night.")
	_bed.pressed.connect(func() -> void: ask_turn_in())
	_strongbox = _flat_button("Strongbox", STRONGBOX, "Your strongbox: your purse, and what you owe for your room.")
	_strongbox.icon = _strongbox_picture()
	_strongbox.expand_icon = true
	_strongbox.pressed.connect(func() -> void: strongbox_clicked.emit())
	_door_note = UiKit.wrapped("", UiKit.INK, 11)
	_door_note.name = "DoorNote"
	var paper := UiKit.paper_style(3)
	paper.set_content_margin_all(4)
	_door_note.add_theme_stylebox_override("normal", paper)
	_door_note.position = Vector2(78, 450)
	_door_note.size = Vector2(150, 0)
	_door_note.custom_minimum_size = Vector2(150, 0)
	_door_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_door_note)
	_shelf = UiKit.wrapped("No letters yet.", UiKit.TEXT_FAINT, 12)
	_shelf.name = "Shelf"
	_shelf.position = SHELF.position + Vector2(12, 21)
	_shelf.size = Vector2(SHELF.size.x - 24, 0)
	_shelf.custom_minimum_size = Vector2(SHELF.size.x - 24, 0)
	_shelf.tooltip_text = "The shelf, for the letters you are sent."
	_shelf.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_shelf)
	for spot: String in SPOTS:
		var button := Button.new()
		button.name = "Spot_%s" % spot
		button.focus_mode = Control.FOCUS_NONE
		var side: float = SPOT_SIZES.get(spot, SPOT_SIZE)
		button.position = SPOTS[spot] - Vector2(side, side) / 2.0
		button.size = Vector2(side, side)
		button.custom_minimum_size = Vector2(side, side)
		button.expand_icon = true
		button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		button.pressed.connect(func() -> void: spot_clicked.emit(spot))
		add_child(button)
		_spots[spot] = button
	visibility_changed.connect(func() -> void:
		if not visible and _ask != null:
			_ask.visible = false)
	_ask = PanelContainer.new()
	_ask.name = "BedAsk"
	_ask.add_theme_stylebox_override("panel", UiKit.paper_style(8))
	var column := UiKit.vbox(8)
	_ask.add_child(column)
	column.add_child(UiKit.title("Turn in for the night?", UiKit.INK, 17))
	var row := UiKit.hbox(10)
	var yes := UiKit.button("Turn in", "TurnIn")
	yes.pressed.connect(func() -> void:
		_ask.visible = false
		turn_in_requested.emit())
	var no := UiKit.button("Not yet", "NotYet")
	no.pressed.connect(func() -> void: _ask.visible = false)
	row.add_child(yes)
	row.add_child(no)
	column.add_child(row)
	_ask.position = Vector2(1290, 495)
	_ask.visible = false
	add_child(_ask)
	_show_spots()


## Asks whether to turn in for the night (OWN-3).
func ask_turn_in() -> void:
	_ask.visible = true


func asking() -> bool:
	return _ask.visible


## Shows the room from the simulation's view: the season from the month,
## the door's paper from what is owed, and the furnishings put down here, at
## the spots the layout record keeps.
func show_own_room(view: Dictionary, spots_of: Dictionary) -> void:
	var month := int(view.get("month", 1))
	season = SEASONS[((month - 1) / 3) % SEASONS.size()]
	_glass.tooltip_text = "%s, through the window." % season
	_glass.queue_redraw()
	var living: Dictionary = view.get("living", {})
	_door_note.visible = bool(living.get("enabled", false))
	_door_note.text = door_words(living)
	placed.clear()
	for row: Dictionary in view.get("furnishings", []):
		if str(row["room"]) != "own_room":
			continue
		var spot := str(spots_of.get(int(row["uid"]), ""))
		if spot.is_empty() or not SPOTS.has(spot) or placed.has(spot):
			spot = free_spot()
		if not spot.is_empty():
			placed[spot] = row
	_show_spots()


## The door's paper: what is owed and when, in a line.
static func door_words(living: Dictionary) -> String:
	if int(living.get("arrears", 0)) > 0:
		return "Owed: %d c. Pay at the strongbox." % (int(living["arrears"]) + (0 if bool(living.get("paid", false)) else int(living.get("weekly", 0))))
	if bool(living.get("paid", false)):
		return "Room and board paid for the week."
	return "Room and board: %d c, due day %d." % [int(living.get("due", 0)), int(living.get("due_day", 0))]


## The first marked spot with nothing in it, or "".
func free_spot() -> String:
	for spot: String in SPOTS:
		if not placed.has(spot):
			return spot
	return ""


## What an empty spot is for, said when it is clicked empty handed.
static func spot_words(spot: String) -> String:
	return "An empty spot %s, for a furnishing of your own. Carry one up here and click the spot." \
		% SPOT_WORDS.get(spot, "in your room")


## The furnishing's uid at a spot, or -1.
func uid_at(spot: String) -> int:
	return int((placed.get(spot, {}) as Dictionary).get("uid", -1))


func door_note() -> String:
	return _door_note.text if _door_note.visible else ""


func _show_spots() -> void:
	for spot: String in _spots:
		var button: Button = _spots[spot]
		var row: Dictionary = placed.get(spot, {})
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0, 0, 0, 0) if not row.is_empty() else Color(1, 0.97, 0.88, 0.12)
		box.border_color = Color(1, 0.97, 0.88, 0.0 if not row.is_empty() else 0.45)
		box.set_border_width_all(2)
		box.set_corner_radius_all(int(float(SPOT_SIZES.get(spot, SPOT_SIZE)) / 2.0))
		for state: String in ["normal", "hover", "pressed", "focus"]:
			button.add_theme_stylebox_override(state, box)
		button.icon = ItemArt.picture(str(row["id"])) if not row.is_empty() else null
		button.tooltip_text = UiKit.tip(str(row["name"])) if not row.is_empty() \
			else ("Empty spot %s" % SPOT_WORDS.get(spot, "for a furnishing")).left(40)


func _flat_button(node_name: String, rect: Rect2, tip: String) -> Button:
	var button := Button.new()
	button.name = node_name
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.position = rect.position
	button.size = rect.size
	button.custom_minimum_size = rect.size
	button.tooltip_text = UiKit.tip(tip)
	for state: String in ["normal", "pressed", "focus"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var lit := StyleBoxFlat.new()
	lit.bg_color = Color(1, 0.9, 0.6, 0.12)
	button.add_theme_stylebox_override("hover", lit)
	add_child(button)
	return button


## The strongbox, drawn small: an iron-bound chest.
static func _strongbox_picture() -> Texture2D:
	var img := Pixel.blank(32, 24)
	Pixel.rect(img, 1, 6, 30, 17, Color("6e4729"))
	Pixel.rect(img, 1, 3, 30, 5, Color("8a5a34"))
	for x: int in [4, 15, 26]:
		Pixel.rect(img, x, 3, 2, 20, Color("3a3d42"))
	Pixel.rect(img, 14, 10, 4, 4, Color("c9a227"))
	Pixel.outline(img, Color("1e140e"))
	return Pixel.texture(Pixel.scaled(img))


## The season through the glass: sky, fields, and what falls or shines.
func _draw_season() -> void:
	var size := _glass.size
	var sky: Color = {"Spring": Color(0.62, 0.8, 0.95), "Summer": Color(0.45, 0.7, 0.98), "Autumn": Color(0.62, 0.66, 0.74),
		"Winter": Color(0.8, 0.83, 0.87)}[season]
	var land: Color = {"Spring": Color(0.46, 0.7, 0.36), "Summer": Color(0.62, 0.72, 0.3), "Autumn": Color(0.72, 0.46, 0.22),
		"Winter": Color(0.94, 0.95, 0.97)}[season]
	_glass.draw_rect(Rect2(Vector2.ZERO, size), sky)
	_glass.draw_rect(Rect2(0, size.y * 0.62, size.x, size.y * 0.38), land)
	_glass.draw_colored_polygon(PackedVector2Array([Vector2(0, size.y * 0.66), Vector2(size.x * 0.35, size.y * 0.5),
		Vector2(size.x * 0.7, size.y * 0.64), Vector2(size.x, size.y * 0.56), Vector2(size.x, size.y * 0.7),
		Vector2(0, size.y * 0.72)]), land.darkened(0.15))
	match season:
		"Spring":
			for k: int in range(9):
				_glass.draw_circle(Vector2(18 + k * 22, size.y * 0.78 + (k % 3) * 9), 2.5, Color(1, 0.85, 0.9))
		"Summer":
			_glass.draw_circle(Vector2(size.x * 0.78, size.y * 0.2), 14, Color(1, 0.9, 0.4))
		"Autumn":
			for k: int in range(10):
				_glass.draw_rect(Rect2(14 + k * 19, 20 + (k * 37) % 90, 4, 3), Color(0.85, 0.45, 0.15))
		"Winter":
			for k: int in range(24):
				_glass.draw_circle(Vector2(8 + (k * 41) % int(size.x - 10), 8 + (k * 29) % int(size.y * 0.6)), 2, Color.WHITE)
	# The glazing bars.
	_glass.draw_rect(Rect2(size.x / 2.0 - 3, 0, 6, size.y), Color("3c2a1a"))
	_glass.draw_rect(Rect2(0, size.y / 2.0 - 3, size.x, 6), Color("3c2a1a"))


## Esc with the bed's question up answers "Not yet". Returns whether it was up.
func dismiss_ask() -> bool:
	if _ask == null or not _ask.visible:
		return false
	_ask.visible = false
	return true
