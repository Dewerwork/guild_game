extends GutTest
## How the staff take what happens (R8), for the moves nothing else in the
## suite reaches: each fires its record's move on the right member, by the
## record's own numbers, and counts what their story reads. These pin the
## behaviour while the moves become data.

const H := preload("res://tests/helpers.gd")


func _spirits(member: Staff) -> Array[int]:
	return [member.loyalty, member.morale, member.trust, member.liking]


## Their spirits once the move is applied to before, by their record.
func _moved(member: Staff, before: Array[int], move: String) -> Array[int]:
	var entry: Dictionary = (member.def["moves"] as Dictionary)[move]
	var out: Array[int] = []
	var i := 0
	for key: String in ["loyalty", "morale", "trust", "liking"]:
		out.append(clampi(before[i] + int(entry.get(key, 0)), 0, 100))
		i += 1
	return out


func _content_sim() -> Simulation:
	return Simulation.new(H.content_data(), 1)


func test_refiling_hal_as_a_fighter_or_monk_and_bram_as_a_druid_moves_the_yard_master() -> void:
	for case: Array in [["hal_dray", "Fighter", "hal_filed_fighter"], ["hal_dray", "Monk", "hal_or_bram_refiled"],
			["bram_oxley", "Druid", "hal_or_bram_refiled"]]:
		var sim := _content_sim()
		var jory: Staff = sim.staff["jory_brask"]
		var mirabel: Staff = sim.staff["mirabel_lune"]
		var before := _spirits(jory)
		var mirabel_before := _spirits(mirabel)
		sim._refile(sim.find_adventurer(case[0]), case[1])
		assert_eq(_spirits(jory), _moved(jory, before, case[2]), "%s as %s" % [case[0], case[1]])
		assert_eq(_spirits(mirabel), mirabel_before, "the warden is not moved")


func test_refiling_isaura_as_a_sorcerer_moves_the_warden_and_others_move_nobody() -> void:
	var sim := _content_sim()
	var mirabel: Staff = sim.staff["mirabel_lune"]
	var jory: Staff = sim.staff["jory_brask"]
	var before := _spirits(mirabel)
	var jory_before := _spirits(jory)
	sim._refile(sim.find_adventurer("isaura_vell"), "Sorcerer")
	assert_eq(_spirits(mirabel), _moved(mirabel, before, "isaura_filed_sorcerer"))
	assert_eq(_spirits(jory), jory_before)
	var quiet := _content_sim()
	var spirits_before: Array = []
	for id: String in quiet.staff:
		spirits_before.append(_spirits(quiet.staff[id]))
	quiet._refile(quiet.find_adventurer("hal_dray"), "Rogue")
	quiet._refile(quiet.find_adventurer("isaura_vell"), "Wizard")
	var spirits_after: Array = []
	for id: String in quiet.staff:
		spirits_after.append(_spirits(quiet.staff[id]))
	assert_eq(spirits_after, spirits_before, "other re-filings move nobody")


## A dead member of a party back from a quest the clerk rated at rank.
func _died_on(sim: Simulation, rating: String, exams: Array, signer: String, certified: String) -> Array:
	var adventurer := sim.adventurers[0]
	adventurer.exams.assign(exams)
	if not certified.is_empty():
		adventurer.certified_rank = sim.data.rank_value(certified)
		adventurer.rank_on_file = adventurer.certified_rank
		adventurer.certified_signer = signer
	var quest := Quest.new()
	quest.title = "A test quest"
	quest.player_rating = sim.data.rank_value(rating)
	var party := Party.new()
	party.member_ids.assign([adventurer.id])
	party.fates = {adventurer.id: Outcome.FATE_DEAD}
	return [party, quest]


func test_a_death_at_the_rank_the_visiting_examiner_passed_moves_and_counts_on_her() -> void:
	var sim := _content_sim()
	var thava: Staff = sim.staff["thava_sorn"]
	var before := _spirits(thava)
	var pair := _died_on(sim, "C", [], "thava_sorn", "C")
	sim._certified_in_field(pair[0], pair[1], {"result": "failed"})
	assert_eq(_spirits(thava), _moved(thava, before, "passed_died_at_rank"))
	assert_eq(thava.count("names_added"), 1)


func test_a_death_after_failing_her_exam_moves_and_counts_on_her() -> void:
	var sim := _content_sim()
	var thava: Staff = sim.staff["thava_sorn"]
	var before := _spirits(thava)
	var pair := _died_on(sim, "C", [{"rank": "C", "band": "clear_fail", "signed_by": sim._signer_name("thava_sorn")}], "", "")
	sim._certified_in_field(pair[0], pair[1], {"result": "failed"})
	assert_eq(_spirits(thava), _moved(thava, before, "failed_died_anyway"))
	assert_eq(thava.count("names_added"), 1)


func test_a_death_on_d_work_after_passing_the_d_exam_moves_the_yard_master() -> void:
	var sim := _content_sim()
	var jory: Staff = sim.staff["jory_brask"]
	var before := _spirits(jory)
	var pair := _died_on(sim, "D", [{"rank": "D", "band": "pass", "signed_by": "Someone"}], "", "")
	sim._certified_in_field(pair[0], pair[1], {"result": "failed"})
	assert_eq(_spirits(jory), _moved(jory, before, "passed_died_on_d_work"))


func test_a_charmer_who_comes_home_with_the_work_done_moves_the_examiner_once() -> void:
	var sim := _content_sim()
	var hugh: Staff = sim.staff["hugh_tallis"]
	var adventurer := sim.adventurers[0]
	adventurer.sheet["field_skills"] = {"deception": 3}
	sim.staff_examined["hugh_tallis"] = {adventurer.id: ["charisma"]}
	var quest := Quest.new()
	var party := Party.new()
	party.member_ids.assign([adventurer.id])
	party.fates = {adventurer.id: Outcome.FATE_NONE}
	var before := _spirits(hugh)
	sim._certified_in_field(party, quest, {"result": "completed"})
	assert_eq(_spirits(hugh), _moved(hugh, before, "charmer_proved_sound"))
	assert_has(hugh.flags, "sound:" + adventurer.id)
	var once := _spirits(hugh)
	sim._certified_in_field(party, quest, {"result": "completed"})
	assert_eq(_spirits(hugh), once, "only the first time")


func test_a_caster_who_improves_under_the_warden_moves_her() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Wizard", "D", {"attributes": {"intelligence": {"score": 10, "growth": 100}}})],
		{"training.enabled": true, "training.attribute_factor_instructed": 10.0, "training.magic_factor": 1.0,
			"wards.accident_percent": 0})
	var mirabel: Staff = sim.staff["mirabel_lune"]
	var adventurer := sim.find_adventurer("a1")
	adventurer.training_focus = {"focus": "attribute:intelligence", "by": "clerk", "room": "magic", "until_week": 9}
	var before := _spirits(mirabel)
	var out := sim._train_one(adventurer, 1)
	assert_eq(str(out["result"]), "up")
	assert_eq(str(out["instructor"]), "mirabel_lune")
	assert_eq(_spirits(mirabel), _moved(mirabel, before, "caster_improved"))


func test_a_brave_fighter_let_finish_and_hurt_is_counted_by_the_yard_master() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D", {"temperament": {"courage": 90}})])
	var jory: Staff = sim.staff["jory_brask"]
	var run := TestRun.new()
	run.part = 0
	run.state = "done"
	run.worst_harm = 1
	var margins: Array[int] = [-1]
	var before := _spirits(jory)
	sim._after_bout(run, sim.find_adventurer("a1"), [{"opponent": "d_bout_opponent"}], margins)
	assert_eq(_spirits(jory), _moved(jory, before, "let_brave_finish"))
	assert_eq(jory.count("brave_let_run"), 1)
	assert_eq(jory.count("beaten"), 0)


## A member of staff with a made-up record, to try the reactions on.
func _member(reactions: Array) -> Staff:
	return Staff.from_def({"id": "made_up", "name": "Made Up", "start": {"loyalty": 50, "morale": 50, "trust": 50, "liking": 50},
		"moves": {"pleased": {"morale": 5}, "stung": {"trust": -4}}, "reactions": reactions})


func test_every_fitting_reaction_fires_in_order_with_its_count() -> void:
	var member := _member([{"on": "room_fitted", "move": "pleased"},
		{"on": "signed_fit_over_advice", "when": {"went_well": false}, "move": "stung", "count": "stings"},
		{"on": "signed_fit_over_advice", "when": {"went_well": true}, "move": "pleased"}])
	assert_true(StaffReactions.tell(member, "room_fitted"))
	assert_eq(member.morale, 55)
	assert_true(StaffReactions.tell(member, "signed_fit_over_advice", {"went_well": false}))
	assert_eq([member.trust, member.morale, member.count("stings")], [46, 55, 1])
	assert_false(StaffReactions.tell(member, "died_in_bed"), "no reaction to it")
	assert_false(StaffReactions.tell(member, "signed_fit_over_advice"), "a detail it asks about is missing")
	assert_false(StaffReactions.tell(null, "room_fitted"), "nobody to tell")


func test_telling_everyone_skips_whoever_has_left() -> void:
	var here := _member([{"on": "room_fitted", "move": "pleased"}])
	var gone := _member([{"on": "room_fitted", "move": "pleased"}])
	gone.gone = true
	assert_true(StaffReactions.tell_all({"here": here, "gone": gone}, "room_fitted"))
	assert_eq([here.morale, gone.morale], [55, 50])


func _reaction_problems(reactions: Variant) -> Array[String]:
	var records: Array = []
	for record: Dictionary in GameData.load_default().staff_defs:
		var copy := record.duplicate(true)
		if copy["id"] == "hugh_tallis":
			copy["reactions"] = reactions
		records.append(copy)
	return StaffReactions.validate(H.custom_data([], [], {}, {"staff": records}))


func test_the_real_reactions_are_valid_and_each_mistake_has_its_own_message() -> void:
	assert_eq(StaffReactions.validate(GameData.load_default()), [] as Array[String])
	assert_has(_reaction_problems("all"), "Staff hugh_tallis: reactions must be a list.")
	assert_has(_reaction_problems(["x"]), "Staff hugh_tallis has a reaction that is not an object.")
	assert_has(_reaction_problems([{"on": "sneezed", "move": "edda_chapter"}]),
		"Staff hugh_tallis's reaction to sneezed: sneezed is not an event the game tells staff of.")
	assert_has(_reaction_problems([{"on": "mind_named", "when": {"colour": "red"}, "move": "edda_chapter"}]),
		"Staff hugh_tallis's reaction to mind_named asks about colour, which mind_named does not come with.")
	assert_has(_reaction_problems([{"on": "mind_named"}]), "Staff hugh_tallis's reaction to mind_named has neither a move nor a count.")
	assert_has(_reaction_problems([{"on": "mind_named", "move": "danced"}]),
		"Staff hugh_tallis's reaction to mind_named fires a move the record lacks, danced.")
	assert_has(_reaction_problems([{"on": "mind_named", "count": ""}]), "Staff hugh_tallis's reaction to mind_named counts nothing.")


func test_a_bout_weakness_needs_its_round_and_lines() -> void:
	var records: Array = []
	for record: Dictionary in GameData.load_default().staff_defs:
		var copy := record.duplicate(true)
		if copy["id"] == "hugh_tallis":
			copy["bout_weakness"] = {"after_round": 4}
		records.append(copy)
	assert_has(Staff.validate(H.custom_data([], [], {}, {"staff": records})),
		"Staff hugh_tallis's bout_weakness needs after_round, and the gives_up and cannot_pull lines.")
