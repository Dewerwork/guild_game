extends GutTest
## The party exam and charters (R6; PTY-6, SOC-3, R6-1, R6-2): three drills
## over two days, judged by Jory and Hugh; a pass charters the party with a
## name chosen on the run's own generator, the same on replay; the board's
## notice; the screen's quick pick; and the morale cost of sending part of a
## chartered party, unless the rest are hurt or dead.

const H := preload("res://tests/helpers.gd")

const ON := {"drills.enabled": true, "requests.follow_base": 100, "drills.harm_percent": 0, "drills.rush_harm_percent": 0,
	"calendar.months_in_campaign": 2}
const GOOD := ["maren_voss", "tamsin_ferrow", "edda_quill", "hob_garrity"]


func _cast_sim(overrides: Dictionary = {}) -> Simulation:
	var cast: Array = []
	for sheet: Dictionary in GameData.read_cast("res://data/cast"):
		if GOOD.has(str(sheet["id"])) or str(sheet["id"]) == "ivo_kesh":
			var copy := sheet.duplicate(true)
			copy["arrives_day"] = 0
			cast.append(copy)
	var all := ON.duplicate()
	all.merge(overrides, true)
	return H.quiet_sim({}, cast, all)


func _exam(sim: Simulation, ids: Array = GOOD) -> TestRun:
	var out := sim.order_party_exam(ids)
	assert_true(out["ok"], str(out))
	var run := sim.find_run(int(out["run"]["id"]))
	sim.end_day()
	assert_true(run.is_open(), "still under way on the second day")
	sim.end_day()
	return run


func test_the_party_exam_is_two_days_judged_by_jory_and_hugh() -> void:
	var sim := _cast_sim()
	var budget := sim.money.desk_budget
	var out := sim.order_party_exam(GOOD)
	assert_eq(budget - sim.money.desk_budget, 50, "drills.party_exam_cost")
	var run_id := int(out["run"]["id"])
	assert_string_contains(str(sim.test_move(run_id, "hold")["error"]), "judge the party exam", "not the clerk's to play")
	sim.end_day()
	assert_true(sim.find_adventurer("maren_voss").is_busy(), "busy both days")
	assert_eq(sim.room_of(sim.find_adventurer("maren_voss")), "yard")
	sim.end_day()
	var run := sim.find_run(run_id)
	assert_false(run.is_open())
	assert_true(run.report["lines"].any(func(line: String) -> bool: return line.contains("J. Brask")))
	assert_true(run.report["lines"].any(func(line: String) -> bool: return line.contains("H. Tallis")), "both sign it")


func test_a_pass_charters_the_party() -> void:
	var sim := _cast_sim()
	var run := _exam(sim)
	assert_true(bool(run.result["passed"]), str(run.result))
	assert_eq(sim.charters.size(), 1)
	var charter: Dictionary = sim.charters[0]
	assert_true(sim.data.charter_names.has(str(charter["name"])), "a name from the list (R6-2)")
	assert_eq(charter["members"], GOOD)
	assert_gt(int(charter["rank"]), 0)
	var events := sim.events.events.filter(func(event: Dictionary) -> bool: return event["type"] == "chartered")
	assert_eq(events.size(), 1)
	assert_eq(int(events[0]["size"]), 3)
	assert_eq(str(events[0]["facts"]["name"]), str(charter["name"]))
	var notices := sim.take_notices().filter(func(notice: Dictionary) -> bool: return notice["type"] == "chartered")
	assert_eq(notices.size(), 1, "for the board's notices corner")
	var view: Array = sim.view()["charters"]
	assert_eq(str(view[0]["name"]), str(charter["name"]))
	assert_false(sim.order_party_exam(GOOD)["ok"], "chartered already")


func test_a_party_that_does_not_pass_is_not_chartered() -> void:
	var sim := _cast_sim({"drills.party_exam_pass_marks": 99})
	var run := _exam(sim)
	assert_false(bool(run.result["passed"]))
	assert_true(sim.charters.is_empty())
	assert_true(run.report["lines"].any(func(line: String) -> bool: return line.contains("Not passed")))


func test_the_name_is_the_same_on_replay() -> void:
	var sim := _cast_sim()
	_exam(sim)
	var replay := _cast_sim()
	for action: Dictionary in sim.action_log:
		replay.apply_action(action)
	assert_eq(str(replay.charters[0]["name"]), str(sim.charters[0]["name"]))


func test_sending_part_of_a_chartered_party_costs_those_sent() -> void:
	var sim := _cast_sim()
	_exam(sim)
	var split := sim.charter_split_cost(["maren_voss", "tamsin_ferrow"])
	assert_eq(split.size(), 1)
	assert_eq(int(split[0]["morale"]), -3)
	assert_true(sim.charter_split_cost(GOOD).is_empty(), "the whole party costs nothing")
	assert_true(sim.charter_split_cost(["ivo_kesh"]).is_empty(), "nor someone from outside it")
	var maren := sim.find_adventurer("maren_voss")
	var tamsin := sim.find_adventurer("tamsin_ferrow")
	var hob := sim.find_adventurer("hob_garrity")
	var before := [maren.morale, tamsin.morale, hob.morale]
	sim._split_charters(["maren_voss", "tamsin_ferrow"])
	assert_eq([maren.morale, tamsin.morale, hob.morale], [before[0] - 3, before[1] - 3, before[2]], "those sent, not those left")


func test_no_cost_when_the_rest_are_hurt_or_dead() -> void:
	var sim := _cast_sim()
	_exam(sim)
	var edda := sim.find_adventurer("edda_quill")
	var hob := sim.find_adventurer("hob_garrity")
	edda.alive = false
	hob.injure(Adventurer.Condition.HURT, sim.tuning, "test", sim.calendar.day, sim.knowledge)
	assert_false(sim.charter_split_cost(["maren_voss", "tamsin_ferrow"]).is_empty(), "the form cannot know of a death nobody reported")
	assert_true(sim.charter_split_cost(["maren_voss", "tamsin_ferrow"], true).is_empty(), "the rule itself goes by the truth")
	edda.on_roster = false
	assert_true(sim.charter_split_cost(["maren_voss", "tamsin_ferrow"]).is_empty(), "R6-1's exceptions, once the death is known")
	hob.conditions.clear()
	assert_false(sim.charter_split_cost(["maren_voss", "tamsin_ferrow"]).is_empty(), "a healthy one left out still counts")


func test_dispatching_part_of_a_charter_takes_the_morale() -> void:
	var sim := _cast_sim()
	_exam(sim)
	H.end_days(sim, 1)
	var maren := sim.find_adventurer("maren_voss")
	H.post(sim, "q1", "D")
	var before := maren.morale
	var out := H.send(sim, "q1", ["maren_voss"])
	assert_true(out["ok"], str(out))
	assert_lt(maren.morale, before, "sent without the rest")
