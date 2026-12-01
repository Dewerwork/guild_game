extends GutTest
## Fixtures for the rooms (R3; RM-7, R3-7): bought with the seal and paid
## from the desk budget; refused when the budget is short or the guild has
## it already; and each effect applied once its phase exists. Two more beds
## and the Long March route's extra booking work now; the rest wait.

const H := preload("res://tests/helpers.gd")


func _sim() -> Simulation:
	return H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D")])


func test_buying_a_fixture_pays_for_it_and_spends_a_slot() -> void:
	var sim := _sim()
	var budget := sim.money.desk_budget
	var slots := sim.calendar.slots_left
	var beds := int(sim.infirmary_view()["bed_count"])
	assert_true(sim.buy_fixture("two_more_beds")["ok"])
	assert_eq(sim.money.desk_budget, budget - 60)
	assert_eq(sim.calendar.slots_left, slots - sim.tuning.get_int("slot_costs.buy_fixture"))
	assert_eq(int(sim.infirmary_view()["bed_count"]), beds + 2, "two more beds")
	assert_false(sim.buy_fixture("two_more_beds")["ok"], "the guild has them already")


func test_a_fixture_the_budget_cannot_cover_is_refused() -> void:
	var sim := _sim()
	sim.money.desk_budget = 30
	var slots := sim.calendar.slots_left
	var result := sim.buy_fixture("scrying_mirror")
	assert_false(result["ok"])
	assert_string_contains(str(result["error"]), "cannot cover")
	assert_eq(sim.calendar.slots_left, slots)
	assert_eq(sim.money.desk_budget, 30)
	assert_false(sim.buy_fixture("a_gilded_throne")["ok"])


func test_the_long_march_route_adds_a_yard_booking() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D")], {"rooms.yard.bookings_per_day": 2})
	sim._open_bookings()
	var before := sim.bookings_left("yard")
	sim.buy_fixture("long_march_route")
	assert_eq(sim.bookings_left("yard"), before + 1)


func test_fixtures_for_later_phases_say_they_wait() -> void:
	var sim := _sim()
	var by_id := {}
	for row: Dictionary in sim.fixtures_view():
		by_id[row["id"]] = row
	assert_eq(by_id.size(), 5, "the starting list (R3-7)")
	assert_true(by_id["two_more_beds"]["works"])
	assert_true(by_id["long_march_route"]["works"], "its booking works now")
	assert_true(by_id["oral_table"]["works"], "Hugh's skill at the Oral and the Panel, from R4")
	for later: String in ["scrying_mirror", "new_chalk_lines"]:
		assert_false(by_id[later]["works"], "%s waits for %s" % [later, by_id[later]["phase"]])
	sim.buy_fixture("new_chalk_lines")
	assert_true(sim.fixtures_bought.has("new_chalk_lines"), "bought now, working later")


func test_a_replay_buys_just_the_same() -> void:
	var sim := _sim()
	sim.buy_fixture("two_more_beds")
	sim.end_day()
	var replay := _sim()
	for action: Dictionary in sim.action_log:
		replay.apply_action(action)
	assert_eq(JSON.stringify(replay.snapshot()), JSON.stringify(sim.snapshot()))
