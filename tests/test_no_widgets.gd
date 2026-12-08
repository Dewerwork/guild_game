extends GutTest
## No widgets, no dimming, no see-through bubbles and no long hover text
## (UXD-7, UX-E3, UX-C1, UX-F2). A week is played through the screen, and at
## every step the whole tree under the screen is walked.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")
const RandomPlayer := preload("res://tools/random_player.gd")
const Paper := preload("res://ui/paper/paper.gd")
const Picture := preload("res://ui/picture.gd")

## Classes a paper game does not use: each stands for a desktop widget.
const WIDGETS := ["ScrollContainer", "OptionButton", "CheckBox", "CheckButton", "SpinBox", "LineEdit", "TextEdit",
	"ItemList", "PopupMenu", "MenuButton", "Tree", "TabContainer", "ScrollBar", "HSlider", "VSlider"]
const TOOLTIP_LENGTH := 40

var main: Main
var _steps: int = 0
var _walked: int = 0
## What was found, each once: "what: where".
var _found: Dictionary = {}


func before_each() -> void:
	main = MainScene.instantiate() as Main
	main.start_seed = 11
	main.start_data = H.content_data({"examiner.months_between": 1, "requests.follow_base": 100, "trade.visit_chance_percent": 100})
	main.stamp_seconds = 0.0
	main.use_settings = false
	main.skip_moves = true
	add_child_autofree(main)
	_steps = 0
	_walked = 0
	_found = {}


## Walks everything under the screen but the F3 overlay, which is a tool for
## whoever is building the game and not part of it.
func _walk(step: String) -> void:
	await wait_process_frames(2)
	_steps += 1
	var stage := main.get_global_rect()
	var nodes: Array[Node] = [main]
	while not nodes.is_empty():
		var node: Node = nodes.pop_back()
		if node == main.debug_overlay:
			continue
		nodes.append_array(node.get_children())
		_walked += 1
		for widget: String in WIDGETS:
			if node.is_class(widget):
				_note("a %s" % widget, node, step)
		var control := node as Control
		if control == null:
			continue
		if control.tooltip_text.length() > TOOLTIP_LENGTH or control.tooltip_text.contains("\n"):
			_note("hover text of %d characters (\"%s\")" % [control.tooltip_text.length(), control.tooltip_text.left(50)], node, step)
		var shade := control as ColorRect
		# The hall's evening light is part of the scene, as a window's is:
		# it darkens the room, not a dialog's surroundings.
		if shade != null and shade.name != "NightLight" and shade.is_visible_in_tree() and shade.color.a > 0.02 and shade.color.a < 0.98 \
				and shade.get_global_rect().intersection(stage).get_area() > stage.get_area() * 0.5:
			_note("a ColorRect dimming the screen", node, step)
	for column: Control in [main.bubbles, main.talk_view.bubbles]:
		for bubble: Node in column.get_children():
			_check_bubble(bubble as Control, step)


func _check_bubble(bubble: Control, step: String) -> void:
	if bubble == null or bubble.is_queued_for_deletion():
		return
	var parts: Array[Node] = [bubble]
	parts.append_array(bubble.find_children("*", "Control", true, false))
	for part: Node in parts:
		var control := part as Control
		if control.modulate.a < 1.0 or control.self_modulate.a < 1.0:
			_note("a bubble part that is see-through", part, step)
		if control is Panel or control is PanelContainer:
			var box := control.get_theme_stylebox("panel") as StyleBoxFlat
			if box != null and (box.bg_color.a < 1.0 or box.border_color.a < 1.0):
				_note("a bubble whose colour is see-through", part, step)


func _note(what: String, node: Node, step: String) -> void:
	var key := "%s: %s" % [what, main.get_path_to(node)]
	if not _found.has(key):
		_found[key] = step


func _put_papers_down() -> void:
	for round: int in range(6):
		var open := get_tree().get_nodes_in_group(Paper.GROUP).filter(func(node: Node) -> bool:
			return main.is_ancestor_of(node) and (node as Control).visible and node != main.question_sheet and node != main.exam_sheet)
		if open.is_empty():
			break
		for paper: Paper in open:
			paper.put_away()
		await wait_process_frames(1)


func _leave() -> void:
	await _put_papers_down()
	if not main._counter.is_empty():
		main._put_aside()
	if not main._exam.is_empty():
		main._close_exam()
	await wait_process_frames(2)
	if main.view_manager.current() != "desk":
		await main.view_manager.go("desk")
	await wait_process_frames(1)


func _a_day(day: int) -> void:
	var view := main.sim.view()
	# The hall, and whoever is in it.
	await _walk("day %d: the hall" % day)
	for row: Dictionary in view["hall"]:
		if bool(row["available"]):
			var id := str(row["id"])
			main._on_talk(id)
			await _walk("day %d: talking with %s" % [day, id])
			var talk := main.sim.conversation_view(Simulation.chat_key(id))
			for choice: Dictionary in talk.get("choices", []):
				if not bool(talk.get("ended", false)) and bool(choice.get("enabled", true)) and main._is_topic(Simulation.chat_key(id), str(choice["id"])):
					main._on_choose(Simulation.chat_key(id), str(choice["id"]))
					break
			await _walk("day %d: a topic raised" % day)
			main.question_sheet.show_side(2)
			await _walk("day %d: the transcript" % day)
			main._on_open_file(id)
			await _walk("day %d: a file over the talk" % day)
			await _leave()
			main.open_send_chit(id)
			await _walk("day %d: the send chit" % day)
			await _leave()
			break
	# Clients and applicants at the desk.
	view = main.sim.view()
	if not (view["desk"] as Array).is_empty():
		main._on_see_client(str(view["desk"][0]["id"]))
		await _walk("day %d: a client" % day)
		await _leave()
	for applicant: Dictionary in view.get("applicants", []):
		main._on_see_applicant(str(applicant["id"]))
		await _walk("day %d: an applicant" % day)
		await _leave()
		break
	for trader: Dictionary in view.get("traders", []):
		main._on_trade(str(trader["id"]))
		await _walk("day %d: a trader" % day)
		await _leave()
		break
	for party: Dictionary in view.get("waiting_debrief", []):
		main._on_debrief(int(party.get("party_id", party.get("id", 0))))
		await _walk("day %d: a debrief" % day)
		await _leave()
		break
	# The desk top and what lies on it, and under the desk.
	await main.go_to_desk_top()
	await _walk("day %d: the desk top" % day)
	for open: Callable in [main._on_tray, main._on_tracking_book, main._on_armoury, main.open_calendar, main.open_tally,
			main.open_cash_box, main.open_purse]:
		open.call()
		await _walk("day %d: %s" % [day, open.get_method()])
		await _put_papers_down()
	await main.go_to_shelf()
	await _walk("day %d: under the desk" % day)
	await _leave()
	await main.go_to_board()
	await _walk("day %d: the board" % day)
	for slip: Dictionary in main.sim.view().get("board", []):
		main.read_slip(str(slip["id"]))
		await _walk("day %d: a slip read in full" % day)
		break
	await _leave()
	# The hallway and every room off it.
	await main.go_to_hallway(true)
	await _walk("day %d: the hallway" % day)
	for id: String in main.view_manager._views.keys():
		if id in ["desk", "desk_top", "talk", "board", "shelf", "hallway"]:
			continue
		await main.view_manager.go(id)
		await _walk("day %d: %s" % [day, id])
		await _leave()
	# The simulation's own day goes by, and the day is ended at the desk.
	RandomPlayer.new(40 + day).play_day(main.sim)
	main.refresh()
	await _walk("day %d: after the day's work" % day)
	main._on_end_day()
	await _walk("day %d: the day ended" % day)
	for round: int in range(8):
		if not main.notice_dialog.visible:
			break
		await _walk("day %d: a notice" % day)
		main.notice_dialog.put_away()
		await wait_process_frames(1)
	await _leave()


func test_a_week_through_the_screen_shows_no_widget_no_dimming_and_no_long_hover_text() -> void:
	for day: int in range(1, 8):
		if main.sim.campaign_over:
			break
		await _a_day(day)
	gut.p("%d steps, %d nodes walked" % [_steps, _walked])
	assert_gt(_steps, 100, "a week of steps was walked")
	var lines := PackedStringArray()
	for key: String in _found:
		lines.append("%s (first at %s)" % [key, _found[key]])
	assert_eq(_found.size(), 0, "nothing a paper game should not have:\n%s" % "\n".join(lines.slice(0, 40)))


func test_the_walk_finds_what_should_not_be_there() -> void:
	var holder := Control.new()
	main.add_child(holder)
	holder.add_child(ScrollContainer.new())
	holder.add_child(OptionButton.new())
	holder.add_child(LineEdit.new())
	var long := Button.new()
	long.tooltip_text = "A hover text that goes on and on, well past forty characters."
	holder.add_child(long)
	var two := Button.new()
	two.tooltip_text = "Two\nlines"
	holder.add_child(two)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.5)
	dim.size = Picture.BASE
	holder.add_child(dim)
	main.bubbles.fade_seconds = 0.0
	var bubble := main.bubbles.say({"speaker": "someone", "text": "Faint.", "index": 0}, Vector2(600, 500))
	bubble.modulate.a = 0.6
	await _walk("the planted faults")
	var found := "\n".join(PackedStringArray(_found.keys()))
	for wanted: String in ["a ScrollContainer", "a OptionButton", "a LineEdit", "hover text of 61", "hover text of 9",
			"a ColorRect dimming the screen", "a bubble part that is see-through"]:
		assert_true(found.contains(wanted), "the walk finds %s in:\n%s" % [wanted, found])
	holder.queue_free()
	main.bubbles.clear()
