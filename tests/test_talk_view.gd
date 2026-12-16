extends GutTest
## The talk view (UXD-5, UXD-6, UXD-9 to UXD-14; UX brief section 7): talking
## face to face. The left half is whoever is there, with what is said in a
## column of bubbles above them; the right half is the desk, with the question
## sheet and the dealing's paper. This file covers the view (who stands where,
## and the swap when someone else speaks), the bubble column, the question
## sheet and its tone dial, the transcript on the sheet's back, each kind of
## dealing with its paper, and a talk in a room with the clipboard.
##
## The question sheet took over from the notepad: what tests/test_notepad.gd
## covered (the two sides, where it lies and whom it names, a promise made
## from it, recall on a note with the sheet put away) is at the end.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")
const UiKit := preload("res://ui/ui_kit.gd")
const Picture := preload("res://ui/picture.gd")
const Paper := preload("res://ui/paper/paper.gd")
const TalkView := preload("res://ui/views/talk_view.gd")
const BubbleColumn := preload("res://ui/talk/bubble_column.gd")
const QuestionSheet := preload("res://ui/talk/question_sheet.gd")
const ToneDial := preload("res://ui/talk/tone_dial.gd")
const HallScene := preload("res://ui/hall_scene.gd")
const HallPerson := preload("res://ui/hall_person.gd")

const APPROACHES := [{"id": "warm", "label": "Warm"}, {"id": "businesslike", "label": "Businesslike"},
	{"id": "pressing", "label": "Pressing"}]
const TRADER_ONLY := {"traders": {"traders": [H.TEST_TRADER]}}
const TRADER_DAILY := {"trade.visit_chance_percent": 100, "trade.stock_most_of_each": 1}

var main: Main
var _was_quick: bool = false


func before_each() -> void:
	_was_quick = Paper.quick
	main = null


func after_each() -> void:
	await wait_process_frames(2)
	Paper.quick = _was_quick


# --- Helpers ---------------------------------------------------------------------


func _start_main(skip: bool = true) -> void:
	main = MainScene.instantiate() as Main
	main.start_seed = 11
	main.stamp_seconds = 0.0
	main.use_settings = false
	main.skip_moves = skip
	add_child_autofree(main)
	await wait_process_frames(2)


func _two() -> void:
	main.use_simulation(H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D", {"name": "Hal Brenner"}),
		H.adventurer("a2", "Cleric", "D", {"name": "Wenna Tull"})]))


func _key(keycode: Key) -> InputEventKey:
	var key := InputEventKey.new()
	key.keycode = keycode
	key.pressed = true
	return key


func _click(button: MouseButton = MOUSE_BUTTON_LEFT) -> InputEventMouseButton:
	var click := InputEventMouseButton.new()
	click.button_index = button
	click.pressed = true
	return click


## Waits until the screen shows a view, for a few seconds at most.
func _until_at(view: String) -> void:
	for i: int in range(400):
		if main.view_manager.current() == view and not main.view_manager.is_moving():
			return
		await wait_process_frames(1)


func _person(id: String, full_name: String, figure: String = "Fighter") -> Dictionary:
	return {"id": id, "name": full_name, "figure": figure, "look": 0, "condition": "Healthy"}


func _rect(control: Control) -> Rect2:
	return Rect2(control.position, control.size)


func _talk_view() -> TalkView:
	var view := TalkView.new()
	var holder := Control.new()
	holder.size = Picture.BASE
	add_child_autofree(holder)
	holder.add_child(view)
	view.set_deferred("size", Picture.BASE)
	return view


func _column() -> BubbleColumn:
	var column := BubbleColumn.new()
	column.slide_seconds = 0.0
	add_child_autofree(column)
	return column


func _theirs(text: String, index: int = 0, more: Dictionary = {}) -> Dictionary:
	var line := {"speaker": "a1", "name": "Hal Brenner", "text": text, "index": index}
	line.merge(more, true)
	return line


func _mine(text: String, index: int = 0) -> Dictionary:
	return {"speaker": "clerk", "name": "You", "text": text, "index": index}


func _tail_tip(bubble: Control) -> Vector2:
	var points: PackedVector2Array = bubble.get_node("Tail").get("_points")
	return points[2]


func _tail_root(bubble: Control) -> float:
	var points: PackedVector2Array = bubble.get_node("Tail").get("_points")
	return points[0].x


## A question sheet on its own, laid in the test's tree.
func _sheet() -> QuestionSheet:
	Paper.quick = true
	var sheet := QuestionSheet.new()
	add_child_autofree(sheet)
	sheet.lay_at(Vector2(100, 40))
	return sheet


## A conversation as conversation_view() gives it, made by hand.
func _talk(choices: Array, transcript: Array = []) -> Dictionary:
	return {"key": "adventurer:a1", "player": "clerk", "ended": false, "approaches": APPROACHES.duplicate(true),
		"choices": choices, "transcript": transcript}


func _topic(id: String, text: String, heading: String, more: Dictionary = {}) -> Dictionary:
	var out := {"id": id, "text": text, "heading": heading, "topic": true}
	out.merge(more, true)
	return out


func _find(node_name: String, root: Node) -> Variant:
	return root.find_child(node_name, true, false)


func _labels(root: Node) -> Array:
	return root.find_children("*", "Label", true, false).map(func(l: Node) -> String: return (l as Label).text)


func _names(lines: Array) -> Array:
	return lines.map(func(line: Button) -> String: return str(line.name))


## The clerk's last line in a conversation.
func _asked(key: String) -> String:
	var transcript: Array = main.sim.conversation_view(key)["transcript"]
	var mine: Array = transcript.filter(func(l: Dictionary) -> bool: return l["speaker"] == "clerk")
	return str((mine.back() as Dictionary)["text"]) if not mine.is_empty() else ""


## What every dealing shows in the talk view: the screen is there, its paper
## lies at the paper's place on the right half, and only there.
func _assert_paper_in_talk(paper: Paper, what: String) -> void:
	assert_eq(main.view_manager.current(), "talk", "%s: face to face" % what)
	assert_true(paper.is_visible_in_tree(), "%s: the paper is out" % what)
	assert_eq(paper.get_parent(), main.talk_view.papers as Node, "%s: on the talk view's desk" % what)
	assert_eq(paper.position, TalkView.PAPER_AT, "%s: at the paper's place" % what)
	var rect := _rect(paper)
	assert_gte(rect.position.x, TalkView.HALF, "%s: on the right half" % what)
	assert_true(Rect2(Vector2.ZERO, Picture.BASE).encloses(rect), "%s: inside the picture: %s" % [what, rect])
	assert_true(main.stamp_rack.is_visible_in_tree(), "%s: the stamp rack is in reach" % what)
	assert_false(main.talk_view.people_ids().is_empty(), "%s: someone stands on the left" % what)


func _assert_sheet_out(what: String) -> void:
	assert_true(main.question_sheet.is_visible_in_tree(), "%s: the question sheet is out" % what)
	assert_eq(main.question_sheet.position, TalkView.SHEET_AT, "%s: at the right of the desk" % what)
	assert_eq(main.question_sheet.side(), 1, "%s: on its front" % what)


# --- The view: who stands where (7.1, 7.2) -------------------------------------------


func test_the_view_is_laid_out_in_two_halves() -> void:
	var view := _talk_view()
	assert_eq(TalkView.HALF, Picture.BASE.x / 2.0, "the two halves meet in the middle")
	assert_eq(TalkView.PERSON_X, TalkView.HALF / 2.0, "the person stands in the middle of the left half")
	assert_eq(TalkView.PORTRAIT, Vector2(384, 480))
	assert_eq(view.bubbles.foot, TalkView.PORTRAIT_TOP - 12.0, "the column ends just above the head")
	assert_eq(view.bubbles.get_parent(), view as Node, "the column is the view's own")
	assert_gte(TalkView.PAPER_AT.x, TalkView.HALF, "the dealing's paper lies on the right half")
	assert_gt(TalkView.SHEET_AT.x, TalkView.PAPER_AT.x, "with the question sheet at its right")
	var sheet := QuestionSheet.new()
	assert_lte(TalkView.SHEET_AT.x + sheet.sheet_size().x, Picture.BASE.x - 16.0, "and the sheet inside the picture")
	sheet.free()
	for node_name: String in ["Wall", "Counter", "Desk"]:
		assert_true((_find(node_name, view) as Control).visible, "%s shows at the counter" % node_name)
	assert_false(view.in_room())
	var counter := _find("Counter", view) as Control
	assert_eq(counter.position.y + counter.size.y, Picture.BASE.y, "the counter top runs along the bottom")
	assert_gt(counter.get_index(), (_find("People", view) as Control).get_index(), "drawn in front of the person")


func test_one_person_stands_centred() -> void:
	var view := _talk_view()
	view.show_people([_person("a1", "Hal Brenner")])
	assert_eq(view.people_ids(), ["a1"] as Array[String])
	assert_eq(view.front(), "a1")
	var figure := view.figure_of("a1")
	assert_not_null(figure)
	assert_eq(str(figure.name), "Person_a1")
	assert_eq(_rect(figure), Rect2(TalkView.PERSON_X - 192.0, 480, 384, 480), "the portrait, centred at x 480")
	assert_eq(_rect(figure).get_center().x, TalkView.PERSON_X)
	assert_eq(view.head_x("a1"), TalkView.PERSON_X)
	assert_gt(_rect(figure).end.y, TalkView.COUNTER_TOP, "its foot is behind the counter")
	assert_not_null((figure as TextureButton).texture_normal, "they are drawn")
	assert_eq(figure.tooltip_text, "Hal Brenner", "hover names them and nothing more")
	assert_true(_labels(view).is_empty(), "no mood word, or any other word, is printed by them (UX-E3)")


func test_of_several_the_first_is_centred_and_the_rest_are_busts() -> void:
	var view := _talk_view()
	view.show_people([_person("a1", "Hal Brenner"), _person("a2", "Wenna Tull", "Cleric"), _person("a3", "Cass Wren", "Rogue")])
	assert_eq(view.people_ids(), ["a1", "a2", "a3"] as Array[String], "in the order they stand")
	assert_eq(view.front(), "a1")
	assert_eq(_rect(view.figure_of("a1")), Rect2(TalkView.PERSON_X - 192.0, 480, 384, 480), "the first, full size in the middle")
	for id: String in ["a2", "a3"]:
		var bust := view.figure_of(id)
		assert_eq(bust.size, Vector2(TalkView.BUST, TalkView.BUST), "%s is a bust, 192 pixels" % id)
		assert_almost_eq(_rect(bust).end.y, TalkView.COUNTER_TOP, 13.0, "%s stands along the counter" % id)
		assert_false(_rect(bust).grow(-24).intersects(_rect(view.figure_of("a1")).grow(-96)), "%s is to one side" % id)
	assert_lt(view.head_x("a2"), TalkView.PERSON_X, "one to the left")
	assert_gt(view.head_x("a3"), TalkView.PERSON_X, "one to the right")
	assert_ne((view.figure_of("a2") as TextureButton).texture_normal, null)


func test_whoever_speaks_swaps_into_the_middle() -> void:
	var view := _talk_view()
	view.skip_moves = true
	view.show_people([_person("a1", "Hal Brenner"), _person("a2", "Wenna Tull", "Cleric"), _person("a3", "Cass Wren", "Rogue")])
	var centre := _rect(view.figure_of("a1"))
	var was_a2 := _rect(view.figure_of("a2"))
	var was_a3 := _rect(view.figure_of("a3"))
	var full := (view.figure_of("a1") as TextureButton).texture_normal
	view.bring_forward("a2")
	assert_eq(view.front(), "a2")
	assert_eq(_rect(view.figure_of("a2")), centre, "whoever spoke is centred at full size")
	assert_eq(_rect(view.figure_of("a1")), was_a2, "and whoever was there takes their place: the two swap")
	assert_eq(_rect(view.figure_of("a3")), was_a3, "nobody else moves")
	assert_eq(view.head_x("a2"), TalkView.PERSON_X)
	assert_ne((view.figure_of("a1") as TextureButton).texture_normal, full, "the one who stepped aside is drawn as a bust")
	assert_eq(view.people_ids(), ["a1", "a2", "a3"] as Array[String], "the order they stand in is kept")
	view.bring_forward("a2")
	assert_eq(_rect(view.figure_of("a2")), centre, "speaking again moves nobody")
	view.bring_forward("nobody")
	assert_eq(view.front(), "a2", "someone not there changes nothing")
	view.bring_forward("a1")
	assert_eq(_rect(view.figure_of("a1")), centre, "and back again")
	assert_eq(_rect(view.figure_of("a2")), was_a2)
	assert_eq(view.id_named("Wenna Tull"), "a2", "a speaker is found by name, as a transcript line gives it")
	assert_eq(view.id_named("Nobody"), "")


func test_the_swap_is_a_short_slide() -> void:
	var view := _talk_view()
	view.skip_moves = false
	view.show_people([_person("a1", "Hal Brenner"), _person("a2", "Wenna Tull", "Cleric")])
	var centre := _rect(view.figure_of("a1"))
	var side := _rect(view.figure_of("a2"))
	view.bring_forward("a2")
	assert_eq(view.front(), "a2", "they are in front at once")
	assert_ne(_rect(view.figure_of("a2")), centre, "but still on the way")
	await wait_seconds(TalkView.SWAP_SECONDS + 0.15)
	assert_eq(_rect(view.figure_of("a2")), centre, "there within the 0.2 second slide")
	assert_eq(_rect(view.figure_of("a1")), side)


func test_those_who_leave_are_gone_and_a_click_asks_for_their_tags() -> void:
	var view := _talk_view()
	view.show_people([_person("a1", "Hal Brenner"), _person("a2", "Wenna Tull", "Cleric")])
	watch_signals(view)
	(view.figure_of("a2") as BaseButton).pressed.emit()
	assert_signal_emitted(view, "person_clicked", "clicking someone asks for their tags")
	assert_eq(get_signal_parameters(view, "person_clicked")[0], "a2")
	view.bring_forward("a2")
	view.show_people([_person("a1", "Hal Brenner")])
	assert_null(view.figure_of("a2"), "sent back, they are gone")
	assert_eq(view.front(), "a1", "and whoever is left stands in front")
	assert_eq(_rect(view.figure_of("a1")).get_center().x, TalkView.PERSON_X)
	view.bubbles.say(_theirs("Well."))
	view.clear()
	assert_true(view.people_ids().is_empty())
	assert_true(view.bubbles.shown().is_empty(), "clearing takes the bubbles too")


# --- The bubble column (7.3) -----------------------------------------------------------


func test_the_newest_bubble_is_lowest_and_pushes_the_others_up() -> void:
	var column := _column()
	var first := column.say(_theirs("Morning, clerk.", 0))
	assert_almost_eq(first.position.y + first.size.y + BubbleColumn.TAIL, column.foot, 1.0, "the newest sits at the foot, just above the head")
	var was := first.position.y
	var second := column.say(_mine("Morning. How are you keeping?", 1), true)
	var third := column.say(_theirs("Well enough.", 2))
	assert_eq(column.shown(), [first, second, third] as Array[Control], "oldest first")
	assert_eq(column.texts(), ["Morning, clerk.", "Morning. How are you keeping?", "Well enough."] as Array[String])
	assert_lt(first.position.y, was, "the first was pushed up")
	assert_lt(first.position.y, second.position.y, "each older one is higher")
	assert_lt(second.position.y, third.position.y)
	assert_almost_eq(third.position.y + third.size.y + BubbleColumn.TAIL, column.foot, 1.0, "and the newest is at the foot")


func test_new_bubbles_slide_the_others_up() -> void:
	var column := _column()
	column.slide_seconds = 0.15
	var first := column.say(_theirs("Morning, clerk.", 0))
	var was := first.position.y
	var second := column.say(_theirs("A word, if you have a moment.", 1))
	assert_almost_eq(second.position.y + second.size.y + BubbleColumn.TAIL, column.foot, 1.0, "the new one is in place at once")
	assert_eq(first.position.y, was, "the older one has not jumped")
	await wait_seconds(0.3)
	assert_lt(first.position.y + first.size.y, second.position.y, "it slid up clear of the new one")


func test_their_lines_lean_left_and_the_clerks_lean_right() -> void:
	var column := _column()
	var theirs := column.say(_theirs("We went round by the old quarry.", 0))
	var mine := column.say(_mine("And the bridge?", 1), true)
	assert_eq(theirs.position.x, BubbleColumn.LEFT, "their left edge at x 120")
	assert_almost_eq(mine.position.x + mine.size.x, BubbleColumn.RIGHT, 1.0, "the clerk's right edge at x 840")
	assert_gt(mine.position.x, theirs.position.x)
	assert_false(bool(theirs.get_meta("mine")))
	assert_true(bool(mine.get_meta("mine")))


func test_bubbles_never_overlap_and_are_no_wider_than_the_column_allows() -> void:
	var column := _column()
	var long := H.LONG_WORDS
	var said: Array[Control] = []
	said.append(column.say(_theirs("Short.", 0)))
	said.append(column.say(_mine(long, 1), true))
	said.append(column.say(_theirs(long, 2, {"aside": "(they look away)"})))
	said.append(column.say({"speaker": "narrator", "text": "A long quiet follows.", "index": 3}))
	said.append(column.say(_mine("Go on.", 4), true))
	var live := column.shown()
	assert_gt(live.size(), 2, "several are on show")
	for i: int in range(live.size()):
		var rect := _rect(live[i])
		# Narration is a centred line across the column, not a bubble.
		if not bool(live[i].get_meta("narration")):
			assert_lte(rect.size.x, BubbleColumn.MAX_WIDTH + 0.5, "at most 480 wide")
		assert_gte(rect.position.x, BubbleColumn.LEFT - 0.5, "inside the column on the left")
		assert_lte(rect.end.x, BubbleColumn.RIGHT + 0.5, "and on the right")
		assert_gte(rect.position.y, BubbleColumn.TOP - 0.5, "below the column's top")
		assert_lte(rect.end.y, column.foot + 0.5, "above the head")
		for j: int in range(i + 1, live.size()):
			# A tail hangs 15 pixels under its bubble: the next starts below that.
			var with_tail := Rect2(rect.position, rect.size + Vector2(0, 0.0 if bool(live[i].get_meta("narration")) else BubbleColumn.TAIL))
			assert_false(with_tail.intersects(_rect(live[j])), "bubbles %d and %d do not cover each other" % [i, j])
	var short := live.filter(func(b: Control) -> bool: return str(b.get_meta("text")) == "Go on.")[0] as Control
	assert_lt(short.size.x, 200.0, "a bubble is only as wide as its words need")
	var wide := live.filter(func(b: Control) -> bool: return str(b.get_meta("text")) == long)[0] as Control
	assert_gt((wide.get_node("Words") as Label).size.y, (short.get_node("Words") as Label).size.y, "long words wrap onto more lines")


func test_a_bubble_past_the_top_is_gone() -> void:
	var column := _column()
	var first := column.say(_theirs(H.LONG_WORDS, 0))
	for i: int in range(1, 12):
		column.say(_theirs(H.LONG_WORDS, i), i % 2 == 1)
	var live := column.shown()
	assert_lt(live.size(), 12, "the oldest have gone off the top")
	assert_false(live.has(first))
	assert_true(first.is_queued_for_deletion(), "gone from the screen")
	assert_eq(column.texts().size(), live.size())
	for bubble: Control in live:
		assert_gte(bubble.position.y, BubbleColumn.TOP - 0.5, "nothing shows above the column's top")
	assert_eq(str(live.back().get_meta("text")), H.LONG_WORDS)
	column.clear()
	assert_true(column.shown().is_empty(), "clear takes them all")


func test_bubbles_are_opaque_in_one_style_a_side() -> void:
	var column := _column()
	var theirs := column.say(_theirs("We lost a day to the rain.", 0))
	var also_theirs := column.say(_theirs("Then another.", 1, {"mark": "italics", "aside": "(quietly)"}))
	var mine := column.say(_mine("Go on.", 2), true)
	var styles := {}
	for bubble: Control in [theirs, also_theirs, mine]:
		var box := bubble.get_theme_stylebox("panel") as StyleBoxFlat
		assert_not_null(box, "a bubble is a panel with a style of its own")
		assert_eq(box.bg_color.a, 1.0, "fully opaque paper")
		assert_eq(box.border_color.a, 1.0, "with an opaque outline")
		assert_eq(box.border_color, UiKit.SPEECH_EDGE, "a dark outline")
		assert_gt(box.border_width_left, 0)
		assert_eq(bubble.modulate.a, 1.0, "nothing faded")
		assert_eq(bubble.self_modulate.a, 1.0)
		styles[bubble] = box.bg_color
		for words: Node in bubble.find_children("*", "Label", true, false):
			assert_eq((words as Label).modulate.a, 1.0)
	assert_eq(column.modulate.a, 1.0)
	assert_eq(styles[theirs], UiKit.SPEECH_PAPER, "parchment for them")
	assert_eq(styles[also_theirs], UiKit.SPEECH_PAPER, "one style for everything they say")
	assert_eq(styles[mine], UiKit.CLERK_PAPER, "tan for the clerk")
	assert_eq((theirs.get_node("Words") as Label).get_theme_font_size("font_size"), BubbleColumn.TEXT_SIZE, "one text size")
	assert_eq((mine.get_node("Words") as Label).get_theme_font_size("font_size"), BubbleColumn.TEXT_SIZE)


func test_every_bubble_has_a_tail_toward_whoever_said_it() -> void:
	var column := _column()
	var theirs := column.say(_theirs("Here.", 0), false, TalkView.PERSON_X)
	var mine := column.say(_mine("And you?", 1), true)
	var from_a_bust := column.say({"speaker": "a2", "name": "Wenna Tull", "text": "Me too.", "index": 2}, false, 156.0, true)
	for bubble: Control in [theirs, mine, from_a_bust]:
		var tail := bubble.get_node_or_null("Tail") as Control
		assert_not_null(tail, "%s has a tail" % bubble.get_meta("text"))
		assert_true(tail.visible)
		assert_eq((tail.get("_points") as PackedVector2Array).size(), 3, "which is drawn")
		assert_gt(_tail_tip(bubble).y, bubble.size.y, "pointing down out of the bubble")
	assert_lt(_tail_root(theirs), theirs.size.x / 2.0 + 30.0, "theirs leaves the bubble at its left")
	assert_gt(_tail_tip(theirs).x, _tail_root(theirs) + 24.0, "and leans to the middle, where they stand")
	assert_gt(_tail_root(mine), 0.0)
	assert_gt(_tail_tip(mine).x, mine.size.x, "the clerk's leaves the bottom right and points toward the desk")
	assert_lt(_tail_tip(from_a_bust).x, _tail_tip(theirs).x, "one said by a bust at the left leans down to them, not to the middle")
	assert_eq(float(from_a_bust.get_meta("tail_x")), 156.0)
	var who := from_a_bust.get_node_or_null("Who") as Label
	assert_not_null(who, "with several there, the bubble carries a name")
	assert_eq(who.text, "Wenna Tull")
	assert_lt(who.position.y, (from_a_bust.get_node("Words") as Label).position.y, "above the words")
	assert_lt(who.get_theme_font_size("font_size"), BubbleColumn.TEXT_SIZE, "in small print")
	assert_null(theirs.get_node_or_null("Who"), "one person alone is not named")
	var named_mine := column.say(_mine("Noted.", 3), true, 480.0, true)
	assert_null(named_mine.get_node_or_null("Who"), "the clerk's own are never named")


func test_narration_is_a_centred_line_with_no_bubble() -> void:
	var column := _column()
	column.say(_theirs("I should go.", 0))
	var told := column.say({"speaker": "narrator", "text": "They gather their things and go.", "index": 1})
	assert_eq(str(told.name), "Narration")
	assert_true(told is Label, "a line of print")
	assert_false(told is Panel, "with no bubble")
	assert_null(told.get_node_or_null("Tail"), "and no tail")
	assert_true(bool(told.get_meta("narration")))
	var line := told as Label
	assert_eq(line.text, "They gather their things and go.")
	assert_eq(line.horizontal_alignment, HORIZONTAL_ALIGNMENT_CENTER, "centred")
	assert_eq(line.position.x, BubbleColumn.LEFT, "across the column")
	assert_eq(line.size.x, BubbleColumn.RIGHT - BubbleColumn.LEFT)
	assert_eq(line.get_theme_font("font"), UiKit.italic_font(), "in italics")
	assert_lt(line.get_theme_font_size("font_size"), BubbleColumn.TEXT_SIZE, "small")
	assert_eq(line.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_eq(column.texts().back(), "They gather their things and go.")


func test_asides_sit_under_the_line_and_a_marked_lie_is_in_italics() -> void:
	var column := _column()
	var plain := column.say(_theirs("It went well enough.", 0))
	var with_aside := column.say(_theirs("It went well enough.", 1, {"aside": "(they will not meet your eye)"}))
	var lie := column.say(_theirs("Nobody was hurt.", 2, {"mark": "italics", "aside": "(that is not what the debrief said)"}))
	assert_null(plain.get_node_or_null("Aside"), "no aside, no second line")
	assert_eq((plain.get_node("Words") as Label).get_theme_font("font"), UiKit.BODY_FONT, "an ordinary line is upright")
	var aside := with_aside.get_node_or_null("Aside") as Label
	assert_not_null(aside, "the aside is in the bubble")
	assert_eq(aside.text, "(they will not meet your eye)")
	var words := with_aside.get_node("Words") as Label
	assert_gte(aside.position.y, words.position.y + words.size.y - 0.5, "under their line")
	assert_lte(aside.position.y + aside.size.y, with_aside.size.y, "inside the bubble")
	assert_eq(aside.get_theme_font_size("font_size"), BubbleColumn.SMALL_TEXT, "in 18 pixel print")
	assert_eq(aside.get_theme_color("font_color"), UiKit.INK_FAINT, "in faint ink")
	assert_gt(with_aside.size.y, plain.size.y, "the bubble grows to hold it")
	assert_eq((lie.get_node("Words") as Label).get_theme_font("font"), UiKit.italic_font(), "a marked lie is in italics")
	assert_eq((lie.get_node("Aside") as Label).get_theme_font("font"), UiKit.BODY_FONT, "its marker under it is upright")
	assert_eq((lie.get_node("Aside") as Label).text, "(that is not what the debrief said)")


func test_clicking_one_of_their_bubbles_asks_to_recall() -> void:
	var column := _column()
	watch_signals(column)
	var theirs := column.say(_theirs("We lost a day at the quarry.", 7, {"can_recall": true}))
	var plain := column.say(_theirs("Hm.", 8))
	var mine := column.say({"speaker": "clerk", "text": "Go on.", "index": 9, "can_recall": true}, true)
	assert_eq(str(theirs.name), "Bubble_7", "a line that can be recalled is named for its index")
	assert_eq(theirs.mouse_filter, Control.MOUSE_FILTER_STOP, "and takes the click")
	assert_eq(theirs.mouse_default_cursor_shape, Control.CURSOR_POINTING_HAND)
	assert_lte(theirs.tooltip_text.length(), 40)
	assert_eq(str(plain.name), "Bubble", "one that cannot is not")
	assert_eq(plain.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_eq(mine.mouse_filter, Control.MOUSE_FILTER_IGNORE, "nor is anything the clerk said")
	theirs.gui_input.emit(_click(MOUSE_BUTTON_RIGHT))
	assert_signal_not_emitted(column, "recall_requested", "only a left click")
	theirs.gui_input.emit(_click())
	assert_signal_emitted_with_parameters(column, "recall_requested", [7])
	assert_eq(get_signal_emit_count(column, "recall_requested"), 1)


func test_narration_that_can_be_recalled_asks_to_recall_too() -> void:
	var column := _column()
	watch_signals(column)
	var seen := column.say({"speaker": "narrator", "text": "Mira and Tomas share a table.", "index": 0, "can_recall": true})
	assert_eq(str(seen.name), "Bubble_0", "named for its index, as a bubble is")
	assert_true(seen is Label, "still a line of print")
	assert_eq(seen.mouse_filter, Control.MOUSE_FILTER_STOP)
	seen.gui_input.emit(_click())
	assert_signal_emitted_with_parameters(column, "recall_requested", [0])


# --- The question sheet (7.4) -------------------------------------------------------------


func test_the_sheet_prints_topics_under_headings_with_the_rest_at_the_foot() -> void:
	var sheet := _sheet()
	sheet.open_for("Hal Brenner", _talk([
		_topic("yourself", "Themselves", "Them"), _topic("keeping", "How they are keeping", "Them"),
		_topic("work", "Work", "Work"), {"id": "goodbye", "text": "That will be all."}]))
	await wait_process_frames(3)
	assert_true(sheet.is_open())
	assert_eq(sheet.kind, "sheet")
	assert_eq(sheet.size, Vector2(390, 630), "a sheet is 130 by 210 at 3 times")
	assert_eq((_find("SheetTitle", sheet) as Label).text, "Hal Brenner", "the head names who is there")
	assert_eq(str(sheet.body.name), "Choices", "the front holds what can be said")
	for heading: String in ["Them", "Work"]:
		assert_eq((_find("Heading_%s" % heading, sheet) as Label).text.to_lower(), heading.to_lower(), "a %s heading" % heading)
	assert_eq(sheet.find_children("Heading_*", "Label", true, false).size(), 2, "a heading is printed once")
	var yourself := _find("Choice_yourself", sheet) as Button
	assert_eq(yourself.text, "Themselves", "each topic is printed")
	assert_eq(yourself.get_theme_font("font"), UiKit.BODY_FONT, "in print")
	assert_eq(yourself.get_parent(), sheet.body as Node, "on the page")
	assert_lt((_find("Heading_Them", sheet) as Control).position.y, yourself.position.y, "under its heading")
	assert_lt(yourself.position.y, (_find("Heading_Work", sheet) as Control).position.y)
	var goodbye := _find("Choice_goodbye", sheet) as Button
	assert_eq(goodbye.get_parent(), sheet.foot as Node, "what is not a topic is at the foot")
	assert_eq(goodbye.get_theme_font("font"), UiKit.hand_font(), "in the clerk's hand")
	assert_eq(_names(sheet.lines_on_page()), ["Choice_yourself", "Choice_keeping", "Choice_work", "Choice_goodbye"], "in reading order")
	for line: Button in sheet.lines_on_page():
		assert_false(line.text.left(3).contains("."), "no numbers are printed (UX-D2): %s" % line.text)
		assert_true(sheet.get_global_rect().grow(1).encloses(line.get_global_rect()), "%s is on the sheet" % line.name)
	watch_signals(sheet)
	yourself.pressed.emit()
	assert_signal_emitted_with_parameters(sheet, "choice_pressed", ["yourself"])
	goodbye.pressed.emit()
	assert_signal_emitted_with_parameters(sheet, "choice_pressed", ["goodbye"])
	assert_eq((sheet.find_child("Choice_person_a2", true, false)), null)
	sheet.show_conversation(_talk([_topic("person:a2", "Wenna", "People")]))
	assert_not_null(_find("Choice_person_a2", sheet), "a colon in an id becomes an underscore in the name")


func test_choices_with_no_topics_among_them_are_all_on_the_page_in_hand() -> void:
	var sheet := _sheet()
	sheet.open_for("A client", _talk([{"id": "ask_where", "text": "Where is it?"}, {"id": "ask_pay", "text": "What does it pay?"}]))
	await wait_process_frames(3)
	for id: String in ["ask_where", "ask_pay"]:
		var line := _find("Choice_%s" % id, sheet) as Button
		assert_eq(line.get_parent(), sheet.body as Node, "%s is on the page" % id)
		assert_eq(line.get_theme_font("font"), UiKit.hand_font(), "in the clerk's hand")
	assert_eq(sheet.foot.get_child_count(), 0, "nothing is left for the foot")
	assert_eq(_names(sheet.lines_on_page()), ["Choice_ask_where", "Choice_ask_pay"])


func test_a_topic_that_cannot_be_raised_is_faint_and_cannot_be_clicked() -> void:
	var sheet := _sheet()
	sheet.open_for("Hal Brenner", _talk([_topic("yourself", "Themselves", "Them"),
		_topic("work", "Work", "Work", {"disabled": true}), {"id": "goodbye", "text": "That will be all."}]))
	await wait_process_frames(3)
	var off := _find("Choice_work", sheet) as Button
	var on := _find("Choice_yourself", sheet) as Button
	assert_true(off.disabled, "it cannot be clicked")
	assert_false(on.disabled)
	assert_true(off.is_visible_in_tree(), "but it is still printed")
	var faint := off.get_theme_color("font_disabled_color")
	var ink := on.get_theme_color("font_color")
	assert_eq(ink, UiKit.INK)
	assert_gt(faint.get_luminance(), ink.get_luminance() + 0.1, "in fainter ink than a topic that can be raised")
	watch_signals(sheet)
	sheet._unhandled_key_input(_key(KEY_2))
	assert_signal_not_emitted(sheet, "choice_pressed", "its key does nothing")
	# Switched off while a stamp shows, and back on after: the faint one stays off.
	sheet.set_choices_enabled(false)
	assert_true(on.disabled)
	assert_true(sheet.dial.disabled)
	sheet._unhandled_key_input(_key(KEY_1))
	assert_signal_not_emitted(sheet, "choice_pressed")
	sheet.set_choices_enabled(true)
	assert_false(on.disabled)
	assert_true(off.disabled, "still faint")
	assert_false(sheet.dial.disabled)


func test_a_long_question_is_marked_long_in_faint_ink() -> void:
	# Plot P4 brief, 7.6 (SCR-1, PB86): a plot client's questions print as
	# topics under their heading, the intake's own in hand at the foot.
	var sheet := _sheet()
	sheet.open_for("Hob Fenwick", _talk([
		_topic("slip:who_cut", "Ask who cut the stones.", "About the job", {"long": false}),
		_topic("slip:missing_stone", "Ask what is missing from the ring.", "About the job", {"long": true}),
		{"id": "ask_hands", "text": "How many hands will it take, do you think?"}]))
	await wait_process_frames(3)
	assert_not_null(_find("Heading_About the job", sheet), "under their heading")
	var long_one := _find("Choice_slip_missing_stone", sheet) as Button
	assert_eq(long_one.text, "Ask what is missing from the ring.", "the prompt as written")
	var mark := _find("Long_slip_missing_stone", sheet) as Label
	assert_eq(mark.text, "(long)")
	assert_eq(mark.get_theme_color("font_color"), UiKit.INK_FAINT, "in faint ink")
	assert_lt(long_one.get_global_rect().position.x, mark.get_global_rect().position.x, "after the question")
	assert_null(_find("Long_slip_who_cut", sheet), "nothing after a short one")
	assert_eq((_find("Choice_ask_hands", sheet) as Button).get_parent(), sheet.foot as Node, "the intake's own at the foot")
	assert_eq(_names(sheet.lines_on_page()), ["Choice_slip_who_cut", "Choice_slip_missing_stone", "Choice_ask_hands"])
	watch_signals(sheet)
	long_one.pressed.emit()
	assert_signal_emitted_with_parameters(sheet, "choice_pressed", ["slip:missing_stone"])


func test_others_are_on_the_next_page() -> void:
	var sheet := _sheet()
	sheet.open_for("Hal Brenner", _talk([
		_topic("yourself", "Themselves", "Them"),
		_topic("quest:q9", "The newest job", "Quests"), _topic("quest:q1", "An old job", "Quests", {"more": true}),
		_topic("person:a2", "Wenna", "People"), _topic("person:a3", "Cass", "People", {"more": true}),
		{"id": "goodbye", "text": "That will be all."}]))
	await wait_process_frames(3)
	assert_null(_find("Others_Quests", sheet), "there is no Others button")
	assert_null(_find("Others_People", sheet))
	assert_eq(sheet.page_count(), 2, "the older ones have a page of their own")
	assert_eq(sheet.page, 0)
	var others := _find("Others", sheet) as Label
	assert_not_null(others, "headed Others")
	assert_eq(sheet.body.page_of(others), 1)
	assert_eq(_names(sheet.lines_on_page()), ["Choice_yourself", "Choice_quest_q9", "Choice_person_a2", "Choice_goodbye"],
		"the first page holds the latest, and the foot")
	for id: String in ["quest_q1", "person_a3"]:
		assert_eq(sheet.body.page_of(_find("Choice_%s" % id, sheet) as Control), 1, "%s is on the next page" % id)
	assert_true((_find("TurnOn", sheet) as Control).visible, "the sheet's corner is turned to them")
	(_find("TurnOn", sheet) as BaseButton).pressed.emit()
	await wait_process_frames(2)
	assert_eq(sheet.page, 1, "clicking the corner turns to them")
	assert_eq(_names(sheet.lines_on_page()), ["Choice_quest_q1", "Choice_person_a3", "Choice_goodbye"],
		"the older ones, with the foot on this page too")
	assert_not_null(_find("Heading_QuestsMore", sheet), "under their own headings")
	assert_not_null(_find("Heading_PeopleMore", sheet))
	watch_signals(sheet)
	sheet._unhandled_key_input(_key(KEY_1))
	assert_signal_emitted_with_parameters(sheet, "choice_pressed", ["quest:q1"])
	(_find("TurnBack", sheet) as BaseButton).pressed.emit()
	await wait_process_frames(2)
	assert_eq(sheet.page, 0, "and the other corner turns back")


func test_keys_one_to_nine_pick_in_reading_order() -> void:
	var sheet := _sheet()
	var choices: Array = []
	for i: int in range(9):
		choices.append(_topic("t%d" % i, "Topic %d" % i, "Them"))
	choices.append({"id": "goodbye", "text": "That will be all."})
	sheet.open_for("Hal Brenner", _talk(choices))
	await wait_process_frames(3)
	assert_eq(sheet.page_count(), 1, "they all fit one page")
	watch_signals(sheet)
	var keys := [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9]
	for i: int in range(keys.size()):
		sheet._unhandled_key_input(_key(keys[i]))
		assert_signal_emitted_with_parameters(sheet, "choice_pressed", ["t%d" % i])
	assert_eq(get_signal_emit_count(sheet, "choice_pressed"), 9)
	sheet._unhandled_key_input(_key(KEY_KP_3))
	assert_signal_emitted_with_parameters(sheet, "choice_pressed", ["t2"])
	assert_eq(get_signal_emit_count(sheet, "choice_pressed"), 10, "the number pad picks too")
	sheet._unhandled_key_input(_key(KEY_0))
	sheet._unhandled_key_input(_key(KEY_A))
	assert_eq(get_signal_emit_count(sheet, "choice_pressed"), 10, "no other key picks, and nothing is past nine")
	var held := _key(KEY_1)
	held.echo = true
	sheet._unhandled_key_input(held)
	assert_eq(get_signal_emit_count(sheet, "choice_pressed"), 10, "a held key does not repeat")
	sheet.show_side(2)
	sheet._unhandled_key_input(_key(KEY_1))
	assert_eq(get_signal_emit_count(sheet, "choice_pressed"), 10, "keys pick nothing from the transcript side")
	sheet.show_side(1)
	sheet.show_conversation(_talk([{"id": "only", "text": "Yes."}]))
	await wait_process_frames(2)
	sheet._unhandled_key_input(_key(KEY_2))
	assert_eq(get_signal_emit_count(sheet, "choice_pressed"), 10, "a key past the last line does nothing")
	sheet._unhandled_key_input(_key(KEY_1))
	assert_signal_emitted_with_parameters(sheet, "choice_pressed", ["only"])


func test_a_choice_made_in_steps_takes_the_page_over() -> void:
	var sheet := _sheet()
	var picks := {
		"about": [{"id": "a2", "text": "Wenna Tull"}, {"id": "a3", "text": "Cass Wren"}],
		"people": [{"id": "a2", "text": "Wenna Tull"}, {"id": "a3", "text": "Cass Wren"}],
		"templates": [{"id": "plain", "text": "They are careless"}, {"id": "carried_home", "text": "They were carried home", "needs": "person"},
			{"id": "on_job", "text": "They ran on a job", "needs": "quest"}],
		"quests": {"a2": [], "a3": [{"id": "q1", "text": "The Mill Road"}]},
	}
	sheet.open_for("Hal Brenner", _talk([_topic("keeping", "How they are keeping", "Them"),
		_topic("invent", "Start a rumour", "Gossip", {"picks": picks}), {"id": "goodbye", "text": "That will be all."}]))
	await wait_process_frames(3)
	watch_signals(sheet)
	(_find("Choice_invent", sheet) as Button).pressed.emit()
	await wait_process_frames(2)
	assert_signal_not_emitted(sheet, "choice_pressed", "nothing is said until the picks are made")
	assert_eq((_find("PickHeading", sheet) as Label).text.to_lower(), "about whom?")
	assert_null(_find("Choice_keeping", sheet), "the topics are off the page")
	var about := _find("PickAbout", sheet) as Control
	assert_not_null(about, "a printed list of whom it could be about")
	assert_eq(about.get("item_count"), 2)
	assert_null(_find("PickTemplate", sheet), "one pick at a time")
	var say_it := _find("SayIt", sheet) as Button
	assert_true(say_it.text.begins_with("Say it"))
	assert_eq(say_it.get_parent(), sheet.foot as Node, "Say it is a line at the foot")
	assert_true(say_it.disabled, "not until the picks are made")
	# About Wenna: she has no job to tell of, so that wording is not offered.
	(about.find_child("Choice_pick_a2", true, false) as BaseButton).pressed.emit()
	await wait_process_frames(2)
	assert_eq((_find("PickAbout", sheet) as Control).call("selected_id"), "a2", "the pick is ringed")
	var saying := _find("PickTemplate", sheet) as Control
	assert_not_null(saying, "then what to say")
	assert_true(_labels(sheet).any(func(text: String) -> bool: return text.to_lower() == "saying what?"))
	assert_not_null(saying.find_child("Choice_pick_plain", true, false))
	assert_not_null(saying.find_child("Choice_pick_carried_home", true, false))
	assert_null(saying.find_child("Choice_pick_on_job", true, false), "a wording that needs a job is left out when there is none")
	assert_null(_find("PickWith", sheet))
	# A plain wording needs nobody else: it can be said at once.
	(saying.find_child("Choice_pick_plain", true, false) as BaseButton).pressed.emit()
	await wait_process_frames(2)
	assert_null(_find("PickWith", sheet), "nothing more to pick")
	assert_false((_find("SayIt", sheet) as Button).disabled)
	# One that needs someone else asks with whom: anyone but whom it is about.
	((_find("PickTemplate", sheet) as Control).find_child("Choice_pick_carried_home", true, false) as BaseButton).pressed.emit()
	await wait_process_frames(2)
	var with := _find("PickWith", sheet) as Control
	assert_not_null(with, "then with whom")
	assert_true(_labels(sheet).any(func(text: String) -> bool: return text.to_lower() == "with whom?"))
	assert_null(with.find_child("Choice_pick_a2", true, false), "not with themselves")
	assert_true((_find("SayIt", sheet) as Button).disabled, "not until that is picked too")
	(with.find_child("Choice_pick_a3", true, false) as BaseButton).pressed.emit()
	await wait_process_frames(2)
	assert_false((_find("SayIt", sheet) as Button).disabled)
	assert_signal_not_emitted(sheet, "choice_pressed")
	(_find("SayIt", sheet) as Button).pressed.emit()
	assert_signal_emitted_with_parameters(sheet, "choice_pressed", ["invent:carried_home:a2:a3"])
	# The screen answers what was said by showing the talk again.
	sheet.show_conversation(_talk([_topic("keeping", "How they are keeping", "Them"),
		_topic("invent", "Start a rumour", "Gossip", {"picks": picks}), {"id": "goodbye", "text": "That will be all."}]))
	await wait_process_frames(2)
	assert_null(_find("PickHeading", sheet), "said, the topics are back")
	assert_not_null(_find("Choice_keeping", sheet))
	# A job is picked the same way; Back gives the picks up.
	(_find("Choice_invent", sheet) as Button).pressed.emit()
	await wait_process_frames(2)
	((_find("PickAbout", sheet) as Control).find_child("Choice_pick_a3", true, false) as BaseButton).pressed.emit()
	await wait_process_frames(2)
	((_find("PickTemplate", sheet) as Control).find_child("Choice_pick_on_job", true, false) as BaseButton).pressed.emit()
	await wait_process_frames(2)
	assert_true(_labels(sheet).any(func(text: String) -> bool: return text.to_lower() == "on which job?"))
	assert_not_null((_find("PickWith", sheet) as Control).find_child("Choice_pick_q1", true, false))
	(_find("PickBack", sheet) as Button).pressed.emit()
	await wait_process_frames(2)
	assert_null(_find("PickHeading", sheet), "Back goes back to the topics")
	assert_eq(get_signal_emit_count(sheet, "choice_pressed"), 1, "and says nothing")


func test_an_ended_talk_leaves_nothing_to_say() -> void:
	var sheet := _sheet()
	var view := _talk([_topic("keeping", "How they are keeping", "Them")])
	sheet.open_for("Hal Brenner", view)
	await wait_process_frames(2)
	assert_true(sheet.dial.visible)
	view["ended"] = true
	sheet.show_conversation(view)
	await wait_process_frames(2)
	assert_true(sheet.lines_on_page().is_empty(), "nothing can be said to someone who has gone")
	assert_false(sheet.dial.visible, "and the dial goes with the topics")
	sheet.close()
	assert_false(sheet.is_open())
	assert_eq(sheet.key, "", "closed, it holds no conversation")


# --- The tone dial (7.4) -------------------------------------------------------------------


func test_the_dial_cycles_with_a_left_click_and_back_with_a_right() -> void:
	var dial := ToneDial.new()
	add_child_autofree(dial)
	dial.set_approaches(APPROACHES)
	assert_eq(str(dial.name), "Approaches", "the dial keeps the tabs' name")
	assert_true(dial.visible)
	for entry: Dictionary in APPROACHES:
		var mark := dial.get_node_or_null("Approach_%s" % entry["id"]) as Button
		assert_not_null(mark, "a mark for %s" % entry["label"])
		assert_eq(mark.text, str(entry["label"]))
		assert_true(Rect2(Vector2.ZERO, dial.size).grow(60).encloses(Rect2(mark.position, mark.size)), "%s is by the dial's face" % entry["label"])
	assert_eq(dial.approach, "warm", "it starts on the first mark")
	assert_lte(dial.tooltip_text.length(), 40)
	watch_signals(dial)
	dial._gui_input(_click())
	assert_eq(dial.approach, "businesslike", "a click turns to the next mark")
	assert_signal_emitted_with_parameters(dial, "approach_changed", ["businesslike"])
	dial._gui_input(_click())
	assert_eq(dial.approach, "pressing")
	dial._gui_input(_click())
	assert_eq(dial.approach, "warm", "past the last it comes round to the first")
	dial._gui_input(_click(MOUSE_BUTTON_RIGHT))
	assert_eq(dial.approach, "pressing", "a right click turns it back")
	dial._gui_input(_click(MOUSE_BUTTON_RIGHT))
	assert_eq(dial.approach, "businesslike")
	assert_eq(get_signal_emit_count(dial, "approach_changed"), 5, "each turn says so")
	dial._gui_input(_click(MOUSE_BUTTON_MIDDLE))
	var release := _click()
	release.pressed = false
	dial._gui_input(release)
	assert_eq(dial.approach, "businesslike", "no other button turns it, nor letting go")
	(dial.get_node("Approach_pressing") as Button).pressed.emit()
	assert_eq(dial.approach, "pressing", "a mark can be clicked too")
	(dial.get_node("Approach_pressing") as Button).pressed.emit()
	assert_eq(get_signal_emit_count(dial, "approach_changed"), 6, "the mark it is on changes nothing")
	dial.disabled = true
	dial._gui_input(_click())
	(dial.get_node("Approach_warm") as Button).pressed.emit()
	assert_eq(dial.approach, "pressing", "switched off, it does not turn")
	assert_true((dial.get_node("Approach_warm") as Button).disabled)
	dial.disabled = false
	dial.set_approaches([])
	assert_false(dial.visible, "with no way to ask, there is no dial")


func test_the_pointer_turns_to_the_mark() -> void:
	var dial := ToneDial.new()
	add_child_autofree(dial)
	dial.set_approaches(APPROACHES)
	var at_warm := float(dial.get("_angle"))
	dial.turn_to("pressing")
	await wait_seconds(ToneDial.TURN_SECONDS + 0.1)
	var at_pressing := float(dial.get("_angle"))
	assert_gt(at_pressing, at_warm, "the pointer has swung across the face")
	dial.turn_to("businesslike")
	await wait_seconds(ToneDial.TURN_SECONDS + 0.1)
	var between := float(dial.get("_angle"))
	assert_gt(between, at_warm)
	assert_lt(between, at_pressing, "the middle mark is between the other two")
	dial.turn_to("nowhere")
	assert_eq(dial.approach, "businesslike", "a mark it does not have changes nothing")


func test_the_sheets_dial_sets_the_approach_and_keeps_it_between_conversations() -> void:
	var sheet := _sheet()
	sheet.open_for("Hal Brenner", _talk([_topic("keeping", "How they are keeping", "Them")]))
	await wait_process_frames(3)
	assert_eq(sheet.dial.get_parent(), sheet as Node, "the dial is on the sheet")
	assert_true(sheet.dial.is_visible_in_tree())
	assert_lt(sheet.dial.position.y + sheet.dial.size.y, sheet.body.position.y + 12.0, "in its head, above the topics")
	assert_gt(sheet.dial.position.x, sheet.size.x / 2.0, "at the top right")
	assert_eq(sheet.approach, "warm")
	watch_signals(sheet)
	sheet.dial._gui_input(_click())
	assert_eq(sheet.approach, "businesslike", "the dial sets the sheet's approach")
	assert_signal_emitted_with_parameters(sheet, "approach_changed", ["businesslike"])
	assert_not_null(_find("Choice_keeping", sheet), "the topics are printed again at once")
	sheet.set_approach("pressing")
	assert_eq(sheet.dial.approach, "pressing", "and the approach, set, turns the dial")
	sheet.close()
	sheet.open_for("Wenna Tull", _talk([_topic("keeping", "How they are keeping", "Them")]))
	await wait_process_frames(2)
	assert_eq(sheet.approach, "pressing", "it keeps its setting for the next conversation")
	assert_eq(sheet.dial.approach, "pressing")
	sheet.show_side(2)
	assert_false(sheet.dial.visible, "the transcript side has no dial")
	sheet.show_side(1)
	assert_true(sheet.dial.visible)


# --- The transcript (7.5) --------------------------------------------------------------------


func test_the_back_of_the_sheet_holds_every_line() -> void:
	var sheet := _sheet()
	var transcript: Array = [
		{"speaker": "a1", "name": "Hal Brenner", "text": "Morning, clerk.", "index": 0, "can_recall": true},
		{"speaker": "clerk", "name": "You", "text": "How are you keeping?", "index": 1},
		{"speaker": "a1", "name": "Hal Brenner", "text": "Never better.", "index": 2, "mark": "italics", "aside": "(they wince as they say it)"},
		{"speaker": "narrator", "text": "They go back to their seat.", "index": 3},
	]
	sheet.open_for("Hal Brenner", _talk([_topic("keeping", "How they are keeping", "Them")], transcript))
	await wait_process_frames(2)
	assert_eq(sheet.side(), 1, "it opens on its front")
	assert_null(_find("Line_0", sheet), "with no lines on that side")
	assert_true((_find("TurnOver", sheet) as Control).visible, "its top corner is turned up")
	(_find("TurnOver", sheet) as BaseButton).pressed.emit()
	await wait_process_frames(3)
	assert_eq(sheet.side(), 2, "clicking the corner turns it over")
	assert_eq(str(sheet.body.name), "TranscriptPage")
	assert_null(_find("Choice_keeping", sheet), "what can be said is on the other side")
	assert_eq(sheet.line_texts(), ["Morning, clerk.", "How are you keeping?", "Never better.", "They go back to their seat."] as Array[String])
	var theirs := _find("Line_0", sheet) as Label
	var mine := _find("Line_1", sheet) as Label
	var lie := _find("Line_2", sheet) as Label
	assert_eq(theirs.text, "Hal Brenner: Morning, clerk.", "theirs carries their name")
	assert_eq(theirs.get_theme_font("font"), UiKit.BODY_FONT if not theirs.has_theme_font_override("font") else theirs.get_theme_font("font"),
		"in print")
	assert_false(theirs.has_theme_font_override("font") and theirs.get_theme_font("font") == UiKit.hand_font(), "not in the clerk's hand")
	assert_eq(mine.text, "How are you keeping?")
	assert_eq(mine.get_theme_font("font"), UiKit.hand_font(), "the clerk's are in the clerk's hand")
	assert_eq(lie.get_theme_font("font"), UiKit.italic_font(), "a marked lie is in italics here too")
	var aside := _find("Aside_2", sheet) as Label
	assert_eq(aside.text, "(they wince as they say it)", "its aside is under it")
	assert_gt(aside.position.y, lie.position.y)
	var told := _find("Told_3", sheet) as Label
	assert_eq(told.text, "They go back to their seat.", "narration is a line of its own")
	assert_eq(told.get_theme_font("font"), UiKit.italic_font())
	assert_lt(theirs.position.y, mine.position.y, "in the order they were said")
	assert_lt(mine.position.y, lie.position.y)
	watch_signals(sheet)
	assert_eq(theirs.mouse_filter, Control.MOUSE_FILTER_STOP, "one of their lines can be clicked")
	theirs.gui_input.emit(_click())
	assert_signal_emitted_with_parameters(sheet, "recall_requested", [0])
	mine.gui_input.emit(_click())
	lie.gui_input.emit(_click())
	assert_eq(get_signal_emit_count(sheet, "recall_requested"), 1, "the clerk's own, and a line that cannot be recalled, ask nothing")
	sheet.request_recall(2)
	assert_signal_emitted_with_parameters(sheet, "recall_requested", [2])
	sheet.turn_over()
	assert_eq(sheet.side(), 1, "and it turns back")
	assert_not_null(_find("Choice_keeping", sheet))
	# A new line said shows on the back when it is next turned to.
	transcript.append({"speaker": "clerk", "name": "You", "text": "Mind how you go.", "index": 4})
	sheet.show_conversation(_talk([_topic("keeping", "How they are keeping", "Them")], transcript))
	sheet.turn_over()
	await wait_process_frames(2)
	assert_not_null(_find("Line_4", sheet))
	assert_eq(sheet.line_texts().size(), 5)


func test_an_empty_transcript_says_so() -> void:
	var sheet := _sheet()
	sheet.open_for("Hal Brenner", _talk([_topic("keeping", "How they are keeping", "Them")]))
	sheet.show_side(2)
	await wait_process_frames(2)
	assert_true(_labels(sheet.body).has("Nothing said yet."))
	assert_true(sheet.line_texts().is_empty())


func test_the_transcript_is_paged_and_opens_at_the_newest_page() -> void:
	var sheet := _sheet()
	var view := H.padded_talk(_talk([_topic("keeping", "How they are keeping", "Them")]), 40, 0)
	sheet.open_for("Hal Brenner", view)
	sheet.show_side(2)
	await wait_process_frames(4)
	var pages := sheet.page_count()
	assert_gt(pages, 2, "forty lines take several pages")
	assert_eq(sheet.page, pages - 1, "it opens at the last page, where the newest lines are")
	var last := _find("Line_39", sheet) as Control
	var first := _find("Line_0", sheet) as Control
	assert_eq(sheet.body.page_of(last), pages - 1, "the newest line is on the last page")
	assert_eq(sheet.body.page_of(first), 0, "the first on the first")
	assert_true(sheet.get_global_rect().encloses(last.get_global_rect()), "the newest line is showing")
	assert_false(sheet.get_global_rect().intersects(first.get_global_rect()), "the oldest is pages back")
	assert_true(sheet.overflowed().is_empty(), "no line is taller than a page")
	# Every line is on some page, in order.
	var before := 0
	for i: int in range(40):
		var line := _find("Line_%d" % i, sheet) as Control
		assert_not_null(line, "line %d is on the transcript" % i)
		var on := sheet.body.page_of(line)
		assert_gte(on, before, "line %d is not before the one above it" % i)
		before = on
	assert_true((_find("TurnBack", sheet) as Control).visible, "the corner turns back to older lines")
	assert_false((_find("TurnOn", sheet) as Control).visible, "there is nothing after the newest")
	(_find("TurnBack", sheet) as BaseButton).pressed.emit()
	await wait_process_frames(2)
	assert_eq(sheet.page, pages - 2, "the page's corner turns back")
	assert_true(sheet.turn_by_key(KEY_PAGEUP), "Page Up turns back too")
	assert_eq(sheet.page, pages - 3)
	sheet.turn_to(0)
	await wait_process_frames(2)
	assert_true(sheet.get_global_rect().encloses(first.get_global_rect()), "the first page shows the first line")
	assert_true(sheet.turn_by_key(KEY_RIGHT), "and the right arrow turns on")
	assert_eq(sheet.page, 1)
	# Their lines on a page can be clicked for recall, whichever page.
	watch_signals(sheet)
	var theirs: Control = null
	for i: int in range(40):
		var line := _find("Line_%d" % i, sheet) as Control
		if sheet.body.page_of(line) == 1 and line.mouse_filter == Control.MOUSE_FILTER_STOP:
			theirs = line
			line.gui_input.emit(_click())
			assert_signal_emitted_with_parameters(sheet, "recall_requested", [i])
			break
	assert_not_null(theirs, "one of their lines is on the second page")
	# Turned over and back, it opens at the newest again.
	sheet.show_side(1)
	sheet.show_side(2)
	await wait_process_frames(4)
	assert_eq(sheet.page, sheet.page_count() - 1, "turned to again, it opens at the newest page")


func test_a_sheet_with_nothing_to_say_shows_only_the_transcript() -> void:
	var sheet := _sheet()
	sheet.with_topics = false
	sheet.open_for("At the corner table", _talk([], [
		{"speaker": "a1", "name": "Hal Brenner", "text": "Did you hear?", "index": 0, "can_recall": true}]))
	await wait_process_frames(2)
	assert_eq(sheet.side(), 2, "it opens on the transcript")
	assert_false((_find("TurnOver", sheet) as Control).visible, "with no corner to turn")
	sheet.turn_over()
	assert_eq(sheet.side(), 2, "and no front to turn to")
	sheet.show_side(1)
	assert_eq(sheet.side(), 2)
	assert_not_null(_find("Line_0", sheet))
	assert_false(sheet.dial.visible)


# --- Through the screen: in and out (7.1) ------------------------------------------------------


func test_the_screen_turns_to_them_on_arrival_and_back_to_the_hall_after() -> void:
	await _start_main(false)
	_two()
	main._on_talk("a1")
	var hal := main.hall.person_for("a1") as HallPerson
	assert_true(hal.is_walking(), "they walk up")
	assert_eq(main.view_manager.current(), "desk", "and the walk is seen in the hall")
	assert_false(main.talk_view.is_visible_in_tree())
	assert_true(main.talk_view.bubbles.shown().is_empty(), "nothing is said until they are there")
	await wait_for_signal(main.hall.talker_arrived, 6.0)
	await _until_at("talk")
	assert_eq(main.view_manager.current(), "talk", "arrived, the screen turns to face them")
	assert_true(main.talk_view.is_visible_in_tree())
	assert_false(main.talk_view.in_room(), "at the counter, not in a room")
	assert_eq(main.talk_view.people_ids(), ["a1"] as Array[String])
	assert_eq(_rect(main.talk_view.figure_of("a1")).get_center().x, TalkView.PERSON_X, "one person, centred")
	assert_false(main.talk_view.bubbles.shown().is_empty(), "their greeting is in the column")
	assert_true(main.question_sheet.is_visible_in_tree())
	assert_true(main.stamp_rack.is_visible_in_tree(), "the stamp rack shows here too")
	main.leave_counter()
	assert_true(main.counter().is_empty())
	assert_eq(main.view_manager.current(), "talk", "their last words stay a moment")
	assert_false(main.talk_view.bubbles.shown().is_empty())
	await wait_seconds(Main.LAST_WORDS + 0.2)
	await _until_at("desk")
	assert_eq(main.view_manager.current(), "desk", "then the screen is back where the talk began")
	assert_true(main.talk_view.bubbles.shown().is_empty())


func test_a_chat_is_the_person_and_the_question_sheet() -> void:
	await _start_main()
	_two()
	main._on_talk("a1")
	await wait_process_frames(2)
	assert_eq(main.view_manager.current(), "talk")
	assert_eq(main.talk_view.back_to, "desk", "entered from the hall")
	_assert_sheet_out("a chat")
	assert_eq((_find("SheetTitle", main.question_sheet) as Label).text, "Hal Brenner")
	assert_true(main._open_papers().is_empty(), "a chat has no paper of its own")
	assert_eq(main.talk_view.people_ids(), ["a1"] as Array[String])
	assert_eq(main.talk_view.bubbles.texts().back(), main.question_sheet.line_texts().back(), "what they said is in the column")
	main._input(_key(KEY_ESCAPE))
	assert_true(main.counter().is_empty(), "Esc says goodbye")
	assert_eq(main.view_manager.current(), "desk", "and the screen is back at the hall")
	assert_false(main.question_sheet.is_open())


func test_a_talk_in_a_room_shows_the_room_and_the_clipboard_and_goes_back_there() -> void:
	await _start_main()
	await main.view_manager.go("hallway")
	main.enter_room("infirmary")
	await wait_process_frames(2)
	if main.view_manager.current() == "talk":
		# A scene of the keeper's story was waiting: put it aside.
		main._put_aside()
		await wait_process_frames(2)
	assert_eq(main.view_manager.current(), "infirmary")
	var staff_id := str(main.sim.view()["rooms"]["infirmary"]["staff"]["id"])
	main.talk_to_staff(staff_id)
	await wait_process_frames(2)
	assert_eq(main.view_manager.current(), "talk", "the talk starts at once: nobody walks anywhere")
	var view := main.talk_view
	assert_true(view.in_room(), "against the room")
	assert_eq(view.back_to, "infirmary")
	for node_name: String in ["Room", "RoomRight", "Clipboard"]:
		assert_true((_find(node_name, view) as Control).is_visible_in_tree(), "%s shows in a room" % node_name)
	for node_name: String in ["Wall", "Counter", "Desk"]:
		assert_false((_find(node_name, view) as Control).visible, "there is no %s in a room" % node_name.to_lower())
	var backdrop := (main.rooms["infirmary"] as Node).call("backdrop") as Texture2D
	var left := (_find("Room", view) as TextureRect).texture as AtlasTexture
	var right := (_find("RoomRight", view) as TextureRect).texture as AtlasTexture
	assert_eq(left.atlas, backdrop, "the left half is the room's own backdrop")
	assert_eq(right.atlas, backdrop, "and so is the right")
	assert_eq(left.region.position.x, 0.0)
	assert_eq(right.region.position.x, backdrop.get_size().x / 2.0, "its right half under the clipboard")
	var clipboard := _find("Clipboard", view) as Control
	assert_gte(clipboard.position.x, TalkView.HALF, "the clipboard is over the room's right side")
	assert_true(_rect(clipboard).grow(6).encloses(_rect(main.question_sheet)), "the question sheet is on the clipboard")
	assert_true(main.question_sheet.is_visible_in_tree())
	assert_true(main.question_sheet.dial.is_visible_in_tree() or main.question_sheet.lines_on_page().size() > 0, "with what can be said on it")
	assert_eq(view.people_ids(), [staff_id] as Array[String], "the person is on the left")
	assert_eq(_rect(view.figure_of(staff_id)).get_center().x, TalkView.PERSON_X)
	assert_false(view.bubbles.shown().is_empty(), "and speaks in the column")
	assert_true(main.stamp_rack.is_visible_in_tree(), "the seal is still in reach")
	main.leave_counter()
	await wait_process_frames(2)
	if not main.counter().is_empty():
		main._put_aside()
		await wait_process_frames(1)
	assert_eq(main.view_manager.current(), "infirmary", "the talk over, the screen is back in the room it began in")
	# The next talk at the counter is against the hall's wall again.
	await main.view_manager.go("hallway")
	await main.view_manager.go("desk")
	main._on_talk(str(main.sim.view()["hall"][0]["id"]))
	await wait_process_frames(2)
	assert_false(main.talk_view.in_room(), "at the counter the wall and the desk are back")
	assert_true((_find("Desk", main.talk_view) as Control).visible)
	assert_false((_find("Clipboard", main.talk_view) as Control).visible)


func test_a_dealing_taken_up_again_shows_its_last_two_lines() -> void:
	await _start_main()
	_two()
	main._on_talk("a1")
	main._on_choose(Simulation.chat_key("a1"), "yourself")
	main._on_choose(Simulation.chat_key("a1"), "keeping")
	var said: Array = main.sim.conversation_view(Simulation.chat_key("a1"))["transcript"]
	assert_gt(said.size(), 3)
	assert_eq(main.talk_view.bubbles.texts().back(), str(said.back()["text"]))
	main._on_talk("a2")
	assert_eq(main.talk_view.people_ids(), ["a2"] as Array[String], "the first is put aside")
	assert_false(main.talk_view.bubbles.texts().has(str(said.back()["text"])), "with what they said")
	main._on_talk("a1")
	var again: Array = main.sim.conversation_view(Simulation.chat_key("a1"))["transcript"]
	var last_two: Array = again.slice(again.size() - 2).map(func(l: Dictionary) -> String: return str(l["text"]))
	assert_eq(Array(main.talk_view.bubbles.texts()), last_two, "taken up again, the last two lines show afresh")
	assert_eq(main.question_sheet.line_texts().size(), again.size(), "and the transcript has it all")


# --- Through the screen: the column -------------------------------------------------------------


func test_in_a_talk_the_clerks_words_and_theirs_take_their_sides() -> void:
	await _start_main()
	_two()
	main._on_talk("a1")
	main._on_choose(Simulation.chat_key("a1"), "yourself")
	var transcript: Array = main.sim.conversation_view(Simulation.chat_key("a1"))["transcript"]
	var shown := main.talk_view.bubbles.shown()
	assert_eq(Array(main.talk_view.bubbles.texts()), transcript.map(func(l: Dictionary) -> String: return str(l["text"])),
		"every line said, oldest first")
	for i: int in range(shown.size()):
		var mine: bool = str(transcript[i]["speaker"]) == "clerk"
		assert_eq(bool(shown[i].get_meta("mine")), mine)
		if mine:
			assert_almost_eq(shown[i].position.x + shown[i].size.x, BubbleColumn.RIGHT, 1.0, "the clerk's leans right")
		else:
			assert_eq(shown[i].position.x, BubbleColumn.LEFT, "theirs leans left")
			assert_null(shown[i].get_node_or_null("Who"), "one person alone is not named")
		if i > 0:
			assert_gt(shown[i].position.y, shown[i - 1].position.y + shown[i - 1].size.y, "each new line is below the last")
		assert_lte(shown[i].position.y + shown[i].size.y, main.talk_view.figure_of("a1").position.y, "above their head")


func test_clicking_a_bubble_lays_the_recall_note_over_the_paper() -> void:
	await _start_main()
	var sim := H.quiet_sim({"visible_tags": ["heavy_combat"]}, [H.adventurer("a1", "Fighter", "D", {"dreads": ["heavy_combat"]})])
	var party_id := H.post_and_dispatch(sim, ["a1"], 20)
	H.end_days_until(sim, sim.find_party(party_id).return_day)
	sim.debrief(party_id)
	main.use_simulation(sim)
	main.refresh()
	main._on_talk("a1")
	await wait_process_frames(2)
	var bubble := _find("Bubble_0", main.talk_view.bubbles) as Control
	assert_not_null(bubble, "they open with the job: a line the clerk can think back on")
	assert_false(main.recall_note.visible)
	bubble.gui_input.emit(_click())
	var note := main.recall_note
	assert_true(note.is_visible_in_tree(), "the recall note is laid out")
	assert_eq(str(note.name), "RecallNote")
	assert_eq(note.get_parent(), main.talk_view.papers as Node)
	assert_gte(note.position.x, TalkView.PAPER_AT.x, "on the right half, over the paper's place")
	assert_true(Rect2(Vector2.ZERO, Picture.BASE).encloses(_rect(note)))
	assert_eq(note.get_index(), main.talk_view.papers.get_child_count() - 1, "on top")
	assert_true(_labels(note).has("You remember..."))
	var entries := note.find_children("RecallEntry", "Label", true, false)
	assert_false(entries.is_empty(), "with what the clerk knows")
	assert_true(entries.any(func(l: Node) -> bool: return (l as Label).text.contains("from the debrief")), str(_labels(note)))
	main._input(_key(KEY_ESCAPE))
	assert_false(note.visible, "Esc puts the note down first")
	assert_false(main.counter().is_empty(), "and the talk goes on")
	# The same from the transcript side of the sheet.
	main._input(_key(KEY_TAB))
	await wait_process_frames(2)
	var line := _find("Line_0", main.question_sheet) as Control
	line.gui_input.emit(_click())
	assert_true(note.visible, "a line on the transcript recalls too")


# --- Through the screen: the sheet, the dial and the transcript -------------------------------------


func test_the_dial_changes_the_approach_sent_with_a_choice() -> void:
	await _start_main()
	main.use_simulation(H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D"), H.adventurer("a2", "Cleric", "D"),
		H.adventurer("a3", "Rogue", "D")]))
	var asks: Dictionary = main.sim.data.talk_topics["topics"]["keeping"]["ask"]
	main._on_talk("a1")
	await wait_process_frames(2)
	var sheet := main.question_sheet
	assert_true(sheet.dial.is_visible_in_tree(), "the dial is on the sheet")
	assert_eq(sheet.approach, "warm")
	var label := (_find("Choice_keeping", sheet) as Button).text
	(_find("Choice_keeping", sheet) as Button).pressed.emit()
	assert_has(asks["warm"], _asked("adventurer:a1"), "asked warmly")
	main.leave_counter()
	# A click on the dial turns it on: the next question is asked that way.
	main._on_talk("a2")
	await wait_process_frames(2)
	sheet.dial._gui_input(_click())
	assert_eq(sheet.approach, "businesslike")
	assert_eq((_find("Choice_keeping", sheet) as Button).text, label, "the sheet prints the topic the same whatever the tone")
	(_find("Choice_keeping", sheet) as Button).pressed.emit()
	assert_has(asks["businesslike"], _asked("adventurer:a2"), "asked in a businesslike way")
	sheet.dial._gui_input(_click())
	assert_eq(sheet.approach, "pressing")
	main.leave_counter()
	# It keeps its setting for the next conversation.
	main._on_talk("a3")
	await wait_process_frames(2)
	assert_eq(sheet.approach, "pressing", "still on Pressing for the next person")
	assert_eq(sheet.dial.approach, "pressing")
	(_find("Choice_keeping", sheet) as Button).pressed.emit()
	assert_has(asks["pressing"], _asked("adventurer:a3"), "asked pressingly")
	sheet.dial._gui_input(_click(MOUSE_BUTTON_RIGHT))
	assert_eq(sheet.approach, "businesslike", "a right click turns it back")
	for approach: String in ["warm", "businesslike", "pressing"]:
		assert_ne(asks[approach], asks["warm" if approach != "warm" else "pressing"], "each tone has wording of its own")


func test_a_number_key_says_the_line_in_that_place() -> void:
	await _start_main()
	_two()
	main._on_talk("a1")
	await wait_process_frames(3)
	var lines := main.question_sheet.lines_on_page()
	assert_gt(lines.size(), 2)
	var third := str(lines[2].name).trim_prefix("Choice_")
	var said: int = main.sim.conversation_view(Simulation.chat_key("a1"))["transcript"].size()
	var before := main.question_sheet.line_texts().size()
	var key := _key(KEY_3)
	key.unicode = "3".unicode_at(0)
	get_viewport().push_input(key)
	await wait_process_frames(2)
	var transcript: Array = main.sim.conversation_view(Simulation.chat_key("a1"))["transcript"]
	assert_gt(transcript.size(), said, "key 3 said something")
	assert_gt(main.question_sheet.line_texts().size(), before)
	var topic: Dictionary = main.sim.data.talk_topics["topics"].get(third, {})
	if not topic.is_empty():
		assert_has(topic["ask"][main.question_sheet.approach], str(transcript[said]["text"]), "the third line on the sheet")
	assert_eq(main.view_manager.current(), "talk", "and the key went nowhere else")


func test_tab_turns_the_sheet_over_and_back() -> void:
	await _start_main()
	_two()
	main._on_talk("a1")
	main._on_choose(Simulation.chat_key("a1"), "yourself")
	await wait_process_frames(2)
	var sheet := main.question_sheet
	assert_eq(sheet.side(), 1)
	main._input(_key(KEY_TAB))
	await wait_process_frames(2)
	assert_eq(sheet.side(), 2, "Tab turns the sheet to the transcript")
	assert_eq(str(sheet.body.name), "TranscriptPage")
	var transcript: Array = main.sim.conversation_view(Simulation.chat_key("a1"))["transcript"]
	assert_eq(sheet.line_texts().size(), transcript.size(), "every line said")
	for line: Dictionary in transcript:
		var index := int(line["index"])
		assert_not_null(_find(("Told_%d" if line["speaker"] == "narrator" else "Line_%d") % index, sheet), "line %d is on it" % index)
	assert_eq(sheet.page, sheet.page_count() - 1, "at its newest page")
	main._input(_key(KEY_TAB))
	assert_eq(sheet.side(), 1, "Tab again turns it back")
	assert_not_null(_find("Choice_keeping", sheet))
	# With moves on, the turn is a quick flip.
	main.skip_moves = false
	main._input(_key(KEY_TAB))
	assert_eq(sheet.side(), 1, "the flip takes a moment")
	await wait_seconds(QuestionSheet.FLIP_SECONDS + 0.15)
	assert_eq(sheet.side(), 2, "and then the back shows")
	assert_almost_eq(sheet.scale.x, 1.0, 0.01, "lying flat again")
	main.skip_moves = true
	# Tab does nothing to the sheet when no talk is on.
	main.leave_counter()
	main._input(_key(KEY_TAB))
	assert_false(sheet.is_open())


# --- Each kind of dealing (7.6) --------------------------------------------------------------------


func test_a_client_brings_the_posting_form() -> void:
	await _start_main()
	var quest_id := str(main.sim.view()["desk"][0]["id"])
	main._on_see_client(quest_id)
	await wait_process_frames(2)
	_assert_paper_in_talk(main.interview_dialog, "an interview")
	_assert_sheet_out("an interview")
	assert_eq(main.talk_view.people_ids(), [quest_id] as Array[String], "the client stands there")
	assert_eq(main._paper_for("client"), main.interview_dialog as Paper)
	assert_false(main.talk_view.bubbles.shown().is_empty(), "and says what they want")
	assert_lte(main.interview_dialog.position.x + main.interview_dialog.size.x, main.question_sheet.position.x + 6.0,
		"the form lies left of the sheet")
	main._input(_key(KEY_ESCAPE))
	assert_true(main.counter().is_empty(), "Esc puts the client aside")
	assert_false(main.interview_dialog.visible, "with the form")
	assert_eq(main.view_manager.current(), "desk")


func test_an_applicant_brings_the_sign_up_form() -> void:
	await _start_main()
	var applicants: Array = main.sim.view()["applicants"]
	assert_false(applicants.is_empty(), "someone has come to sign up")
	if applicants.is_empty():
		return
	var id := str(applicants[0]["id"])
	main._on_see_applicant(id)
	await wait_process_frames(2)
	_assert_paper_in_talk(main.sign_up_dialog, "a sign-up")
	_assert_sheet_out("a sign-up")
	assert_eq(main.talk_view.people_ids(), [id] as Array[String], "the applicant stands there")
	assert_eq(main._paper_for("applicant"), main.sign_up_dialog as Paper)
	main.sign_up_dialog.put_away()
	assert_true(main.counter().is_empty(), "the form put down, they go back to wait")
	assert_eq(main.view_manager.current(), "desk")


func test_a_returned_party_brings_the_debrief_sheet_and_the_speaker_swaps_in() -> void:
	await _start_main()
	var sim := H.quiet_sim({"distance_days": 1, "work_days": 1, "visible_tags": ["beasts"]},
		[H.adventurer("a1", "Fighter", "D", {"name": "Hal Brenner"}), H.adventurer("a2", "Cleric", "D", {"name": "Wenna Tull"})])
	main.use_simulation(sim)
	main.debrief_dialog.flash_seconds = 0.0
	var party_id := H.post_and_dispatch(sim, ["a1", "a2"], 40)
	H.end_days(sim, 3)
	main.refresh()
	# The blank sheet is sealed in the hall; then the party step up.
	main.open_blank_debrief(party_id)
	await wait_process_frames(2)
	assert_eq(main.view_manager.current(), "desk", "the blank sheet lies in the hall")
	assert_true(main.debrief_dialog.is_visible_in_tree())
	main._on_debrief(party_id)
	await wait_process_frames(2)
	_assert_paper_in_talk(main.debrief_dialog, "a debrief")
	_assert_sheet_out("a debrief")
	assert_eq(main._paper_for("party"), main.debrief_dialog as Paper)
	assert_eq(main.talk_view.people_ids(), ["a1", "a2"] as Array[String], "the party stand there, in their order")
	var front := main.talk_view.front()
	assert_eq(_rect(main.talk_view.figure_of(front)).get_center().x, TalkView.PERSON_X, "one of them in the middle")
	var key := Simulation.debrief_key(party_id)
	var names := {"Hal Brenner": "a1", "Wenna Tull": "a2"}
	var fronts := {}
	for choice: String in ["about_job", "ask_rank", "about_job", "ask_trouble", "about_party", "about_job", "ask_tags"]:
		var offered: Array = sim.conversation_view(key)["choices"].map(func(c: Dictionary) -> String: return str(c["id"]))
		if not offered.has(choice):
			continue
		main._on_choose(key, choice)
		var transcript: Array = sim.conversation_view(key)["transcript"]
		var theirs: Array = transcript.filter(func(l: Dictionary) -> bool: return names.has(str(l.get("name", ""))))
		if theirs.is_empty():
			continue
		var speaker := str(names[str((theirs.back() as Dictionary)["name"])])
		assert_eq(main.talk_view.front(), speaker, "whoever spoke last is in the middle")
		assert_eq(_rect(main.talk_view.figure_of(speaker)).get_center().x, TalkView.PERSON_X)
		var other := "a2" if speaker == "a1" else "a1"
		assert_eq(main.talk_view.figure_of(other).size, Vector2(TalkView.BUST, TalkView.BUST), "the other stands aside as a bust")
		fronts[speaker] = true
	assert_false(fronts.is_empty(), "someone in the party answered")
	var named := main.talk_view.bubbles.shown().filter(func(b: Control) -> bool: return b.get_node_or_null("Who") != null)
	assert_false(named.is_empty(), "with several there, their bubbles carry names")
	(main.debrief_dialog.find_child("CloseDebrief", true, false) as BaseButton).pressed.emit()
	assert_true(main.counter().is_empty(), "filed, the party go")
	assert_false(main.debrief_dialog.visible)
	assert_eq(main.view_manager.current(), "desk")


func test_a_tradesperson_brings_the_bill_of_sale() -> void:
	await _start_main()
	main.use_simulation(H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D")], TRADER_DAILY, TRADER_ONLY))
	main._on_trade("t1")
	await wait_process_frames(2)
	_assert_paper_in_talk(main.trade_dialog, "a trade")
	_assert_sheet_out("a trade")
	assert_eq(main.talk_view.people_ids(), ["t1"] as Array[String], "the trader stands there")
	assert_eq(main._paper_for("trader"), main.trade_dialog as Paper)
	assert_eq(main.counter()["kind"], "trader")
	main.trade_dialog.put_away()
	assert_true(main.counter().is_empty())
	assert_eq(main.view_manager.current(), "desk")


func test_dispatch_is_those_called_over_and_the_form() -> void:
	await _start_main()
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D", {"name": "Hal Brenner"}),
		H.adventurer("a2", "Cleric", "D", {"name": "Wenna Tull", "voice": {"will_go": ["Count me in."]}})])
	H.post(sim, "q1", "D", 2)
	main.use_simulation(sim)
	main._on_dispatch_requested("q1")
	await wait_process_frames(2)
	assert_eq(main.view_manager.current(), "talk", "the form opens at the counter")
	assert_true(main.roster.is_visible_in_tree(), "with the roster beside it")
	main._input(_key(KEY_ESCAPE))
	assert_eq(main.view_manager.current(), "desk", "Esc steps back: the form waits in the hall")
	assert_true(main.desk_view.waiting_form.is_visible_in_tree(), "small, on the desk lip")
	assert_false(main.dispatch_form.is_visible_in_tree(), "not out in full there")
	main.call_over("a1")
	await wait_process_frames(2)
	_assert_paper_in_talk(main.dispatch_form, "a dispatch")
	assert_false(main.question_sheet.is_open(), "there is nothing to ask: no question sheet")
	assert_eq(main.talk_view.people_ids(), ["a1"] as Array[String], "whoever was called over stands there")
	assert_true(main.counter().is_empty(), "nobody is being talked with")
	# Esc steps back to the hall to call others; the form waits.
	main._input(_key(KEY_ESCAPE))
	assert_eq(main.view_manager.current(), "desk")
	assert_true(main.dispatch_form.visible, "the form is still out")
	assert_true(main.desk_view.waiting_form.is_visible_in_tree())
	main.call_over("a2")
	await wait_process_frames(2)
	assert_eq(main.view_manager.current(), "talk")
	assert_eq(main.talk_view.people_ids(), ["a1", "a2"] as Array[String], "in the order they stand in the hall")
	assert_eq(main.talk_view.front(), "a1")
	# The waiting form on the desk brings the screen back too: its tags
	# offer Back to the form.
	main._input(_key(KEY_ESCAPE))
	main.desk_view.waiting_form.pressed.emit()
	assert_true(main.option_tags.is_open(), "clicking the waiting form opens its tags")
	(main.option_tags.find_child("BackToForm", true, false) as BaseButton).pressed.emit()
	assert_eq(main.view_manager.current(), "talk", "Back to the form turns to the counter")
	# Their answers come as bubbles, each from whoever said it.
	(main.dispatch_form.find_child("Offer", true, false) as BaseButton).pressed.emit()
	var answers := main.talk_view.bubbles.shown()
	assert_eq(answers.size(), 2, "each answers the offer")
	for bubble: Control in answers:
		assert_false(bool(bubble.get_meta("mine")))
		assert_not_null(bubble.get_node_or_null("Who"), "named, with two there")
		assert_eq(bubble.position.x, BubbleColumn.LEFT)
	assert_eq((answers[0].get_node("Who") as Label).text, "Hal Brenner")
	assert_eq((answers[1].get_node("Who") as Label).text, "Wenna Tull")
	assert_eq(main.talk_view.front(), "a2", "the last to answer is in the middle")
	main.dispatch_form.put_away()
	assert_eq(main.view_manager.current(), "desk", "the form put down, everyone goes back")
	assert_true(main.called_over().is_empty())
	assert_false(main.desk_view.waiting_form.visible)


func test_a_search_order_is_those_called_over_and_the_order() -> void:
	await _start_main()
	main.use_simulation(H.quiet_sim({"distance_days": 2, "work_days": 2},
		[H.adventurer("a1", "Cleric", "D"), H.adventurer("a2", "Rogue", "D")]))
	var party_id := H.post_and_dispatch(main.sim, ["a1"], 10)
	main.refresh()
	await main._on_search_order(party_id)
	await wait_process_frames(2)
	assert_true(main.search_order.visible, "the order is out")
	assert_eq(main.view_manager.current(), "talk", "the order opens at the counter")
	main._input(_key(KEY_ESCAPE))
	assert_true(main.desk_view.waiting_form.is_visible_in_tree(), "stepped back, it waits on the desk")
	main.call_over("a2")
	await wait_process_frames(2)
	_assert_paper_in_talk(main.search_order, "a search")
	assert_eq(main.search_order.kind, "form", "a full sheet, so both seal boxes fit")
	assert_false(main.question_sheet.is_open())
	assert_eq(main.talk_view.people_ids(), ["a2"] as Array[String])
	assert_false(main.dispatch_form.visible, "only one paper calls people over at a time")
	main.search_order.put_away()
	assert_eq(main.view_manager.current(), "desk")
	assert_true(main.called_over().is_empty())


func test_someone_asking_for_a_word_is_heard_on_the_question_sheet() -> void:
	await _start_main()
	main.use_simulation(H.quiet_sim({}, [
		H.adventurer("a", "Fighter", "D", {"name": "Linna Kesh", "trust": 70}),
		H.adventurer("b", "Cleric", "D", {"name": "Corvin Ashby"}),
	]))
	DeskVisits.open_request(main.sim, main.sim.find_adventurer("a"), "with", "b")
	main.sim.changed()  # changed directly, not by an action: tell the view cache
	main.refresh()
	main._on_answer_request("a")
	await wait_process_frames(2)
	assert_eq(main.view_manager.current(), "talk")
	_assert_sheet_out("a request")
	assert_eq(main.question_sheet.key, Simulation.request_key("a"))
	assert_eq(main.talk_view.people_ids(), ["a"] as Array[String])
	assert_true(main._open_papers().is_empty(), "with no paper but the sheet")


func test_a_file_opened_in_a_dealing_lies_over_its_paper() -> void:
	await _start_main()
	var quest_id := str(main.sim.view()["desk"][0]["id"])
	var someone := str(main.sim.view()["hall"][0]["id"])
	main._on_see_client(quest_id)
	main._on_open_file(someone)
	await wait_process_frames(3)
	assert_eq(main.file_dialog.get_parent(), main.talk_view.papers as Node, "the file is laid in the talk view")
	assert_eq(main.interview_dialog.position, TalkView.PAPER_AT, "the dealing's paper stays where it was")
	assert_eq(main.file_dialog.position, TalkView.SECOND_PAPER_AT, "the file a little down and right of it")
	assert_gt(TalkView.SECOND_PAPER_AT.x, TalkView.PAPER_AT.x, "so the paper's edge shows at the left")
	assert_gt(TalkView.SECOND_PAPER_AT.y, TalkView.PAPER_AT.y, "and at the top")
	assert_eq(main._top_paper(), main.file_dialog as Paper, "the file on top")
	assert_eq(main._open_papers().size(), 2, "two papers and the question sheet: no more")
	assert_true(main.question_sheet.is_visible_in_tree())
	main._input(_key(KEY_ESCAPE))
	assert_false(main.file_dialog.visible, "Esc puts the top paper down")
	assert_true(main.interview_dialog.visible, "and the dealing goes on")
	assert_false(main.counter().is_empty())
	# In the talk view, clicking the person opens their tags beside them (7.7).
	(main.talk_view.figure_of(quest_id) as BaseButton).pressed.emit()
	assert_true(main.option_tags.is_open(), "clicking the person opens their tags")
	main.option_tags.close()


# --- What the notepad's tests covered, on the question sheet --------------------------------------


func test_the_front_says_and_the_back_holds_every_line() -> void:
	await _start_main()
	var id := str(main.sim.view()["hall"][0]["id"])
	main._on_talk(id)
	await wait_process_frames(2)
	var sheet := main.question_sheet
	assert_true((_find("Choice_yourself", sheet) as Control).is_visible_in_tree(), "the front: what to say")
	for choice: String in ["Choice_yourself", "Choice_keeping"]:
		var line := _find(choice, sheet) as Button
		assert_not_null(line, "%s is on the sheet" % choice)
		assert_true(line.is_visible_in_tree() and not line.disabled, "%s can be pressed" % choice)
		line.pressed.emit()
	var corner := _find("TurnOver", sheet) as BaseButton
	assert_true(corner.is_visible_in_tree(), "the corner that turns the sheet over")
	corner.pressed.emit()
	await wait_process_frames(2)
	assert_eq(sheet.side(), 2)
	assert_null(_find("Choice_goodbye", sheet), "the choices are on the other side")
	var transcript: Array = main.sim.conversation_view(Simulation.chat_key(id))["transcript"]
	assert_eq(sheet.line_texts().size(), transcript.size(), "every line said")
	assert_true((_find("TranscriptPage", sheet) as Control).is_visible_in_tree())
	corner.pressed.emit()
	await wait_process_frames(2)
	assert_eq(sheet.side(), 1)
	assert_true((_find("Choice_goodbye", sheet) as Control).is_visible_in_tree(), "and back to what can be said")


func test_the_sheet_lies_on_the_desk_and_names_who_is_there() -> void:
	await _start_main()
	var row: Dictionary = main.sim.view()["hall"][0]
	main._on_talk(str(row["id"]))
	await wait_process_frames(2)
	var sheet := _rect(main.question_sheet)
	assert_eq(sheet.position, TalkView.SHEET_AT, "at the right of the desk")
	assert_gte(sheet.position.x, TalkView.HALF, "on the desk half")
	assert_lte(sheet.end.x, Picture.BASE.x - 8.0, "inside the picture")
	assert_lte(sheet.end.y, Picture.BASE.y - 8.0)
	assert_gte(sheet.position.y, 8.0)
	assert_eq(main.question_sheet.get_parent(), main.talk_view.papers as Node, "it lies in the talk view")
	assert_true((_find("Desk", main.talk_view) as Control).visible, "on the desk")
	assert_eq((_find("SheetTitle", main.question_sheet) as Label).text, str(row["name"]))


func test_a_promise_is_made_from_the_sheet() -> void:
	await _start_main()
	main.use_simulation(H.quiet_sim({}, [
		H.adventurer("a", "Fighter", "D", {"name": "Linna Kesh", "trust": 70}),
		H.adventurer("b", "Cleric", "D", {"name": "Corvin Ashby"}),
	]))
	DeskVisits.open_request(main.sim, main.sim.find_adventurer("a"), "with", "b")
	main.sim.changed()  # changed directly, not by an action: tell the view cache
	main.refresh()
	main._on_answer_request("a")
	await wait_process_frames(2)
	assert_eq(main.question_sheet.key, Simulation.request_key("a"), "her request is on the sheet")
	var promise := _find("Choice_promise_with", main.question_sheet) as Button
	assert_not_null(promise, "Choice_promise_with is on the sheet")
	assert_true(promise.is_visible_in_tree() and not promise.disabled, "Choice_promise_with can be pressed")
	promise.pressed.emit()
	assert_false(main.sim.find_adventurer("a").promises.is_empty(), "a promise is made")


func test_recall_opens_on_a_note_even_with_the_sheet_put_away() -> void:
	await _start_main()
	var id := str(main.sim.view()["hall"][0]["id"])
	main._on_talk(id)
	await wait_process_frames(2)
	main._show_recall([{"day": 1, "how": "saw", "words": "They came back."}])
	assert_true(main.recall_note.is_visible_in_tree(), "the note is laid beside the sheet")
	assert_eq(main.recall_note.get_parent(), main.talk_view.papers as Node)
	assert_true(main.question_sheet.is_visible_in_tree(), "which stays out")
	assert_eq((main.recall_note.find_child("RecallEntry", true, false) as Label).text, "Day 1, you saw to it: They came back.")
	main.leave_counter()
	assert_false(main.recall_note.visible, "the note goes when the talk ends")
	assert_false(main.question_sheet.is_open())
	main._show_recall([{"day": 1, "how": "saw", "words": "They came back."}])
	assert_true(main.recall_note.is_visible_in_tree(), "the note shows with the sheet away")
	assert_true(Rect2(Vector2.ZERO, Picture.BASE).encloses(_rect(main.recall_note)), "in the picture")
	assert_eq(QuestionSheet.recall_text({"day": 3, "how": "heard", "from": "Hal", "words": "It went badly."}),
		"Day 3, Hal said: “It went badly.”", "what was heard is quoted")
