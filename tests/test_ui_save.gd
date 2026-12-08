extends GutTest
## Autosave and continue: the game saves each morning and when the window
## closes; at the start a card offers the saved campaign, and continuing
## brings back the game and the screen's things where they were left. A save
## that cannot be read is set aside and the card says why. Tests and tools
## save nowhere unless told to.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")

const PATH := "user://test_ui_save.save"


func before_each() -> void:
	_clean()


func after_each() -> void:
	_clean()
	await wait_process_frames(2)


func _clean() -> void:
	for path: String in [PATH, PATH + ".unreadable", PATH + ".part"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func _main(with_save_path: bool = true) -> Main:
	var main := MainScene.instantiate() as Main
	main.start_seed = 11
	main.start_data = H.content_data()
	main.stamp_seconds = 0.0
	main.use_settings = false
	main.skip_moves = true
	if with_save_path:
		main.save_path = PATH
	add_child_autofree(main)
	return main


func _press(node_name: String, under: Node) -> void:
	var button := under.find_child(node_name, true, false) as BaseButton
	assert_not_null(button, "%s is there" % node_name)
	if button != null:
		button.pressed.emit()


func test_tests_and_tools_save_nowhere_unless_told_to() -> void:
	var main := _main(false)
	assert_eq(main.save_campaign(), "")
	main._on_end_day()
	assert_false(FileAccess.file_exists(SaveFile.PATH) and FileAccess.get_modified_time(SaveFile.PATH) > Time.get_unix_time_from_system() - 5,
		"no save was written")
	assert_null(main.start_card, "and no card is offered")


func test_it_saves_each_morning_and_on_closing_and_continues_where_it_was() -> void:
	var first := _main()
	assert_null(first.start_card, "nothing saved yet, so no card")
	assert_false(FileAccess.file_exists(PATH))
	first._on_end_day()
	assert_true(FileAccess.file_exists(PATH), "saved in the morning")
	first._on_end_day()
	# Things the screen keeps: a stamp on a file, a label, a door opened, a note on the board.
	var someone := str(first.sim.view()["hall"][0]["id"])
	first.layout.add_stamp("file:" + someone, "D", Vector2(40, 60))
	first._doors_opened["yard"] = true
	first.board_view.add_notice("test", "A notice", "Pinned by the test.")
	first.sim.set_notes(someone, "Remember the goats.")
	first._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	var saved_view := JSON.stringify(first.sim.view(), "", true)
	var saved_layout := JSON.stringify(first.layout.to_dict(), "", true)

	var second := _main()
	assert_not_null(second.start_card, "a card offers the saved campaign")
	assert_string_contains((second.start_card.find_child("ContinueCampaign", true, false) as Button).text, "day 3")
	assert_eq(int(second.sim.view()["day"]), 1, "a new campaign waits behind the card")
	assert_eq(second.save_campaign(), "")
	assert_eq(SaveFile.header_of(SaveFile.read(PATH))["day"], 3, "and is not saved over the old one while the card is up")
	_press("ContinueCampaign", second.start_card)
	await wait_process_frames(2)
	assert_eq(JSON.stringify(second.sim.view(), "", true), saved_view, "the game as it was")
	assert_eq(JSON.stringify(second.layout.to_dict(), "", true), saved_layout, "and everything where it was put")
	assert_true(second._doors_opened.has("yard"))
	assert_true(second.board_view.has_notice("test"))
	assert_eq(str(second.sim.file_view(someone)["notes"]), "Remember the goats.")
	second._on_end_day()
	assert_eq(int(second.sim.view()["day"]), 4, "and it plays on")
	assert_eq(SaveFile.header_of(SaveFile.read(PATH))["day"], 4)


func test_a_new_campaign_is_asked_for_twice() -> void:
	var first := _main()
	first._on_end_day()
	first._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	var second := _main()
	_press("NewCampaign", second.start_card)
	assert_true(second.start_card.visible, "asked once more first")
	assert_string_contains((second.start_card.find_child("NewCampaign", true, false) as Button).text, "lose that one")
	_press("NewCampaign", second.start_card)
	assert_false(second.start_card.visible)
	assert_eq(int(second.sim.view()["day"]), 1)
	second._on_end_day()
	assert_eq(SaveFile.header_of(SaveFile.read(PATH))["day"], 2, "the new campaign is now the saved one")


func test_a_save_that_cannot_be_read_is_set_aside_and_the_card_says_why() -> void:
	SaveFile.write(PATH, "not a save at all".to_utf8_buffer())
	var main := _main()
	assert_not_null(main.start_card)
	assert_null(main.start_card.find_child("ContinueCampaign", true, false), "nothing to continue")
	var note := main.start_card.find_child("StartNote", true, false) as Label
	assert_string_contains(note.text, "This is not a saved campaign.")
	assert_string_contains(note.text, "set aside, not deleted")
	assert_false(FileAccess.file_exists(PATH))
	assert_true(FileAccess.file_exists(PATH + ".unreadable"))
	_press("NewCampaign", main.start_card)
	assert_false(main.start_card.visible, "one press is enough: there is nothing to lose")


func test_changed_content_is_said_on_the_card() -> void:
	var first := _main()
	first._on_end_day()
	var bytes := SaveFile.pack(first.sim.snapshot(), first.screen_state(), "some other content")
	SaveFile.write(PATH, bytes)
	var second := _main()
	var note := second.start_card.find_child("StartNote", true, false) as Label
	assert_eq(note.text, SaveFile.CHANGED_CONTENT)
	assert_not_null(second.start_card.find_child("ContinueCampaign", true, false), "and it can still be continued")
