extends GutTest
## The proctors' biases in attribute tests (R4; CON-1, RPT-3), from the
## Guild Staff doc: Hugh reads charm a band low on Charisma (charm_low) and
## tidy answers a band high on the Paper and the Oral (tidy_high), and
## records a lie only when the file proves it (file_lies); Jory reads a
## caster's Strength and Constitution a band low and stops them a step early
## (glass), and lets a brave fighter go on (never_call_brave). Every rule
## that pulls a reading writes its reason.

const H := preload("res://tests/helpers.gd")

## Tests on, everyone follows a request, and no harm unless a test asks for it.
const ON := {"tests.enabled": true, "requests.follow_base": 100, "tests.risk_per_step_over": 0}


func _sim(sheet: Dictionary, cls: String = "Fighter", overrides: Dictionary = {}) -> Simulation:
	var all := ON.duplicate()
	all.merge(overrides, true)
	var full := {"attributes": {"strength": 12, "dexterity": 12, "constitution": 12, "intelligence": 12, "wisdom": 12,
		"charisma": 12}}
	for key: String in sheet:
		if key == "attributes":
			(full["attributes"] as Dictionary).merge(sheet["attributes"], true)
		else:
			full[key] = sheet[key]
	return H.quiet_sim({}, [H.adventurer("a1", cls, "D", full)], all)


## Books a1 for a format and lets its proctor play it out overnight.
func _played(sim: Simulation, room: String, format_id: String) -> TestRun:
	var out := sim.send_to_room("a1", room, "test", format_id)
	assert_true(out["ok"], str(out))
	sim.end_day()
	return sim.find_run(int(out["run"]["id"]))


func _has(lines: Array, text: String) -> bool:
	return lines.any(func(line: Variant) -> bool: return str(line).contains(text))


func test_every_new_rule_is_known_and_on_its_proctor() -> void:
	for rule: String in ["charm_low", "tidy_high", "file_lies", "glass"]:
		assert_true(Bias.RULES.has(rule), rule)
	var data := H.content_data()
	assert_eq(Staff.validate(data), [] as Array[String])
	var sim := _sim({})
	for rule: String in ["charm_low", "tidy_high", "file_lies"]:
		assert_true(Bias.has(sim.staff["hugh_tallis"], rule), rule)
	assert_true(Bias.has(sim.staff["jory_brask"], "glass"))


func test_hugh_reads_a_smooth_talker_a_band_low_on_charisma_and_says_why() -> void:
	var plain := _played(_sim({"attributes": {"charisma": 13}}), "testing", "panel")
	var smooth := _played(_sim({"attributes": {"charisma": 13}, "field_skills": {"deception": 2}}), "testing", "panel")
	assert_eq(int(smooth.result["low_band"]), int(plain.result["low_band"]) - 1, "%s / %s" % [
		smooth.result["reading"], plain.result["reading"]])
	assert_true(_has(smooth.result["reasons"], "Pleasant manner; unverified."), "the reason (CON-1)")
	assert_true(_has(smooth.report["lines"], "Pleasant manner; unverified."))
	assert_false(_has(plain.result["reasons"], "Pleasant manner"))


func test_every_report_hugh_writes_on_a_charmer_says_so() -> void:
	var run := _played(_sim({"field_skills": {"deception": 3}}), "testing", "watch")
	assert_true(_has(run.report["lines"], "Pleasant manner; unverified."), "on a Wisdom test too, without a band moved")
	assert_false(_has(run.result["reasons"], "Pleasant manner"))


func test_hugh_reads_tidy_answers_a_band_high_on_the_paper_and_the_oral() -> void:
	var tidy_sheet := {"temperament": {"discipline": 80}, "attributes": {"intelligence": 13}}
	var plain := _played(_sim({"attributes": {"intelligence": 13}}), "testing", "paper")
	var tidy := _played(_sim(tidy_sheet), "testing", "paper")
	assert_eq(int(tidy.result["low_band"]), int(plain.result["low_band"]) + 1)
	assert_true(_has(tidy.result["reasons"], "Neat, ordered answers."))
	var oral := _played(_sim(tidy_sheet), "testing", "oral")
	assert_true(_has(oral.result["reasons"], "Neat, ordered answers."))
	var puzzle := _played(_sim(tidy_sheet), "testing", "puzzle_box")
	assert_false(_has(puzzle.result["reasons"], "Neat, ordered"), "not on the Puzzle Box")


func test_hugh_records_a_lie_only_when_the_file_proves_it() -> void:
	var sheet := {"temperament": {"honesty": 20}, "field_skills": {"persuasion": 0, "deception": 0}}
	var sim := _sim(sheet)
	var adventurer := sim.find_adventurer("a1")
	adventurer.claimed_rank = sim.data.rank_value("C")
	adventurer.rank_on_file = sim.data.rank_value("D")
	var out := sim.send_to_room("a1", "testing", "test", "panel")
	var run_id := int(out["run"]["id"])
	assert_true(sim.test_move(run_id, "ask", "why_you")["ok"])
	assert_true(sim.test_move(run_id, "call")["ok"])
	var run := sim.find_run(run_id)
	assert_true(_has(run.report["lines"], "Said they had done it at C. The file says otherwise."))
	# The same bluff, with nothing on file against it.
	var unproven := _sim(sheet)
	unproven.find_adventurer("a1").claimed_rank = unproven.data.rank_value("D")
	var again := unproven.send_to_room("a1", "testing", "test", "panel")
	unproven.test_move(int(again["run"]["id"]), "ask", "why_you")
	unproven.test_move(int(again["run"]["id"]), "call")
	var bluffed := unproven.find_run(int(again["run"]["id"]))
	assert_false(_has(bluffed.report["lines"], "The file says otherwise"))
	assert_true(_has(bluffed.report["lines"], "Answered well."), "the bluff stands")


func test_jory_reads_a_casters_strength_and_constitution_a_band_low() -> void:
	var fighter := _played(_sim({"attributes": {"strength": 13}}, "Fighter"), "yard", "lift")
	var caster := _played(_sim({"attributes": {"strength": 13}}, "Wizard"), "yard", "lift")
	assert_lt(int(caster.result["low_band"]), int(fighter.result["low_band"]), "%s / %s" % [caster.result["reading"],
		fighter.result["reading"]])
	assert_true(_has(caster.result["reasons"], "Casters are glass"))
	assert_true(_has(caster.report["lines"], "Casters are glass"))
	var dexterity := _played(_sim({"attributes": {"dexterity": 13}}, "Wizard"), "yard", "bags")
	assert_false(_has(dexterity.result["reasons"], "glass"), "only Strength and Constitution")


func test_jory_stops_a_caster_a_step_early() -> void:
	var sim := _sim({"attributes": {"strength": 13}}, "Wizard")
	var out := sim.send_to_room("a1", "yard", "test", "lift")
	var run_id := int(out["run"]["id"])
	for i: int in range(3):
		sim.test_move(run_id, "push")
	# 13 against 12: only just made it. Jory would stop here.
	assert_eq(str(sim.run_view(sim.find_run(run_id))["advised"]), "call")
	assert_string_contains(str(sim.run_view(sim.find_run(run_id))["advice"]), "She'll crack")
	var fighter := _sim({"attributes": {"strength": 13}}, "Fighter")
	var fighter_run := int(fighter.send_to_room("a1", "yard", "test", "lift")["run"]["id"])
	for i: int in range(3):
		fighter.test_move(fighter_run, "push")
	assert_eq(str(fighter.run_view(fighter.find_run(fighter_run))["advised"]), "push", "a fighter goes on")


func test_jory_lets_a_brave_fighter_go_on_hurt_and_calls_the_rest() -> void:
	var risky := {"tests.risk_per_step_over": 100}
	var brave := _sim({"attributes": {"strength": 9}, "temperament": {"courage": 80}}, "Fighter", risky)
	var brave_run := int(brave.send_to_room("a1", "yard", "test", "lift")["run"]["id"])
	brave.test_move(brave_run, "push")
	brave.test_move(brave_run, "push")
	assert_eq(brave.find_run(brave_run).worst_harm, 1)
	assert_true(brave.find_run(brave_run).is_open(), "never_call_brave, in a test too")
	var other := _sim({"attributes": {"strength": 9}, "temperament": {"courage": 50}}, "Fighter", risky)
	var other_run := int(other.send_to_room("a1", "yard", "test", "lift")["run"]["id"])
	other.test_move(other_run, "push")
	other.test_move(other_run, "push")
	assert_false(other.find_run(other_run).is_open(), "called at hurt")
	assert_eq(other.find_run(other_run).called_by, "jory_brask")


func test_no_reading_is_pulled_without_its_reason() -> void:
	# Each sheet trips one rule or one pull; the reading moved has a reason.
	var cases := [
		[{"attributes": {"charisma": 13}, "field_skills": {"deception": 2}}, "Fighter", "testing", "panel"],
		[{"temperament": {"discipline": 80}, "attributes": {"intelligence": 13}}, "Fighter", "testing", "paper"],
		[{"attributes": {"strength": 13}}, "Wizard", "yard", "lift"],
		[{"temperament": {"courage": 30, "ambition": 70}, "attributes": {"wisdom": 13}}, "Fighter", "testing", "watch"],
		[{"field_skills": {"survival": 3}, "attributes": {"wisdom": 13}}, "Fighter", "testing", "sand_tray"],
	]
	for row: Array in cases:
		var run := _played(_sim(row[0], row[1]), row[2], row[3])
		assert_false((run.result["reasons"] as Array).is_empty(), "%s has its reason" % row[3])
		for reason: String in run.result["reasons"]:
			assert_true(_has(run.report["lines"], reason), "%s is on the report" % reason)
