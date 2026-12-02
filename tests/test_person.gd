extends GutTest
## One model for everyone (architecture 2.2): an adventurer and a member of
## staff are both a Person, and what Person holds is saved and classified
## through its own tables.

const H := preload("res://tests/helpers.gd")


func test_an_adventurer_and_a_member_of_staff_are_both_people() -> void:
	var sim := Simulation.new(H.content_data(), 1)
	var everyone := People.everyone(sim)
	assert_eq(everyone.size(), sim.adventurers.size() + sim.staff.size())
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


func test_staff_carry_what_every_person_has_and_it_is_saved() -> void:
	var sim := Simulation.new(H.content_data(), 1)
	var member: Staff = sim.staff.values()[0]
	assert_true(member.alive)
	assert_eq([member.memories.size(), member.conditions.size(), member.relations.size(), member.coin], [0, 0, 0, 0])
	member.coin = 12
	member.set_flag("made_up")
	var cond := member.add_condition(sim.data.conditions.values()[0], "town", 1, "test")
	assert_eq(member.find_condition(int(cond["uid"])), cond)
	var loaded := Simulation.from_save(H.content_data(), sim.snapshot())
	var again: Staff = loaded.staff[member.id]
	assert_eq(again.coin, 12)
	assert_has(again.flags, "made_up")
	assert_eq(again.conditions.size(), 1)
	assert_eq(again.next_condition_uid, member.next_condition_uid)


func test_the_rules_for_memory_and_reactions_take_any_person() -> void:
	var sim := Simulation.new(H.content_data(), 1)
	var member: Staff = sim.staff.values()[0]
	var event := {"id": 1, "day": 1, "type": "signed_on", "size": 2, "people": {member.id: "signed"}, "facts": {},
		"quest": "", "witnesses": []}
	var feeling := Memory.appraise(member, event, "signed", sim.data.appraisal, sim.tuning)
	assert_gt(int(feeling["valence"]), 0, "a member of staff can be asked how an event would feel")
	assert_eq(Reactions.fire(member, "no_such_event", {}), Reactions.NOTHING)
	assert_eq(Relations.is_kin(member, sim.adventurers[0]), false)


func test_anyone_is_found_by_id_whichever_list_they_are_in() -> void:
	var sim := Simulation.new(H.content_data(), 1)
	var adventurer := sim.adventurers[0]
	var member: Staff = sim.staff.values()[0]
	assert_eq(People.find(sim, adventurer.id), adventurer)
	assert_eq(People.find(sim, member.id), member)
	assert_null(People.find(sim, "nobody_at_all"))
	assert_eq(People.name_of(sim, member.id), member.name)
	assert_eq(People.name_of(sim, "nobody_at_all"), "nobody_at_all")
	member.gone = true
	assert_eq(People.find(sim, member.id), member, "someone who has left is still found")
	var ids := {}
	for person: Person in People.everyone(sim):
		assert_false(ids.has(person.id), "%s is one person" % person.id)
		ids[person.id] = true
