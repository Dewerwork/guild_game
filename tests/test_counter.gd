extends GutTest
## The counter (CTR-8, CTR-9) and papers on the desk (DSK-4, DSK-5): Talk
## walks someone to the talking spot and back, their words wait for them to
## get there, bubbles stay inside the picture and only the last three stay,
## patience running out sends them back, and a paper lies on the desk with
## the hall still in view, lifts on Tab, and is put away with Esc.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")
const HallPerson := preload("res://ui/hall_person.gd")
const HallScene := preload("res://ui/hall_scene.gd")
const DeskPaper := preload("res://ui/desk/desk_paper.gd")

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


func test_talk_walks_them_to_the_counter_and_back() -> void:
	_quiet(false)
	var hal := main.hall.person_for("a1") as HallPerson
	var seat := hal.goal
	main._on_talk("a1")
	assert_eq(hal.goal, Vector2(HallScene.TALK_X, HallScene.COUNTER_FEET_Y * HallScene.S), "he walks to the talking spot")
	assert_eq(hal.goal_scale, HallPerson.NEAR, "up close")
	assert_true(hal.is_walking())
	assert_true(main.bubbles.shown().is_empty(), "his first words wait until he is there")
	assert_true(main.notepad.is_open(), "but the notepad is ready at once")
	await wait_for_signal(main.hall.talker_arrived, 6.0)
	await wait_process_frames(1)
	assert_false(main.bubbles.shown().is_empty(), "there, he speaks")
	main.leave_counter()
	assert_true(main.counter().is_empty())
	assert_eq(hal.goal, seat, "then goes back to where he was")


func test_with_moves_skipped_they_are_there_at_once() -> void:
	_quiet()
	main._on_talk("a1")
	var hal := main.hall.person_for("a1") as HallPerson
	assert_false(hal.is_walking(), "a step, not a walk")
	assert_eq(hal.goal.x, HallScene.TALK_X)
	assert_eq(main.bubbles.texts().back(), main.notepad.conversation.line_texts().back(), "his greeting is in a bubble")


func test_bubbles_sit_beside_the_speaker_inside_the_picture() -> void:
	_quiet()
	main._on_talk("a1")
	var hal := main.hall.person_for("a1") as HallPerson
	var bubble := main.bubbles.shown().back() as Control
	var picture := Rect2(16, 16, 1280 - 32, 720 - 32)
	assert_true(picture.encloses(bubble.get_global_rect()), "inside the picture: %s" % bubble.get_global_rect())
	assert_gt(bubble.get_global_rect().position.x, hal.get_global_rect().get_center().x, "to his right")
	var tail := main.bubbles.tail_of(bubble)
	assert_true(hal.get_global_rect().grow(4).has_point(tail.get_global_rect().get_center() + Vector2(0, 12)),
		"its tail points down at him")


func test_three_bubbles_stay_and_older_ones_go() -> void:
	_quiet()
	for i: int in range(5):
		main.bubbles.say({"speaker": "adventurer", "text": "Line %d" % i, "index": i}, Vector2(600, 150))
	assert_eq(main.bubbles.texts(), ["Line 2", "Line 3", "Line 4"], "the last three, oldest first")
	var rects := main.bubbles.shown().map(func(b: Control) -> Rect2: return b.get_global_rect())
	for i: int in range(rects.size()):
		for j: int in range(i + 1, rects.size()):
			assert_false((rects[i] as Rect2).intersects(rects[j]), "bubbles %d and %d do not cover each other" % [i, j])


func test_the_clerks_lines_rise_from_the_desk_edge() -> void:
	_quiet()
	main._on_talk("a1")
	main._on_choose(Simulation.chat_key("a1"), "yourself")
	var mine: Array = main.bubbles.shown().filter(func(b: Control) -> bool:
		return b.get_global_rect().end.y > HallScene.HEIGHT - 40)
	assert_eq(mine.size(), 1, "the clerk's question, just above the desk")


func test_patience_running_out_sends_them_back() -> void:
	_quiet()
	main.sim.find_adventurer("a1").patience_left = 1
	main._on_talk("a1")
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
	assert_false(main.notepad.is_open())
	assert_eq(main.bubbles.texts().back(), main.sim.conversation_view(Simulation.chat_key("a1"))["transcript"].back()["text"],
		"their parting words are the last bubble")


func test_talking_to_someone_else_puts_the_first_aside() -> void:
	_quiet()
	main._on_talk("a1")
	main._on_talk("a2")
	assert_eq(main.counter()["id"], "a2")
	assert_eq((main.hall.person_for("a1") as HallPerson).goal_scale, HallPerson.FAR, "Hal goes back")
	assert_eq((main.hall.person_for("a2") as HallPerson).goal.x, HallScene.TALK_X, "Wenna steps up")


func test_esc_at_the_counter_says_goodbye() -> void:
	_quiet()
	main._on_talk("a1")
	main._input(_key(KEY_ESCAPE))
	assert_true(main.sim.conversation_view(Simulation.chat_key("a1"))["ended"], "Esc says goodbye")
	assert_true(main.counter().is_empty())


# --- Papers on the desk ---------------------------------------------------------------


func test_a_paper_lies_on_the_desk_with_the_hall_in_view() -> void:
	_quiet()
	main._on_open_file("a1")
	await wait_process_frames(3)
	var paper := main.file_dialog.panel.get_global_rect()
	assert_gte(paper.position.y, HallScene.HEIGHT, "it lies on the desk, below the hall")
	assert_lte(paper.size.y, DeskPaper.LYING_HEIGHT + 0.5, "at most 400 tall")
	assert_lte(paper.size.x, DeskPaper.MAX_WIDTH + 0.5, "and 1000 wide")
	assert_lte(paper.end.y, 720 - 8)
	(main.hall.person_for("a2") as BaseButton).pressed.emit()
	assert_true(main.option_tags.is_open(), "the hall can still be clicked")
	main.option_tags.close()


func test_tab_lifts_the_paper_over_the_hall_and_puts_it_back() -> void:
	_quiet()
	main._on_open_file("a1")
	await wait_process_frames(3)
	var lying := main.file_dialog.panel.get_global_rect()
	main._input(_key(KEY_TAB))
	await wait_process_frames(3)
	var lifted := main.file_dialog.panel.get_global_rect()
	assert_true(main.file_dialog.lifted)
	assert_lt(lifted.position.y, HallScene.HEIGHT, "over the hall")
	assert_gte(lifted.size.y, lying.size.y, "as tall as it needs, up to 680")
	assert_lte(lifted.size.y, 680.5)
	main._input(_key(KEY_TAB))
	await wait_process_frames(3)
	assert_false(main.file_dialog.lifted, "and back down")
	assert_eq(main.file_dialog.panel.get_global_rect(), lying)


func test_a_click_on_the_top_edge_lifts_it() -> void:
	_quiet()
	main._on_open_file("a1")
	await wait_process_frames(3)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = Vector2(40, 4)
	main.file_dialog._on_panel_input(click)
	assert_true(main.file_dialog.lifted)


func test_a_file_lies_beside_the_talk_and_esc_puts_away_the_talk_first() -> void:
	_quiet()
	main._on_talk("a1")
	main._on_open_file("a1")
	await wait_process_frames(3)
	assert_true(main.notepad.is_open())
	assert_true(main.file_dialog.visible)
	assert_gt(main.file_dialog.panel.get_global_rect().position.x, main.notepad.pad.get_global_rect().end.x,
		"right of the notepad")
	main._input(_key(KEY_ESCAPE))
	assert_true(main.counter().is_empty(), "Esc ends the talk first")
	assert_true(main.file_dialog.visible, "the file stays")
	main._input(_key(KEY_ESCAPE))
	assert_false(main.file_dialog.visible, "then Esc puts the file away")


func test_typing_in_the_notes_never_picks_a_choice() -> void:
	_quiet()
	main._on_talk("a1")
	main._on_open_file("a1")
	await wait_process_frames(2)
	var notes := main.file_dialog.find_child("Notes", true, false) as TextEdit
	notes.grab_focus()
	var said := main.notepad.conversation.line_texts().size()
	var one := _key(KEY_1)
	one.unicode = "1".unicode_at(0)
	get_viewport().push_input(one)
	var release := one.duplicate() as InputEventKey
	release.pressed = false
	get_viewport().push_input(release)
	await wait_process_frames(1)
	assert_eq(main.notepad.conversation.line_texts().size(), said, "nothing said")
	assert_string_contains(notes.text, "1", "the key went into the notes")


# --- The other dealings (CTR-14) --------------------------------------------------------


func test_a_client_steps_up_with_the_form_on_the_desk_and_steps_back_on_step_away() -> void:
	main.skip_moves = true
	var quest_id := str(main.sim.view()["desk"][0]["id"])
	main._on_see_client(quest_id)
	var client := main.hall.client_for(quest_id) as HallPerson
	assert_eq(client.goal.x, HallScene.TALK_X, "the client stands at the talking spot")
	assert_true(main.interview_dialog.visible, "the posting form lies on the desk")
	assert_gte(main.interview_dialog.panel.get_global_rect().position.y, HallScene.HEIGHT, "below the hall")
	assert_true(main.notepad.is_open(), "the questions are on the notepad")
	assert_false(main.bubbles.shown().is_empty(), "and the client speaks in bubbles")
	(main.interview_dialog.find_child("StepAway", true, false) as BaseButton).pressed.emit()
	assert_true(main.counter().is_empty())
	assert_ne(client.goal.x, HallScene.TALK_X, "they step back to wait")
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
	var names := {"Hal Brenner": main.hall.person_for("a1"), "Wenna Tull": main.hall.person_for("a2")}
	var transcript: Array = sim.conversation_view(key)["transcript"]
	var checked := 0
	for bubble: Control in main.bubbles.shown():
		var index := int(str(bubble.name).trim_prefix("Bubble_"))
		var line: Dictionary = transcript[index]
		var tail := main.bubbles.tail_of(bubble)
		if not names.has(str(line["name"])) or tail == null or not tail.visible:
			continue
		var speaker := names[str(line["name"])] as Control
		assert_lt(absf(tail.get_global_rect().get_center().x - speaker.get_global_rect().get_center().x), 60.0,
			"%s's words point at them" % line["name"])
		checked += 1
	assert_gt(checked, 0, "someone in the party answered")
	(main.debrief_dialog.find_child("CloseDebrief", true, false) as BaseButton).pressed.emit()
	assert_true(main.counter().is_empty(), "filed, the party goes back")
