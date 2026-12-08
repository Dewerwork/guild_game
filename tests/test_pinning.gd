extends GutTest
## Pinning (L4; SIM-3, BRD-4, BRD-5, BRD-10): a posted quest's slip lies on
## the desk until it is pinned to the board; nobody can ask for it there, but
## it can still be dispatched (L4-1); it can be taken down and pinned back,
## for free; deadlines run on the desk as on the board; and a replay pins
## and takes down just the same.

const H := preload("res://tests/helpers.gd")


func _sim() -> Simulation:
	return H.quiet_sim({"visible_tags": ["beasts"]}, [H.adventurer("a1", "Fighter", "D", {"temperament": {"ambition": 90}}),
		H.adventurer("a2", "Cleric", "D")])


func test_a_posted_slip_lies_on_the_desk_until_it_is_pinned() -> void:
	var sim := _sim()
	H.post(sim, "q1", "D")
	assert_true(sim.desk_slips.has("q1"))
	assert_false(sim.board.has("q1"), "not on the board yet")
	assert_eq(sim.view()["desk_slips"].size(), 1, "the view shows it on the desk")
	assert_eq(str(sim.view()["desk_slips"][0]["id"]), "q1")
	var slots := sim.calendar.slots_left
	assert_true(sim.pin_quest("q1")["ok"])
	assert_eq(sim.calendar.slots_left, slots, "pinning is free")
	assert_true(sim.board.has("q1"))
	assert_false(sim.desk_slips.has("q1"))
	assert_false(sim.pin_quest("q1")["ok"], "it is pinned already")
	assert_false(sim.pin_quest("q9")["ok"], "no such slip")


func test_nobody_asks_for_a_slip_on_the_desk() -> void:
	var sim := _sim()
	H.post(sim, "q1", "D")
	var asker := sim.find_adventurer("a1")
	assert_eq(DeskVisits.wanted_quest(sim, asker), "", "nothing on the board to ask for")
	sim.pin_quest("q1")
	assert_eq(DeskVisits.wanted_quest(sim, asker), "q1", "pinned, they can ask for it")


func test_a_slip_on_the_desk_can_still_be_dispatched() -> void:
	var sim := _sim()
	H.post(sim, "q1", "D")
	var result := H.send(sim, "q1", ["a1"])
	assert_true(result["ok"], "dispatched from the desk (L4-1)")
	assert_false(sim.desk_slips.has("q1"))
	assert_false(sim.board.has("q1"))


func test_taking_down_and_pinning_back_are_free() -> void:
	var sim := _sim()
	H.post_and_pin(sim, "q1", "D")
	var slots := sim.calendar.slots_left
	assert_true(sim.take_down("q1")["ok"])
	assert_eq(sim.calendar.slots_left, slots, "free")
	assert_true(sim.desk_slips.has("q1"), "back on the desk")
	assert_false(sim.board.has("q1"))
	assert_false(sim.take_down("q1")["ok"], "it is down already")
	assert_true(sim.pin_quest("q1")["ok"])
	assert_true(sim.board.has("q1"), "and up again")


func test_deadlines_run_on_the_desk_as_on_the_board() -> void:
	for pinned: bool in [false, true]:
		var sim := H.single_quest_sim({"deadline_days": 2}, [])
		if pinned:
			H.post_and_pin(sim, "q1", "D")
		else:
			H.post(sim, "q1", "D")
		H.end_days_until(sim, 4)
		assert_eq((sim.quests["q1"] as Quest).status, Quest.Status.EXPIRED, "pinned %s: it lapses" % pinned)
		assert_false(sim.desk_slips.has("q1"))
		assert_false(sim.board.has("q1"))


func test_a_slip_on_the_desk_is_not_dealt_again() -> void:
	var sim := _sim()
	H.post(sim, "q1", "D")
	sim._refill_quest_pool()
	assert_false(sim.quest_pool.has(str((sim.quests["q1"] as Quest).def_id)), "still in play")


func test_a_replay_pins_and_takes_down_just_the_same() -> void:
	var sim := _sim()
	H.post(sim, "q1", "D")
	sim.pin_quest("q1")
	sim.take_down("q1")
	sim.pin_quest("q1")
	sim.end_day()
	var replay := _sim()
	for action: Dictionary in sim.action_log:
		replay.apply_action(action)
	assert_eq(JSON.stringify(replay.snapshot()), JSON.stringify(sim.snapshot()))
	assert_true(replay.snapshot().has("desk_slips"), "the desk's slips are in the snapshot")
