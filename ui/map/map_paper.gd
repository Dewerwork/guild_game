extends "res://ui/paper/paper.gd"
## The clerk's map, unfolded on its own sheet from where it lies small on the
## desk (regional map M4; MAP-4, MAP-9; DR-32 to DR-35). It is laid on the
## desk itself, which leans in under it, and lies flat there: it is not
## moved about, and a click on the sheet folds it again, as Esc or a click
## outside it does. It shows the whole map, drawn as the dispatch form
## draws it, with the layers the clerk can tick off in a column beside it
## to read it: the terrain, the ways, the lie of the land, the trips in
## pencil, the jobs on the board, the parties away where they should be,
## what the clerk has heard of the plot, the desk's guess at the danger, and
## the clerk's own notes. Beside the boxes is the key to the marks (MRK-10).
## A click on the map picks a cell; the line under it writes the clerk's
## note there, or rubs it out (note_written). It shows MapNotes.view and
## asks the game nothing.

signal note_written(cell: Vector2i, text: String)
## A marker by the cell picked was raised a level or struck (MRK-4, MRK-5).
signal marker_marked(marker_id: int, how: String)

const MapView := preload("res://ui/map/map_view.gd")
const MapMarks := preload("res://ui/map/map_marks.gd")
const TickBox := preload("res://ui/paper/tick_box.gd")

const Blank := preload("res://ui/paper/blank.gd")
## The layers, as the boxes print them, in order.
const LAYERS := [["terrain", "Ground"], ["ways", "Ways"], ["lie", "Lie of the land"], ["pencil", "Pencil"],
	["open", "Jobs"], ["away", "Parties away"], ["markers", "Heard of"], ["danger", "Danger guess"],
	["notes", "My notes"]]
## How far back the markers go (MRK-8): heard of within so many days, or at
## any time (0), as the boxes print them.
const AGES := [[7, "A week"], [28, "Four weeks"], [0, "Any time"]]
## Off until ticked: the washes are read one at a time.
const OFF_AT_FIRST := ["lie", "danger"]
## The longest note, as MapNotes.NOTE_LENGTH.
const NOTE_LENGTH := 60
## The map's side on the sheet, as large as the page leaves room for above
## the note line, and the gap between it and the column of layers, which is
## headed with the sheet's name.
const MAP_SIDE := 621.0
const GAP := 18
## A row of the key to the marks: the sample's width and the row's height.
const KEY_SAMPLE := 30
const KEY_ROW := 21
## The gap between the layer boxes and the key beside them.
const KEY_GAP := 14

var map_view: MapView
## The layer boxes by layer name.
var boxes: Dictionary = {}
## Which layers show, kept while the map is put away and taken out again.
var _shown: Dictionary = {}
## How far back the markers go: AGES' days, kept likewise.
var _within := 0
## The age boxes by their days.
var ages: Dictionary = {}
## The line the clerk writes a note on, for the picked cell.
var note_line: Blank
var _map: Dictionary = {}
## The words to click for the marker by the cell picked: raise it, strike it.
var marker_row: VBoxContainer
var _pressed_at := Vector2(-1, -1)


func _init() -> void:
	super("map")
	name = "MapPaper"
	for layer: String in OFF_AT_FIRST:
		_shown[layer] = false


## map: MapNotes.view, through Simulation.region_map_view.
func open_for(map: Dictionary) -> void:
	clear()
	map_view = MapView.new()
	map_view.whole = true
	map_view.custom_minimum_size = Vector2(MAP_SIDE, MAP_SIDE)
	map_view.layers = _shown
	map_view.within_days = _within
	map_view.show_map(map)
	_map = map
	map_view.cell_clicked.connect(func(cell: Vector2i, _home: bool) -> void: pick(cell))
	var spread := UiKit.hbox(GAP)
	spread.name = "Map"
	spread.add_child(map_view)
	var column := UiKit.vbox(4)
	column.name = "Layers"
	column.custom_minimum_size = Vector2(page_width() - MAP_SIDE - GAP, 0)
	spread.add_child(column)
	# The sheet's heading, printed as add_heading prints one, over the
	# column, so the map has the page's height.
	var heading := UiKit.vbox(3)
	heading.name = "Heading"
	var words := UiKit.heading("The clerk's map")
	words.name = "HeadingText"
	words.add_theme_font_size_override("font_size", UiKit.fs(21))
	heading.add_child(words)
	heading.add_child(rule())
	column.add_child(heading)
	# The layer boxes and the ages, with the key to the marks beside them.
	var beside := UiKit.hbox(KEY_GAP)
	beside.name = "LayersAndKey"
	column.add_child(beside)
	var ticks := UiKit.vbox(4)
	ticks.name = "Boxes"
	beside.add_child(ticks)
	beside.add_child(_key())
	boxes.clear()
	for entry: Array in LAYERS:
		var layer: String = entry[0]
		var box := TickBox.new(str(entry[1]), "Layer_%s" % layer)
		box.keep_on_one_line()
		box.button_pressed = bool(_shown.get(layer, true))
		box.toggled.connect(func(on: bool) -> void: show_layer(layer, on))
		boxes[layer] = box
		ticks.add_child(box)
	ticks.add_child(_age_boxes())
	marker_row = UiKit.vbox(4)
	marker_row.name = "MarkerRow"
	var space := Control.new()
	space.custom_minimum_size = Vector2(0, 12)
	column.add_child(space)
	column.add_child(marker_row)
	add_block(spread)
	note_line = Blank.new("MapNote", NOTE_LENGTH)
	note_line.placeholder_text = "Click the map, then write a note there"
	note_line.editable = false
	note_line.text_submitted.connect(func(text: String) -> void:
		if map_view.picked.x >= 0:
			note_written.emit(map_view.picked, text))
	add_block(note_line)
	if map.is_empty():
		add_text("Nothing drawn yet.", "faint")
	open()


## The map lies flat on the desk: pressed and let go on the sheet itself (not
## on the map, a box or the line, which take their own clicks), it is folded.
func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or click.button_index != MOUSE_BUTTON_LEFT:
		return
	if click.pressed:
		_pressed_at = click.position
	elif _pressed_at.x >= 0.0 and click.position.distance_to(_pressed_at) < 6.0:
		_pressed_at = Vector2(-1, -1)
		put_away()
	accept_event()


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
	var name_words := UiKit.wrapped(str(marker["name"]) + ":", UiKit.INK, SMALL_PRINT)
	name_words.custom_minimum_size = Vector2(page_width() - MAP_SIDE - GAP, 0)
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
## Which layers show, as the boxes stand (a layer missing is shown).
func shown() -> Dictionary:
	return _shown.duplicate()


## How far back the markers go, in days (0 for any time).
func within() -> int:
	return _within


## The markers heard of within a week, four weeks or any time, one ticked.
func _age_boxes() -> VBoxContainer:
	var group := ButtonGroup.new()
	var holder := UiKit.vbox(2)
	holder.name = "Ages"
	var space := Control.new()
	space.custom_minimum_size = Vector2(0, 8)
	holder.add_child(space)
	holder.add_child(UiKit.label("Heard of within", UiKit.INK, SMALL_PRINT))
	ages.clear()
	for entry: Array in AGES:
		var days := int(entry[0])
		var box := TickBox.new(str(entry[1]), "Age_%d" % days)
		box.keep_on_one_line()
		box.button_group = group
		box.button_pressed = days == _within
		box.toggled.connect(func(on: bool) -> void:
			if on:
				show_within(days))
		ages[days] = box
		holder.add_child(box)
	return holder


## The key to the marks (MRK-10): each kind drawn small, with its words.
func _key() -> VBoxContainer:
	var key := UiKit.vbox(0)
	key.name = "Key"
	var space := Control.new()
	space.custom_minimum_size = Vector2(0, 6)
	key.add_child(space)
	key.add_child(UiKit.label("The marks", UiKit.INK, SMALL_PRINT))
	for entry: Array in MapMarks.KEY:
		var row := UiKit.hbox(4)
		row.name = "Key_%s" % str(entry[2]).get_slice(":", 0).get_slice(",", 0).replace(" ", "")
		var sample := Control.new()
		sample.custom_minimum_size = Vector2(KEY_SAMPLE, KEY_ROW)
		sample.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var kind: String = entry[0]
		var mark: Dictionary = entry[1]
		sample.draw.connect(func() -> void: MapMarks.sample(sample, kind, sample.size / 2.0, mark))
		row.add_child(sample)
		var words := UiKit.label(str(entry[2]), UiKit.INK, SMALL_PRINT)
		words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(words)
		key.add_child(row)
	return key


## Shows the markers heard of within so many days (0 for all), as ticking
## its box does.
func show_within(days: int) -> void:
	_within = days
	if map_view != null and is_instance_valid(map_view):
		map_view.within_days = days
		map_view.queue_redraw()


func show_layer(layer: String, on: bool) -> void:
	_shown[layer] = on
	if map_view != null and is_instance_valid(map_view):
		map_view.layers = _shown
		map_view.queue_redraw()
