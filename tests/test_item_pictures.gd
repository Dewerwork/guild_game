extends GutTest
## The item pictures (docs/design/item-pictures-build-brief.md): every item
## and furnishing has a drawing of its own, in ui/art/item_pictures.json, and
## no drawing is left over; each is 16 rows of 16 letters in the palette's
## colours with room round it for the outline; no two look alike; worn,
## sound and fine differ; every piece a plot's band brings back is drawn as
## the parcel, and an id nobody knows as the crate.

const ItemArt := preload("res://ui/art/item_art.gd")
const P := preload("res://ui/art/palette.gd")

## Every pair of drawings differs in at least this many pixels of shape,
## colour aside. The closest pair, two rings, differs in 10.
const MIN_SHAPE_DIFFERENCE := 8

var _data: GameData
## The drawings as the file has them, colours by their names.
var _doc: Dictionary


func before_all() -> void:
	_data = GameData.load_default()
	_doc = JSON.parse_string(FileAccess.get_file_as_string(ItemArt.DRAWINGS))


## Every drawing as the file has it, by name, with the plot find's and the crate's.
func _all_drawings() -> Dictionary:
	var all: Dictionary = (_doc["pictures"] as Dictionary).duplicate()
	all["(plot find)"] = _doc["plot_find"]
	all["(crate)"] = _doc["fallback"]
	return all


func test_every_item_and_furnishing_has_a_drawing_and_none_is_left_over() -> void:
	assert_gt(_data.items.size(), 80)
	for item_id: Variant in _data.items:
		assert_true(ItemArt.pictures().has(str(item_id)), "%s has a drawing" % item_id)
	assert_eq(_data.furnishings.size(), 8)
	for furnishing_id: Variant in _data.furnishings:
		assert_true(ItemArt.pictures().has(str(furnishing_id)), "%s has a drawing" % furnishing_id)
	var reagents: Array = Reading.reagents(_data).map(func(record: Dictionary) -> String: return str(record["id"]))
	for drawing_id: String in ItemArt.pictures():
		assert_true(_data.items.has(drawing_id) or _data.furnishings.has(drawing_id) or reagents.has(drawing_id),
			"%s is the drawing of an item, a furnishing or a reagent" % drawing_id)


func test_each_drawing_is_sixteen_rows_of_sixteen_in_the_palette_with_room_for_its_outline() -> void:
	var colours := (P as Script).get_script_constant_map()
	var drawings := _all_drawings()
	for drawing_id: String in drawings:
		var entry: Dictionary = drawings[drawing_id]
		var key: Dictionary = entry["key"]
		var rows: Array = entry["rows"]
		assert_eq(rows.size(), ItemArt.SIZE, "%s has 16 rows" % drawing_id)
		var used := {}
		for y: int in range(rows.size()):
			var row: String = rows[y]
			assert_eq(row.length(), ItemArt.SIZE, "%s, row %d, is 16 letters" % [drawing_id, y])
			for x: int in range(row.length()):
				var letter := row[x]
				if letter == ".":
					continue
				assert_true(letter == "#" or key.has(letter), "%s: %s is in its key" % [drawing_id, letter])
				used[letter] = true
				assert_true(x > 0 and y > 0 and x < ItemArt.SIZE - 1 and y < ItemArt.SIZE - 1,
					"%s leaves its edge empty, for the outline (%d, %d)" % [drawing_id, x, y])
		for letter: String in key:
			assert_true(used.has(letter), "%s uses %s" % [drawing_id, letter])
			assert_true(colours.get(str(key[letter])) is Color, "%s: %s, %s, is a colour of the palette" % [drawing_id, letter, key[letter]])


func test_no_two_drawings_look_alike() -> void:
	var drawings := _all_drawings()
	var shapes := {}
	for drawing_id: String in drawings:
		var shape := PackedByteArray()
		for row: String in drawings[drawing_id]["rows"]:
			for x: int in range(row.length()):
				shape.append(0 if row[x] == "." else 1)
		shapes[drawing_id] = shape
	var ids: Array = shapes.keys()
	var closest := ItemArt.SIZE * ItemArt.SIZE
	for i: int in range(ids.size()):
		var a: PackedByteArray = shapes[ids[i]]
		for j: int in range(i + 1, ids.size()):
			var b: PackedByteArray = shapes[ids[j]]
			var differ := 0
			for n: int in range(a.size()):
				if a[n] != b[n]:
					differ += 1
			closest = mini(closest, differ)
			if differ < MIN_SHAPE_DIFFERENCE:
				fail_test("%s and %s differ in only %d pixels" % [ids[i], ids[j], differ])
	assert_gte(closest, MIN_SHAPE_DIFFERENCE)


func test_worn_sound_and_fine_differ_for_every_item_and_fine_catches_the_light() -> void:
	for item_id: Variant in _data.items:
		var id := str(item_id)
		var worn := ItemArt.image(id, "worn")
		var sound := ItemArt.image(id, "sound")
		var fine := ItemArt.image(id, "fine")
		assert_ne(worn.get_data(), sound.get_data(), "%s looks worn" % id)
		assert_ne(fine.get_data(), sound.get_data(), "%s looks fine" % id)
		assert_ne(worn.get_data(), fine.get_data(), "%s, worn and fine" % id)
		var glints := 0
		for y: int in range(ItemArt.SIZE):
			for x: int in range(ItemArt.SIZE):
				if fine.get_pixel(x, y) == Color.WHITE:
					glints += 1
		assert_between(glints, 1, 3, "%s has a glint" % id)


func test_every_plot_find_is_drawn_as_the_parcel() -> void:
	var find := PlotContent.LOOT_PREFIX + "a_piece"
	var other := PlotContent.LOOT_PREFIX + "another_piece"
	assert_true(ItemArt.has_picture(find))
	assert_eq(ItemArt.drawing(find)["rows"], _doc["plot_find"]["rows"])
	for wear: String in ["worn", "sound", "fine"]:
		assert_eq(ItemArt.image(find, wear).get_data(), ItemArt.image(other, wear).get_data(), "plot finds look alike")
		assert_ne(ItemArt.image(find, wear).get_data(), ItemArt.image("nobody_knows", wear).get_data(),
			"a plot find is not the crate")
	assert_not_null(ItemArt.picture(find))


func test_an_id_nobody_knows_is_drawn_as_the_crate() -> void:
	assert_false(ItemArt.has_picture("nobody_knows"))
	assert_eq(ItemArt.drawing("nobody_knows")["rows"], _doc["fallback"]["rows"])
	assert_eq(ItemArt.image("nobody_knows").get_data(), ItemArt.image("nor_this").get_data())
	assert_not_null(ItemArt.picture("nobody_knows"))
	assert_eq(ItemArt.picture("nobody_knows").get_size(), Vector2(48, 48), "drawn at three times the art grid")
