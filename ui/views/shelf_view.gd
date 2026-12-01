extends "res://ui/views/view.gd"
## The shelf under the desk (FIL-1 to FIL-9), reached by tilting the view
## down from the desk (the down arrow, or File on a person). Three shelves
## hold a folder for every file the clerk keeps: On the roster, Away, and
## Closed (those gone, retired or known dead). More folders than a shelf
## shows scroll sideways with a bar (SCL-7).
##
## Clicking a folder pulls it, and the view tilts back up with the file open
## on the desk. A folder can be dragged along its shelf; the order is kept in
## the layout record, never in the simulation. The drawer at the bottom holds
## the Missing and Deceased stamps (STP-6): click it open and pick one up;
## fetching it is the confirmation. Up arrow or Esc goes back to the desk.
##
## Reads only files_view().

signal folder_pulled(adventurer_id: String)
signal folder_moved(section: String, adventurer_id: String, to_index: int)
## A stamp was picked up from the drawer: "missing" or "deceased".
signal drawer_stamp_chosen(stamp: String)

const UiKit := preload("res://ui/ui_kit.gd")
const ShelfArt := preload("res://ui/art/shelf_art.gd")
const Pixel := preload("res://ui/art/pixel.gd")
const Layout := preload("res://ui/layout.gd")
const DeskArt := preload("res://ui/art/desk_art.gd")

const SECTIONS := ["roster", "away", "closed"]
const TITLES := {"roster": "On the roster", "away": "Away", "closed": "Closed"}
## Where each shelf's row of folders sits.
const ROW_X := 24.0
const ROW_WIDTH := 1232.0
const SHELF_TOPS := {"roster": 56.0, "away": 252.0, "closed": 448.0}
const ROW_HEIGHT := 162.0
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


func _init() -> void:
	super()
	name = "Shelf"
	back_to = "desk"
	back_move = "tilt_up"
	var back := TextureRect.new()
	back.texture = ShelfArt.cupboard(427, 240)
	back.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	back.stretch_mode = TextureRect.STRETCH_SCALE
	back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	back.size = Vector2(1280, 720)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)

	var hint := UiKit.label("Click a folder to lay its file on the desk. Drag one to move it along its shelf. Up arrow or Esc: back to the desk.",
		UiKit.TEXT_FAINT, 12)
	hint.name = "ShelfHint"
	hint.position = Vector2(ROW_X, 26)
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hint)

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
		board.position = Vector2(ROW_X - 6, top + 22 + FOLDER_SIZE.y * S + 2)
		board.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(board)
		# The folders scroll sideways with a bar when there are more than show.
		var scroll := ScrollContainer.new()
		scroll.name = "Shelf_%s" % section
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.position = Vector2(ROW_X, top + 22)
		scroll.size = Vector2(ROW_WIDTH, ROW_HEIGHT - 22)
		scroll.get_h_scroll_bar().custom_minimum_size = Vector2(0, 12)
		add_child(scroll)
		var row := ShelfRow.new()
		row.name = "Row_%s" % section
		row.section = section
		row.shelf = self
		row.add_theme_constant_override("separation", 8)
		scroll.add_child(row)
		_rows[section] = row

	_drawer = Button.new()
	_drawer.name = "Drawer"
	_drawer.icon = ShelfArt.drawer(140, 22)
	_drawer.flat = true
	_drawer.focus_mode = Control.FOCUS_NONE
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		_drawer.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_drawer.position = Vector2(640 - 210, 636)
	_drawer.tooltip_text = "The drawer, where the Missing and Deceased stamps are kept."
	_drawer.pressed.connect(func() -> void: open_drawer(not _drawer_stamps.visible))
	add_child(_drawer)
	# The drawer pulled out: the two stamps lying in it, to pick up.
	_drawer_stamps = Control.new()
	_drawer_stamps.name = "DrawerStamps"
	_drawer_stamps.position = Vector2(640 - 200, 560)
	_drawer_stamps.size = Vector2(400, 72)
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
		stamp.add_theme_font_size_override("font_size", 13)
		stamp.tooltip_text = "The %s stamp. Press it on an entry in the tracking book. Fetching it is the confirmation." \
			% kind.capitalize()
		stamp.position = Vector2(x, 8)
		stamp.pressed.connect(func() -> void: drawer_stamp_chosen.emit(kind))
		_drawer_stamps.add_child(stamp)
		x += 180.0

	_overlay = Control.new()
	_overlay.name = "Sliding"
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay)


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
			row.add_child(_spine(by_id[id], section))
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
	tween.tween_property(ghost, "position:y", ghost.position.y - 120.0, SLIDE_SECONDS)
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
			ghost.position.x = 1280.0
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
	spine.tooltip_text = "%s\n%s  ·  %s%s\nClick to lay the file on the desk" % [entry["name"], entry["class_on_file"],
		entry["rank_on_file"] if not str(entry["rank_on_file"]).is_empty() else "unrated",
		", certified" if entry["examined"] else ""]
	spine.pressed.connect(func() -> void: folder_pulled.emit(id))
	# The name on the tab; the class and rank on the cover below it.
	var name_label := UiKit.label(_tab_name(str(entry["name"])), UiKit.INK, 11)
	name_label.name = "FolderName"
	name_label.position = Vector2(9, 3)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spine.add_child(name_label)
	var rank := UiKit.wrapped("%s\n%s" % [entry["class_on_file"], entry["rank_on_file"] if not str(entry["rank_on_file"]).is_empty() else "unrated"],
		UiKit.STAMP_RED if entry["examined"] else UiKit.INK_FAINT, 11)
	rank.name = "FolderRank"
	rank.position = Vector2(8, 40)
	rank.custom_minimum_size.x = FOLDER_SIZE.x * S - 16
	rank.size.x = FOLDER_SIZE.x * S - 16
	rank.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spine.add_child(rank)
	return spine


## The name as it fits on a folder's tab: the first name, or a title and
## name; the full name is in the hover text.
static func _tab_name(full: String) -> String:
	var words := full.split(" ", false)
	if words.size() >= 2 and words[0] in ["Sister", "Brother", "Father", "Mother", "Sir", "Dame", "Lady", "Lord", "Master", "Old"]:
		return "%s %s" % [words[0], words[1]]
	return words[0] if not words.is_empty() else full
