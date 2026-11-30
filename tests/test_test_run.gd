extends GutTest
## The run engine (5.2): moves, the end of the day, generators of its own,
## replays, and who pays for what a run does.

const H := preload("res://tests/helpers.gd")
const E := preload("res://tests/test_exams.gd")


func _sim(people: Array, overrides: Dictionary = {}) -> Simulation:
	var all := {"requests.follow_base": 100}
	all.merge(overrides, true)
	return H.quiet_sim({}, people, all)


func test_the_moves_on_offer_follow_who_runs_it() -> void:
	var sim := _sim([H.applicant("n1", "Fighter", "E"), H.adventurer("a1", "Fighter", "E")])
	sim.see_applicant("n1")
	var mark: Dictionary = sim.order_exam("n1", "F")["run"]
	assert_eq(mark["moves"].map(func(move: Dictionary) -> String: return move["id"]), ["hold", "call"],
		"before it begins: begin, or call it")
	var watched: Dictionary = sim.order_exam("a1", "D")["run"]
	assert_eq(watched["moves"].map(func(move: Dictionary) -> String: return move["label"]), ["Begin", "Call it"])
	sim.test_move(int(watched["id"]), "hold")
	var after: Dictionary = sim.run_view(sim.find_run(int(watched["id"])))
	assert_eq(after["moves"].map(func(move: Dictionary) -> String: return move["label"]), ["Watch", "Call it"])


func test_moves_are_free() -> void:
	var sim := _sim([H.adventurer("a1", "Fighter", "E")])
	var run_id := int(sim.order_exam("a1", "D")["run"]["id"])
	var slots := sim.calendar.slots_left
	sim.test_move(run_id, "hold")
	sim.test_move(run_id, "call")
	assert_eq(sim.calendar.slots_left, slots)


func test_an_exam_left_unfinished_is_played_out_by_whoever_runs_it() -> void:
	var sim := _sim([H.adventurer("a1", "Fighter", "E")], E.WIN)
	var run_id := int(sim.order_exam("a1", "D")["run"]["id"])
	sim.end_day()
	var run := sim.find_run(run_id)
	assert_eq(run.state, "done")
	assert_eq(run.signer, "hugh_tallis")
	assert_true(run.result["passed"])


func test_an_exam_the_clerk_leaves_unfinished_is_finished_and_signed_by_hugh() -> void:
	var sim := _sim([H.applicant("n1", "Fighter", "E")], E.WIN)
	sim.see_applicant("n1")
	var run_id := int(sim.order_exam("n1", "F")["run"]["id"])
	sim.test_move(run_id, "hold")
	sim.end_day()
	var run := sim.find_run(run_id)
	assert_eq(run.signer, "hugh_tallis")
	assert_eq(sim.find_adventurer("n1").certified_by, "H. Tallis")


func test_a_run_never_moves_the_main_rolls() -> void:
	var plain := _sim([H.adventurer("a1", "Fighter", "E")])
	var examined := _sim([H.adventurer("a1", "Fighter", "E")])
	var run_id := int(examined.order_exam("a1", "D")["run"]["id"])
	E.play_out(examined, run_id)
	assert_eq(examined.rng.state, plain.rng.state)


func test_a_run_replays_exactly() -> void:
	var sim := _sim([H.adventurer("a1", "Fighter", "E"), H.adventurer("a2", "Rogue", "D")])
	var first := int(sim.order_exam("a1", "D")["run"]["id"])
	E.play_out(sim, first)
	sim.order_exam("a2", "E")
	sim.end_day()
	var replay := _sim([H.adventurer("a1", "Fighter", "E"), H.adventurer("a2", "Rogue", "D")])
	for action: Dictionary in sim.action_log:
		replay.apply_action(action)
	assert_eq(JSON.stringify(replay.snapshot()), JSON.stringify(sim.snapshot()))


func test_the_desk_pays_for_what_its_exam_does_and_they_pay_for_their_own() -> void:
	var hurt := E.LOSE.duplicate()
	hurt["exams.harm_guild"] = [[100, 0, 0], [100, 0, 0], [100, 0, 0], [100, 0, 0]]
	var sim := _sim([H.adventurer("a1", "Rogue", "E"), H.adventurer("a2", "Rogue", "E")], hurt)
	var ordered := int(sim.order_exam("a1", "E")["run"]["id"])
	E.play_out(sim, ordered)
	var harm := sim.find_adventurer("a1").find_condition(sim.find_run(ordered).harm_uids[0])
	assert_eq(sim._payer_for(sim.find_adventurer("a1"), harm), "desk")
	var own := sim._book_exam(sim.find_adventurer("a2"), "E", "self", "a2")
	E.play_out(sim, own.id)
	var their_harm := sim.find_adventurer("a2").find_condition(own.harm_uids[0])
	assert_eq(sim._payer_for(sim.find_adventurer("a2"), their_harm), "a2", "an exam they paid for, harm they pay for (D29)")


func test_the_view_of_a_run_shows_no_numbers() -> void:
	var sim := _sim([H.adventurer("a1", "Fighter", "E")])
	var run_id := int(sim.order_exam("a1", "D")["run"]["id"])
	sim.test_move(run_id, "hold")
	var shown: Dictionary = sim.run_view(sim.find_run(run_id))
	for entry: Dictionary in shown["log"]:
		assert_false(entry.has("chance"))
		assert_false(entry.has("roll"))
	assert_true((sim.debug_view()["runs"] as Array)[0]["log"][0].has("roll"), "F3 has them")
