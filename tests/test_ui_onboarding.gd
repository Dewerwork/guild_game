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

var main: Main


func _start(tutorial: bool) -> void:
	main = MainScene.instantiate() as Main
	main.start_seed = 1234
	main.stamp_seconds = 0.0
	main.use_settings = false
	main.skip_moves = true
	main.start_tutorial = tutorial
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
	var tag := _mark("question_sheet") as GuideMarks.Mark
	assert_not_null(tag, "a tag on the sheet")
	assert_eq(tag.mark, "tag")
	assert_true(main.question_sheet.get_global_rect().grow(48).has_point(tag.get_global_rect().get_center()), "beside the sheet")
	var clerk := Clerk.new("full")
	clerk.follow(main.sim, {"kind": "asked_twice", "arg": "veteran_at_home"})
	main.refresh()
	assert_null(_mark("question_sheet"), "gone when the lesson is done")


func test_a_thing_in_another_view_is_marked_on_the_way_to_it() -> void:
	assert_true(await _play_to("drawer", 4), "the week reaches the overdue party")
	await main._leave_talk("desk")
	var way := _mark("drawer") as GuideMarks.Mark
	assert_not_null(way, "on the desk lip, in the hall")
	assert_true(way.way)
	assert_gt(way.global_position.y, main.desk_view.lip.global_position.y - 30.0)
	await main.go_to_shelf()
	await wait_process_frames(2)
	var at_drawer := _mark("drawer") as GuideMarks.Mark
	assert_not_null(at_drawer)
	assert_false(at_drawer.way, "at the drawer itself, under the desk")
	var drawer: Control = main.shelf_view.get_node("BookDrawer")
	assert_true(drawer.get_global_rect().grow(60).has_point(at_drawer.get_global_rect().get_center()))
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
	# Her layer holds her bubbles and her marks, and takes no click.
	assert_eq(main.guide.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	for child: Node in main.guide.get_children():
		assert_true(child is Bubbles or child is GuideMarks, "%s is bubbles or marks" % child.name)
		assert_eq((child as Control).mouse_filter, Control.MOUSE_FILTER_IGNORE)
	for mark: Control in main.guide.marks.get_children():
		assert_true(mark is GuideMarks.Mark)
		assert_eq(mark.mouse_filter, Control.MOUSE_FILTER_IGNORE)
		assert_lt(mark.size.x, 60.0, "a mark is small")
	# No arrow, outline, dimmer or pop-up anywhere.
	for node: Node in main.find_children("*", "", true, false):
		var lowered := str(node.name).to_lower()
		for word: String in ["arrow", "outline", "dim", "popup", "tutorial", "highlight"]:
			assert_false(lowered.contains(word), "%s is no %s" % [node.name, word])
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
	assert_eq((main.shelf_view.get_node("BookDrawer") as Control).size.x, 3 * (main.shelf_view.BOOK.x * 3 + 30) + 30.0, "the drawer is as it was")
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
