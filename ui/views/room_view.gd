extends "res://ui/views/view.gd"
## A room, seen from just inside its door (L6; ROM-1, ROM-2, ROM-4): the
## base every room view is built on. It has a painted backdrop, a place for
## its member of staff and places for whoever else is there, who give the
## same option tags as in the hall when clicked. The notepad and bubbles for
## talk are Main's, over every view; the guild seal is in reach in a corner,
## on the rack (STP-9).
##
## Walking in is the free "look in" (ROM-2): entered() calls the simulation's
## look_in(room) if it has one. The rooms phases add it (R3).
##
## An overlay can be laid over the room for an exam or drill held there
## (ROM-6): set_overlay().

signal person_clicked(kind: String, id: String, at: Vector2)

const Person := preload("res://ui/hall_person.gd")
const Figures := preload("res://ui/art/figures.gd")
const UiKit := preload("res://ui/ui_kit.gd")

## Where the member of staff stands, and where others stand, by their feet.
const STAFF_PLACE := Vector2(1060, 560)
const PEOPLE_PLACES: Array[Vector2] = [Vector2(700, 600), Vector2(800, 610), Vector2(900, 600), Vector2(600, 610),
	Vector2(1000, 615), Vector2(500, 600)]

var room_id: String = ""
## The simulation, for look_in() on entering. Set by Main.
var simulation: Object = null
## Whether walking in is a look in (ROM-2). The Armoury is only a store.
var looks: bool = true

var _backdrop: TextureRect
var _title: Label
var _people: Control
var _overlay: Control


func _init(id: String = "", backdrop: Texture2D = null, title: String = "") -> void:
	super()
	room_id = id
	name = id.to_pascal_case() if not id.is_empty() else "Room"
	back_to = "hallway"
	back_move = "door_out"
	_backdrop = TextureRect.new()
	_backdrop.name = "Backdrop"
	_backdrop.texture = backdrop
	_backdrop.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_backdrop)
	_people = Control.new()
	_people.name = "People"
	_people.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_people.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_people)
	_overlay = Control.new()
	_overlay.name = "Overlay"
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay)
	_title = UiKit.label(title if not title.is_empty() else id.capitalize(), UiKit.TEXT, 20)
	_title.name = "RoomTitle"
	_title.add_theme_font_override("font", UiKit.HEADING_FONT)
	var plaque := UiKit.style(Color(0.11, 0.075, 0.05, 0.8), Color("1e140e"), 6)
	plaque.content_margin_left = 12
	plaque.content_margin_right = 12
	_title.add_theme_stylebox_override("normal", plaque)
	_title.position = Vector2(24, 18)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_title)


## Walking in is looking in (ROM-2), if the simulation can.
func entered() -> void:
	if looks and simulation != null and simulation.has_method("look_in"):
		simulation.call("look_in", room_id)


## Shows the room's member of staff, {"id", "name", "figure"} or {}, and
## whoever else is there: hall rows from the simulation's view.
func show_people(staff: Dictionary, people: Array) -> void:
	UiKit.clear(_people)
	if not staff.is_empty():
		var keeper := Person.new()
		keeper.name = "Staff_%s" % str(staff["id"])
		keeper.setup(str(staff["id"]), str(staff.get("figure", "Elder")), Figures.look_for(str(staff["id"])),
			str(staff.get("name", "")))
		keeper.tooltip_text = str(staff.get("name", ""))
		keeper.place_at(STAFF_PLACE, Person.NEAR)
		keeper.pressed.connect(func() -> void:
			person_clicked.emit("staff", str(staff["id"]), keeper.get_global_rect().get_center()))
		_people.add_child(keeper)
	for i: int in range(mini(people.size(), PEOPLE_PLACES.size())):
		var row: Dictionary = people[i]
		var id := str(row["id"])
		var person := Person.new()
		person.name = "File_%s" % id
		person.setup(id, str(row["class"]), Figures.look_for(id), str(row["name"]).get_slice(" ", 0))
		person.condition = str(row.get("condition", "Healthy"))
		person.drawn = str(row.get("look", ""))
		person.place_at(PEOPLE_PLACES[i], Person.NEAR)
		person.pressed.connect(func() -> void:
			person_clicked.emit("adventurer", id, person.get_global_rect().get_center()))
		_people.add_child(person)


## The figure of someone in the room, or null.
func person_for(id: String) -> Control:
	var found := _people.get_node_or_null("File_%s" % id)
	return found if found != null else _people.get_node_or_null("Staff_%s" % id)


## Lays something over the room, such as an exam or drill held there
## (ROM-6), or takes it away with null.
func set_overlay(control: Control) -> void:
	UiKit.clear(_overlay)
	if control != null:
		_overlay.add_child(control)


func overlay() -> Control:
	return _overlay.get_child(0) if _overlay.get_child_count() > 0 else null
