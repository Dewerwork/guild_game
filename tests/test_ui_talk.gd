extends GutTest
## Talking on screen: topics under their headings, the approach tabs, asides,
## recall, the mark in the hall, and the F3 inspector. Like test_ui.gd, these
## press the real buttons.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const UiKit := preload("res://ui/ui_kit.gd")
const H := preload("res://tests/helpers.gd")
const Person := preload("res://ui/hall_person.gd")

var main: Main


func before_each() -> void:
	main = MainScene.instantiate() as Main
	main.start_seed = 11
	main.stamp_seconds = 0.0
	main.use_settings = false
	add_child_autofree(main)


func after_each() -> void:
	await wait_process_frames(2)


func _find(node_name: String, root: Node = null) -> Node:
	var search_root: Node = main if root == null else root
	return search_root.find_child(node_name, true, false)


func _enabled(button: Node) -> bool:
	return button is BaseButton and (button as BaseButton).is_visible_in_tree() and not (button as BaseButton).disabled


func _press(node_name: String, root: Node = null) -> void:
	var button := _find(node_name, root)
	assert_true(_enabled(button), "%s can be pressed" % node_name)
	if _enabled(button):
		(button as BaseButton).pressed.emit()


## Clicks someone in the hall or at the counter, then presses one of their tags.
func _tag(person: String, tag: String) -> void:
	_press(person)
	_press(tag, main.option_tags)


## Three back from a heavy-combat job that a1 dreads, debriefed, with one
## quest and one person shown before "Others...".
func _back_from_a_job() -> void:
	var sim := H.quiet_sim({"visible_tags": ["heavy_combat"], "party_size": 3}, [
		H.adventurer("a1", "Fighter", "D", {"dreads": ["heavy_combat"]}),
		H.adventurer("a2", "Cleric", "D"),
		H.adventurer("a3", "Rogue", "D"),
	], {"talk.recent_topics_shown": 1})
	H.post(sim, "q1", "D", 3)
	H.force_margin(sim, "q1", ["a1", "a2", "a3"], 20)
	var party_id := int(sim.dispatch("q1", ["a1", "a2", "a3"])["party_id"])
	H.end_days_until(sim, sim.find_party(party_id).return_day)
	sim.debrief(party_id)
	main.use_simulation(sim)
	main.refresh()


## Talk from their tags opens the file with the chat started (D2).
func _open_chat(adventurer_id: String) -> void:
	_tag("File_%s" % adventurer_id, "Talk_%s" % adventurer_id)


func test_topics_sit_under_their_headings_and_older_ones_wait_behind_others() -> void:
	_back_from_a_job()
	_open_chat("a1")
	var chat := main.file_dialog.chat
	for heading: String in ["Them", "Work", "Quests", "People"]:
		assert_not_null(_find("Heading_%s" % heading, chat), "a %s heading" % heading)
	var people := ["Choice_person_a2", "Choice_person_a3"].filter(func(name: String) -> bool: return _enabled(_find(name, chat)))
	assert_eq(people.size(), 1, "one person shown")
	_press("Others_People", chat)
	people = ["Choice_person_a2", "Choice_person_a3"].filter(func(name: String) -> bool: return _enabled(_find(name, chat)))
	assert_eq(people.size(), 2, "Others... shows the rest")


func test_the_approach_tabs_choose_how_to_ask_and_stay_chosen() -> void:
	_back_from_a_job()
	_open_chat("a2")
	_press("Approach_pressing", main.file_dialog.chat)
	assert_eq(main.file_dialog.approach, "pressing")
	_press("Choice_keeping", main.file_dialog.chat)
	var transcript: Array = main.sim.conversation_view("adventurer:a2")["transcript"]
	var asked := (transcript.filter(func(l: Dictionary) -> bool: return l["speaker"] == "clerk") as Array).back() as Dictionary
	assert_has(main.sim.data.talk_topics["topics"]["keeping"]["ask"]["pressing"], asked["text"], "asked pressingly")
	_press("CloseFile", main.file_dialog)
	_open_chat("a3")
	assert_eq(main.file_dialog.chat.approach, "pressing", "still chosen in the next chat")


func test_clicking_their_line_recalls_what_you_know() -> void:
	_back_from_a_job()
	_open_chat("a1")
	var chat := main.file_dialog.chat
	assert_not_null(_find("Line_0", chat), "their opening can be recalled")
	chat.request_recall(0)
	assert_true(chat.is_recall_open(), "a note opens")
	var words: Array = chat.find_children("RecallEntry", "Label", true, false).map(func(l: Node) -> String: return (l as Label).text)
	assert_true(words.any(func(w: String) -> bool: return w.contains("from the debrief")), str(words))
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.global_position = Vector2(5000, 5000)
	chat._input(click)
	assert_false(chat.is_recall_open(), "a click elsewhere closes it")


func test_the_hall_marks_someone_with_something_to_tell_until_they_tell_it() -> void:
	_back_from_a_job()
	assert_true(main.hall.person_for("a1").has_word, "back from a job they dread")
	assert_not_null(main.hall.person_for("a1").find_child("WordMark", true, false))
	_open_chat("a1")
	assert_false(main.hall.person_for("a1").has_word, "told, so the mark goes")


func test_asides_show_under_the_line() -> void:
	_back_from_a_job()
	main.sim.find_adventurer("a2").injure(Adventurer.Condition.BADLY_HURT, main.sim.tuning)
	main.refresh()
	_open_chat("a2")
	_press("Choice_keeping", main.file_dialog.chat)
	var asides := main.file_dialog.chat.find_children("LineAside", "Label", true, false)
	assert_false(asides.is_empty(), "a mood aside for someone badly hurt")


func test_f3_shows_the_open_files_memories_and_why_each_line_was_chosen() -> void:
	_back_from_a_job()
	_open_chat("a1")
	_press("Choice_keeping", main.file_dialog.chat)
	main.toggle_debug()
	var text := (main.debug_overlay.find_child("DebugText", true, false) as Label).text
	for words: String in ["OPEN FILE: Adventurer a1", "MEMORIES", "quest_returned as member", "LINES CHOSEN", "answer/keeping"]:
		assert_string_contains(text, words)


func test_a_bubble_over_a_table_opens_what_was_overheard() -> void:
	var sim := H.quiet_sim({}, [
		H.adventurer("a", "Fighter", "D", {"temperament": {"sociability": 60}, "chemistry": {"b": -0.5, "c": 2}}),
		H.adventurer("b", "Cleric", "D", {"temperament": {"sociability": 60}, "chemistry": {"a": -0.5, "c": 2}}),
		H.adventurer("c", "Rogue", "D", {"temperament": {"sociability": 55}, "chemistry": {"a": 2, "b": 2}}),
	])
	sim.end_day()
	main.use_simulation(sim)
	main.refresh()
	var audible: Array = sim.view()["overheard"]
	assert_false(audible.is_empty())
	var index := int(audible[0]["index"])
	_press("Overheard_%d" % index, main.hall)
	assert_true(main.overheard_dialog.visible, "the note opens")
	assert_true(main.overheard_dialog.chat.line_texts().size() >= 1)
	assert_not_null(_find("Line_0", main.overheard_dialog.chat), "each line can be recalled")
	main.overheard_dialog.chat.request_recall(0)
	assert_true(main.overheard_dialog.chat.is_recall_open())
	_press("CloseOverheard", main.overheard_dialog)
	assert_false(main.overheard_dialog.visible)
	assert_true(sim.view()["overheard"][0]["read"])


func test_a_wedding_and_a_retirement_are_told_at_the_desk() -> void:
	var sim := H.quiet_sim({}, [
		H.adventurer("a", "Fighter", "C", {"people": "Human", "age": 30, "gender": "man", "drawn_to": ["women"], "chemistry": {"b": 6}}),
		H.adventurer("b", "Cleric", "D", {"people": "Human", "age": 28, "gender": "woman", "drawn_to": ["men"], "chemistry": {"a": 6},
			"temperament": {"ambition": 20}}),
	])
	sim.relations.pair_of("a", "b")["romance"] = "couple"
	Romance.marry(sim, sim.find_adventurer("a"), sim.find_adventurer("b"))
	main.use_simulation(sim)
	main._report({"ok": true})
	assert_true(main.notice_dialog.visible, "the wedding notice opens")
	var words: Array = main.notice_dialog.find_children("*", "Label", true, false).map(func(l: Node) -> String: return (l as Label).text)
	assert_true(words.any(func(w: String) -> bool: return w.contains("were married today")), str(words))
	assert_true(words.any(func(w: String) -> bool: return w.contains("hanging up their kit")), "one retires: %s" % str(words))
	_press("NoticeNext", main.notice_dialog)
	assert_true(sim.find_adventurer("b").retired)
	assert_string_contains(main.hall._tooltip(sim.view()["hall"].filter(func(r: Dictionary) -> bool: return r["id"] == "b")[0]), "Retired")


func test_the_dispatch_form_warns_in_red_when_a_party_would_break_a_promise() -> void:
	var sim := H.quiet_sim({}, [
		H.adventurer("a", "Fighter", "D", {"name": "Linna Kesh", "temperament": {"sociability": 20}}),
		H.adventurer("b", "Cleric", "D", {"name": "Corvin Ashby", "temperament": {"sociability": 20}}),
	])
	H.post(sim, "q1", "D", 2)
	sim.make_promise(sim.find_adventurer("a"), "keep_apart", "b")
	main.use_simulation(sim)
	main.refresh()
	_tag("File_a", "OpenFile_a")
	assert_not_null(_find("Promises", main.file_dialog), "the file lists the promise")
	var listed: Array = _find("Promises", main.file_dialog).find_children("*", "Label", true, false).map(func(l: Node) -> String: return (l as Label).text)
	assert_has(listed, "Promised to keep them from Corvin until day 29.")
	_press("CloseFile", main.file_dialog)
	main._on_dispatch_requested("q1")
	var warning := _find("PromiseWarning", main.dispatch_dialog) as Label
	assert_false(warning.visible, "nothing ticked yet")
	(_find("Tick_a", main.dispatch_dialog) as CheckBox).button_pressed = true
	(_find("Tick_b", main.dispatch_dialog) as CheckBox).button_pressed = true
	assert_true(warning.visible)
	assert_eq(warning.text, "You promised Linna you would keep them from Corvin until day 29.")
	assert_eq(warning.get_theme_color("font_color"), UiKit.INK_DANGER, "in red ink")
	assert_true(_enabled(_find("Stamp", main.dispatch_dialog)), "the clerk can still stamp it")
	(_find("Tick_b", main.dispatch_dialog) as CheckBox).button_pressed = false
	assert_false(warning.visible)


func test_the_desk_says_what_each_request_is_for() -> void:
	var sim := H.quiet_sim({}, [
		H.adventurer("a", "Fighter", "D", {"name": "Linna Kesh", "loyalty": 10, "trust": 70, "temperament": {"sociability": 20}}),
		H.adventurer("b", "Cleric", "D", {"name": "Corvin Ashby", "temperament": {"sociability": 20}}),
	], {"loyalty.leave_at": 15})
	H.with_voice(sim)
	H.end_days(sim, 7)
	main.use_simulation(sim)
	main.refresh()
	var linna := main.hall.person_for("a")
	# Once she has walked up to the counter, the word shows under her name.
	(linna as Person).place_at((linna as Person).goal, (linna as Person).goal_scale)
	main.hall.show_words()
	var slip := main.hall.word_for("a")
	assert_not_null(slip, "a word over her at the counter")
	var word := slip.find_child("CounterWord", true, false) as Label
	assert_eq(word.text, "Has come to say goodbye", "the word under her name at the counter")
	assert_true(slip.find_children("*", "Label", true, false).any(func(l: Node) -> bool: return (l as Label).text == "Linna"),
		"under her name")
	assert_string_contains(linna.tooltip_text, "Has come to say goodbye", "and in her hover text")
	_press("File_a")
	assert_eq((_find("AnswerRequest_a", main.option_tags) as Button).text, "1. Hear them out")
	_press("AnswerRequest_a", main.option_tags)
	assert_true(main.file_dialog.visible)
	assert_eq(main.file_dialog.chat_key, Simulation.request_key("a"))
	_press("Choice_let_go", main.file_dialog)
	assert_false(sim.find_adventurer("a").on_roster)
