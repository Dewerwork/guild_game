extends GutTest
## Adventurers who come to the desk asking for work, and how they take the answer.

const H := preload("res://tests/helpers.gd")

## A sim where a1 asks for work on the morning of day 2, with q1 (rated D,
## undead) and q2 (rated C, beasts) on the board.
func _sim(sheet: Dictionary = {}, asking: bool = true) -> Simulation:
	var data := H.custom_data([
		H.quest("q1", {"visible_tags": ["undead"]}),
		H.quest("q2", {"visible_tags": ["beasts"], "claimed_rank": "C", "true_rank": "C"}),
	], [H.adventurer("a1", "Druid", "D", sheet)],
		{"intake.min_slips_per_day": 2, "intake.max_slips_per_day": 2, "work_requests.max_per_day": 1})
	var sim := Simulation.new(data, 1)
	H.post(sim, "q1", "D")
	H.post(sim, "q2", "C")
	if asking:
		sim.tuning = sim.tuning.with_overrides({"work_requests.chance_percent": 100})
		sim.data.tuning = sim.tuning
	sim.end_day()
	return sim


func _choice_ids(view: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for choice: Dictionary in view["choices"]:
		out.append(str(choice["id"]))
	return out


func test_someone_in_town_comes_to_the_desk_asking_for_work() -> void:
	var sim := _sim({"voice": {"ask_work": ["Anything with animals in it?"]}})
	var requests: Array = sim.view()["requests"]
	assert_eq(requests.size(), 1)
	assert_eq(requests[0]["id"], "a1")
	var talk := sim.conversation_view(Simulation.request_key("a1"))
	assert_eq(talk["transcript"][0]["text"], "Anything with animals in it?")


func test_the_ambitious_ask_for_the_hardest_job_that_uses_their_skills() -> void:
	var sim := _sim({"temperament": {"ambition": 80}})
	var talk := sim.conversation_view(Simulation.request_key("a1"))
	assert_string_contains(str(talk["transcript"][-1]["text"]), "Test quest q2", "C-rank beasts, above their D")
	assert_true(_choice_ids(talk).has("grant"))


func test_the_unambitious_ask_for_the_easiest_job_within_their_rank() -> void:
	var sim := _sim({"temperament": {"ambition": 30}})
	var talk := sim.conversation_view(Simulation.request_key("a1"))
	assert_string_contains(str(talk["transcript"][-1]["text"]), "Test quest q1")


func test_saying_yes_hands_back_the_quest_for_the_dispatch_form() -> void:
	var sim := _sim({"temperament": {"ambition": 80}, "reactions": {"request_granted": {"morale": 4}}, "morale": 50})
	var result := sim.choose(Simulation.request_key("a1"), "grant")
	assert_true(result["ok"])
	assert_eq(result["dispatch_quest"], "q2")
	assert_true(sim.view()["requests"].is_empty())
	assert_eq(sim.find_adventurer("a1").morale, 54)
	assert_true(sim.dispatch("q2", ["a1"])["ok"], "and they can be sent")


func test_a_refusal_with_a_reason_and_without_one() -> void:
	var sheet := {"reactions": {"refused_with_reason": {"loyalty": 5}, "refused_no_reason": {"loyalty": -8}},
		"loyalty": 50, "voice": {"refused": ["Fair enough."]}}
	var kind := _sim(sheet)
	var view: Dictionary = kind.choose(Simulation.request_key("a1"), "refuse_reason")["conversation"]
	assert_eq(view["transcript"][-1]["text"], "Fair enough.")
	assert_eq(kind.find_adventurer("a1").loyalty, 55)
	var curt := _sim(sheet)
	curt.choose(Simulation.request_key("a1"), "refuse_curt")
	assert_eq(curt.find_adventurer("a1").loyalty, 42)


func test_a_request_left_unanswered_all_day_counts_as_a_curt_no() -> void:
	var sim := _sim({"reactions": {"refused_no_reason": {"loyalty": -8}}, "loyalty": 50})
	sim.tuning = sim.tuning.with_overrides({"work_requests.chance_percent": 0})
	sim.end_day()
	assert_true(sim.view()["requests"].is_empty())
	assert_eq(sim.find_adventurer("a1").loyalty, 42)
	assert_true(sim.day_log.any(func(line: String) -> bool: return line.contains("went home without one")))


func test_nobody_asks_again_until_the_cooldown_is_over() -> void:
	var sim := _sim()
	sim.choose(Simulation.request_key("a1"), "refuse_reason")
	for day: int in range(4):
		sim.end_day()
		assert_true(sim.view()["requests"].is_empty(), "day %d" % sim.calendar.day)
	sim.end_day()
	assert_eq(sim.view()["requests"].size(), 1, "back on day 7")


func test_asking_for_work_never_moves_the_main_rolls() -> void:
	var with_requests := _sim()
	var without := _sim({}, false)
	assert_eq(with_requests.rng.state, without.rng.state)
