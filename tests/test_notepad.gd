extends GutTest
## The notepad (CTR-3, CTR-5): page one holds what can be said, page two the
## whole transcript; recall opens from a line or a bubble on a note beside the
## pad; promises and a farewell are answered from the pad as they were in the
## file's chat.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")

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


func _press(node_name: String) -> void:
	var button := main.notepad.find_child(node_name, true, false) as BaseButton
	assert_not_null(button, "%s is on the pad" % node_name)
	if button != null:
		assert_true(button.is_visible_in_tree() and not button.disabled, "%s can be pressed" % node_name)
		button.pressed.emit()


func test_page_one_says_and_page_two_holds_every_line() -> void:
	var id := str(main.sim.view()["hall"][0]["id"])
	main._on_talk(id)
	var pad := main.notepad
	assert_true(pad.find_child("Choice_yourself", true, false).is_visible_in_tree(), "page one: what to say")
	_press("Choice_yourself")
	_press("Choice_keeping")
	_press("PageTwo")
	assert_eq(pad.conversation.page(), 2)
	assert_false(pad.find_child("Choice_goodbye", true, false).is_visible_in_tree(), "the choices are on the other page")
	var transcript: Array = main.sim.conversation_view(Simulation.chat_key(id))["transcript"]
	assert_eq(pad.conversation.line_texts().size(), transcript.size(), "every line said")
	assert_true(pad.find_child("Transcript", true, false).is_visible_in_tree())
	_press("PageOne")
	assert_eq(pad.conversation.page(), 1)


func test_the_pad_lies_on_the_desk_and_names_who_is_there() -> void:
	var row: Dictionary = main.sim.view()["hall"][0]
	main._on_talk(str(row["id"]))
	await wait_process_frames(2)
	var pad := main.notepad.pad.get_global_rect()
	assert_gte(pad.position.y, main.hall.HEIGHT, "on the desk")
	assert_lte(pad.end.y, 720 - 8)
	assert_eq((main.notepad.find_child("NotepadTitle", true, false) as Label).text, str(row["name"]))


func test_a_promise_is_made_from_the_pad() -> void:
	main.use_simulation(H.quiet_sim({}, [
		H.adventurer("a", "Fighter", "D", {"name": "Linna Kesh", "trust": 70}),
		H.adventurer("b", "Cleric", "D", {"name": "Corvin Ashby"}),
	]))
	main.sim._open_request(main.sim.find_adventurer("a"), "with", "b")
	main.sim.changed()  # changed directly, not by an action: tell the view cache
	main.refresh()
	main._on_answer_request("a")
	assert_eq(main.notepad.key, Simulation.request_key("a"), "her request is on the pad")
	_press("Choice_promise_with")
	assert_false(main.sim.find_adventurer("a").promises.is_empty(), "a promise is made")


func test_recall_opens_on_a_note_beside_the_pad_even_with_it_put_away() -> void:
	var id := str(main.sim.view()["hall"][0]["id"])
	main._on_talk(id)
	main.notepad.show_recall([{"day": 1, "how": "saw", "words": "They came back."}])
	assert_true(main.notepad.is_recall_open())
	main.leave_counter()
	main.notepad.show_recall([{"day": 1, "how": "saw", "words": "They came back."}])
	assert_true(main.notepad.conversation.recall_note.is_visible_in_tree(), "the note shows with the pad away")
