extends GutTest
## The Magic Room's wards (R7; MAG-4, MAG-5, R7-2 to R7-4): each week they
## cost wards.weekly_cost, the desk paying its share and Mirabel the rest from
## her purse; her purse runs dry around month 6 and the wards lapse; lapsed,
## accidents are twice as likely and can kill; the new chalk lines halve
## them; the desk's share is set at her ledger.

const H := preload("res://tests/helpers.gd")

const ON := {"magic.enabled": true, "requests.follow_base": 100, "calendar.months_in_campaign": 7}


func _sim(overrides: Dictionary = {}) -> Simulation:
	var all := ON.duplicate()
	all.merge(overrides, true)
	return H.quiet_sim({}, [H.adventurer("a1", "Wizard", "D")], all)


func _to_week_end(sim: Simulation) -> void:
	var week := sim.calendar.week()
	while sim.calendar.week() == week and not sim.campaign_over:
		sim.end_day()


func test_each_week_the_desk_pays_its_share_and_mirabel_the_rest() -> void:
	var sim := _sim()
	var budget := sim.money.desk_budget
	_to_week_end(sim)
	assert_eq(budget - sim.money.desk_budget, 10, "wards.desk_share")
	assert_eq(sim.warden_purse, 230, "Mirabel's ten from her 240")
	assert_eq(sim.ward_state, "held")
	var ledger: Array = sim.wards_view()["ledger"]
	assert_eq(ledger.back(), {"week": 1, "desk": 10, "warden": 10, "held": true})
	assert_eq(str(sim.wards_view()["chalk"]), "worn", "held, but on her money")


func test_her_purse_runs_dry_around_month_six() -> void:
	var sim := _sim()
	var lapsed_week := 0
	while not sim.campaign_over and lapsed_week == 0:
		sim.end_day()
		if sim.ward_state == "lapsed":
			lapsed_week = sim.calendar.week()
	assert_eq(sim.calendar.month_of_week(lapsed_week), 6, "R7-2: week %d" % lapsed_week)
	assert_eq(sim.warden_purse, 0)
	assert_eq(str(sim.wards_view()["chalk"]), "broken")


func test_paying_in_full_keeps_the_wards_and_pleases_her() -> void:
	var sim := _sim()
	var mirabel: Staff = sim.staff["mirabel_lune"]
	var loyalty := mirabel.loyalty
	assert_true(sim.set_ward_share(20)["ok"])
	assert_eq(sim.calendar.slots_left, sim.tuning.get_int("calendar.slots_per_day"), "free (R7-4)")
	_to_week_end(sim)
	assert_eq(sim.warden_purse, 240, "she pays nothing")
	assert_eq(str(sim.wards_view()["chalk"]), "fresh")
	assert_gt(mirabel.loyalty, loyalty, "the desk paying in full")
	assert_eq(int(sim.set_ward_share(99)["share"]), 20, "no more than the wards cost")


func test_lapsed_wards_make_accidents_twice_as_likely_and_deadly() -> void:
	var sim := _sim()
	assert_eq(sim._accident_percent(), 5.0)
	sim.ward_state = "lapsed"
	assert_eq(sim._accident_percent(), 10.0, "doubled (MAG-5)")
	var deadly := _sim({"wards.accident_percent": 100, "wards.lapsed_death_percent": 100})
	deadly.ward_state = "lapsed"
	var out := deadly.send_to_room("a1", "magic", "reading", "circle")
	var run := deadly.find_run(int(out["run"]["id"]))
	while run.is_open():
		deadly.test_move(run.id, "hold")
	assert_false(deadly.find_adventurer("a1").alive, "an accident can kill when the wards are down")
	var held := _sim({"wards.accident_percent": 100, "wards.lapsed_death_percent": 100})
	var safe := held.find_run(int(held.send_to_room("a1", "magic", "reading", "font")["run"]["id"]))
	held.test_move(safe.id, "hold")
	assert_true(held.find_adventurer("a1").alive, "with the wards held, burns, never a death")
	assert_true(held.find_adventurer("a1").conditions.any(func(cond: Dictionary) -> bool: return cond["id"] == "wild_magic_burns"))


func test_the_new_chalk_lines_halve_the_chance() -> void:
	var sim := _sim()
	assert_true(sim.buy_fixture("new_chalk_lines")["ok"])
	assert_eq(sim._accident_percent(), 2.5)


func test_an_accident_in_month_six_unless_you_pay_for_the_chalk() -> void:
	# Unpaid, the wards lapse in month six and accidents double; paid, not.
	var unpaid := _sim()
	var paid := _sim()
	paid.money.desk_budget = 5000
	paid.set_ward_share(20)
	while unpaid.ward_state != "lapsed" and not unpaid.campaign_over:
		unpaid.end_day()
	assert_eq(unpaid.calendar.month(), 6, "R7-3")
	H.end_days_until(paid, unpaid.calendar.day)
	assert_eq(paid.ward_state, "held")
	assert_almost_eq(unpaid._accident_percent(), paid._accident_percent() * 2.0, 0.01)


func test_wards_cost_nothing_while_the_magic_room_is_off() -> void:
	var sim := _sim({"magic.enabled": false})
	var budget := sim.money.desk_budget
	_to_week_end(sim)
	assert_eq(sim.money.desk_budget, budget)
	assert_true(sim.ward_ledger.is_empty())
