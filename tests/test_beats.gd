extends GutTest
## The debrief as beats and the guild card, stage K4
## (docs/design/dispatch-puzzle-build-brief.md, 9): one beat for each line
## met, in layer order; who is named (the lead as "I"); a near miss and a
## failure with its stake; a line nobody could try; a piece that helped; a
## quest's own lines win; a death said first; skills proven after use; the
## slip as the party found it; and the checks on the words.

const H := preload("res://tests/helpers.gd")
const ON := {"resolution.layers": true, "resolution.puzzle": true, "debrief.beats": true}

var _data: GameData
var _quest: Quest
var _members: Array = []


func before_each() -> void:
	_data = H.content_data(ON)
	_mark(_data)
	_quest = Quest.from_def(H.quest("q1", {"visible_tags": ["heavy_combat"], "hidden_hazards": ["undead"]}), _data, 1)
	_members = [_made("a1", "Tamsin Ferrow", {"weapons": 3}), _made("a2", "Bryn Holt", {"tracking": 2}),
		_made("a3", "Hal Dray", {"perception": 1})]


## Every skill's lines and the shared words, each marked, so a test can see
## which bank a beat came from.
func _mark(data: GameData) -> void:
	var files := {}
	for skill_id: String in data.skill_order:
		files[skill_id] = {"skill": skill_id, "covered": ["COVERED %s {name} {tag}" % skill_id],
			"near_miss": ["NEAR %s {name}" % skill_id], "failed": ["FAILED %s {name}" % skill_id]}
	var nobody := {}
	for tag: String in data.tags:
		nobody[tag] = {"near_miss": ["NOBODY_NEAR %s" % tag], "failed": ["NOBODY_FAILED %s" % tag]}
	data.reports["beats"] = files
	data.reports["debrief_beats"] = {"with_item": ["ITEM {item}"],
		"stakes": {"time": ["STAKE time"], "reward": ["STAKE reward"], "blood": {"hurt": ["BLOOD hurt"], "spared": ["BLOOD spared"]},
			"job": {"travel": ["JOB travel"], "main": ["JOB main"], "return": ["JOB return"]}},
		"nobody": nobody}


func _made(id: String, name: String, levels: Dictionary, fields: Dictionary = {}) -> Adventurer:
	var sheet := {"name": name, "skill_levels": levels}
	sheet.merge(fields, true)
	return Adventurer.from_def(GameData._complete_sheet(H.adventurer(id, "Fighter", "D", sheet), _data.classes), _data)


## A line as the resolver rolled it.
func _rolled(tag: String, layer: String, by: Array, skills: Array, fields: Dictionary = {}) -> Dictionary:
	var line := Puzzle.line(tag, 3, Cover.BEST, "job", layer)
	line.merge({"reached": 3, "short": 0, "gap": false, "unproven": false, "by": by, "skills": skills,
		"chance": 0.0, "roll": -1.0, "failed": false}, true)
	line.merge(fields, true)
	return line


func _layer(name: String, rolled: Array, harm: Dictionary = {}) -> Dictionary:
	return {"layer": name, "tier": {"id": "clean_success"}, "hazards": [], "encounter": {}, "skill_notes": [],
		"found": [], "gear_used": [], "rolled": rolled, "harm": harm}


## A party of a1 (the lead), a2 and a3 with these layers.
func _party(layers: Array) -> Party:
	var party := Party.new()
	party.id = 1
	party.lead_id = "a1"
	party.member_ids.assign(["a1", "a2", "a3"])
	party.layers.assign(layers)
	party.reached_work = true
	party.tier = {"id": "clean_success", "completed": true}
	return party


func _beats(party: Party, quest: Quest = _quest, data: GameData = _data) -> Array[Dictionary]:
	return Beats.build(party, quest, _members, data, "test")


func _texts(beats: Array[Dictionary]) -> Array[String]:
	var out: Array[String] = []
	for beat: Dictionary in beats:
		out.append(str(beat["text"]))
	return out


# --- One beat for each line, in order ------------------------------------------------


func test_one_beat_for_each_line_in_layer_order() -> void:
	var party := _party([
		_layer(LayerFit.TRAVEL, [_rolled("wilderness", LayerFit.TRAVEL, ["a2"], ["tracking"], {"route": true})]),
		_layer(LayerFit.MAIN, [_rolled("heavy_combat", LayerFit.MAIN, ["a1"], ["weapons"]),
			_rolled("traps", LayerFit.MAIN, ["a3"], ["perception"])]),
		_layer(LayerFit.RETURN, [_rolled("beasts", LayerFit.RETURN, ["a2"], ["tracking"])]),
	])
	var beats := _beats(party)
	var order: Array = beats.map(func(beat: Dictionary) -> String: return "%s:%s" % [beat["layer"], beat["tag"]])
	assert_eq(order, ["travel:wilderness", "main:heavy_combat", "main:traps", "return:beasts"])


func test_off_there_are_no_beats() -> void:
	var data := H.content_data({"resolution.layers": true, "resolution.puzzle": true, "debrief.beats": false})
	var party := _party([_layer(LayerFit.MAIN, [_rolled("heavy_combat", LayerFit.MAIN, ["a1"], ["weapons"])])])
	assert_true(Beats.build(party, _quest, _members, data, "test").is_empty())
	assert_false(Beats.on(H.content_data({"resolution.puzzle": false, "debrief.beats": true}).tuning),
		"the beats need the puzzle")


# --- Who is named ------------------------------------------------------------------


func test_a_covered_line_names_who_covered_it_in_their_skill() -> void:
	var party := _party([_layer(LayerFit.MAIN, [_rolled("traps", LayerFit.MAIN, ["a3"], ["perception"])])])
	var beat: Dictionary = _beats(party)[0]
	assert_eq(str(beat["text"]), "COVERED perception Hal traps", "first name, the skill's own covered line, the tag")
	assert_eq(str(beat["how"]), Beats.COVERED)
	assert_eq(beat["by"], ["a3"] as Array[String])


func test_the_lead_is_i_and_comes_last() -> void:
	var party := _party([_layer(LayerFit.MAIN, [
		_rolled("heavy_combat", LayerFit.MAIN, ["a1"], ["weapons"]),
		_rolled("wilderness", LayerFit.MAIN, ["a1", "a2"], ["survival", "tracking"], {"rule": Cover.SUM})])])
	assert_eq(_texts(_beats(party)), ["COVERED weapons I heavy combat", "COVERED survival Bryn and I wilderness"] as Array[String])


func test_on_a_line_everyone_must_meet_that_came_up_short_only_those_below_it_are_named() -> void:
	var line := _rolled("heavy_combat", LayerFit.MAIN, ["a1", "a2", "a3"], ["weapons", "", ""],
		{"rule": Cover.EVERYONE, "reached": 0, "short": 3})
	var beat: Dictionary = _beats(_party([_layer(LayerFit.MAIN, [line])]))[0]
	assert_eq(beat["by"], ["a2", "a3"] as Array[String], "Tamsin has the level; Bryn and Hal have nothing for it")
	assert_eq(str(beat["text"]), "NEAR weapons Bryn and Hal")


# --- How it went ---------------------------------------------------------------------


func test_a_near_miss_is_a_short_line_that_passed_its_roll() -> void:
	var line := _rolled("heavy_combat", LayerFit.MAIN, ["a1"], ["weapons"], {"reached": 2, "short": 1, "chance": 20.0, "roll": 60.0})
	var beat: Dictionary = _beats(_party([_layer(LayerFit.MAIN, [line])]))[0]
	assert_eq(str(beat["how"]), Beats.NEAR_MISS)
	assert_eq(str(beat["text"]), "NEAR weapons I")


func test_a_failed_line_says_what_its_stake_cost() -> void:
	var party := _party([
		_layer(LayerFit.TRAVEL, [_rolled("wilderness", LayerFit.TRAVEL, ["a2"], ["tracking"], {"short": 1, "failed": true, "stake": "time"})]),
		_layer(LayerFit.MAIN, [_rolled("heavy_combat", LayerFit.MAIN, ["a1"], ["weapons"], {"short": 1, "failed": true}),
			_rolled("traps", LayerFit.MAIN, ["a3"], ["perception"], {"short": 2, "failed": true, "stake": "blood"})],
			{"a1": Outcome.FATE_NONE, "a3": Outcome.FATE_HURT}),
		_layer(LayerFit.RETURN, [_rolled("beasts", LayerFit.RETURN, ["a2"], ["tracking"], {"short": 1, "failed": true, "stake": "blood"})]),
	])
	assert_eq(_texts(_beats(party)), ["FAILED tracking Bryn STAKE time", "FAILED weapons I JOB main",
		"FAILED perception Hal BLOOD hurt", "FAILED tracking Bryn BLOOD spared"] as Array[String],
		"the job's by its layer; blood by whether anyone there came to harm")


func test_a_line_nobody_could_try_is_told_by_its_tag() -> void:
	var line := _rolled("undead", LayerFit.MAIN, [], [], {"reached": 0, "short": 4, "gap": true, "shown": Puzzle.BLANK})
	var near := line.duplicate()
	var failed := line.duplicate()
	failed["failed"] = true
	failed["stake"] = "reward"
	var beats := _beats(_party([_layer(LayerFit.MAIN, [near, failed])]))
	assert_eq(_texts(beats), ["NOBODY_NEAR undead", "NOBODY_FAILED undead STAKE reward"] as Array[String])
	assert_eq(str(beats[0]["skill"]), "")
	assert_true(bool(beats[0]["blank"]), "a line the slip did not show")


func test_a_piece_that_helped_is_named_after_the_line() -> void:
	var item_id := ""
	for id: Variant in _data.items:
		if Enchant.of_item(_data.item_def(str(id))).size() > 0:
			item_id = str(id)
			break
	assert_false(item_id.is_empty(), "an enchanted piece to test with")
	var line := _rolled("heavy_combat", LayerFit.MAIN, ["a1"], ["weapons"], {"items": [item_id]})
	var text := str(_beats(_party([_layer(LayerFit.MAIN, [line])]))[0]["text"])
	assert_eq(text, "COVERED weapons I heavy combat ITEM %s" % str(_data.item_def(item_id)["name"]).to_lower())


func test_a_line_that_asked_for_nothing_with_nobody_on_it_is_not_told() -> void:
	var line := _rolled("traps", LayerFit.MAIN, [], [], {"level": 0, "reached": 0})
	assert_true(_beats(_party([_layer(LayerFit.MAIN, [line])])).is_empty())


# --- A quest's own lines -------------------------------------------------------------


func test_a_quest_s_own_lines_win_over_the_skill_s() -> void:
	var own := {"heavy_combat": {"covered": "OWN {name} held the bridge.", "failed": ["OWN lost the bridge."]}}
	var data := H.custom_data([H.quest("q1", {"visible_tags": ["heavy_combat"], "beat_lines": own})], [], ON)
	_mark(data)
	assert_eq(Beats.validate_own("Quest q1", own, data), [] as Array[String])
	var quest := Quest.from_def(data.quest_def("q1"), data, 1)
	var party := _party([_layer(LayerFit.MAIN, [
		_rolled("heavy_combat", LayerFit.MAIN, ["a2"], ["weapons"]),
		_rolled("heavy_combat", LayerFit.MAIN, ["a2"], ["weapons"], {"short": 1, "failed": true}),
		_rolled("heavy_combat", LayerFit.MAIN, ["a2"], ["weapons"], {"short": 1}),
		_rolled("traps", LayerFit.MAIN, ["a3"], ["perception"])])])
	assert_eq(_texts(Beats.build(party, quest, _members, data, "test")), ["OWN Bryn held the bridge.",
		"OWN lost the bridge. JOB main", "NEAR weapons Bryn", "COVERED perception Hal traps"] as Array[String],
		"its own where it has them, the skill's where it has none")


# --- In the debrief ------------------------------------------------------------------


func _sim() -> Simulation:
	var people := [H.adventurer("a1", "Fighter", "D", {"name": "Tamsin Ferrow", "temperament": {"sociability": 90}}),
		H.adventurer("a2", "Fighter", "D", {"name": "Bryn Holt", "temperament": {"sociability": 10}})]
	var settings := ON.duplicate()
	settings["stake.gap_death_percent"] = 0
	var sim := H.quiet_sim({"visible_tags": ["heavy_combat"], "hidden_hazards": ["undead"], "distance_days": 0}, people, settings)
	_mark(sim.data)
	return sim


func _send(sim: Simulation) -> Party:
	H.post(sim, "q1", "D", 2)
	var sent := H.send(sim, "q1", ["a1", "a2"])
	assert_true(bool(sent["ok"]), str(sent.get("error", "")))
	return sim.find_party(int(sent.get("party_id", 0)))


func _debrief(sim: Simulation, party: Party) -> void:
	H.end_days_until(sim, party.return_day)
	assert_true(bool(sim.debrief(party.id)["ok"]))


func test_the_beats_are_told_in_their_layer_s_part() -> void:
	var sim := _sim()
	var party := _send(sim)
	_debrief(sim, party)
	var beats: Array = party.report.get("beats", [])
	assert_eq(beats.size(), (party.puzzle["rolled"] as Array).size(), "one beat for each line met")
	var told: Array = []
	for part: Dictionary in party.report["parts"]:
		for line: Dictionary in part["lines"]:
			told.append(str(line["text"]))
	for beat: Dictionary in beats:
		assert_true(told.has(str(beat["text"])), "told: %s" % beat["text"])
		assert_true(str(party.report["text"]).contains(str(beat["text"])), "in the minutes: %s" % beat["text"])


func test_a_death_is_said_first_and_once() -> void:
	var sim := _sim()
	var party := _send(sim)
	var dead := sim.find_adventurer("a2")
	party.fates[dead.id] = Outcome.FATE_DEAD
	dead.alive = false
	_debrief(sim, party)
	var text := str(party.report["text"])
	var lines := text.split("\n")
	assert_true(lines[1].contains("We lost %s" % dead.name), "the lead's first words, after the clerk's: %s" % text)
	assert_eq(text.count("We lost"), 1, "said once")
	var first_beat := str(party.report["beats"][0]["text"])
	assert_lt(text.find("We lost"), text.find(first_beat), "before the beats")


func test_a_hidden_hazard_told_in_a_beat_is_told_to_the_clerk() -> void:
	var sim := _sim()
	var party := _send(sim)
	_debrief(sim, party)
	var quest: Quest = sim.quests["q1"]
	assert_true(party.report["beats"].any(func(beat: Dictionary) -> bool: return bool(beat["blank"])),
		"the undead line, which the slip did not show, was told")
	assert_true(quest.told.has("hazards"))
	assert_true(quest.hazards_reported)


# --- The guild card ------------------------------------------------------------------


func test_the_card_proves_each_skill_that_covered_a_line() -> void:
	var tamsin: Adventurer = _members[0]
	var bryn: Adventurer = _members[1]
	tamsin.skill_knowledge = {"weapons": Skills.entry(Skills.CLAIMED, 2, 1, "claim")}
	bryn.skill_knowledge = {}
	var party := _party([])
	party.puzzle = {"seen": [], "rolled": [_rolled("heavy_combat", LayerFit.MAIN, ["a1"], ["weapons"]),
		_rolled("wilderness", LayerFit.MAIN, ["a2"], ["tracking"], {"short": 1})]}
	Beats.card(party, [tamsin, bryn] as Array[Adventurer], _data, 9)
	assert_eq(tamsin.skill_knowledge["weapons"], Skills.entry(Skills.PROVEN, 3, 9, "card"), "proven at its true level")
	assert_false(bryn.skill_knowledge.has("tracking"), "a line short proves nothing it was not claimed for")


func test_the_card_proves_a_claim_that_failed_at_its_true_level() -> void:
	var bryn: Adventurer = _members[1]
	bryn.skill_knowledge = {"tracking": Skills.entry(Skills.CLAIMED, 4, 1, "claim")}
	var seen := _rolled("wilderness", LayerFit.MAIN, ["a2"], ["tracking"], {"unproven": true, "reached": 4})
	var party := _party([])
	party.puzzle = {"seen": [seen], "rolled": [_rolled("wilderness", LayerFit.MAIN, ["a2"], ["tracking"],
		{"reached": 2, "short": 1, "failed": true})]}
	Beats.card(party, [bryn] as Array[Adventurer], _data, 9)
	assert_eq(bryn.skill_knowledge["tracking"], Skills.entry(Skills.PROVEN, 2, 9, "card"))


func test_the_card_passes_over_the_dead_and_keeps_what_was_already_proven() -> void:
	var tamsin: Adventurer = _members[0]
	tamsin.skill_knowledge = {"weapons": Skills.entry(Skills.PROVEN, 3, 1, "bout")}
	var hal: Adventurer = _members[2]
	hal.skill_knowledge = {}
	var party := _party([])
	party.puzzle = {"seen": [], "rolled": [_rolled("heavy_combat", LayerFit.MAIN, ["a1"], ["weapons"]),
		_rolled("traps", LayerFit.MAIN, ["a3"], ["perception"])]}
	Beats.card(party, [tamsin] as Array[Adventurer], _data, 9)
	assert_eq(tamsin.skill_knowledge["weapons"], Skills.entry(Skills.PROVEN, 3, 1, "bout"), "as it was")
	assert_true(hal.skill_knowledge.is_empty(), "Hal did not come home")


func test_after_the_debrief_a_member_s_skill_is_proven() -> void:
	var sim := _sim()
	var party := _send(sim)
	var counted: Dictionary = party.puzzle["rolled"][0]
	assert_eq(int(counted["short"]), 0, "a D Fighter covers a D job's fighting")
	var who := sim.find_adventurer(str(counted["by"][0]))
	var skill := str(counted["skills"][0])
	_debrief(sim, party)
	assert_eq(Skills.state_of(who, skill), Skills.PROVEN)
	assert_eq(str(who.skill_knowledge[skill]["by"]), "card")
	assert_eq(int(who.skill_knowledge[skill]["level"]), Skills.level(who, skill))


# --- The slip as the party found it ------------------------------------------------


func test_after_a_debrief_the_slip_shows_every_line_at_its_truth() -> void:
	var quest := Quest.from_def(H.quest("q1", {"visible_tags": ["heavy_combat"], "hidden_hazards": ["undead"],
		"claimed_rank": "E", "true_rank": "D"}), _data, 1)
	var before: Dictionary = PuzzleView.slip(quest, _data)["puzzle"]
	assert_eq(before["lines"].size(), 1, "the hidden hazard is not on the slip")
	assert_eq(int(before["lines"][0]["level"]), 2, "asked at the client's estimate")
	assert_false(before.has("heading"))
	quest.debriefed = true
	var after: Dictionary = PuzzleView.slip(quest, _data)["puzzle"]
	assert_eq(after["lines"].size(), 2, "and now it is")
	assert_eq(int(after["lines"][0]["level"]), 3, "at its true level")
	assert_eq(str(after["heading"]), str(_data.reports["puzzle"]["found"]))
	var off := H.content_data({"resolution.puzzle": true, "debrief.beats": false})
	assert_eq((PuzzleView.slip(quest, off)["puzzle"]["lines"] as Array).size(), 1, "with the beats off, as it was")


# --- The words ---------------------------------------------------------------------


func test_the_words_as_written_pass_their_checks() -> void:
	assert_eq(Beats.validate(H.content_data()), [] as Array[String])


func test_the_checks_find_a_missing_skill_a_bad_placeholder_and_an_unknown_tag() -> void:
	var data := H.content_data()
	(data.reports["beats"] as Dictionary).erase("weapons")
	data.reports["beats"]["tracking"]["covered"] = ["{who} tracked them."]
	var problems := Beats.validate(data)
	assert_true(problems.any(func(problem: String) -> bool: return problem.contains("no file for the skill weapons")), str(problems))
	assert_true(problems.any(func(problem: String) -> bool: return problem.contains("{who}")), str(problems))
	var own := Beats.validate_own("Quest q1", {"dragons": {"covered": "x"}, "traps": {"won": "x"}}, data)
	assert_true(own.any(func(problem: String) -> bool: return problem.contains("unknown tag: dragons")), str(own))
	assert_true(own.any(func(problem: String) -> bool: return problem.contains("has won")), str(own))
