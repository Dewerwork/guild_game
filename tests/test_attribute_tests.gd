extends GutTest
## Attribute tests (R4; ATT-1 to ATT-5, RPT-2 to RPT-4, PLY-1 to PLY-6): the
## word bands, steps and the reading they allow, floors when stopped early,
## noise by the proctor's skill, a change of tack widening the reading, the
## risk of pushing past the true score (hurt, never killed), the Paper and
## someone who cannot read, booking through send_to_room, the Market Errand
## played out by Hugh, and a test left open played out overnight.

const H := preload("res://tests/helpers.gd")
const DebugText := preload("res://ui/debug_text.gd")

## Tests on, everyone follows a request, and no harm unless a test asks for it.
const ON := {"tests.enabled": true, "requests.follow_base": 100, "tests.risk_per_step_over": 0}


## A sim with the given sheets (a1, a2, ...) on the roster, tests on.
func _sim(sheets: Array, overrides: Dictionary = {}, classes: Array = []) -> Simulation:
	var all := ON.duplicate()
	all.merge(overrides, true)
	var list: Array = []
	for i: int in range(sheets.size()):
		var cls: String = classes[i] if i < classes.size() else "Fighter"
		list.append(H.adventurer("a%d" % (i + 1), cls, "D", sheets[i]))
	return H.quiet_sim({}, list, all)


func _scores(strength: int, extra: Dictionary = {}) -> Dictionary:
	var sheet := {"attributes": {"strength": strength, "dexterity": 10, "constitution": 10, "intelligence": 10,
		"wisdom": 10, "charisma": 10}}
	(sheet["attributes"] as Dictionary).merge(extra, true)
	return sheet


func _book(sim: Simulation, id: String, room: String, format_id: String) -> int:
	var out := sim.send_to_room(id, room, "test", format_id)
	assert_true(out["ok"], "booked %s: %s" % [format_id, out])
	return int(out["run"]["id"]) if out["ok"] else 0


func _move(sim: Simulation, run_id: int, move: String, arg: String = "") -> Dictionary:
	var out := sim.test_move(run_id, move, arg)
	assert_true(out["ok"], "%s: %s" % [move, out])
	return out


func _steps(sim: Simulation, run_id: int) -> Array:
	return sim.find_run(run_id).log.filter(func(row: Dictionary) -> bool: return row.has("threshold"))


func test_scores_read_as_word_bands() -> void:
	var expected := {3: "Feeble", 5: "Feeble", 6: "Poor", 7: "Poor", 8: "Below average", 9: "Below average",
		10: "Average", 11: "Average", 12: "Good", 13: "Good", 14: "Strong", 15: "Strong", 16: "Exceptional",
		17: "Exceptional", 18: "Remarkable", 19: "Remarkable", 20: "Legendary", 24: "Legendary"}
	for score: int in expected:
		assert_eq(AttributeTests.band_name(AttributeTests.band_index(score)), expected[score], "score %d" % score)


func test_passed_and_failed_steps_bound_the_reading() -> void:
	var one := AttributeTests.bounds([{"threshold": 12, "won": true}, {"threshold": 14, "won": false}])
	assert_eq(AttributeTests.words(AttributeTests.bands_of(one)), "Good")
	var floor := AttributeTests.bounds([{"threshold": 8, "won": true}, {"threshold": 10, "won": true}])
	assert_eq(AttributeTests.words(AttributeTests.bands_of(floor)), "at least Average", "stopped early (RPT-4)")
	var low := AttributeTests.bounds([{"threshold": 8, "won": false}])
	assert_eq(AttributeTests.words(AttributeTests.bands_of(low)), "Feeble to Poor")
	var held := AttributeTests.bounds([{"threshold": 14, "won": false}, {"threshold": 14, "won": true},
		{"threshold": 14, "won": true}, {"threshold": 16, "won": false}])
	assert_eq(AttributeTests.words(AttributeTests.bands_of(held)), "Strong", "holding settles a step by its majority")


func test_a_push_climbs_the_ladder_and_a_hold_repeats_the_step() -> void:
	var sim := _sim([_scores(15)])
	var run_id := _book(sim, "a1", "yard", "lift")
	for i: int in range(5):
		_move(sim, run_id, "push")
	var steps := _steps(sim, run_id)
	assert_eq(steps.map(func(row: Dictionary) -> int: return int(row["threshold"])), [8, 10, 12, 14, 16])
	assert_eq(steps.map(func(row: Dictionary) -> bool: return bool(row["won"])), [true, true, true, true, false],
		"Jory proctors the Lift at skill 3: no noise")
	_move(sim, run_id, "hold")
	assert_eq(int(_steps(sim, run_id).back()["threshold"]), 16, "the same step again")
	var out := _move(sim, run_id, "call")
	assert_eq(str(out["run"]["result"]["reading"]), "Strong")
	assert_false(sim.find_run(run_id).is_open())


func test_stopping_early_gives_a_floor() -> void:
	var sim := _sim([_scores(15)])
	var run_id := _book(sim, "a1", "yard", "lift")
	for i: int in range(3):
		_move(sim, run_id, "push")
	var out := _move(sim, run_id, "call")
	assert_eq(str(out["run"]["result"]["reading"]), "at least Good")
	assert_true(bool(sim.find_run(run_id).result["floor"]))


func test_noise_follows_the_proctors_skill() -> void:
	# Jory proctors the Lift at 3 (no noise) and the Lockbox at 1 (two either way).
	var sim := _sim([_scores(15, {"dexterity": 13}), _scores(15, {"dexterity": 13})])
	var lift := _book(sim, "a1", "yard", "lift")
	var lockbox := _book(sim, "a2", "yard", "lockbox")
	for i: int in range(7):
		_move(sim, lift, "push")
		if sim.find_run(lockbox).is_open():
			sim.test_move(lockbox, "push" if sim.find_run(lockbox).step < 7 else "hold")
	for row: Dictionary in _steps(sim, lift):
		assert_eq(int(row["noise"]), 0)
	var noise: Array = _steps(sim, lockbox).map(func(row: Dictionary) -> int: return int(row["noise"]))
	assert_false(noise.is_empty())
	for value: int in noise:
		assert_between(value, -2, 2)
	var row_of := func(skill: int) -> int: return int((sim.tuning.value("tests.noise_by_skill") as Array)[skill])
	assert_eq([row_of.call(0), row_of.call(1), row_of.call(2), row_of.call(3)], [2, 2, 1, 0], "R4.5")
	assert_eq(sim._test_skill("jory_brask", sim.data.test_format("lockbox")), 1, "\"not a fighter's test\"")
	assert_eq(sim._test_skill("hugh_tallis", sim.data.test_format("sand_tray")), 1, "\"I am from Lantern Street.\"")
	assert_eq(sim._test_skill("hugh_tallis", sim.data.test_format("puzzle_box")), 2)
	assert_eq(sim._test_skill("hugh_tallis", sim.data.test_format("paper")), 3)


func test_a_fixture_raises_the_proctors_skill() -> void:
	var sim := _sim([_scores(15)])
	assert_eq(sim._test_skill("hugh_tallis", sim.data.test_format("panel")), 1)
	assert_true(sim.buy_fixture("oral_table")["ok"])
	assert_eq(sim._test_skill("hugh_tallis", sim.data.test_format("panel")), 3, "the oral exam table (RM-7)")
	assert_eq(sim._test_skill("jory_brask", sim.data.test_format("long_march")), 2)
	assert_true(sim.buy_fixture("long_march_route")["ok"])
	assert_eq(sim._test_skill("jory_brask", sim.data.test_format("long_march")), 3)


func test_a_change_of_tack_widens_the_reading_by_a_band() -> void:
	var sim := _sim([_scores(15)])
	var run_id := _book(sim, "a1", "yard", "lift")
	for i: int in range(4):
		_move(sim, run_id, "push")
	var view: Dictionary = sim.run_view(sim.find_run(run_id))
	var tacks: Array = (view["moves"] as Array).filter(func(move: Dictionary) -> bool: return move["id"] == "change_tack")
	assert_eq(tacks.map(func(move: Dictionary) -> String: return str(move["arg"])), ["rope", "wall"], "the other Strength tests")
	assert_false(sim.test_move(run_id, "change_tack", "paper")["ok"], "not another attribute")
	_move(sim, run_id, "change_tack", "rope")
	_move(sim, run_id, "push")
	assert_eq(str(_steps(sim, run_id).back()["format"]), "rope", "carrying on from the same step")
	var out := _move(sim, run_id, "call")
	assert_eq(str(out["run"]["result"]["reading"]), "Good to Strong")
	assert_true((out["run"]["result"]["reasons"] as Array).any(func(reason: String) -> bool: return reason.contains("Changed tack")))


func test_pushing_past_the_true_score_risks_harm_and_never_kills() -> void:
	var sim := _sim([_scores(9), _scores(9, {"intelligence": 9})], {"tests.risk_per_step_over": 100})
	var run_id := _book(sim, "a1", "yard", "lift")
	_move(sim, run_id, "push")
	assert_eq(sim.find_run(run_id).worst_harm, 0, "no risk at or under the true score")
	_move(sim, run_id, "push")
	var run := sim.find_run(run_id)
	assert_eq(run.worst_harm, 1, "a step past it: hurt (ATT-4)")
	var adventurer := sim.find_adventurer("a1")
	assert_true(adventurer.alive)
	var cond := adventurer.find_condition(run.harm_uids[0])
	assert_true(sim.knowledge.knows_condition(cond), "everyone saw it")
	assert_true(str(cond["source"]).begins_with("test:"))
	assert_false(run.is_open(), "Jory calls a fighter at hurt")
	assert_true(run.report["lines"].any(func(line: String) -> bool: return line.contains("Sent to Sister Thole")))
	# A mind test: distress, which ends it, and no condition.
	var paper := _book(sim, "a2", "testing", "paper")
	_move(sim, paper, "push")
	_move(sim, paper, "push")
	var mind := sim.find_run(paper)
	assert_false(mind.is_open())
	assert_eq(str(mind.result["ended"]), "distress")
	assert_eq(mind.harm_uids.size(), 0)
	assert_true(sim.find_adventurer("a2").conditions.is_empty())


func test_a_brave_fighter_pushed_to_the_top_is_hurt_and_lives() -> void:
	var sim := _sim([_scores(8, {"constitution": 8})], {"tests.risk_per_step_over": 100})
	sim.find_adventurer("a1").temperament_overrides["courage"] = 90
	var run_id := _book(sim, "a1", "yard", "long_march")
	for i: int in range(7):
		_move(sim, run_id, "push")
	var run := sim.find_run(run_id)
	assert_true(run.is_open(), "Jory does not call a brave fighter until badly hurt (never_call_brave)")
	assert_gt(run.harm_uids.size(), 1, "hurt again at each step past him")
	assert_true(sim.find_adventurer("a1").alive, "attribute tests never kill")
	_move(sim, run_id, "call")


func test_the_paper_for_someone_who_cannot_read() -> void:
	var sim := _sim([_scores(12, {"intelligence": 14})])
	sim.find_adventurer("a1").sheet["reads"] = false
	assert_true(sim.tests_for("a1").any(func(test: Dictionary) -> bool: return test["id"] == "paper"),
		"nobody knows yet (ATT-3)")
	var run_id := _book(sim, "a1", "testing", "paper")
	_move(sim, run_id, "push")
	var run := sim.find_run(run_id)
	assert_false(run.is_open(), "ends at once")
	assert_eq(str(run.result["ended"]), "cannot_read")
	assert_true(run.report["lines"].any(func(line: String) -> bool: return line.contains("Could not read the paper")))
	assert_true(sim.find_adventurer("a1").reads_known)
	assert_true(bool(sim.adventurer_view(sim.find_adventurer("a1"))["cannot_read"]))
	sim.end_day()
	assert_false(sim.tests_for("a1").any(func(test: Dictionary) -> bool: return test["id"] == "paper"),
		"the Paper no longer suits them")
	assert_string_contains(str(sim.send_to_room("a1", "testing", "test", "paper")["error"]), "cannot read")


func test_booking_a_test_through_send_to_room() -> void:
	var sim := _sim([_scores(12), _scores(12)])
	var off := _sim([_scores(12)], {"tests.enabled": false})
	assert_false(off.send_to_room("a1", "yard", "test", "lift")["ok"], "behind tests.enabled (G5)")
	assert_string_contains(str(sim.send_to_room("a1", "testing", "test", "lift")["error"]), "the yard")
	var budget := sim.money.desk_budget
	var slots := sim.calendar.slots_left
	var yard_left := sim.bookings_left("yard")
	var out := sim.send_to_room("a1", "training_yard", "test", "long_march")
	assert_true(out["ok"])
	assert_eq(sim.money.desk_budget, budget - 15, "the desk pays the format's cost")
	assert_eq(sim.calendar.slots_left, slots - 1, "stamped")
	assert_eq(sim.bookings_left("yard"), yard_left - 1, "a booking in its room")
	var adventurer := sim.find_adventurer("a1")
	assert_true(adventurer.is_busy(), "busy until the morning")
	assert_eq(sim.room_of(adventurer), "yard")
	assert_eq(str(out["run"]["kind"]), "test")
	assert_string_contains(str(sim.rooms_view()["yard"]["people"].filter(func(row: Dictionary) -> bool:
		return row["id"] == "a1")[0]["doing"]), "The Long March")
	assert_eq(str(sim.rooms_view()["yard"]["door"]["text"]), "Test in progress")
	assert_false(sim.send_to_room("a1", "yard", "test", "lift")["ok"], "one test a day")
	assert_true(sim.view()["open_runs"].any(func(run: Dictionary) -> bool: return int(run["id"]) == int(out["run"]["id"])))
	var top := _book(sim, "a2", "yard", "rope")
	for i: int in range(7):
		sim.test_move(top, "push")
	if sim.find_run(top).is_open():
		assert_string_contains(str(sim.test_move(top, "push")["error"]), "top of the ladder")
	assert_false(sim.test_move(top, "fly")["ok"])


func test_the_market_errand_is_played_out_by_hugh_and_reported() -> void:
	var sim := _sim([_scores(10, {"charisma": 13})])
	var testing_left := sim.bookings_left("testing")
	var run_id := _book(sim, "a1", "market", "market_errand")
	assert_string_contains(str(sim.test_move(run_id, "push")["error"]), "market", "the clerk cannot watch it (R4-4)")
	assert_eq(sim.room_of(sim.find_adventurer("a1")), "market")
	assert_eq(sim.bookings_left("testing"), testing_left - 1, "Hugh's time: a Testing Room booking")
	sim.end_day()
	var run := sim.find_run(run_id)
	assert_false(run.is_open())
	assert_eq(run.called_by, "hugh_tallis")
	assert_false(str(run.result["reading"]).is_empty())
	var notices := sim.take_notices().filter(func(notice: Dictionary) -> bool: return notice["type"] == "test_report")
	assert_eq(notices.size(), 1, "the report on the desk the next morning")
	assert_string_contains(str((notices[0]["report"] as Dictionary)["lines"].back()), "H. Tallis")


func test_a_test_left_open_is_played_out_by_its_proctor_overnight() -> void:
	var sim := _sim([_scores(13)])
	var run_id := _book(sim, "a1", "yard", "lift")
	_move(sim, run_id, "push")
	sim.end_day()
	var run := sim.find_run(run_id)
	assert_false(run.is_open())
	assert_eq(str(run.result["reading"]), "Good", "Jory pushes until a step fails, then stops")
	assert_eq(run.called_by, "jory_brask")
	assert_eq(sim.find_adventurer("a1").reports[0]["kind"], "test")


func test_the_view_hides_the_scores() -> void:
	var sim := _sim([_scores(13)])
	var run_id := _book(sim, "a1", "yard", "lift")
	_move(sim, run_id, "push")
	var view: Dictionary = sim.run_view(sim.find_run(run_id))
	for row: Dictionary in view["log"]:
		for hidden: String in ["score", "noise", "risk", "harm_roll", "threshold"]:
			assert_false(row.has(hidden), hidden)
	assert_string_contains(str(view["log"][0]["label"]), "Below average or better")
	assert_eq(str(view["advised"]), "push")
	assert_string_contains(str(view["advice"]), "Jory Brask")


func test_tuning_keys_start_where_the_plan_says() -> void:
	var tuning := Tuning.from_file("res://data/tuning.json")
	assert_true(bool(tuning.value("tests.enabled")))
	assert_eq((tuning.value("tests.steps") as Array).map(func(step: Variant) -> int: return int(step)),
		[8, 10, 12, 14, 16, 18, 20])
	assert_eq(tuning.get_int("tests.risk_per_step_over"), 15)
	assert_eq([tuning.get_int("tests.raw_growth_at"), tuning.get_int("tests.raw_score_under")], [50, 14])
	assert_eq([tuning.get_int("tests.nerve_courage_under"), tuning.get_int("tests.nerve_ambition_at")], [40, 60])
	assert_eq([tuning.get_int("tests.often_count"), tuning.get_int("tests.often_days")], [3, 14])
	assert_false(bool(H.brief_tuning().value("tests.enabled")), "off in the fixture, so play is unchanged")


func test_every_attribute_has_two_or_three_formats() -> void:
	var data := H.content_data()
	assert_eq(data.test_order.size(), 18, "ATT-2")
	for attribute_name: String in Attributes.NAMES:
		var count := data.test_order.filter(func(id: String) -> bool: return data.tests[id]["attribute"] == attribute_name).size()
		assert_between(count, 2, 3, attribute_name)
	assert_eq(AttributeTests.validate(data), [] as Array[String])


func test_f3_shows_each_step_with_its_score_and_noise() -> void:
	var sim := _sim([_scores(13)])
	var run_id := _book(sim, "a1", "yard", "lift")
	_move(sim, run_id, "push")
	_move(sim, run_id, "call")
	var text := "\n".join(DebugText.exam_lines(sim.debug_view(), {}))
	assert_string_contains(text, "EXAMS AND TESTS")
	assert_string_contains(text, "lift 1: 13 vs 8 (noise +0) passed")
	assert_string_contains(text, "Strength: at least Below average")
