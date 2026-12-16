extends "res://ui/kits/kit.gd"
## The reading kit (desk build brief DS5; DR-24, DR-30; dispatch puzzle K3,
## brief 8), which takes the reading paper's place: what rises through the
## hatch with the lever at Reading.
##
## - **The mat.** An unread piece is laid on it: from the hand or from the
##   desk by a click on the mat, or from the armoury ledger ("Read it under
##   the glass", DB-11). Laid there, it is not opened yet.
## - **The glass.** Swung over the piece by a click, it opens the reading
##   (the first time each day that takes a time slot), and shows the strip
##   of rough rune shapes; a lit rune shows its own shape.
## - **The rack** of seven jars, each as full as the measures in store. A jar
##   dragged onto a rune in the glass is a test; so is a rune picked and then
##   a jar.
## - **The rune sheet** (rune_sheet.gd): what the piece could still be, and
##   the call.
## - **Effects**: a lit rune glows, a flare spits, a used-up segment cracks
##   the piece across, and a piece that breaks falls in two. The condition
##   bar runs along the mat's edge.
##
## Everything shown comes from the piece's armoury row; the kit keeps only
## which piece is on the mat, the rune picked and the call's picks, and keeps
## them while it is down (DR-30). The book of enchantments has its place at
## the kit's left (BookKit in Main), empty until DS7.

## Lay a measure of the reagent for this aspect on the rune at position.
signal test_requested(uid: int, position: int, aspect: String)
## Name the card: {"skill", "boost", "grants", "mark", "level"}.
signal call_requested(uid: int, guess: Dictionary)
## The glass is swung over the piece: open the reading.
signal glass_swung(uid: int)
## A click on the mat: lay a piece on it, from the hand or the desk.
signal mat_pressed

const KitArt := preload("res://ui/art/kit_art.gd")
const ItemArt := preload("res://ui/art/item_art.gd")
const UiKit := preload("res://ui/ui_kit.gd")
const P := preload("res://ui/art/palette.gd")
const RuneSheet := preload("res://ui/kits/rune_sheet.gd")

## Where the parts stand on the leaned-in desk, around the hatch (whose
## middle, leaned in, is at x 960, y 327): the mat over it, the glass parked
## at its left, the jars below it, the sheet at its right, and the book's
## place beyond the glass.
const MAT_AT := Vector2(792, 177)
const PIECE_ON_MAT := Vector2(144, 177)
const BAR_ON_MAT := Rect2(24, 261, 288, 15)
const GLASS_AT := Vector2(690, 177)
const LENS_AT := Vector2(723, 201)
const SLOT := Vector2(48, 57)
const SLOT_STEP := 54.0
const JARS_AT := Vector2(744, 498)
const JAR_STEP := 63.0
const SHEET_AT := Vector2(1200, 36)
const BOOK_AT := Vector2(456, 72)

## The jars on the rack, in the tray's order, with the colours of what is in
## each: the reagent's own (data/reagents.json's pictures).
const JARS := {
	"fire": [P.FIRE_2, P.RED_2],
	"wind": [P.SKY_2, P.GREY_2],
	"water": [P.BLUE_2, P.BLUE_1],
	"earth": [P.ORANGE_1, P.ORANGE_0],
	"mind": [P.GREEN_2, P.GREEN_1],
	"body": [P.CREAM_2, P.STONE_2],
	"soul": [P.PURPLE_2, P.PURPLE_1],
}

## The rough shapes the glass draws an unread rune with, by the view's
## "shape": strokes across a unit square, the same whatever the rune is.
const ROUGH := [
	[[Vector2(0.3, 0.15), Vector2(0.7, 0.85)], [Vector2(0.75, 0.2), Vector2(0.25, 0.6)]],
	[[Vector2(0.5, 0.1), Vector2(0.5, 0.9)], [Vector2(0.2, 0.35), Vector2(0.8, 0.55)]],
	[[Vector2(0.2, 0.8), Vector2(0.5, 0.2), Vector2(0.8, 0.75)]],
	[[Vector2(0.25, 0.2), Vector2(0.75, 0.3), Vector2(0.3, 0.55), Vector2(0.7, 0.85)]],
	[[Vector2(0.35, 0.1), Vector2(0.35, 0.9)], [Vector2(0.65, 0.2), Vector2(0.6, 0.8)]],
	[[Vector2(0.2, 0.5), Vector2(0.8, 0.45)], [Vector2(0.45, 0.15), Vector2(0.55, 0.85)], [Vector2(0.2, 0.85), Vector2(0.4, 0.7)]],
	[[Vector2(0.7, 0.15), Vector2(0.3, 0.5), Vector2(0.7, 0.85)]],
	[[Vector2(0.25, 0.25), Vector2(0.75, 0.25), Vector2(0.75, 0.75)], [Vector2(0.3, 0.55), Vector2(0.45, 0.85)]],
]
## Each rune's own shape, once it lights (redesign 10's alphabet).
const SHAPES := {
	"fire": [[Vector2(0.2, 0.85), Vector2(0.5, 0.15), Vector2(0.8, 0.85), Vector2(0.2, 0.85)]],
	"water": [[Vector2(0.15, 0.4), Vector2(0.35, 0.25), Vector2(0.65, 0.55), Vector2(0.85, 0.4)],
		[Vector2(0.15, 0.7), Vector2(0.35, 0.55), Vector2(0.65, 0.85), Vector2(0.85, 0.7)]],
	"wind": [[Vector2(0.15, 0.3), Vector2(0.85, 0.3)], [Vector2(0.25, 0.5), Vector2(0.75, 0.5)], [Vector2(0.15, 0.7), Vector2(0.85, 0.7)]],
	"earth": [[Vector2(0.2, 0.2), Vector2(0.8, 0.2), Vector2(0.8, 0.8), Vector2(0.2, 0.8), Vector2(0.2, 0.2)],
		[Vector2(0.2, 0.5), Vector2(0.8, 0.5)]],
	"mind": [[Vector2(0.5, 0.15), Vector2(0.85, 0.5), Vector2(0.5, 0.85), Vector2(0.15, 0.5), Vector2(0.5, 0.15)],
		[Vector2(0.5, 0.42), Vector2(0.5, 0.58)]],
	"body": [[Vector2(0.5, 0.1), Vector2(0.5, 0.9)], [Vector2(0.2, 0.4), Vector2(0.8, 0.4)], [Vector2(0.3, 0.9), Vector2(0.5, 0.7), Vector2(0.7, 0.9)]],
	"soul": [[Vector2(0.5, 0.15), Vector2(0.8, 0.35), Vector2(0.8, 0.65), Vector2(0.5, 0.85), Vector2(0.2, 0.65),
		Vector2(0.2, 0.35), Vector2(0.5, 0.15)], [Vector2(0.5, 0.15), Vector2(0.5, 0.85)]],
	"boost": [[Vector2(0.5, 0.15), Vector2(0.5, 0.85)], [Vector2(0.25, 0.4), Vector2(0.5, 0.15), Vector2(0.75, 0.4)]],
	"grant": [[Vector2(0.2, 0.3), Vector2(0.5, 0.6), Vector2(0.8, 0.3)], [Vector2(0.5, 0.6), Vector2(0.5, 0.9)]],
	"maker": [[Vector2(0.2, 0.8), Vector2(0.2, 0.2), Vector2(0.5, 0.5), Vector2(0.8, 0.2), Vector2(0.8, 0.8)]],
	"tithe": [[Vector2(0.2, 0.2), Vector2(0.8, 0.8)], [Vector2(0.8, 0.2), Vector2(0.2, 0.8)], [Vector2(0.2, 0.5), Vector2(0.8, 0.5)]],
	"unlucky": [[Vector2(0.25, 0.2), Vector2(0.75, 0.8)], [Vector2(0.25, 0.8), Vector2(0.5, 0.5)], [Vector2(0.75, 0.2), Vector2(0.6, 0.35)]],
	"hunger": [[Vector2(0.2, 0.3), Vector2(0.35, 0.7), Vector2(0.5, 0.3), Vector2(0.65, 0.7), Vector2(0.8, 0.3)]],
	"dawdle": [[Vector2(0.2, 0.5), Vector2(0.4, 0.3), Vector2(0.6, 0.7), Vector2(0.8, 0.5)], [Vector2(0.2, 0.8), Vector2(0.8, 0.8)]],
}

## The piece on the mat, by uid, or -1.
var uid: int = -1
## The rune picked in the glass, by position, or -1.
var picked: int = -1
var sheet: RuneSheet
var mat: Button
var glass: Button
var lens: TextureRect
var strip: Control
var tray: Control
## The call's picks, kept on the sheet.
var guess: Dictionary:
	get:
		return sheet.guess

var _row: Dictionary = {}
## The tray as the last open reading showed it: the jars keep their levels.
var _tray: Array = []
var _piece: TextureRect
var _cracks: Control
var _bar: Control
var _jars: Dictionary = {}
var _effects: Control
## How many segments of the piece on the mat were used up when last shown.
var _cracked: int = 0


func _init() -> void:
	super("ReadingKit")
	mat = _plain_button("Mat", MAT_AT, Vector2(KitArt.MAT) * S, KitArt.mat())
	mat.pressed.connect(func() -> void: mat_pressed.emit())
	_piece = TextureRect.new()
	_piece.name = "MatPiece"
	_piece.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_piece.position = PIECE_ON_MAT
	_piece.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mat.add_child(_piece)
	_cracks = Control.new()
	_cracks.name = "Cracks"
	_cracks.position = PIECE_ON_MAT
	_cracks.size = Vector2(48, 48)
	_cracks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cracks.draw.connect(_draw_cracks)
	mat.add_child(_cracks)
	_bar = Control.new()
	_bar.name = "Condition"
	_bar.position = BAR_ON_MAT.position
	_bar.size = BAR_ON_MAT.size
	_bar.mouse_filter = Control.MOUSE_FILTER_PASS
	_bar.draw.connect(_draw_bar)
	mat.add_child(_bar)
	glass = _plain_button("Glass", GLASS_AT, Vector2(KitArt.GLASS_PARKED) * S, KitArt.glass_parked())
	glass.tooltip_text = "The glass: swing it over the piece"
	glass.pressed.connect(_on_glass)
	lens = TextureRect.new()
	lens.name = "Lens"
	lens.texture = KitArt.lens()
	lens.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	lens.position = LENS_AT
	lens.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lens.visible = false
	add_child(lens)
	strip = Control.new()
	strip.name = "Strip"
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lens.add_child(strip)
	tray = Control.new()
	tray.name = "Tray"
	tray.position = JARS_AT
	tray.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tray)
	var board := TextureRect.new()
	board.name = "RackBoard"
	board.texture = KitArt.jar_rack(roundi(JAR_STEP * (JARS.size() - 1) / S) + KitArt.JAR.x + 2)
	board.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	board.position = Vector2(-S, (KitArt.JAR.y - 2) * S)
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tray.add_child(board)
	var x := 0.0
	for aspect: String in JARS:
		var jar := _plain_button("Reagent_%s" % aspect, Vector2(x, 0), Vector2(KitArt.JAR) * S, _jar_picture(aspect, -1), tray)
		jar.pressed.connect(func() -> void: _on_jar(aspect))
		jar.set_drag_forwarding(func(_at: Vector2) -> Variant: return _jar_drag(aspect), Callable(), Callable())
		_jars[aspect] = jar
		x += JAR_STEP
	sheet = RuneSheet.new()
	sheet.lay_at(SHEET_AT)
	sheet.call_made.connect(func(card: Dictionary) -> void: call_requested.emit(uid, card))
	add_child(sheet)
	_effects = Control.new()
	_effects.name = "Effects"
	_effects.size = size
	_effects.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_effects)
	show_row({})


func _plain_button(node_name: String, at: Vector2, area: Vector2, texture: Texture2D, into: Control = null) -> Button:
	var button := Button.new()
	button.name = node_name
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	button.position = at
	button.size = area
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var picture := TextureRect.new()
	picture.name = "Picture"
	picture.texture = texture
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(picture)
	(into if into != null else self).add_child(button)
	return button


# --- What the kit shows -----------------------------------------------------------

## Lays a piece on the mat (its armoury row). Laid, it is not opened: the
## glass does that. A piece already there keeps its rune picked and its call.
func lay(row: Dictionary) -> void:
	var new_uid := int(row.get("uid", -1))
	if new_uid != uid:
		uid = new_uid
		picked = -1
		_cracked = _used(row.get("reading", {}))
		sheet.forget()
	show_row(row)


## Takes the piece off the mat: read, broken, gone or taken up.
func clear_mat() -> void:
	uid = -1
	picked = -1
	_cracked = 0
	sheet.forget()
	show_row({})


## Shows the piece on the mat as its row has it now ({} for none): the glass
## parked until the reading is open today, then swung over it with the
## strip; the jars, the bar, the cracks and the sheet.
func show_row(row: Dictionary) -> void:
	_row = row
	var reading: Dictionary = row.get("reading", {})
	if reading.has("tray"):
		_tray = reading["tray"]
	var open := not reading.is_empty()
	_piece.visible = uid >= 0 and not row.is_empty()
	if _piece.visible:
		_piece.texture = ItemArt.picture(str(row["item"]), str(row.get("wear", "sound")))
	mat.tooltip_text = UiKit.tip(str(row["name"]) if not row.is_empty() else "The mat: lay an unread piece here")
	glass.visible = not open
	lens.visible = open
	_bar.visible = open
	if open:
		_bar.tooltip_text = "Condition: %d of %d" % [int(reading["condition"]), int(reading["most"])]
	# A segment used up since it was last shown cracks the piece across.
	if open:
		var used := _used(reading)
		if used > _cracked:
			_shake()
		_cracked = used
	_cracks.queue_redraw()
	_bar.queue_redraw()
	_fill_strip(reading)
	_fill_jars(open)
	sheet.show_for(row, picked)


## The piece on the mat's row as last shown.
func row() -> Dictionary:
	return _row


## A line on the sheet, such as what a test did or a refusal.
func note(text: String) -> void:
	sheet.note(text)


func note_text() -> String:
	return sheet.note_text()


func _fill_strip(reading: Dictionary) -> void:
	UiKit.clear(strip)
	var slots: Array = reading.get("slots", [])
	var wide := SLOT_STEP * slots.size() - (SLOT_STEP - SLOT.x)
	strip.position = (Vector2((lens.texture.get_width() - wide) / 2.0, (lens.texture.get_height() - SLOT.y) / 2.0 - S) / S).round() * S
	var x := 0.0
	for slot: Dictionary in slots:
		var box := _slot_box(slot)
		box.position = Vector2(x, 0)
		strip.add_child(box)
		x += SLOT_STEP


func _slot_box(slot: Dictionary) -> Button:
	var position := int(slot["position"])
	var box := Button.new()
	box.name = "Slot_%d" % position
	UiKit.rank_box(box, position == picked)
	box.focus_mode = Control.FOCUS_NONE
	box.custom_minimum_size = SLOT
	box.size = SLOT
	box.tooltip_text = UiKit.tip(_slot_tip(slot))
	var strokes: Array = SHAPES.get(str(slot["rune"]), []) if bool(slot["lit"]) else ROUGH[int(slot["shape"]) % ROUGH.size()]
	# On the picked box, dark with an amber edge, the shape is drawn in amber.
	var ink := UiKit.INK_FAINT if bool(slot["burnt"]) else (UiKit.INK if bool(slot["lit"]) else Color(UiKit.INK, 0.45))
	if position == picked:
		ink = UiKit.WARN if bool(slot["lit"]) else Color(UiKit.WARN, 0.6)
	var burnt := bool(slot["burnt"])
	box.draw.connect(func() -> void:
		var inside := Rect2(Vector2(9, 9), box.size - Vector2(18, 18))
		for stroke: Array in strokes:
			var points := PackedVector2Array()
			for point: Vector2 in stroke:
				points.append(inside.position + point * inside.size)
			box.draw_polyline(points, ink, 3.0)
		if burnt:
			box.draw_line(inside.position, inside.end, UiKit.INK_WARN, 3.0)
			box.draw_line(Vector2(inside.end.x, inside.position.y), Vector2(inside.position.x, inside.end.y), UiKit.INK_WARN, 3.0))
	box.pressed.connect(func() -> void:
		picked = position
		show_row(_row))
	box.set_drag_forwarding(Callable(),
		func(_at: Vector2, data: Variant) -> bool: return data is Dictionary and (data as Dictionary).has("jar") and not burnt,
		func(_at: Vector2, data: Variant) -> void:
			picked = position
			_test(position, str((data as Dictionary)["jar"])))
	return box


func _slot_tip(slot: Dictionary) -> String:
	if bool(slot["burnt"]):
		return "Burnt out"
	if bool(slot["lit"]):
		return "Lit: %s" % slot["rune_name"]
	return "A rune, not read yet"


## The jars, each as full as the measures in store (up to JAR_LEVELS), from
## the last tray seen; dim and not to be used until a reading is open.
func _fill_jars(open: bool) -> void:
	for aspect: String in _jars:
		var jar: Button = _jars[aspect]
		var reagent := _reagent(aspect)
		var count := int(reagent.get("count", -1))
		(jar.get_node("Picture") as TextureRect).texture = _jar_picture(aspect, mini(count, KitArt.JAR_LEVELS))
		jar.disabled = not open or count <= 0
		jar.modulate = Color.WHITE if not jar.disabled else Color(0.75, 0.72, 0.7)
		if reagent.is_empty():
			jar.tooltip_text = "A jar of reagent"
		else:
			jar.tooltip_text = UiKit.tip("%s: %s" % [reagent["name"], "%d in store" % count if count > 0 else "none in store"])


func _reagent(aspect: String) -> Dictionary:
	for reagent: Dictionary in _tray:
		if str(reagent["aspect"]) == aspect:
			return reagent
	return {}


static func _jar_picture(aspect: String, level: int) -> Texture2D:
	var colours: Array = JARS[aspect]
	return KitArt.jar(colours[0], colours[1], level)


# --- What the hand does -------------------------------------------------------------

func _on_glass() -> void:
	if uid < 0:
		note("Lay an unread piece on the mat first.")
		return
	glass_swung.emit(uid)


## A jar clicked: laid on the rune picked, if one is.
func _on_jar(aspect: String) -> void:
	var slot := RuneSheet.picked_slot(_row.get("reading", {}), picked)
	if slot.is_empty():
		note("Pick a rune in the glass first, or drag the jar onto one.")
		return
	if bool(slot["burnt"]):
		note("That rune is burnt out.")
		return
	_test(picked, aspect)


func _jar_drag(aspect: String) -> Variant:
	var jar: Button = _jars[aspect]
	if jar.disabled:
		return null
	var preview := TextureRect.new()
	preview.texture = (jar.get_node("Picture") as TextureRect).texture
	preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	preview.modulate.a = 0.85
	jar.set_drag_preview(preview)
	return {"jar": aspect}


func _test(position: int, aspect: String) -> void:
	test_requested.emit(uid, position, aspect)


# --- Effects ------------------------------------------------------------------------

## What a test or the call did, shown on the kit: a lit rune glows, a flare
## spits, a segment used up cracks the piece, a piece that breaks falls in
## two. `position` is the rune tested, or -1 for the call.
func show_result(result: Dictionary, position: int = -1) -> void:
	if not bool(result.get("ok", false)):
		return
	var box := strip.get_node_or_null("Slot_%d" % position) as Control
	match str(result.get("result", "")):
		"lit":
			if box != null:
				_glow(box)
		"flare":
			if box != null:
				_spit(box)
	if bool(result.get("broke", false)):
		_fall_in_two()


func _cut_effects() -> bool:
	return skip_moves or not is_inside_tree()


## Where a part of the kit is, in the kit's own pixels.
func _in_kit(part: Control) -> Vector2:
	return part.global_position - global_position


func _glow(box: Control) -> void:
	var light := ColorRect.new()
	light.name = "Glow"
	light.color = Color(P.MAGIC_1, 0.7)
	light.position = _in_kit(box) - Vector2(S, S) * 2.0
	light.size = box.size + Vector2(S, S) * 4.0
	light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_effects.add_child(light)
	if _cut_effects():
		light.queue_free()
		return
	var fade := light.create_tween()
	fade.tween_property(light, "color:a", 0.0, 0.6)
	fade.tween_callback(light.queue_free)


## Sparks thrown out from the rune, on the art grid.
func _spit(box: Control) -> void:
	var middle := _in_kit(box) + box.size / 2.0
	for i: int in range(8):
		var spark := ColorRect.new()
		spark.name = "Spark"
		spark.color = P.FIRE_3 if i % 2 == 0 else P.FIRE_1
		spark.size = Vector2(S, S)
		spark.position = (middle / S).round() * S
		spark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_effects.add_child(spark)
		if _cut_effects():
			spark.queue_free()
			continue
		var away := Vector2.RIGHT.rotated(TAU * (i + 0.5) / 8.0) * (24.0 + 9.0 * (i % 3))
		var fly := spark.create_tween()
		fly.tween_property(spark, "position", ((middle + away) / S).round() * S, 0.35).set_ease(Tween.EASE_OUT)
		fly.parallel().tween_property(spark, "color:a", 0.0, 0.35)
		fly.tween_callback(spark.queue_free)


## The piece jolts on the mat as a segment of it gives.
func _shake() -> void:
	if _cut_effects():
		return
	var jolt := _piece.create_tween()
	for x: float in [S, -S, S, 0.0]:
		jolt.tween_property(_piece, "position:x", PIECE_ON_MAT.x + x, 0.04)


## The piece breaks: its two halves fall apart off the mat's middle.
func _fall_in_two() -> void:
	var texture := _piece.texture
	_piece.visible = false
	if texture == null or _cut_effects():
		return
	var half := texture.get_width() / 2.0
	for side: int in [0, 1]:
		var part := AtlasTexture.new()
		part.atlas = texture
		part.region = Rect2(side * half, 0, half, texture.get_height())
		var piece := TextureRect.new()
		piece.name = "Half"
		piece.texture = part
		piece.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		piece.position = _in_kit(_piece) + Vector2(side * half, 0)
		piece.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_effects.add_child(piece)
		var fall := piece.create_tween()
		fall.tween_property(piece, "position", piece.position + Vector2((side * 2 - 1) * 18.0, 27.0), 0.5)
		fall.parallel().tween_property(piece, "modulate:a", 0.0, 0.5)
		fall.tween_callback(piece.queue_free)


## A crack across the piece for each segment used up, the same cracks
## every time for the same piece.
func _draw_cracks() -> void:
	var reading: Dictionary = _row.get("reading", {})
	if reading.is_empty() or uid < 0:
		return
	var used := _used(reading)
	var rng := RandomNumberGenerator.new()
	rng.seed = uid * 7919 + 13
	for i: int in range(used):
		var y := float(rng.randi_range(4, 12)) * S
		var at := Vector2(0, y)
		var points := PackedVector2Array([at])
		while at.x < 48.0:
			at = Vector2(at.x + S * rng.randi_range(2, 4), clampf(at.y + S * rng.randi_range(-1, 1), 0.0, 45.0))
			points.append(Vector2(minf(at.x, 48.0), at.y))
		_cracks.draw_polyline(points, Color(P.OUTLINE, 0.85), float(S))


## How many whole segments of the piece are used up; 0 before it is open.
static func _used(reading: Dictionary) -> int:
	if reading.is_empty():
		return 0
	var segment := maxi(1, int(reading["segment"]))
	return floori(float(int(reading["most"]) - int(reading["condition"])) / segment)


## The condition bar along the mat's edge: a box for each segment, filled
## as far as the condition goes.
func _draw_bar() -> void:
	var reading: Dictionary = _row.get("reading", {})
	if reading.is_empty():
		return
	var value := int(reading["condition"])
	var segment := maxi(1, int(reading["segment"]))
	var count := maxi(1, floori(float(int(reading["most"])) / segment))
	var wide := floorf(_bar.size.x / count / S) * S
	for i: int in count:
		var cell := Rect2(Vector2(i * wide + S, 0), Vector2(wide - S * 2, _bar.size.y))
		var filled := clampf(float(value - i * segment) / float(segment), 0.0, 1.0)
		_bar.draw_rect(cell, Color(P.OUTLINE, 0.5))
		_bar.draw_rect(Rect2(cell.position, Vector2(floorf(cell.size.x * filled / S) * S, cell.size.y)), P.CREAM_1)
		_bar.draw_rect(cell, P.LEATHER_0, false, float(S))
