extends GutTest
## Smoke tests for the main screen. They press the real buttons, so they check
## that a whole month can be played with the mouse alone.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const RandomPlayer := preload("res://tools/random_player.gd")

var main: Main


func before_each() -> void:
	main = MainScene.instantiate() as Main
	main.start_seed = 11
	add_child_autofree(main)


## Panels free their old contents with queue_free(), which happens at the end
## of a frame. Tests run inside one frame, so let a couple pass before ending.
func after_each() -> void:
	await wait_process_frames(2)


func _find(node_name: String, root: Node = null) -> BaseButton:
	var search_root: Node = main if root == null else root
	return search_root.find_child(node_name, true, false) as BaseButton


func _enabled(button: BaseButton) -> bool:
	return button != null and button.is_visible_in_tree() and not button.disabled


func test_a_full_month_can_be_played_by_pressing_buttons() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var posts := 0
	var rejects := 0
	var dispatches := 0
	var debriefs := 0
	var days := 0
	while not main.sim.month_over and days < 40:
		days += 1
		# Debrief everyone waiting in the hall.
		while true:
			var waiting: Array = main.sim.view()["waiting_debrief"]
			if waiting.is_empty():
				break
			var debrief := _find("Debrief_%d" % waiting[0]["id"])
			if not _enabled(debrief):
				break
			debrief.pressed.emit()
			assert_true(main.debrief_dialog.visible, "the debrief opens")
			_find("CloseDebrief", main.debrief_dialog).pressed.emit()
			assert_false(main.debrief_dialog.visible, "and closes")
			debriefs += 1

		# Rate and post each slip, or reject it.
		for slip: Dictionary in main.sim.view()["intake"]:
			var quest_id := str(slip["id"])
			if rng.randf() < 0.2:
				_find("Reject_%s" % quest_id).pressed.emit()
				rejects += 1
				continue
			var post := _find("Post_%s" % quest_id)
			assert_true(post.disabled, "Post waits for a rating")
			var rating: String = ["F", "E", "D", "C"][rng.randi_range(0, 3)]
			_find("Rate_%s_%s" % [quest_id, rating]).button_pressed = true
			post = _find("Post_%s" % quest_id)
			if not _enabled(post):
				break
			post.pressed.emit()
			posts += 1

		# Send a party out on each posted quest while anyone is free.
		for slip: Dictionary in main.sim.view()["board"]:
			var dispatch := _find("Dispatch_%s" % slip["id"])
			if not _enabled(dispatch):
				break
			dispatch.pressed.emit()
			assert_true(main.dispatch_dialog.visible, "the dispatch form opens")
			var ticks := main.dispatch_dialog.find_children("Tick_*", "CheckBox", true, false)
			if ticks.is_empty():
				_find("Cancel", main.dispatch_dialog).pressed.emit()
				break
			var stamp := _find("Stamp", main.dispatch_dialog)
			assert_true(stamp.disabled, "Stamp waits for a tick")
			for i: int in range(rng.randi_range(1, mini(3, ticks.size()))):
				(ticks[i] as CheckBox).button_pressed = true
			assert_false(stamp.disabled)
			stamp.pressed.emit()
			assert_false(main.dispatch_dialog.visible, "the form closes once stamped")
			dispatches += 1

		_find("EndDay").pressed.emit()

	assert_true(main.sim.month_over, "the month ended after %d days" % days)
	assert_eq(days, 28)
	assert_true(_find("EndDay").disabled, "End Day is off once the month is over")
	assert_gt(posts, 10, "slips posted")
	assert_gt(rejects, 0, "slips rejected")
	assert_gt(dispatches, 5, "parties dispatched")
	assert_gt(debriefs, 3, "parties debriefed")


func test_buttons_that_stamp_switch_off_when_the_slots_run_out() -> void:
	main.sim.calendar.slots_left = 0
	main.refresh()
	for slip: Dictionary in main.sim.view()["intake"]:
		_find("Rate_%s_D" % slip["id"]).button_pressed = true
		assert_true(_find("Post_%s" % slip["id"]).disabled, "Post")
		assert_false(_find("Reject_%s" % slip["id"]).disabled, "Reject is free")
	assert_false(_find("EndDay").disabled)


func test_f3_toggles_the_debug_overlay() -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_F3
	key.pressed = true
	assert_false(main.debug_overlay.visible)
	main._input(key)
	assert_true(main.debug_overlay.visible)
	var text := (main.debug_overlay.find_child("DebugText", true, false) as Label).text
	assert_string_contains(text, "ADVENTURERS")
	assert_string_contains(text, "true ")
	main._input(key)
	assert_false(main.debug_overlay.visible)


func test_no_debug_text_is_on_screen_without_f3() -> void:
	var player := RandomPlayer.new(5)
	for i: int in range(6):
		player.play_day(main.sim)
	main.refresh()
	var board: Array = main.sim.view()["board"]
	if not board.is_empty():
		main._on_dispatch_requested(str(board[0]["id"]))
		for tick: Node in main.dispatch_dialog.find_children("Tick_*", "CheckBox", true, false):
			(tick as CheckBox).button_pressed = true
	var shown: Array[String] = []
	for node: Node in main.find_children("*", "Control", true, false):
		var control := node as Control
		if not control.is_visible_in_tree():
			continue
		if control is Label:
			shown.append((control as Label).text)
		elif control is Button:
			shown.append((control as Button).text)
	assert_gt(shown.size(), 20, "plenty on screen to check")
	for text: String in shown:
		for hidden_word: String in ["DEBUG", "fit ", "roll", "margin", "true "]:
			assert_false(text.contains(hidden_word), "\"%s\" shows \"%s\"" % [text, hidden_word])
