extends GutTest
## The candle guard (onboarding brief 6.5): on days 2 to 7 there is always
## at least as much stamped work on offer as there are candles left, even
## for a clerk who turns everything away; the fallbacks lean from the
## counter to the hall as the week goes on; and the guard draws on its own
## generator, so the simulation's rolls never move.

const O := preload("res://tests/onboarding_helpers.gd")
const H := preload("res://tests/helpers.gd")


## Turns one waiting thing away, whatever is first: a client, an applicant,
## someone asking at the desk, a tradesperson.
func _refuse_one(sim: Simulation) -> void:
	for quest_id: String in sim.intake.duplicate():
		sim.reject_quest(quest_id)
		return
	for adventurer_id: String in sim.applicants.duplicate():
		sim.turn_away_applicant(adventurer_id)
		return
	for adventurer_id: String in sim.requests.duplicate():
		var key := Simulation.request_key(adventurer_id)
		var view := sim.conversation_view(key)
		if view.is_empty() or view["ended"]:
			continue
		for choice: Dictionary in view["choices"]:
			if str(choice["id"]).begins_with("refuse"):
				sim.choose(key, str(choice["id"]))
				return
	for trader: Dictionary in sim.view()["traders"]:
		sim.send_trader_away(str(trader["id"]))
		return


## A week in which the clerk turns one thing away at every candle and burns
## the candle on nothing. Returns the open work and candles left at each
## slot, by day.
func _refusing_week(sim: Simulation) -> Dictionary:
	var ob := O.ob(sim)
	var seen := {}
	for day: int in range(1, 9):
		var slots: Array = []
		for slot: int in range(sim.calendar.slots_per_day):
			_refuse_one(sim)
			slots.append([ob.open_work() if ob.active else -1, sim.calendar.slots_left])
			sim.calendar.spend(1)
			if ob.active:
				ob.settle()
		seen[day] = slots
		sim.end_day()
	return seen


func _fallbacks_on(sim: Simulation, day: int) -> Array:
	return O.ob(sim).guard_log.filter(func(entry: Dictionary) -> bool: return int(entry["day"]) == day)


func test_a_clerk_who_refuses_everything_still_has_work_for_every_candle() -> void:
	var sim := O.tutorial()
	var seen := _refusing_week(sim)
	for day: int in range(2, 8):
		for pair: Array in seen[day]:
			assert_gte(int(pair[0]), int(pair[1]), "day %d: %d things to stamp with %d candles left" % [day, pair[0], pair[1]])
	assert_gt(O.ob(sim).guard_log.size(), 0, "the guard had to bring something in")
	assert_eq(_fallbacks_on(sim, 1).size(), 0, "none on day 1")
	assert_eq(_fallbacks_on(sim, 8).size(), 0, "none on day 8")
	for entry: Dictionary in O.ob(sim).guard_log:
		assert_true(entry["came"], "%s came in" % entry["id"])
	assert_eq(O.dead(sim), 0)


func test_the_guard_keeps_to_its_days() -> void:
	var sim := O.tutorial()
	var ob := O.ob(sim)
	assert_false(ob.guard_runs(), "not on day 1")
	# Day 1 has less work than candles, and nothing is brought in for it.
	assert_lt(ob.open_work(), sim.calendar.slots_left)
	ob.guard()
	assert_eq(ob.guard_log.size(), 0)
	for day: int in range(2, 8):
		sim.end_day()
		assert_eq(sim.calendar.day, day)
		assert_true(ob.guard_runs(), "day %d" % day)
		assert_gte(ob.open_work(), sim.calendar.slots_left, "day %d opens with work for every candle" % day)
	sim.end_day()
	assert_false(ob.guard_runs(), "not on day 8")
	var before := ob.guard_log.size()
	ob.guard()
	assert_eq(ob.guard_log.size(), before)


func test_everything_the_guard_adds_is_in_the_day_book() -> void:
	var sim := O.tutorial()
	H.end_days(sim, 1)
	var ob := O.ob(sim)
	# Clear the counter so the guard has to act, and read the day book.
	var lines_before := sim.day_log.size()
	for i: int in range(6):
		_refuse_one(sim)
	var brought := _fallbacks_on(sim, 2)
	assert_gt(brought.size(), 0)
	assert_gte(sim.day_log.size(), lines_before + brought.size(), "each arrival is written down")
	for entry: Dictionary in brought:
		var record := {}
		for each: Dictionary in ob.content()["fallbacks"]:
			if each["id"] == entry["id"]:
				record = each
		assert_has(Onboarding.FALLBACK_KINDS, str(record["kind"]))
		assert_has(Onboarding.BRINGS, str(record["brings"]))


func test_fallbacks_lean_to_the_counter_early_and_the_hall_late() -> void:
	# With the lean at its full, every fallback before the day the lean turns
	# is from the counter while the counter has one, and from the hall after.
	var sim := O.tutorial(O.SEED, {"onboarding.hall_lean_percent": 100})
	_refusing_week(sim)
	var from_day := sim.tuning.get_int("onboarding.hall_lean_from_day")
	var early := O.ob(sim).guard_log.filter(func(entry: Dictionary) -> bool: return int(entry["day"]) < from_day)
	var late := O.ob(sim).guard_log.filter(func(entry: Dictionary) -> bool: return int(entry["day"]) >= from_day)
	assert_gt(early.size(), 0)
	assert_gt(late.size(), 0)
	assert_eq(str(early[0]["kind"]), "counter", "the first of the week is from the counter")
	for day: int in range(from_day, 8):
		var today := _fallbacks_on(sim, day)
		if not today.is_empty():
			assert_eq(str(today[0]["kind"]), "hall", "day %d's first is from the hall" % day)
	# And at the game's own lean, more of the late ones are from the hall
	# than of the early ones.
	var real := O.tutorial()
	_refusing_week(real)
	var share := func(entries: Array) -> float:
		var hall := entries.filter(func(entry: Dictionary) -> bool: return entry["kind"] == "hall").size()
		return float(hall) / maxf(1.0, float(entries.size()))
	var log := O.ob(real).guard_log
	assert_gt(share.call(log.filter(func(entry: Dictionary) -> bool: return int(entry["day"]) >= from_day)),
		share.call(log.filter(func(entry: Dictionary) -> bool: return int(entry["day"]) < from_day)))


func test_the_guards_draws_do_not_move_the_simulations_rolls() -> void:
	var one := O.tutorial()
	var other := O.tutorial()
	O.ob(other).guard_salt = "another generator"
	_refusing_week(one)
	_refusing_week(other)
	assert_ne(JSON.stringify(O.ob(one).guard_log), JSON.stringify(O.ob(other).guard_log), "the two guards drew differently")
	assert_eq(one.rng.state, other.rng.state, "and the simulation's generator is where it was")
	assert_eq(one.rng.randi_range(1, 100), other.rng.randi_range(1, 100))
	# Nor does a week with the guard differ in its rolls from one without it.
	var unguarded := O.tutorial(O.SEED, {"onboarding.guard_from_day": 99})
	_refusing_week(unguarded)
	assert_eq(O.ob(unguarded).guard_log.size(), 0)
	var fresh := O.tutorial()
	_refusing_week(fresh)
	assert_eq(fresh.rng.state, unguarded.rng.state)


func test_an_unwell_fallback_has_something_real_behind_it() -> void:
	var sim := O.tutorial()
	H.end_days(sim, 1)
	var ob := O.ob(sim)
	var record := {}
	for each: Dictionary in ob.content()["fallbacks"]:
		if str(each.get("request", "")) == "unwell":
			record = each
	assert_false(record.is_empty())
	var draw := RandomNumberGenerator.new()
	draw.seed = 5
	assert_true(ob._run_fallback(record, draw))
	var asker := sim.find_adventurer(sim.requests.back())
	assert_eq(str(sim.request_kinds[asker.id]), "unwell")
	assert_eq(asker.conditions.size(), 1, "a mild condition, for the Infirmary to find")
	assert_true(asker.conditions[0]["hidden"])
	assert_lte(int(asker.conditions[0]["severity"]), 2)
