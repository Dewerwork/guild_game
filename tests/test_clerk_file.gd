extends GutTest
## The clerk's side is kept apart from the truth (architecture 2.4): which
## conditions are on file, which the file can name, and which memories the
## clerk has been told of live in ClerkKnowledge, not in the records
## themselves.

const H := preload("res://tests/helpers.gd")


func _sim() -> Simulation:
	return H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D"), H.adventurer("a2", "Fighter", "D")])


func _give(sim: Simulation, id: String, condition_id: String) -> Dictionary:
	var who := sim.find_adventurer(id)
	var def := sim.data.condition_def(condition_id)
	return who.add_condition(def, str((def["places"] as Array)[0]), 1, "own")


func test_a_condition_holds_only_the_truth() -> void:
	var sim := _sim()
	var cond := _give(sim, "a1", "cracked_ribs")
	assert_false(cond.has("known") or cond.has("named"), "the clerk's side is not in the record")
	assert_eq(str(cond["holder"]), "a1")
	assert_true(cond.has("hidden"), "what they hide is truth, and stays")


func test_the_file_knows_names_and_forgets_a_condition() -> void:
	var sim := _sim()
	var file := sim.knowledge
	var who := sim.find_adventurer("a1")
	var ribs := _give(sim, "a1", "cracked_ribs")
	var same_uid_elsewhere := _give(sim, "a2", "cracked_ribs")
	assert_eq(int(ribs["uid"]), int(same_uid_elsewhere["uid"]), "uids are each person's own")
	assert_false(file.knows_condition(ribs))
	assert_true(who.known_conditions(file).is_empty())
	assert_true(who.is_barred() or not bool(ribs["bars_dispatch"]), "the truth bars them whether or not it is known")
	file.file_condition(ribs)
	assert_true(file.knows_condition(ribs))
	assert_false(file.knows_condition(same_uid_elsewhere), "someone else's condition with the same uid is not on file")
	assert_eq(who.known_conditions(file), [ribs] as Array[Dictionary])
	assert_true(file.condition_named(ribs), "named unless the file says it cannot")
	file.name_condition(ribs, false)
	assert_false(file.condition_named(ribs))
	file.name_condition(ribs, true)
	assert_true(file.conditions_unnamed.is_empty(), "nothing is kept once it can be named")
	file.name_condition(ribs, false)
	file.forget_condition(ribs)
	assert_false(file.knows_condition(ribs))
	assert_true(file.conditions_on_file.is_empty() and file.conditions_unnamed.is_empty(), "a condition that is gone leaves nothing")
	var cause := {"name": "A fall", "place": "body"}
	file.file_condition(cause)
	assert_false(file.knows_condition(cause), "something that is nobody's condition is never on file")
	assert_true(file.condition_named(cause))


func test_someone_arrives_with_what_they_do_not_hide_on_file() -> void:
	var sim := Simulation.new(H.content_data(), 1)
	var seen := 0
	for adventurer: Adventurer in sim.adventurers:
		for cond: Dictionary in adventurer.conditions:
			assert_eq(sim.knowledge.knows_condition(cond), not bool(cond["hidden"]), "%s's %s" % [adventurer.id, cond["id"]])
			seen += 1
	assert_gt(seen, 0, "someone in the content starts with a condition")


func test_what_the_clerk_was_told_is_kept_by_the_clerk_and_survives_a_load() -> void:
	var sim := _sim()
	var file := sim.knowledge
	assert_true(file.told_by("a1").is_empty())
	file.note_told("a1", 7)
	assert_true(file.told_by("a1").has(7))
	assert_false(file.told_by("a2").has(7))
	file.file_condition(_give(sim, "a1", "cracked_ribs"))
	var loaded := Simulation.from_save(sim.data, sim.snapshot())
	assert_true(loaded.knowledge.told_by("a1").has(7))
	assert_true(loaded.knowledge.knows_condition(loaded.find_adventurer("a1").conditions[0]))
	for memory: Dictionary in loaded.find_adventurer("a1").memories:
		assert_false(memory.has("told_clerk"))


func test_an_exam_on_file_says_whether_it_was_passed_by_its_band() -> void:
	for margin: int in range(-3, 4):
		assert_eq(Exams.passed_band(Exams.band(margin)), Exams.passed(margin), "margin %d" % margin)
