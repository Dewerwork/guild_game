extends GutTest
## The tags' marks (quest slip brief QS2): every tag in the data has one, the
## same tag and ink always paint the same picture, and no two are alike.

const H := preload("res://tests/helpers.gd")
const TagMarks := preload("res://ui/art/tag_marks.gd")


func test_every_tag_in_the_data_has_a_mark() -> void:
	var data := H.content_data()
	assert_gt(data.tags.size(), 0)
	for tag: String in data.tags:
		assert_true(TagMarks.has_mark(tag), "%s has no mark in ui/art/tag_marks.gd" % tag)


func test_each_grid_is_nine_by_nine() -> void:
	for tag: String in TagMarks.GRIDS:
		var rows: Array = TagMarks.GRIDS[tag]
		assert_eq(rows.size(), TagMarks.SIZE, tag)
		for row: Variant in rows:
			assert_eq(str(row).length(), TagMarks.SIZE, tag)


func test_the_same_tag_and_ink_paint_the_same_picture() -> void:
	var first := TagMarks.image("undead", Color.BLACK)
	var again := TagMarks.image("undead", Color.BLACK)
	assert_eq(first.get_data(), again.get_data())
	assert_eq(TagMarks.mark("undead", Color.BLACK), TagMarks.mark("undead", Color.BLACK), "kept once painted")
	var red := TagMarks.image("undead", Color.RED)
	assert_eq(red.get_pixel(2, 0), Color.RED, "painted in the ink asked for")
	assert_eq(red.get_pixel(0, 0).a, 0.0, "on clear")


func test_no_two_marks_are_alike() -> void:
	var seen := {}
	for tag: String in TagMarks.GRIDS:
		var key := "".join(PackedStringArray(TagMarks.GRIDS[tag]))
		assert_false(seen.has(key), "%s looks like %s" % [tag, seen.get(key, "")])
		seen[key] = tag


func test_a_tag_with_no_grid_paints_a_ring_and_does_not_break() -> void:
	assert_false(TagMarks.has_mark("not_a_tag"))
	var ring := TagMarks.image("not_a_tag", Color.BLACK)
	assert_eq(ring.get_size(), Vector2i(TagMarks.SIZE, TagMarks.SIZE))
	assert_eq(ring.get_pixel(4, 0), Color.BLACK)
	assert_eq(TagMarks.mark("not_a_tag", Color.BLACK).get_size(), Vector2(27, 27))
