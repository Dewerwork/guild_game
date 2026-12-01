extends GutTest
## The clerk's living costs (L7; OWN-5, L7-1, L7-2): rent and food, due on
## the last day of each week; paid early at the strongbox, or taken from the
## purse at the end of the due day; what the purse cannot cover is owed as
## arrears, with a notice. Free, recorded, and off in the tests' fixture.

const H := preload("res://tests/helpers.gd")

const ON := {"living.enabled": true}


func _sim(overrides: Dictionary = {}) -> Simulation:
	var all := ON.duplicate()
	all.merge(overrides, true)
	return H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D")], all)


func _to_week_end(sim: Simulation) -> void:
	var week := sim.calendar.week()
	while sim.calendar.week() == week and not sim.campaign_over:
		sim.end_day()


func test_rent_and_food_are_due_on_the_weeks_last_day() -> void:
	var sim := _sim()
	var living: Dictionary = sim.view()["living"]
	assert_eq(int(living["due"]), 10, "6 rent and 4 food")
	assert_eq(int(living["due_day"]), 7)
	assert_false(bool(living["paid"]))
	assert_eq(int(living["arrears"]), 0)
	sim.end_day()
	assert_eq(int(sim.view()["living"]["due_day"]), 7, "the same week")


func test_paying_early_is_free_and_the_week_is_not_charged_again() -> void:
	var sim := _sim()
	sim.money.purse = 50
	var slots := sim.calendar.slots_left
	var out := sim.pay_living()
	assert_true(out["ok"], str(out))
	assert_eq(sim.money.purse, 40)
	assert_eq(sim.calendar.slots_left, slots, "free")
	assert_eq(int(sim.view()["living"]["due"]), 0)
	assert_false(sim.pay_living()["ok"], "nothing more is due")
	_to_week_end(sim)
	assert_eq(sim.money.purse, 40, "not charged again at the week's end")
	assert_eq(int(sim.view()["living"]["due"]), 10, "next week's is due")


func test_an_unpaid_week_is_taken_from_the_purse_at_its_end() -> void:
	var sim := _sim()
	sim.money.purse = 25
	_to_week_end(sim)
	assert_eq(sim.money.purse, 15)
	assert_eq(sim.arrears, 0)
	assert_false(sim.take_notices().any(func(notice: Dictionary) -> bool: return notice["type"] == "arrears"))


func test_what_the_purse_cannot_cover_is_owed_with_a_notice() -> void:
	var sim := _sim()
	sim.money.purse = 4
	_to_week_end(sim)
	assert_eq(sim.money.purse, 0, "the purse goes to nothing")
	assert_eq(sim.arrears, 6)
	var notices := sim.take_notices().filter(func(notice: Dictionary) -> bool: return notice["type"] == "arrears")
	assert_eq(notices.size(), 1)
	assert_eq(int(notices[0]["arrears"]), 6)
	assert_eq(int(sim.view()["living"]["due"]), 16, "arrears and this week's")
	assert_false(sim.pay_living()["ok"], "refused when the purse is short")
	sim.money.purse = 20
	assert_true(sim.pay_living()["ok"])
	assert_eq(sim.money.purse, 4)
	assert_eq(sim.arrears, 0)


func test_nothing_is_owed_while_it_is_off() -> void:
	var sim := _sim({"living.enabled": false})
	sim.money.purse = 30
	_to_week_end(sim)
	assert_eq(sim.money.purse, 30)
	assert_eq(int(sim.view()["living"]["due"]), 0)
	assert_false(sim.pay_living()["ok"])


func test_a_replay_pays_just_the_same() -> void:
	var sim := _sim()
	sim.money.purse = 12
	sim.pay_living()
	_to_week_end(sim)
	_to_week_end(sim)
	var replay := _sim()
	replay.money.purse = 12
	for action: Dictionary in sim.action_log:
		replay.apply_action(action)
	assert_eq(JSON.stringify(replay.snapshot()), JSON.stringify(sim.snapshot()))
