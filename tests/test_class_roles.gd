extends GutTest
## One list of which classes are martial (data/class_roles.json), with Rogue
## only partly martial, and staff who may see it otherwise: Jory Brask does not
## count a Rogue as a fighter, where everyone else on the staff does.

const H := preload("res://tests/helpers.gd")


func _sim() -> Simulation:
	return H.quiet_sim({}, [H.adventurer("a1", "Rogue", "D"), H.adventurer("a2", "Fighter", "D"),
		H.adventurer("a3", "Wizard", "D")], {})


func test_the_guilds_list_counts_a_rogue_as_partly_martial() -> void:
	assert_true(ClassRoles.is_martial("Fighter"))
	assert_true(ClassRoles.is_martial("Fighter", false), "fully martial, whoever is counting")
	assert_true(ClassRoles.is_martial("Rogue"), "partly martial counts by default")
	assert_false(ClassRoles.is_martial("Rogue", false), "but not for anyone who counts only the fully martial")
	assert_false(ClassRoles.is_martial("Wizard"))


func test_jory_does_not_count_a_rogue_but_the_rest_of_the_staff_do() -> void:
	var sim := _sim()
	var rogue := sim.find_adventurer("a1")
	var fighter := sim.find_adventurer("a2")
	var jory: Staff = sim.staff["jory_brask"]
	var hugh: Staff = sim.staff["hugh_tallis"]
	assert_false(Bias.counts_partly_martial(jory), "his sheet says so")
	assert_false(Bias.is_martial(rogue, jory), "a Rogue is glass to Jory")
	assert_true(Bias.is_martial(rogue, hugh), "Hugh goes by the guild's list")
	assert_true(Bias.is_martial(fighter, jory))
	assert_true(Bias.is_martial(fighter, hugh))


func test_a_rogue_still_leans_to_the_yard_like_a_fighter() -> void:
	var sim := _sim()
	var rogue := Rooms.day_weights(sim.find_adventurer("a1"), sim.tuning)
	var fighter := Rooms.day_weights(sim.find_adventurer("a2"), sim.tuning)
	var wizard := Rooms.day_weights(sim.find_adventurer("a3"), sim.tuning)
	assert_eq(rogue["yard"], fighter["yard"])
	assert_gt(int(rogue["yard"]), int(wizard["yard"]))


func test_the_list_and_the_staff_field_are_checked() -> void:
	var data := H.content_data()
	assert_eq(ClassRoles.validate(data), [] as Array[String], "data/class_roles.json is sound")
	var problems := ClassRoles.validate_doc({"martial": ["Fighter", "Knight"], "partly_martial": ["Fighter"], "casters": []},
		data.classes)
	assert_true(problems.any(func(p: String) -> bool: return p.contains("unknown class, Knight")), str(problems))
	assert_true(problems.any(func(p: String) -> bool: return p.contains("both martial and partly_martial")), str(problems))
	assert_true(problems.any(func(p: String) -> bool: return p.contains("unknown list, casters")), str(problems))
	for record: Dictionary in data.staff_defs:
		if str(record["id"]) == "jory_brask":
			record["counts_partly_martial"] = "no"
	assert_true(Staff.validate(data).any(func(p: String) -> bool: return p.contains("counts_partly_martial")),
		"a staff sheet's counts_partly_martial must be true or false")
