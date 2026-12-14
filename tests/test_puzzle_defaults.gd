extends GutTest
## The default puzzle, stage K1 (docs/design/dispatch-puzzle-build-brief.md,
## 4.2 and 6.4): a quest record and a plot slip each give their lines, built
## from the loaded Quest and never written to a file; The Drive's party
## limits; a hand-written block wins; the same quest gives the same block;
## and the checks on a written block.

const H := preload("res://tests/helpers.gd")
const PUZZLE := {"resolution.puzzle": true}
const LAYERS := {"resolution.puzzle": true, "resolution.layers": true}


func _quest(fields: Dictionary, overrides: Dictionary = PUZZLE) -> Array:
	var data := H.custom_data([H.quest("q1", fields)], [], overrides)
	return [Quest.from_def(data.quest_def("q1"), data, 1), data]


func _slip_quest(data: GameData, beat_id: String) -> Quest:
	var def_id := Quest.slip_def_id("the_drive", beat_id, beat_id)
	return Quest.from_slip("the_drive", beat_id, PlotDesk.slip_for(data, def_id), data, 1)


func _lines_of(lines: Array) -> Array[String]:
	var out: Array[String] = []
	for line: Dictionary in lines:
		out.append("%s %d %s %s %s %s" % [line["tag"], int(line["level"]), line["rule"], line["stake"], line["layer"],
			line["shown"]])
	return out


# --- A quest record ----------------------------------------------------------------------


func test_a_quest_record_gives_its_visible_tags_at_its_rank_and_its_hazards_blank() -> void:
	var made := _quest({"true_rank": "C", "visible_tags": ["undead", "traps"], "hidden_hazards": ["flying"]})
	var block := Puzzle.of(made[0], made[1])
	assert_eq(_lines_of(block["tags"]), [
		"undead 4 best job main full",
		"traps 4 best blood main full",
		"flying 4 best blood main blank",
	] as Array[String])
	assert_false(bool(block["written"]))


func test_the_slip_asks_at_the_client_s_estimate_and_the_party_meets_the_truth() -> void:
	var made := _quest({"true_rank": "B", "claimed_rank": "E", "visible_tags": ["beasts"], "hidden_hazards": ["traps"]})
	var lines: Array = Puzzle.of(made[0], made[1])["tags"]
	assert_eq(int(lines[0]["level"]), 5, "the party meets the true rank's level")
	assert_eq(int(lines[0][Puzzle.ASKED]), 2, "the slip asks at the client's estimate")
	var asked := Puzzle.as_asked(lines)
	assert_eq(asked.map(func(each: Dictionary) -> int: return int(each["level"])), [2, 2])
	assert_false(asked[0].has(Puzzle.ASKED))
	assert_eq(int(lines[0]["level"]), 5, "as_asked leaves the block as it was")


func test_an_honest_estimate_or_a_rank_the_debrief_told_asks_at_the_truth() -> void:
	var honest := _quest({"true_rank": "C", "claimed_rank": "C"})
	assert_false((Puzzle.of(honest[0], honest[1])["tags"][0] as Dictionary).has(Puzzle.ASKED))
	var told := _quest({"true_rank": "B", "claimed_rank": "E"})
	(told[0] as Quest).told.append("rank")
	assert_false((Puzzle.of(told[0], told[1])["tags"][0] as Dictionary).has(Puzzle.ASKED),
		"once a debrief has told the clerk the rank, the slip asks at it")


func test_a_quest_record_takes_the_guild_s_party_limits_not_its_party_size() -> void:
	var made := _quest({"party_size": 3})
	var block := Puzzle.of(made[0], made[1])
	assert_eq(int(block["party_min"]), 1)
	assert_eq(int(block["party_max"]), 4)


func test_a_hazard_on_the_road_is_a_blank_line_in_its_own_layer() -> void:
	var fields := {"visible_tags": ["beasts"], "road_hazards": [{"tag": "traps", "layer": "travel"},
		{"tag": "flying", "layer": "return"}]}
	var made := _quest(fields, LAYERS)
	assert_eq(_lines_of(Puzzle.of(made[0], made[1])["tags"]), [
		"traps 3 best blood travel blank",
		"beasts 3 best job main full",
		"flying 3 best blood return blank",
	] as Array[String], "in layer order")
	var one_roll := _quest(fields)
	assert_eq(_lines_of(Puzzle.of(one_roll[0], one_roll[1])["tags"]), [
		"beasts 3 best job main full",
		"traps 3 best blood main blank",
		"flying 3 best blood main blank",
	] as Array[String], "with layers off a road's hazards are met at the work, as before roads")


func test_a_quest_with_only_hidden_tags_stakes_the_job_on_the_first() -> void:
	var made := _quest({"visible_tags": [], "hidden_hazards": ["undead"]})
	assert_eq(_lines_of(Puzzle.of(made[0], made[1])["tags"]), ["undead 3 best job main blank"] as Array[String])


# --- A plot slip -------------------------------------------------------------------------


func test_a_drive_slip_gives_its_true_tags_less_its_hazards_and_its_hazards_blank() -> void:
	var data := H.content_data(PUZZLE)
	var block := Puzzle.of(_slip_quest(data, "m1_kell_giant"), data)
	assert_eq(_lines_of(block["tags"]), [
		"negotiation 4 best job main full",
		"heavy_combat 4 best blood main blank",
	] as Array[String], "a slip's visible_tags are empty: its tags less its hazards are what the client says")


func test_the_drive_s_slips_carry_their_party_limits() -> void:
	var data := H.content_data(PUZZLE)
	var foxes := Puzzle.of(_slip_quest(data, "m1_east_foxes"), data)
	assert_eq([int(foxes["party_min"]), int(foxes["party_max"])], [2, 3])
	var chain := _slip_quest(data, "m4_surveyors_chain")
	assert_eq([Puzzle.least(chain, data), Puzzle.most(chain, data)], [2, 2])
	var off := H.content_data()
	assert_eq([Puzzle.least(chain, off), Puzzle.most(chain, off)], [1, 4], "with the puzzle off, the guild's limits")


func test_every_drive_slip_has_a_line_and_a_job() -> void:
	var data := H.content_data(PUZZLE)
	for beat: Dictionary in PlotContent.plot(data, "the_drive")["beats"]:
		for slip: Dictionary in beat["slips"]:
			var quest := Quest.from_slip("the_drive", str(beat["id"]), slip, data, 1)
			var lines: Array = Puzzle.of(quest, data)["tags"]
			assert_false(lines.is_empty(), "%s has lines" % slip["id"])
			assert_true(lines.any(func(line: Dictionary) -> bool: return str(line["stake"]) == Puzzle.JOB),
				"%s stakes the job" % slip["id"])


# --- A written block ---------------------------------------------------------------------


func test_a_quest_s_own_block_wins() -> void:
	var own := {"tags": [{"tag": "beasts", "level": 2, "stake": "job"},
		{"tag": "wilderness", "level": 1, "rule": "everyone", "stake": "time", "layer": "travel"}], "party_min": 2,
		"party_max": 3}
	var made := _quest({"puzzle": own})
	var block := Puzzle.of(made[0], made[1])
	assert_true(bool(block["written"]))
	assert_eq(_lines_of(block["tags"]), [
		"wilderness 1 everyone time travel full",
		"beasts 2 best job main full",
	] as Array[String], "the defaults filled in, in layer order")
	assert_eq([int(block["party_min"]), int(block["party_max"])], [2, 3])
	assert_eq(Puzzle.validate(made[1]), [] as Array[String])


## The content, with The Drive's East foxes slip carrying this block. Loaded
## plots are frozen: this edits a copy and freezes it again.
func _foxes_with(block: Dictionary) -> GameData:
	var data := H.content_data(PUZZLE)
	var plots: Array = []
	for plot: Dictionary in data.plots:
		var copy := plot.duplicate(true)
		for beat: Dictionary in copy.get("beats", []):
			for slip: Dictionary in beat.get("slips", []):
				if str(slip["id"]) == "m1_east_foxes":
					slip["truth"]["puzzle"] = block
		plots.append(copy)
	data.plots.assign(PlotContent.freeze(plots))
	return data


func test_a_slip_s_own_block_wins() -> void:
	var data := _foxes_with({"tags": [{"tag": "beasts", "level": 1, "stake": "job"}], "party_max": 2})
	var block := Puzzle.of(_slip_quest(data, "m1_east_foxes"), data)
	assert_eq(_lines_of(block["tags"]), ["beasts 1 best job main full"] as Array[String])
	assert_eq([int(block["party_min"]), int(block["party_max"])], [2, 2], "the slip's least, the block's most")
	assert_eq(PlotChecks.validate(data).filter(func(problem: String) -> bool: return problem.contains("puzzle")),
		[] as Array[String])


func test_a_slip_s_block_is_checked_with_the_plot() -> void:
	var data := _foxes_with({"tags": [{"tag": "beasts", "level": 1, "stake": "luck"}]})
	var problems := PlotChecks.validate(data)
	assert_true(problems.any(func(problem: String) -> bool: return problem.contains("stake") and problem.contains("luck")),
		"\n".join(problems))


func test_a_bad_block_is_reported() -> void:
	var data := H.content_data()
	var bad := {"tags": [{"tag": "dragons", "level": 9, "rule": "most", "stake": "luck", "layer": "sky", "shown": "maybe"},
		{"tag": "beasts", "level": 1, "stake": "time"}], "party_min": 3, "party_max": 2}
	var problems := Puzzle.validate_block("Quest q9", bad, data)
	for word: String in ["unknown tag: dragons", "level 9", "rule most", "stake luck", "layer sky", "shown maybe",
			"stakes the job on no line", "party_min 3 and party_max 2"]:
		assert_true(problems.any(func(problem: String) -> bool: return problem.contains(word)), "reports %s" % word)
	assert_eq(Puzzle.validate_block("Quest q9", {"lines": []}, data).size(), 1, "a block with no tags list")


func test_the_content_and_the_tuning_hold_together() -> void:
	var data := H.content_data()
	assert_eq(Puzzle.validate(data), [] as Array[String])
	var live := GameData.load_files(H.CLASSES, GameData.QUESTS_DIR, "res://data/adventurers.json", "res://data/tuning.json")
	assert_eq(Puzzle.validate(live), [] as Array[String])
	var wrong := H.content_data({"puzzle.tier_job": "routed", "puzzle.first_stake": "luck"})
	assert_eq(Puzzle.validate(wrong).size(), 2)


# --- Built, never written ------------------------------------------------------------------


func test_the_same_quest_gives_the_same_block_and_no_file_changes() -> void:
	var before := _data_files()
	var data := H.content_data(LAYERS)
	var blocks: Array[String] = []
	for def: Dictionary in data.quests:
		var quest := Quest.from_def(def, data, 1)
		blocks.append(JSON.stringify(Puzzle.of(quest, data)))
		assert_eq(JSON.stringify(Puzzle.of(quest, data)), blocks.back(), "%s gives the same block" % def["id"])
		assert_false(def.has("puzzle"), "%s's record is not written to" % def["id"])
	for beat: Dictionary in PlotContent.plot(data, "the_drive")["beats"]:
		for slip: Dictionary in beat["slips"]:
			var quest := Quest.from_slip("the_drive", str(beat["id"]), slip, data, 1)
			Puzzle.of(quest, data)
			assert_false((slip["truth"] as Dictionary).has("puzzle"), "%s's truth is not written to" % slip["id"])
	var again := H.content_data(LAYERS)
	for i: int in data.quests.size():
		assert_eq(JSON.stringify(Puzzle.of(Quest.from_def(again.quests[i], again, 1), again)), blocks[i])
	assert_eq(_data_files(), before, "no file in data/ changed")


## Every quest and Drive file's text.
func _data_files() -> Dictionary:
	var out := {}
	for folder: String in [GameData.QUESTS_DIR, "res://data/plots/the_drive/beats"]:
		for file_name: String in DirAccess.get_files_at(folder):
			out[file_name] = FileAccess.get_file_as_string(folder.path_join(file_name))
	return out
