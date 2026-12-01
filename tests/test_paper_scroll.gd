extends GutTest
## Scrolling on paper (SCL-3, SCL-6): the bar shows only when there is more
## than fits, Page Up and Page Down and the arrows scroll while the pointer is
## over it, the arrows wait while a text box has the focus, marks show more
## above and below, and a sheet redrawn while open keeps its place.

const UiKit := preload("res://ui/ui_kit.gd")
const Modal := preload("res://ui/modal.gd")
const PaperScroll := preload("res://ui/paper_scroll.gd")


func _tall_scroll(lines: int) -> PaperScroll:
	var scroll := UiKit.paper_scroll(4)
	scroll.size = Vector2(300, 200)
	scroll.custom_minimum_size = Vector2(300, 200)
	for i: int in range(lines):
		var label := UiKit.label("Line %d" % i)
		label.custom_minimum_size = Vector2(0, 30)
		scroll.list.add_child(label)
	add_child_autofree(scroll)
	return scroll


func test_the_bar_shows_only_when_there_is_more_than_fits() -> void:
	var short := _tall_scroll(3)
	var long := _tall_scroll(40)
	await wait_process_frames(3)
	assert_false(short.get_v_scroll_bar().visible, "three lines fit")
	assert_true(long.get_v_scroll_bar().visible, "forty do not")
	assert_gte(long.get_v_scroll_bar().size.x, 10.0, "the bar is easy to grab")


func test_keys_scroll_only_while_the_pointer_is_over_it() -> void:
	var scroll := _tall_scroll(40)
	await wait_process_frames(3)
	var inside: Control = scroll.list.get_child(0)
	assert_false(scroll.handle_key(KEY_PAGEDOWN, null, null), "not with the pointer elsewhere")
	assert_true(scroll.handle_key(KEY_PAGEDOWN, inside, null))
	assert_gt(scroll.scroll_vertical, 100, "a page down")
	var after_page := scroll.scroll_vertical
	assert_true(scroll.handle_key(KEY_DOWN, inside, null))
	assert_gt(scroll.scroll_vertical, after_page, "a line down")
	var notes := TextEdit.new()
	add_child_autofree(notes)
	assert_false(scroll.handle_key(KEY_DOWN, inside, notes), "the arrows wait while a text box has the focus")
	assert_true(scroll.handle_key(KEY_PAGEUP, inside, notes), "Page Up still works")


func test_marks_show_more_above_and_below() -> void:
	var scroll := _tall_scroll(40)
	await wait_process_frames(3)
	var above := scroll.find_child("MoreAbove", true, false) as Control
	var below := scroll.find_child("MoreBelow", true, false) as Control
	if above == null:
		above = scroll.get_child(1, true) as Control
		below = scroll.get_child(2, true) as Control
	assert_false(above.visible, "nothing above at the top")
	assert_true(below.visible, "more below")
	scroll.scroll_vertical = 10000
	await wait_process_frames(2)
	assert_true(above.visible, "more above at the bottom")
	assert_false(below.visible, "nothing below")


func test_a_sheet_redrawn_while_open_keeps_its_place() -> void:
	var sheet := Modal.new(500.0)
	add_child_autofree(sheet)
	var fill := func() -> void:
		sheet.clear_sheet()
		sheet.add_heading("A long list")
		for i: int in range(60):
			var label := UiKit.label("Row %d" % i)
			label.custom_minimum_size = Vector2(0, 30)
			sheet.body.add_child(label)
		sheet.add_buttons([UiKit.button("Close", "Close")])
		sheet.open()
	fill.call()
	await wait_process_frames(4)
	assert_true(sheet.middle.get_v_scroll_bar().visible, "the list scrolls")
	assert_lte(sheet.panel.size.y, 680.0, "the sheet is never taller than 680")
	sheet.middle.scroll_vertical = 300
	fill.call()
	await wait_process_frames(4)
	assert_eq(sheet.middle.scroll_vertical, 300, "it keeps its place")
	sheet.close()
	fill.call()
	await wait_process_frames(4)
	assert_eq(sheet.middle.scroll_vertical, 0, "opened afresh, it starts at the top")
