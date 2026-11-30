extends GutTest
## Rank exams in the guild: rounds, margins and bands, pushes, danger, calling
## it, the proctors' rules, authority, waiting, re-examination, death, and
## requests to sit one.

const H := preload("res://tests/helpers.gd")

## Every round won, or every round lost, with no harm unless a test adds it.
const WIN := {"exams.base": 1000, "exams.chance_max": 100}
const LOSE := {"exams.base": -1000, "exams.chance_min": 0,
	"exams.harm_guild": [[0, 0, 0], [0, 0, 0], [0, 0, 0], [0, 0, 0]]}


func _sim(people: Array, overrides: Dictionary = {}) -> Simulation:
	var all := {"requests.follow_base": 100}
	all.merge(overrides, true)
	return H.quiet_sim({}, people, all)


static func play_out(sim: Simulation, run_id: int, move: String = "hold") -> Dictionary:
	var result := {}
	for i: int in range(30):
		if not sim.find_run(run_id).is_open():
			break
		result = sim.test_move(run_id, move)
	return result


func test_a_clear_pass_on_the_mark_certifies_f() -> void:
	var sim := _sim([H.applicant("n1", "Fighter", "E")], WIN)
	sim.see_applicant("n1")
	var booked := sim.order_exam("n1", "F")
	assert_true(booked["ok"])
	assert_true(booked["run"]["clerk_may_play"], "the clerk runs The Mark")
	var done := play_out(sim, int(booked["run"]["id"]))
	assert_eq(done["run"]["result"]["band"], "clear_pass", "four of four, two needed: +2")
	var applicant := sim.find_adventurer("n1")
	assert_eq(applicant.certified_rank, 1)
	var said: Array = sim.conversation_view(Simulation.sign_up_key("n1"))["transcript"]
	assert_true(said.any(func(line: Dictionary) -> bool: return str(line["text"]).contains("sits The Mark, and passes clearly")))
	H.sign(sim, "n1", "Fighter", "F")
	assert_true(applicant.is_examined(), "signed at the rank The Mark certified")


func test_passing_the_mark_does_not_certify_a_higher_rating() -> void:
	var sim := _sim([H.applicant("n1", "Fighter", "E")], WIN)
	sim.see_applicant("n1")
	play_out(sim, int(sim.order_exam("n1", "F")["run"]["id"]))
	H.sign(sim, "n1", "Fighter", "E")
	assert_false(sim.find_adventurer("n1").is_examined())
	assert_eq(sim.adventurer_view(sim.find_adventurer("n1"))["rank_line"], "E, unexamined")


func test_the_d_exam_takes_the_lower_of_its_two_parts() -> void:
	var sim := _sim([H.adventurer("a1", "Fighter", "D")])
	var run := sim.find_run(int(sim.order_exam("a1", "D")["run"]["id"]))
	run.state = "running"
	run.part = 1
	run.in_part = 2
	run.set_won = [4, 0] as Array[int]
	sim._finish_run(run)
	assert_eq(run.result["part_margins"], [2, -1] as Array[int])
	assert_eq(run.result["margin"], -1)
	assert_false(run.result["passed"], "a clear bout does not carry a failed brief")


func test_margins_make_the_bands() -> void:
	assert_eq(Exams.band(2), "clear_pass")
	assert_eq(Exams.band(1), "pass")
	assert_eq(Exams.band(0), "narrow_pass")
	assert_eq(Exams.band(-1), "fail")
	assert_eq(Exams.band(-3), "clear_fail")
	assert_eq(Exams.needed(4), 2)
	assert_eq(Exams.needed(3), 2)
	assert_eq(Exams.needed(2), 1)


func test_a_push_adds_a_round_and_a_round_won_adds_to_the_margin() -> void:
	var sim := _sim([H.applicant("n1", "Fighter", "E")], WIN)
	sim.see_applicant("n1")
	var run_id := int(sim.order_exam("n1", "F")["run"]["id"])
	for i: int in range(4):
		sim.test_move(run_id, "hold")
	assert_true(sim.test_move(run_id, "push")["ok"])
	assert_true(sim.test_move(run_id, "push")["ok"])
	assert_false(sim.test_move(run_id, "push")["ok"], "two extra rounds at most")
	var done := sim.test_move(run_id, "hold")
	assert_eq(sim.find_run(run_id).result["margin"], 4)
	assert_eq(done["run"]["result"]["band"], "clear_pass")


func test_a_push_is_only_at_the_end_of_a_part() -> void:
	var sim := _sim([H.applicant("n1", "Fighter", "E")], WIN)
	sim.see_applicant("n1")
	var run_id := int(sim.order_exam("n1", "F")["run"]["id"])
	sim.test_move(run_id, "hold")
	assert_false(sim.test_move(run_id, "push")["ok"])


func test_a_timid_candidate_will_not_go_another_round() -> void:
	var sim := _sim([H.applicant("n1", "Fighter", "E", 1, {"temperament": {"courage": 20}})], WIN)
	sim.see_applicant("n1")
	var run_id := int(sim.order_exam("n1", "F")["run"]["id"])
	for i: int in range(4):
		sim.test_move(run_id, "hold")
	sim.test_move(run_id, "push")
	var run := sim.find_run(run_id)
	assert_eq(run.extra_used, 0, "no extra round was played")
	assert_true(run.asked_to_stop)


func test_the_danger_table_by_venue_and_gap() -> void:
	var tuning := H.brief_tuning()
	var row := func(exam_rank: int, true_rank: int, venue: String) -> Array:
		return Exams.harm_row(exam_rank, true_rank, venue, tuning).map(func(value: Variant) -> int: return int(value))
	assert_eq(row.call(3, 3, "guild"), [5, 0, 0])
	assert_eq(row.call(3, 4, "guild"), [5, 0, 0], "below their true rank")
	assert_eq(row.call(4, 3, "guild"), [25, 5, 0])
	assert_eq(row.call(5, 3, "guild"), [40, 20, 0])
	assert_eq(row.call(7, 3, "guild"), [50, 35, 3])
	assert_eq(row.call(5, 3, "away"), [45, 30, 4])
	var rng := RandomNumberGenerator.new()
	assert_eq(Exams.roll_harm([0, 0, 100], rng), 3)
	assert_eq(Exams.roll_harm([0, 100, 0], rng), 2)
	assert_eq(Exams.roll_harm([100, 0, 0], rng), 1)
	assert_eq(Exams.roll_harm([0, 0, 0], rng), 0)


func test_hugh_runs_e_and_d_while_the_clerk_signs_only_f() -> void:
	var sim := _sim([H.adventurer("a1", "Fighter", "E")])
	var run: Dictionary = sim.order_exam("a1", "D")["run"]
	assert_eq(run["proctor"], "Hugh Tallis")
	assert_false(run["clerk_may_play"])
	var refused := sim.test_move(int(run["id"]), "push")
	assert_false(refused["ok"])
	assert_string_contains(refused["error"], "You may watch, or call it")


func test_a_higher_clerk_rank_may_sign_more() -> void:
	var sim := _sim([H.adventurer("a1", "Fighter", "E")], {"clerk.start_rank": 1})
	assert_true(sim.order_exam("a1", "E")["run"]["clerk_may_play"])


func test_exams_above_d_are_for_the_visiting_examiner() -> void:
	var sim := _sim([H.adventurer("a1", "Fighter", "D")])
	var refused := sim.order_exam("a1", "C")
	assert_false(refused["ok"])
	assert_string_contains(refused["error"], "visiting examiner")
	assert_eq(sim.calendar.slots_left, 8)


func test_the_clerk_can_call_an_exam_hugh_runs_and_nothing_is_certified() -> void:
	var sim := _sim([H.adventurer("a1", "Fighter", "E", {"temperament": {"courage": 80}})], LOSE)
	var run_id := int(sim.order_exam("a1", "D")["run"]["id"])
	sim.test_move(run_id, "hold")
	var called := sim.test_move(run_id, "call")
	assert_true(called["ok"])
	var run := sim.find_run(run_id)
	assert_eq(run.state, "called")
	assert_eq(run.called_by, "clerk")
	var adventurer := sim.find_adventurer("a1")
	assert_eq(sim.data.rank_letter(adventurer.certified_rank), "E", "certified rank unchanged")
	assert_eq(int(adventurer.exam_wait["D"]), sim.calendar.day + 28, "the wait starts")
	assert_true(run.log.any(func(entry: Dictionary) -> bool: return str(entry.get("line", "")) == "I can finish this!"))


func test_hugh_calls_it_at_hurt() -> void:
	var lose := LOSE.duplicate()
	lose["exams.harm_guild"] = [[100, 0, 0], [100, 0, 0], [100, 0, 0], [100, 0, 0]]
	var sim := _sim([H.adventurer("a1", "Rogue", "E")], lose)
	var run_id := int(sim.order_exam("a1", "E")["run"]["id"])
	sim.test_move(run_id, "hold")
	sim.test_move(run_id, "hold")
	var run := sim.find_run(run_id)
	assert_eq(run.state, "called")
	assert_eq(run.called_by, "hugh_tallis")
	assert_eq(run.worst_harm, 1)


func test_jory_will_not_call_a_brave_fighter_at_hurt_only_at_badly_hurt() -> void:
	var hurt := LOSE.duplicate()
	hurt["exams.harm_guild"] = [[100, 0, 0], [100, 0, 0], [100, 0, 0], [100, 0, 0]]
	var sim := _sim([H.adventurer("a1", "Fighter", "D", {"temperament": {"courage": 80}})], hurt)
	var run_id := int(sim.order_exam("a1", "D")["run"]["id"])
	sim.test_move(run_id, "hold")
	sim.test_move(run_id, "hold")
	assert_true(sim.find_run(run_id).is_open(), "hurt, and still fighting")
	var badly := LOSE.duplicate()
	badly["exams.harm_guild"] = [[0, 100, 0], [0, 100, 0], [0, 100, 0], [0, 100, 0]]
	var brave := _sim([H.adventurer("a1", "Fighter", "D", {"temperament": {"courage": 80}})], badly)
	var second := int(brave.order_exam("a1", "D")["run"]["id"])
	brave.test_move(second, "hold")
	brave.test_move(second, "hold")
	assert_eq(brave.find_run(second).called_by, "jory_brask")


func test_jory_calls_a_caster_at_the_first_round_lost() -> void:
	var sim := _sim([H.adventurer("a1", "Wizard", "D")], LOSE)
	var run_id := int(sim.order_exam("a1", "D")["run"]["id"])
	sim.test_move(run_id, "hold")
	sim.test_move(run_id, "hold")
	assert_eq(sim.find_run(run_id).called_by, "jory_brask")
	assert_eq(sim.find_run(run_id).worst_harm, 0, "before they are hurt")


func test_jorys_shoulder_only_past_the_fourth_round() -> void:
	var sim := _sim([H.adventurer("a1", "Fighter", "D")], {"clerk.start_rank": 2, "exams.shoulder_lock_percent": 100,
		"exams.harm_guild": [[0, 0, 0], [0, 0, 0], [0, 0, 0], [0, 0, 0]]})
	var run_id := int(sim.order_exam("a1", "D")["run"]["id"])
	for i: int in range(4):
		sim.test_move(run_id, "hold")
	var run := sim.find_run(run_id)
	assert_false(run.log.any(func(entry: Dictionary) -> bool: return not str(entry.get("note", "")).is_empty()),
		"four rounds, no trouble")
	sim.test_move(run_id, "push")
	assert_true(str(run.log.back()["note"]).contains("Yardmaster"), "the fifth round finds his shoulder")


func test_jorys_generous_bout_and_hughs_claim_on_file() -> void:
	var sim := _sim([H.adventurer("a1", "Fighter", "D", {"temperament": {"courage": 80}}),
		H.applicant("n1", "Rogue", "E", 1, {"claimed_rank": "D"})])
	var bout := sim.find_run(int(sim.order_exam("a1", "D")["run"]["id"]))
	bout.state = "running"
	bout.part = 1
	bout.in_part = 2
	bout.set_won = [1, 1] as Array[int]
	sim._finish_run(bout)
	assert_eq(bout.result["part_margins"], [0, 0] as Array[int], "the bout's narrow fail made a narrow pass")
	assert_true(bout.result["passed"])
	H.sign(sim, "n1", "Rogue", "E")
	sim.end_day()
	var claim := sim.find_run(int(sim.order_exam("n1", "E")["run"]["id"]))
	claim.state = "running"
	claim.in_part = 4
	claim.set_won = [2] as Array[int]
	sim._finish_run(claim)
	assert_eq(claim.result["margin"], -1, "claimed D, on file E: a narrow pass made a narrow fail")
	assert_true(str(claim.report["lines"]).contains("Claimed D at sign-up"))


func test_the_waiting_period_after_a_fail() -> void:
	var sim := _sim([H.adventurer("a1", "Fighter", "E")], LOSE)
	var run_id := int(sim.order_exam("a1", "D")["run"]["id"])
	sim.test_move(run_id, "call")
	sim.end_day()
	var refused := sim.order_exam("a1", "D")
	assert_false(refused["ok"])
	assert_string_contains(refused["error"], "may sit the D exam again from day 29")


func test_failing_a_reexamination_lowers_the_certified_rank() -> void:
	var sim := _sim([H.adventurer("a1", "Fighter", "D")])
	var run := sim.find_run(int(sim.order_exam("a1", "D")["run"]["id"]))
	run.state = "running"
	run.part = 1
	run.in_part = 2
	run.set_won = [0, 0] as Array[int]
	sim._finish_run(run)
	var adventurer := sim.find_adventurer("a1")
	assert_true(run.result["reexam"])
	assert_eq(sim.data.rank_letter(adventurer.certified_rank), "E")
	assert_eq(sim.data.rank_letter(adventurer.rank_on_file), "E")


func test_passing_certifies_the_rank_and_says_who_signed() -> void:
	var sim := _sim([H.applicant("n1", "Fighter", "D")], WIN)
	H.sign(sim, "n1", "Fighter", "E")
	sim.end_day()
	play_out(sim, int(sim.order_exam("n1", "E")["run"]["id"]), "hold")
	var adventurer := sim.find_adventurer("n1")
	assert_true(adventurer.is_examined())
	assert_eq(sim.adventurer_view(adventurer)["rank_line"], "E, certified day 2, signed H. Tallis")
	assert_true(sim.day_log.any(func(line: String) -> bool: return line == "Adventurer n1 passed the E exam."))


func test_a_death_far_above_their_rank_is_on_record() -> void:
	var deadly := LOSE.duplicate()
	deadly["exams.harm_guild"] = [[0, 0, 100], [0, 0, 100], [0, 0, 100], [0, 0, 100]]
	var sim := _sim([H.adventurer("a1", "Fighter", "D", {"true_rank": "F"})], deadly)
	var run_id := int(sim.order_exam("a1", "D")["run"]["id"])
	sim.test_move(run_id, "hold")
	assert_false(sim.find_adventurer("a1").alive)
	assert_eq(sim.inquiry_record.back()["kind"], "exam_far_above")
	assert_false(sim.find_run(run_id).is_open())


func test_hurt_in_an_exam_goes_straight_to_the_infirmary() -> void:
	var hurt := LOSE.duplicate()
	hurt["exams.harm_guild"] = [[100, 0, 0], [100, 0, 0], [100, 0, 0], [100, 0, 0]]
	var sim := _sim([H.adventurer("a1", "Rogue", "E")], hurt)
	var run_id := int(sim.order_exam("a1", "E")["run"]["id"])
	play_out(sim, run_id)
	var adventurer := sim.find_adventurer("a1")
	assert_true(adventurer.in_bed)
	assert_true(adventurer.held)
	assert_eq(adventurer.reports[0]["kind"], "assessment", "assessed without a stamp")
	assert_eq(adventurer.reports[1]["kind"], "exam")


func test_someone_ambitious_asks_to_sit_their_next_exam_at_their_own_cost() -> void:
	var sim := H.single_quest_sim({}, [H.adventurer("a1", "Fighter", "E", {"temperament": {"ambition": 90}})],
		{"work_requests.chance_percent": 100, "exams.ask_percent": 100, "trade.visit_chance_percent": 0})
	var key := Simulation.request_key("a1")
	assert_eq(sim.request_exams.get("a1", ""), "D")
	var view := sim.conversation_view(key)
	assert_true(JSON.stringify(view).contains("sit the D exam") or JSON.stringify(view).contains("my D")
		or JSON.stringify(view).contains("D exam"))
	var coin := sim.find_adventurer("a1").coin
	var granted := sim.choose(key, "grant_exam")
	assert_true(granted.has("exam_run"))
	var run := sim.find_run(int(granted["exam_run"]))
	assert_eq(run.ordered_by, "self")
	assert_eq(run.paid_by, "a1")
	assert_eq(sim.find_adventurer("a1").coin, coin - 20)


func test_passing_and_failing_are_felt_more_by_the_ambitious() -> void:
	var sim := H.with_reactions(_sim([H.applicant("n1", "Fighter", "E", 1, {"temperament": {"ambition": 100}, "morale": 50})], WIN))
	sim.see_applicant("n1")
	var applicant := sim.find_adventurer("n1")
	var morale := applicant.morale
	play_out(sim, int(sim.order_exam("n1", "F")["run"]["id"]))
	assert_eq(applicant.morale, morale + 10, "five, doubled by ambition 100")


func test_a_booked_candidate_is_busy_until_the_morning() -> void:
	var sim := _sim([H.adventurer("a1", "Fighter", "E")], WIN)
	H.post(sim, "q1", "D")
	sim.order_exam("a1", "D")
	assert_false(sim.adventurer_view(sim.find_adventurer("a1"))["available"])
	assert_false(sim.dispatch("q1", ["a1"])["ok"])
	sim.end_day()
	assert_true(sim.adventurer_view(sim.find_adventurer("a1"))["available"])
