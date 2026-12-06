extends GutTest
## Spending the rest of the candles: once the day's lessons are over and
## candles remain, the note says to send a party out on a job people are
## free for, or someone to train, before it says to see another client
## or to end the day.

const O := preload("res://tests/onboarding_helpers.gd")


## The morning of `day`, with every lesson on offer let go, so the note
## shows its standing guidance.
func _lessons_over(day: int) -> Simulation:
	var sim := O.tutorial()
	O.play_to(sim, day)
	var ob := O.ob(sim)
	ob.settle()
	for _round: int in range(3):
		for _i: int in range(60):
			if Lessons.offered(ob).is_empty():
				break
			Lessons.let_go(ob)
		# The parties home are heard first: that is the note's own order.
		for party: Dictionary in sim.view()["waiting_debrief"]:
			sim.debrief(int(party["id"]))
			sim.end_debrief(int(party["id"]))
	return sim


func test_a_job_people_are_free_for_comes_before_the_end_of_the_day() -> void:
	var shown := 0
	for day: int in range(2, 7):
		var sim := _lessons_over(day)
		var ob := O.ob(sim)
		if not Lessons.offered(ob).is_empty() or sim.calendar.slots_left == 0:
			continue
		var standing := Lessons.standing(ob)
		var slips := ob.spare_slips()
		if slips.is_empty() or str(standing.get("id", "")) == "home":
			continue
		shown += 1
		assert_eq(str(standing["id"]), "spend_quest", "day %d: send a party out, not end the day" % day)
		assert_true((standing["points_at"] as Array).has("slip:%s" % slips[0]), "day %d: the job's slip is marked: %s" % [day, standing["points_at"]])
	assert_gt(shown, 0, "on some day a posted job had people free for it")


func test_after_training_is_taught_someone_free_is_sent_to_train() -> void:
	var sim := _lessons_over(5)
	var ob := O.ob(sim)
	assert_true(ob.count_acts("send_to_room", true) > 0, "training was taught on day four")
	var idle := Lessons._idle(ob)
	if idle.is_empty() or not ob.spare_slips().is_empty():
		pass_test("nobody free to train, or a job comes first")
		return
	var standing := Lessons.standing(ob)
	if str(standing.get("id", "")) == "home":
		pass_test("someone at the counter comes first")
		return
	assert_eq(str(standing["id"]), "spend_train")
	assert_true((standing["points_at"] as Array).has("person:%s" % idle), str(standing["points_at"]))


func test_with_nothing_to_spend_on_it_the_note_goes_on_to_the_counter() -> void:
	var sim := _lessons_over(2)
	var ob := O.ob(sim)
	sim.board.clear()
	sim.desk_slips.clear()
	for person: Adventurer in sim.adventurers:
		person.resting = true
	var standing := Lessons.standing(ob)
	assert_true(str(standing.get("id", "")) in ["home", "client", "applicant", "end"], "nothing to spend them on: %s" % standing.get("id", ""))
