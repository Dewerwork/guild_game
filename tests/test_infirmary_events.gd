extends GutTest
## The Infirmary and exams in the event log (step A brief, section 5):
## conditions found, treatments begun, the clerk's signature over Sister
## Thole's advice, conditions getting worse, deaths in town and hurts in
## exams. Each is written once with its parts, facts and size, remembered by
## the people in it, worded in the clerk's file, and grieved like a death on
## a quest.

const H := preload("res://tests/helpers.gd")
const C := preload("res://tests/test_conditions.gd")
const I := preload("res://tests/test_infirmary.gd")
const X := preload("res://tests/test_exams.gd")

## Requests always followed, unless a test says otherwise.
const FOLLOW := {"requests.follow_base": 100}
## Every exam round lost, and every loss kills.
const DEADLY := {"exams.base": -1000, "exams.chance_min": 0,
	"exams.harm_guild": [[0, 0, 100], [0, 0, 100], [0, 0, 100], [0, 0, 100]]}
## Every exam round lost, and every loss leaves them badly hurt.
const BADLY := {"exams.base": -1000, "exams.chance_min": 0,
	"exams.harm_guild": [[0, 100, 0], [0, 100, 0], [0, 100, 0], [0, 100, 0]]}
## The event types this step writes in the guild.
const INFIRMARY_TYPES: Array[String] = ["condition_found", "treated", "overruled_infirmary", "condition_worsened"]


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


## The clerk's knowledge entry for an event, or {}.
func _entry(sim: Simulation, event_id: int) -> Dictionary:
	for entry: Dictionary in sim.knowledge.entries:
		if (entry["events"] as Array).has(event_id):
			return entry
	return {}


func _remembers(sim: Simulation, adventurer_id: String, event_id: int) -> bool:
	return sim.find_adventurer(adventurer_id).memories.any(
		func(memory: Dictionary) -> bool: return int(memory["event"]) == event_id)


## How the clerk's file words an event, whether or not the clerk knows it.
func _file_words(sim: Simulation, event: Dictionary) -> String:
	return ClerkKnowledge.describe(event, sim.data.lines_generic, sim._name_map(), sim._quest_titles(), sim.data)


## Every event this step writes reads cleanly in the file: no blank left
## unfilled, and never "a job" for something that happened in the guild.
func _assert_file_lines(sim: Simulation) -> void:
	for event: Dictionary in sim.events.events:
		if not INFIRMARY_TYPES.has(str(event["type"])) and not (event["facts"] as Dictionary).has("where"):
			continue
		var words := _file_words(sim, event)
		assert_false(words.contains("{"), "a blank left in: %s" % words)
		assert_false(words.contains("a job"), "not on a job: %s" % words)
		assert_false(words.contains("someone"), "names who: %s" % words)


# --- condition_found ------------------------------------------------------------


func test_an_assessment_that_finds_a_hidden_condition_writes_it_once() -> void:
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
	assert_eq(event["facts"]["condition_id"], "cracked_ribs")
	assert_eq(event["facts"]["severity"], 2)
	assert_eq(event["facts"]["where"], "infirmary")
	assert_true(event["facts"]["hiding"], "they knew, and kept it from the guild")
	assert_eq(event["facts"]["by"], "margery_thole", "staff are named in facts (A9)")
	assert_eq(event["size"], 1, "severity 1 or 2")
	assert_true(sim.knowledge.knows_event(int(event["id"])))
	assert_eq(_entry(sim, int(event["id"]))["how"], "saw")
	assert_eq(_entry(sim, int(event["id"]))["words"], "Sister Thole found cracked ribs on Adventurer a1.")
	assert_true(_remembers(sim, "a1", int(event["id"])))
	var memory: Dictionary = sim.find_adventurer("a1").memories.filter(
		func(m: Dictionary) -> bool: return int(m["event"]) == int(event["id"]))[0]
	assert_lt(int(memory["valence"]), 0, "caught out")
	sim.assess("a1")
	assert_eq(_of_type(sim, "condition_found").size(), 1, "found once, not every time she looks (A8)")
	assert_true(sim.knowledge.knows_condition(knees))


func test_something_they_did_not_know_of_is_found_as_help() -> void:
	var sim := _sim()
	var cold := C.give(sim, "a1", "grave_cold", false)
	cold["aware"] = false
	sim.assess("a1")
	var event := _of_type(sim, "condition_found")[0]
	assert_false(event["facts"]["hiding"])
	assert_eq(event["facts"]["condition"], "something cold to the touch", "she could not name it")
	var memory: Dictionary = sim.find_adventurer("a1").memories.filter(
		func(m: Dictionary) -> bool: return int(m["event"]) == int(event["id"]))[0]
	assert_gt(int(memory["valence"]), 0, "someone noticed")


func test_a_walk_in_is_found_without_the_clerk() -> void:
	var sim := _sim([{}], {"infirmary.walk_in_percent": 100})
	var ribs := C.give(sim, "a1", "cracked_ribs", false)
	ribs["hidden"] = true
	sim.end_day()
	var found := _of_type(sim, "condition_found")
	assert_eq(found.size(), 1)
	assert_eq_deep(found[0]["people"], {"a1": "found"})  # nobody sent them
	assert_eq(found[0]["facts"]["where"], "infirmary")
	assert_true(sim.knowledge.knows_event(int(found[0]["id"])), "her report is on file")


func test_what_is_found_is_sized_by_severity() -> void:
	var sizes := {"cracked_ribs": 1, "sprained_ankle": 1, "broken_leg": 2, "septic_wound": 3}
	for cond_id: String in sizes:
		var sim := _sim()
		C.give(sim, "a1", cond_id, false)
		sim.assess("a1")
		assert_eq(int(_of_type(sim, "condition_found")[0]["size"]), sizes[cond_id], cond_id)


func test_a_refusal_at_the_desk_makes_a_condition_known_and_writes_it() -> void:
	var sim := _sim()
	H.post(sim, "q1", "D")
	var leg := C.give(sim, "a1", "broken_leg", false)
	var refused := H.send(sim, "q1", ["a1"])
	assert_false(refused["ok"], "the refusal is as before")
	assert_true(sim.knowledge.knows_condition(leg))
	var found := _of_type(sim, "condition_found")
	assert_eq(found.size(), 1)
	assert_eq_deep(found[0]["people"], {"a1": "found"})  # no clerk part
	assert_eq(found[0]["facts"]["where"], "desk")
	assert_eq(found[0]["facts"]["by"], "")
	assert_eq(found[0]["size"], 2, "severity 3")
	assert_eq(_entry(sim, int(found[0]["id"]))["words"], "Adventurer a1 owned up to broken leg at the desk.")
	H.send(sim, "q1", ["a1"])
	assert_eq(_of_type(sim, "condition_found").size(), 1, "known now, so not found again")


# --- condition_worsened -------------------------------------------------------


func test_a_hidden_condition_that_gets_too_bad_to_hide_is_found_in_town() -> void:
	var sim := _sim([{}], {}, {"conditions": C.conditions_with("cracked_ribs",
		{"untreated": {"after_days": 1, "chance_percent": 100, "becomes": "punctured_lung"}})})
	var ribs := C.give(sim, "a1", "cracked_ribs", false)
	ribs["hidden"] = true
	H.end_days(sim, 2)
	assert_eq(ribs["id"], "punctured_lung")
	assert_true(sim.knowledge.knows_condition(ribs), "a punctured lung bars going out, so it cannot be hidden")
	var worse := _of_type(sim, "condition_worsened")
	var found := _of_type(sim, "condition_found")
	assert_eq(worse.size(), 1)
	assert_eq(found.size(), 1)
	assert_lt(int(worse[0]["id"]), int(found[0]["id"]), "worse first, then found")
	assert_eq(worse[0]["facts"]["where"], "untreated")
	assert_true(sim.knowledge.knows_event(int(worse[0]["id"])), "known after the change")
	assert_eq(found[0]["facts"]["where"], "town")
	assert_true(found[0]["facts"]["hiding"])
	assert_eq_deep(found[0]["people"], {"a1": "found"})
	assert_eq(_entry(sim, int(found[0]["id"]))["words"], "Adventurer a1 could not hide punctured lung any longer.")


func test_a_known_condition_getting_worse_is_known_to_the_clerk() -> void:
	var sim := _sim([{}], {}, {"conditions": C.conditions_with("cracked_ribs",
		{"untreated": {"after_days": 1, "chance_percent": 100, "becomes": "punctured_lung"}})})
	var ribs := C.give(sim, "a1", "cracked_ribs")
	H.end_days(sim, 2)
	assert_eq(ribs["id"], "punctured_lung")
	var worse := _of_type(sim, "condition_worsened")
	assert_eq(worse.size(), 1)
	assert_eq_deep(worse[0]["people"], {"a1": "worsened"})
	assert_eq(worse[0]["facts"]["condition"], "punctured lung", "what it became")
	assert_eq(worse[0]["facts"]["words"], "cracked ribs", "what it was")
	assert_eq(worse[0]["facts"]["severity"], 3)
	assert_eq(worse[0]["facts"]["where"], "untreated")
	assert_eq(worse[0]["size"], 2)
	assert_true(sim.knowledge.knows_event(int(worse[0]["id"])))
	assert_eq(_entry(sim, int(worse[0]["id"]))["words"], "Adventurer a1's cracked ribs got worse: punctured lung.")
	assert_eq(_of_type(sim, "condition_found").size(), 0, "it was known already")


func test_getting_worse_to_severity_four_is_size_three() -> void:
	var sim := _sim([{}], {"conditions.grave_untreated_death_percent": 0}, {"conditions": C.conditions_with("punctured_lung",
		{"untreated": {"after_days": 1, "chance_percent": 100, "becomes": "lung_fever"}})})
	C.give(sim, "a1", "punctured_lung")
	H.end_days(sim, 2)
	assert_eq(_of_type(sim, "condition_worsened")[0]["size"], 3)


func test_a_hidden_condition_getting_worse_stays_hidden_from_the_clerk_but_not_from_them() -> void:
	var sim := _sim([{}], {}, {"conditions": C.conditions_with("twisted_knee",
		{"untreated": {"after_days": 1, "chance_percent": 100, "becomes": "stiff_knee"}})})
	var knee := C.give(sim, "a1", "twisted_knee", false)
	knee["hidden"] = true
	H.end_days(sim, 2)
	assert_eq(knee["id"], "stiff_knee")
	assert_false(sim.knowledge.knows_condition(knee), "a stiff knee can still be hidden")
	var worse := _of_type(sim, "condition_worsened")
	assert_eq(worse.size(), 1)
	assert_false(sim.knowledge.knows_event(int(worse[0]["id"])))
	assert_true(_entry(sim, int(worse[0]["id"])).is_empty())
	assert_true(_remembers(sim, "a1", int(worse[0]["id"])), "they feel it")
	assert_eq(_of_type(sim, "condition_found").size(), 0)


func test_worse_for_the_trip_is_written_whether_it_changes_or_opens_again() -> void:
	var sim := _sim()
	var ribs := C.give(sim, "a1", "cracked_ribs")
	Overrules.worsen_one(sim, sim.find_adventurer("a1"))
	var worse := _of_type(sim, "condition_worsened")
	assert_eq(worse.size(), 1)
	assert_eq(worse[0]["facts"]["where"], "trip")
	assert_eq(worse[0]["facts"]["condition"], "punctured lung")
	assert_eq(_entry(sim, int(worse[0]["id"]))["words"], "Adventurer a1's cracked ribs was worse for the trip: punctured lung.")
	assert_eq(ribs["id"], "punctured_lung")
	var other := _sim()
	C.give(other, "a1", "sprained_ankle")
	Overrules.worsen_one(other, other.find_adventurer("a1"))
	var reopened := _of_type(other, "condition_worsened")
	assert_eq(reopened.size(), 1, "nothing worse to become, so it opens again")
	assert_eq(reopened[0]["facts"]["condition"], "sprained ankle, opened again")
	assert_eq(reopened[0]["facts"]["words"], "sprained ankle")
	assert_true(sim.knowledge.knows_event(int(reopened[0]["id"])))


# --- treated ------------------------------------------------------------------


func test_a_treatment_is_written_when_it_begins() -> void:
	var sim := _sim()
	var ribs := I.from_quest(sim, "a1", "cracked_ribs")
	assert_true(sim.treat("a1", int(ribs["uid"]), "care")["ok"])
	var treated := _of_type(sim, "treated")
	assert_eq(treated.size(), 1, "on the day it is ordered (A7)")
	var event := treated[0]
	assert_eq_deep(event["people"], {"a1": "treated", EventLog.CLERK: "had_them_treated"})
	assert_eq(event["facts"]["condition"], "cracked ribs")
	assert_eq(event["facts"]["words"], "nursing care")
	assert_eq(event["facts"]["paid_by"], "guild", "a quest did it, so the desk pays")
	assert_false(event["facts"]["at_home"])
	assert_eq(event["size"], 1)
	assert_true(sim.knowledge.knows_event(int(event["id"])))
	assert_eq(_entry(sim, int(event["id"]))["words"], "Adventurer a1 was given nursing care for cracked ribs.")
	H.end_days(sim, 10)
	assert_eq(_of_type(sim, "treated").size(), 1, "not again when it ends")


func test_a_treatment_they_pay_for_themselves_says_so() -> void:
	var sim := _sim()
	var ribs := C.give(sim, "a1", "cracked_ribs")
	sim.find_adventurer("a1").coin = 500
	assert_eq(sim.treat("a1", int(ribs["uid"]), "temple")["paid_by"], "a1")
	var treated := _of_type(sim, "treated")
	assert_eq(treated.size(), 1)
	assert_eq(treated[0]["facts"]["paid_by"], "self")
	assert_eq(treated[0]["facts"]["words"], "temple healing")


func test_rest_at_home_with_no_bed_free_says_so() -> void:
	var sim := _sim([{}], {"infirmary.beds": 0})
	var ribs := I.from_quest(sim, "a1", "cracked_ribs")
	assert_true(sim.treat("a1", int(ribs["uid"]), "rest")["at_home"])
	assert_true(_of_type(sim, "treated")[0]["facts"]["at_home"])


func test_a_refused_or_unaffordable_treatment_writes_nothing() -> void:
	var refusing := _sim([{}], {"requests.follow_base": 0, "requests.follow_min": 0})
	var ribs := I.from_quest(refusing, "a1", "cracked_ribs")
	assert_false(refusing.treat("a1", int(ribs["uid"]), "care")["ok"])
	assert_eq(_of_type(refusing, "treated").size(), 0, "a refusal is for rooms stage 3 (refused_room)")
	var poor := _sim()
	var own := C.give(poor, "a1", "cracked_ribs")
	poor.find_adventurer("a1").coin = 0
	assert_false(poor.treat("a1", int(own["uid"]), "temple")["ok"])
	assert_eq(_of_type(poor, "treated").size(), 0)


func test_bed_rest_after_a_walk_in_is_not_a_treatment_the_clerk_ordered() -> void:
	var sim := _sim([{}], {"infirmary.walk_in_percent": 100})
	var ribs := C.give(sim, "a1", "cracked_ribs", false)
	ribs["hidden"] = true
	sim.end_day()
	assert_true(sim.find_adventurer("a1").in_bed)
	assert_eq(_of_type(sim, "treated").size(), 0, "treated is written by treat() alone")


# --- overruled_infirmary --------------------------------------------------------


func test_signing_fit_over_her_advice_is_an_event_beside_the_record() -> void:
	var sim := _sim()
	C.give(sim, "a1", "deep_cut")
	sim.assess("a1")
	assert_true(sim.sign_fit("a1")["ok"])
	var signed := _of_type(sim, "overruled_infirmary")
	assert_eq(signed.size(), 1)
	assert_eq_deep(signed[0]["people"], {"a1": "signed_fit", EventLog.CLERK: "signed_them_fit"})
	assert_eq(signed[0]["facts"]["words"], "deep cut (arm)", "as the inquiry record lists them")
	assert_eq(signed[0]["facts"]["by"], "margery_thole")
	assert_eq(signed[0]["size"], 2)
	assert_true(sim.knowledge.knows_event(int(signed[0]["id"])))
	assert_eq(_entry(sim, int(signed[0]["id"]))["words"],
		"You signed Adventurer a1 fit over Sister Thole's advice, with deep cut (arm).")
	var record := sim.inquiry_record.filter(func(entry: Dictionary) -> bool: return entry["kind"] == "overrule")
	assert_eq(record.size(), 1, "the inquiry record entry is still written")
	assert_string_contains(str(record[0]["detail"]), "deep cut (arm)")


# --- died and hurt in the guild -------------------------------------------------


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
	# The next bed saw it; the rest of town hears.
	assert_eq_deep(died[0]["people"], {"a1": "died", "a2": "saw", "a3": "in_hall"})
	assert_eq(died[0]["facts"]["where"], "infirmary")
	assert_eq(died[0]["facts"]["condition"], "wound gone bad")
	assert_eq(died[0]["size"], 5)
	assert_eq(died[0]["quest"], "")
	var entry := _entry(sim, int(died[0]["id"]))
	assert_eq(entry["how"], "saw", "it happened in the guild, not on a quest (A6)")
	assert_eq(entry["words"], "Adventurer a1 died in the infirmary, of wound gone bad.")
	assert_true(_remembers(sim, "a2", int(died[0]["id"])))
	assert_true(_remembers(sim, "a3", int(died[0]["id"])))
	assert_eq(sim.notices.filter(func(n: Dictionary) -> bool: return n["type"] == "died_in_town").size(), 1,
		"the notice is kept (A3)")
	_assert_file_lines(sim)


func test_a_death_in_a_bed_is_grieved_widows_a_spouse_and_ends_promises() -> void:
	var sim := _sim([{}, {}, {}], {"conditions.grave_untreated_death_percent": 100})
	H.post(sim, "q1", "D")
	var spouse := sim.find_adventurer("a2")
	var friend := sim.find_adventurer("a3")
	sim.relations.pair_of("a1", "a2")["romance"] = "married"
	spouse.relations["a1"]["liking"] = 80
	friend.relations["a1"]["liking"] = 60
	assert_false(sim.make_promise(friend, "keep_apart", "a1").is_empty())
	var ribs := I.from_quest(sim, "a1", "cracked_ribs")
	sim.treat("a1", int(ribs["uid"]), "care")
	C.give(sim, "a1", "septic_wound")
	H.end_days(sim, 2)
	assert_false(sim.find_adventurer("a1").alive)
	var day := sim.calendar.day
	assert_true(Grief.is_grieving(friend, day), "a friend grieves a death in a bed as one on a quest")
	assert_eq(friend.grieving_for, "a1")
	assert_true(Grief.is_grieving(spouse, day))
	assert_true(spouse.grieving_bereaved)
	assert_eq(str(sim.relations.pair_of("a1", "a2").get("romance", "")), "", "widowed")
	assert_eq(friend.promises.filter(func(p: Dictionary) -> bool: return p["person"] == "a1").size(), 0,
		"a promise about the dead ends")
	var refusal := sim._refusal(friend, sim.quests["q1"], [friend])
	assert_eq(refusal.get("reason", ""), "grieving", "and refuses work in their own words")


func test_a_death_in_an_exam_writes_died_in_the_exam() -> void:
	var sim := _sim([{"true_rank": "F"}, {}], DEADLY)
	var run_id := int(sim.order_exam("a1", "D")["run"]["id"])
	sim.test_move(run_id, "hold")
	assert_false(sim.find_adventurer("a1").alive)
	var died := _of_type(sim, "died")
	assert_eq(died.size(), 1)
	assert_eq(died[0]["facts"]["where"], "exam")
	assert_eq(died[0]["facts"]["title"], "The Bout and the Brief")
	assert_eq_deep(died[0]["people"], {"a1": "died", "a2": "in_hall"})  # one candidate, so nobody saw it
	var entry := _entry(sim, int(died[0]["id"]))
	assert_eq(entry["how"], "saw")
	assert_eq(entry["words"], "Adventurer a1 died sitting The Bout and the Brief.")
	assert_eq(_of_type(sim, "hurt").size(), 0, "a death writes died, not hurt")
	_assert_file_lines(sim)


func test_a_hurt_in_an_exam_is_written_once_for_the_run() -> void:
	var sim := _sim([{}, {}], BADLY)
	var run_id := int(sim.order_exam("a1", "E")["run"]["id"])
	X.play_out(sim, run_id)
	assert_true(sim.find_adventurer("a1").alive)
	assert_eq(sim.find_run(run_id).worst_harm, 2)
	var hurt := _of_type(sim, "hurt")
	assert_eq(hurt.size(), 1, "once, not per round lost")
	assert_eq_deep(hurt[0]["people"], {"a1": "hurt"})
	assert_eq(hurt[0]["facts"]["where"], "exam")
	assert_eq(hurt[0]["facts"]["condition"], "Badly hurt", "as a quest writes it (A4)")
	assert_eq(hurt[0]["facts"]["title"], "The Cellar")
	assert_eq(hurt[0]["size"], 3)
	assert_gt(int(hurt[0]["id"]), int(_of_type(sim, "sat_exam")[0]["id"]), "after sat_exam")
	var entry := _entry(sim, int(hurt[0]["id"]))
	assert_eq(entry["how"], "saw")
	assert_eq(entry["words"], "Adventurer a1 came out of The Cellar badly hurt.")
	var memory: Dictionary = sim.find_adventurer("a1").memories.filter(
		func(m: Dictionary) -> bool: return int(m["event"]) == int(hurt[0]["id"]))[0]
	assert_gt(int(memory["floor"]), 0, "a bad injury has a floor, as on a quest")
	_assert_file_lines(sim)


func test_a_light_hurt_in_an_exam_is_hurt() -> void:
	var sim := _sim([{}], {"exams.base": -1000, "exams.chance_min": 0,
		"exams.harm_guild": [[100, 0, 0], [100, 0, 0], [100, 0, 0], [100, 0, 0]]})
	var run_id := int(sim.order_exam("a1", "E")["run"]["id"])
	X.play_out(sim, run_id)
	var hurt := _of_type(sim, "hurt")
	assert_eq(hurt.size(), 1)
	assert_eq(hurt[0]["facts"]["condition"], "Hurt")
	assert_eq(hurt[0]["size"], 2)


func test_an_exam_without_harm_writes_no_hurt() -> void:
	var sim := _sim([{}], X.LOSE)
	X.play_out(sim, int(sim.order_exam("a1", "E")["run"]["id"]))
	assert_eq(_of_type(sim, "hurt").size(), 0)


func test_a_hurt_on_a_quest_is_still_learned_by_report() -> void:
	var sim := _sim()
	var event_id := sim._write_event("hurt", 2, {"a1": "hurt"}, {"condition": "Hurt"}, [], "q1")
	assert_eq(_entry(sim, event_id)["how"], "report")


# --- the file, replay and talk ------------------------------------------------


func test_every_new_event_reads_cleanly_in_the_file() -> void:
	var sim := _sim([{}, {}, {}], {"conditions.grave_untreated_death_percent": 100}, {"conditions": C.conditions_with(
		"cracked_ribs", {"untreated": {"after_days": 1, "chance_percent": 100, "becomes": "punctured_lung"}})})
	H.post(sim, "q1", "D")
	C.give(sim, "a2", "broken_leg", false)
	H.send(sim, "q1", ["a2"])
	var hidden := C.give(sim, "a3", "cracked_ribs", false)
	hidden["hidden"] = true
	C.give(sim, "a1", "deep_cut", false)
	sim.assess("a1")
	sim.sign_fit("a1")
	Overrules.worsen_one(sim, sim.find_adventurer("a1"))
	var cut := sim.find_adventurer("a1").conditions[0]
	sim.treat("a1", int(cut["uid"]), "care")
	H.end_days(sim, 2)
	for type: String in INFIRMARY_TYPES:
		assert_gt(_of_type(sim, type).size(), 0, "wrote %s" % type)
	var wheres: Array = _of_type(sim, "condition_found").map(func(e: Dictionary) -> String: return str(e["facts"]["where"]))
	for where: String in ["infirmary", "desk", "town"]:
		assert_true(wheres.has(where), "found at the %s" % where)
	_assert_file_lines(sim)


func test_the_same_actions_write_the_same_events() -> void:
	var build := func() -> Simulation:
		var made := _sim([{}, {}, {}], {"conditions.grave_untreated_death_percent": 100})
		var ribs := I.from_quest(made, "a1", "cracked_ribs")
		made.knowledge.unfile_condition(ribs)
		ribs["hidden"] = true
		C.give(made, "a2", "deep_cut")
		C.give(made, "a3", "septic_wound")
		return made
	var sim: Simulation = build.call()
	sim.assess("a1")
	sim.treat("a1", int(sim.find_adventurer("a1").conditions[0]["uid"]), "care")
	sim.assess("a2")
	sim.sign_fit("a2")
	H.end_days(sim, 4)
	for type: String in ["condition_found", "treated", "overruled_infirmary", "died"]:
		assert_gt(_of_type(sim, type).size(), 0, "wrote %s" % type)
	var replay: Simulation = build.call()
	for action: Dictionary in sim.action_log:
		replay.apply_action(action)
	assert_eq(JSON.stringify(replay.events.snapshot()), JSON.stringify(sim.events.snapshot()))
	assert_eq(JSON.stringify(replay.knowledge.snapshot()), JSON.stringify(sim.knowledge.snapshot()))


func test_someone_treated_can_be_offered_the_new_opener() -> void:
	var sim := _sim()
	var ribs := I.from_quest(sim, "a1", "cracked_ribs")
	sim.treat("a1", int(ribs["uid"]), "care")
	sim.end_day()
	var query := {"speaker": "a1", "kind": "opener", "topic": "", "approach": "", "facts": {
		"event_type": "treated", "role": "treated", "valence": 0, "strength": 30, "faded": false, "days_since": 1,
		"condition": "hurt", "morale_band": "steady", "trust": 50, "liking": 50, "patience_band": "steady"}}
	var picked := sim.line_bank.choose(query, [], {}, sim.calendar.day, 7, RandomNumberGenerator.new())
	assert_eq(str(picked["line"]["id"]), "generic.opener.treated_treated.1")
	assert_eq(str(picked["text"]), "A bed and broth. I'd forgotten what sleep was.")


func test_someone_made_to_pay_for_a_bed_brings_it_up_the_next_day() -> void:
	var sim := _sim([{"temperament": {"ambition": 90}}])
	var ribs := C.give(sim, "a1", "cracked_ribs")
	sim.treat("a1", int(ribs["uid"]), "care")
	sim.end_day()
	var treated := _of_type(sim, "treated")[0]
	var memory: Dictionary = HallTalk.opener_memory(sim.find_adventurer("a1"), sim.calendar.day, sim.tuning, sim.knowledge.told_by("a1"))
	assert_eq(int(memory.get("event", 0)), int(treated["id"]), "the treatment is what is on their mind")
	assert_lt(int(memory["valence"]), 0, "kept in a bed, and paying for it")
	var opening := str(sim.talk("a1")["conversation"]["transcript"][0]["text"])
	assert_true(opening.contains("could have walked it off") or opening.contains("losing days to it"), opening)


func test_an_exam_hurt_is_never_told_as_a_job() -> void:
	var facts := {"event_type": "hurt", "role": "hurt", "valence": -40, "strength": 60, "faded": false,
		"days_since": 1, "condition": "hurt", "morale_band": "steady", "trust": 50, "liking": 50, "patience_band": "steady"}
	var sim := _sim()
	var ask := func(where: String) -> Dictionary:
		var query := {"speaker": "a1", "kind": "opener", "topic": "", "approach": "", "facts": facts.merged({"where": where})}
		return sim.line_bank.choose(query, [], {}, 1, 7, RandomNumberGenerator.new())
	assert_eq(str(ask.call("exam")["line"]["id"]), "generic.opener.hurt_hurt.3")
	assert_eq(LineBank.fill(str(ask.call("exam")["text"]), {"title": "The Cellar"}), "The Cellar. I'm still feeling it.")
	assert_eq(str(ask.call("quest")["line"]["id"]), "generic.opener.hurt_hurt.1", "a quest injury still gets its line")


func test_someone_hurt_in_an_exam_brings_it_up_by_its_name() -> void:
	var sim := _sim([{}], BADLY)
	X.play_out(sim, int(sim.order_exam("a1", "E")["run"]["id"]))
	var hurt := _of_type(sim, "hurt")[0]
	var memory: Dictionary = HallTalk.opener_memory(sim.find_adventurer("a1"), sim.calendar.day, sim.tuning, sim.knowledge.told_by("a1"))
	assert_eq(int(memory.get("event", 0)), int(hurt["id"]))
	var opening := str(sim.talk("a1")["conversation"]["transcript"][0]["text"])
	assert_false(opening.contains("that job") or opening.contains("\""), opening)


func test_the_next_bed_remembers_hearing_it() -> void:
	var facts := {"event_type": "died", "role": "saw", "where": "infirmary", "valence": -60, "strength": 70,
		"faded": false, "days_since": 1, "condition": "hurt", "morale_band": "steady", "trust": 50, "liking": 50,
		"patience_band": "steady", "person": "a1"}
	var sim := _sim()
	var query := {"speaker": "a2", "kind": "opener", "topic": "", "approach": "", "facts": facts}
	var picked := sim.line_bank.choose(query, [], {}, 1, 7, RandomNumberGenerator.new())
	assert_eq(str(picked["text"]), "I was in the next bed. I heard it.")
