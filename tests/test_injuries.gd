extends GutTest
## Injuries: what they cost, how long they last, and who can be sent out.

const H := preload("res://tests/helpers.gd")


func test_a_hurt_adventurer_heals_after_three_days_in_town() -> void:
	var sim := H.single_quest_sim({}, [H.adventurer("a1", "Cleric", "D")])
	var party_id := H.post_and_dispatch(sim, ["a1"], 5)
	var party := sim.find_party(party_id)
	assert_eq(party.tier["id"], "costly_success")
	var back := party.return_day
	H.end_days_until(sim, back)
	var adventurer := sim.find_adventurer("a1")
	assert_eq(adventurer.condition, Adventurer.Condition.HURT, "day %d, arrival" % back)
	H.end_days_until(sim, back + 2)
	assert_eq(adventurer.condition, Adventurer.Condition.HURT, "day %d, third day in town" % (back + 2))
	sim.end_day()
	assert_eq(adventurer.condition, Adventurer.Condition.HEALTHY, "day %d" % (back + 3))


func test_a_badly_hurt_adventurer_is_unavailable_for_seven_days_in_town() -> void:
	var sim := H.single_quest_sim({}, [H.adventurer("a1", "Cleric", "D")], {"tiers.4.death_chance_percent": 0})
	var party_id := H.post_and_dispatch(sim, ["a1"], -30)
	var party := sim.find_party(party_id)
	assert_eq(party.tier["id"], "bad_failure")
	var back := party.return_day
	H.end_days_until(sim, back)
	sim.debrief(party_id)
	var adventurer := sim.find_adventurer("a1")
	assert_eq(adventurer.condition, Adventurer.Condition.BADLY_HURT)
	assert_false(adventurer.is_available())
	H.end_days_until(sim, back + 6)
	assert_false(adventurer.is_available(), "still unavailable on the seventh day in town")
	sim.end_day()
	assert_eq(adventurer.condition, Adventurer.Condition.HEALTHY)
	assert_true(adventurer.is_available(), "available on day %d" % (back + 7))


func test_a_hurt_adventurer_can_be_sent_out_but_costs_five_fit() -> void:
	var sim := H.single_quest_sim({}, [H.adventurer("a1", "Cleric", "D")])
	H.post(sim, "q1", "D")
	var healthy := int(sim.debug_fit_preview("q1", ["a1"])["fit"])
	sim.find_adventurer("a1").injure(Adventurer.Condition.HURT, sim.tuning, "", 0, sim.knowledge)
	assert_true(sim.find_adventurer("a1").is_available())
	assert_eq(int(sim.debug_fit_preview("q1", ["a1"])["fit"]), healthy - 5)
	assert_true(H.send(sim, "q1", ["a1"])["ok"])


func test_a_badly_hurt_adventurer_cannot_be_sent_out() -> void:
	var sim := H.single_quest_sim({}, [H.adventurer("a1", "Cleric", "D")])
	H.post(sim, "q1", "D")
	sim.find_adventurer("a1").injure(Adventurer.Condition.BADLY_HURT, sim.tuning, "", 0, sim.knowledge)
	assert_false(H.send(sim, "q1", ["a1"])["ok"])
	assert_eq(sim.calendar.slots_left, 7, "a refused dispatch uses no slot")


func test_a_returned_party_waits_for_its_debrief_before_going_out_again() -> void:
	var data := H.custom_data([H.quest("q1"), H.quest("q2")], [H.adventurer("a1", "Cleric", "D")],
		{"intake.min_slips_per_day": 2, "intake.max_slips_per_day": 2})
	var sim := Simulation.new(data, 1)
	H.post(sim, "q1", "D")
	H.post(sim, "q2", "D")
	H.force_margin(sim, "q1", ["a1"], 20)
	var party_id := int(H.send(sim, "q1", ["a1"])["party_id"])
	H.end_days_until(sim, sim.find_party(party_id).return_day)
	assert_true(sim.view()["hall"][0]["waiting_debrief"])
	assert_false(H.send(sim, "q2", ["a1"])["ok"], "not before the debrief")
	sim.debrief(party_id)
	assert_true(H.send(sim, "q2", ["a1"])["ok"], "free after the debrief")


func test_deaths_are_reported_at_the_debrief_and_leave_the_roster() -> void:
	var sim := H.single_quest_sim({}, [H.adventurer("a1", "Rogue", "F"), H.adventurer("a2", "Wizard", "F")])
	var party_id := H.post_and_dispatch(sim, ["a1", "a2"], -50)
	var party := sim.find_party(party_id)
	assert_eq(party.tier["id"], "disaster")
	H.end_days_until(sim, party.return_day)
	assert_eq(sim.view()["waiting_debrief"][0]["members"].size(), 1, "one survivor walks in")
	var report: Dictionary = sim.debrief(party_id)["report"]
	assert_eq(report["deaths"].size(), 1)
	assert_string_contains(report["text"], "We lost")
	assert_eq(sim.view()["hall"].size(), 1, "the dead are off the roster")
	assert_eq(sim.week_summary(sim.calendar.week())["deaths"], 1)
	assert_eq(sim.week_summary(sim.calendar.week())["injuries"], 1)
