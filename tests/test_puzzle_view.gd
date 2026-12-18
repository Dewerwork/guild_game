extends GutTest
## The dispatch puzzle on the screen, stage K1 (docs/design/dispatch-puzzle-build-brief.md,
## 6.5): the slip's lines and party limits, the cover of the people at the
## counter as the clerk's files have them, and a file's skills. Only what the
## clerk can read: never a blank line, never a level the client did not give,
## never the truth behind a claim. Off, the views are what they were.

const H := preload("res://tests/helpers.gd")
const QUEST := {"true_rank": "D", "visible_tags": ["heavy_combat", "undead"], "hidden_hazards": ["traps"]}


func _sim(on: bool, quest_fields: Dictionary = QUEST) -> Simulation:
	var sim := H.quiet_sim(quest_fields, [
		H.adventurer("a1", "Fighter", "D", {"skill_levels": {"weapons": 3}, "skills_proven": {"weapons": "card"}}),
		H.adventurer("a2", "Cleric", "D", {"skill_levels": {"holy_rites": 2}}),
		H.adventurer("a3", "Fighter", "D", {"skill_levels": {"weapons": 1}, "skills_claimed": {"weapons": 3}}),
	], {"resolution.puzzle": on})
	H.post(sim, "q1", "D", 2)
	return sim


func _texts(lines: Array) -> Array[String]:
	var out: Array[String] = []
	for line: Dictionary in lines:
		out.append(str(line["text"]))
	return out


func _states(view: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for line: Dictionary in view["lines"]:
		out.append("%s %s %d %s" % [line["tag"], line["state"], int(line["short"]), line["window"]])
	return out


# --- Off ---------------------------------------------------------------------------------


func test_off_the_views_are_what_they_were() -> void:
	var sim := _sim(false)
	assert_false(sim.quest_view(sim.quests["q1"]).has("puzzle"))
	var file := sim.adventurer_view(sim.find_adventurer("a1"))
	assert_false(file.has("skills"))
	assert_false(file.has("skills_heading"))
	assert_eq_deep(sim.cover_view("q1", ["a1"]), {})


# --- The slip ----------------------------------------------------------------------------


func test_a_slip_shows_its_lines_and_never_a_blank_one() -> void:
	var sim := _sim(true)
	var puzzle: Dictionary = sim.quest_view(sim.quests["q1"])["puzzle"]
	var heavy := sim.data.tag_label("heavy_combat")
	var undead := sim.data.tag_label("undead")
	assert_eq(_texts(puzzle["lines"]), ["%s 3, one member; if short, risks the job" % heavy, "%s 3, one member; if short, risks injury" % undead] as Array[String])
	for line: Dictionary in puzzle["lines"]:
		assert_ne(str(line["tag"]), sim.data.tag_label("traps"), "a hidden hazard is not on the slip")
	assert_eq(int(puzzle["party_min"]), sim.tuning.get_int("party.min_size"))
	assert_eq(int(puzzle["party_max"]), sim.tuning.get_int("party.max_size"))
	assert_eq(str(puzzle["party_text"]), "A party of %d to %d." % [int(puzzle["party_min"]), int(puzzle["party_max"])])


func test_a_level_the_client_did_not_give_is_a_question_mark_everywhere() -> void:
	var fields := QUEST.duplicate()
	fields["puzzle"] = {"tags": [{"tag": "heavy_combat", "level": 5, "stake": "job", "shown": "level_hidden"}],
		"party_min": 1, "party_max": 2}
	var sim := _sim(true, fields)
	var line: Dictionary = sim.quest_view(sim.quests["q1"])["puzzle"]["lines"][0]
	assert_eq(int(line["level"]), -1)
	assert_eq(str(line["head"]), "%s, level not given, one member" % sim.data.tag_label("heavy_combat"))
	assert_false(str(line["text"]).contains("5"), "the level is never shown")
	assert_eq(str(sim.quest_view(sim.quests["q1"])["puzzle"]["party_text"]), "A party of 1 to 2.")
	var cover := sim.cover_view("q1", ["a1"])
	assert_eq(_states(cover), ["%s unknown 0 %s, level not given" % [sim.data.tag_label("heavy_combat"),
		sim.data.tag_label("heavy_combat")]] as Array[String],
		"two short of a level nobody was told is not shown as short")
	assert_eq(int(cover["gauge"]["short"]), 0)


# --- The counter -------------------------------------------------------------------------


func test_the_cover_shows_each_line_covered_short_or_nobody() -> void:
	var sim := _sim(true)
	var heavy := sim.data.tag_label("heavy_combat")
	var undead := sim.data.tag_label("undead")
	assert_eq(_states(sim.cover_view("q1", ["a1"])), ["%s covered 0 %s 3, met" % [heavy, heavy],
		"%s nobody 0 %s 3, nobody has it" % [undead, undead]] as Array[String], "each window's hover (QB-6)")
	var both := sim.cover_view("q1", ["a1", "a2"])
	assert_eq(_states(both), ["%s covered 0 %s 3, met" % [heavy, heavy], "%s short 1 %s 3, 1 short, on their word" % [undead, undead]] as Array[String],
		"a2's holy rites are only claimed")
	assert_eq(int(both["gauge"]["short"]), 1)
	assert_eq(int(both["gauge"]["unproven"]), 1)
	assert_eq(str(both["gauge"]["dial"]), "5 of 6 levels met", "the dial's hover")
	assert_false(both["gauge"].has("text"), "no sentence: nothing prints one (QB-20)")
	assert_false(both["lines"][0].has("cover"))


func test_the_cover_reads_the_clerk_s_files_never_the_truth() -> void:
	var sim := _sim(true)
	var cover := sim.cover_view("q1", ["a3", "a2"])
	assert_eq(str(cover["lines"][0]["state"]), "covered", "a3 says weapons 3; the truth is 1")
	assert_true(bool(cover["lines"][0]["unproven"]))
	assert_false(JSON.stringify(cover).contains("\"reached\""), "no reach, no chance, no roll")
	assert_false(JSON.stringify(cover).contains("chance"))


func test_the_slip_and_the_cover_ask_at_the_client_s_estimate_never_the_true_rank() -> void:
	var sim := _sim(true, {"true_rank": "B", "claimed_rank": "D", "visible_tags": ["heavy_combat"]})
	var heavy := sim.data.tag_label("heavy_combat")
	var line: Dictionary = sim.quest_view(sim.quests["q1"])["puzzle"]["lines"][0]
	assert_eq(int(line["level"]), 3, "a D estimate; the truth is B, 5")
	assert_eq(str(line["text"]), "%s 3, one member; if short, risks the job" % heavy)
	assert_false(JSON.stringify(sim.quest_view(sim.quests["q1"])).contains("\"asked\""))
	assert_eq(_states(sim.cover_view("q1", ["a1"])), ["%s covered 0 %s 3, met" % [heavy, heavy]] as Array[String],
		"weapons 3 covers what the slip asks, though not the truth")


func test_what_the_clerk_saw_at_dispatch_is_the_slip_s_ask_and_the_party_meets_the_truth() -> void:
	var sim := _sim(true, {"true_rank": "B", "claimed_rank": "D", "visible_tags": ["heavy_combat"]})
	var sent := H.send(sim, "q1", ["a1"])
	assert_true(bool(sent["ok"]), str(sent.get("error", "")))
	var party := sim.find_party(int(sent.get("party_id", 0)))
	assert_eq(int(party.puzzle["seen"][0]["level"]), 3)
	assert_eq(int(party.puzzle["seen"][0]["short"]), 0)
	assert_eq(int(party.puzzle["gauge"]["short"]), 0)
	assert_eq(int(party.puzzle["rolled"][0]["level"]), 5)
	assert_eq(int(party.puzzle["rolled"][0]["short"]), 2)


func test_with_nobody_in_the_row_every_line_is_nobody_s() -> void:
	var sim := _sim(true)
	var cover := sim.cover_view("q1", [])
	assert_eq(str(cover["gauge"]["dial"]), "0 of 6 levels met")
	for line: Dictionary in cover["lines"]:
		assert_eq(str(line["state"]), "nobody")


func test_a_quest_not_posted_has_no_cover() -> void:
	assert_eq_deep(_sim(true).cover_view("nowhere", ["a1"]), {})


# --- The file ----------------------------------------------------------------------------


func test_a_file_shows_every_tag_and_its_three_skills_as_the_clerk_knows_them() -> void:
	var sim := _sim(true)
	var file := sim.adventurer_view(sim.find_adventurer("a3"))
	assert_eq(str(file["skills_heading"]), "Skills")
	var rows: Array = file["skills"]
	assert_eq(rows.size(), 8, "a row for each tag")
	var heavy: Dictionary = rows[0]
	assert_eq(str(heavy["tag"]), sim.data.tag_label("heavy_combat"))
	assert_eq((heavy["skills"] as Array).size(), 3)
	assert_eq_deep(heavy["skills"][0], {"name": "Weapons", "state": "claimed", "level": 3})
	assert_eq_deep(heavy["skills"][1], {"name": "Shield work", "state": "blank", "level": -1})
	var proven: Dictionary = sim.adventurer_view(sim.find_adventurer("a1"))["skills"][0]["skills"][0]
	assert_eq_deep(proven, {"name": "Weapons", "state": "proven", "level": 3})


# --- The slip's words, two rows to a line (quest slip brief QS1) --------------------------


func test_every_row_has_its_ids_and_its_two_rows() -> void:
	var sim := _sim(true)
	var lines: Array = sim.quest_view(sim.quests["q1"])["puzzle"]["lines"]
	var first: Dictionary = lines[0]
	assert_eq(str(first["tag_id"]), "heavy_combat")
	assert_eq(str(first["rule_id"]), "best")
	assert_eq(str(first["stake_id"]), "job")
	assert_eq(str(first["head"]), "%s 3, one member" % sim.data.tag_label("heavy_combat"))
	assert_eq(str(first["risk"]), "if short, risks the job")
	assert_eq(str(lines[1]["risk"]), "if short, risks injury", "blood, in the slip's words")
	assert_eq(str(first["stake"]), "the job", "the stake as the books and the beats name it is kept")
	for line: Dictionary in lines:
		assert_false(line.has("was_hidden"), "nothing is found before a debrief")


func test_the_key_holds_only_the_rules_the_slip_uses_each_once() -> void:
	var fields := QUEST.duplicate()
	fields["puzzle"] = {"tags": [{"tag": "heavy_combat", "level": 3, "rule": "sum", "stake": "job"},
		{"tag": "undead", "level": 2, "rule": "best", "stake": "blood"},
		{"tag": "arcane", "level": 2, "rule": "sum", "stake": "time"}], "party_min": 1, "party_max": 4}
	var sim := _sim(true, fields)
	var puzzle: Dictionary = sim.quest_view(sim.quests["q1"])["puzzle"]
	assert_eq(puzzle["key"], ["Party total: all levels added up.", "One member: the highest level counts."] as Array[String],
		"in the order each rule first appears, and never every member's, which the slip does not use")
	assert_eq(str(puzzle["lines"][2]["risk"]), "if short, risks delay")


func test_a_line_the_debrief_found_says_it_was_hidden() -> void:
	var data := H.content_data({"resolution.puzzle": true, "debrief.beats": true})
	var quest := Quest.from_def(H.quest("q1", {"visible_tags": ["heavy_combat"], "hidden_hazards": ["undead"],
		"true_rank": "D"}), data, 1)
	quest.debriefed = true
	var lines: Array = PuzzleView.slip(quest, data)["puzzle"]["lines"]
	assert_eq(lines.size(), 2)
	assert_false(lines[0].has("was_hidden"), "the slip showed it")
	assert_true(bool(lines[1]["was_hidden"]))
	assert_eq(str(lines[1]["risk"]), "was hidden, risks injury")


func test_the_gauge_measures_levels_as_the_brief_s_worked_example() -> void:
	var fields := QUEST.duplicate()
	fields["puzzle"] = {"tags": [{"tag": "heavy_combat", "level": 3, "stake": "job"},
		{"tag": "undead", "level": 3, "stake": "blood"}], "party_min": 1, "party_max": 4}
	var sim := _sim(true, fields)
	var nobody: Dictionary = sim.cover_view("q1", [])["gauge"]
	assert_eq([int(nobody["covered"]), int(nobody["levels"])], [0, 6], "two lines, three levels each")
	var one: Dictionary = sim.cover_view("q1", ["a1"])["gauge"]
	assert_eq([int(one["covered"]), int(one["levels"])], [3, 6], "weapons 3 meets the first; nobody has the second")
	var two: Dictionary = sim.cover_view("q1", ["a1", "a2"])["gauge"]
	assert_eq([int(two["covered"]), int(two["levels"])], [5, 6], "holy rites 2, a level short of the second")
	assert_eq_deep(two["hurt"], {})


func test_a_level_not_given_is_not_measured() -> void:
	var fields := QUEST.duplicate()
	fields["puzzle"] = {"tags": [{"tag": "heavy_combat", "level": 5, "stake": "job", "shown": "level_hidden"},
		{"tag": "undead", "level": 3, "stake": "blood"}], "party_min": 1, "party_max": 4}
	var sim := _sim(true, fields)
	var gauge: Dictionary = sim.cover_view("q1", ["a1", "a2"])["gauge"]
	assert_eq([int(gauge["covered"]), int(gauge["levels"])], [2, 3], "only the undead line is judged")
	var lines: Array = sim.cover_view("q1", [])["lines"]
	assert_eq(str(lines[0]["window"]), "%s, nobody has it" % sim.data.tag_label("heavy_combat"),
		"nobody has a line whose level was not given: its tag alone")
