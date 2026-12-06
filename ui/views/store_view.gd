extends "res://ui/views/room_view.gd"
## A store (L6; ARM-1 to ARM-6, ROM-6, ROM-7): the Armoury or the Cellar,
## built on the room view. Its furniture gives **spots** (shelves, a weapon
## rack, pegs and a table in the Armoury; barrels, crates, hooks and a bench
## in the Cellar), each with a fixed number of slots holding one thing.
##
## - Everything the guild keeps in the room lies in a slot. Click a thing to
##   pick it up; click an empty slot to put down what is in hand; or drag a
##   thing from slot to slot (ARM-3). Nothing has a required place.
## - A thing with no place yet takes the first free slot, spot by spot: the
##   same every time, never a random draw. Its place is kept in the layout.
## - Each spot has a brass plate; click it to write on it, up to 24
##   characters (ARM-4).
## - Something lent out, or carried off, leaves a faint outline in its slot
##   until something else is put there (ARM-5).
## - Hovering over a thing shows what the stock ledger says of it (ARM-6).
## - More things than slots: the store gains bays, reached with a bar at
##   the side (SCL-7). There is always a free slot.
## - Carrying the crate, "Put the rest on the table" empties it (CAR-8).
##
## The view reads the simulation's armoury rows and the layout, and says what
## was clicked; Main does the carrying and calls move_item().

signal thing_clicked(uid: int)
signal slot_clicked(spot: String, slot: int)
signal thing_dropped(uid: int, spot: String, slot: int)
signal label_changed(spot: String, text: String)
signal put_rest_pressed

const Blank := preload("res://ui/paper/blank.gd")
const RoomArt := preload("res://ui/art/room_art.gd")
const ItemArt := preload("res://ui/art/item_art.gd")
const Layout := preload("res://ui/layout.gd")

## A slot's step and a thing's picture, in screen pixels.
const STEP := 84.0
const ICON := 72.0
## Every store's spots, in the order things are put away by default. "table"
## names the spot the rest of a crate goes on.
const STORES := {
	"armoury": {"title": "Armoury", "table": "table", "spots": [
		{"id": "shelf_1", "kind": "shelf", "at": Vector2(90, 165), "cols": 7, "rows": 1},
		{"id": "shelf_2", "kind": "shelf", "at": Vector2(90, 330), "cols": 7, "rows": 1},
		{"id": "shelf_3", "kind": "shelf", "at": Vector2(90, 495), "cols": 7, "rows": 1},
		{"id": "rack", "kind": "rack", "at": Vector2(810, 165), "cols": 5, "rows": 2},
		{"id": "pegs", "kind": "pegs", "at": Vector2(1320, 165), "cols": 4, "rows": 1},
		{"id": "table", "kind": "table", "at": Vector2(810, 600), "cols": 9, "rows": 2},
	]},
	"cellar": {"title": "Cellar", "table": "bench", "spots": [
		{"id": "barrels", "kind": "barrels", "at": Vector2(90, 195), "cols": 5, "rows": 1},
		{"id": "crates", "kind": "crates", "at": Vector2(90, 435), "cols": 6, "rows": 2},
		{"id": "hooks", "kind": "hooks", "at": Vector2(780, 165), "cols": 8, "rows": 1},
		{"id": "bench", "kind": "bench", "at": Vector2(780, 600), "cols": 9, "rows": 2},
	]},
}
const BAY_BAR := Rect2(1758, 165, 132, 450)

var layout: Layout = Layout.new()
## The bay on show, from 0.
var bay: int = 0

var _spots: Array[Dictionary] = []
var _rows: Dictionary = {}
## Uid -> {spot, slot}: where each thing here lies, and each outline.
var _here: Dictionary = {}
var _outlines: Dictionary = {}
var _held: Array = []
var _bays: int = 1
var _crate_count: int = 0
var _slot_layer: Control
var _thing_layer: Control
var _plate_layer: Control
var _bay_bar: VBoxContainer
var _put_rest: Button
var _drag: Dictionary = {}
var _ghost: TextureRect


func _init(store: String = "armoury") -> void:
	_spots = spots_of(store)
	super(store, RoomArt.store(store, _spots), str(STORES[store]["title"]))
	# The Cellar is where the E exam is held, so walking in looks in; the
	# Armoury is only a store.
	looks = store == "cellar"
	_slot_layer = _layer("Slots")
	_thing_layer = _layer("Things")
	_plate_layer = _layer("Plates")
	_bay_bar = UiKit.vbox(4)
	_bay_bar.name = "BayBar"
	_bay_bar.position = BAY_BAR.position
	_bay_bar.custom_minimum_size = Vector2(BAY_BAR.size.x, 0)
	_bay_bar.visible = false
	add_child(_bay_bar)
	_put_rest = UiKit.button("Put the rest on the table", "PutRest")
	_put_rest.position = Vector2(810, 840)
	_put_rest.visible = false
	_put_rest.pressed.connect(func() -> void: put_rest_pressed.emit())
	add_child(_put_rest)
	_ghost = TextureRect.new()
	_ghost.name = "DragGhost"
	_ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ghost.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ghost.size = Vector2(ICON, ICON)
	_ghost.modulate.a = 0.8
	_ghost.visible = false
	add_child(_ghost)
	# An exam held here (the Cellar's E exam) lies over the stores (ROM-6).
	move_child(_overlay, get_child_count() - 1)
	move_child(_ghost, get_child_count() - 1)


func _layer(layer_name: String) -> Control:
	var layer := Control.new()
	layer.name = layer_name
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layer)
	return layer


## A store's spots, each {"id", "key" ("<store>:<id>"), "kind", "rect",
## "count"}: the slots one bay of it holds.
static func spots_of(store: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for spot: Dictionary in STORES[store]["spots"]:
		var cols := int(spot["cols"])
		var rows := int(spot["rows"])
		out.append({"id": str(spot["id"]), "key": "%s:%s" % [store, spot["id"]], "kind": str(spot["kind"]),
			"rect": Rect2(spot["at"], Vector2(cols * STEP, rows * STEP)), "count": cols * rows, "cols": cols})
	return out


## The spot a crate's rest goes on: the table, or the Cellar's bench.
func table_spot() -> String:
	return "%s:%s" % [room_id, STORES[room_id]["table"]]


func per_bay() -> int:
	var total := 0
	for spot: Dictionary in _spots:
		total += int(spot["count"])
	return total


func bays() -> int:
	return _bays


## Shows what the store holds, from the simulation's armoury rows: things
## lying here in their slots, outlines where things lent or carried off were
## kept. `held` are uids in the clerk's hands, shown lifted.
func show_store(rows: Array, held: Array = []) -> void:
	_rows.clear()
	for row: Dictionary in rows:
		_rows[int(row["uid"])] = row
	_held = held.duplicate()
	arrange()
	bay = clampi(bay, 0, _bays - 1)
	_draw()


## Works out where everything lies: each thing kept here in its place, or
## the first free slot; outlines where things away were kept. New places
## are written to the layout.
func arrange() -> void:
	_here.clear()
	_outlines.clear()
	var taken := {}
	var waiting: Array[int] = []
	var uids: Array = _rows.keys()
	uids.sort()
	for uid: int in uids:
		var row: Dictionary = _rows[uid]
		var place := layout.item_place(uid)
		var ours := not place.is_empty() and str(place["spot"]).begins_with(room_id + ":") \
			and not _spot(str(place["spot"])).is_empty()
		if _is_here(row):
			if ours and not taken.has(_key(place)):
				_here[uid] = place
				taken[_key(place)] = uid
			else:
				waiting.append(uid)
	# Outlines keep their slots, unless a thing here already took them.
	for uid: int in uids:
		var row: Dictionary = _rows[uid]
		var place := layout.item_place(uid)
		if _is_here(row) or bool(row.get("lost", false)) or str(row.get("status", "")).begins_with("Lost"):
			continue
		if not place.is_empty() and str(place["spot"]).begins_with(room_id + ":") and not taken.has(_key(place)):
			_outlines[uid] = place
			taken[_key(place)] = uid
	for uid: int in waiting:
		var free := _first_free(taken)
		_here[uid] = free
		taken[_key(free)] = uid
		layout.place_item(uid, str(free["spot"]), int(free["slot"]))
	var used := 0
	for place: Dictionary in _here.values() + _outlines.values():
		used = maxi(used, _bay_of(place) + 1)
	_bays = maxi(1, used)
	if taken.size() >= _bays * per_bay():
		_bays += 1


func _is_here(row: Dictionary) -> bool:
	return bool(row.get("in_store", false)) and str(row.get("room", "")) == room_id


func _key(place: Dictionary) -> String:
	return "%s#%d" % [place["spot"], int(place["slot"])]


func _spot(key: String) -> Dictionary:
	for spot: Dictionary in _spots:
		if str(spot["key"]) == key:
			return spot
	return {}


func _bay_of(place: Dictionary) -> int:
	var spot := _spot(str(place["spot"]))
	return int(place["slot"]) / maxi(1, int(spot.get("count", 1)))


## The first slot nobody has: spot by spot, bay by bay.
func _first_free(taken: Dictionary) -> Dictionary:
	var b := 0
	while true:
		for spot: Dictionary in _spots:
			for local: int in range(int(spot["count"])):
				var place := {"spot": str(spot["key"]), "slot": b * int(spot["count"]) + local}
				if not taken.has(_key(place)):
					return place
		b += 1
	return {}


## Where a thing lies here, {spot, slot}, or {}.
func place_of(uid: int) -> Dictionary:
	return _here.get(uid, {})


func outline_of(uid: int) -> Dictionary:
	return _outlines.get(uid, {})


## The thing lying in a slot here, or -1.
func thing_at(spot: String, slot: int) -> int:
	for uid: int in _here:
		if str(_here[uid]["spot"]) == spot and int(_here[uid]["slot"]) == slot:
			return uid
	return -1


## Whether a slot is free to put something in: nothing here, and no outline
## of something away, unless `over_outline`.
func is_free(spot: String, slot: int, over_outline: bool = true) -> bool:
	if thing_at(spot, slot) >= 0:
		return false
	if over_outline:
		return true
	for uid: int in _outlines:
		if str(_outlines[uid]["spot"]) == spot and int(_outlines[uid]["slot"]) == slot:
			return false
	return true


## The first empty slot on the bay shown, as the button to click, with no
## outline of something away in it; null if every one is taken.
func free_cell() -> Control:
	for spot: Dictionary in _spots:
		for local: int in range(int(spot["count"])):
			var slot := bay * int(spot["count"]) + local
			if is_free(str(spot["key"]), slot, false):
				return _slot_layer.get_node_or_null(NodePath("Slot_%s_%d" % [spot["id"], slot])) as Control
	return null


## The first free slot on a spot (on any bay), for the rest of a crate.
func free_slot_on(spot: String) -> int:
	if _spot(spot).is_empty():
		return -1
	var slot := 0
	while not is_free(spot, slot, false):
		slot += 1
	return slot


## A slot's place on screen, on the bay it belongs to.
func slot_rect(spot: String, slot: int) -> Rect2:
	var found := _spot(spot)
	if found.is_empty():
		return Rect2()
	var local := slot % int(found["count"])
	var cols := int(found["cols"])
	var corner: Vector2 = (found["rect"] as Rect2).position + Vector2((local % cols) * STEP, (local / cols) * STEP)
	return Rect2(corner, Vector2(STEP, STEP))


## The slot under a point on screen, on the bay on show: {spot, slot} or {}.
func slot_at(point: Vector2) -> Dictionary:
	var local_point := point - global_position
	for spot: Dictionary in _spots:
		var rect: Rect2 = spot["rect"]
		if rect.has_point(local_point):
			var cell := ((local_point - rect.position) / STEP).floor()
			var local := int(cell.y) * int(spot["cols"]) + int(cell.x)
			return {"spot": str(spot["key"]), "slot": bay * int(spot["count"]) + local}
	return {}


func show_bay(index: int) -> void:
	bay = clampi(index, 0, _bays - 1)
	_draw()


## Shows the crate's count, and the button that empties it (CAR-8).
func set_crate(count: int) -> void:
	_crate_count = count
	_put_rest.visible = count > 0
	_put_rest.text = "Put the rest on the %s (%d)" % ["bench" if room_id == "cellar" else "table", count]


func _draw() -> void:
	UiKit.clear(_slot_layer)
	UiKit.clear(_thing_layer)
	UiKit.clear(_plate_layer)
	for spot: Dictionary in _spots:
		for local: int in range(int(spot["count"])):
			var slot := bay * int(spot["count"]) + local
			var cell := Button.new()
			cell.name = "Slot_%s_%d" % [spot["id"], slot]
			cell.flat = true
			cell.focus_mode = Control.FOCUS_NONE
			var frame := StyleBoxFlat.new()
			frame.bg_color = Color(0, 0, 0, 0.1)
			frame.border_color = Color(0.1, 0.07, 0.05, 0.38)
			frame.set_border_width_all(1)
			frame.set_corner_radius_all(3)
			for state: String in ["normal", "pressed", "focus"]:
				cell.add_theme_stylebox_override(state, frame)
			var lit := frame.duplicate() as StyleBoxFlat
			lit.bg_color = Color(1, 0.9, 0.6, 0.18)
			cell.add_theme_stylebox_override("hover", lit)
			var rect := slot_rect(str(spot["key"]), slot)
			cell.position = rect.position + Vector2(2, 2)
			cell.size = rect.size - Vector2(4, 4)
			cell.pressed.connect(func() -> void: slot_clicked.emit(str(spot["key"]), slot))
			_slot_layer.add_child(cell)
		_plate_layer.add_child(_plate(spot))
	for uid: int in _outlines:
		var place: Dictionary = _outlines[uid]
		if _bay_of(place) != bay:
			continue
		var row: Dictionary = _rows[uid]
		var ghost := _picture(row, "Outline_%d" % uid, str(place["spot"]), int(place["slot"]))
		ghost.modulate = Color(0.1, 0.07, 0.05, 0.28)
		ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ghost.tooltip_text = UiKit.tip("Where %s was kept" % row["name"])
		_thing_layer.add_child(ghost)
	for uid: int in _here:
		var place: Dictionary = _here[uid]
		if _bay_of(place) != bay:
			continue
		var row: Dictionary = _rows[uid]
		var thing := _picture(row, "Thing_%d" % uid, str(place["spot"]), int(place["slot"]))
		thing.tooltip_text = UiKit.tip(ledger_line(row))
		thing.mouse_filter = Control.MOUSE_FILTER_STOP
		if _held.has(uid):
			thing.modulate.a = 0.35
		thing.gui_input.connect(_on_thing_input.bind(uid))
		_thing_layer.add_child(thing)
	UiKit.clear(_bay_bar)
	_bay_bar.visible = _bays > 1
	if _bays > 1:
		_bay_bar.add_child(UiKit.label("Bays", UiKit.TEXT, 14))
		for b: int in range(_bays):
			var pick := UiKit.button("Bay %d" % (b + 1), "Bay_%d" % (b + 1))
			pick.disabled = b == bay
			pick.pressed.connect(show_bay.bind(b))
			_bay_bar.add_child(pick)


func _picture(row: Dictionary, node_name: String, spot: String, slot: int) -> TextureRect:
	var picture := TextureRect.new()
	picture.name = node_name
	picture.texture = ItemArt.picture(str(row["item"]), str(row.get("wear", "sound")))
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.size = Vector2(ICON, ICON)
	picture.position = slot_rect(spot, slot).position + Vector2((STEP - ICON) / 2.0, (STEP - ICON) / 2.0)
	return picture


## What the stock ledger says of a thing, for hovering (ARM-6).
static func ledger_line(row: Dictionary) -> String:
	var lines: Array[String] = []
	var named := str(row["name"])
	if str(row.get("wear", "sound")) != "sound":
		named += " (%s)" % row["wear"]
	lines.append(named)
	lines.append("%s  ·  %s" % [UiKit.item_kind_text(str(row["kind"])), row.get("category", "")])
	lines.append(str(row.get("status", "")))
	if not str(row.get("description", "")).is_empty():
		lines.append(str(row["description"]))
	# Magic (R7): what it does, once Mirabel has appraised it.
	if row.has("does"):
		lines.append(str(row["does"]))
	elif bool(row.get("appraised", false)):
		lines.append("Appraised: nothing in it but what you see.")
	return "\n".join(PackedStringArray(lines))


## A spot's brass plate: its label, or blank; a click writes on it.
func _plate(spot: Dictionary) -> Control:
	var rect: Rect2 = spot["rect"]
	var key := str(spot["key"])
	var holder := Control.new()
	holder.name = "PlateHolder_%s" % spot["id"]
	holder.position = Vector2(rect.position.x, rect.end.y + 4)
	holder.size = Vector2(minf(rect.size.x, 300.0), 33)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var words := layout.label_of(key)
	var plate := Button.new()
	plate.name = "Plate_%s" % spot["id"]
	plate.text = words if not words.is_empty() else "· · ·"
	plate.tooltip_text = "A brass plate. Click to write on it."
	plate.focus_mode = Control.FOCUS_NONE
	plate.add_theme_font_size_override("font_size", UiKit.fs(12))
	var brass := StyleBoxFlat.new()
	brass.bg_color = Color("c8902e")
	brass.border_color = Color("8a5f1c")
	brass.set_border_width_all(1)
	brass.set_corner_radius_all(2)
	brass.content_margin_left = 6
	brass.content_margin_right = 6
	brass.content_margin_top = 0
	brass.content_margin_bottom = 0
	for state: String in ["normal", "hover", "pressed", "focus"]:
		plate.add_theme_stylebox_override(state, brass)
	plate.add_theme_color_override("font_color", Color("2a2118"))
	plate.add_theme_color_override("font_hover_color", Color("1e140e"))
	plate.size = Vector2(0, 33)
	plate.reset_size()
	# The plate is written on as any printed line is: no text box (UXD-7).
	var edit := Blank.new("PlateEdit_%s" % spot["id"], Layout.LABEL_LENGTH)
	edit.text = words
	edit.placeholder_text = "Label"
	edit.backing = Color("e9dcb8")
	edit.visible = false
	edit.size = Vector2(300, Blank.LINE_HEIGHT)
	var done := func() -> void:
		if not edit.visible:
			return
		edit.visible = false
		label_changed.emit(key, edit.text)
	edit.text_submitted.connect(func(_text: String) -> void: done.call())
	plate.pressed.connect(func() -> void:
		plate.visible = false
		edit.visible = true
		edit.start.call_deferred())
	holder.add_child(plate)
	holder.add_child(edit)
	return holder


func _on_thing_input(event: InputEvent, uid: int) -> void:
	var button := event as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		if button.pressed:
			_drag = {"uid": uid, "from": button.global_position, "moved": false}
		elif not _drag.is_empty():
			var was := _drag
			_drag = {}
			_ghost.visible = false
			if bool(was["moved"]):
				var target := slot_at(button.global_position)
				if not target.is_empty():
					thing_dropped.emit(uid, str(target["spot"]), int(target["slot"]))
			else:
				thing_clicked.emit(uid)
		accept_event()
		return
	var motion := event as InputEventMouseMotion
	if motion != null and not _drag.is_empty():
		if (motion.global_position - (_drag["from"] as Vector2)).length() > 6.0:
			_drag["moved"] = true
			var row: Dictionary = _rows.get(uid, {})
			if not row.is_empty():
				_ghost.texture = ItemArt.picture(str(row["item"]), str(row.get("wear", "sound")))
			_ghost.visible = true
			_ghost.position = motion.global_position - global_position - Vector2(ICON, ICON) / 2.0
		accept_event()
