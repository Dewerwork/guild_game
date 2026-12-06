extends "res://ui/views/room_view.gd"
## The Magic Room (R3, R7; ROM-1, MAG-1 to MAG-5): Mirabel Lune by her
## lectern, the basin of the Font on the left, the mirror of the Lantern
## under its cloth on the right, and the Circle chalked on the floor, with
## whoever is reading or training, each with a word for what they are doing.
##
## The wards' chalk runs along the foot of the walls, drawn fresh, worn or
## broken from the wards' state (R7-3). Mirabel's chalk ledger hangs on the
## wall: clicking it shows what the desk and she have paid. Something carried
## in and laid in the circle can be appraised there (CAR-10). Readings are
## played here, as exams are. Its fixtures: the scrying mirror and the new
## chalk lines (RM-7).

## The circle was clicked: lay whatever is in hand in it.
signal circle_clicked
## Something lying in the circle was clicked.
signal circle_thing_clicked(uid: int)
## Mirabel's chalk ledger on the wall was clicked.
signal ledger_clicked

const RoomArt := preload("res://ui/art/room_art.gd")
const ItemArt := preload("res://ui/art/item_art.gd")

## The circle on the floor, on screen, where things are laid.
const CIRCLE := Rect2(645, 900, 630, 144)
## Mirabel's chalk ledger, on the wall between the shelves.
const LEDGER := Rect2(795, 81, 330, 180)
const CHALK := Color(0.93, 0.92, 0.86)
const CHALK_FAINT := Color(0.78, 0.77, 0.72)
const THING := 69.0

## How the wards' chalk is drawn: "fresh", "worn" or "broken" ("" while
## the wards are off).
var chalk: String = ""

var _wards: Control
var _circle: Button
var _things: Control
var _ledger: Button


func _init() -> void:
	super("magic_room", RoomArt.magic_room(), "Magic Room")
	sim_room = "magic"
	_wards = Control.new()
	_wards.name = "WardChalk"
	_wards.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_wards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wards.draw.connect(_draw_wards)
	add_child(_wards)
	move_child(_wards, 1)
	visibility_changed.connect(_wards.queue_redraw)
	_circle = Button.new()
	_circle.name = "Circle"
	_circle.flat = true
	_circle.focus_mode = Control.FOCUS_NONE
	_circle.position = CIRCLE.position
	_circle.size = CIRCLE.size
	_circle.tooltip_text = "The Circle"
	for state: String in ["normal", "hover", "pressed", "focus"]:
		_circle.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_circle.pressed.connect(func() -> void: circle_clicked.emit())
	add_child(_circle)
	move_child(_circle, 2)
	_things = Control.new()
	_things.name = "CircleThings"
	_things.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_things.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_things)
	move_child(_things, 3)
	_ledger = Button.new()
	_ledger.name = "ChalkLedger"
	_ledger.focus_mode = Control.FOCUS_NONE
	_ledger.position = LEDGER.position
	_ledger.size = LEDGER.size
	_ledger.custom_minimum_size = LEDGER.size
	_ledger.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_ledger.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	_ledger.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ledger.add_theme_font_size_override("font_size", UiKit.fs(12))
	_ledger.add_theme_color_override("font_color", CHALK)
	_ledger.add_theme_color_override("font_hover_color", Color.WHITE)
	var slate := UiKit.style(Color("2f3236"), Color("1c1e21"), 6)
	slate.set_border_width_all(4)
	slate.border_color = Color("6e4729")
	for state: String in ["normal", "hover", "pressed", "focus"]:
		_ledger.add_theme_stylebox_override(state, slate)
	_ledger.tooltip_text = "The chalk ledger"
	_ledger.pressed.connect(func() -> void: ledger_clicked.emit())
	_ledger.visible = false
	add_child(_ledger)
	move_child(_ledger, 4)


func staff_place() -> Vector2:
	return Vector2(960, 750)


## Around the circle, to either side of Mirabel and her lectern: nobody
## stands on her, or in the circle where things are laid.
const AROUND_THE_CIRCLE: Array[Vector2] = [Vector2(1190, 890), Vector2(730, 890), Vector2(1340, 890), Vector2(580, 890),
	Vector2(1490, 890), Vector2(430, 890), Vector2(1265, 820), Vector2(655, 820), Vector2(1415, 820), Vector2(505, 820),
	Vector2(1115, 820), Vector2(805, 820)]


func people_places() -> Array[Vector2]:
	return AROUND_THE_CIRCLE


## Draws the wards from the simulation's wards view (R7-3), and chalks the
## latest week on the ledger. Hidden while the Magic Room's magic is off.
func show_wards(wards: Dictionary) -> void:
	var on := bool(wards.get("enabled", false))
	chalk = str(wards.get("chalk", "")) if on else ""
	_wards.queue_redraw()
	_ledger.visible = on
	if not on:
		return
	var ledger: Array = wards.get("ledger", [])
	var lines := PackedStringArray(["Wards: %d c a week" % int(wards["weekly"]), "Desk pays %d c" % int(wards["share"])])
	if not ledger.is_empty():
		var last: Dictionary = ledger.back()
		lines.append("Week %d: desk %d, H. %d%s" % [int(last["week"]), int(last["desk"]), int(last["warden"]),
			"" if bool(last["held"]) else ". LAPSED"])
	else:
		lines.append("Nothing paid yet.")
	_ledger.text = "\n".join(lines)


## What lies in the circle: rows from the armoury view whose room is
## magic_room, with those in hand faded.
func show_circle(rows: Array, held: Array = []) -> void:
	UiKit.clear(_things)
	var here := rows.filter(func(row: Dictionary) -> bool: return bool(row["in_store"]) and str(row["room"]) == "magic_room")
	for i: int in range(here.size()):
		var row: Dictionary = here[i]
		var uid := int(row["uid"])
		var picture := TextureRect.new()
		picture.name = "CircleThing_%d" % uid
		picture.texture = ItemArt.picture(str(row["item"]), str(row.get("wear", "sound")))
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.size = Vector2(THING, THING)
		picture.position = thing_spot(i)
		picture.mouse_filter = Control.MOUSE_FILTER_STOP
		picture.tooltip_text = UiKit.tip(str(row["name"]))
		if held.has(uid):
			picture.modulate.a = 0.35
		picture.gui_input.connect(func(event: InputEvent) -> void:
			var click := event as InputEventMouseButton
			if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
				circle_thing_clicked.emit(uid))
		_things.add_child(picture)


## Where the i-th thing lies in the circle.
static func thing_spot(i: int) -> Vector2:
	var across := [0, -1, 1, -2, 2, -3, 3]
	var step: int = across[i % across.size()]
	return Vector2(CIRCLE.get_center().x - THING / 2.0 + step * (THING + 12.0), CIRCLE.position.y + 45.0 - (i / across.size()) * 36.0)


## The things in the circle, by uid, for tests.
func circle_uids() -> Array[int]:
	var out: Array[int] = []
	for node: Node in _things.get_children():
		out.append(int(str(node.name).trim_prefix("CircleThing_")))
	return out


func ledger_text() -> String:
	return _ledger.text if _ledger.visible else ""


## The wards' chalk along the foot of the walls, with a rune at each step:
## whole and bright when fresh; faded, with gaps, when worn (Mirabel paying
## from her own purse); dim and broken in pieces when lapsed.
func _draw_wards() -> void:
	if chalk.is_empty():
		return
	var y := 861.0
	var colour := CHALK
	var gaps := 0
	match chalk:
		"worn":
			colour = Color(CHALK, 0.5)
			gaps = 5
		"broken":
			colour = Color(CHALK_FAINT, 0.3)
			gaps = 2
		_:
			colour = Color(CHALK, 0.85)
	var x := 45.0
	var k := 0
	while x < 1875.0:
		var whole := gaps == 0 or k % gaps != 0
		if whole:
			var drop := 0.0 if chalk != "broken" else float((k * 7) % 5) - 2.0
			_wards.draw_line(Vector2(x, y + drop), Vector2(x + 78.0, y - drop), colour, 2.0)
			# A rune: a little triangle with a stroke through it.
			var rx := x + 39.0
			_wards.draw_polyline(PackedVector2Array([Vector2(rx - 9, y - 6), Vector2(rx, y - 21), Vector2(rx + 9, y - 6),
				Vector2(rx - 6, y - 4)]), colour, 1.5)
			_wards.draw_line(Vector2(rx, y - 21), Vector2(rx, y - 2), colour, 1.5)
		x += 90.0
		k += 1
