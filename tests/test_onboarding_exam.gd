extends GutTest
## Running an exam (lesson d4_mark): ordering one is the first step, and
## the lesson is done only once the clerk's own moves have run it to its
## end. An exam left open and played out at night does not count.

const O := preload("res://tests/onboarding_helpers.gd")


## The first morning from the fourth with the day-one applicant at home
## and free to sit an exam.
func _day_four() -> Array:
	var sim := O.tutorial()
	for day: int in range(4, 8):
		O.play_to(sim, day)
		O.ob(sim).settle()
		var who := O.ob(sim).role("day1_applicant")
		if who != null and who.is_offered(sim.knowledge):
			# The scripted clerk may have run one already: that is forgotten,
			# so this run is the one looked at.
			var ob := O.ob(sim)
			ob.seen.assign(ob.seen.filter(func(entry: Dictionary) -> bool: return not str(entry["what"]).begins_with("exam_run:")))
			return [sim, who]
	return [sim, null]


func test_ordering_is_not_running_and_the_last_move_is() -> void:
	var got := _day_four()
	var sim: Simulation = got[0]
	var who: Adventurer = got[1]
	assert_not_null(who, "the day-one applicant is home, free, and unexamined")
	if who == null:
		return
	var ran := {"kind": "exam_run", "arg": "day1_applicant"}
	var ordered := sim.order_exam(who.id, sim.data.rank_letter(1))
	assert_true(ordered["ok"], str(ordered))
	assert_false(Lessons.holds(O.ob(sim), ran), "ordered, not yet run")
	var run_id := int(ordered["run"]["id"])
	var ended := false
	for _i: int in range(40):
		var moved := sim.test_move(run_id, "hold")
		assert_true(moved["ok"], str(moved))
		if moved.has("report"):
			ended = true
			break
		assert_false(Lessons.holds(O.ob(sim), ran), "running, not yet signed")
	assert_true(ended, "the exam came to its end")
	assert_true(Lessons.holds(O.ob(sim), ran), "run to its end by the clerk")


func test_an_exam_played_out_at_night_is_not_run_by_the_clerk() -> void:
	var got := _day_four()
	var sim: Simulation = got[0]
	var who: Adventurer = got[1]
	if who == null:
		fail_test("the day-one applicant is never free")
		return
	var ordered := sim.order_exam(who.id, sim.data.rank_letter(1))
	assert_true(ordered["ok"])
	assert_true(sim.test_move(int(ordered["run"]["id"]), "hold")["ok"], "begun")
	sim.end_day()
	assert_false(Lessons.holds(O.ob(sim), {"kind": "exam_run", "arg": "day1_applicant"}), "finished at night, by no move of the clerk's")
