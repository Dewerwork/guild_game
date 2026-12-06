extends GutTest
## Looking in on a room (R3; WAT-1, WAT-4, HAL-7): free and recorded; what
## is seen is true of the person and never a band; the same words all day;
## it goes into their file; each room's mornings looked in on are counted;
## and the rooms view shows what anyone walking in would see, its doors
## included.

const H := preload("res://tests/helpers.gd")


func _sim(sheet: Dictionary = {}) -> Simulation:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D", sheet), H.adventurer("a2", "Wizard", "D")])
	sim.find_adventurer("a1").room_today = "yard"
	sim.find_adventurer("a2").room_today = "magic"
	return sim


func test_looking_in_is_free_and_recorded() -> void:
	var sim := _sim()
	var slots := sim.calendar.slots_left
	var result := sim.look_in("training_yard")
	assert_true(result["ok"])
	assert_eq(result["room"], "yard")
	assert_eq(sim.calendar.slots_left, slots)
	assert_eq(sim.action_log.back()["action"], "look_in")
	assert_eq(result["seen"].size(), 1)
	assert_eq(result["seen"][0]["id"], "a1")


func test_what_is_seen_is_true_and_never_a_band() -> void:
	var strong := _sim({"attributes": {"strength": 18}})
	var words := str(strong.look_in("yard")["seen"][0]["words"])
	assert_string_contains(words, "lifted the heaviest stone")
	var tired := _sim()
	tired.find_adventurer("a1").fatigue = 90
	assert_string_contains(str(tired.look_in("yard")["seen"][0]["words"]), "get their breath")
	var bright := _sim()
	bright.find_adventurer("a2").attributes["intelligence"] = 18
	assert_string_contains(str(bright.look_in("magic")["seen"][0]["words"]), "finished a primer")
	var bands := RegEx.create_from_string("\\d|rank|band|pass|fail")
	for sim: Simulation in [strong, tired, bright]:
		for room: String in ["yard", "magic"]:
			for row: Dictionary in sim.look_in(room)["seen"]:
				assert_null(bands.search(str(row["words"]).to_lower()), "no band in: %s" % row["words"])


func test_the_same_words_all_day_and_they_reach_the_file() -> void:
	var sim := _sim()
	var first := str(sim.look_in("yard")["seen"][0]["words"])
	assert_eq(str(sim.look_in("yard")["seen"][0]["words"]), first)
	var seen: Array = sim.adventurer_view(sim.find_adventurer("a1"))["seen"]
	assert_eq(seen.size(), 1, "written once")
	assert_eq(seen[0]["words"], first)
	assert_eq(seen[0]["room"], "yard")
	assert_eq(str(sim.rooms_view()["yard"]["people"][0]["seen"]), first, "and in the rooms view")


func test_each_rooms_mornings_looked_in_on_are_counted() -> void:
	var sim := _sim()
	sim.look_in("infirmary")
	sim.look_in("infirmary")
	assert_eq(int(sim.room_looks["infirmary"]), 1, "once a morning")
	sim.end_day()
	sim.look_in("infirmary")
	assert_eq(int(sim.room_looks["infirmary"]), 2)
	assert_false(sim.look_in("hall")["ok"], "the hall is not a room to look in on")


func test_the_rooms_view_shows_people_staff_and_doors() -> void:
	var sim := _sim()
	var rooms := sim.rooms_view()
	assert_eq(rooms["yard"]["people"][0]["id"], "a1")
	assert_ne(str(rooms["yard"]["people"][0]["doing"]), "")
	assert_eq(str(rooms["yard"]["staff"]["id"]), "jory_brask")
	assert_eq(str(rooms["magic"]["staff"]["id"]), "mirabel_lune")
	assert_eq(str(rooms["infirmary"]["staff"]["id"]), "margery_thole")
	assert_eq(rooms["yard"]["door"]["text"], "Sounds from the yard")
	assert_true(rooms["infirmary"]["door"].is_empty(), "no lamp with every bed free")
	sim.find_adventurer("a2").in_bed = true
	sim.beds.append("a2")
	assert_eq(sim.rooms_view()["infirmary"]["door"]["text"], "A lamp is lit outside")
	assert_true(sim.rooms_view()["testing"]["door"].is_empty(), "no exam, no board")
	assert_true(sim.view().has("rooms"))
