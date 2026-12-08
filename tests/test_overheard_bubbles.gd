extends GutTest
## Overheard talk in bubbles (CTR-13, L2-2): clicking the mark over a table
## plays the exchange in small bubbles over the speakers at the table, a
## bubble recalls what the clerk knows, and the same exchange reads the same
## every time.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")
const HallPerson := preload("res://ui/hall_person.gd")

var main: Main


func before_each() -> void:
	main = MainScene.instantiate() as Main
	main.start_seed = 11
	main.stamp_seconds = 0.0
	main.use_settings = false
	main.skip_moves = true
	add_child_autofree(main)
	main.bubbles.fade_seconds = 0.0


func after_each() -> void:
	await wait_process_frames(2)


func _table_talk() -> Simulation:
	var sim := H.quiet_sim({}, [
		H.adventurer("a", "Fighter", "D", {"name": "Aldo Venn", "temperament": {"sociability": 60}, "chemistry": {"b": -0.5, "c": 2}}),
		H.adventurer("b", "Cleric", "D", {"name": "Bree Holt", "temperament": {"sociability": 60}, "chemistry": {"a": -0.5, "c": 2}}),
		H.adventurer("c", "Rogue", "D", {"name": "Cass Wren", "temperament": {"sociability": 55}, "chemistry": {"a": 2, "b": 2}}),
	])
	sim.end_day()
	main.use_simulation(sim)
	main.refresh()
	for id: String in ["a", "b", "c"]:
		var person := main.hall.person_for(id) as HallPerson
		person.place_at(person.goal, person.goal_scale)
	return sim


func test_the_exchange_plays_over_the_two_who_said_it() -> void:
	var sim := _table_talk()
	var row: Dictionary = sim.view()["overheard"][0]
	(main.hall.find_child("Overheard_%d" % int(row["index"]), true, false) as BaseButton).pressed.emit()
	var talk := sim.conversation_view("overheard:%d:%d" % [int(row["day"]), int(row["index"])])
	var lines: Array = talk["transcript"]
	assert_eq(main.view_manager.current(), "desk", "it plays over the table, in the hall")
	assert_false(main.bubbles.shown().is_empty(), "the exchange is in bubbles")
	# Each speaker keeps a column of their own, and a bubble in another's way
	# has gone: what shows is the latest lines, in the order they were said,
	# down to the last one.
	var said: Array = lines.map(func(l: Dictionary) -> String: return str(l["text"]))
	var shown := main.bubbles.texts()
	assert_eq(shown.back(), str(said.back()), "the last line said is showing")
	var at := -1
	var by_text := {}
	for line: Dictionary in lines:
		by_text[str(line["text"])] = line
	for text: String in shown:
		var next := said.find(text, at + 1)
		assert_gt(next, at, "\"%s\" was said, after the one before it" % text)
		at = maxi(at, next)
	var names := {}
	for id: String in ["a", "b", "c"]:
		names[sim.find_adventurer(id).name] = main.hall.person_for(id)
	var per_speaker := {}
	var rects: Array[Rect2] = []
	for i: int in range(main.bubbles.shown().size()):
		var bubble := main.bubbles.shown()[i]
		var line: Dictionary = by_text[shown[i]]
		var speaker: HallPerson = names[str(line["name"])]
		per_speaker[str(line["name"])] = int(per_speaker.get(str(line["name"]), 0)) + 1
		var tail := main.bubbles.tail_of(bubble)
		assert_not_null(tail, "every bubble keeps its tail")
		if tail != null:
			var tip: Vector2 = bubble.get_global_transform() * ((tail.get("_points") as PackedVector2Array)[2])
			assert_lt(absf(tip.x - main.hall.head_of(speaker).x), 60.0, "\"%s\" points at %s" % [line["text"], line["name"]])
			assert_lte(bubble.get_global_rect().end.y, main.hall.head_of(speaker).y + 1.0, "from above their head")
		assert_lte(bubble.size.x, main.bubbles.TABLE_WIDTH + 0.5, "at table scale")
		for other: Rect2 in rects:
			assert_false(other.intersects(bubble.get_global_rect()), "no bubble covers another")
		rects.append(bubble.get_global_rect())
	for who: String in per_speaker:
		assert_lte(int(per_speaker[who]), main.bubbles.KEEP, "%s keeps three at most" % who)


func test_a_bubble_opens_the_exchange_in_the_talk_view() -> void:
	var sim := _table_talk()
	var row: Dictionary = sim.view()["overheard"][0]
	main._on_overhear(int(row["day"]), int(row["index"]))
	var said: Array = (main._overheard_view["transcript"] as Array).map(func(line: Dictionary) -> String: return str(line["text"]))
	var bubble := main.bubbles.shown().back() as Control
	assert_eq(bubble.mouse_filter, Control.MOUSE_FILTER_STOP, "it can be clicked")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	bubble.gui_input.emit(click)
	await wait_process_frames(2)
	assert_eq(main.view_manager.current(), "talk", "the screen turns to the table (7.9)")
	assert_gt(main.talk_view.people_ids().size(), 1, "those talking stand along the counter")
	var column: Array = main.talk_view.bubbles.shown().map(func(b: Control) -> String: return str(b.get_meta("text")))
	assert_gt(column.size(), 0, "what they said is in the column")
	for text: String in column:
		assert_has(said, text)
	assert_true(main.question_sheet.is_open(), "a sheet lies on the desk")
	assert_eq(main.question_sheet.side(), 2, "showing the transcript")
	assert_eq(main.question_sheet.lines_on_page().size(), 0, "with nothing to say")
	assert_eq(main.question_sheet.line_texts().size(), said.size(), "every line is on it")
	# A line in the column recalls what the clerk knows.
	main.talk_view.bubbles.recall_requested.emit(0)
	assert_true(main.recall_note.is_visible_in_tree(), "a note says what you know")
	assert_string_contains((main.recall_note.find_children("*", "Label", true, false)[0] as Label).text, "You remember")
	main.recall_note.close()
	# Esc goes back to the hall, and the sheet is put away.
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	main._input(esc)
	await wait_process_frames(2)
	assert_eq(main.view_manager.current(), "desk", "Esc goes back")
	assert_false(main.question_sheet.is_open())


func test_the_mark_plays_it_and_then_opens_it() -> void:
	var sim := _table_talk()
	var row: Dictionary = sim.view()["overheard"][0]
	main._on_overhear(int(row["day"]), int(row["index"]))
	var first := main.bubbles.texts()
	assert_eq(main.view_manager.current(), "desk", "the first click plays it over the table")
	main._on_overhear(int(row["day"]), int(row["index"]))
	await wait_process_frames(2)
	assert_eq(main.view_manager.current(), "talk", "the mark of what is playing opens it")
	assert_gte(main.question_sheet.line_texts().size(), first.size(), "the sheet holds every line")
	assert_null(main.find_child("OverheardDialog", true, false), "there is no note any more")
	main.view_manager.back()
	await wait_process_frames(2)
	# Heard again from the hall, it reads the same.
	main._on_overhear(int(row["day"]), int(row["index"]))
	assert_eq(main.bubbles.texts(), first)
