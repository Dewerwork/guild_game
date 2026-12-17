extends "res://ui/kits/kit.gd"
## The alchemy kit (desk build brief section 12; desk redesign section 7,
## DR-24, DR-30; dispatch puzzle K10, brief 15): what rises through the
## hatch with the lever at Alchemy.
##
## - **The tools**: the mortar, the kettle, the still and the crucible, one
##   for each of the bench's processes. A material is dropped in a tool, from
##   the tray by a drag or by a pick and a click on the tool, and the tool
##   clicked once it holds what it takes works it (the pestle ground, the
##   kettle steeped, the still run, the crucible fired). A material in a tool
##   clicked comes back out. An empty tool clicked turns the book of
##   enchantments to its process (book_turned).
## - **The dishes** under each tool: a heap of what it has made for each
##   aspect, the bench's stocks.
## - **The reagent rack**: a jar for each recipe, as full as the stores hold
##   of what it makes. A jar clicked makes one, when the stocks answer it;
##   otherwise the book turns to its recipe.
## - **The tray** of the materials in the stores, a kind to a place.
## - **A note** for what was made, and for a refusal.
##
## Everything shown comes from Simulation.bench_view(); the kit keeps only
## what lies in each tool and the kind picked in the tray, and keeps them
## while it is down (DR-30). The book of enchantments lies at its left
## (BookKit in Main, DS7), as with the reading kit.

## Work a process on the materials in its tool, by uid.
signal work_requested(process_id: String, uids: Array)
## Make one of a recipe.
signal make_requested(recipe_id: String)
## Turn the book of enchantments to a block (DS7): an empty tool's process,
## or the recipe of a jar the stocks do not answer (requirements 3.1).
signal book_turned(block: String)

const KitArt := preload("res://ui/art/kit_art.gd")
const ItemArt := preload("res://ui/art/item_art.gd")
const UiKit := preload("res://ui/ui_kit.gd")
const P := preload("res://ui/art/palette.gd")
const ReadingKit := preload("res://ui/kits/reading_kit.gd")

## Where the parts stand on the leaned-in desk, beside the book's place
## (ReadingKit.BOOK_AT): the bench board over the hatch (whose middle,
## leaned in, is at x 960, y 327), the tools in a row on it, each with what
## lies in it and its dish under it; the reagent rack where the reading kit
## has its jars; the tray at the right, and the note under it.
const BENCH_AT := Vector2(678, 96)
const BENCH := Vector2i(258, 108)
const TOOLS_AT := Vector2(696, 108)
const TOOL_STEP := 198.0
const CONTENTS_Y := 150.0
const DISH_Y := 210.0
const HEAP_STEP := 24.0
const SLOT := Vector2(48, 48)
const SLOT_STEP := 54.0
const RACK_AT := ReadingKit.JARS_AT
const JAR_STEP := ReadingKit.JAR_STEP
## The rack's shelves: seven jars to a shelf, so the reagents fill the first
## and what else the bench makes the next, under it, clear of the note.
const RACK_COLUMNS := 7
const SHELF_STEP := 90.0
const TRAY_AT := Vector2(1476, 72)
## The tray's width in art pixels, and the places in it: four kinds across,
## in as many rows as there are kinds, two at the least.
const TRAY_WIDE := 140
const TRAY_COLUMNS := 4
const TRAY_ROWS := Vector2i(2, 5)
const PLACE := Vector2(96, 81)
const TRAY_INSIDE := Vector2(18, 15)
const NOTE_AT := Vector2(1218, 522)
const NOTE_WIDTH := 678.0

## What lies in each tool, by process id: the materials' uids.
var held: Dictionary = {}
## The kind of material picked in the tray, by item id, or "".
var picked: String = ""
var tools: Control
var rack: Control
var tray: Control

var _view: Dictionary = {}
var _note: Label
var _effects: Control


func _init() -> void:
	super("AlchemyKit")
	add_picture("Bench", KitArt.bench(BENCH.x, BENCH.y), BENCH_AT)
	tools = Control.new()
	tools.name = "Tools"
	tools.position = TOOLS_AT
	tools.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tools)
	rack = Control.new()
	rack.name = "Rack"
	rack.position = RACK_AT
	rack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rack)
	tray = Control.new()
	tray.name = "Tray"
	tray.position = TRAY_AT
	tray.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tray)
	var paper := UiKit.paper(12)
	paper.name = "BenchNote"
	paper.position = NOTE_AT
	paper.custom_minimum_size = Vector2(NOTE_WIDTH, 0)
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note = UiKit.wrapped("", UiKit.INK, UiKit.FONT_SIZE)
	_note.name = "Text"
	paper.add_child(_note)
	add_child(paper)
	_effects = Control.new()
	_effects.name = "Effects"
	_effects.size = size
	_effects.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_effects)
	note("Drop a material in a tool, then click the tool to work it.")


# --- What the kit shows -----------------------------------------------------------

## Shows the bench as Simulation.bench_view() has it now. What lies in the
## tools stays, but for any material no longer in the stores.
func show_bench(view: Dictionary) -> void:
	_view = view
	var stored := {}
	for kind: Dictionary in view.get("materials", []):
		for uid: Variant in kind["uids"]:
			stored[int(uid)] = true
	for process_id: String in held.keys():
		held[process_id] = (held[process_id] as Array).filter(func(uid: int) -> bool: return stored.has(uid))
	if not picked.is_empty() and _kind(picked).is_empty():
		picked = ""
	_fill_tools()
	_fill_rack()
	_fill_tray()


## The view as last shown.
func bench() -> Dictionary:
	return _view


## A line on the note, such as what was made or a refusal.
func note(text: String) -> void:
	_note.text = text


func note_text() -> String:
	return _note.text


## A process worked, or refused, after the bench is shown again: its tool is
## emptied and the heap it made glows, or the refusal goes on the note.
func worked(process_id: String, result: Dictionary) -> void:
	if not bool(result.get("ok", false)):
		note(str(result.get("error", "")))
		return
	held[process_id] = []
	_fill_tools()
	_fill_tray()
	var form := str(result["form"])
	var aspect := str(result["aspect"])
	note("%s gives %s." % [str(_process_of(process_id).get("tool", "The tool")), _stock_words(form, aspect)])
	var heap := tools.find_child("Heap_%s_%s" % [form, aspect], true, false) as Control
	if heap != null:
		_glow(heap)


## A recipe made, or refused, after the bench is shown again: its jar
## glows, or the refusal goes on the note.
func made(recipe_id: String, result: Dictionary) -> void:
	if not bool(result.get("ok", false)):
		note(str(result.get("error", "")))
		return
	note("A measure of %s goes to the stores." % str(_recipe(recipe_id).get("name", "it")).to_lower())
	var jar := rack.get_node_or_null("Recipe_%s" % recipe_id) as Control
	if jar != null:
		_glow(jar)


func _fill_tools() -> void:
	UiKit.clear(tools)
	var x := 0.0
	for process: Dictionary in _view.get("processes", []):
		var id := str(process["id"])
		var column := Control.new()
		column.name = "Column_%s" % id
		column.position = Vector2(x, 0)
		column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tools.add_child(column)
		var button := plain_button("Tool_%s" % id, Vector2.ZERO, Vector2(KitArt.TOOL) * S, KitArt.tool(str(process["picture"])), column)
		button.tooltip_text = UiKit.tip("%s: %s to %s" % [process["tool"], str(process["name"]).to_lower(),
			str(process["form_name"]).to_lower()])
		button.pressed.connect(func() -> void: _on_tool(id))
		button.set_drag_forwarding(Callable(),
			func(_at: Vector2, data: Variant) -> bool: return data is Dictionary and (data as Dictionary).has("material"),
			func(_at: Vector2, data: Variant) -> void: _put(id, str((data as Dictionary)["material"])))
		_fill_contents(column, process)
		_fill_dish(column, process)
		x += TOOL_STEP


## The places in a tool for what it takes, each with what lies there.
func _fill_contents(column: Control, process: Dictionary) -> void:
	var id := str(process["id"])
	var takes := int(process["takes"])
	var lying: Array = held.get(id, [])
	var wide := SLOT_STEP * takes - (SLOT_STEP - SLOT.x)
	var x := roundf((KitArt.TOOL.x * S - wide) / 2.0 / S) * S
	for i: int in range(takes):
		var slot := Button.new()
		slot.name = "Content_%s_%d" % [id, i]
		UiKit.rank_box(slot, false)
		slot.focus_mode = Control.FOCUS_NONE
		slot.position = Vector2(x + i * SLOT_STEP, CONTENTS_Y)
		slot.custom_minimum_size = SLOT
		slot.size = SLOT
		column.add_child(slot)
		if i >= lying.size():
			slot.disabled = true
			slot.modulate.a = 0.45
			slot.tooltip_text = UiKit.tip("Empty")
			continue
		var uid := int(lying[i])
		var kind := _kind_of(uid)
		var picture := TextureRect.new()
		picture.name = "Picture"
		picture.texture = ItemArt.picture(str(kind.get("item", "")))
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(picture)
		slot.tooltip_text = UiKit.tip("%s (click to take out)" % kind.get("name", "A material"))
		slot.pressed.connect(func() -> void: _take_out(id, uid))


## The dish under a tool: a heap for each aspect, with how many the bench holds.
func _fill_dish(column: Control, process: Dictionary) -> void:
	var form := str(process["form"])
	var stocks: Dictionary = (_view.get("stocks", {}) as Dictionary).get(form, {})
	var aspects: Array = _view.get("aspects", [])
	var wide := HEAP_STEP * aspects.size() - (HEAP_STEP - KitArt.HEAP.x * S)
	var x := roundf((KitArt.TOOL.x * S - wide) / 2.0 / S) * S
	for aspect: Dictionary in aspects:
		var id := str(aspect["id"])
		var count := int(stocks.get(id, 0))
		var colours: Array = ReadingKit.JARS.get(id, [P.STONE_2, P.STONE_1])
		var heap := TextureRect.new()
		heap.name = "Heap_%s_%s" % [form, id]
		heap.texture = KitArt.heap(colours[0], colours[1], count > 0)
		heap.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		heap.position = Vector2(x, DISH_Y)
		heap.mouse_filter = Control.MOUSE_FILTER_PASS
		heap.tooltip_text = UiKit.tip("%s: %d" % [_stock_words(form, id).capitalize(), count])
		column.add_child(heap)
		if count > 0:
			var label := UiKit.label(str(count), UiKit.INK, UiKit.SMALL_SIZE)
			label.name = "Count"
			label.position = Vector2(0, KitArt.HEAP.y * S - S)
			label.size = Vector2(KitArt.HEAP.x * S, 0)
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			heap.add_child(label)
		x += HEAP_STEP


## A jar on the rack for each recipe, as full as the stores hold of what it
## makes, dim while the stocks do not answer it.
func _fill_rack() -> void:
	UiKit.clear(rack)
	var made: Array = _view.get("recipes", [])
	if made.is_empty():
		return
	for shelf: int in range(ceili(made.size() / float(RACK_COLUMNS))):
		var on_shelf := mini(RACK_COLUMNS, made.size() - shelf * RACK_COLUMNS)
		var board := TextureRect.new()
		board.name = "RackBoard" if shelf == 0 else "RackBoard%d" % (shelf + 1)
		board.texture = KitArt.jar_rack(roundi(JAR_STEP * (on_shelf - 1) / S) + KitArt.JAR.x + 2)
		board.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		board.position = Vector2(-S, (KitArt.JAR.y - 2) * S + SHELF_STEP * shelf)
		board.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rack.add_child(board)
	for i: int in range(made.size()):
		var recipe: Dictionary = made[i]
		var id := str(recipe["id"])
		var colours: Array = ReadingKit.JARS.get(str(recipe["aspect"]), [P.STONE_2, P.STONE_1])
		var count := int(recipe["in_store"])
		var at := Vector2(JAR_STEP * (i % RACK_COLUMNS), SHELF_STEP * floori(i / float(RACK_COLUMNS)))
		var jar := plain_button("Recipe_%s" % id, at, Vector2(KitArt.JAR) * S,
			KitArt.jar(colours[0], colours[1], mini(count, KitArt.JAR_LEVELS)), rack)
		jar.modulate = Color.WHITE if bool(recipe["ready"]) else Color(0.75, 0.72, 0.7)
		jar.tooltip_text = UiKit.tip("%s: %d in store" % [recipe["name"], count])
		jar.pressed.connect(func() -> void: _on_jar(id))


## The tray: each kind of material in the stores, with how many are not
## lying in a tool. A kind is picked by a click, or dragged to a tool.
func _fill_tray() -> void:
	UiKit.clear(tray)
	var kinds: Array = _view.get("materials", [])
	var rows := clampi(ceili(kinds.size() / float(TRAY_COLUMNS)), TRAY_ROWS.x, TRAY_ROWS.y)
	var board := TextureRect.new()
	board.name = "TrayBoard"
	board.texture = KitArt.material_tray(TRAY_WIDE, roundi((TRAY_INSIDE.y * 2 + PLACE.y * rows) / S))
	board.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tray.add_child(board)
	if kinds.is_empty():
		var empty := UiKit.wrapped("No materials in the stores.", UiKit.TEXT_FAINT, UiKit.SMALL_SIZE)
		empty.name = "Empty"
		empty.position = TRAY_INSIDE
		empty.size = Vector2(TRAY_WIDE * S - TRAY_INSIDE.x * 2, 0)
		tray.add_child(empty)
		return
	var i := 0
	for kind: Dictionary in kinds:
		if i >= TRAY_COLUMNS * rows:
			break
		var item := str(kind["item"])
		var left := _left(kind).size()
		var at := TRAY_INSIDE + Vector2((i % TRAY_COLUMNS) * PLACE.x, floori(i / float(TRAY_COLUMNS)) * PLACE.y)
		var place := Button.new()
		place.name = "Material_%s" % item
		UiKit.rank_box(place, item == picked)
		place.focus_mode = Control.FOCUS_NONE
		place.position = at
		place.custom_minimum_size = PLACE - Vector2(6, 6)
		place.size = PLACE - Vector2(6, 6)
		place.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		place.tooltip_text = UiKit.tip("%s: %d" % [kind["name"], left])
		place.modulate = Color.WHITE if left > 0 else Color(1, 1, 1, 0.5)
		place.pressed.connect(func() -> void: _pick(item))
		place.set_drag_forwarding(func(_at: Vector2) -> Variant: return _material_drag(item), Callable(), Callable())
		var picture := TextureRect.new()
		picture.name = "Picture"
		picture.texture = ItemArt.picture(item)
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		picture.position = Vector2(roundf((place.size.x - 48) / 2.0 / S) * S, S)
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		place.add_child(picture)
		var label := UiKit.label(str(left), UiKit.TEXT, UiKit.SMALL_SIZE)
		label.name = "Count"
		label.position = Vector2(0, 48)
		label.size = Vector2(place.size.x, 0)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		place.add_child(label)
		tray.add_child(place)
		i += 1


# --- What the hand does -------------------------------------------------------------

## A tool clicked: the kind picked goes in while it has room; full, it is
## worked; empty with nothing picked, the book turns to its process.
func _on_tool(process_id: String) -> void:
	var process := _process_of(process_id)
	var lying: Array = held.get(process_id, [])
	if not picked.is_empty() and lying.size() < int(process["takes"]):
		_put(process_id, picked)
		return
	if lying.is_empty():
		book_turned.emit("process_" + process_id)
		note("Drop a material in %s, then click it to %s." % [str(process["tool"]).to_lower(), str(process["name"]).to_lower()])
		return
	if lying.size() < int(process["takes"]):
		note("%s takes %s. Drop another in." % [process["name"], _materials_words(int(process["takes"]))])
		return
	work_requested.emit(process_id, lying.duplicate())


## One of a kind of material goes in a tool, if it has room and the material
## suits it: dry for a tool that wants it, of one aspect in one that does.
func _put(process_id: String, item: String) -> void:
	var process := _process_of(process_id)
	var kind := _kind(item)
	var lying: Array = held.get(process_id, [])
	if process.is_empty() or kind.is_empty():
		return
	if lying.size() >= int(process["takes"]):
		note("%s is full. Click it to %s." % [process["tool"], str(process["name"]).to_lower()])
		return
	var left := _left(kind)
	if left.is_empty():
		note("The tray holds no more %s." % str(kind["name"]).to_lower())
		return
	if bool(process["dry"]) and not bool(kind["dry"]):
		note("%s is not dry enough for %s." % [kind["name"], str(process["tool"]).to_lower()])
		return
	if bool(process["same_aspect"]) and not lying.is_empty() and str(_kind_of(int(lying[0])).get("aspect", "")) != str(kind["aspect"]):
		note("%s needs materials of one aspect." % process["name"])
		return
	lying.append(int(left[0]))
	held[process_id] = lying
	# The last of a kind gone in, nothing is picked.
	if left.size() == 1 and picked == item:
		picked = ""
	if lying.size() >= int(process["takes"]):
		note("Click %s to %s it." % [str(process["tool"]).to_lower(), str(process["name"]).to_lower()])
	_fill_tools()
	_fill_tray()


func _take_out(process_id: String, uid: int) -> void:
	var lying: Array = held.get(process_id, [])
	lying.erase(uid)
	held[process_id] = lying
	_fill_tools()
	_fill_tray()


## A kind clicked in the tray is picked, or put down again.
func _pick(item: String) -> void:
	picked = "" if picked == item else item
	if not picked.is_empty():
		note("%s picked. Click a tool to drop one in." % _kind(item)["name"])
	_fill_tray()


func _material_drag(item: String) -> Variant:
	var kind := _kind(item)
	if kind.is_empty() or _left(kind).is_empty():
		return null
	var preview := TextureRect.new()
	preview.texture = ItemArt.picture(item)
	preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	preview.modulate.a = 0.85
	set_drag_preview(preview)
	return {"material": item}


## A jar clicked: one made, when the stocks answer the recipe; otherwise
## the note says what it needs and the book turns to its recipe.
func _on_jar(recipe_id: String) -> void:
	var recipe := _recipe(recipe_id)
	if recipe.is_empty():
		return
	if not bool(recipe["ready"]):
		var needs := PackedStringArray()
		for need: Dictionary in recipe["needs"]:
			needs.append(_stock_words(str(need["form"]), str(need["aspect"])))
		note("%s needs %s." % [recipe["name"], " and ".join(needs)])
		book_turned.emit("recipe_" + recipe_id)
		return
	make_requested.emit(recipe_id)


# --- Reading the view ---------------------------------------------------------------

func _process_of(process_id: String) -> Dictionary:
	for process: Dictionary in _view.get("processes", []):
		if str(process["id"]) == process_id:
			return process
	return {}


func _recipe(recipe_id: String) -> Dictionary:
	for recipe: Dictionary in _view.get("recipes", []):
		if str(recipe["id"]) == recipe_id:
			return recipe
	return {}


func _kind(item: String) -> Dictionary:
	for kind: Dictionary in _view.get("materials", []):
		if str(kind["item"]) == item:
			return kind
	return {}


func _kind_of(uid: int) -> Dictionary:
	for kind: Dictionary in _view.get("materials", []):
		if (kind["uids"] as Array).has(uid):
			return kind
	return {}


## A kind's materials in the stores that lie in no tool, by uid.
func _left(kind: Dictionary) -> Array:
	var lying := []
	for uids: Array in held.values():
		lying.append_array(uids)
	return (kind["uids"] as Array).filter(func(uid: Variant) -> bool: return not lying.has(int(uid)))


## A stock in words, such as "fire powder", or "any essence" for no aspect.
func _stock_words(form: String, aspect: String) -> String:
	var form_name := form
	for process: Dictionary in _view.get("processes", []):
		if str(process["form"]) == form:
			form_name = str(process["form_name"])
	var aspect_name := "any"
	for each: Dictionary in _view.get("aspects", []):
		if str(each["id"]) == aspect:
			aspect_name = str(each["name"])
	return "%s %s" % [aspect_name.to_lower(), form_name.to_lower()]


static func _materials_words(count: int) -> String:
	const WORDS := ["no", "one", "two", "three", "four", "five", "six", "seven", "eight"]
	return "%s material%s" % [WORDS[mini(count, 8)], "" if count == 1 else "s"]


# --- Effects ------------------------------------------------------------------------

func _glow(part: Control) -> void:
	var light := ColorRect.new()
	light.name = "Glow"
	light.color = Color(P.MAGIC_1, 0.7)
	light.position = part.global_position - global_position - Vector2(S, S) * 2.0
	light.size = part.size + Vector2(S, S) * 4.0
	light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_effects.add_child(light)
	if skip_moves or not is_inside_tree():
		light.queue_free()
		return
	var fade := light.create_tween()
	fade.tween_property(light, "color:a", 0.0, 0.6)
	fade.tween_callback(light.queue_free)
