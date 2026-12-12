extends GutTest
## Speech bubbles in scenes (UX-C1 to UX-C5): opaque, a column for each
## speaker, never two overlapping, every tail kept, name tags hidden under a
## bubble, and the clerk's lines at the right edge.

const Bubbles := preload("res://ui/bubbles.gd")
const UiKit := preload("res://ui/ui_kit.gd")

var bubbles: Bubbles


func before_each() -> void:
	bubbles = Bubbles.new()
	bubbles.fade_seconds = 0.0
	add_child_autofree(bubbles)


func _line(text: String, index: int = 0, more: Dictionary = {}) -> Dictionary:
	var out := {"speaker": "someone", "name": "Someone", "text": text, "index": index}
	out.merge(more)
	return out


func _rect(bubble: Control) -> Rect2:
	return Rect2(bubble.position, bubble.size)


func _no_two_overlap() -> bool:
	var shown := bubbles.shown()
	for i: int in shown.size():
		for j: int in range(i + 1, shown.size()):
			if _rect(shown[i]).intersects(_rect(shown[j])):
				return false
	return true


func _opaque(bubble: Control) -> bool:
	var node: CanvasItem = bubble
	while node != null and node != bubbles.get_parent():
		if node.modulate.a < 1.0 or node.self_modulate.a < 1.0:
			return false
		node = node.get_parent() as CanvasItem
	var box := bubble.get_theme_stylebox("panel") as StyleBoxFlat
	return box == null or (box.bg_color.a >= 1.0 and box.border_color.a >= 1.0)


func test_a_bubble_is_fully_opaque_in_one_of_two_styles() -> void:
	var theirs := bubbles.say(_line("Morning."), Vector2(600, 500))
	var mine := bubbles.say(_line("Morning to you.", 1), Vector2.ZERO, true)
	assert_true(_opaque(theirs))
	assert_true(_opaque(mine))
	assert_eq((theirs.get_theme_stylebox("panel") as StyleBoxFlat).bg_color, UiKit.SPEECH_PAPER)
	assert_eq((mine.get_theme_stylebox("panel") as StyleBoxFlat).bg_color, UiKit.CLERK_PAPER)
	assert_eq(UiKit.SPEECH_PAPER.a, 1.0)
	assert_eq(UiKit.CLERK_PAPER.a, 1.0)
	assert_eq((theirs.get_node("BubbleText") as Label).text, "Morning.")


func test_each_speaker_has_a_column_above_their_head_newest_lowest() -> void:
	var head := Vector2(600, 500)
	var first := bubbles.say(_line("One.", 0), head)
	var second := bubbles.say(_line("Two.", 1), head)
	var third := bubbles.say(_line("Three.", 2), head)
	assert_eq(bubbles.texts(), ["One.", "Two.", "Three."])
	assert_true(third.position.y > second.position.y and second.position.y > first.position.y, "the newest is the lowest")
	assert_true(third.position.y + third.size.y <= head.y, "the column stands above the head")
	for bubble: Control in [first, second, third]:
		assert_almost_eq(bubble.position.x + bubble.size.x / 2.0, head.x, 1.0, "each is centred on the speaker")
	assert_true(_no_two_overlap())


func test_a_speaker_keeps_three_and_the_oldest_leaves() -> void:
	var head := Vector2(600, 600)
	for i: int in 5:
		bubbles.say(_line("Line %d." % i, i), head)
	assert_eq(bubbles.texts(), ["Line 2.", "Line 3.", "Line 4."])
	assert_eq(bubbles.shown().size(), Bubbles.KEEP)
	assert_true(_no_two_overlap())


func test_two_speakers_side_by_side_never_overlap() -> void:
	var left := Vector2(700, 500)
	var right := Vector2(860, 500)
	var long := "A long line that would run wide across the hall if nobody stood in its way at all."
	for i: int in 4:
		bubbles.say(_line(long, i * 2), left)
		assert_true(_no_two_overlap(), "after the left one speaks, round %d" % i)
		bubbles.say(_line(long, i * 2 + 1), right)
		assert_true(_no_two_overlap(), "after the right one speaks, round %d" % i)
	assert_gt(bubbles.shown().size(), 0, "whoever spoke last still shows")
	assert_eq(bubbles.texts()[-1], long)


func test_a_bubble_stays_with_its_speaker_when_it_must_narrow() -> void:
	var left := Vector2(700, 500)
	var right := Vector2(900, 500)
	bubbles.say(_line("Short.", 0), left)
	var crowded := bubbles.say(_line("A long line that would run wide across the hall if nobody stood in its way.", 1), right)
	assert_true(crowded.size.x < Bubbles.MAX_WIDTH, "it narrows before anything else gives way")
	assert_almost_eq(crowded.position.x + crowded.size.x / 2.0, right.x, 1.0, "it does not move off its speaker")
	assert_true(_no_two_overlap())


func test_every_bubble_keeps_its_tail() -> void:
	var a := Vector2(500, 500)
	var b := Vector2(1100, 400)
	for i: int in 3:
		bubbles.say(_line("From the first, %d." % i, i), a)
		bubbles.say(_line("From the second, %d." % i, 10 + i), b)
	bubbles.say(_line("And the clerk.", 20), Vector2.ZERO, true)
	assert_eq(bubbles.shown().size(), 7)
	for bubble: Control in bubbles.shown():
		var tail := bubbles.tail_of(bubble)
		assert_not_null(tail, "%s has a tail" % bubble.name)
		assert_true(tail.visible)
		assert_eq(tail._points.size(), 3, "and it is drawn")
		assert_true(tail._points[2].y > bubble.size.y, "pointing down out of the bubble")


func test_the_clerks_lines_stack_at_the_right_edge_above_the_rack() -> void:
	var first := bubbles.say(_line("Sit down.", 0), Vector2(300, 300), true)
	var second := bubbles.say(_line("And tell me all of it.", 1), Vector2(300, 300), true)
	for bubble: Control in [first, second]:
		assert_almost_eq(bubble.position.x + bubble.size.x, Bubbles.CLERK_AT.x, 1.0, "flush to the right")
		assert_true(bubble.position.y + bubble.size.y <= Bubbles.CLERK_AT.y, "above the rack")
	assert_true(second.position.y > first.position.y, "newest lowest")
	var tail := bubbles.tail_of(second)
	assert_true(tail._points[2].x > second.size.x, "the tail points down and right")


func test_bubbles_stay_inside_the_picture() -> void:
	var long := "A long line said right at the edge of the hall where there is little room for it."
	bubbles.say(_line(long, 0), Vector2(10, 40))
	bubbles.say(_line(long, 1), Vector2(1915, 1070))
	for bubble: Control in bubbles.shown():
		assert_true(Rect2(Vector2.ZERO, Bubbles.PICTURE).encloses(_rect(bubble)), "%s is in the picture" % bubble.name)
		assert_true(bubble.position.x >= Bubbles.EDGE - 0.5 and bubble.position.y >= Bubbles.EDGE - 0.5)


func test_people_at_a_table_get_narrower_bubbles() -> void:
	var long := "A long line said over a table where four people sit close together and all talk."
	var wide := bubbles.say(_line(long, 0), Vector2(500, 800))
	bubbles.clear()
	var small := bubbles.say(_line(long, 1), Vector2(500, 800), false, true)
	assert_true(small.size.x <= Bubbles.TABLE_WIDTH)
	assert_true(wide.size.x > small.size.x)


func test_a_name_tag_under_a_bubble_is_hidden_and_comes_back() -> void:
	var tag := Label.new()
	tag.text = "Jory Brask"
	tag.position = Vector2(540, 440)
	tag.size = Vector2(120, 24)
	tag.add_to_group(Bubbles.TAG_GROUP)
	add_child_autofree(tag)
	var far := Label.new()
	far.text = "Mirabel Lune"
	far.position = Vector2(1400, 900)
	far.size = Vector2(120, 24)
	far.add_to_group(Bubbles.TAG_GROUP)
	add_child_autofree(far)
	bubbles.say(_line("I will be in the yard.", 0), Vector2(600, 480))
	assert_eq(tag.modulate.a, 0.0, "the tag the bubble covers is hidden")
	assert_eq(far.modulate.a, 1.0, "one elsewhere is not")
	bubbles.clear()
	assert_eq(tag.modulate.a, 1.0, "and it comes back when the bubble goes")


func test_narration_is_a_line_with_no_bubble_or_tail() -> void:
	var told := bubbles.say({"speaker": "narrator", "text": "The door bangs.", "index": 4}, Vector2(600, 500))
	assert_true(told is Label)
	assert_null(bubbles.tail_of(told))
	assert_eq(str(told.name), "Bubble_4")


func test_asides_and_lies_show_inside_the_bubble() -> void:
	var bubble := bubbles.say(_line("It was dark.", 0, {"aside": "They look away.", "mark": "italics"}), Vector2(600, 500))
	var aside := bubble.get_node("BubbleAside") as Label
	assert_eq(aside.text, "They look away.")
	assert_true(Rect2(Vector2.ZERO, bubble.size).encloses(Rect2(aside.position, aside.size)), "the aside is inside")
	assert_eq((bubble.get_node("BubbleText") as Label).get_theme_font("font"), UiKit.italic_font(), "a lie the clerk has caught is in italics")


func test_a_line_the_clerk_can_think_back_on_is_clickable() -> void:
	var plain := bubbles.say(_line("Nothing much.", 0), Vector2(400, 500))
	var bubble := bubbles.say(_line("I saw the Mark at the mill.", 7, {"can_recall": true}), Vector2(900, 500))
	assert_eq(plain.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_eq(bubble.mouse_filter, Control.MOUSE_FILTER_STOP)
	assert_true(bubble.tooltip_text.length() <= 40)
	watch_signals(bubbles)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	bubble.gui_input.emit(click)
	assert_signal_emitted_with_parameters(bubbles, "recall_requested", [7])


func test_narration_the_clerk_can_think_back_on_is_clickable_too() -> void:
	var seen := bubbles.say({"speaker": "narrator", "name": "", "text": "Mira and Tomas share a table.", "index": 0,
		"can_recall": true}, Vector2(600, 500))
	var told := bubbles.say({"speaker": "narrator", "name": "", "text": "They gather their things.", "index": 1},
		Vector2(600, 500))
	assert_eq(seen.mouse_filter, Control.MOUSE_FILTER_STOP, "a glimpse in the hall takes the click")
	assert_eq(told.mouse_filter, Control.MOUSE_FILTER_IGNORE, "narration that cannot be recalled does not")
	watch_signals(bubbles)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	seen.gui_input.emit(click)
	assert_signal_emitted_with_parameters(bubbles, "recall_requested", [0])


func test_clear_takes_them_all_away() -> void:
	bubbles.say(_line("One.", 0), Vector2(600, 500))
	bubbles.say(_line("Two.", 1), Vector2(900, 500))
	bubbles.clear()
	assert_eq(bubbles.shown().size(), 0)
	assert_eq(bubbles.texts().size(), 0)
