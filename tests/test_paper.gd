extends GutTest
## The sheet every document is printed on (PAPER-1 to PAPER-9): blocks flow
## into pages and nothing scrolls, text splits between lines, the foot is on
## every page, pages turn by corner and by key, and stamps stay on the page
## they were pressed on.

const Picture := preload("res://ui/picture.gd")
const Paper := preload("res://ui/paper/paper.gd")
const Page := preload("res://ui/paper/page.gd")
const UiKit := preload("res://ui/ui_kit.gd")
const MainScene := preload("res://ui/main.tscn")
const H := preload("res://tests/helpers.gd")


func before_each() -> void:
	Paper.quick = true


func after_all() -> void:
	Paper.quick = false


func _paper(kind: String = "form") -> Paper:
	var paper := Paper.new(kind)
	add_child_autofree(paper)
	paper.open()
	return paper


func _block(named: String, height: float) -> Control:
	var block := Control.new()
	block.name = named
	block.custom_minimum_size = Vector2(0, height)
	return block


func _on_page(paper: Paper, block: Control) -> bool:
	return block.position.x > Page.AWAY.x / 2.0 and Rect2(Vector2.ZERO, paper.body.page_size).grow(1.0).encloses(
		Rect2(block.position, block.size * block.scale))


## The numbered lines a paragraph shows on the page now showing.
func _lines_showing(paper: Paper) -> Array[String]:
	var out: Array[String] = []
	for child: Node in paper.body.get_children():
		var label := child as Label
		if label == null or label.position.x < Page.AWAY.x / 2.0:
			continue
		var from := label.lines_skipped
		var count := label.max_lines_visible if label.max_lines_visible >= 0 else label.get_line_count() - from
		var all := label.text.split("\n")
		for i: int in range(from, from + count):
			out.append(all[i])
	return out


func test_a_short_paper_is_one_page_with_no_corners() -> void:
	var paper := _paper()
	paper.add_heading("A short one")
	paper.add_text("Two lines of print.")
	paper.lay_out()
	assert_eq(paper.page_count(), 1)
	assert_false((paper.get_node("TurnOn") as Control).visible)
	assert_false((paper.get_node("TurnBack") as Control).visible)
	assert_false((paper.get_node("PageCount") as Control).visible)


func test_blocks_flow_into_pages_and_none_is_split_or_lost() -> void:
	var paper := _paper()
	var blocks: Array[Control] = []
	for i: int in 12:
		var block := _block("Block_%d" % i, 150.0)
		blocks.append(block)
		paper.add_block(block)
	paper.lay_out()
	assert_gt(paper.page_count(), 1, "twelve tall blocks need more than a page")
	var seen := {}
	for index: int in paper.page_count():
		paper.turn_to(index)
		for block: Control in blocks:
			if block.position.x > Page.AWAY.x / 2.0:
				assert_false(seen.has(block.name), "%s is on one page only" % block.name)
				seen[block.name] = index
				assert_true(_on_page(paper, block), "%s lies whole on page %d" % [block.name, index])
	assert_eq(seen.size(), blocks.size(), "every block is on some page")
	var last := -1
	for block: Control in blocks:
		assert_true(int(seen[block.name]) >= last, "the blocks keep their order")
		last = int(seen[block.name])
	assert_eq(paper.overflowed().size(), 0)


func test_no_paper_holds_a_scroll_container() -> void:
	var paper := _paper()
	for i: int in 30:
		paper.add_text("Line %d of a long paper." % i)
	paper.lay_out()
	assert_eq(paper.find_children("*", "ScrollContainer", true, false).size(), 0)
	assert_gt(paper.page_count(), 1)


func test_a_paragraph_splits_between_lines_and_never_loses_or_repeats_one() -> void:
	var paper := _paper("slip")
	var lines: Array[String] = []
	for i: int in 70:
		lines.append("line %d" % i)
	paper.add_text("\n".join(lines))
	paper.lay_out()
	assert_gt(paper.page_count(), 1, "seventy lines do not fit a slip")
	var read: Array[String] = []
	for index: int in paper.page_count():
		paper.turn_to(index)
		var here := _lines_showing(paper)
		assert_gt(here.size(), 0, "page %d shows some of it" % index)
		read.append_array(here)
	assert_eq(read, lines, "each line once, in order")


func test_a_split_paragraph_piece_lies_inside_the_page() -> void:
	var paper := _paper("slip")
	var lines: Array[String] = []
	for i: int in 70:
		lines.append("line %d" % i)
	paper.add_text("\n".join(lines))
	paper.lay_out()
	for index: int in paper.page_count():
		paper.turn_to(index)
		for child: Node in paper.body.get_children():
			var label := child as Label
			if label != null and label.position.x > Page.AWAY.x / 2.0:
				assert_true(label.position.y + label.size.y <= paper.body.page_size.y + 1.0, "page %d's piece ends on the page" % index)


func test_a_new_page_starts_where_it_is_asked_for() -> void:
	var paper := _paper()
	var first := _block("First", 60.0)
	var second := _block("Second", 60.0)
	paper.add_block(first)
	paper.start_page()
	paper.add_block(second)
	paper.lay_out()
	assert_eq(paper.page_count(), 2)
	assert_eq(paper.body.page_of(first), 0)
	assert_eq(paper.body.page_of(second), 1)


func test_the_foot_is_on_every_page() -> void:
	var paper := _paper()
	for i: int in 12:
		paper.add_block(_block("Block_%d" % i, 150.0))
	var seal := UiKit.button("Seal")
	seal.name = "Seal"
	paper.add_buttons([seal])
	paper.lay_out()
	assert_gt(paper.page_count(), 1)
	for index: int in paper.page_count():
		paper.turn_to(index)
		assert_true(paper.foot.visible and seal.is_visible_in_tree(), "the foot shows on page %d" % index)
		assert_true(Rect2(Vector2.ZERO, paper.sheet_size()).encloses(Rect2(paper.foot.position, paper.foot.size)), "and lies on the sheet")
		assert_true(paper.body.position.y + paper.body.page_size.y <= paper.foot.position.y, "the page ends above the foot")


func test_the_corners_turn_the_page() -> void:
	var paper := _paper()
	for i: int in 12:
		paper.add_block(_block("Block_%d" % i, 150.0))
	paper.lay_out()
	var on := paper.get_node("TurnOn") as TextureButton
	var back := paper.get_node("TurnBack") as TextureButton
	assert_true(on.visible, "a later page: the corner to turn on shows")
	assert_false(back.visible, "nothing before the first page")
	watch_signals(paper)
	on.pressed.emit()
	assert_eq(paper.page, 1)
	assert_signal_emitted_with_parameters(paper, "page_turned", [1])
	assert_true(back.visible)
	assert_eq((paper.get_node("PageCount") as Label).text, "2 of %d" % paper.page_count())
	back.pressed.emit()
	assert_eq(paper.page, 0)
	paper.turn_to(99)
	assert_eq(paper.page, paper.page_count() - 1, "never past the last page")
	assert_false(on.visible)
	paper.turn_to(-5)
	assert_eq(paper.page, 0)


func test_the_arrow_and_page_keys_turn_the_page() -> void:
	var paper := _paper()
	for i: int in 12:
		paper.add_block(_block("Block_%d" % i, 150.0))
	paper.lay_out()
	assert_true(paper.turn_by_key(KEY_RIGHT))
	assert_eq(paper.page, 1, "Right turns on")
	assert_true(paper.turn_by_key(KEY_PAGEDOWN))
	assert_eq(paper.page, 2, "Page Down turns on")
	assert_true(paper.turn_by_key(KEY_LEFT))
	assert_eq(paper.page, 1, "Left turns back")
	assert_true(paper.turn_by_key(KEY_PAGEUP))
	assert_eq(paper.page, 0, "Page Up turns back")
	assert_false(paper.turn_by_key(KEY_LEFT), "nothing before the first")
	assert_false(paper.turn_by_key(KEY_A), "other keys are not the paper's")
	paper.turn_to(paper.page_count() - 1)
	assert_false(paper.turn_by_key(KEY_RIGHT), "nothing after the last")


func test_keys_turn_only_the_paper_under_the_pointer_and_not_while_writing() -> void:
	var paper := _paper()
	for i: int in 12:
		paper.add_block(_block("Block_%d" % i, 150.0))
	paper.lay_out()
	paper.lay_at(Vector2(-4000, -4000))
	var key := InputEventKey.new()
	key.keycode = KEY_RIGHT
	key.pressed = true
	# Another paper lies under the pointer: the keys are that one's.
	var other := _paper()
	other.add_text("One page.")
	other.lay_at(get_viewport().get_mouse_position() - Vector2(40, 40))
	other.open()
	paper._input(key)
	assert_eq(paper.page, 0, "the pointer is over another paper")


func test_the_page_is_kept_across_a_redraw() -> void:
	var paper := _paper()
	for i: int in 12:
		paper.add_block(_block("Block_%d" % i, 150.0))
	paper.lay_out()
	paper.turn_to(1)
	paper.clear()
	for i: int in 12:
		paper.add_block(_block("Again_%d" % i, 150.0))
	paper.open()
	paper.lay_out()
	assert_eq(paper.page, 1, "a redraw of an open paper keeps the page")
	paper.close()
	for i: int in 12:
		paper.add_block(_block("Third_%d" % i, 150.0))
	paper.open()
	paper.lay_out()
	assert_eq(paper.page, 0, "a paper opened afresh starts at its first page")


func test_a_paper_that_opens_at_its_end_shows_the_last_page() -> void:
	var paper := Paper.new("sheet")
	paper.opens_at_end = true
	add_child_autofree(paper)
	for i: int in 30:
		paper.add_block(_block("Block_%d" % i, 150.0))
	paper.open()
	paper.lay_out()
	await wait_process_frames(2)
	assert_eq(paper.page, paper.page_count() - 1)
	paper.turn_to(0)
	paper.add_block(_block("More", 150.0))
	paper.lay_out()
	assert_eq(paper.page, 0, "once the player has turned, it stays where they put it")


func test_stamp_marks_stay_on_the_page_they_were_pressed_on() -> void:
	var paper := _paper()
	for i: int in 12:
		paper.add_block(_block("Block_%d" % i, 150.0))
	paper.lay_out()
	paper.add_mark("APPROVED", Vector2(200, 300), -6.0)
	await wait_process_frames(2)
	assert_eq(paper.marks().size(), 1)
	paper.turn_to(1)
	await wait_process_frames(2)
	assert_eq(paper.marks().size(), 0, "page two has no mark")
	paper.add_mark("DENIED", Vector2(220, 400), 5.0)
	await wait_process_frames(2)
	assert_eq(paper.marks().size(), 1)
	assert_eq(str(paper.marks()[0].name), "Mark_DENIED")
	paper.turn_to(0)
	await wait_process_frames(2)
	assert_eq(paper.marks().size(), 1)
	assert_eq(str(paper.marks()[0].name), "Mark_APPROVED")


func test_marks_are_shown_by_page_and_kept_on_the_sheet() -> void:
	var paper := _paper()
	for i: int in 12:
		paper.add_block(_block("Block_%d" % i, 150.0))
	paper.lay_out()
	paper.show_marks({0: [{"stamp": "FILED", "x": -500.0, "y": 99999.0, "tilt": 3.0}], 1: [{"stamp": "PAID", "x": 90.0, "y": 90.0}]})
	await wait_process_frames(2)
	assert_eq(paper.marks().size(), 1)
	var mark := paper.marks()[0]
	assert_true(Rect2(Vector2.ZERO, paper.sheet_size()).grow(60.0).has_point(mark.position), "a mark from off the sheet is brought onto it")
	paper.turn_to(1)
	await wait_process_frames(2)
	assert_eq(str(paper.marks()[0].name), "Mark_PAID")


func test_the_screen_keeps_marks_by_page_and_an_old_saves_marks_are_on_page_0() -> void:
	var main: Node = MainScene.instantiate()
	main.start_seed = 11
	main.stamp_seconds = 0.0
	main.use_settings = false
	main.skip_moves = true
	add_child_autofree(main)
	await wait_process_frames(2)
	# An old save keeps marks under the paper's bare key.
	main.layout.add_stamp("file:old", "FILED", Vector2(100, 100))
	main.layout.add_stamp("file:old#1", "SEEN", Vector2(120, 130))
	var by_page: Dictionary = main._marks_by_page("file:old")
	assert_eq((by_page.get(0, []) as Array).size(), 1, "the bare key is page 0")
	assert_eq(str(by_page[0][0]["stamp"]), "FILED")
	assert_eq(str(by_page[1][0]["stamp"]), "SEEN")
	assert_false(main._marks_by_page("file:other").has(0), "another paper's marks are not this one's")


func test_putting_a_paper_down_closes_it_and_says_so() -> void:
	var paper := _paper()
	paper.add_text("Words.")
	watch_signals(paper)
	paper.put_away()
	assert_false(paper.visible)
	assert_signal_emit_count(paper, "put_down", 1)
	paper.put_away()
	assert_signal_emit_count(paper, "put_down", 1, "a closed paper is not put down again")


func test_a_dragged_paper_stays_where_it_is_let_go_and_is_never_put_away() -> void:
	var paper := _paper()
	paper.lay_at(Vector2(300, 100))
	watch_signals(paper)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.global_position = Vector2(400, 200)
	paper._gui_input(press)
	var motion := InputEventMouseMotion.new()
	motion.global_position = Vector2(440, 200)
	paper._gui_input(motion)
	assert_eq(paper.position, Vector2(340, 100), "it follows the hand")
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	paper._gui_input(release)
	assert_eq(paper.position, Vector2(340, 100), "let go, it stays there")
	assert_true(paper.moved_by_hand)
	paper.lay_at(Vector2(300, 100))
	assert_eq(paper.position, Vector2(340, 100), "and the desk being tidied does not move it back")
	# Dragged far off, it stops with enough inside the picture to take hold of.
	paper._gui_input(press)
	motion.global_position = Vector2(9000, 9000)
	paper._gui_input(motion)
	paper._gui_input(release)
	assert_true(paper.visible, "moving a paper never puts it away")
	assert_signal_not_emitted(paper, "put_down")
	assert_lte(paper.position.x, Picture.BASE.x - Paper.KEEP_IN)
	assert_lte(paper.position.y, Picture.BASE.y - Paper.KEEP_IN)
	# Put away and opened again, it lies where it is laid.
	paper.close()
	paper.lay_at(Vector2(300, 100))
	paper.open()
	assert_eq(paper.position, Vector2(300, 100))


func test_every_kind_has_its_size_at_three_screen_pixels_to_one() -> void:
	for kind: String in Paper.SIZES:
		var paper := Paper.new(kind)
		autofree(paper)
		var across := 2 if kind == "ledger" else 1
		assert_eq(paper.sheet_size(), Vector2(Paper.SIZES[kind]) * 3.0 * Vector2(across, 1), kind)
		assert_true(paper.sheet_size().y <= 1080.0, "%s fits the stage" % kind)


func test_the_note_sits_above_the_foot() -> void:
	var paper := _paper()
	paper.add_text("Words.")
	paper.add_buttons([UiKit.button("Seal")])
	paper.note("Not while the hall is closed.")
	paper.lay_out()
	var note := paper.get_node("Note") as Label
	assert_true(note.visible)
	assert_eq(paper.note_text(), "Not while the hall is closed.")
	assert_true(note.position.y + note.size.y <= paper.foot.position.y + 0.5)
	paper.note("")
	assert_false(note.visible)
