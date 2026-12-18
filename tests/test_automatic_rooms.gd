extends GutTest
## The rooms that run themselves, dispatch puzzle stage K8
## (docs/design/dispatch-puzzle-build-brief.md, section 13): Sister Thole
## sees to a known wound the morning after it is on file, with no order; the
## temple halves the days for its price; someone sent out hurt counts a
## level lower in every skill, by the truth on the job and by the file on
## the form; training is one free choice that raises a skill a level, proven;
## the orders she no longer needs are refused, and appraisal keeps only what
## nothing else can tell; and with rooms.automatic off, none of it.

const H := preload("res://tests/helpers.gd")
const C := preload("res://tests/test_conditions.gd")

const ON := {"rooms.automatic": true, "resolution.puzzle": true}
const OFF := {"resolution.puzzle": true}
## Everyone does as they are told.
const BIDDABLE := {"requests.follow_min": 100}


func _sim(overrides: Dictionary = ON, count: int = 1) -> Simulation:
	var all := BIDDABLE.duplicate()
	all.merge(overrides, true)
	var people: Array = []
	for i: int in range(count):
		people.append(H.adventurer("a%d" % (i + 1), "Fighter", "D",
			{"skill_levels": {"weapons": 3, "shield_work": 2}, "skills_claimed": {"weapons": 3, "perception": 2}}))
	return H.quiet_sim({"visible_tags": ["heavy_combat"]}, people, all)


## A condition gained on a guild quest and on file, so the desk pays for it.
static func _from_quest(sim: Simulation, adventurer_id: String, cond_id: String, known: bool = true) -> Dictionary:
	var cond := C.give(sim, adventurer_id, cond_id, known)
	cond["source"] = "quest:99"
	return cond


# --- The content ------------------------------------------------------------------


func test_the_content_holds_together() -> void:
	var data := H.content_data()
	assert_eq(Infirmary.validate(data), [] as Array[String])
	assert_eq(SkillTraining.validate(data), [] as Array[String])
	assert_true(Skills.BY.has("training"), "training is a way of proving a skill")


func test_every_wound_that_heals_has_something_she_gives_herself() -> void:
	var data := H.content_data()
	for def: Dictionary in data.conditions.values():
		if Conditions.BODY_KINDS.has(str(def["kind"])) and def.get("heal_days") != null:
			assert_false(Infirmary.treatment_for(data, def).is_empty(), str(def["id"]))


# --- With the switch off ---------------------------------------------------------------


func test_with_the_switch_off_nothing_changes() -> void:
	var sim := _sim(OFF)
	var ribs := _from_quest(sim, "a1", "cracked_ribs")
	H.end_days(sim, 1)
	assert_eq(ribs["treated"], [], "nobody sees to it unasked")
	assert_true(sim.assess("a1")["ok"], "the assessment is still ordered")
	assert_true(sim.treat("a1", int(ribs["uid"]), "care")["ok"], "and treatment")
	assert_false(sim.temple_heal("a1")["ok"])
	assert_false(sim.train("a1", "perception")["ok"])
	assert_eq(SkillTraining.options(sim, "a1"), [] as Array[Dictionary])
	assert_false(sim.infirmary_view().has("temple_heal"))
	assert_false(sim.adventurer_view(sim.find_adventurer("a1")).has("skill_training"))
	assert_eq(Infirmary.hurt_ids([sim.find_adventurer("a1")], null, sim.tuning), [] as Array[String])
	assert_eq(Infirmary.retired(sim, "assess"), "")
	assert_eq(SkillTraining.order_retired(sim), "")


# --- She sees to them herself ----------------------------------------------------------


func test_she_sees_to_a_known_wound_the_next_morning_without_an_order() -> void:
	var sim := _sim()
	var ribs := _from_quest(sim, "a1", "cracked_ribs")
	var budget := sim.money.desk_budget
	var slots := sim.calendar.slots_left
	H.end_days(sim, 1)
	var a1 := sim.find_adventurer("a1")
	assert_eq(ribs["treated"], ["rest"], "bed rest, the first treatment marked automatic")
	assert_eq(int(ribs["bonus_left"]), 1, "rest's day saved, in a bed")
	assert_true(a1.in_bed)
	assert_eq(a1.bed_payer, "desk", "a quest's harm, so the desk pays for the bed")
	assert_true(a1.held, "and she keeps them back")
	assert_eq(str(a1.reports[0]["kind"]), "assessment", "her look at them is on the file")
	assert_eq(sim.money.desk_budget, budget, "no fee for the look or the rest")
	assert_eq(sim.calendar.slots_left, slots, "no stamp")
	assert_eq(sim.events.of_type("treated"), [] as Array[Dictionary], "it was nobody's order")
	assert_true(sim.day_log.any(func(line: String) -> bool: return line.contains("saw to")), "the day log says so")


func test_a_wound_rest_does_nothing_for_gets_care_for_free() -> void:
	var sim := _sim()
	var septic := _from_quest(sim, "a1", "septic_wound")
	var budget := sim.money.desk_budget
	H.end_days(sim, 1)
	assert_eq(septic["treated"], ["care"])
	assert_eq(sim.money.desk_budget, budget, "her care is free; only the bed's nights are paid")


func test_with_no_bed_free_they_rest_at_home_at_half_what_it_saves() -> void:
	var sim := _sim(ON, 5)
	var arms: Array[Dictionary] = []
	for i: int in range(1, 6):
		arms.append(_from_quest(sim, "a%d" % i, "broken_arm"))
	H.end_days(sim, 1)
	assert_eq(sim.beds.size(), 4)
	assert_false(sim.find_adventurer("a5").in_bed)
	assert_eq(int(arms[4]["bonus_left"]), 1, "two days of rest saved, halved at home")
	assert_eq(int(arms[0]["bonus_left"]), 2)


func test_a_wound_nobody_knows_of_is_left_to_them() -> void:
	var sim := _sim()
	var ribs := _from_quest(sim, "a1", "cracked_ribs", false)
	H.end_days(sim, 1)
	assert_eq(ribs["treated"], [], "she sees to what is on file")
	assert_false(sim.find_adventurer("a1").in_bed)


func test_she_sees_to_them_once() -> void:
	var sim := _sim()
	_from_quest(sim, "a1", "cracked_ribs")
	H.end_days(sim, 1)
	var reports := sim.find_adventurer("a1").reports.size()
	H.end_days(sim, 1)
	assert_eq(sim.find_adventurer("a1").reports.size(), reports, "no second look at the same ribs")


# --- The temple ----------------------------------------------------------------------


func test_the_temple_halves_the_days_left_for_its_price() -> void:
	var sim := _sim()
	var arm := _from_quest(sim, "a1", "broken_arm")
	H.end_days(sim, 1)
	var before := Infirmary.days_left(arm)
	var budget := sim.money.desk_budget
	var slots := sim.calendar.slots_left
	var result := sim.temple_heal("a1")
	assert_true(result["ok"])
	assert_eq(Infirmary.days_left(arm), ceili(float(before) / 2.0))
	assert_eq(sim.money.desk_budget, budget - 30, "money.temple_heal, from the desk")
	assert_eq(sim.calendar.slots_left, slots, "no stamp")
	assert_true(bool(arm["halved"]))
	var treated := sim.events.of_type("treated")
	assert_eq(treated.size(), 1, "the clerk's order is remembered")
	assert_eq(str(treated[0]["people"][EventLog.CLERK]), "had_them_treated")


func test_the_temple_halves_each_hurt_once() -> void:
	var sim := _sim()
	_from_quest(sim, "a1", "broken_arm")
	assert_true(sim.temple_heal("a1")["ok"])
	var again := sim.temple_heal("a1")
	assert_false(again["ok"])
	assert_string_contains(str(again["error"]), "left for the temple")


func test_the_temple_is_refused_with_nothing_to_halve_or_no_budget() -> void:
	var sim := _sim()
	assert_false(sim.temple_heal("a1")["ok"], "nothing on file")
	_from_quest(sim, "a1", "broken_arm")
	sim.money.desk_budget = 10
	assert_eq(str(sim.temple_heal("a1")["error"]), "The desk budget cannot cover the temple.")


func test_the_infirmary_view_offers_the_temple_for_whoever_has_something_on_file() -> void:
	var sim := _sim(ON, 2)
	_from_quest(sim, "a1", "broken_arm")
	var temple: Dictionary = sim.infirmary_view()["temple_heal"]
	assert_eq(int(temple["cost"]), 30)
	assert_eq(str(temple["people"]["a1"]), "", "the temple can be sent for")
	assert_false((temple["people"] as Dictionary).has("a2"), "nothing on file for a2")


# --- The orders she no longer needs --------------------------------------------------


func test_the_orders_she_no_longer_needs_are_refused() -> void:
	var sim := _sim()
	var ribs := _from_quest(sim, "a1", "cracked_ribs")
	var assessed := sim.assess("a1")
	assert_false(assessed["ok"])
	assert_string_contains(str(assessed["error"]), "nothing to order")
	for treatment: String in ["rest", "care", "temple"]:
		assert_false(sim.treat("a1", int(ribs["uid"]), treatment)["ok"], treatment)
	assert_eq(Infirmary.retired(sim, "wardwork"), "", "Mirabel's wardwork is still ordered")
	assert_eq(ribs["treated"], [])


func test_the_old_order_to_train_at_a_focus_is_refused() -> void:
	var sim := _sim({"rooms.automatic": true, "training.enabled": true})
	var sent := sim.send_to_room("a1", "yard", "train", "attribute:strength")
	assert_false(sent["ok"])
	assert_string_contains(str(sent["error"]), "Pick the skill")


func test_appraisal_keeps_only_evidence_and_old_workings() -> void:
	assert_true(Appraisal.still_appraised({"plot_fact": "p/f"}), "a plot's evidence")
	assert_true(Appraisal.still_appraised({"magical": true, "does": "x"}), "a working with no enchantment")
	assert_false(Appraisal.still_appraised({"magical": true, "enchant": {"skill": "weapons"}}), "read under the glass")
	assert_false(Appraisal.still_appraised({"name": "Rope"}), "plain")


# --- Sent out hurt -------------------------------------------------------------------


func test_someone_hurt_counts_a_level_lower_in_every_skill() -> void:
	var sim := _sim()
	var a1 := sim.find_adventurer("a1")
	C.give(sim, "a1", "hurt")
	var line := Puzzle.line("heavy_combat", 3, Cover.BEST, "job", "main", "full")
	var members: Array[Adventurer] = [a1]
	assert_eq(int(Cover.line_cover(line, members, sim.data, false)["reached"]), 3, "with nobody named, as before")
	var hurt := Infirmary.hurt_ids(members, null, sim.tuning)
	assert_eq(hurt, ["a1"] as Array[String])
	var covered := Cover.line_cover(line, members, sim.data, false, [], [], hurt)
	assert_eq(int(covered["reached"]), 2)
	assert_eq(int(covered["short"]), 1)


func test_the_badly_hurt_are_not_counted_as_hurt_since_they_count_nothing() -> void:
	var sim := _sim()
	C.give(sim, "a1", "badly_hurt")
	assert_eq(Infirmary.hurt_ids([sim.find_adventurer("a1")], null, sim.tuning), [] as Array[String])


func test_the_form_counts_a_hurt_on_file_and_the_job_counts_the_truth() -> void:
	var sim := _sim(ON, 2)
	C.give(sim, "a1", "hurt")
	C.give(sim, "a2", "hurt", false)
	var members: Array[Adventurer] = [sim.find_adventurer("a1"), sim.find_adventurer("a2")]
	assert_eq(Infirmary.hurt_ids(members, sim.knowledge, sim.tuning), ["a1"] as Array[String], "the file")
	assert_eq(Infirmary.hurt_ids(members, null, sim.tuning), ["a1", "a2"] as Array[String], "the truth")


func test_the_dispatch_form_names_who_is_hurt_and_counts_them_lower() -> void:
	var sim := _sim()
	H.post(sim, "q1", "D", 1)
	var well := sim.cover_view("q1", ["a1"])
	C.give(sim, "a1", "hurt")
	var hurt := sim.cover_view("q1", ["a1"])
	assert_eq(int(hurt["gauge"]["short"]), int(well["gauge"]["short"]) + 1)
	assert_string_contains(str(hurt["gauge"]["text"]), "a level lower")
	var name := str(sim.find_adventurer("a1").name)
	# The job's slip writes them so (quest slip QB-7).
	assert_eq_deep(hurt["gauge"]["hurt"], {"a1": "%s, hurt" % name})


func test_a_party_sent_out_hurt_meets_its_lines_a_level_lower() -> void:
	var sim := _sim()
	C.give(sim, "a1", "hurt")
	H.post(sim, "q1", "D", 1)
	var sent := H.send(sim, "q1", ["a1"])
	assert_true(sent["ok"], str(sent.get("error", "")))
	var party := sim.find_party(int(sent["party_id"]))
	var rolled: Array = party.puzzle["rolled"]
	var work := rolled.filter(func(line: Dictionary) -> bool: return str(line["tag"]) == "heavy_combat")
	assert_false(work.is_empty())
	assert_eq(int(work[0]["reached"]), Skills.level(sim.find_adventurer("a1"), "weapons") - 1)


# --- Training -------------------------------------------------------------------------


func test_training_raises_a_skill_a_level_proven_after_its_days() -> void:
	var sim := _sim()
	var a1 := sim.find_adventurer("a1")
	var slots := sim.calendar.slots_left
	var budget := sim.money.desk_budget
	var was := Skills.level(a1, "perception")
	var sent := sim.train("a1", "perception")
	assert_true(sent["ok"], str(sent.get("error", "")))
	assert_eq(sim.calendar.slots_left, slots, "free: no stamp")
	assert_eq(sim.money.desk_budget, budget, "and no fee")
	assert_eq(str(sent["room"]), SheetKnowledge.trial_room(sim.data, "perception"), "the room its tag names")
	assert_false(a1.is_offered(sim.knowledge), "away while they train")
	H.end_days(sim, 4)
	assert_eq(Skills.level(a1, "perception"), was, "nothing until the fifth night")
	assert_eq(a1.room_today, str(sent["room"]), "in the room each day")
	H.end_days(sim, 1)
	assert_eq(Skills.level(a1, "perception"), was + 1)
	var known: Dictionary = a1.skill_knowledge["perception"]
	assert_eq([str(known["state"]), int(known["level"]), str(known["by"])], [Skills.PROVEN, was + 1, "training"])
	assert_eq(a1.skill_training, {})
	assert_eq(str(a1.reports[0]["kind"]), "training")
	assert_true(a1.is_offered(sim.knowledge), "back from the room")


func test_any_skill_can_be_trained_in_class_or_not() -> void:
	var sim := _sim()
	assert_true(sim.train("a1", "spellcraft")["ok"], "a Fighter at Spellcraft, in the Magic Room")
	assert_eq(sim.find_adventurer("a1").booked_room(), "magic")


func test_what_training_is_refused_for() -> void:
	var sim := _sim(ON, 2)
	assert_eq(str(sim.train("a1", "juggling")["error"]), "There is no such skill.")
	assert_true(sim.train("a1", "perception")["ok"])
	assert_string_contains(str(sim.train("a1", "weapons")["error"]), "not free")


func test_a_skill_at_the_top_is_proven_where_it_is() -> void:
	var sim := _sim()
	var a1 := sim.find_adventurer("a1")
	var top := sim.tuning.get_int("skills.max_level")
	a1.skill_levels["weapons"] = top
	assert_true(sim.train("a1", "weapons")["ok"], "refusing would tell the clerk a level nothing has proven")
	H.end_days(sim, 5)
	assert_eq(Skills.level(a1, "weapons"), top)
	assert_eq([str(a1.skill_knowledge["weapons"]["state"]), int(a1.skill_knowledge["weapons"]["level"])], [Skills.PROVEN, top])


func test_the_options_show_only_what_is_on_file() -> void:
	var sim := _sim()
	var options := SkillTraining.options(sim, "a1")
	assert_eq(options.size(), sim.data.skill_order.size(), "every skill has a room")
	for option: Dictionary in options:
		var known: Variant = sim.find_adventurer("a1").skill_knowledge.get(str(option["skill"]))
		assert_eq(int(option["level"]), int((known as Dictionary)["level"]) if known is Dictionary else -1, str(option["skill"]))
	var shield: Dictionary = options.filter(func(o: Dictionary) -> bool: return o["skill"] == "shield_work")[0]
	assert_eq(str(shield["state"]), "blank", "their true Shield work 2 is never shown")
	assert_true(sim.train("a1", "perception")["ok"])
	assert_eq(SkillTraining.options(sim, "a1"), [] as Array[Dictionary], "nothing more while they train")


func test_the_file_says_what_they_are_training() -> void:
	var sim := _sim()
	sim.train("a1", "perception")
	var training: Dictionary = sim.adventurer_view(sim.find_adventurer("a1"))["skill_training"]
	assert_eq(str(training["name"]), "Perception")
	assert_eq(int(training["ends"]), sim.calendar.day + 4)


func test_someone_gone_before_their_training_ends_has_nothing_filed() -> void:
	var sim := _sim()
	var a1 := sim.find_adventurer("a1")
	var was := Skills.level(a1, "perception")
	sim.train("a1", "perception")
	a1.on_roster = false
	H.end_days(sim, 5)
	assert_eq(Skills.level(a1, "perception"), was)
	assert_eq(a1.skill_training, {})


func test_a_training_under_way_is_saved() -> void:
	var sim := _sim()
	assert_true(sim.train("a1", "perception")["ok"])
	var loaded := Simulation.from_save(sim.data, bytes_to_var(var_to_bytes(sim.snapshot())))
	var back := loaded.find_adventurer("a1")
	assert_eq(back.skill_training, sim.find_adventurer("a1").skill_training)
	H.end_days(loaded, 5)
	assert_eq(Skills.state_of(back, "perception"), Skills.PROVEN, "it ends after a load")


func test_the_temple_and_training_replay_from_the_action_log() -> void:
	var sim := _sim(ON, 2)
	_from_quest(sim, "a1", "broken_arm")
	H.end_days(sim, 1)
	assert_true(sim.temple_heal("a1")["ok"])
	assert_true(sim.train("a2", "perception")["ok"])
	H.end_days(sim, 5)
	var replay := _sim(ON, 2)
	_from_quest(replay, "a1", "broken_arm")
	for action: Dictionary in sim.action_log:
		replay.apply_action(action)
	assert_eq(JSON.stringify(replay.snapshot()), JSON.stringify(sim.snapshot()))


func test_a_save_with_the_switch_off_holds_nothing_new() -> void:
	var sim := _sim(OFF)
	for row: Variant in sim.snapshot()["adventurers"]:
		assert_false((row as Dictionary).has("skill_training"))
