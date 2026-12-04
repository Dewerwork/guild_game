extends GutTest
## The counter (CTR-8, CTR-9) and papers (DSK-4, DSK-5): Talk walks someone
## to the talking spot and back, the screen turns to face them once they are
## there and their words wait until then, bubbles stay in the column above
## them, scene bubbles keep the last three, patience running out sends them
## back, and a paper lies in the picture with the hall still in reach, is not
## lifted by Tab any more, and is put away with Esc.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")
const HallPerson := preload("res://ui/hall_person.gd")
const HallScene := preload("res://ui/hall_scene.gd")
const Paper := preload("res://ui/paper/paper.gd")
const Picture := preload("res://ui/picture.gd")
const TalkView := preload("res://ui/views/talk_view.gd")
const BubbleColumn := preload("res://ui/talk/bubble_column.gd")
const Blank := preload("res://ui/paper/blank.gd")

var main: Main


func before_each() -> void:
	main = MainScene.instantiate() as Main
	main.start_seed = 11
	main.stamp_seconds = 0.0
	main.use_settings = false
	add_child_autofree(main)
	main.bubbles.fade_seconds = 0.0


func after_each() -> void:
	await wait_process_frames(2)


func _quiet(skip: bool = true) -> void:
	main.skip_moves = skip
	main.use_simulation(H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D", {"name": "Hal Brenner"}),
		H.adventurer("a2", "Cleric", "D", {"name": "Wenna Tull"})]))


func _key(keycode: Key) -> InputEventKey:
	var key := InputEventKey.new()
	key.keycode = keycode
	key.pressed = true
	return key


## Waits until the screen shows a view, for a few seconds at most.
func _until_at(view: String) -> void:
	for i: int in range(400):
		if main.view_manager.current() == view and not main.view_manager.is_moving():
			return
		await wait_process_frames(1)


## Where a bubble's tail ends, across the bubble's own width and height.
func _tail_tip(bubble: Control) -> Vector2:
	var points: PackedVector2Array = bubble.get_node("Tail").get("_points")
	return points[2]


func test_talk_walks_them_to_the_counter_and_back() -> void:
	_quiet(false)
	var hal := main.hall.person_for("a1") as HallPerson
	var seat := hal.goal
	main._on_talk("a1")
	assert_eq(hal.goal, Vector2(HallScene.TALK_X, HallScene.COUNTER_FEET_Y * HallScene.S), "he walks to the talking spot")
	assert_eq(hal.goal_scale, HallPerson.NEAR, "up close")
	assert_true(hal.is_walking())
	assert_eq(main.view_manager.current(), "desk", "the walk is seen in the hall")
	assert_true(main.talk_view.bubbles.shown().is_empty(), "his first words wait until he is there")
	assert_true(main.question_sheet.is_open(), "but the question sheet is ready at once")
	assert_eq(main.question_sheet.key, Simulation.chat_key("a1"))
	await wait_for_signal(main.hall.talker_arrived, 6.0)
	await _until_at("talk")
	assert_eq(main.view_manager.current(), "talk", "there, the screen turns to face him")
	assert_false(main.talk_view.bubbles.shown().is_empty(), "and he speaks")
	main.leave_counter()
	assert_true(main.counter().is_empty())
	assert_eq(hal.goal, seat, "then goes back to where he was")
	assert_eq(main.view_manager.current(), "talk", "his last words stay a moment")
	await wait_seconds(Main.LAST_WORDS + 0.2)
	await _until_at("desk")
	assert_eq(main.view_manager.current(), "desk", "and the screen turns back to the hall")


func test_with_moves_skipped_they_are_there_at_once() -> void:
	_quiet()
	main._on_talk("a1")
	var hal := main.hall.person_for("a1") as HallPerson
	assert_false(hal.is_walking(), "a step, not a walk")
	assert_eq(hal.goal.x, HallScene.TALK_X)
	assert_eq(main.view_manager.current(), "talk", "face to face at once")
	assert_eq(main.talk_view.bubbles.texts().back(), main.question_sheet.line_texts().back(), "his greeting is in a bubble")


func test_bubbles_sit_above_the_speaker_inside_the_column() -> void:
	_quiet()
	main._on_talk("a1")
	await wait_process_frames(2)
	var hal := main.talk_view.figure_of("a1")
	var bubble := main.talk_view.bubbles.shown().back() as Control
	var column := Rect2(BubbleColumn.LEFT, BubbleColumn.TOP, BubbleColumn.RIGHT - BubbleColumn.LEFT,
		TalkView.PORTRAIT_TOP - BubbleColumn.TOP)
	var rect := Rect2(bubble.position, bubble.size)
	assert_true(column.encloses(rect), "inside the column: %s" % rect)
	assert_true(Rect2(Vector2.ZERO, Picture.BASE).grow(-16).encloses(rect), "and well inside the picture")
	assert_eq(rect.position.x, BubbleColumn.LEFT, "his words lean left")
	assert_lte(rect.end.y, hal.position.y, "above his head")
	var tip := rect.position + _tail_tip(bubble)
	assert_gt(tip.y, rect.end.y, "its tail points down")
	assert_lte(tip.y, hal.position.y, "as far as his head")
	assert_gt(tip.x, rect.position.x + 30.0, "and leans toward him")


func test_three_bubbles_stay_and_older_ones_go() -> void:
	_quiet()
	for i: int in range(5):
		main.bubbles.say({"speaker": "adventurer", "text": "Line %d" % i, "index": i},
			main.bubbles.global_position + Vector2(600, 600))
	assert_eq(main.bubbles.texts(), ["Line 2", "Line 3", "Line 4"], "the last three, oldest first")
	var rects := main.bubbles.shown().map(func(b: Control) -> Rect2: return b.get_global_rect())
	for i: int in range(rects.size()):
		for j: int in range(i + 1, rects.size()):
			assert_false((rects[i] as Rect2).intersects(rects[j]), "bubbles %d and %d do not cover each other" % [i, j])


func test_the_clerks_lines_lean_to_the_desk_side() -> void:
	_quiet()
	main._on_talk("a1")
	main._on_choose(Simulation.chat_key("a1"), "yourself")
	var mine: Array = main.talk_view.bubbles.shown().filter(func(b: Control) -> bool: return bool(b.get_meta("mine", false)))
	assert_eq(mine.size(), 1, "the clerk's question")
	var bubble := mine[0] as Control
	assert_almost_eq(bubble.position.x + bubble.size.x, BubbleColumn.RIGHT, 1.0, "its right edge at the column's right")
	assert_gt(_tail_tip(bubble).x, bubble.size.x, "its tail points right, toward the desk")
	var theirs: Array = main.talk_view.bubbles.shown().filter(func(b: Control) -> bool: return not bool(b.get_meta("mine", false)))
	for other: Control in theirs:
		assert_eq(other.position.x, BubbleColumn.LEFT, "theirs lean left")


func test_patience_running_out_sends_them_back() -> void:
	_quiet()
	main.sim.find_adventurer("a1").patience_left = 1
	main._on_talk("a1")
	# From here the screen takes its time, so their last words can be seen to stay.
	main.skip_moves = false
	for i: int in range(20):
		if main.counter().is_empty():
			break
		var topics: Array = main.sim.conversation_view(Simulation.chat_key("a1"))["choices"].filter(
			func(c: Dictionary) -> bool: return bool(c.get("topic", false)))
		if topics.is_empty():
			break
		main._on_choose(Simulation.chat_key("a1"), str(topics[0]["id"]))
	assert_true(main.sim.conversation_view(Simulation.chat_key("a1"))["ended"], "they have had enough")
	assert_true(main.counter().is_empty(), "and go back to their place")
	assert_false(main.question_sheet.is_open())
	assert_eq(main.talk_view.bubbles.texts().back(), main.sim.conversation_view(Simulation.chat_key("a1"))["transcript"].back()["text"],
		"their parting words are the last bubble")
	assert_eq(main.view_manager.current(), "talk", "which stays a moment")
	await wait_seconds(Main.LAST_WORDS + 0.2)
	await _until_at("desk")
	assert_eq(main.view_manager.current(), "desk", "then the screen turns back to the hall")
	assert_true(main.talk_view.bubbles.shown().is_empty())


func test_talking_to_someone_else_puts_the_first_aside() -> void:
	_quiet()
	main._on_talk("a1")
	main._on_talk("a2")
	assert_eq(main.counter()["id"], "a2")
	assert_eq((main.hall.person_for("a1") as HallPerson).goal_scale, HallPerson.FAR, "Hal goes back")
	assert_eq((main.hall.person_for("a2") as HallPerson).goal.x, HallScene.TALK_X, "Wenna steps up")
	assert_eq(main.talk_view.people_ids(), ["a2"] as Array[String], "and it is Wenna face to face")
	assert_eq(main.question_sheet.key, Simulation.chat_key("a2"))


func test_esc_at_the_counter_says_goodbye() -> void:
	_quiet()
	main._on_talk("a1")
	main._input(_key(KEY_ESCAPE))
	assert_true(main.sim.conversation_view(Simulation.chat_key("a1"))["ended"], "Esc says goodbye")
	assert_true(main.counter().is_empty())
	assert_eq(main.view_manager.current(), "desk", "and the screen is back at the hall")


# --- Papers ---------------------------------------------------------------------------


func test_a_paper_lies_in_the_picture_with_the_hall_in_reach() -> void:
	_quiet()
	main._on_open_file("a1")
	await wait_process_frames(3)
	var file := main.file_dialog
	assert_true(file.is_visible_in_tree(), "the file is laid where the clerk is")
	assert_eq(file.get_parent(), main.desk_view as Node, "over the base view")
	var paper := Rect2(file.position, file.size)
	assert_eq(paper.size, file.sheet_size(), "at its own size: a file is 180 by 250 at 3 times, in its folder")
	assert_true(Rect2(Vector2.ZERO, Picture.BASE).encloses(paper), "inside the picture: %s" % paper)
	assert_lte(paper.end.y, Picture.BASE.y - Paper.FRONT_STRIP + 0.5, "clear of the stamp rack")
	# Nothing dims the screen (UX-E6): no sheet of colour lies over the hall.
	for node: Node in main.find_children("*", "ColorRect", true, false):
		var sheet := node as ColorRect
		assert_false(sheet.is_visible_in_tree() and sheet.color.a > 0.0 and sheet.color.a < 1.0 and sheet.size.x >= Picture.BASE.x,
			"%s does not dim the screen" % sheet.name)
	(main.hall.person_for("a2") as BaseButton).pressed.emit()
	assert_true(main.option_tags.is_open(), "the hall can still be clicked")
	assert_true(file.visible, "and the file stays out")
	main.option_tags.close()


## Tab lifted a paper over the hall. It no longer does (UX-E7): a paper stays
## where it lies, and Tab turns the question sheet over in a talk.
func test_tab_no_longer_lifts_a_paper_and_turns_the_sheet_over() -> void:
	_quiet()
	main._on_open_file("a1")
	await wait_process_frames(3)
	var lying := Rect2(main.file_dialog.position, main.file_dialog.size)
	main._input(_key(KEY_TAB))
	await wait_process_frames(3)
	assert_eq(Rect2(main.file_dialog.position, main.file_dialog.size), lying, "the file lies as it lay")
	assert_true(main.file_dialog.visible)
	main._on_talk("a1")
	await wait_process_frames(2)
	assert_eq(main.question_sheet.side(), 1)
	main._input(_key(KEY_TAB))
	assert_eq(main.question_sheet.side(), 2, "Tab turns the sheet to the transcript")
	main._input(_key(KEY_TAB))
	assert_eq(main.question_sheet.side(), 1, "and back")


## A click on a paper's top edge lifted it. Now a click on a paper whose edge
## shows from under another brings it to the top (7.6).
func test_a_click_on_a_papers_edge_brings_it_to_the_top() -> void:
	main.skip_moves = true
	var quest_id := str(main.sim.view()["desk"][0]["id"])
	main._on_see_client(quest_id)
	main._on_open_file(str(main.sim.view()["hall"][0]["id"]))
	await wait_process_frames(3)
	var form := main.interview_dialog
	var file := main.file_dialog
	assert_eq(form.position, TalkView.PAPER_AT, "the posting form at the paper's place")
	assert_eq(file.position, TalkView.SECOND_PAPER_AT, "the file a little down and right, so the form's edge shows")
	assert_eq(main._top_paper(), file as Paper, "the file is on top")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = Vector2(12, 12)
	click.global_position = form.global_position + Vector2(12, 12)
	form._gui_input(click)
	var release := click.duplicate() as InputEventMouseButton
	release.pressed = false
	form._gui_input(release)
	assert_eq(main._top_paper(), form as Paper, "a click on the form's edge brings it to the top")
	assert_true(file.visible, "with the file still out under it")
	assert_eq(form.position, TalkView.PAPER_AT, "and it has not moved")


## Esc used to end the talk before the file. Now Esc puts down the top paper
## first (6.1), and then ends the talk.
func test_a_file_lies_beside_the_sheet_and_esc_puts_the_file_away_first() -> void:
	_quiet()
	main._on_talk("a1")
	main._on_open_file("a1")
	await wait_process_frames(3)
	assert_true(main.question_sheet.is_open())
	assert_true(main.question_sheet.is_visible_in_tree())
	assert_true(main.file_dialog.is_visible_in_tree())
	assert_eq(main.file_dialog.get_parent(), main.talk_view.papers as Node, "the file lies on the talk view's desk")
	assert_eq(main.file_dialog.position, TalkView.PAPER_AT, "at the paper's place")
	assert_eq(main.question_sheet.position, TalkView.SHEET_AT, "left of the question sheet")
	assert_lte(main.file_dialog.position.x + main.file_dialog.size.x, main.question_sheet.position.x + 6.0,
		"and not over it")
	assert_gte(main.file_dialog.position.x, TalkView.HALF, "on the desk half")
	main._input(_key(KEY_ESCAPE))
	assert_false(main.file_dialog.visible, "Esc puts the top paper away first")
	assert_false(main.counter().is_empty(), "the talk goes on")
	main._input(_key(KEY_ESCAPE))
	assert_true(main.counter().is_empty(), "then Esc ends the talk")


func test_typing_in_the_notes_never_picks_a_choice() -> void:
	_quiet()
	main._on_talk("a1")
	main._on_open_file("a1")
	await wait_process_frames(2)
	var notes := main.file_dialog.find_child("Notes", true, false) as Blank
	assert_not_null(notes, "the file has a notes page")
	main.file_dialog.turn_to(main.file_dialog.body.page_of(notes))
	await wait_process_frames(1)
	notes.start()
	assert_true(main._typing(), "the keys are the notes' while they are written")
	var said := main.question_sheet.line_texts().size()
	var one := _key(KEY_1)
	one.unicode = "1".unicode_at(0)
	get_viewport().push_input(one)
	var release := one.duplicate() as InputEventKey
	release.pressed = false
	get_viewport().push_input(release)
	await wait_process_frames(1)
	assert_eq(main.question_sheet.line_texts().size(), said, "nothing said")
	assert_eq(main.sim.conversation_view(Simulation.chat_key("a1"))["transcript"].size(), said)
	assert_string_contains(notes.text, "1", "the key went into the notes")
	notes.finish()


# --- The other dealings (CTR-14) --------------------------------------------------------


func test_a_client_steps_up_with_the_form_on_the_desk_and_steps_back_when_it_is_put_down() -> void:
	main.skip_moves = true
	var quest_id := str(main.sim.view()["desk"][0]["id"])
	main._on_see_client(quest_id)
	var client := main.hall.client_for(quest_id) as HallPerson
	assert_eq(client.goal.x, HallScene.TALK_X, "the client stands at the talking spot")
	assert_eq(main.view_manager.current(), "talk", "face to face")
	assert_true(main.interview_dialog.is_visible_in_tree(), "the posting form lies on the desk")
	assert_eq(main.interview_dialog.get_parent(), main.talk_view.papers as Node)
	assert_gte(main.interview_dialog.position.x, TalkView.HALF, "on the right half")
	assert_true(main.question_sheet.is_open(), "the questions are on the question sheet")
	assert_false(main.talk_view.bubbles.shown().is_empty(), "and the client speaks in bubbles")
	# There is no Step away button any more: the form is put down.
	main.interview_dialog.put_away()
	assert_true(main.counter().is_empty())
	assert_ne(client.goal.x, HallScene.TALK_X, "they step back to wait")
	assert_eq(main.view_manager.current(), "desk")
	main._on_see_client(quest_id)
	assert_eq(main.counter()["id"], quest_id, "and can be seen again")


func test_closing_a_counter_paper_with_esc_sends_them_back() -> void:
	main.skip_moves = true
	var quest_id := str(main.sim.view()["desk"][0]["id"])
	main._on_see_client(quest_id)
	main._input(_key(KEY_ESCAPE))
	assert_true(main.counter().is_empty(), "Esc puts the client aside")
	assert_false(main.interview_dialog.visible, "with the form")


func test_in_a_debrief_the_tail_points_at_whoever_answers() -> void:
	main.skip_moves = true
	var sim := H.quiet_sim({"distance_days": 1, "work_days": 1, "visible_tags": ["beasts"]},
		[H.adventurer("a1", "Fighter", "D", {"name": "Hal Brenner"}), H.adventurer("a2", "Cleric", "D", {"name": "Wenna Tull"})])
	main.use_simulation(sim)
	main.debrief_dialog.flash_seconds = 0.0
	var party_id := H.post_and_dispatch(sim, ["a1", "a2"], 40)
	H.end_days(sim, 3)
	main.refresh()
	main._on_debrief(party_id)
	assert_eq(main.counter()["kind"], "party")
	var key := Simulation.debrief_key(party_id)
	for choice: String in ["about_job", "ask_rank"]:
		main._on_choose(key, choice)
	var names := {"Hal Brenner": "a1", "Wenna Tull": "a2"}
	var transcript: Array = sim.conversation_view(key)["transcript"]
	var by_text := {}
	for line: Dictionary in transcript:
		by_text[str(line["text"])] = line
	var checked := 0
	var last_speaker := ""
	for bubble: Control in main.talk_view.bubbles.shown():
		var line: Dictionary = by_text.get(str(bubble.get_meta("text", "")), {})
		if not names.has(str(line.get("name", ""))) or bool(bubble.get_meta("mine", false)):
			continue
		last_speaker = str(names[str(line["name"])])
		var who := bubble.get_node_or_null("Who") as Label
		assert_not_null(who, "with several there, a bubble carries a name")
		if who != null:
			assert_eq(who.text, str(line["name"]), "the name of whoever said it")
		# They step to the middle to say it, so the tail leaves the bubble's
		# left and leans right, down to where they stand.
		assert_eq(float(bubble.get_meta("tail_x")), TalkView.PERSON_X, "%s's words point at them" % line["name"])
		var tail := bubble.get_node_or_null("Tail") as Control
		assert_not_null(tail, "and the bubble keeps its tail")
		assert_gt(_tail_tip(bubble).y, bubble.size.y, "pointing down")
		checked += 1
	assert_gt(checked, 0, "someone in the party answered")
	assert_eq(main.talk_view.front(), last_speaker, "whoever spoke last stands in the middle")
	(main.debrief_dialog.find_child("CloseDebrief", true, false) as BaseButton).pressed.emit()
	assert_true(main.counter().is_empty(), "filed, the party goes back")
