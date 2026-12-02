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
