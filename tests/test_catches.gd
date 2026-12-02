extends GutTest
## What attribute tests catch (R4; RPT-5, R4-3): each format's catches, on a
## chance by the proctor's skill. A condition caught becomes known and writes
## condition_found with where "test", and its file line; the Long March finds
## Hob's knees and the Short Run does not. Dreads, a misfiled class, a brave
## face over low spirits and talents are caught too.

const H := preload("res://tests/helpers.gd")

## Tests on, everyone follows a request, and no harm unless a test asks for it.
const ON := {"tests.enabled": true, "requests.follow_base": 100, "tests.risk_per_step_over": 0}


## A sim with cast members from data/cast on the roster from day 1, and
## tests.json with any catch chances changed: {format id: chance row}.
func _cast_sim(ids: Array, chances: Dictionary = {}) -> Simulation:
	var cast: Array = []
	for sheet: Dictionary in GameData.read_cast("res://data/cast"):
		if ids.has(str(sheet["id"])):
			var copy := sheet.duplicate(true)
			copy["arrives_day"] = 0
			cast.append(copy)
	return H.quiet_sim({}, cast, ON, {"tests": _tests_doc(chances)})


func _sim(sheet: Dictionary, cls: String, chances: Dictionary = {}) -> Simulation:
	return H.quiet_sim({}, [H.adventurer("a1", cls, "D", sheet)], ON, {"tests": _tests_doc(chances)})


func _tests_doc(chances: Dictionary) -> Dictionary:
	var doc: Dictionary = GameData.read_json("res://data/tests.json")
	for def: Dictionary in doc["formats"]:
		if chances.has(def["id"]):
			for entry: Dictionary in def["catches"]:
				entry["chance"] = chances[def["id"]]
	return doc


func _played(sim: Simulation, id: String, room: String, format_id: String) -> TestRun:
	var out := sim.send_to_room(id, room, "test", format_id)
	assert_true(out["ok"], str(out))
	sim.end_day()
	return sim.find_run(int(out["run"]["id"]))


func _found(run: TestRun) -> Array:
	return (run.result["found"] as Array).map(func(target: Dictionary) -> String: return str(target["words"]))


func _knees(sim: Simulation) -> Dictionary:
	for cond: Dictionary in sim.find_adventurer("hob_garrity").conditions:
		if str(cond["id"]) == "old_knees":
			return cond
	return {}


func test_the_long_march_finds_hobs_knees() -> void:
	var sim := _cast_sim(["hob_garrity"])
	assert_false(sim.knowledge.knows_condition(_knees(sim)), "he stopped mentioning them years ago")
	var run := _played(sim, "hob_garrity", "yard", "long_march")
	assert_true(_found(run).has("bad knees"), str(_found(run)))
	assert_true(sim.knowledge.knows_condition(_knees(sim)), "known now")
	var found := sim.events.events.filter(func(event: Dictionary) -> bool: return event["type"] == "condition_found")
	assert_eq(found.size(), 1)
	assert_eq(str(found[0]["facts"]["where"]), "test", "R4-3")
	assert_eq(str(found[0]["facts"]["by"]), "jory_brask")
	assert_eq(str(found[0]["people"].get("clerk", "")), "had_them_seen", "the clerk sent him")
	var lines := sim.knowledge.entries.map(func(entry: Dictionary) -> String: return str(entry["words"]))
	assert_true(lines.has("Hob Garrity's bad knees showed in a test."), str(lines))
	assert_true(run.report["lines"].any(func(line: String) -> bool: return line.contains("bad knees")))


func test_the_short_run_does_not() -> void:
	var sim := _cast_sim(["hob_garrity"])
	var run := _played(sim, "hob_garrity", "yard", "short_run")
	assert_true(_found(run).is_empty())
	assert_false(sim.knowledge.knows_condition(_knees(sim)), "little; it misses chronic problems")
	assert_false(sim.events.events.any(func(event: Dictionary) -> bool: return event["type"] == "condition_found"))


func test_a_catch_misses_on_its_chance() -> void:
	var sim := _cast_sim(["hob_garrity"], {"long_march": [0, 0, 0, 0]})
	var run := _played(sim, "hob_garrity", "yard", "long_march")
	assert_true(_found(run).is_empty())
	assert_false(sim.knowledge.knows_condition(_knees(sim)))


func test_the_catch_chance_goes_by_the_proctors_skill() -> void:
	var defaults: Array = H.content_data().tests_meta["catch_by_skill"]
	var entry := {"find": "talent"}
	var by_skill: Array = [0, 1, 2, 3].map(func(skill: int) -> int: return AttributeTests.catch_chance(entry, skill, defaults))
	assert_eq(by_skill, defaults.map(func(chance: Variant) -> int: return int(chance)))
	assert_lt(int(by_skill[0]), int(by_skill[3]))
	assert_eq(AttributeTests.catch_chance({"chance": [40, 70, 100, 100]}, 2, defaults), 100, "a format's own row")


func test_the_wall_catches_a_fear_of_heights_and_says_why_it_read_low() -> void:
	var sim := _sim({"dreads": ["flying"], "attributes": {"strength": 14}}, "Fighter")
	var run := _played(sim, "a1", "yard", "wall")
	assert_true(_found(run).has("fear of heights"))
	assert_true((run.result["reasons"] as Array).has("Froze halfway up. Afraid of heights."))
	var warning: Dictionary = sim.find_adventurer("a1").warnings[0]
	assert_eq(str(warning["kind"]), "dread")
	assert_eq(warning["tags"], ["flying"], "it bears on flying work (RPT-7)")


func test_the_sand_tray_sees_a_countryman_filed_as_something_else() -> void:
	var sim := _cast_sim(["bram_oxley"], {"sand_tray": [100, 100, 100, 100]})
	var run := _played(sim, "bram_oxley", "testing", "sand_tray")
	assert_true(_found(run).has("more Druid than Barbarian, by the look of it"), str(_found(run)))
	assert_true(sim.find_adventurer("bram_oxley").warnings.is_empty(), "a class is not a warning")


func test_talents_show_under_pressure() -> void:
	var sim := _sim({"talents": ["hold_the_line"]}, "Paladin", {"rope": [100, 100, 100, 100]})
	var run := _played(sim, "a1", "yard", "rope")
	assert_true(_found(run).has("hold the line"))


func test_a_brave_face_over_low_spirits() -> void:
	var sim := _sim({"masks_morale": true}, "Fighter", {"staged_lie": [100, 100, 100, 100]})
	var run := _played(sim, "a1", "testing", "staged_lie")
	assert_true(_found(run).has("a brave face over low spirits"))


func test_a_condition_already_known_is_not_found_again() -> void:
	var sim := _cast_sim(["hob_garrity"])
	var knees := _knees(sim)
	sim.knowledge.file_condition(knees)
	knees["hidden"] = false
	var run := _played(sim, "hob_garrity", "yard", "long_march")
	assert_false(_found(run).has("bad knees"))
	assert_false(sim.events.events.any(func(event: Dictionary) -> bool: return event["type"] == "condition_found"))
