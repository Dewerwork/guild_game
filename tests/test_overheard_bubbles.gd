extends GutTest
## Overheard talk in bubbles (CTR-13, L2-2): clicking the mark over a table
## plays the exchange in bubbles at table scale over the two speakers, a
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
	assert_false(main.bubbles.shown().is_empty(), "the exchange is in bubbles")
	var last: Array = lines.slice(maxi(0, lines.size() - 3))
	assert_eq(main.bubbles.texts(), last.map(func(l: Dictionary) -> String: return str(l["text"])), "the last lines said, in order")
	var names := {}
	for id: String in ["a", "b", "c"]:
		names[sim.find_adventurer(id).name] = main.hall.person_for(id)
	for i: int in range(main.bubbles.shown().size()):
		var bubble := main.bubbles.shown()[i]
		var speaker: HallPerson = names[str(last[i]["name"])]
		var tail := main.bubbles.tail_of(bubble)
		if tail != null and tail.visible:
			assert_lt(absf(tail.get_global_rect().get_center().x - speaker.get_global_rect().get_center().x), 60.0,
				"\"%s\" points at %s" % [last[i]["text"], last[i]["name"]])
		assert_lte(bubble.size.x, main.bubbles.TABLE_WIDTH + 0.5, "at table scale")


func test_a_bubble_recalls_what_you_know() -> void:
	var sim := _table_talk()
	var row: Dictionary = sim.view()["overheard"][0]
	main._on_overhear(int(row["day"]), int(row["index"]))
	var bubble := main.bubbles.shown().back() as Control
	assert_eq(bubble.mouse_filter, Control.MOUSE_FILTER_STOP, "it can be clicked")
	main.bubbles.recall_requested.emit(int(str(bubble.name).trim_prefix("Bubble_")))
	assert_true(main.notepad.is_recall_open(), "a note says what you know")


func test_hearing_it_again_reads_the_same() -> void:
	var sim := _table_talk()
	var row: Dictionary = sim.view()["overheard"][0]
	main._on_overhear(int(row["day"]), int(row["index"]))
	var first := main.bubbles.texts()
	main._on_overhear(int(row["day"]), int(row["index"]))
	assert_eq(main.bubbles.texts(), first)
	assert_null(main.find_child("OverheardDialog", true, false), "there is no note any more")
