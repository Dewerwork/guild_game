extends GutTest
## One model for everyone (architecture 2.2): an adventurer and a member of
## staff are both a Person, and what Person holds is saved and classified
## through its own tables.

const H := preload("res://tests/helpers.gd")


func test_an_adventurer_and_a_member_of_staff_are_both_people() -> void:
	var sim := Simulation.new(H.content_data(), 1)
	var everyone: Array[Person] = []
	everyone.assign(sim.adventurers)
	everyone.append_array(sim.staff.values())
	assert_gt(everyone.size(), 10)
	for person: Person in everyone:
		assert_false(person.id.is_empty())
		assert_false(person.name.is_empty(), person.id)
		assert_false(person.people.is_empty(), "%s has a people" % person.id)
		assert_gt(person.age, 0, "%s has an age" % person.id)
		for spirit: int in [person.loyalty, person.morale, person.trust, person.liking]:
			assert_between(spirit, 0, 100)


func test_a_base_classs_tables_are_merged_with_the_classs_own() -> void:
	for person: Person in [Adventurer.new(), Staff.new()]:
		var kinds := FieldKinds.of(person)
		assert_eq(str(kinds["loyalty"]), "now", "from Person's table")
		assert_true(kinds.has("notes"), "from the class's own")
		assert_true(SaveState.skipped_of(person).has("name"), "from Person's table")
		assert_false(SaveState.saved_names(person).has("name"))
		assert_true(SaveState.saved_names(person).has("loyalty"))
	assert_true(SaveState.skipped_of(Adventurer.new()).has("sheet"))
	assert_true(SaveState.skipped_of(Staff.new()).has("def"))


func test_spirits_move_within_0_to_100_and_say_how_far_they_went() -> void:
	for person: Person in [Adventurer.new(), Staff.new()]:
		person.loyalty = 95
		person.morale = 3
		var moved := person.shift({"loyalty": 10, "morale": -10, "trust": 4})
		assert_eq([person.loyalty, person.morale, person.trust, person.liking], [100, 0, 54, 50])
		assert_eq(moved, {"loyalty": 5, "morale": -3, "trust": 4, "liking": 0})


func test_anyone_answers_for_their_temperament_from_their_record() -> void:
	var sim := Simulation.new(H.content_data(), 1)
	var member: Staff = sim.staff.values()[0]
	var scores: Dictionary = member.record()["temperament"]
	var trait_name := str(scores.keys()[0])
	assert_eq(member.temperament(trait_name, sim.tuning), int(scores[trait_name]))
	member.temperament_overrides[trait_name] = 7
	assert_eq(member.temperament(trait_name, sim.tuning), 7, "what a milestone changed wins")
	var adventurer := sim.adventurers[0]
	assert_eq(adventurer.record(), adventurer.sheet)
	assert_eq(Person.new().temperament("courage", sim.tuning), sim.tuning.get_int("temperament.default"))
