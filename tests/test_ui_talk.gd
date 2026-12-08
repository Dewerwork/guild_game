extends GutTest
## Talking on screen: topics under their headings on the question sheet, the
## tone dial, asides, recall, someone with something to say coming to the
## counter, overheard talk, and the F3 inspector. Like test_ui.gd, these
## press the real buttons.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const UiKit := preload("res://ui/ui_kit.gd")
const H := preload("res://tests/helpers.gd")
const HallPerson := preload("res://ui/hall_person.gd")
const Paper := preload("res://ui/paper/paper.gd")
const TalkView := preload("res://ui/views/talk_view.gd")

var main: Main


func before_each() -> void:
	main = MainScene.instantiate() as Main
	main.start_seed = 11
	main.stamp_seconds = 0.0
	main.use_settings = false
	main.skip_moves = true
	add_child_autofree(main)


func after_each() -> void:
	await wait_process_frames(2)


func _find(node_name: String, root: Node = null) -> Variant:
	var search_root: Node = main if root == null else root
	return search_root.find_child(H.box_name(node_name), true, false)


## The words of every label under a node.
func _labels(root: Node) -> Array:
	return root.find_children("*", "Label", true, false).map(func(l: Node) -> String: return (l as Label).text)


func _enabled(button: Variant) -> bool:
	return button is Control and (button as Control).is_visible_in_tree() and not bool(button.get("disabled"))


## Presses a button, or a stamp box (L3) the way the clerk would: picks up
## the stamp it takes and presses it in.
func _press(node_name: String, root: Node = null) -> void:
	var button: Variant = _find(node_name, root)
	assert_true(_enabled(button), "%s can be pressed" % node_name)
	if not _enabled(button):
		return
	if H.is_box(button):
		main.press_stamp(H.stamp_for(button, node_name), button)
	else:
		(button as BaseButton).pressed.emit()


## Clicks someone in the hall or at the counter, then presses one of their tags.
func _tag(person: String, tag: String) -> void:
	_press(person)
	_press(tag, main.option_tags)


## Three back from a heavy-combat job that a1 dreads, debriefed, with one
## quest and one person shown before "Others...".
func _back_from_a_job(overrides: Dictionary = {}) -> void:
	var all := {"talk.recent_topics_shown": 1}
	all.merge(overrides, true)
	var sim := H.quiet_sim({"visible_tags": ["heavy_combat"], "party_size": 3}, [
		H.adventurer("a1", "Fighter", "D", {"dreads": ["heavy_combat"]}),
		H.adventurer("a2", "Cleric", "D"),
		H.adventurer("a3", "Rogue", "D"),
	], all)
	H.post(sim, "q1", "D", 3)
	H.force_margin(sim, "q1", ["a1", "a2", "a3"], 20)
	var party_id := int(H.send(sim, "q1", ["a1", "a2", "a3"])["party_id"])
	H.end_days_until(sim, sim.find_party(party_id).return_day)
	sim.debrief(party_id)
	main.use_simulation(sim)
	main.refresh()


## Talk from their tags calls them to the counter: the screen turns to face
## them, with the chat on the question sheet.
func _open_chat(adventurer_id: String) -> void:
	_tag("File_%s" % adventurer_id, "Talk_%s" % adventurer_id)
	await wait_process_frames(2)
	assert_eq(main.view_manager.current(), "talk", "face to face")


## A left click, as a control's gui_input takes it.
func _click() -> InputEventMouseButton:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	return click


## Whether a line to click is on the page of the sheet now showing.
func _on_page(node_name: String) -> bool:
	var line: Variant = _find(node_name, main.question_sheet)
	return line is Button and main.question_sheet.lines_on_page().has(line as Button) and _enabled(line)


func test_topics_sit_under_their_headings_and_older_ones_wait_behind_others() -> void:
	_back_from_a_job()
	await _open_chat("a1")
	var chat := main.question_sheet
	for heading: String in ["Them", "Work", "Quests", "People"]:
		assert_not_null(_find("Heading_%s" % heading, chat), "a %s heading" % heading)
	assert_eq(chat.page, 0, "the sheet opens at its first page")
	var people := ["Choice_person_a2", "Choice_person_a3"].filter(func(name: String) -> bool: return _on_page(name))
	assert_eq(people.size(), 1, "one person shown")
	# "Others..." is the sheet's next page now, not a button (7.4).
	assert_null(_find("Others_People", chat), "no Others button")
	var others := _find("Others", chat) as Control
	assert_not_null(others, "the older ones are printed under Others")
	assert_gt(chat.page_count(), 1, "on a page of their own")
	assert_eq(chat.body.page_of(others), 1, "the next page")
	chat.turn_to(1)
	await wait_process_frames(2)
	var older := ["Choice_person_a2", "Choice_person_a3"].filter(func(name: String) -> bool: return _on_page(name))
	assert_eq(older.size(), 1, "the other person is on the Others page")
	assert_ne(older[0], people[0], "not the one already shown")
	assert_not_null(_find("Heading_PeopleMore", chat), "under a People heading of its own")


## A rumour is started in three picks on the question sheet:
## about whom, saying what, and with whom. Back steps back.
func test_a_rumour_is_started_in_three_picks() -> void:
	_back_from_a_job({"gossip.enabled": true})
	await _open_chat("a1")
	var chat := main.question_sheet
	assert_not_null(_find("Heading_Gossip", chat), "a Gossip heading")
	_press("Choice_invent", chat)
	# The picks are printed lists on the sheet, one under another as each is
	# made, with "Say it" at the foot (7.4).
	assert_eq(str((_find("PickHeading", chat) as Label).text), "About whom?")
	assert_null(_find("Choice_pick_a1", chat), "not about whom they are telling")
	assert_null(_find("PickTemplate", chat), "what to say waits for whom it is about")
	assert_null(_find("Choice_keeping", chat), "the topics are off the page")
	assert_true((_find("SayIt", chat) as Button).disabled, "nothing to say yet")
	_press("Choice_pick_a2", _find("PickAbout", chat))
	assert_true(_labels(chat).has("Saying what?"), "the next pick is printed: %s" % str(_labels(chat)))
	assert_not_null(_find("PickTemplate", chat))
	_press("PickBack", chat)
	assert_null(_find("PickHeading", chat), "Back goes back to the topics")
	assert_not_null(_find("Choice_keeping", chat))
	_press("Choice_invent", chat)
	assert_eq(str((_find("PickHeading", chat) as Label).text), "About whom?", "and the picks start afresh")
	assert_null(_find("PickTemplate", chat))
	_press("Choice_pick_a2", _find("PickAbout", chat))
	_press("Choice_pick_carried_home", _find("PickTemplate", chat))
	assert_true(_labels(chat).has("With whom?"), "this one needs someone else: %s" % str(_labels(chat)))
	assert_null(_find("Choice_pick_a2", _find("PickWith", chat)), "with someone else")
	assert_true((_find("SayIt", chat) as Button).disabled, "not until all three are picked")
	_press("Choice_pick_a3", _find("PickWith", chat))
	_press("SayIt", chat)
	var made: Dictionary = main.sim.beliefs.unreal.back()
	assert_eq([made["invention"], made["about"], made["with"]], ["carried_home", "a2", "a3"])
	assert_null(_find("PickHeading", chat), "the choices are back")
	var transcript: Array = main.sim.conversation_view("adventurer:a1")["transcript"]
	var said := (transcript.filter(func(l: Dictionary) -> bool: return l["speaker"] == "clerk") as Array).back() as Dictionary
	assert_string_contains(str(said["text"]), "carried", "the clerk tells it")


func test_the_tone_dial_chooses_how_to_ask_and_stays_chosen() -> void:
	_back_from_a_job()
	await _open_chat("a2")
	assert_not_null(_find("Approaches", main.question_sheet), "the dial is on the sheet's head")
	_press("Approach_pressing", main.question_sheet)
	assert_eq(main.question_sheet.approach, "pressing")
	assert_eq(main.question_sheet.dial.approach, "pressing", "the pointer is on Pressing")
	_press("Choice_keeping", main.question_sheet)
	var transcript: Array = main.sim.conversation_view("adventurer:a2")["transcript"]
	var asked := (transcript.filter(func(l: Dictionary) -> bool: return l["speaker"] == "clerk") as Array).back() as Dictionary
	assert_has(main.sim.data.talk_topics["topics"]["keeping"]["ask"]["pressing"], asked["text"], "asked pressingly")
	main.leave_counter()
	await _open_chat("a3")
	assert_eq(main.question_sheet.approach, "pressing", "still chosen in the next chat")
	assert_eq(main.question_sheet.dial.approach, "pressing")


func test_clicking_their_line_recalls_what_you_know() -> void:
	_back_from_a_job()
	await _open_chat("a1")
	var chat := main.question_sheet
	chat.show_side(2)
	await wait_process_frames(2)
	var line := _find("Line_0", chat) as Control
	assert_not_null(line, "their opening can be recalled on the transcript side")
	assert_eq(line.mouse_filter, Control.MOUSE_FILTER_STOP, "it can be clicked")
	line.gui_input.emit(_click())
	var note := main.recall_note
	assert_true(note.is_visible_in_tree(), "a note is laid on the desk")
	assert_eq(note.get_parent(), main.talk_view.papers as Node, "in the talk view")
	assert_gte(note.position.x, TalkView.HALF, "on the right half")
	assert_lt(note.position.x + note.size.x, chat.position.x + chat.size.x, "over the paper's place, the sheet's edge still showing")
	assert_gt(note.get_index(), chat.get_index(), "on top")
	var words: Array = note.find_children("RecallEntry", "Label", true, false).map(func(l: Node) -> String: return (l as Label).text)
	assert_true(words.any(func(w: String) -> bool: return w.contains("from the debrief")), str(words))
	var click := _click()
	click.global_position = Vector2(5000, 5000)
	click.position = click.global_position
	note._input(click)
	assert_false(note.visible, "a click elsewhere puts it down")
	var bubble := main.talk_view.bubbles.find_child("Bubble_0", true, false) as Control
	assert_not_null(bubble, "their opening is in a bubble")
	assert_eq(bubble.mouse_filter, Control.MOUSE_FILTER_STOP, "which can be clicked")
	bubble.gui_input.emit(_click())
	assert_true(note.visible, "clicking the bubble recalls too")


func test_someone_with_something_to_tell_comes_to_the_counter_until_they_tell_it() -> void:
	_back_from_a_job()
	var a1 := main.hall.person_for("a1") as HallPerson
	assert_eq(a1.goal_scale, HallPerson.NEAR, "back from a job they dread, they wait at the counter")
	assert_eq(a1.counter_word, main.hall.ON_THEIR_MIND)
	var mark := a1.find_child("WordMark", true, false) as Control
	assert_true(mark == null or not mark.visible, "the speech mark has gone")
	await _open_chat("a1")
	assert_eq(a1.goal.x, main.hall.TALK_X, "at the talking spot")
	main.leave_counter()
	assert_eq(a1.goal_scale, HallPerson.FAR, "told, so they go back to their seat")


func test_asides_show_under_the_line() -> void:
	_back_from_a_job()
	main.sim.find_adventurer("a2").injure(Adventurer.Condition.BADLY_HURT, main.sim.tuning, "", 0, main.sim.knowledge)
	main.sim.changed()  # changed directly, not by an action: tell the view cache
	main.refresh()
	await _open_chat("a2")
	_press("Choice_keeping", main.question_sheet)
	var bubbled := main.talk_view.bubbles.find_children("Aside", "Label", true, false)
	assert_false(bubbled.is_empty(), "a mood aside for someone badly hurt, under their line in the bubble")
	for aside: Label in bubbled:
		var words := aside.get_parent().get_node("Words") as Label
		assert_gt(aside.position.y, words.position.y, "under the line")
		assert_lte(aside.position.y + aside.size.y, (aside.get_parent() as Control).size.y, "inside the bubble")
	main.question_sheet.show_side(2)
	await wait_process_frames(2)
	var asides := main.question_sheet.find_children("Aside_*", "Label", true, false)
	assert_false(asides.is_empty(), "and under the line on the transcript")
	assert_eq((asides[0] as Label).text, (bubbled[0] as Label).text, "the same aside")


func test_f3_shows_the_open_files_memories_and_why_each_line_was_chosen() -> void:
	_back_from_a_job()
	await _open_chat("a1")
	# In the talk view, clicking the person opens the same tags beside them (7.7).
	_tag("Person_a1", "OpenFile_a1")
	assert_true(main.file_dialog.is_visible_in_tree(), "their file lies beside the talk")
	_press("Choice_keeping", main.question_sheet)
	main.toggle_debug()
	var text := (main.debug_overlay.find_child("DebugText", true, false) as Label).text
	for words: String in ["OPEN FILE: Adventurer a1", "MEMORIES", "quest_returned as member", "LINES CHOSEN", "answer/keeping"]:
		assert_string_contains(text, words)


func test_a_mark_over_a_table_plays_what_was_overheard_in_bubbles() -> void:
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
	assert_false(main.bubbles.shown().is_empty(), "the exchange plays in bubbles")
	var heard := main.bubbles.shown().back() as Control
	assert_eq(heard.mouse_filter, Control.MOUSE_FILTER_STOP, "a line can be clicked")
	heard.gui_input.emit(_click())
	await wait_process_frames(2)
	assert_eq(main.view_manager.current(), "talk", "clicking a line opens the exchange in the talk view (7.9)")
	main.talk_view.bubbles.recall_requested.emit(0)
	assert_true(main.recall_note.is_visible_in_tree(), "the recall note is laid in the picture")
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
	# There is no Next button any more: the notice is put down.
	main.notice_dialog.put_away()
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
	# There is no Close button any more: the file is put down.
	main.file_dialog.put_away()
	assert_false(main.file_dialog.visible)
	main._on_dispatch_requested("q1")
	var warning := _find("PromiseWarning", main.dispatch_form) as Label
	assert_false(warning.visible, "nobody called over yet")
	main.call_over("a")
	main.call_over("b")
	await wait_process_frames(2)
	assert_eq(main.view_manager.current(), "talk", "those called over are face to face, with the form")
	assert_true(warning.is_visible_in_tree())
	assert_eq(warning.text, "You promised Linna you would keep them from Corvin until day 29.")
	assert_eq(warning.get_theme_color("font_color"), UiKit.INK_DANGER, "in red ink")
	_press("Offer", main.dispatch_form)
	assert_true(_enabled(_find("Stamp", main.dispatch_form)), "the clerk can still seal it")
	main.send_back("b")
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
	(linna as HallPerson).place_at((linna as HallPerson).goal, (linna as HallPerson).goal_scale)
	main.hall.show_words()
	var slip := main.hall.word_for("a")
	assert_not_null(slip, "a word over her at the counter")
	var word := slip.find_child("CounterWord", true, false) as Label
	assert_eq(word.text, "Has come to say goodbye", "the word under her name at the counter")
	assert_true(slip.find_children("*", "Label", true, false).any(func(l: Node) -> bool: return (l as Label).text == "Linna"),
		"under her name")
	# Hover names her and nothing more (UX-F2): the word is on the slip under her name, not in hover text.
	assert_eq(linna.tooltip_text, "Linna Kesh", "her hover text is her name")
	assert_true(word.is_visible_in_tree(), "the word itself is on show at the counter")
	_press("File_a")
	assert_eq((_find("AnswerRequest_a", main.option_tags) as Button).text, "Hear them out", "a tag carries no number (UX-G1)")
	_press("AnswerRequest_a", main.option_tags)
	await wait_process_frames(2)
	assert_true(main.question_sheet.is_open(), "she is heard out at the counter")
	assert_eq(main.view_manager.current(), "talk", "face to face")
	assert_eq(main.question_sheet.key, Simulation.request_key("a"))
	_press("Choice_let_go", main.question_sheet)
	assert_false(sim.find_adventurer("a").on_roster)
