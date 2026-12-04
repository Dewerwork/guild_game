extends GutTest
## The hall seen from the desk: everyone in town is drawn there and can be
## clicked for their option tags, a returned party waits up close at the
## counter with its Debrief bubble, clients wait at the counter to be seen,
## and anyone sent out leaves. Also checks the pixel art paints.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const HallPerson := preload("res://ui/hall_person.gd")
const HallScene := preload("res://ui/hall_scene.gd")
const Figures := preload("res://ui/art/figures.gd")
const HallArt := preload("res://ui/art/hall_art.gd")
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


func test_everyone_spending_the_day_in_the_hall_is_there_and_opens_their_file() -> void:
	var everyone: Array = main.sim.view()["hall"]
	# The others are in the yard, the Magic Room or a bed today (R3).
	var hall := everyone.filter(func(row: Dictionary) -> bool: return str(row["room"]) == "hall")
	assert_gt(hall.size(), 0)
	for adventurer: Dictionary in everyone:
		if str(adventurer["room"]) != "hall":
			assert_null(main.hall.person_for(str(adventurer["id"])), "%s is in %s, not the hall" % [adventurer["name"], adventurer["room"]])
	for adventurer: Dictionary in hall:
		var person := main.hall.person_for(str(adventurer["id"])) as HallPerson
		assert_not_null(person, "%s is in the hall" % adventurer["name"])
		assert_eq(str(person.name), "File_%s" % adventurer["id"])
		assert_true(person.is_visible_in_tree())
		assert_eq(person.figure, str(adventurer["class"]))
		assert_string_contains(person.tooltip_text, str(adventurer["name"]))
	var first_id := str(hall[0]["id"])
	var first := main.hall.person_for(first_id) as HallPerson
	first.pressed.emit()
	assert_true(main.option_tags.is_open(), "clicking someone opens their tags")
	assert_false(main.file_dialog.visible, "and nothing else, yet")
	(main.option_tags.find_child("OpenFile_%s" % first_id, true, false) as Button).pressed.emit()
	assert_true(main.file_dialog.visible, "File opens their file")
	assert_eq(main.file_dialog.adventurer_id, first_id)


func test_a_name_shows_under_the_pointer_and_while_their_tags_are_open() -> void:
	var hall: Array = main.sim.view()["hall"].filter(func(row: Dictionary) -> bool: return str(row["room"]) == "hall")
	# Someone out in the hall: whoever waits at the counter has a slip there.
	var person: HallPerson = null
	for row: Dictionary in hall:
		var one := main.hall.person_for(str(row["id"])) as HallPerson
		if one != null and is_equal_approx(one.art_scale, HallPerson.FAR) and one.show_tag:
			person = one
			break
	assert_not_null(person, "someone stands out in the hall")
	var tag := person.find_children("*", "Label", true, false).filter(func(label: Label) -> bool:
		return label.is_in_group("name_tags"))[0] as Label
	assert_false(tag.visible, "no name stands over anyone left alone (UX-A3)")
	person.mouse_entered.emit()
	assert_true(tag.visible, "the name shows under the pointer")
	person.mouse_exited.emit()
	assert_false(tag.visible, "and goes with it")
	person.pressed.emit()
	assert_true(main.option_tags.is_open())
	assert_true(tag.visible, "the name stays up while their tags are open")
	main.option_tags.close()
	assert_false(tag.visible, "and comes down when they close")


func test_people_keep_their_places_from_one_refresh_to_the_next() -> void:
	var before := {}
	for adventurer: Dictionary in main.sim.view()["hall"]:
		if main.hall.person_for(str(adventurer["id"])) != null:
			before[adventurer["id"]] = (main.hall.person_for(str(adventurer["id"])) as HallPerson).goal
	main.refresh()
	main.refresh()
	for id: Variant in before:
		assert_eq((main.hall.person_for(str(id)) as HallPerson).goal, before[id], "%s stays put" % id)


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
		var person := main.hall.person_for(id) as HallPerson
		assert_not_null(person, "%s is back" % id)
		assert_eq(person.goal_scale, HallPerson.NEAR, "%s is up close at the counter" % id)
	assert_eq((main.hall.person_for("a3") as HallPerson).goal_scale, HallPerson.FAR, "who stayed is out in the hall")

	debrief.pressed.emit()
	assert_true(main.debrief_dialog.is_blank(), "Debrief lays the blank sheet on the desk")
	await wait_process_frames(2)
	assert_eq(main.press_stamp("seal", main.debrief_dialog.find_child("OpenDebrief", true, false)), "done", "the seal opens the debrief")
	await wait_process_frames(2)
	assert_null(main.hall.waiting_card_for(party_id), "the bubble goes once debriefed")
	var a1 := main.hall.person_for("a1") as HallPerson
	var a2 := main.hall.person_for("a2") as HallPerson
	assert_eq(a1.goal_scale, HallPerson.NEAR, "the party step up to the talking spot")
	assert_lt(absf((a1.goal.x + a2.goal.x) / 2.0 - main.hall.TALK_X), 1.0, "side by side about it")
	(main.debrief_dialog.find_child("CloseDebrief", true, false) as BaseButton).pressed.emit()
	assert_eq(a1.goal_scale, HallPerson.FAR, "and once it is filed, the party goes back into the hall")


func test_people_sent_out_walk_out_and_free_their_name() -> void:
	var sim := H.single_quest_sim({}, [H.adventurer("a1", "Rogue", "D"), H.adventurer("a2", "Bard", "D")])
	main.use_simulation(sim)
	H.post_and_dispatch(sim, ["a1"], 30)
	main.refresh()
	assert_null(main.hall.person_for("a1"))
	assert_null(main.hall.find_child("File_a1", true, false), "the leaving figure gives up its name")
	assert_not_null(main.hall.person_for("a2"))


func test_clients_wait_at_the_counter_and_their_tags_see_them() -> void:
	var desk: Array = main.sim.view()["desk"]
	assert_gt(desk.size(), 0, "someone came in this morning")
	assert_eq(main.hall.find_children("Client_*", "", true, false).size(), desk.size(), "one figure per waiting client")
	for client: Dictionary in desk:
		var figure := main.hall.client_for(str(client["id"])) as HallPerson
		assert_not_null(figure, "%s is at the counter" % client["client_name"])
		assert_false(figure.disabled, "and can be clicked")
		assert_eq(figure.figure, Figures.townsfolk_for(str(client["id"])), "drawn as the same townsperson as on their card")
		assert_eq(figure.goal_scale, HallPerson.NEAR, "up close, at the counter")
	var quest_id := str(desk[0]["id"])
	(main.hall.client_for(quest_id) as HallPerson).pressed.emit()
	assert_true(main.option_tags.is_open(), "clicking a client opens their tags")
	(main.option_tags.find_child("SeeClient_%s" % quest_id, true, false) as Button).pressed.emit()
	assert_true(main.interview_dialog.visible, "See client sees them")
	assert_eq(main.interview_dialog.quest_id, quest_id)
	main.interview_dialog.close_dialog()
	main._on_reject(quest_id)
	assert_null(main.hall.client_for(quest_id), "a client turned away leaves the counter")
	assert_null(main.hall.find_child("Client_%s" % quest_id, true, false), "and gives up their name")


func test_clients_and_returned_parties_share_the_counter() -> void:
	var waiting := [{"id": 1, "member_ids": ["a1", "a2"]}]
	var clients := [{"id": "q1"}, {"id": "q2"}]
	var places: Dictionary = main.hall._counter_places(waiting, clients)
	var client_one := float(places[HallScene.client_key("q1")])
	var client_two := float(places[HallScene.client_key("q2")])
	assert_gt(client_one, client_two, "the first to arrive stands nearest the door, on the right")
	assert_gt(client_two, float(places["a2"]), "clients stand to the right of returned parties")
	var crowd: Array = []
	for i: int in range(12):
		crowd.append({"id": "q%d" % i})
	var squeezed: Dictionary = main.hall._counter_places(waiting, crowd)
	for key: Variant in squeezed:
		assert_between(float(squeezed[key]), HallScene.COUNTER_LEFT, HallScene.COUNTER_RIGHT, "%s fits on the counter" % key)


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
