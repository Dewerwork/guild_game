extends GutTest
## The Infirmary in the event log (next build plan, step A): conditions found,
## treatments ended, the clerk's signature over Sister Thole's advice,
## conditions getting worse, and deaths in town, each written once with its
## parts, facts and size, and remembered by the people in it.

const H := preload("res://tests/helpers.gd")
const C := preload("res://tests/test_conditions.gd")
const I := preload("res://tests/test_infirmary.gd")

## Requests always followed, unless a test says otherwise.
const FOLLOW := {"requests.follow_base": 100}
## Every exam round lost, and every loss kills.
const DEADLY := {"exams.base": -1000, "exams.chance_min": 0,
	"exams.harm_guild": [[0, 0, 100], [0, 0, 100], [0, 0, 100], [0, 0, 100]]}


func _sim(sheets: Array = [{}], overrides: Dictionary = {}, extras: Dictionary = {}) -> Simulation:
	var people: Array = []
	for i: int in range(sheets.size()):
		people.append(H.adventurer("a%d" % (i + 1), "Fighter", "D", sheets[i]))
	var all := FOLLOW.duplicate()
	all.merge(overrides, true)
	return H.quiet_sim({}, people, all, extras)


func _of_type(sim: Simulation, type: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for event: Dictionary in sim.events.events:
		if event["type"] == type:
			out.append(event)
	return out


func _known_to_clerk(sim: Simulation, event_id: int) -> bool:
	for entry: Dictionary in sim.knowledge.entries:
		if (entry["events"] as Array).has(event_id):
			return true
	return false


func _end_days_until_healed(sim: Simulation, adventurer_id: String, uid: int) -> void:
	for i: int in range(40):
		if sim.find_adventurer(adventurer_id).find_condition(uid).is_empty():
			return
		sim.end_day()


func test_an_assessment_the_clerk_orders_writes_each_condition_found() -> void:
	var sim := _sim()
	var ribs := C.give(sim, "a1", "cracked_ribs", false)
	ribs["hidden"] = true
	var knees := C.give(sim, "a1", "old_knees")
	assert_true(sim.assess("a1")["ok"])
	var found := _of_type(sim, "condition_found")
	assert_eq(found.size(), 1, "the knees were on file already")
	var event := found[0]
	assert_eq_deep(event["people"], {"a1": "found", EventLog.CLERK: "had_them_seen"})
	assert_eq(event["facts"]["condition"], "cracked ribs")
	assert_eq(event["facts"]["place"], str(ribs["place"]))
	assert_eq(event["facts"]["severity"], 2)
	assert_eq(event["facts"]["how"], "assessment")
	assert_eq(event["facts"]["by"], "margery_thole")
	assert_eq(event["size"], 2, "by severity")
	assert_true(event["clerk_knows"])
	assert_true(_known_to_clerk(sim, int(event["id"])))
	assert_true(sim.find_adventurer("a1").memories.any(
		func(memory: Dictionary) -> bool: return int(memory["event"]) == int(event["id"])), "they remember it")
	sim.assess("a1")
	assert_eq(_of_type(sim, "condition_found").size(), 1, "found once, not every time she looks")
	assert_true(knees["known"])


func test_a_walk_in_is_found_without_the_clerk() -> void:
	var sim := _sim([{}], {"infirmary.walk_in_percent": 100})
	var ribs := C.give(sim, "a1", "cracked_ribs", false)
	ribs["hidden"] = true
	sim.end_day()
	var found := _of_type(sim, "condition_found")
	assert_eq(found.size(), 1)
	assert_eq_deep(found[0]["people"], {"a1": "found"})  # nobody sent them
	assert_true(found[0]["clerk_knows"], "her report is on file")


func test_a_grave_condition_is_found_at_size_three() -> void:
	var sim := _sim()
	C.give(sim, "a1", "septic_wound", false)
	sim.assess("a1")
	assert_eq(_of_type(sim, "condition_found")[0]["size"], 3)


func test_a_condition_she_cannot_name_is_found_as_something_cold() -> void:
	var sim := _sim()
	var cold := C.give(sim, "a1", "grave_cold", false)
	cold["aware"] = false
	sim.assess("a1")
	assert_eq(_of_type(sim, "condition_found")[0]["facts"]["condition"], "something cold to the touch")


func test_a_refusal_at_the_desk_makes_a_condition_known_and_writes_it() -> void:
	var sim := _sim()
	H.post(sim, "q1", "D")
	var leg := C.give(sim, "a1", "broken_leg", false)
	var refused := sim.dispatch("q1", ["a1"])
	assert_false(refused["ok"])
	assert_true(leg["known"])
	var found := _of_type(sim, "condition_found")
	assert_eq(found.size(), 1)
	assert_eq_deep(found[0]["people"], {"a1": "found"})
	assert_eq(found[0]["facts"]["how"], "refused at the desk")
	assert_eq(found[0]["facts"]["by"], "")
	assert_eq(found[0]["size"], 3)


func test_a_treatment_is_written_when_it_ends() -> void:
	var sim := _sim()
	var ribs := I.from_quest(sim, "a1", "cracked_ribs")
	assert_true(sim.treat("a1", int(ribs["uid"]), "care")["ok"])
	assert_eq(_of_type(sim, "treated").size(), 0, "not until it ends")
	var day := sim.calendar.day
	_end_days_until_healed(sim, "a1", int(ribs["uid"]))
	var treated := _of_type(sim, "treated")
	assert_eq(treated.size(), 1)
	var event := treated[0]
	assert_eq_deep(event["people"], {"a1": "treated", EventLog.CLERK: "had_them_treated"})
	assert_eq(event["facts"]["condition"], "cracked ribs")
	assert_eq(event["facts"]["treatment"], "care")
	assert_eq(event["facts"]["by"], "margery_thole")
	assert_eq(event["facts"]["paid_by"], "guild", "a quest did it, so the desk pays")
	assert_eq(event["facts"]["days"], sim.calendar.day - day)
	assert_eq(event["size"], 1)
	assert_true(event["clerk_knows"])
	H.end_days(sim, 3)
	assert_eq(_of_type(sim, "treated").size(), 1, "written once")


func test_temple_healing_is_by_a_priest_and_paid_for_by_whoever_pays() -> void:
	var sim := _sim()
	var ribs := C.give(sim, "a1", "cracked_ribs")
	sim.find_adventurer("a1").coin = 500
	assert_eq(sim.treat("a1", int(ribs["uid"]), "temple")["paid_by"], "a1")
	sim.end_day()
	var treated := _of_type(sim, "treated")
	assert_eq(treated.size(), 1, "cured overnight")
	assert_eq(treated[0]["facts"]["treatment"], "temple")
	assert_eq(treated[0]["facts"]["by"], "", "the priest is not staff")
	assert_eq(treated[0]["facts"]["paid_by"], "self")


func test_bed_rest_after_a_walk_in_is_not_the_clerks_doing() -> void:
	var sim := _sim([{}], {"infirmary.walk_in_percent": 100})
	var ribs := C.give(sim, "a1", "cracked_ribs", false)
	ribs["hidden"] = true
	sim.end_day()
	assert_true(sim.find_adventurer("a1").in_bed)
	_end_days_until_healed(sim, "a1", int(ribs["uid"]))
	var treated := _of_type(sim, "treated")
	assert_eq(treated.size(), 1)
	assert_eq_deep(treated[0]["people"], {"a1": "treated"})
	assert_eq(treated[0]["facts"]["treatment"], "rest")


func test_signing_fit_over_her_advice_is_an_event() -> void:
	var sim := _sim()
	C.give(sim, "a1", "deep_cut")
	sim.assess("a1")
	assert_true(sim.sign_fit("a1")["ok"])
	var signed := _of_type(sim, "overruled_infirmary")
	assert_eq(signed.size(), 1)
	assert_eq_deep(signed[0]["people"], {"a1": "signed_fit", EventLog.CLERK: "signed_them"})
	assert_eq_deep(signed[0]["facts"]["conditions"], ["deep cut"])
	assert_eq(signed[0]["facts"]["advised_by"], "margery_thole")
	assert_eq(signed[0]["size"], 2)
	assert_true(signed[0]["clerk_knows"])


func test_a_known_condition_getting_worse_is_known_to_the_clerk() -> void:
	var sim := _sim([{}], {}, {"conditions": C.conditions_with("cracked_ribs",
		{"untreated": {"after_days": 1, "chance_percent": 100, "becomes": "punctured_lung"}})})
	var ribs := C.give(sim, "a1", "cracked_ribs")
	H.end_days(sim, 2)
	assert_eq(ribs["id"], "punctured_lung")
	var worse := _of_type(sim, "condition_worsened")
	assert_eq(worse.size(), 1)
	assert_eq_deep(worse[0]["people"], {"a1": "worsened"})
	assert_eq(worse[0]["facts"]["condition"], "punctured lung")
	assert_eq(worse[0]["facts"]["was"], "cracked ribs")
	assert_eq(worse[0]["facts"]["from"], 2)
	assert_eq(worse[0]["facts"]["to"], 3)
	assert_eq(worse[0]["size"], 2)
	assert_true(worse[0]["clerk_knows"])
	assert_true(_known_to_clerk(sim, int(worse[0]["id"])))


func test_getting_worse_to_severity_four_is_size_three() -> void:
	var sim := _sim([{}], {"conditions.grave_untreated_death_percent": 0}, {"conditions": C.conditions_with("punctured_lung",
		{"untreated": {"after_days": 1, "chance_percent": 100, "becomes": "lung_fever"}})})
	C.give(sim, "a1", "punctured_lung")
	H.end_days(sim, 2)
	assert_eq(_of_type(sim, "condition_worsened")[0]["size"], 3)


func test_an_unknown_condition_getting_worse_stays_hidden_from_the_clerk() -> void:
	var sim := _sim([{}], {}, {"conditions": C.conditions_with("twisted_knee",
		{"untreated": {"after_days": 1, "chance_percent": 100, "becomes": "stiff_knee"}})})
	var knee := C.give(sim, "a1", "twisted_knee", false)
	knee["hidden"] = true
	H.end_days(sim, 2)
	assert_eq(knee["id"], "stiff_knee")
	assert_false(knee["known"], "a stiff knee can still be hidden")
	var worse := _of_type(sim, "condition_worsened")
	assert_eq(worse.size(), 1)
	assert_false(worse[0]["clerk_knows"])
	assert_false(_known_to_clerk(sim, int(worse[0]["id"])))
	assert_true(sim.find_adventurer("a1").memories.any(
		func(memory: Dictionary) -> bool: return int(memory["event"]) == int(worse[0]["id"])), "they know")


func test_a_death_in_a_bed_writes_died_with_where_it_happened() -> void:
	var sim := _sim([{}, {}, {}], {"conditions.grave_untreated_death_percent": 100})
	var ribs := I.from_quest(sim, "a1", "cracked_ribs")
	sim.treat("a1", int(ribs["uid"]), "care")
	C.give(sim, "a1", "septic_wound")
	var other := I.from_quest(sim, "a2", "cracked_ribs")
	sim.treat("a2", int(other["uid"]), "care")
	H.end_days(sim, 2)
	assert_false(sim.find_adventurer("a1").alive)
	var died := _of_type(sim, "died")
	assert_eq(died.size(), 1)
	# The next bed saw it; the hall hears.
	assert_eq_deep(died[0]["people"], {"a1": "died", "a2": "saw", "a3": "in_hall"})
	assert_eq(died[0]["facts"]["where"], "infirmary")
	assert_eq(died[0]["facts"]["condition"], "wound gone bad")
	assert_eq(died[0]["size"], 5)
	assert_eq(died[0]["quest"], "")
	assert_true(_known_to_clerk(sim, int(died[0]["id"])))
	var words: String = sim.knowledge.entries.filter(
		func(entry: Dictionary) -> bool: return (entry["events"] as Array).has(int(died[0]["id"])))[0]["words"]
	assert_eq(words, "Adventurer a1 died in the infirmary, of wound gone bad.")


func test_a_death_in_an_exam_writes_died_in_the_exam() -> void:
	var sim := _sim([{"true_rank": "F"}, {}], DEADLY)
	var run_id := int(sim.order_exam("a1", "D")["run"]["id"])
	sim.test_move(run_id, "hold")
	assert_false(sim.find_adventurer("a1").alive)
	var died := _of_type(sim, "died")
	assert_eq(died.size(), 1)
	assert_eq(died[0]["facts"]["where"], "exam")
	assert_eq_deep(died[0]["people"], {"a1": "died", "a2": "in_hall"})
	assert_string_contains(str(died[0]["facts"]["words"]), "the D exam")


func test_the_same_actions_write_the_same_events() -> void:
	var build := func() -> Simulation:
		var made := _sim([{}, {}])
		var ribs := I.from_quest(made, "a1", "cracked_ribs")
		ribs["known"] = false
		ribs["hidden"] = true
		C.give(made, "a2", "deep_cut")
		return made
	var sim: Simulation = build.call()
	sim.assess("a1")
	sim.treat("a1", int(sim.find_adventurer("a1").conditions[0]["uid"]), "care")
	sim.assess("a2")
	sim.sign_fit("a2")
	H.end_days(sim, 10)
	for type: String in ["condition_found", "treated", "overruled_infirmary"]:
		assert_gt(_of_type(sim, type).size(), 0, "wrote %s" % type)
	var replay: Simulation = build.call()
	for action: Dictionary in sim.action_log:
		replay.apply_action(action)
	assert_eq(JSON.stringify(replay.events.snapshot()), JSON.stringify(sim.events.snapshot()))


func test_someone_treated_brings_it_up_when_talked_to() -> void:
	var sim := _sim()
	var ribs := I.from_quest(sim, "a1", "cracked_ribs")
	sim.treat("a1", int(ribs["uid"]), "care")
	_end_days_until_healed(sim, "a1", int(ribs["uid"]))
	var treated := _of_type(sim, "treated")[0]
	var memory: Dictionary = HallTalk.opener_memory(sim.find_adventurer("a1"), sim.calendar.day, sim.tuning)
	assert_eq(int(memory.get("event", 0)), int(treated["id"]), "the treatment is what is on their mind")
	var view: Dictionary = sim.talk("a1")["conversation"]
	var opening := str(view["transcript"][0]["text"])
	assert_string_contains(opening, "cracked ribs")


func test_someone_ambitious_who_paid_for_a_bed_minds_it() -> void:
	var sim := _sim([{"temperament": {"ambition": 90}}])
	var ribs := C.give(sim, "a1", "cracked_ribs")
	sim.treat("a1", int(ribs["uid"]), "care")
	_end_days_until_healed(sim, "a1", int(ribs["uid"]))
	var treated := _of_type(sim, "treated")[0]
	var memory: Dictionary = HallTalk.opener_memory(sim.find_adventurer("a1"), sim.calendar.day, sim.tuning)
	assert_eq(int(memory.get("event", 0)), int(treated["id"]))
	assert_lt(int(memory["valence"]), 0, "kept in a bed, and paying for it")
	var opening := str(sim.talk("a1")["conversation"]["transcript"][0]["text"])
	assert_true(opening.contains("could have walked it off") or opening.contains("lost days to it"), opening)
