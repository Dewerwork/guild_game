extends GutTest
## Test reports and what follows them (R4; RPT-1, RPT-6 to RPT-8, SOC-2,
## SOC-4, WAT-6): rawness, nerves, the attribute_tested event, the Readings
## table and a stale reading, warnings on file and warning_ignored when a
## warned-of quest fails, being tested often, and telling them straight,
## softly, or not at all.

const H := preload("res://tests/helpers.gd")

## Tests on, everyone follows a request, and no harm unless a test asks for it.
const ON := {"tests.enabled": true, "requests.follow_base": 100, "tests.risk_per_step_over": 0}


func _sim(sheet: Dictionary = {}, cls: String = "Fighter", overrides: Dictionary = {}) -> Simulation:
	var all := ON.duplicate()
	all.merge(overrides, true)
	var full := {"attributes": {"strength": 12, "dexterity": 12, "constitution": 12, "intelligence": 12, "wisdom": 12,
		"charisma": 12}}
	for key: String in sheet:
		if key == "attributes":
			(full["attributes"] as Dictionary).merge(sheet["attributes"], true)
		else:
			full[key] = sheet[key]
	return H.with_reactions(H.quiet_sim({}, [H.adventurer("a1", cls, "D", full)], all))


func _played(sim: Simulation, room: String, format_id: String) -> TestRun:
	var out := sim.send_to_room("a1", room, "test", format_id)
	assert_true(out["ok"], str(out))
	sim.end_day()
	return sim.find_run(int(out["run"]["id"]))


## Sends a1 on q1 (posted on day 1) to fail: a retreat, nobody killed.
func _send_failing(sim: Simulation) -> int:
	H.force_margin(sim, "q1", ["a1"], -10)
	var out := H.send(sim, "q1", ["a1"])
	assert_true(out["ok"], str(out))
	return int(out.get("party_id", 0))


func _has(lines: Array, text: String) -> bool:
	return lines.any(func(line: Variant) -> bool: return str(line).contains(text))


func test_rawness_much_growth_and_a_low_score() -> void:
	var raw := _played(_sim({"attributes": {"strength": {"score": 10, "growth": 60}}}), "yard", "lift")
	assert_true(bool(raw.result["raw"]))
	assert_true(_has(raw.report["lines"], "Untrained. Will come on with work."), "in Jory's words (RPT-6)")
	var grown := _played(_sim({"attributes": {"strength": {"score": 15, "growth": 60}}}), "yard", "lift")
	assert_false(bool(grown.result["raw"]), "a score of 14 or more is not raw")
	var slow := _played(_sim({"attributes": {"strength": {"score": 10, "growth": 30}}}), "yard", "lift")
	assert_false(bool(slow.result["raw"]), "nor is little growth")
	var hurt_sim := _sim({"attributes": {"strength": {"score": 14, "growth": 60}}})
	var arm := hurt_sim.find_adventurer("a1").add_condition(hurt_sim.data.condition_def("dislocated_shoulder"), "arm", 1, "own")
	hurt_sim.knowledge.file_condition(arm)
	var hurt := _played(hurt_sim, "yard", "lift")
	assert_false(bool(hurt.result["raw"]), "a hurt is not rawness")


func test_nerves_take_a_step_off_with_the_reason() -> void:
	var steady := _played(_sim({"attributes": {"intelligence": 13}}), "testing", "paper")
	var nervy := _played(_sim({"attributes": {"intelligence": 13}, "temperament": {"courage": 35, "ambition": 70}}),
		"testing", "paper")
	assert_lt(int(nervy.result["low_band"]), int(steady.result["low_band"]), "RPT-8")
	assert_true((nervy.result["reasons"] as Array).has("Nervous."))
	assert_true(_has(nervy.report["lines"], "Opinion: Nervous."))
	var calm := _played(_sim({"attributes": {"intelligence": 13}, "temperament": {"courage": 35, "ambition": 40}}),
		"testing", "paper")
	assert_false((calm.result["reasons"] as Array).has("Nervous."), "fearful without ambition is not nerves")


func test_a_test_writes_attribute_tested_and_the_clerk_knows() -> void:
	var sim := _sim()
	var run := _played(sim, "yard", "lift")
	var events := sim.events.events.filter(func(event: Dictionary) -> bool: return event["type"] == "attribute_tested")
	assert_eq(events.size(), 1)
	var event: Dictionary = events[0]
	assert_eq(event["people"], {"a1": "tested", "clerk": "ordered_test"})
	assert_eq(str(event["facts"]["attribute"]), "strength")
	assert_eq(str(event["facts"]["band"]), str(run.result["reading"]))
	assert_eq(str(event["facts"]["format"]), "The Lift")
	assert_true(event["facts"].has("reasons"))
	assert_eq(int(event["size"]), 1)
	assert_true(sim.knowledge.knows_event(int(event["id"])))
	var lines := sim.knowledge.entries.map(func(entry: Dictionary) -> String: return str(entry["words"]))
	assert_true(lines.has("Adventurer a1 sat The Lift: strength read %s." % run.result["reading"]), str(lines))


func test_the_readings_table_on_file_and_a_stale_reading() -> void:
	var sim := _sim()
	var run := _played(sim, "yard", "lift")
	var adventurer := sim.find_adventurer("a1")
	var rows: Array = sim.adventurer_view(adventurer)["readings"]
	assert_eq(rows.size(), 1)
	var row: Dictionary = rows[0]
	assert_eq(str(row["attribute"]), "strength")
	assert_eq(str(row["reading"]), str(run.result["reading"]))
	assert_eq(int(row["day"]), 1)
	assert_eq(str(row["proctor"]), "J. Brask")
	assert_eq(str(row["format"]), "The Lift")
	assert_true(row.has("reasons"))
	assert_false(bool(row["stale"]))
	assert_false(row.has("rank_at"), "the true rank does not reach the screen")
	adventurer.true_rank += 1
	row = sim.adventurer_view(adventurer)["readings"][0]
	assert_false(bool(row["stale"]), "a rise nobody has certified does not show")
	adventurer.certified_day = 2
	row = sim.adventurer_view(adventurer)["readings"][0]
	assert_true(bool(row["stale"]), "an exam passed since may have made it stale")
	assert_string_contains(str(row["note"]), "certified since")
	assert_eq(adventurer.reports[0]["kind"], "test", "the report is on file under Reports")


func test_a_found_condition_is_a_warning_and_ignoring_it_goes_on_the_inquiry_record() -> void:
	var sim := _sim()
	var knees := sim.data.condition_def("old_knees")
	var cond := sim.find_adventurer("a1").add_condition(knees, "leg", 0, "own")
	sim.knowledge.unfile_condition(cond)
	cond["hidden"] = true
	cond["aware"] = true
	H.post(sim, "q1", "D")
	var run := _played(sim, "yard", "long_march")
	var warnings: Array = sim.find_adventurer("a1").warnings
	assert_eq(warnings.size(), 1, str(run.result["found"]))
	assert_eq(str(warnings[0]["kind"]), "condition")
	assert_eq(warnings[0]["tags"], ["*"], "a condition bears on any quest")
	var party_id := _send_failing(sim)
	H.end_days_until(sim, sim.find_party(party_id).return_day)
	sim.debrief(party_id)
	var ignored := sim.inquiry_record.filter(func(entry: Dictionary) -> bool: return entry["kind"] == "warning_ignored")
	assert_eq(ignored.size(), 1, "RPT-7")
	assert_eq(ignored[0]["who"], ["a1"])
	assert_string_contains(str(ignored[0]["detail"]), "J. Brask's report of day 1")
	assert_eq(str(ignored[0]["refs"]["report"]), "The Long March: Adventurer a1", "naming the report")


func test_a_warning_that_does_not_bear_on_the_quest_is_not_on_record() -> void:
	var sim := _sim({"dreads": ["flying"], "attributes": {"strength": 14}})
	H.post(sim, "q1", "D")
	_played(sim, "yard", "wall")
	assert_eq(sim.find_adventurer("a1").warnings[0]["tags"], ["flying"])
	var party_id := _send_failing(sim)
	H.end_days_until(sim, sim.find_party(party_id).return_day)
	sim.debrief(party_id)
	assert_false(sim.inquiry_record.any(func(entry: Dictionary) -> bool: return entry["kind"] == "warning_ignored"),
		"the quest had nothing to do with heights")


func test_a_weak_reading_is_a_warning_on_the_work_it_bears_on() -> void:
	var sim := _sim({"attributes": {"strength": 7}})
	var run := _played(sim, "yard", "lift")
	assert_eq(str(run.result["reading"]), "Feeble to Poor", "the first step failed")
	var warning: Dictionary = sim.find_adventurer("a1").warnings.back()
	assert_eq(str(warning["kind"]), "weakness")
	assert_eq(warning["tags"], ["heavy_combat"])


func test_being_tested_often_is_read_through_temperament() -> void:
	var cases := {80: 2, 50: 0}
	for discipline: int in cases:
		var sim := _sim({"temperament": {"discipline": discipline}})
		var adventurer := sim.find_adventurer("a1")
		var trust := adventurer.trust
		for i: int in range(3):
			_played(sim, "yard", ["lift", "rope", "bags"][i])
			if i < 2:
				assert_eq(adventurer.trust - trust, 0, "nothing at the first two")
		assert_eq(adventurer.trust - trust, cases[discipline], "discipline %d" % discipline)
	var wayward := _sim({"temperament": {"discipline": 20, "ambition": 80}})
	var who := wayward.find_adventurer("a1")
	var before := who.trust
	for format_id: String in ["lift", "rope", "bags"]:
		_played(wayward, "yard", format_id)
	assert_eq(who.trust - before, -2, "distrust, to the ambitious and wayward")
	assert_true(Reactions.EVENTS.has("tested_often"))


func test_telling_them_straight_softly_or_not_at_all() -> void:
	var expected := {"straight": {"trust": 3}, "soften": {"liking": 2}, "keep": {"trust": -1}}
	for how: String in expected:
		var sim := _sim()
		_played(sim, "yard", "lift")
		var adventurer := sim.find_adventurer("a1")
		assert_true(bool(sim.adventurer_view(adventurer)["untold_report"]))
		var before := {"trust": adventurer.trust, "liking": adventurer.liking}
		var out := sim.tell_reading("a1", how)
		assert_true(out["ok"], how)
		for key: String in expected[how]:
			assert_eq(int(adventurer.get(key)) - int(before[key]), int(expected[how][key]), "%s: %s" % [how, key])
		assert_eq(adventurer.untold_run, 0)
		assert_eq(str(out["said"]).is_empty(), how == "keep")
		assert_false(sim.tell_reading("a1", how)["ok"], "told once")
	var nothing := _sim()
	assert_false(nothing.tell_reading("a1", "straight")["ok"], "no report yet")
	assert_true(Simulation.ACTIONS.has("tell_reading"))
