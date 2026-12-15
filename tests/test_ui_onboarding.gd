extends GutTest
## The tutorial week on screen (onboarding build brief, part 3): the outgoing
## clerk stands at the desk end of the counter and speaks in bubbles; what
## she points at is marked with a chalk tick or a wax tag and nothing else
## changes; her crib book lies in the drawer and turns its pages; talking to
## her offers "The job"; on day 8 she has gone and the book stays. A campaign
## begun without her shows none of it.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const HallScene := preload("res://ui/hall_scene.gd")
const HallPerson := preload("res://ui/hall_person.gd")
const Settings := preload("res://ui/settings.gd")
const GuideTargets := preload("res://ui/onboarding/guide_targets.gd")
const GuideMarks := preload("res://ui/onboarding/guide_marks.gd")
const Bubbles := preload("res://ui/bubbles.gd")
const Clerk := preload("res://tools/tutorial_clerk.gd")
const TaskSlip := preload("res://ui/onboarding/task_slip.gd")
const Guide := preload("res://ui/onboarding/guide.gd")

var main: Main


func _start(tutorial: bool, opens: bool = false) -> void:
	main = MainScene.instantiate() as Main
	main.start_seed = 1234
	main.stamp_seconds = 0.0
	main.use_settings = false
	main.skip_moves = true
	main.start_tutorial = tutorial
	main.guide_opens = opens
	add_child_autofree(main)
	await wait_process_frames(2)


func before_each() -> void:
	await _start(true)


func after_each() -> void:
	await wait_process_frames(2)


## Plays on with the clerk who does as she says until she points at a thing
## (on or after a day), and shows the screen as it then stands.
func _play_to(target: String, day: int = 1) -> bool:
	var clerk := Clerk.new("full")
	clerk.stop_when = func(sim: Simulation) -> bool:
		var view := sim.onboarding_view()
		return int(view["day"]) >= day and (view["points_at"] as Array).has(target)
	clerk.play_week(main.sim)
	main.refresh()
	await wait_process_frames(2)
	return clerk.stopped


func _mark(key: String) -> Control:
	main.guide.place_marks()
	return main.guide.marks.shown().get(key)


func _guide_id() -> String:
	return str(main.sim.onboarding_view()["guide"]["id"])


func test_she_stands_at_the_desk_end_of_the_counter() -> void:
	var figure := main.hall.guide_figure()
	assert_not_null(figure, "her figure is in the hall")
	assert_eq(figure.feet, HallScene.GUIDE_SPOT, "at the guide's spot")
	assert_almost_eq(figure.art_scale, HallPerson.NEAR, 0.01, "up at the counter")
	assert_true(figure.is_visible_in_tree())
	assert_eq(figure.person_id, _guide_id())
	await main.go_to_desk_top()
	await wait_process_frames(2)
	assert_not_null(main.desk_top_view.guide_at_edge, "and at the desk top's edge")


func test_her_lines_are_bubbles_above_her() -> void:
	var said := main.guide.says.texts()
	assert_eq(said.size(), 1, "her first line is up")
	assert_gt(said[0].length(), 10)
	assert_eq(main.guide.waiting().size(), 0)
	var bubble := main.guide.says.shown()[0]
	assert_lt(bubble.get_global_rect().end.y, main.hall.head_of(main.hall.guide_figure()).y + 1.0, "above her head")
	assert_eq(main.sim.take_guide_lines().size(), 0, "the screen took them")


func test_clicking_her_offers_talk_and_the_crib_book() -> void:
	main.hall.guide_figure().pressed.emit()
	assert_true(main.option_tags.is_open())
	assert_eq(main.option_tags.kind, "guide")
	var labels := main.option_tags._options.map(func(option: Dictionary) -> String: return str(option["id"]))
	assert_eq(labels, ["guide_talk", "crib_book"])
	main.option_tags.pick(0)
	await wait_process_frames(2)
	assert_eq(main.view_manager.current(), "talk", "Talk opens the talk view with her")
	assert_eq(main.talk_view.people_ids(), [_guide_id()] as Array[String])
	assert_true(main.question_sheet.is_open())


func test_a_mark_shows_on_what_she_points_at_and_goes_when_the_lesson_is_done() -> void:
	# In the hall: the first lesson points at her.
	assert_not_null(_mark("guide"), "a tick beside her")
	assert_eq((_mark("guide") as GuideMarks.Mark).mark, "tick")
	# In the talk view: a tag on the question sheet, gone once asked twice.
	assert_true(await _play_to("question_sheet"), "the week reaches the follow-up lesson")
	assert_null(_mark("guide"), "the old mark has gone")
	var veteran := (main.sim.onboarding as Onboarding).role("veteran_at_home")
	main._on_talk(veteran.id)
	await wait_process_frames(2)
	assert_eq(main.view_manager.current(), "talk")
	var ring := _mark("question_sheet") as GuideMarks.Mark
	assert_not_null(ring, "a ring on the sheet")
	var line: Button = main.question_sheet.lines_on_page()[0]
	assert_true(line.get_global_rect().grow(30).has_point(ring.get_global_rect().get_center()), "round the first line to ask")
	var clerk := Clerk.new("full")
	clerk.follow(main.sim, {"kind": "asked_twice", "arg": "veteran_at_home"})
	main.refresh()
	assert_null(_mark("question_sheet"), "gone when the lesson is done")


func test_a_thing_in_another_view_is_marked_on_the_way_to_it() -> void:
	assert_true(await _play_to("drawer", 4), "the week reaches the overdue party")
	await main._leave_talk("desk")
	# The book in the drawer is the thing; from the hall the arrow leads down.
	var way := _mark("tracking_book") as GuideMarks.Mark
	assert_not_null(way, "on the desk lip, in the hall")
	assert_true(way.way)
	assert_eq(way.key, "Down", "with the key that goes there")
	assert_gt(way.global_position.y, main.desk_view.lip.global_position.y - 30.0)
	await main.go_to_shelf()
	await wait_process_frames(2)
	var at_drawer := _mark("tracking_book") as GuideMarks.Mark
	assert_not_null(at_drawer)
	assert_false(at_drawer.way, "on the book itself, under the desk")
	var drawer: Control = main.shelf_view.get_node("BookDrawer")
	assert_true(drawer.get_global_rect().grow(120).has_point(at_drawer.get_global_rect().get_center()))
	main.shelf_view.tracking_book.pressed.emit()
	await wait_process_frames(3)
	assert_true(main.tracking_book.visible, "the tracking book is opened")
	assert_null(_mark("drawer"), "and the mark has gone: the lesson is done")


func test_a_door_is_marked_in_the_hallway() -> void:
	assert_true(await _play_to("infirmary_door", 5))
	await main._leave_talk("desk")
	assert_true((_mark("infirmary_door") as GuideMarks.Mark).way, "at the hall's edge first")
	await main.go_to_hallway()
	await wait_process_frames(2)
	var mark := _mark("infirmary_door") as GuideMarks.Mark
	assert_false(mark.way)
	var door := main.hallway_view.door_for("infirmary")
	assert_true(door.get_global_rect().grow(60).has_point(mark.get_global_rect().get_center()), "beside the Infirmary's door")


func test_marking_changes_nothing_else_on_screen() -> void:
	assert_true(await _play_to("snuffer"))
	assert_not_null(_mark("snuffer"))
	# Her layer holds her bubbles, her marks and her note. Only the note
	# takes a click (Show me, and the skip); a mark never does.
	assert_eq(main.guide.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	for child: Node in main.guide.get_children():
		assert_true(child is Bubbles or child is GuideMarks or child is TaskSlip, "%s is bubbles, marks or the note" % child.name)
	for mark: Control in main.guide.marks.get_children():
		assert_true(mark is GuideMarks.Mark)
		assert_eq(mark.mouse_filter, Control.MOUSE_FILTER_IGNORE)
		assert_gt(mark.size.x, 70.0, "a mark is big enough to see")
	# No dimmer, no pop-up window, nothing modal.
	for node: Node in main.find_children("*", "", true, false):
		assert_false(node is Popup or node is AcceptDialog, "%s is no pop-up" % node.name)
	assert_eq(main.desk_view.modulate, Color.WHITE, "nothing dims")
	assert_eq(main.desk_view.end_day.modulate, Color.WHITE)
	assert_false(main.desk_view.end_day.disabled, "and nothing is locked")


func test_the_table_finds_every_key_a_lesson_may_use() -> void:
	var listed: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/onboarding/targets.json"))["targets"]
	var known := GuideTargets.keys()
	listed.sort()
	known.sort()
	assert_eq(known, Array(listed, TYPE_STRING, "", null), "the table and targets.json list the same keys")
	for key: String in known:
		var row := GuideTargets.row_of(key.replace("*", "someone"))
		assert_eq(row.size(), 2, key)
		assert_has(["tick", "tag"], row[1])
		# Asking for it never fails, whatever view is up.
		for view: String in ["desk", "desk_top", "shelf", "hallway", "talk", "board"]:
			GuideTargets.find(main, key.replace("*", "nobody"), view)
	assert_eq(GuideTargets.find(main, "no_such_thing", "desk"), {})


func test_her_lines_wait_while_the_clerk_talks_to_someone_else() -> void:
	assert_true(await _play_to("question_sheet"))
	var veteran := (main.sim.onboarding as Onboarding).role("veteran_at_home")
	main._on_talk(veteran.id)
	await wait_process_frames(2)
	var before := main.talk_view.bubbles.texts().size()
	var line := {"who": _guide_id(), "name": "Wenna Coll", "short_name": "Wenna", "room": "hall", "is_guide": true,
		"text": "Later.", "lesson": "x", "kind": "line", "in_talk": false}
	main.guide.waiting().append(line)
	main.guide.moved()
	assert_eq(main.guide.waiting().size(), 1, "a line of hers waits for the talk to end")
	assert_eq(main.talk_view.bubbles.texts().size(), before)
	var prompt := line.duplicate()
	prompt["text"] = "Ask again."
	prompt["in_talk"] = true
	main.guide.waiting().append(prompt)
	main.guide.moved()
	assert_eq(main.guide.waiting().size(), 1, "a prompt is said at once")
	assert_eq(main.talk_view.bubbles.texts()[-1], "Wenna: %s" % main.UiKit.speech("Ask again."), "as narration")
	main._put_aside()
	await main._leave_talk("desk")
	await wait_process_frames(2)
	assert_eq(main.guide.waiting().size(), 0, "back in the hall the waiting line is said")
	assert_has(main.guide.says.texts(), main.UiKit.speech("Later."))


func test_the_crib_book_opens_from_the_drawer_and_turns_its_pages() -> void:
	assert_not_null(main.shelf_view.crib_book, "in the drawer from day 1")
	assert_true(await _play_to("drawer", 4))
	await main._leave_talk("desk")
	var pages: Array = main.sim.onboarding_view()["crib"]
	assert_gt(pages.size(), 4, "pages are written as lessons finish")
	await main.go_to_shelf()
	main.shelf_view.crib_book.pressed.emit()
	await wait_process_frames(4)
	var book := main.guide.crib_book
	assert_true(book.visible, "open on the desk")
	assert_eq(main.view_manager.current(), "desk_top")
	assert_eq(book.kind, "ledger")
	book.lay_out()
	assert_eq(book.page_count(), ceili(pages.size() / 2.0), "one page for each, two to an opening")
	assert_eq(book.overflowed(), [] as Array[String])
	var title := book.find_child("CribTitle_0", true, false) as Label
	assert_eq(title.text, str(pages[0]["title"]))
	assert_eq(title.get_theme_font("font"), main.UiKit.italic_font(), "in her hand, not the clerk's")
	book.turn_to(1)
	assert_eq(book.page, 1, "and it turns")
	book.put_away()


func test_talking_to_her_offers_the_job() -> void:
	assert_true(await _play_to("drawer", 4))
	await main._leave_talk("desk")
	main.talk_to_guide(_guide_id())
	await wait_process_frames(2)
	assert_eq(main.view_manager.current(), "talk")
	var texts: Array[String] = []
	for choice: Dictionary in main.sim.conversation_view(Simulation.staff_key(_guide_id()))["choices"]:
		texts.append(str(choice["text"]))
	assert_true(texts.any(func(text: String) -> bool: return text.begins_with("The job")), "The job is among %s" % [texts])
	var printed: Array[String] = []
	for node: Node in main.question_sheet.find_children("*", "", true, false):
		if node is Label or node is Button:
			printed.append(str(node.get("text")))
	assert_true(printed.any(func(text: String) -> bool: return text.contains("The job")), "and on the sheet")


func test_on_day_8_she_has_gone_and_the_book_stays() -> void:
	var clerk := Clerk.new("full")
	clerk.play_week(main.sim)
	main.refresh()
	await wait_process_frames(2)
	assert_eq(int(main.sim.view()["day"]), 8)
	assert_null(main.hall.guide_figure(), "she is not in the hall")
	assert_null(main.desk_top_view.guide_at_edge)
	assert_eq(main.guide.marks.shown().size(), 0, "nothing is pointed at")
	assert_not_null(main.shelf_view.crib_book, "her book is still in the drawer")
	assert_gt((main.sim.onboarding_view()["crib"] as Array).size(), 10)
	var gone := main.sim.take_notices().filter(func(notice: Dictionary) -> bool: return str(notice["type"]) == "guide_left")
	assert_eq(gone.size(), 1, "a notice says she has gone")
	main.notice_dialog.show_notice(gone[0])
	assert_string_contains((main.notice_dialog.find_child("HeadingText", true, false) as Label).text, "has gone")


func test_a_campaign_without_her_shows_none_of_it() -> void:
	main.queue_free()
	await _start(false)
	assert_eq(main.sim.onboarding_view(), {})
	assert_false(main.guide.is_on())
	assert_null(main.hall.guide_figure())
	assert_null(main.shelf_view.crib_book)
	assert_eq(main.guide.says.texts().size(), 0)
	assert_eq(main.guide.marks.shown().size(), 0)
	# Three ledgers and no crib book: 30 pixels of wood each side of them.
	assert_eq((main.shelf_view.get_node("BookDrawer") as Control).size.x,
		2 * main.shelf_view.BOOK_STEP + main.shelf_view.BOOK.x * 3 + 60.0, "the drawer is as it was")
	await main.go_to_desk_top()
	assert_null(main.desk_top_view.guide_at_edge)


func test_the_setting_starts_new_campaigns_with_her_unless_turned_off() -> void:
	var fresh := Main.new()
	fresh.settings = Settings.new("")
	fresh.use_settings = true
	assert_true(fresh._wants_tutorial(), "on by default")
	fresh.settings.set_value("game/tutorial", false)
	assert_false(fresh._wants_tutorial(), "off when the player says so")
	fresh.start_tutorial = true
	assert_true(fresh._wants_tutorial(), "a test or a tool says for itself")
	fresh.use_settings = false
	fresh.start_tutorial = null
	assert_false(fresh._wants_tutorial(), "tests and tools play without her unless they ask")
	fresh.free()


# --- The week teaches (README decisions O34 to O40) -------------------------------------


func test_a_new_campaign_opens_on_the_letter_and_then_on_her() -> void:
	main.queue_free()
	await _start(true, true)
	await wait_seconds(0.3)
	assert_true(main.notice_dialog.visible, "the letter of appointment lies open")
	var printed: Array = main.notice_dialog.find_children("*", "Label", true, false).map(func(node: Node) -> String: return str((node as Label).text))
	assert_true(printed.any(func(text: String) -> bool: return text.contains("appointed")), "it says who the clerk is")
	assert_eq(main.guide.slip.words()[0], "Read the letter")
	main.notice_dialog.put_away()
	await wait_seconds(0.3)
	assert_eq(main.view_manager.current(), "talk", "put down, the talk with her opens by itself")
	assert_eq(main.talk_view.people_ids(), [_guide_id()] as Array[String])
	assert_eq(main.guide.slip.words()[0], "Answer Wenna")
	var mark := _mark("question_sheet") as GuideMarks.Mark
	assert_not_null(mark, "her answers are marked")


func test_her_note_is_on_screen_in_every_view_with_the_task_and_the_how() -> void:
	Clerk.new("full").follow(main.sim, {"kind": "mode_chosen"})
	main.refresh()
	var slip: TaskSlip = main.guide.slip
	assert_true(slip.visible)
	var task: Dictionary = main.sim.onboarding_view()["task"]
	assert_eq(slip.words(), [str(task["text"]), str(task["how"])] as Array[String])
	assert_string_contains(slip.words()[1], "Down arrow", "the how names the key")
	for view: String in ["desk_top", "shelf", "desk", "hallway", "board"]:
		if view == "desk":
			await main.view_manager.go("desk")
		elif view == "desk_top":
			await main.go_to_desk_top()
		elif view == "shelf":
			await main.go_to_shelf()
		elif view == "hallway":
			await main.go_to_hallway()
		else:
			await main.view_manager.go("desk")
			await main.go_to_board()
		await wait_process_frames(2)
		assert_true(slip.is_visible_in_tree(), "the note is there in %s" % view)
		assert_false(slip.words()[0].is_empty(), "and says what to do in %s" % view)


# --- The note's buttons, and the note with no lesson on (README O45 to O50) --------------


func _slip_button(node_name: String) -> Button:
	return main.guide.slip.find_child(node_name, true, false) as Button


func _lesson_states() -> Dictionary:
	return ((main.sim.onboarding as Onboarding).lesson_state as Dictionary).duplicate(true)


func test_show_me_says_it_again_and_changes_nothing() -> void:
	Clerk.new("full").follow(main.sim, {"kind": "mode_chosen"})
	main.refresh()
	var show := _slip_button("SlipShow")
	assert_true(show != null and show.is_visible_in_tree(), "the note offers Show me")
	var before := _lesson_states()
	var task: Dictionary = main.sim.onboarding_view()["task"]
	show.pressed.emit()
	await wait_process_frames(2)
	assert_eq(_lesson_states(), before, "no lesson is done, skipped or offered by it")
	assert_eq(main.sim.onboarding_view()["task"], task, "and the step is the same step")
	assert_gt(main.guide.marks.shown().size(), 0, "the mark is still up")


func test_skipping_a_lesson_takes_two_clicks() -> void:
	Clerk.new("full").follow(main.sim, {"kind": "mode_chosen"})
	main.refresh()
	var lesson := str(main.sim.onboarding_view()["task"]["lesson"])
	var skip := _slip_button("SlipSkip")
	assert_true(skip.is_visible_in_tree(), "the skip is there, small")
	assert_false(_slip_button("SlipSkipYes").is_visible_in_tree(), "and nothing is asked yet")
	skip.pressed.emit()
	await wait_process_frames(2)
	assert_eq(str(main.sim.onboarding_view()["task"]["lesson"]), lesson, "one click skips nothing")
	assert_true(_slip_button("SlipSkipYes").is_visible_in_tree(), "it asks first")
	assert_false(_slip_button("SlipShow").is_visible_in_tree(), "with nothing else to press by mistake")
	_slip_button("SlipSkipNo").pressed.emit()
	await wait_process_frames(2)
	assert_eq(str(main.sim.onboarding_view()["task"]["lesson"]), lesson, "No keeps the lesson")
	assert_true(skip.is_visible_in_tree(), "and the note is as it was")
	skip.pressed.emit()
	_slip_button("SlipSkipYes").pressed.emit()
	await wait_process_frames(2)
	assert_eq(Lessons.state_of(main.sim.onboarding as Onboarding, lesson), Lessons.SKIPPED, "Yes skips it")


func test_no_button_on_the_note_is_called_let_it_go() -> void:
	Clerk.new("full").follow(main.sim, {"kind": "mode_chosen"})
	main.refresh()
	for node: Node in main.guide.slip.find_children("*", "Button", true, false):
		assert_false((node as Button).text.to_lower().contains("go"), "%s could be read as going on" % (node as Button).text)


func test_with_no_lesson_on_the_note_still_says_what_to_do() -> void:
	var ob := main.sim.onboarding as Onboarding
	Clerk.new("full").follow(main.sim, {"kind": "mode_chosen"})
	# Every lesson of the week put by: nothing is on offer.
	for record: Dictionary in Lessons.records(main.sim.data):
		if not Lessons.is_settled(ob, str(record["id"])):
			Lessons._finish(ob, record, Lessons.SKIPPED)
	Lessons.update(ob)
	main.refresh()
	await wait_process_frames(2)
	var view: Dictionary = main.sim.onboarding_view()
	assert_true((view["task"] as Dictionary).is_empty(), "no lesson is on offer")
	assert_false((view["standing"] as Dictionary).is_empty(), "the note has standing guidance")
	var words: Array = main.guide.slip.words()
	assert_eq(words[0], str(view["standing"]["text"]))
	assert_false(words[0].contains("No lesson right now"), "it is never left empty-handed")
	main.guide.place_marks()
	assert_gt(main.guide.marks.shown().size(), 0, "and something is marked")
	# From a room the way back is shown, with its key.
	main._doors_opened["training_yard"] = true
	await main.go_to_room("training_yard")
	await wait_process_frames(2)
	main.guide.place_marks()
	var marks: Dictionary = main.guide.marks.shown()
	assert_eq(marks.size(), 1, "one mark in the yard")
	var way := marks.values()[0] as GuideMarks.Mark
	assert_true(way.way and way.key == "Esc", "an arrow that says Esc")
	main.guide.refresh()
	var now_line := main.guide.slip.find_child("SlipNow", true, false) as Label
	assert_string_contains(now_line.text, "Esc", "and the note says the same")


func test_the_note_steps_aside_from_what_is_marked() -> void:
	Clerk.new("full").follow(main.sim, {"kind": "mode_chosen"})
	main.refresh()
	var slip: TaskSlip = main.guide.slip
	await wait_process_frames(2)
	var home := slip.position
	var over: Array[Rect2] = [Rect2(slip.global_position + Vector2(40, 40), Vector2(80, 80))]
	slip.avoid(over)
	assert_ne(slip.position, home, "it moves off a mark it would cover")
	assert_false(slip.get_global_rect().intersects(over[0]), "and no longer covers it")
	var none: Array[Rect2] = []
	slip.avoid(none)
	assert_eq(slip.position, home, "and goes home when the mark has gone")


## Plays on with the clerk until the open lesson is this one, and shows it.
func _play_to_lesson(lesson_id: String) -> bool:
	var clerk := Clerk.new("full")
	clerk.stop_when = func(sim: Simulation) -> bool:
		return str((sim.onboarding_view()["task"] as Dictionary).get("lesson", "")) == lesson_id
	clerk.play_week(main.sim)
	main.refresh()
	await wait_process_frames(2)
	return clerk.stopped


func test_her_notes_lesson_leads_under_the_desk_to_the_file() -> void:
	assert_true(await _play_to_lesson("d1_file"), "the notes lesson comes")
	var keys: Array = main.sim.onboarding_view()["points_at"]
	assert_true(str(keys[0]).begins_with("file:"), "it points at a file on the shelf, not at the person: %s" % [keys])
	var arrow := main.guide.marks.shown().values()[0] as GuideMarks.Mark
	main.guide.place_marks()
	arrow = main.guide.marks.shown().values()[0] as GuideMarks.Mark
	assert_true(arrow.way and arrow.key == "Down", "from the hall the way is Down")
	await main.go_to_desk_top()
	await main.go_to_shelf()
	await wait_process_frames(2)
	main.guide.place_marks()
	var ring := main.guide.marks.shown().get(str(keys[0])) as GuideMarks.Mark
	assert_true(ring != null and not ring.way, "under the desk their folder is ringed")


func test_she_marks_the_no_when_the_lesson_is_to_say_no() -> void:
	assert_true(await _play_to_lesson("d3_refuse"), "the asking lesson comes")
	var asker := (main.sim.onboarding as Onboarding).role("eager_asker")
	main._on_answer_request(asker.id)
	await wait_process_frames(3)
	main.guide.place_marks()
	var marked := main.guide.marks.shown()
	assert_eq(marked.size(), 1)
	var ring := marked.values()[0] as GuideMarks.Mark
	var line := main.question_sheet.find_child("Choice_grant", true, false) as Control
	assert_false(line != null and ring.get_meta("rect") == line.get_global_rect(), "never the yes, which sends them out")
	var no := main.question_sheet.find_child("Choice_refuse_not_ready", true, false) as Control
	assert_not_null(no, "the no is on the sheet")
	assert_eq(ring.get_meta("rect"), no.get_global_rect(), "the no is ringed")


func test_a_view_elsewhere_is_shown_by_an_arrow_with_its_key() -> void:
	Clerk.new("full").follow(main.sim, {"kind": "mode_chosen"})
	main.refresh()
	var arrow := _mark("desk_lip") as GuideMarks.Mark
	assert_not_null(arrow, "the first lesson is to look down")
	assert_true(arrow.way)
	assert_eq(arrow.key, "Down", "and the arrow says which key")


func test_her_line_stays_up_and_comes_back() -> void:
	Clerk.new("full").follow(main.sim, {"kind": "mode_chosen"})
	main.refresh()
	await wait_process_frames(2)
	main.skip_moves = false
	var said := main.guide.says.get_children().size()
	assert_gt(said, 0, "she has said the lesson's line")
	main.guide._held_left = 0.01
	await wait_seconds(0.3)
	assert_eq(main.guide.says.get_children().size(), said, "it does not fade while the lesson is open")
	main.skip_moves = true
	await main.go_to_hallway()
	await main.view_manager.go("desk")
	await wait_process_frames(3)
	assert_gt(main.guide.says.get_children().size(), 0, "and it is said again when the clerk is back")


func test_a_clerk_who_sits_still_is_told_how() -> void:
	Clerk.new("full").follow(main.sim, {"kind": "mode_chosen"})
	main.refresh()
	main.sim.take_guide_lines()
	main.guide._waiting.clear()
	var how := str(main.sim.onboarding_view()["task"]["how"])
	main.guide._idle = Guide.STUCK_FIRST - 0.01
	await wait_seconds(0.3)
	var told: Array = []
	for bubble: Node in main.guide.says.find_children("*", "Label", true, false):
		told.append(str((bubble as Label).text))
	assert_true(told.any(func(text: String) -> bool: return text.contains(how.left(20))), "her line is the how: %s" % [told])


func test_each_morning_opens_with_her() -> void:
	main.queue_free()
	await _start(true, true)
	var clerk := Clerk.new("full")
	clerk.follow(main.sim, {"kind": "mode_chosen"})
	main._letter_read = true
	main._guide_heard = main.guide.word_waiting()
	clerk.stop_when = func(sim: Simulation) -> bool: return int(sim.view()["day"]) >= 2
	# The scripted clerk hears her itself, so stop it at the bell and ring it by hand.
	clerk.play_until_bell(main.sim)
	main.sim.end_day()
	main.refresh()
	assert_eq(str(main.sim.onboarding_view()["guide"]["word"]), "second_morning", "a scene of hers is laid for the day")
	await wait_seconds(0.4)
	if main.notice_dialog.visible:
		main.notice_dialog.put_away()
		await wait_seconds(0.4)
	assert_eq(main.view_manager.current(), "talk", "and it opens by itself")
	assert_eq(main.talk_view.people_ids(), [_guide_id()] as Array[String])


func test_the_bell_waits_once_over_what_is_undone() -> void:
	main.queue_free()
	await _start(true, true)
	Clerk.new("full").follow(main.sim, {"kind": "mode_chosen"})
	main._letter_read = true
	main._guide_heard = "first_morning"
	main.refresh()
	assert_gt(int(main.sim.onboarding_view()["undone_today"]), 0)
	main._on_end_day()
	assert_eq(int(main.sim.view()["day"]), 1, "she asks first")
	main._on_end_day()
	assert_eq(int(main.sim.view()["day"]), 2, "and then lets it happen")


func test_the_crib_book_says_how() -> void:
	assert_true(await _play_to("drawer", 4))
	await main._leave_talk("desk")
	await main._open_book("crib")
	await wait_process_frames(3)
	var steps := main.guide.crib_book.find_children("CribStep_*", "Label", true, false)
	assert_gt(steps.size(), 0, "pages carry their steps")
	assert_true(str((steps[0] as Label).text).begins_with("1. "))
	main.guide.crib_book.put_away()


## Plays on with the clerk to the morning of a day.
func _play_to_day(day: int) -> void:
	var clerk := Clerk.new("full")
	clerk.stop_when = func(sim: Simulation) -> bool: return int(sim.view()["day"]) >= day
	clerk.play_week(main.sim)
	main.refresh()
	await wait_process_frames(2)


func test_a_seal_box_on_a_page_not_shown_is_reached_by_the_page_corner() -> void:
	await _play_to_day(4)
	var who := (main.sim.onboarding as Onboarding).role("day1_applicant")
	main._on_open_file(who.id)
	await wait_process_frames(3)
	var found := GuideTargets.find(main, "press:seal:OrderExam", "desk")
	var corner := main.file_dialog.find_child("TurnOn", true, false) as Control
	assert_not_null(corner, "the file has pages to turn")
	assert_eq(found.get("rect"), corner.get_global_rect(), "the exam order is pages on: its corner is ringed")


func test_a_thing_lying_loose_is_marked_then_led_to_where_it_goes() -> void:
	await _play_to_day(4)
	var loose: Array = (main.sim.view()["armoury"] as Array).filter(func(row: Dictionary) -> bool:
		return bool(row["in_store"]) and str(row["room"]) == "desk")
	assert_false(loose.is_empty(), "something lies on the desk top on day 4")
	assert_eq(str(GuideTargets.find(main, "loose_thing", "desk").get("press", "")), "Down", "from the hall the way is Down")
	assert_true(GuideTargets.find(main, "store_place", "desk").is_empty(), "with nothing in hand there is nowhere to put it")
	await main.go_to_desk_top()
	await wait_process_frames(2)
	var uid := int(loose[0]["uid"])
	var thing := main.desk_top_view.find_child("DeskThing_%d" % uid, true, false) as Control
	assert_eq(GuideTargets.find(main, "loose_thing", "desk_top").get("rect"), thing.get_global_rect(), "the thing itself is ringed")
	main.pick_up_thing(uid)
	await wait_process_frames(2)
	assert_false(GuideTargets.find(main, "appraise_circle", "desk_top").is_empty(), "in hand, a way leads to the circle")
	await main.view_manager.go("desk", "tilt_up")
	await wait_process_frames(2)
	await main.go_to_hallway()
	await wait_process_frames(2)
	var store := "cellar" if str(loose[0]["kind"]) == "loot" else "armoury"
	var door: Control = main.hallway_view.door_for(store)
	assert_eq(GuideTargets.find(main, "store_place", "hallway").get("rect"), door.get_global_rect(),
		"in the hallway the door it goes through is ringed: loot to the Cellar, the rest to the Armoury")
	await main.enter_room(store)
	await wait_process_frames(2)
	var place := GuideTargets.find(main, "store_place", store)
	assert_true((place.get("rect", Rect2()) as Rect2).has_area() and not bool(place.get("way", true)), "in the store an empty place is ringed")
