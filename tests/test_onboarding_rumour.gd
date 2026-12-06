extends GutTest
## The rumour to set right (lesson d6_correct): from the day start.json's
## "wrong_story" gives, someone in town who has heard of the second party
## has it wrong in one soft fact, so the lesson always has something to
## correct. The guide marks that person (holder:party_b), and asking them
## what the talk is brings the file's correction onto the sheet.

const O := preload("res://tests/onboarding_helpers.gd")


## The week played by the clerk who follows the guide, to the morning of
## the story's day, and settled once.
func _on_the_day() -> Simulation:
	var sim := O.tutorial()
	var record: Dictionary = O.ob(sim).start()["wrong_story"]
	O.play_to(sim, int(record["from_day"]))
	O.ob(sim).settle()
	return sim


func test_someone_has_the_story_wrong_on_its_day() -> void:
	var sim := _on_the_day()
	var ob := O.ob(sim)
	assert_true(Lessons.holds(ob, {"kind": "rumour_wrong", "arg": "party_b"}), "a wrong version is in town")
	var before := sim.beliefs.rows.size()
	ob.settle()
	assert_eq(sim.beliefs.rows.size(), before, "staged once: settling again adds nothing")


func test_the_guide_marks_the_one_who_has_it_and_the_correction_follows() -> void:
	var sim := _on_the_day()
	var ob := O.ob(sim)
	var marked := Lessons._targets(ob, {"points_at": ["holder:party_b"]})
	assert_eq(marked.size(), 1, "someone is marked")
	var holder := str(marked[0]).trim_prefix("chat:")
	assert_true(str(marked[0]).begins_with("chat:") and sim.find_adventurer(holder) != null, "as someone to talk to: %s" % [marked])
	assert_true(sim.talk(holder)["ok"])
	var key := Simulation.chat_key(holder)
	var offered := false
	for _i: int in range(4):
		var ids: Array = (sim.conversation_view(key)["choices"] as Array).map(func(choice: Dictionary) -> String: return str(choice["id"]))
		if ids.any(func(id: String) -> bool: return id.begins_with("correct:")):
			offered = true
			break
		assert_true(sim.ask(key, "talk", "warm")["ok"], "asked what the talk is")
	assert_true(offered, "asked what the talk is, they tell it, and the file's correction is on offer")


func test_a_week_without_the_tutorial_stages_nothing() -> void:
	var sim := O.plain()
	assert_null(sim.onboarding, "no week, no staging")


## The guide rings What's the talk? for that same person, and the wrong
## story is the first thing they tell, so one ask is enough.
func test_one_ask_of_the_marked_person_brings_the_correction() -> void:
	var sim := _on_the_day()
	var ob := O.ob(sim)
	var marked := Lessons._targets(ob, {"points_at": ["holder_ask:party_b", "holder:party_b"]})
	assert_eq(marked.size(), 2, "the ask and the person: %s" % [marked])
	if marked.size() < 2:
		return
	var holder := str(marked[1]).trim_prefix("chat:")
	assert_eq(str(marked[0]), "ask_of:%s:talk" % holder, "asked of that same person")
	assert_true(sim.talk(holder)["ok"])
	var key := Simulation.chat_key(holder)
	assert_true(sim.ask(key, "talk", "warm")["ok"])
	var ids: Array = (sim.conversation_view(key)["choices"] as Array).map(func(choice: Dictionary) -> String: return str(choice["id"]))
	assert_true(ids.any(func(id: String) -> bool: return id.begins_with("correct:")), "the first story told is the wrong one: %s" % [ids])
