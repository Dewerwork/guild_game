extends GutTest
## Daily places and bookings (R3; RM-3, ECO-1, ECO-2, R3-1, R3-2, R3-5):
## each morning everyone in town goes somewhere for the day, the same on a
## replay; a request from the clerk overrides the choice; hall life seats
## only those in the hall; nobody is in the Testing Room or the Cellar
## unbooked; and bookings run out, with the other desks taking theirs.

const H := preload("res://tests/helpers.gd")
const RandomPlayer := preload("res://tools/random_player.gd")

const DAILY := {"rooms.daily_places": true}


func _month(seed_value: int) -> Simulation:
	var sim := Simulation.new(H.content_data(), seed_value)
	sim.tuning = sim.tuning.with_overrides(DAILY)
	sim.data.tuning = sim.tuning
	return sim


func _places(sim: Simulation) -> Dictionary:
	var out := {}
	for adventurer: Adventurer in sim.adventurers:
		if not adventurer.room_today.is_empty():
			out[adventurer.id] = adventurer.room_today
	return out


func test_daily_places_for_a_month_are_the_same_on_replay() -> void:
	var sim := _month(5)
	var player := RandomPlayer.new(5)
	var seen: Array[Dictionary] = []
	for day: int in range(12):
		seen.append(_places(sim))
		player.play_day(sim)
	var replay := _month(5)
	var days := 0
	for action: Dictionary in sim.action_log:
		if action["action"] == "end_day":
			days += 1
		replay.apply_action(action)
	assert_eq(JSON.stringify(replay.snapshot()), JSON.stringify(sim.snapshot()), "the month replays")
	var rooms := {}
	for places: Dictionary in seen:
		for room: Variant in places.values():
			rooms[room] = true
	assert_true(rooms.has("hall") and rooms.has("yard") and rooms.has("magic"), "people go to every room: %s" % str(rooms.keys()))


func test_the_choice_draws_nothing_from_the_main_generator() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D"), H.adventurer("a2", "Wizard", "D")], DAILY)
	var state := sim.rng.state
	sim._choose_rooms()
	assert_eq(sim.rng.state, state)


func test_a_bed_is_the_infirmary_and_with_the_flag_off_everyone_else_is_in_the_hall() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D"), H.adventurer("a2", "Wizard", "D")])
	sim.find_adventurer("a2").in_bed = true
	sim._choose_rooms()
	assert_eq(sim.find_adventurer("a1").room_today, "hall", "rooms.daily_places off")
	assert_eq(sim.room_of(sim.find_adventurer("a2")), "infirmary")
	var people: Array = sim.rooms_view()["infirmary"]["people"]
	assert_eq(people.size(), 1)
	assert_eq(people[0]["doing"], "in bed")


func test_casters_lean_to_the_magic_room_and_fighters_to_the_yard() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("f", "Fighter", "D"), H.adventurer("w", "Wizard", "D")])
	var fighter := sim.find_adventurer("f")
	var wizard := sim.find_adventurer("w")
	var tuning := sim.tuning
	assert_gt(int(Rooms.day_weights(fighter, tuning)["yard"]), int(Rooms.day_weights(wizard, tuning)["yard"]))
	assert_gt(int(Rooms.day_weights(wizard, tuning)["magic"]), int(Rooms.day_weights(fighter, tuning)["magic"]))


func test_a_request_from_the_clerk_overrides_the_choice() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Wizard", "D")], DAILY.merged({"requests.follow_base": 100}))
	sim._choose_rooms()
	sim.find_adventurer("a1").room_today = "magic"
	assert_true(sim.send_to_room("a1", "yard", "day", "")["ok"])
	assert_eq(sim.find_adventurer("a1").room_today, "yard", "sent, they spend the day there")
	assert_eq(sim.room_of(sim.find_adventurer("a1")), "yard")


func test_hall_life_seats_only_those_in_the_hall() -> void:
	var sim := _month(8)
	var player := RandomPlayer.new(8)
	for day: int in range(10):
		for table: Array in sim.hall_tables:
			for id: Variant in table:
				assert_eq(sim.find_adventurer(str(id)).room_today, "hall", "%s sits in the hall on day %d" % [id, day])
		player.play_day(sim)


func test_nobody_is_in_the_testing_room_or_the_cellar_unbooked() -> void:
	var sim := _month(13)
	var player := RandomPlayer.new(13)
	sim.tuning = sim.tuning.with_overrides({"rooms.testing.bookings_per_day": 99, "rooms.yard.bookings_per_day": 99})
	sim.data.tuning = sim.tuning
	var in_exams := 0
	for day: int in range(20):
		# Someone free sits an exam now and then, so the exam rooms are used.
		if day % 3 == 0:
			for adventurer: Adventurer in sim.adventurers:
				if adventurer.is_offered() and sim.order_exam(adventurer.id, ["F", "E", "D"][day % 3 if day % 3 < 3 else 0])["ok"]:
					break
		for adventurer: Adventurer in sim.adventurers:
			var room := sim.room_of(adventurer) if adventurer.is_in_town() else ""
			if room == "testing" or room == "cellar":
				in_exams += 1
				assert_false(sim._exam_room_of(adventurer.id).is_empty(), "%s is in %s with an exam" % [adventurer.id, room])
		player.play_day(sim)
	assert_gt(in_exams, 0, "someone was in an exam room")


func test_bookings_run_out_and_the_other_desks_take_theirs() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D"), H.adventurer("a2", "Cleric", "D"),
		H.adventurer("a3", "Rogue", "D")], {"rooms.testing.bookings_per_day": 2, "desks.bookings_per_day": [1, 1]})
	sim._open_bookings()
	assert_eq(sim.bookings_left("testing"), 1, "the other desks took one")
	assert_eq(sim.bookings_left("cellar"), 1, "the Cellar's bookings are the Testing Room's")
	assert_true(sim.order_exam("a1", "F")["ok"])
	assert_eq(sim.bookings_left("testing"), 0)
	var slots := sim.calendar.slots_left
	var full := sim.order_exam("a2", "F")
	assert_false(full["ok"])
	assert_eq(full["error"], Simulation.BOOKED)
	assert_eq(sim.calendar.slots_left, slots, "refused before the slot is spent")
	assert_true(sim.order_exam("a3", "D")["ok"], "the yard has its own bookings")


func test_the_e_exam_is_held_in_the_cellar() -> void:
	assert_eq(str(H.content_data().exam_for_rank("E")["room"]), "cellar", "R3-3")
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "F")])
	assert_true(sim.order_exam("a1", "E")["ok"])
	assert_eq(sim.room_of(sim.find_adventurer("a1")), "cellar")
	var cellar: Dictionary = sim.rooms_view()["cellar"]
	assert_eq(cellar["people"].size(), 1)
	assert_eq(cellar["door"]["text"], "Exam in progress")
	assert_eq(str(cellar["staff"].get("id", "")), "hugh_tallis", "Hugh comes down for it")
