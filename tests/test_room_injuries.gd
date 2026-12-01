extends GutTest
## Someone hurt in one of the guild's rooms goes straight to the infirmary.
## Every room's injuries get bed rest when a bed is free, and the bed is billed
## by the injury just taken, never by an older one: whoever paid for an exam,
## and the adventurer for a test, drill, reading or training, even one the desk
## ordered (README, "Rules the brief left open").

const H := preload("res://tests/helpers.gd")
const E := preload("res://tests/test_exams.gd")
const I := preload("res://tests/test_infirmary.gd")
const C := preload("res://tests/test_conditions.gd")

## Requests followed; drills, readings and accidents switched on and certain.
const ON := {"requests.follow_base": 100, "drills.enabled": true, "magic.enabled": true,
	"calendar.months_in_campaign": 3, "drills.harm_percent": 100, "drills.rush_harm_percent": 100,
	"wards.accident_percent": 100, "wards.lapsed_death_percent": 0}
const ATTRIBUTES := {"strength": 12, "dexterity": 12, "constitution": 12, "intelligence": 12, "wisdom": 12,
	"charisma": 10}


## Two people; a1 is the frailer, so a drill's harm falls on them.
func _sim(classes: Array) -> Simulation:
	var people: Array = []
	for i: int in range(classes.size()):
		var attributes := ATTRIBUTES.duplicate()
		if i == 0:
			attributes["constitution"] = 6
		people.append(H.adventurer("a%d" % (i + 1), classes[i], "D", {"attributes": attributes}))
	return H.quiet_sim({}, people, ON)


func _drill(sim: Simulation) -> TestRun:
	var out := sim.order_drill("carry", ["a1", "a2"])
	assert_true(out["ok"], str(out))
	var run := sim.find_run(int(out["run"]["id"]))
	var guard := 0
	while run.is_open() and guard < 10:
		sim.test_move(run.id, "hold")
		guard += 1
	return run


func _read(sim: Simulation) -> TestRun:
	var out := sim.send_to_room("a1", "magic", "reading", "circle")
	assert_true(out["ok"], str(out))
	var run := sim.find_run(int(out["run"]["id"]))
	var guard := 0
	while run.is_open() and guard < 12:
		sim.test_move(run.id, "hold")
		guard += 1
	return run


## The condition a room wrote with this source prefix, such as "drill:".
static func _injury_from(adventurer: Adventurer, prefix: String) -> Dictionary:
	for cond: Dictionary in adventurer.conditions:
		if str(cond["source"]).begins_with(prefix):
			return cond
	return {}


func test_a_drill_injury_gets_bed_rest_when_a_bed_is_free() -> void:
	var sim := _sim(["Fighter", "Fighter"])
	var run := _drill(sim)
	assert_eq(run.harm_uids.size(), 1, "the drill hurt someone")
	var hurt := sim.find_adventurer("a1")
	var injury := hurt.find_condition(run.harm_uids[0])
	assert_false(injury.is_empty(), "a1, the frailer, took it")
	assert_true((injury["treated"] as Array).has("rest"), "bed rest, as for an exam, a test or training")
	assert_true(hurt.in_bed)


func test_a_reading_injury_gets_bed_rest_when_a_bed_is_free() -> void:
	var sim := _sim(["Wizard"])
	_read(sim)
	var hurt := sim.find_adventurer("a1")
	var injury := _injury_from(hurt, "reading:")
	assert_false(injury.is_empty(), "the circle burned them")
	assert_true((injury["treated"] as Array).has("rest"), "bed rest, as for an exam, a test or training")
	assert_true(hurt.in_bed)


func test_the_bed_is_billed_by_the_new_injury_not_an_older_one() -> void:
	var sim := _sim(["Fighter", "Fighter"])
	I.from_quest(sim, "a1", "hurt")
	_drill(sim)
	var hurt := sim.find_adventurer("a1")
	assert_true(hurt.in_bed)
	assert_eq(hurt.bed_payer, "a1", "the drill's injury is theirs to pay for, though an older quest wound is the desk's")


func test_an_exam_the_desk_paid_for_bills_the_desk_even_with_an_older_injury_of_their_own() -> void:
	var hurt_rows := E.LOSE.duplicate()
	hurt_rows["exams.harm_guild"] = [[100, 0, 0], [100, 0, 0], [100, 0, 0], [100, 0, 0]]
	var all := {"requests.follow_base": 100}
	all.merge(hurt_rows, true)
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Rogue", "E")], all)
	# Not a "hurt": the exam's own hurt would be folded into an older one.
	C.give(sim, "a1", "sprained_ankle")
	var run_id := int(sim.order_exam("a1", "E")["run"]["id"])
	E.play_out(sim, run_id)
	var adventurer := sim.find_adventurer("a1")
	assert_eq(sim.find_run(run_id).paid_by, "desk")
	assert_true(adventurer.in_bed)
	assert_eq(adventurer.bed_payer, "desk", "the exam's injury goes on the desk, whoever paid for the older one")


func test_a_desk_ordered_drill_injury_is_the_adventurers_to_pay() -> void:
	var sim := _sim(["Fighter", "Fighter"])
	_drill(sim)
	var hurt := sim.find_adventurer("a1")
	var injury := _injury_from(hurt, "drill:")
	assert_false(injury.is_empty())
	assert_eq(sim._payer_for(hurt, injury), "a1", "a recorded decision: only quests and exams bill the desk")
