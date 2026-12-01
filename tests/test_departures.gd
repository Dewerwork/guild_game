extends GutTest
## Loyalty and spirits with consequences: refusing a job, leaving the guild,
## and the courier that carries pay home.

const H := preload("res://tests/helpers.gd")

const REFUSALS := {"refusal.morale_at": 20, "refusal.dread_morale_at": 45, "refusal.rank_gap": 2, "refusal.brave_at": 50}


func _refusing(sheet: Dictionary, quest_fields: Dictionary = {}) -> Simulation:
	return H.single_quest_sim(quest_fields, [H.adventurer("a1", "Cleric", "D", sheet)], REFUSALS)


func test_someone_in_low_spirits_refuses_any_job_for_free() -> void:
	var sim := _refusing({"morale": 15, "voice": {"wont_go": ["Not today."]}})
	H.post_and_pin(sim, "q1", "D")
	var slots := sim.calendar.slots_left
	var result := sim.dispatch("q1", ["a1"])
	assert_false(result["ok"])
	assert_eq(result["error"], "Adventurer a1 won't go: “Not today.”")
	assert_eq(result["refused_by"], "a1")
	assert_eq(sim.calendar.slots_left, slots, "a refusal uses no time slot")
	assert_true(sim.board.has("q1"), "the quest stays on the board")


func test_a_dread_is_refused_only_when_spirits_are_low_enough() -> void:
	var low := _refusing({"morale": 40, "dreads": ["undead"]})
	H.post(low, "q1", "D")
	assert_false(low.dispatch("q1", ["a1"])["ok"])
	var steady := _refusing({"morale": 60, "dreads": ["undead"]})
	H.post(steady, "q1", "D")
	assert_true(steady.dispatch("q1", ["a1"])["ok"])


func test_a_job_far_above_their_rank_is_refused_unless_they_are_brave() -> void:
	var timid := _refusing({"temperament": {"courage": 30}}, {"claimed_rank": "B", "true_rank": "B"})
	H.post(timid, "q1", "B")
	assert_false(timid.dispatch("q1", ["a1"])["ok"], "B is two above D")
	var brave := _refusing({"temperament": {"courage": 80}}, {"claimed_rank": "B", "true_rank": "B"})
	H.post(brave, "q1", "B")
	assert_true(brave.dispatch("q1", ["a1"])["ok"])


func test_someone_who_never_refuses_always_goes() -> void:
	var sim := _refusing({"morale": 5, "never_refuses": true, "dreads": ["undead"]})
	H.post(sim, "q1", "D")
	assert_true(sim.dispatch("q1", ["a1"])["ok"])


func test_tamsin_never_refuses() -> void:
	var data := GameData.load_default()
	var tamsin := Adventurer.from_def(data.adventurer_def("tamsin_ferrow"), data)
	assert_true(bool(tamsin.sheet["never_refuses"]))


func test_someone_whose_loyalty_runs_out_leaves_at_the_end_of_the_week() -> void:
	var sim := H.single_quest_sim({}, [H.adventurer("a1", "Cleric", "D", {"loyalty": 10}), H.adventurer("a2", "Cleric", "D")],
		{"loyalty.leave_at": 15})
	H.end_days(sim, 6)
	assert_true(sim.find_adventurer("a1").on_roster, "still here before the week ends")
	sim.end_day()
	var adventurer := sim.find_adventurer("a1")
	assert_false(adventurer.on_roster)
	assert_eq(adventurer.place, Adventurer.Place.LEFT)
	assert_true(sim.find_adventurer("a2").on_roster)
	assert_eq(sim.week_summary(1)["departures"], 1)
	var departures := sim.take_notices().filter(func(n: Dictionary) -> bool: return n["type"] == "departure")
	assert_eq(departures.size(), 1)
	assert_eq(departures[0]["name"], "Adventurer a1")
	assert_eq(departures[0]["reason"], "loyalty")


func test_someone_away_on_a_quest_does_not_leave_until_they_are_back() -> void:
	var sim := H.single_quest_sim({"distance_days": 4}, [H.adventurer("a1", "Cleric", "D", {"loyalty": 10})], {"loyalty.leave_at": 15})
	H.post_and_dispatch(sim, ["a1"], 20)
	H.end_days(sim, 7)
	assert_true(sim.find_adventurer("a1").on_roster)


func test_someone_who_stayed_for_another_leaves_when_they_go() -> void:
	var sim := H.single_quest_sim({}, [
		H.adventurer("linna", "Wizard", "E", {"leaves_with": "ivo", "loyalty": 90}),
		H.applicant("ivo", "Rogue", "F", 1),
	])
	sim.turn_away_applicant("ivo")
	H.end_days(sim, 7)
	var linna := sim.find_adventurer("linna")
	assert_false(linna.on_roster, "she goes, whatever her loyalty")
	var departures := sim.take_notices().filter(func(n: Dictionary) -> bool: return n["type"] == "departure")
	assert_eq(departures[0]["reason"], "follows")
	assert_eq(departures[0]["follows"], "Adventurer ivo")


func test_someone_still_applying_is_not_gone() -> void:
	var sim := H.single_quest_sim({}, [
		H.adventurer("linna", "Wizard", "E", {"leaves_with": "ivo"}),
		H.applicant("ivo", "Rogue", "F", 20),
	])
	H.end_days(sim, 7)
	assert_true(sim.find_adventurer("linna").on_roster)


func test_the_guild_carries_pay_home_once_a_month_for_a_fee() -> void:
	var sheet := {"fund": {"id": "mill_fund"}, "reactions": {"sent_money_home_safely": {"loyalty": 8}}, "loyalty": 50}
	var sim := H.single_quest_sim({}, [H.adventurer("a1", "Fighter", "D", sheet)], {"calendar.months_in_campaign": 2})
	var key := Simulation.chat_key("a1")
	sim.talk("a1")
	var choices: Array = sim.conversation_view(key)["choices"].map(func(c: Dictionary) -> String: return c["id"])
	assert_false(choices.has("carry_pay"), "nothing earned yet")
	var party_id := H.post_and_dispatch(sim, ["a1"], 20)
	H.end_days_until(sim, 4)
	sim.debrief(party_id)
	sim.talk("a1")
	var budget := sim.money.desk_budget
	assert_true(sim.choose(key, "carry_pay")["ok"])
	assert_eq(sim.money.desk_budget, budget - 5)
	assert_eq(sim.find_adventurer("a1").loyalty, 58)
	sim.talk("a1")
	choices = sim.conversation_view(key)["choices"].map(func(c: Dictionary) -> String: return c["id"])
	assert_false(choices.has("carry_pay"), "once a month")
	H.end_days_until(sim, 29)
	sim.talk("a1")
	choices = sim.conversation_view(key)["choices"].map(func(c: Dictionary) -> String: return c["id"])
	assert_true(choices.has("carry_pay"), "again next month")
