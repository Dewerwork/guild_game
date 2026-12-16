extends "res://ui/views/view.gd"
## Under the desk (UXD-3, UXD-4; FIL-1 to FIL-9; desk build brief DS3,
## DR-2, DR-4, DR-36 to DR-39), reached by looking down from the desk (the
## down arrow, or File on a person). The underside of the desk top runs along
## the top. Three shelves hold a folder for every file the clerk keeps: On
## the roster, Away, and Closed (those gone, retired or known dead). More
## folders than a shelf shows stand closer together, overlapping; nothing
## scrolls (UXD-7). A folder resting on the desk stands paler here.
##
## Clicking a folder pulls it, and the view tilts back up with the file open
## on the desk. A folder can be dragged along its shelf; the order is kept in
## the layout record, never in the simulation.
##
## Beside the folders: the kits' shelf, with the reading kit, the book of
## enchantments and the alchemy kit, drawn here and reached through the
## lever (DR-38); and the stockroom shelf with the reagents in store (DR-37).
##
## Below: the drawer with the tracking book, the day book and the stock
## ledger, each lifted on the desk by clicking it (DR-36a), and the loot
## stored in it (DR-36b): a thing in hand put down on the drawer lies there,
## still at the desk to the simulation, and a click takes it to hand. The
## cash box and the coin pouch, which show no figure until opened; the small
## drawer with the Missing and Deceased stamps (STP-6): click it open and
## pick one up; fetching it is the confirmation. The crate beside the drawer
## (DB-16), and the floor, where whatever fell off the desk lies (DR-39): a
## click puts it back on the desk. Up arrow or Esc goes back to the desk.
##
## Reads only files_view() and view(), and the stock ledger's rows.

signal folder_pulled(adventurer_id: String)
signal folder_moved(section: String, adventurer_id: String, to_index: int)
## A stamp was picked up from the drawer: "missing" or "deceased".
signal drawer_stamp_chosen(stamp: String)
## A book in the drawer was clicked, or the cash box or the pouch.
signal tracking_pressed
signal day_book_pressed
signal armoury_pressed
signal cash_box_pressed
signal purse_pressed
## The outgoing clerk's crib book, beside the others (the tutorial week).
signal crib_book_pressed
## The crate beside the drawer was clicked: take everything up, or put it back.
signal crate_pressed
## The drawer of stored loot was clicked: the thing in hand is put in it.
signal drawer_pressed
## A thing stored in the drawer was clicked: take it to hand.
signal drawer_thing_clicked(uid: int)
## A thing lying on the floor was clicked: it goes back on the desk.
signal floor_thing_clicked(uid: int)

const UiKit := preload("res://ui/ui_kit.gd")
const ShelfArt := preload("res://ui/art/shelf_art.gd")
const Pixel := preload("res://ui/art/pixel.gd")
const Layout := preload("res://ui/layout.gd")
const DeskArt := preload("res://ui/art/desk_art.gd")
const DeskObject := preload("res://ui/desk/desk_object.gd")
const Picture := preload("res://ui/picture.gd")
const P := preload("res://ui/art/palette.gd")
const ItemArt := preload("res://ui/art/item_art.gd")

const SECTIONS := ["roster", "away", "closed"]
const TITLES := {"roster": "On the roster", "away": "Away", "closed": "Closed"}
## Where each shelf's row of folders sits.
const ROW_X := 36.0
const ROW_WIDTH := 1200.0
const SHELF_TOPS := {"roster": 48.0, "away": 270.0, "closed": 492.0}
const ROW_HEIGHT := 204.0
## Where the folders start below a shelf's plate, and the gap between them
## when there is room.
const PLATE := 36.0
const GAP := 8.0
## The drawer of books, the cash box and the pouch, below the shelves. Each
## book stands BOOK_STEP from the last.
const BOOKS_AT := Vector2(96, 780)
const BOOK := Vector2i(48, 42)
const BOOK_STEP := 162.0
## The loot stored in the drawer, after the books: a thing every LOOT_STEP,
## LOOT_ACROSS to a row, in two rows; more pile.
const LOOT_WIDE := 288.0
const LOOT_STEP := 57.0
const LOOT_ACROSS := 5
const THING := Vector2(48, 48)
const CASH_BOX_AT := Vector2(1062, 780)
const POUCH_AT := Vector2(1266, 786)
const CRATE_AT := Vector2(1464, 816)
const STAMP_DRAWER_AT := Vector2(1410, 978)
## The kits' shelf and the stockroom shelf, right of the folders.
const SIDE_X := 1290.0
const SIDE_WIDTH := 594.0
const KITS_TOP := 48.0
const STOCK_TOPS := [270.0, 492.0]
const KIT_ART := Vector2i(60, 40)
## The floor under the desk, along the bottom: what fell lies there.
const FLOOR := Rect2(36, 990, 1350, 60)
const FOLDER_SIZE := Vector2i(30, 44)
const S := Pixel.SCALE
## How long a folder takes to slide in or out.
const SLIDE_SECONDS := 0.3


## A folder standing on a shelf: a click pulls it, a drag moves it along.
class Spine:
	extends Button
	var adventurer_id: String = ""
	var section: String = ""

	func _get_drag_data(_at: Vector2) -> Variant:
		var ghost := TextureRect.new()
		ghost.texture = icon
		ghost.modulate.a = 0.7
		set_drag_preview(ghost)
		return {"folder": adventurer_id, "section": section}


## A shelf's row of folders: a folder dropped on it goes where it was let go.
class ShelfRow:
	extends HBoxContainer
	var section: String = ""
	var shelf: Control

	func _can_drop_data(_at: Vector2, data: Variant) -> bool:
		return data is Dictionary and (data as Dictionary).get("section", "") == section

	func _drop_data(at: Vector2, data: Variant) -> void:
		shelf.call("drop_folder", section, str((data as Dictionary)["folder"]), at.x)


## Where each shelf's order lives. Main sets it.
var layout: Layout = Layout.new()

var _rows: Dictionary = {}
var _counts: Dictionary = {}
var _overlay: Control
var _rows_shown: Array[Dictionary] = []
var _drawer: Button
var _drawer_stamps: Control
## The books in the drawer, the cash box and the pouch, by their node names.
var tracking_book: DeskObject
var day_book: DeskObject
var armoury: DeskObject
var desk_budget: DeskObject
var purse: DeskObject
## The crib book, or null in a campaign that began without the tutorial.
var crib_book: DeskObject
var crate: DeskObject
## The stored loot, the floor and the stockroom's reagents.
var _drawer_things: Control
var _drawer_room: Button
var _floor_things: Control
var _stock: Control
## The crib book is smaller than the ledgers.
const CRIB_BOOK := Vector2i(26, 36)


func _init() -> void:
	super()
	name = "Shelf"
	back_to = "desk"
	back_move = "tilt_up"
	# A taller window shows more of the desk's underside above.
	var above := ColorRect.new()
	above.color = P.WOOD_3
	above.position = Vector2(0, -Picture.EXTRA_TOP)
	above.size = Vector2(Picture.BASE.x, Picture.EXTRA_TOP)
	above.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(above)
	var back := TextureRect.new()
	back.texture = ShelfArt.cupboard(Picture.GRID.x, Picture.GRID.y)
	back.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	back.stretch_mode = TextureRect.STRETCH_SCALE
	back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	back.size = Picture.BASE
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)

	for section: String in SECTIONS:
		var top: float = SHELF_TOPS[section]
		var plate := UiKit.label("", UiKit.TEXT, 14)
		plate.name = "Title_%s" % section
		plate.add_theme_font_override("font", UiKit.bold_font())
		plate.position = Vector2(ROW_X, top)
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(plate)
		_counts[section] = plate
		var board := TextureRect.new()
		board.texture = ShelfArt.shelf_board(int(ROW_WIDTH / S) + 4)
		board.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		board.position = Vector2(ROW_X - 6, top + PLATE + FOLDER_SIZE.y * S + 2)
		board.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(board)
		# The folders stand in a row; more than fit stand closer (UXD-7).
		var scroll := Control.new()
		scroll.name = "Shelf_%s" % section
		scroll.position = Vector2(ROW_X, top + PLATE)
		scroll.size = Vector2(ROW_WIDTH, ROW_HEIGHT - PLATE)
		scroll.mouse_filter = Control.MOUSE_FILTER_PASS
		add_child(scroll)
		var row := ShelfRow.new()
		row.name = "Row_%s" % section
		row.section = section
		row.shelf = self
		row.add_theme_constant_override("separation", int(GAP))
		row.custom_minimum_size = Vector2(ROW_WIDTH, FOLDER_SIZE.y * S)
		scroll.add_child(row)
		_rows[section] = row

	_drawer = Button.new()
	_drawer.name = "Drawer"
	_drawer.icon = ShelfArt.drawer(140, 22)
	_drawer.flat = true
	_drawer.focus_mode = Control.FOCUS_NONE
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		_drawer.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_drawer.position = STAMP_DRAWER_AT
	_drawer.tooltip_text = "The stamp drawer"
	_drawer.pressed.connect(func() -> void: open_drawer(not _drawer_stamps.visible))
	add_child(_drawer)
	# The drawer pulled out: the two stamps lying in it, to pick up.
	_drawer_stamps = Control.new()
	_drawer_stamps.name = "DrawerStamps"
	_drawer_stamps.position = STAMP_DRAWER_AT + Vector2(10, -114)
	_drawer_stamps.size = Vector2(400, 108)
	_drawer_stamps.visible = false
	add_child(_drawer_stamps)
	var tray := Panel.new()
	var inside := StyleBoxFlat.new()
	inside.bg_color = Color(0.16, 0.10, 0.07)
	inside.border_color = Color(0.45, 0.30, 0.18)
	inside.set_border_width_all(3)
	tray.add_theme_stylebox_override("panel", inside)
	tray.size = _drawer_stamps.size
	tray.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drawer_stamps.add_child(tray)
	var x := 40.0
	for kind: String in ["missing", "deceased"]:
		var stamp := Button.new()
		stamp.name = "Stamp_%s" % kind
		stamp.icon = DeskArt.stamp(kind)
		stamp.text = kind.to_upper()
		stamp.flat = true
		stamp.focus_mode = Control.FOCUS_NONE
		stamp.add_theme_color_override("font_color", UiKit.TEXT)
		stamp.add_theme_color_override("font_hover_color", UiKit.TEXT)
		stamp.add_theme_font_override("font", UiKit.bold_font())
		stamp.add_theme_font_size_override("font_size", UiKit.fs(13))
		stamp.tooltip_text = "The %s stamp" % kind.capitalize()
		stamp.position = Vector2(x, 12)
		stamp.pressed.connect(func() -> void: drawer_stamp_chosen.emit(kind))
		_drawer_stamps.add_child(stamp)
		x += 180.0

	_build_drawer()
	_build_kits()
	_overlay = Control.new()
	_overlay.name = "Sliding"
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay)


## The drawer of books, the cash box and the coin pouch (UXD-3, UXD-4):
## pictures to click. None shows a figure until it is opened.
func _build_drawer() -> void:
	var box := Panel.new()
	box.name = "BookDrawer"
	var inside := StyleBoxFlat.new()
	inside.bg_color = Color(0.16, 0.10, 0.07)
	inside.border_color = Color(0.45, 0.30, 0.18)
	inside.set_border_width_all(6)
	box.add_theme_stylebox_override("panel", inside)
	box.position = BOOKS_AT - Vector2(30, 30)
	box.size = Vector2(_drawer_wide(), BOOK.y * S + 60)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	tracking_book = _book("TrackingBook", 0, "red", "The tracking book")
	tracking_book.pressed.connect(func() -> void: tracking_pressed.emit())
	day_book = _book("DayBook", 1, "blue", "The day book")
	day_book.pressed.connect(func() -> void: day_book_pressed.emit())
	armoury = _book("Armoury", 2, "green", "The stock ledger")
	armoury.pressed.connect(func() -> void: armoury_pressed.emit())
	# The stored loot, after the books: the room in the drawer takes a thing
	# put down on it.
	_drawer_room = Button.new()
	_drawer_room.name = "DrawerLoot"
	_drawer_room.flat = true
	_drawer_room.focus_mode = Control.FOCUS_NONE
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		_drawer_room.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_drawer_room.tooltip_text = "The drawer: loot kept here"
	_drawer_room.size = Vector2(LOOT_WIDE, BOOK.y * S)
	_drawer_room.pressed.connect(func() -> void: drawer_pressed.emit())
	add_child(_drawer_room)
	_drawer_things = Control.new()
	_drawer_things.name = "DrawerThings"
	_drawer_things.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_drawer_things)
	_place_loot()
	crate = DeskObject.new("Crate", CRATE_AT, Vector2(18, 16) * S)
	crate.set_picture(DeskArt.crate(false))
	crate.tooltip_text = UiKit.tip("The crate")
	crate.pressed.connect(func() -> void: crate_pressed.emit())
	add_child(crate)
	_floor_things = Control.new()
	_floor_things.name = "FloorThings"
	_floor_things.position = FLOOR.position
	_floor_things.size = FLOOR.size
	_floor_things.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_floor_things)
	desk_budget = DeskObject.new("DeskBudget", CASH_BOX_AT, Vector2(60, 36) * S)
	desk_budget.set_picture(DeskArt.cash_box(60, 36))
	desk_budget.tooltip_text = "The cash box"
	desk_budget.pressed.connect(func() -> void: cash_box_pressed.emit())
	add_child(desk_budget)
	purse = DeskObject.new("Purse", POUCH_AT, Vector2(56, 34) * S)
	purse.set_picture(DeskArt.pouch(56, 34))
	purse.tooltip_text = "The coin pouch"
	purse.pressed.connect(func() -> void: purse_pressed.emit())
	add_child(purse)


## Puts the outgoing clerk's crib book in the drawer, or takes it out: a
## small worn book with a ribbon, standing after the ledgers.
func show_crib_book(on: bool) -> void:
	if on == (crib_book != null):
		return
	if not on:
		crib_book.queue_free()
		crib_book = null
		_fit_drawer()
		return
	crib_book = DeskObject.new("CribBook", BOOKS_AT + Vector2(_crib_x(), (BOOK.y - CRIB_BOOK.y) * S),
		Vector2(CRIB_BOOK) * S)
	crib_book.set_picture(DeskArt.book(CRIB_BOOK.x, CRIB_BOOK.y, "worn", true))
	crib_book.tooltip_text = UiKit.tip("The crib book")
	crib_book.pressed.connect(func() -> void: crib_book_pressed.emit())
	add_child(crib_book)
	_fit_drawer()


## How many full-sized books stand in the drawer: the three ledgers. The
## Bestiary and the Book of Perils stand in bookends on the desk (DS3).
func _books_across() -> int:
	return 3


## The drawer is as wide as the books standing in it and the room for the
## stored loot after them; the crib book stands after the ledgers.
func _fit_drawer() -> void:
	(get_node("BookDrawer") as Control).size.x = _drawer_wide()
	if crib_book != null:
		crib_book.position.x = BOOKS_AT.x + _crib_x()
	_place_loot()


## From the drawer's left edge to its right: 30 pixels of wood each side of
## the books, the crib book after them when it is there, and the loot.
func _drawer_wide() -> float:
	return _books_wide() + LOOT_WIDE + 24.0


func _books_wide() -> float:
	var wide := (_books_across() - 1) * BOOK_STEP + BOOK.x * S + 60.0
	if crib_book != null:
		wide += CRIB_BOOK.x * S + 24.0
	return wide


## The stored loot's room starts after the books.
func _place_loot() -> void:
	if _drawer_room == null:
		return
	_drawer_room.position = BOOKS_AT + Vector2(_books_wide() - 30.0, 0)
	_drawer_things.position = _drawer_room.position


## Where the crib book stands, from the first book's left edge.
func _crib_x() -> float:
	return (_books_across() - 1) * BOOK_STEP + BOOK.x * S + 36.0


func _book(node_name: String, place: int, cover: String, tip: String) -> DeskObject:
	var book := DeskObject.new(node_name, BOOKS_AT + Vector2(place * BOOK_STEP, 0), Vector2(BOOK) * S)
	book.set_picture(DeskArt.book(BOOK.x, BOOK.y, cover, false))
	book.tooltip_text = UiKit.tip(tip)
	add_child(book)
	return book


## The tracking book wears a red ribbon while any party is overdue or
## missing. Nothing else here shows what it holds until it is opened.
func show_view(view: Dictionary) -> void:
	var worried := (view["tracking"] as Array).any(func(row: Dictionary) -> bool: return str(row["status"]) in ["Overdue", "Missing"])
	tracking_book.set_picture(DeskArt.book(BOOK.x, BOOK.y, "red", worried))


## The kits' shelf (DR-38): the reading kit, the book of enchantments and the
## alchemy kit, shut. They are drawn here; the lever on the desk raises them
## (DS5).
func _build_kits() -> void:
	var plates := {"kits": [KITS_TOP, "The kits"], "stock": [STOCK_TOPS[0], "The stockroom"]}
	for which: String in plates:
		var plate := UiKit.label(str(plates[which][1]), UiKit.TEXT, 14)
		plate.name = "Title_%s" % which
		plate.add_theme_font_override("font", UiKit.bold_font())
		plate.position = Vector2(SIDE_X, float(plates[which][0]))
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(plate)
	for top: float in [KITS_TOP] + STOCK_TOPS:
		var board := TextureRect.new()
		board.texture = ShelfArt.shelf_board(int(SIDE_WIDTH / S) + 4)
		board.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		board.position = Vector2(SIDE_X - 6, top + PLATE + FOLDER_SIZE.y * S + 2)
		board.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(board)
	var shelf_line := KITS_TOP + PLATE + FOLDER_SIZE.y * S + 2
	var x := SIDE_X + 12.0
	for kit: Array in [["ReadingKit", DeskArt.kit_case(KIT_ART.x, KIT_ART.y, "reading"), KIT_ART, "The reading kit"],
			["EnchantmentsBook", DeskArt.standing_book(24, 42, "enchantments"), Vector2i(24, 42), "The book of enchantments"],
			["AlchemyKit", DeskArt.kit_case(KIT_ART.x, KIT_ART.y, "alchemy"), KIT_ART, "The alchemy kit"]]:
		var art: Vector2i = kit[2]
		var picture := TextureRect.new()
		picture.name = str(kit[0])
		picture.texture = kit[1]
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		picture.position = Vector2(x, shelf_line - art.y * S)
		picture.tooltip_text = UiKit.tip(str(kit[3]))
		picture.mouse_filter = Control.MOUSE_FILTER_PASS
		add_child(picture)
		x += art.x * S + 24.0
	_stock = Control.new()
	_stock.name = "Stockroom"
	_stock.position = Vector2(SIDE_X + 12.0, 0)
	_stock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stock)


## What lies under the desk, from the stock ledger's rows (and the clerk's
## own things): the loot stored in the drawer and what fell on the floor,
## as the layout record's `desk` keeps them; the reagents in store on the
## stockroom shelf; and the crate, full while anything lies at the desk or
## on the counter outside the drawer.
func show_things(rows: Array, held: Array = []) -> void:
	UiKit.clear(_drawer_things)
	UiKit.clear(_floor_things)
	UiKit.clear(_stock)
	var stored: Array = []
	var fallen: Array = []
	var loose := false
	var reagents := {}
	for row: Dictionary in rows:
		if not row["in_store"]:
			continue
		if str(row.get("kind", "")) == "reagent" and not str(row["room"]) in ["desk", "counter"]:
			var item := str(row["item"])
			if not reagents.has(item):
				reagents[item] = []
			(reagents[item] as Array).append(row)
		if not str(row["room"]) in ["desk", "counter"]:
			continue
		var under := str((layout.desk.get("item:%d" % int(row["uid"]), {}) as Dictionary).get("under", ""))
		if under == "drawer":
			stored.append(row)
		else:
			loose = true
			if under == "floor":
				fallen.append(row)
	crate.set_picture(DeskArt.crate(loose))
	var down := ceili(stored.size() / float(LOOT_ACROSS))
	var step_y := minf(THING.y + 6.0, (BOOK.y * S - THING.y) / maxf(1.0, down - 1.0))
	for i: int in range(stored.size()):
		var thing := _thing(stored[i], "DrawerThing_%d", held)
		thing.position = Vector2(12.0 + (i % LOOT_ACROSS) * LOOT_STEP, roundf(floori(i / float(LOOT_ACROSS)) * step_y))
		var uid := int(stored[i]["uid"])
		thing.pressed.connect(func() -> void: drawer_thing_clicked.emit(uid))
		_drawer_things.add_child(thing)
	var floor_step := minf(THING.x + 24.0, (FLOOR.size.x - THING.x) / maxf(1.0, fallen.size() - 1.0))
	for i: int in range(fallen.size()):
		var thing := _thing(fallen[i], "FloorThing_%d", held)
		thing.position = Vector2(roundf(i * floor_step), 6.0)
		var uid := int(fallen[i]["uid"])
		thing.pressed.connect(func() -> void: floor_thing_clicked.emit(uid))
		_floor_things.add_child(thing)
	# One picture for each reagent in store, its jars piled behind it.
	var items: Array = reagents.keys()
	items.sort()
	var across := floori(SIDE_WIDTH / (THING.x + 12.0))
	for i: int in range(items.size()):
		var kept: Array = reagents[items[i]]
		var row_top: float = STOCK_TOPS[mini(floori(i / float(across)), STOCK_TOPS.size() - 1)]
		var at := Vector2((i % across) * (THING.x + 12.0), row_top + PLATE + FOLDER_SIZE.y * S + 2.0 - THING.y)
		for jar: int in range(mini(kept.size(), 3) - 1, -1, -1):
			var picture := TextureRect.new()
			picture.name = "Stock_%s_%d" % [str(items[i]).validate_node_name(), jar]
			picture.texture = ItemArt.picture(str(items[i]))
			picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			picture.position = at - Vector2(-6.0 * jar, 9.0 * jar)
			picture.mouse_filter = Control.MOUSE_FILTER_PASS if jar == 0 else Control.MOUSE_FILTER_IGNORE
			picture.tooltip_text = "%s: %d in store" % [str(kept[0]["name"]), kept.size()]
			_stock.add_child(picture)


## A thing lying under the desk, as a picture to click; its hover names it.
func _thing(row: Dictionary, pattern: String, held: Array) -> Button:
	var uid := int(row["uid"])
	var thing := Button.new()
	thing.name = pattern % uid
	thing.flat = true
	thing.focus_mode = Control.FOCUS_NONE
	thing.icon = ItemArt.picture(str(row["item"]), str(row.get("wear", "sound")))
	thing.size = THING
	thing.custom_minimum_size = THING
	thing.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for state: String in ["normal", "pressed", "focus", "hover", "hover_pressed"]:
		thing.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	thing.tooltip_text = str(row["name"]).left(40)
	if held.has(uid):
		thing.modulate = Color(0.55, 0.5, 0.45)
	return thing


## Pulls the drawer out, or pushes it shut.
func open_drawer(on: bool) -> void:
	_drawer_stamps.visible = on


func is_drawer_open() -> bool:
	return _drawer_stamps.visible


func left() -> void:
	open_drawer(false)


## Shows every file the clerk holds, each on its shelf, in the clerk's order.
func show_files(rows: Array[Dictionary]) -> void:
	_rows_shown = rows.duplicate()
	for section: String in SECTIONS:
		var row: ShelfRow = _rows[section]
		UiKit.clear(row)
		var here := rows.filter(func(r: Dictionary) -> bool: return r["section"] == section)
		var by_id := {}
		for entry: Dictionary in here:
			by_id[str(entry["id"])] = entry
		var order := layout.folder_order(section, here.map(func(r: Dictionary) -> String: return str(r["id"])))
		for id: String in order:
			var spine := _spine(by_id[id], section)
			# Its folder lies out on the desk: the place on the shelf is empty.
			if layout.desk.has("file:%s" % id):
				spine.modulate.a = 0.35
			row.add_child(spine)
		# More folders than the shelf shows stand closer, overlapping.
		var wide := FOLDER_SIZE.x * S
		var gap := GAP if order.size() < 2 else minf(GAP, floorf((ROW_WIDTH - order.size() * wide) / (order.size() - 1)))
		row.add_theme_constant_override("separation", int(gap))
		(_counts[section] as Label).text = "%s  ·  %d" % [TITLES[section], order.size()]


## The folder of a file on the shelf, or null.
func spine_for(adventurer_id: String) -> Control:
	return find_child("Folder_%s" % adventurer_id, true, false) as Control


## The ids on a shelf, left to right.
func order_of(section: String) -> Array[String]:
	var out: Array[String] = []
	for child: Node in (_rows[section] as Node).get_children():
		if child is Spine and not child.is_queued_for_deletion():
			out.append((child as Spine).adventurer_id)
	return out


## A folder let go on its shelf at x (in the row's own pixels): it goes
## before the first folder whose middle is right of x.
func drop_folder(section: String, adventurer_id: String, at_x: float) -> void:
	var index := 0
	for child: Node in (_rows[section] as Node).get_children():
		var spine := child as Spine
		if spine == null or spine.adventurer_id == adventurer_id:
			continue
		if spine.position.x + spine.size.x / 2.0 < at_x:
			index += 1
	move_folder(section, adventurer_id, index)


## Moves a folder to a place on its shelf, and keeps the order.
func move_folder(section: String, adventurer_id: String, to_index: int) -> void:
	var ids: Array = _rows_shown.filter(func(r: Dictionary) -> bool: return r["section"] == section).map(
		func(r: Dictionary) -> String: return str(r["id"]))
	layout.move_folder(section, ids, adventurer_id, to_index)
	show_files(_rows_shown)
	folder_moved.emit(section, adventurer_id, to_index)


## Slides a folder up out of its shelf, as it is pulled. Returns when done.
func pull(adventurer_id: String) -> void:
	var spine := spine_for(adventurer_id)
	if spine == null or not is_inside_tree():
		return
	var ghost := _ghost(spine)
	spine.modulate.a = 0.0
	var tween := ghost.create_tween()
	tween.tween_property(ghost, "position:y", ghost.position.y - 180.0, SLIDE_SECONDS)
	tween.parallel().tween_property(ghost, "modulate:a", 0.0, SLIDE_SECONDS)
	await tween.finished
	ghost.queue_free()
	if is_instance_valid(spine):
		spine.modulate.a = 1.0


## Plays what happened to files since the shelf was last seen, once: a new
## folder slides onto the roster from the right; one closed or brought back
## slides from its old shelf to its new one (FIL-6, FIL-7). Each change is
## {"id", "from": section or "", "to": section}.
func play_changes(changes: Array) -> void:
	if not is_inside_tree():
		return
	var tweens: Array[Tween] = []
	for change: Dictionary in changes:
		var spine := spine_for(str(change["id"]))
		if spine == null:
			continue
		var ghost := _ghost(spine)
		var end := ghost.position
		var from := str(change.get("from", ""))
		if from.is_empty():
			ghost.position.x = Picture.BASE.x
		else:
			ghost.position.y += float(SHELF_TOPS[from]) - float(SHELF_TOPS[str(change["to"])])
		spine.modulate.a = 0.0
		var tween := ghost.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tween.tween_property(ghost, "position", end, 0.6)
		tween.tween_callback(func() -> void:
			if is_instance_valid(spine):
				spine.modulate.a = 1.0
			ghost.queue_free())
		tweens.append(tween)
	for tween: Tween in tweens:
		if tween.is_valid():
			await tween.finished


## A picture of a folder over the shelves, for sliding it about.
func _ghost(spine: Control) -> TextureRect:
	var ghost := TextureRect.new()
	ghost.texture = (spine as Button).icon
	ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ghost.position = spine.get_global_rect().position - global_position
	_overlay.add_child(ghost)
	return ghost


func _spine(entry: Dictionary, section: String) -> Spine:
	var id := str(entry["id"])
	var spine := Spine.new()
	spine.name = "Folder_%s" % id
	spine.adventurer_id = id
	spine.section = section
	spine.icon = ShelfArt.folder(FOLDER_SIZE.x, FOLDER_SIZE.y, id.hash() & 3)
	spine.flat = true
	spine.focus_mode = Control.FOCUS_NONE
	spine.custom_minimum_size = Vector2(FOLDER_SIZE) * S
	spine.expand_icon = false
	spine.add_theme_constant_override("h_separation", 0)
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		spine.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	spine.tooltip_text = str(entry["name"]).left(40)
	spine.pressed.connect(func() -> void: folder_pulled.emit(id))
	# The name on the tab; the class and rank on the cover below it.
	# Each is one line that fits: printed smaller if it must be, and a name
	# too long even so is cut with a mark, never wrapped or run off the tab.
	var tab_name := _tab_name(str(entry["name"]))
	if _fit_size(tab_name, TAB_WIDE) < 0 and tab_name.contains(" "):
		tab_name = tab_name.get_slice(" ", 1)
	var name_size := absi(_fit_size(tab_name, TAB_WIDE))
	tab_name = _cut_to(tab_name, TAB_WIDE, name_size)
	var name_label := UiKit.label(tab_name, UiKit.INK, 11)
	name_label.name = "FolderName"
	name_label.add_theme_font_size_override("font_size", name_size)
	name_label.position = Vector2(9, 0)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spine.add_child(name_label)
	var cover_wide := FOLDER_SIZE.x * S - 16.0
	var class_size := absi(_fit_size(str(entry["class_on_file"]), cover_wide))
	var class_line := _cut_to(str(entry["class_on_file"]), cover_wide, class_size)
	var rank := UiKit.label("%s\n%s" % [class_line, entry["rank_on_file"] if not str(entry["rank_on_file"]).is_empty() else "unrated"],
		UiKit.STAMP_RED if entry["examined"] else UiKit.INK_FAINT, 11)
	rank.name = "FolderRank"
	rank.add_theme_font_size_override("font_size", class_size)
	rank.position = Vector2(8, 40)
	rank.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spine.add_child(rank)
	return spine


## How wide the words on a folder's tab may run.
const TAB_WIDE := 68.0
## The sizes a folder's words are printed at, largest first.
const TAB_SIZES: Array[int] = [18, 17, 16, 15]


## The largest size at which a line fits a width; if none does, the smallest,
## as a negative number.
static func _fit_size(text: String, wide: float) -> int:
	for size: int in TAB_SIZES:
		if UiKit.BODY_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= wide:
			return size
	return -TAB_SIZES[-1]


## A line cut to a width at a size, ending in a full stop where it was cut:
## the words themselves are shortened, so the label never clips them.
static func _cut_to(text: String, wide: float, size: int) -> String:
	if UiKit.BODY_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= wide:
		return text
	var out := text
	while out.length() > 1 and UiKit.BODY_FONT.get_string_size(out + ".", HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > wide:
		out = out.left(out.length() - 1)
	return out.strip_edges() + "."


## The name as it fits on a folder's tab: the first name, or a title and
## name; the full name is in the hover text.
static func _tab_name(full: String) -> String:
	var words := full.split(" ", false)
	if words.size() >= 2 and words[0] in ["Sister", "Brother", "Father", "Mother", "Sir", "Dame", "Lady", "Lord", "Master", "Old"]:
		return "%s %s" % [words[0], words[1]]
	return words[0] if not words.is_empty() else full
