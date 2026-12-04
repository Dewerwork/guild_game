extends "res://ui/views/room_view.gd"
## The Infirmary as a room (R3; ROM-5, CTR-11): its beds along the floor,
## each with whoever lies in it, and Sister Thole at her table. Clicking a
## bed opens the bedside tags (Assess, Treat, Sign fit, Send home, Fit limb,
## Sit with); clicking Sister Thole opens her order book. A limb is fitted
## once it lies on her table. Someone in a bed cannot come to the counter:
## the clerk comes to them. Its fixture: two more beds (RM-7).

signal bed_clicked(adventurer_id: String, at: Vector2)

const RoomArt := preload("res://ui/art/room_art.gd")

## The beds' places on screen, as many as the Infirmary can hold with its
## fixture, and her table.
const BED_RECTS: Array[Rect2] = [Rect2(60, 615, 225, 195), Rect2(300, 615, 225, 195), Rect2(540, 615, 225, 195),
	Rect2(780, 615, 225, 195), Rect2(1020, 615, 225, 195), Rect2(1260, 615, 225, 195)]
const TABLE := Rect2(1530, 660, 330, 165)

var _beds: Control
var _bed_count: int = -1


func _init() -> void:
	super("infirmary", RoomArt.infirmary(BED_RECTS.slice(0, 4), TABLE), "Infirmary")
	sim_room = "infirmary"
	_beds = Control.new()
	_beds.name = "Beds"
	_beds.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_beds.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_beds)
	move_child(_beds, 1)


func staff_place() -> Vector2:
	return Vector2(1695, 705)


## Shows the beds from the simulation's infirmary view (who is in each, and
## what is on file), with what the clerk saw from the rooms view.
func show_beds(infirmary: Dictionary, room_row: Dictionary) -> void:
	var count := clampi(int(infirmary["bed_count"]), 0, BED_RECTS.size())
	if count != _bed_count:
		_bed_count = count
		_backdrop.texture = RoomArt.infirmary(BED_RECTS.slice(0, count), TABLE)
	var seen := {}
	for row: Dictionary in room_row.get("people", []):
		seen[str(row["id"])] = row
	UiKit.clear(_beds)
	var beds: Array = infirmary["beds"]
	for i: int in range(mini(beds.size(), count)):
		var row: Dictionary = beds[i]
		var id := str(row["id"])
		var rect: Rect2 = BED_RECTS[i]
		var bed := Button.new()
		bed.name = "Bed_%s" % id
		bed.flat = true
		bed.focus_mode = Control.FOCUS_NONE
		var drawn := str(row.get("look", ""))
		bed.icon = Figures.bust(str(row["class"]), Figures.look_for(id), drawn if not drawn.is_empty() else str(row["condition"]))
		bed.text = str(row["name"]).get_slice(" ", 0)
		bed.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		# Pale, with a dark edge: the name lies on the blue blanket.
		for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			bed.add_theme_color_override(state, Color("f6eedb"))
		bed.add_theme_color_override("font_outline_color", UiKit.SPEECH_EDGE)
		bed.add_theme_constant_override("outline_size", 6)
		bed.add_theme_font_override("font", UiKit.bold_font())
		bed.add_theme_font_size_override("font_size", UiKit.fs(13))
		for state: String in ["normal", "pressed", "focus"]:
			bed.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		var lit := StyleBoxFlat.new()
		lit.bg_color = Color(1, 0.9, 0.6, 0.18)
		bed.add_theme_stylebox_override("hover", lit)
		bed.position = rect.position + Vector2(12, 39)
		bed.size = Vector2(rect.size.x - 24, rect.size.y - 75)
		var tip := PackedStringArray([str(row["name"])])
		for cond: Dictionary in row.get("conditions", []):
			tip.append(str(cond["name"]))
		tip.append(clearance_text(row))
		var watched: Dictionary = seen.get(id, {})
		if not str(watched.get("seen", "")).is_empty():
			tip.append(str(watched["seen"]))
		bed.tooltip_text = UiKit.tip("\n".join(tip))
		bed.pressed.connect(func() -> void: bed_clicked.emit(id, bed.get_global_rect().get_center()))
		_beds.add_child(bed)


## The bed of someone, or null.
func bed_for(adventurer_id: String) -> Control:
	return _beds.get_node_or_null("Bed_%s" % adventurer_id) as Control


## A bed's middle, for a speaker in it.
func anchor_for(full_name: String) -> Vector2:
	for node: Node in _beds.get_children():
		var bed := node as Button
		if bed != null and bed.tooltip_text.get_slice("\n", 0) == full_name:
			return bed.get_global_rect().position + Vector2(60, 0)
	return super(full_name)


## "Sister Thole will sign them fit on day 9", or why she will not need to.
static func clearance_text(adventurer: Dictionary) -> String:
	if adventurer.get("signed_fit", false):
		return "Signed fit over %s's advice" % StaffNames.short("infirmary_keeper")
	if adventurer.get("held", false):
		return "%s will sign them fit on day %d" % [StaffNames.short("infirmary_keeper"), adventurer["clear_day"]]
	return "Fit for duty"
