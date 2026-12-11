extends "res://ui/paper/paper.gd"
## The clerk's map, rolled out on the desk from the drawer (regional map M4;
## MAP-4, MAP-9): the whole map as the clerk knows it, drawn as the dispatch
## form draws it, with the layers the clerk can tick off to read it: the
## terrain, the ways, the lie of the land, the trips in pencil, the jobs on
## the board, the parties away where they should be, and what the clerk has
## heard of the plot, the desk's guess at the danger, and the clerk's own
## notes. A click on the map picks a cell; the line under it writes the
## clerk's note there, or rubs it out (note_written). It shows
## MapNotes.view and asks the game nothing.

signal note_written(cell: Vector2i, text: String)
## A marker by the cell picked was raised a level or struck (MRK-4, MRK-5).
signal marker_marked(marker_id: int, how: String)

const MapView := preload("res://ui/map/map_view.gd")
const TickBox := preload("res://ui/paper/tick_box.gd")

## The layers, as the boxes print them, in order.
const Blank := preload("res://ui/paper/blank.gd")
const LAYERS := [["terrain", "Ground"], ["ways", "Ways"], ["lie", "Lie of the land"], ["pencil", "Pencil"],
	["open", "Jobs"], ["away", "Parties away"], ["markers", "Heard of"], ["danger", "Danger guess"],
	["notes", "My notes"], ["old", "Old news"]]
## Off until ticked: the washes are read one at a time.
const OFF_AT_FIRST := ["lie", "danger"]
## The longest note, as MapNotes.NOTE_LENGTH.
const NOTE_LENGTH := 60

var map_view: MapView
## The layer boxes by layer name.
var boxes: Dictionary = {}
## Which layers show, kept while the map is put away and taken out again.
var _shown: Dictionary = {}
## The line the clerk writes a note on, for the picked cell.
var note_line: Blank
var _map: Dictionary = {}
## The words to click for the marker by the cell picked: raise it, strike it.
var marker_row: HBoxContainer


func _init() -> void:
	super("ledger")
	name = "MapPaper"
	for layer: String in OFF_AT_FIRST:
		_shown[layer] = false


## map: MapNotes.view, through Simulation.region_map_view.
func open_for(map: Dictionary) -> void:
	clear()
	add_heading("The clerk's map")
	map_view = MapView.new()
	map_view.whole = true
	var side := page_width()
	map_view.custom_minimum_size = Vector2(side, side)
	map_view.layers = _shown
	var holder := CenterContainer.new()
	holder.name = "Map"
	holder.add_child(map_view)
	add_block(holder)
	map_view.show_map(map)
	_map = map
	map_view.cell_clicked.connect(func(cell: Vector2i, _home: bool) -> void: pick(cell))
	var rows := VBoxContainer.new()
	rows.name = "Layers"
	var row: HBoxContainer = null
	boxes.clear()
	for i: int in range(LAYERS.size()):
		if i % 4 == 0:
			row = UiKit.hbox(14)
			rows.add_child(row)
		var layer: String = LAYERS[i][0]
		var box := TickBox.new(str(LAYERS[i][1]), "Layer_%s" % layer)
		box.keep_on_one_line()
		box.button_pressed = bool(_shown.get(layer, true))
		box.toggled.connect(func(on: bool) -> void: show_layer(layer, on))
		boxes[layer] = box
		row.add_child(box)
	add_block(rows)
	note_line = Blank.new("MapNote", NOTE_LENGTH)
	note_line.placeholder_text = "Click the map, then write a note there"
	note_line.editable = false
	note_line.text_submitted.connect(func(text: String) -> void:
		if map_view.picked.x >= 0:
			note_written.emit(map_view.picked, text))
	add_block(note_line)
	marker_row = UiKit.hbox(18)
	marker_row.name = "MarkerRow"
	add_block(marker_row)
	if map.is_empty():
		add_text("Nothing drawn yet.", "faint")
	open()


## Picks a cell to write at: its note, if any, is on the line to change.
func pick(cell: Vector2i) -> void:
	map_view.picked = cell
	map_view.queue_redraw()
	note_line.editable = true
	note_line.text = ""
	for note: Dictionary in _map.get("notes", []):
		if int(note["x"]) == cell.x and int(note["y"]) == cell.y:
			note_line.text = str(note["text"])
	for child: Node in marker_row.get_children():
		child.queue_free()
	var marker := marker_near(cell)
	if marker.is_empty():
		return
	var name_words := UiKit.label(str(marker["name"]) + ":", UiKit.INK, SMALL_PRINT)
	marker_row.add_child(name_words)
	if str(marker.get("level", "")) != "confirmed":
		marker_row.add_child(_box("Raise a level", "RaiseMarker", false, int(marker["id"]), "raise"))
	marker_row.add_child(_box("Struck", "StrikeMarker", bool(marker.get("struck", false)), int(marker["id"]), "strike"))


## The desk's own marker nearest a cell, within a cell of it, or {}: the
## plot's markers are marked in the case notes, not here.
func marker_near(cell: Vector2i) -> Dictionary:
	for mark: Dictionary in _map.get("markers", []):
		if int(mark.get("id", -1)) >= 0 and absi(int(mark["x"]) - cell.x) <= 1 and absi(int(mark["y"]) - cell.y) <= 1:
			return mark
	return {}


## A printed box for the marker: ticking it raises or strikes the marker.
func _box(words: String, node_name: String, ticked: bool, marker_id: int, how: String) -> TickBox:
	var box := TickBox.new(words, node_name)
	box.keep_on_one_line()
	box.button_pressed = ticked
	box.toggled.connect(func(_on: bool) -> void: marker_marked.emit(marker_id, how))
	return box


## Shows or hides a layer, as ticking its box does.
func show_layer(layer: String, on: bool) -> void:
	_shown[layer] = on
	if map_view != null and is_instance_valid(map_view):
		map_view.layers = _shown
		map_view.queue_redraw()
