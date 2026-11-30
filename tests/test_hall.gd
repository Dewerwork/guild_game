extends GutTest
## The hall seen from the desk: everyone in town is drawn there and can be
## clicked, a returned party waits up close at the counter with its Debrief
## bubble, and anyone sent out leaves. Also checks the pixel art paints.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const Person := preload("res://ui/hall_person.gd")
const HallScene := preload("res://ui/hall_scene.gd")
const Figures := preload("res://ui/art/figures.gd")
const HallArt := preload("res://ui/art/hall_art.gd")
const H := preload("res://tests/helpers.gd")

var main: Main


func before_each() -> void:
	main = MainScene.instantiate() as Main
	main.start_seed = 11
	main.stamp_seconds = 0.0
	add_child_autofree(main)


func after_each() -> void:
	await wait_process_frames(2)


func test_everyone_in_town_is_in_the_hall_and_opens_their_file() -> void:
	var hall: Array = main.sim.view()["hall"]
	assert_gt(hall.size(), 0)
	for adventurer: Dictionary in hall:
		var person := main.hall.person_for(str(adventurer["id"])) as Person
		assert_not_null(person, "%s is in the hall" % adventurer["name"])
		assert_eq(str(person.name), "File_%s" % adventurer["id"])
		assert_true(person.is_visible_in_tree())
		assert_eq(person.figure, str(adventurer["class"]))
		assert_string_contains(person.tooltip_text, str(adventurer["name"]))
	var first := main.hall.person_for(str(hall[0]["id"])) as Person
	first.pressed.emit()
	assert_true(main.file_dialog.visible, "clicking someone opens their file")
	assert_eq(main.file_dialog.adventurer_id, str(hall[0]["id"]))


func test_people_keep_their_places_from_one_refresh_to_the_next() -> void:
	var before := {}
	for adventurer: Dictionary in main.sim.view()["hall"]:
		before[adventurer["id"]] = (main.hall.person_for(str(adventurer["id"])) as Person).goal
	main.refresh()
	main.refresh()
	for id: Variant in before:
		assert_eq((main.hall.person_for(str(id)) as Person).goal, before[id], "%s stays put" % id)


func test_a_returned_party_waits_at_the_counter_with_a_debrief_bubble() -> void:
	var sim := H.single_quest_sim({"distance_days": 1, "work_days": 1},
		[H.adventurer("a1", "Fighter", "D"), H.adventurer("a2", "Cleric", "D"), H.adventurer("a3", "Wizard", "D")])
	main.use_simulation(sim)
	var party_id := H.post_and_dispatch(sim, ["a1", "a2"], 30)
	main.refresh()
	assert_null(main.hall.person_for("a1"), "away adventurers are not in the hall")
	for i: int in range(8):
		if not sim.view()["waiting_debrief"].is_empty():
			break
		sim.end_day()
	main.refresh()
	assert_eq(sim.view()["waiting_debrief"].size(), 1, "the party is back")
	var bubble := main.hall.waiting_card_for(party_id)
	assert_not_null(bubble, "a bubble waits over the party")
	var debrief := bubble.find_child("Debrief_%d" % party_id, true, false) as Button
	assert_not_null(debrief)
	for id: String in ["a1", "a2"]:
		var person := main.hall.person_for(id) as Person
		assert_not_null(person, "%s is back" % id)
		assert_eq(person.goal_scale, Person.NEAR, "%s is up close at the counter" % id)
	assert_eq((main.hall.person_for("a3") as Person).goal_scale, Person.FAR, "who stayed is out in the hall")

	debrief.pressed.emit()
	assert_null(main.hall.waiting_card_for(party_id), "the bubble goes once debriefed")
	assert_eq((main.hall.person_for("a1") as Person).goal_scale, Person.FAR, "and the party goes back into the hall")


func test_people_sent_out_walk_out_and_free_their_name() -> void:
	var sim := H.single_quest_sim({}, [H.adventurer("a1", "Rogue", "D"), H.adventurer("a2", "Bard", "D")])
	main.use_simulation(sim)
	H.post_and_dispatch(sim, ["a1"], 30)
	main.refresh()
	assert_null(main.hall.person_for("a1"))
	assert_null(main.hall.find_child("File_a1", true, false), "the leaving figure gives up its name")
	assert_not_null(main.hall.person_for("a2"))


func test_slips_arriving_bring_townsfolk_who_cannot_be_clicked() -> void:
	var visitors := main.hall.find_children("Visitor_*", "", true, false)
	assert_eq(visitors.size(), main.sim.view()["desk"].size(), "one visitor per new client")
	for visitor: Node in visitors:
		assert_true((visitor as Button).disabled)


func test_short_names_keep_titles() -> void:
	assert_eq(HallScene.short_name("Bryn Ashdown"), "Bryn")
	assert_eq(HallScene.short_name("Sister Maelis"), "Sister Maelis")
	assert_eq(HallScene.short_name("Wren"), "Wren")


func test_every_class_has_a_figure_in_every_condition() -> void:
	var classes: Dictionary = GameData.read_json(H.CLASSES)["classes"]
	for cls: String in classes:
		assert_true(Figures.GRIDS.has(cls), "%s has a figure" % cls)
		for condition: String in ["Healthy", "Hurt", "Badly hurt"]:
			var image := Figures.image(cls, 3, condition)
			assert_eq(image.get_size(), Vector2i(Figures.WIDTH, Figures.HEIGHT))
			assert_false(image.is_invisible(), "%s, %s" % [cls, condition])
	for cls: String in Figures.GRIDS:
		var rows: Array = Figures.GRIDS[cls]
		assert_eq(rows.size(), Figures.GRID_HEIGHT, "%s rows" % cls)
		for row: String in rows:
			assert_eq(row.length(), Figures.GRID_WIDTH, "%s row \"%s\"" % [cls, row])


func test_the_hall_is_painted_the_same_every_time() -> void:
	var first := HallArt.backdrop()
	var second := HallArt.backdrop()
	assert_eq(first.get_size(), Vector2i(HallArt.WIDTH, HallArt.HEIGHT))
	assert_eq(first.get_data(), second.get_data())
	assert_eq(Figures.look_for("a01"), Figures.look_for("a01"))
