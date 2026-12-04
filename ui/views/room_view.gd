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
## An empty fixture spot, or a fixture bought, was clicked (RM-7).
signal fixture_clicked(fixture_id: String, at: Vector2)

const HallPerson := preload("res://ui/hall_person.gd")
const Figures := preload("res://ui/art/figures.gd")
const UiKit := preload("res://ui/ui_kit.gd")
const ExamScene := preload("res://ui/views/rooms/exam_scene.gd")

## Where the member of staff stands, and where others stand, by their feet.
const STAFF_PLACE := Vector2(1590, 840)
const PEOPLE_PLACES: Array[Vector2] = [Vector2(1050, 900), Vector2(1200, 915), Vector2(1350, 900), Vector2(900, 915),
	Vector2(1500, 921), Vector2(750, 900), Vector2(1140, 840), Vector2(1290, 846), Vector2(840, 840), Vector2(1440, 852),
	Vector2(690, 849), Vector2(1650, 870)]
## Where the others stand while an exam is played here: at the room's left,
## clear of the slate, of whoever sits the exam and of the sheet of moves.
const ASIDE_PLACES: Array[Vector2] = [Vector2(100, 900), Vector2(230, 900), Vector2(360, 900), Vector2(165, 810),
	Vector2(295, 810), Vector2(100, 720), Vector2(230, 720), Vector2(360, 720)]
## The room's note: its bottom left corner, and how wide it may grow. It is
## as wide as its words, under everyone's feet and left of them.
const NOTE_FOOT := Vector2(36, 1056)
const NOTE_WIDE := 540.0
const NOTE_PAD := 8.0

var room_id: String = ""
## The room's name in the simulation's rooms view ("yard" for the Training
## Yard), or "" for a room the simulation does not watch.
var sim_room: String = ""
## The simulation, for look_in() on entering. Set by Main.
var simulation: Object = null
## Whether walking in is a look in (ROM-2). The Armoury is only a store.
var looks: bool = true
static var _fixture_spots: Dictionary = {}
## The exam played here now, or null (ROM-3).
var exam: ExamScene = null

var _backdrop: TextureRect
var _title: Label
var _people: Control
var _overlay: Control
var _fixtures: Control
var _note: Label
## What the note says, as it was given (the label holds it broken in lines).
var _said: String = ""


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
	_fixtures = Control.new()
	_fixtures.name = "Fixtures"
	_fixtures.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fixtures.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fixtures)
	_overlay = Control.new()
	_overlay.name = "Overlay"
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay)
	_note = UiKit.label("", UiKit.TEXT, 14)
	_note.name = "RoomNote"
	_note.add_theme_font_override("font", UiKit.BODY_FONT)
	var note_box := UiKit.style(Color(0.11, 0.075, 0.05, 0.9), Color("1e140e"), int(NOTE_PAD))
	_note.add_theme_stylebox_override("normal", note_box)
	_note.visible = false
	_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_note)
	_title = UiKit.label(title if not title.is_empty() else id.capitalize(), UiKit.TEXT, 20)
	_title.name = "RoomTitle"
	_title.add_theme_font_override("font", UiKit.HEADING_FONT)
	var plaque := UiKit.style(Color(0.11, 0.075, 0.05, 0.8), Color("1e140e"), 6)
	plaque.content_margin_left = 12
	plaque.content_margin_right = 12
	_title.add_theme_stylebox_override("normal", plaque)
	_title.position = Vector2(36, 27)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_title)


## A word where the clerk stands: why something was refused. Empty hides it.
func say_note(text: String) -> void:
	_said = text
	# Broken into lines here, so the box is as wide and as tall as its words
	# (a label that wraps itself cannot say its height before it has its
	# width), and grown upward from its foot.
	_note.text = UiKit.in_lines(text, NOTE_WIDE - 2.0 * NOTE_PAD - 2.0, UiKit.fs(14))
	_note.visible = not text.is_empty()
	_note.reset_size()
	_note.position = Vector2(NOTE_FOOT.x, NOTE_FOOT.y - _note.size.y)


## Where the note lies, for tests.
func note_rect() -> Rect2:
	return Rect2(_note.position, _note.size)


func note_text() -> String:
	return _said if _note.visible else ""


## A room's note was about what was done there: it does not wait for the
## clerk to come back.
func left() -> void:
	say_note("")


## Walking in is looking in (ROM-2), if the simulation can.
func entered() -> void:
	# Turning back from a talk held here is not walking in again.
	var manager := get_parent()
	if manager != null and str(manager.get("came_from")) == "talk":
		return
	if looks and simulation != null and simulation.has_method("look_in"):
		simulation.call("look_in", room_id)


## Shows the room's member of staff, {"id", "name", "figure"} or {}, and
## whoever else is there: hall rows from the simulation's view. Helpers are
## the retired taken on as staff (R8; RM-8), drawn as they looked, beside the
## member of staff; clicking one is clicking staff. With `aside`, everyone
## stands at the room's left, out of the way of an exam played here.
func show_people(staff: Dictionary, people: Array, helpers: Array = [], aside: bool = false) -> void:
	for child: Node in _people.get_children():
		_people.remove_child(child)
		child.queue_free()
	if not staff.is_empty():
		var keeper := HallPerson.new()
		keeper.name = "Staff_%s" % str(staff["id"])
		keeper.setup(str(staff["id"]), str(staff.get("figure", StaffNames.figure_of(str(staff["id"])))),
			Figures.look_for(str(staff["id"])), str(staff.get("name", "")).get_slice(" ", 0))
		keeper.tooltip_text = str(staff.get("name", ""))
		keeper.place_at(staff_place(), HallPerson.NEAR)
		keeper.pressed.connect(func() -> void:
			say_note("")
			person_clicked.emit("staff", str(staff["id"]), keeper.get_global_rect().get_center()))
		_people.add_child(keeper)
	var places: Array[Vector2] = ASIDE_PLACES if aside else people_places()
	for i: int in range(mini(people.size(), places.size())):
		var row: Dictionary = people[i]
		var id := str(row["id"])
		var person := HallPerson.new()
		person.name = "File_%s" % id
		person.setup(id, str(row["class"]), Figures.look_for(id), str(row["name"]).get_slice(" ", 0))
		person.condition = str(row.get("condition", "Healthy"))
		person.drawn = str(row.get("look", ""))
		person.place_at(places[i], HallPerson.NEAR)
		person.tooltip_text = UiKit.tip(person_tip(row))
		# Hover only names them (UX-F2): what the clerk saw of them on looking
		# in is said where the clerk stands when they are clicked.
		var seen := str(row.get("seen", ""))
		person.pressed.connect(func() -> void:
			say_note(seen)
			person_clicked.emit("adventurer", id, person.get_global_rect().get_center()))
		_people.add_child(person)
		if not str(row.get("doing", "")).is_empty():
			_add_word(id, str(row["doing"]), places[i])
	for i: int in range(helpers.size()):
		var helper: Dictionary = helpers[i]
		var helper_id := str(helper["id"])
		var figure := HallPerson.new()
		figure.name = "Staff_%s" % helper_id
		figure.setup(str(helper["of"]), str(helper["class"]), Figures.look_for(str(helper["of"])), str(helper["name"]).get_slice(" ", 0))
		figure.drawn = str(helper.get("look", ""))
		var at := staff_place() + Vector2(-165.0 * (i + 1), 30)
		if aside:
			at = ASIDE_PLACES[(ASIDE_PLACES.size() - 1 - i) % ASIDE_PLACES.size()]
		figure.place_at(at, HallPerson.NEAR)
		figure.tooltip_text = UiKit.tip("%s\n%s" % [helper["name"], helper.get("post", "")])
		figure.pressed.connect(func() -> void:
			say_note("")
			person_clicked.emit("staff", helper_id, figure.get_global_rect().get_center()))
		_people.add_child(figure)
		_add_word(helper_id, str(helper.get("post", "")), at)
	_order_people()


## Whoever stands nearer is drawn over whoever stands behind, and every word
## under someone's feet over all of them, so no figure cuts a word.
func _order_people() -> void:
	var figures: Array = []
	var words: Array = []
	for node: Node in _people.get_children():
		if node is HallPerson:
			figures.append(node)
		else:
			words.append(node)
	figures.sort_custom(func(a: HallPerson, b: HallPerson) -> bool: return a.goal.y < b.goal.y)
	var at := 0
	for node: Node in figures + words:
		_people.move_child(node, at)
		at += 1


## A word under someone's feet: what they are doing, or their post.
func _add_word(id: String, text: String, at: Vector2) -> void:
	if text.is_empty():
		return
	var word := UiKit.label(text, UiKit.TEXT, 12)
	word.name = "Doing_%s" % id
	var plate := UiKit.style(Color(0.11, 0.075, 0.05, 0.7), Color(0, 0, 0, 0), 2)
	plate.content_margin_left = 5
	plate.content_margin_right = 5
	word.add_theme_stylebox_override("normal", plate)
	word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	word.reset_size()
	word.position = Vector2(at.x - word.size.x / 2.0, at.y + 4)
	_people.add_child(word)


## Shows the room from the simulation's rooms view: its member of staff on
## duty, and who is there with a word for what they are doing.
func show_room(row: Dictionary) -> void:
	show_people(row.get("staff", {}), row.get("people", []), row.get("helpers", []))


## Where people stand in this room, in order. Rooms override it.
func people_places() -> Array[Vector2]:
	return PEOPLE_PLACES


## Where the member of staff stands. Rooms override it.
func staff_place() -> Vector2:
	return STAFF_PLACE


## A person's hover text: who, how they are, what they are doing, and what
## the clerk saw on looking in today.
static func person_tip(row: Dictionary) -> String:
	var lines: Array[String] = [str(row["name"])]
	var what := PackedStringArray()
	if not str(row.get("condition", "")).is_empty():
		what.append(str(row["condition"]))
	if not str(row.get("doing", "")).is_empty():
		what.append(str(row["doing"]))
	if not what.is_empty():
		lines.append(", ".join(what))
	if not str(row.get("seen", "")).is_empty():
		lines.append(str(row["seen"]))
	return "\n".join(PackedStringArray(lines))


## The top of a speaker's head, on screen, for a speech bubble: the person
## or member of staff here with this full name; or the room's middle.
## The room's painted backdrop, for the talk view to stand someone against.
func backdrop() -> Texture2D:
	return _backdrop.texture


func anchor_for(full_name: String) -> Vector2:
	for node: Node in _people.get_children():
		var person := node as HallPerson
		if person == null:
			continue
		if person.tooltip_text.get_slice("\n", 0) == full_name or person.tooltip_text == full_name:
			return global_position + Vector2(person.goal.x, person.goal.y - Figures.HEIGHT * person.goal_scale)
	return global_position + Vector2(1140, 495)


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


## Plays an exam here (ROM-3): the candidate in front, the proctor beside
## them, and the slate. Shown again as the run moves on.
func show_exam(run: Dictionary) -> void:
	if exam == null or not is_instance_valid(exam):
		exam = ExamScene.new()
		set_overlay(exam)
	exam.show_run(run)


func clear_exam() -> void:
	if exam != null:
		set_overlay(null)
		exam = null


## Where each fixture goes on screen, by fixture id: its record's "spot" in
## fixtures.json, read once. A fixture with no spot is not drawn.
static func fixture_spots() -> Dictionary:
	if _fixture_spots.is_empty():
		var doc: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/fixtures.json"))
		for record: Variant in (doc as Dictionary).get("fixtures", []) if doc is Dictionary else []:
			var spot: Variant = (record as Dictionary).get("spot")
			if spot is Array and (spot as Array).size() == 2:
				_fixture_spots[str(record["id"])] = Vector2(float(spot[0]), float(spot[1]))
	return _fixture_spots


## The room's fixtures (RM-7), from the simulation's list: an empty spot for
## each one not bought, showing what could go there and its cost; one bought
## stands in its spot.
func show_fixtures(rows: Array) -> void:
	UiKit.clear(_fixtures)
	for row: Dictionary in rows:
		var id := str(row["id"])
		if str(row["room"]) != sim_room or not fixture_spots().has(id):
			continue
		var spot := UiKit.button(str(row["name"]) if row["bought"] else "+ %s" % row["name"], "Fixture_%s" % id)
		spot.add_theme_font_size_override("font_size", UiKit.fs(12))
		spot.focus_mode = Control.FOCUS_NONE
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.95, 0.91, 0.8, 0.9) if row["bought"] else Color(0, 0, 0, 0.25)
		box.border_color = Color(0.2, 0.14, 0.1) if row["bought"] else Color(1, 0.95, 0.8, 0.6)
		box.set_border_width_all(1 if row["bought"] else 2)
		box.set_corner_radius_all(3)
		box.set_content_margin_all(5)
		for state: String in ["normal", "hover", "pressed", "focus"]:
			spot.add_theme_stylebox_override(state, box)
		spot.add_theme_color_override("font_color", UiKit.INK if row["bought"] else UiKit.TEXT)
		# Hover names it (UX-F2): what it does and its cost are on its order.
		spot.tooltip_text = UiKit.tip(("Bought: %s" if row["bought"] else "Empty spot: %s") % row["name"])
		spot.position = fixture_spots()[id]
		spot.reset_size()
		spot.pressed.connect(func() -> void: fixture_clicked.emit(id, spot.get_global_rect().get_center()))
		_fixtures.add_child(spot)
