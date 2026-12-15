extends "res://ui/paper/paper.gd"
## The reading paper (dispatch puzzle K3; brief 8; redesign 8): a found piece
## under the glass at the desk. The glass shows its runes as rough shapes in
## a strip; pick one, then a reagent from the tray to lay on it, and the
## rune lights, flares or does nothing. The bar shows how much more the
## piece will take: a segment used up burns out the rune under test, and at
## nothing it breaks. The sheet lists what the piece could still be, and the
## call names the whole card. Everything here comes from the piece's
## armoury row ("reading"); the paper keeps only which slot is picked and
## what the call names so far.

## Lay a measure of the reagent for this aspect on the slot at position.
signal test_requested(uid: int, position: int, aspect: String)
## Name the card: {"skill", "boost", "grants", "mark", "level"}.
signal call_requested(uid: int, guess: Dictionary)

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

var uid: int = -1
## The slot picked on the strip, by position, or -1.
var picked: int = -1
## What the call names so far: skill id ("" for none), boost, grants, and
## the mark's index in the sheet's marks; null or -1 where nothing is picked.
var guess := {"skill": null, "boost": -1, "grants": -1, "mark": -1}
var _row: Dictionary = {}


func _init() -> void:
	super("form")
	name = "ReadingPaper"


## row: the piece's armoury row, under the glass today ("reading").
func open_for(row: Dictionary) -> void:
	if int(row.get("uid", -1)) != uid:
		uid = int(row.get("uid", -1))
		picked = -1
		guess = {"skill": null, "boost": -1, "grants": -1, "mark": -1}
	_row = row
	_draw_paper()
	open()


func show_result(text: String) -> void:
	note(text)


func _draw_paper() -> void:
	clear()
	var reading: Dictionary = _row["reading"]
	var headings: Dictionary = reading.get("headings", {})
	add_heading("Under the glass")
	add_block(UiKit.hand(str(_row["name"]), PRINT_SIZE + 2))
	add_text(str(_row.get("card", "")), "faint")
	# How much more it will take, in segments.
	add_text("Condition: %d of %d." % [int(reading["condition"]), int(reading["most"])], "faint")
	add_block(_bar(int(reading["condition"]), int(reading["most"]), int(reading["segment"])))
	# The strip: one box for each rune the glass shows.
	var strip := HFlowContainer.new()
	strip.name = "Strip"
	strip.add_theme_constant_override("h_separation", 4)
	for slot: Dictionary in reading["slots"]:
		strip.add_child(_slot_box(slot))
	add_block(strip)
	add_text(_slot_words(reading), "faint")
	# The tray: a reagent for each aspect, and how many measures are in store.
	add_section("The tray")
	var tray := HFlowContainer.new()
	tray.name = "Tray"
	tray.add_theme_constant_override("h_separation", 4)
	var usable := picked >= 0 and not _picked_slot(reading).is_empty() and not bool(_picked_slot(reading).get("burnt", false))
	for reagent: Dictionary in reading["tray"]:
		var aspect := str(reagent["aspect"])
		var button := UiKit.button("%s (%d)" % [reagent["name"], int(reagent["count"])], "Reagent_%s" % aspect)
		UiKit.slim(button)
		button.disabled = not usable or int(reagent["count"]) <= 0
		button.pressed.connect(func() -> void: test_requested.emit(uid, picked, aspect))
		tray.add_child(button)
	add_block(tray)
	# The sheet, and the call.
	var sheet: Dictionary = reading["sheet"]
	_preset(sheet)
	add_section("The call")
	var skill_choices: Array = []
	for skill: Variant in sheet["skills"]:
		skill_choices.append([str((sheet["skill_names"] as Dictionary).get(skill, skill)), skill])
	_choice_row(str(headings.get("skill", "")), "Skill", skill_choices, "skill")
	_choice_row(str(headings.get("boost", "")), "Boost", (sheet["boost"] as Array).map(func(n: int) -> Array: return ["+%d" % n, n]), "boost")
	_choice_row(str(headings.get("grants", "")), "Grants", (sheet["grants"] as Array).map(func(n: int) -> Array: return [str(n), n]), "grants")
	var marks: Array = []
	for i: int in (sheet["marks"] as Array).size():
		marks.append([str(sheet["mark_names"][i]), i])
	_choice_row(str(headings.get("mark", "")), "Mark", marks, "mark")
	var call := UiKit.button("Make the call", "MakeCall")
	call.disabled = guess["skill"] == null or int(guess["boost"]) < 0 or int(guess["grants"]) < 0 or int(guess["mark"]) < 0
	call.pressed.connect(func() -> void:
		var mark: Dictionary = (sheet["marks"] as Array)[int(guess["mark"])]
		call_requested.emit(uid, {"skill": str(guess["skill"]), "boost": int(guess["boost"]), "grants": int(guess["grants"]),
			"mark": str(mark["kind"]), "level": int(mark["level"])}))
	add_buttons([call])


## Where the sheet leaves only one thing in a section, the call names it.
func _preset(sheet: Dictionary) -> void:
	if (sheet["skills"] as Array).size() == 1:
		guess["skill"] = str(sheet["skills"][0])
	elif guess["skill"] != null and not (sheet["skills"] as Array).has(guess["skill"]):
		guess["skill"] = null
	for key: String in ["boost", "grants"]:
		if (sheet[key] as Array).size() == 1:
			guess[key] = int(sheet[key][0])
		elif not (sheet[key] as Array).has(guess[key]):
			guess[key] = -1
	if (sheet["marks"] as Array).size() == 1:
		guess["mark"] = 0
	elif int(guess["mark"]) >= (sheet["marks"] as Array).size():
		guess["mark"] = -1


func _choice_row(heading: String, node_name: String, choices: Array, key: String) -> void:
	# The heading goes over the page with its row.
	add_text(heading, "faint").set_meta(Page.KEEP_WITH_NEXT, true)
	var row := HFlowContainer.new()
	row.name = "Choose%s" % node_name
	row.add_theme_constant_override("h_separation", 4)
	for choice: Array in choices:
		var value: Variant = choice[1]
		var box := UiKit.button(str(choice[0]), "%s_%s" % [node_name, str(value) if str(value) != "" else "none"])
		UiKit.rank_box(box, guess[key] != null and guess[key] == value)
		box.pressed.connect(func() -> void:
			guess[key] = value
			_draw_paper())
		row.add_child(box)
	add_block(row)


## What is known of the slot picked: what lit it, or what was tried on it.
func _slot_words(reading: Dictionary) -> String:
	var slot := _picked_slot(reading)
	if slot.is_empty():
		return "Pick a rune on the strip, then a reagent from the tray."
	if bool(slot["burnt"]):
		return "Burnt out%s." % (": it was %s" % slot["rune_name"] if bool(slot["lit"]) else "")
	if bool(slot["lit"]):
		return "Lit: %s. Working it again strains it." % slot["rune_name"]
	var said: Array[String] = []
	for aspect: Variant in slot["not"]:
		said.append("%s did nothing" % _reagent_name(reading, str(aspect)))
	for aspect: Variant in slot["flared"]:
		said.append("%s flared" % _reagent_name(reading, str(aspect)))
	return "Not read yet." if said.is_empty() else "Tried here: %s." % ", ".join(PackedStringArray(said))


func _picked_slot(reading: Dictionary) -> Dictionary:
	for slot: Dictionary in reading["slots"]:
		if int(slot["position"]) == picked:
			return slot
	return {}


static func _reagent_name(reading: Dictionary, aspect: String) -> String:
	for reagent: Dictionary in reading["tray"]:
		if str(reagent["aspect"]) == aspect:
			return str(reagent["name"])
	return aspect


func _slot_box(slot: Dictionary) -> Button:
	var position := int(slot["position"])
	var box := Button.new()
	box.name = "Slot_%d" % position
	UiKit.rank_box(box, position == picked)
	box.custom_minimum_size = Vector2(36, 42)
	var strokes: Array = SHAPES.get(str(slot["rune"]), []) if bool(slot["lit"]) else ROUGH[int(slot["shape"]) % ROUGH.size()]
	# On the picked box, dark with an amber edge, the shape is drawn in amber.
	var ink := UiKit.INK_FAINT if bool(slot["burnt"]) else (UiKit.INK if bool(slot["lit"]) else Color(UiKit.INK, 0.45))
	if position == picked:
		ink = UiKit.WARN if bool(slot["lit"]) else Color(UiKit.WARN, 0.6)
	var burnt := bool(slot["burnt"])
	box.draw.connect(func() -> void:
		var inside := Rect2(Vector2(6, 6), box.size - Vector2(12, 12))
		for stroke: Array in strokes:
			var points := PackedVector2Array()
			for point: Vector2 in stroke:
				points.append(inside.position + point * inside.size)
			box.draw_polyline(points, ink, 2.0)
		if burnt:
			box.draw_line(inside.position, inside.end, UiKit.INK_WARN, 2.0)
			box.draw_line(Vector2(inside.end.x, inside.position.y), Vector2(inside.position.x, inside.end.y), UiKit.INK_WARN, 2.0))
	box.pressed.connect(func() -> void:
		picked = position
		_draw_paper())
	return box


## The durability bar: a box for each segment, filled as far as the
## condition goes.
func _bar(value: int, most: int, segment: int) -> Control:
	var bar := Control.new()
	bar.name = "Condition"
	bar.custom_minimum_size = Vector2(0, 14)
	bar.draw.connect(func() -> void:
		var count := maxi(1, most / maxi(1, segment))
		var wide := bar.size.x / float(count)
		for i: int in count:
			var cell := Rect2(Vector2(i * wide + 1, 1), Vector2(wide - 2, bar.size.y - 2))
			var filled := clampf(float(value - i * segment) / float(segment), 0.0, 1.0)
			bar.draw_rect(Rect2(cell.position, Vector2(cell.size.x * filled, cell.size.y)), Color(UiKit.INK, 0.55))
			bar.draw_rect(cell, UiKit.INK, false, 1.0))
	return bar
