extends GutTest
## The base room view (L6; ROM-1, ROM-2, ROM-4, ROM-6), as the rooms phases
## will build on it: a test room shows its member of staff and its people,
## gives the hall's tags for a person clicked, calls look_in() on entering
## when the simulation has it, and takes an overlay for an exam held there.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const RoomView := preload("res://ui/views/room_view.gd")
const OptionTags := preload("res://ui/option_tags.gd")

var main: Main


## A stand-in simulation that records each room looked into.
class Looker:
	extends RefCounted
	var looked: Array[String] = []

	func look_in(room: String) -> void:
		looked.append(room)


func before_each() -> void:
	main = MainScene.instantiate() as Main
	main.start_seed = 11
	main.stamp_seconds = 0.0
	main.use_settings = false
	main.skip_moves = true
	add_child_autofree(main)


func after_each() -> void:
	await wait_process_frames(2)


func _room() -> RoomView:
	var room := RoomView.new("test_room", null, "Test Room")
	room.person_clicked.connect(main._on_person_clicked)
	main.view_manager.register("test_room", room)
	return room


func test_a_room_shows_its_staff_and_people() -> void:
	var room := _room()
	var hall: Array = main.sim.view()["hall"]
	room.show_people({"id": "margery_thole", "name": "Sister Thole", "figure": "Cleric"}, hall.slice(0, 2))
	assert_not_null(room.person_for("margery_thole"), "the member of staff")
	for row: Dictionary in hall.slice(0, 2):
		assert_not_null(room.person_for(str(row["id"])), str(row["name"]))
	assert_eq(room.back_to, "hallway", "Esc steps back to the hallway")
	assert_eq((room.find_child("RoomTitle", true, false) as Label).text, "Test Room")


func test_a_person_in_a_room_gives_the_halls_tags() -> void:
	var room := _room()
	await main.view_manager.go("test_room")
	var row: Dictionary = main.sim.view()["hall"][0]
	var id := str(row["id"])
	room.show_people({}, [row])
	(room.person_for(id) as Button).pressed.emit()
	assert_true(main.option_tags.is_open())
	for option: Dictionary in OptionTags.options_for("adventurer", id, main.sim.view()):
		assert_not_null(main.option_tags.find_child(str(option["node"]), true, false),
			"%s, as in the hall (ROM-4)" % option["label"])
	assert_not_null(main.option_tags.find_child("OpenFile_%s" % id, true, false))


func test_entering_looks_in_when_the_simulation_can() -> void:
	var room := _room()
	var looker := Looker.new()
	room.simulation = looker
	await main.view_manager.go("test_room")
	assert_eq(looker.looked, ["test_room"] as Array[String], "look_in on entering (ROM-2)")
	await main.view_manager.go("desk")
	room.simulation = main.sim
	await main.view_manager.go("test_room")
	assert_eq(main.view_manager.current(), "test_room", "a simulation without look_in is fine")


func test_an_overlay_can_be_laid_over_the_room() -> void:
	var room := _room()
	assert_null(room.overlay())
	var exam := Label.new()
	exam.text = "The E exam is under way."
	room.set_overlay(exam)
	assert_eq(room.overlay(), exam, "ROM-6")
	room.set_overlay(null)
	assert_null(room.overlay())


func test_the_stores_are_rooms() -> void:
	for store: String in ["armoury", "cellar"]:
		assert_true(main.view_manager.view_of(store) is RoomView, store)
		assert_eq(str(main.view_manager.view_of(store).get("room_id")), store)
