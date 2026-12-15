extends GutTest
## The balance tool (quest resolution brief, section 6): its options, the
## party builder's four kinds, the kit it lends, and that the same options
## always give the same report.

const H := preload("res://tests/helpers.gd")
const Balance := preload("res://tools/balance_sim.gd")

var _data: GameData
var _roster: Array[Dictionary] = []
var _people: Array[Dictionary] = []


func before_all() -> void:
	_data = H.content_data()
	_roster = Balance.make_roster(_data, false)
	_people = Balance.make_people(_roster, _data)


func _covered(members: Array[Adventurer], tag: String) -> bool:
	for adventurer: Adventurer in members:
		if int(adventurer.effective_skills().get(tag, 0)) >= 1:
			return true
	return false


func _uncovered(members: Array[Adventurer], quest: Quest) -> int:
	var count := 0
	for tag: String in quest.visible_tags:
		count += 0 if _covered(members, tag) else 1
	return count


func _rank_sum(members: Array[Adventurer]) -> int:
	var sum := 0
	for adventurer: Adventurer in members:
		sum += adventurer.true_rank
	return sum


# --- Options ------------------------------------------------------------------------


func test_options_are_read_with_or_without_equals() -> void:
	var options := Balance.parse_options(PackedStringArray(["--rules", "today", "--runs=5", "--ranks", "--kit", "best,full",
		"--cohesion", "0,-20", "--seed", "3", "--name=x"]))
	assert_eq_deep(options["rules"], ["today"])
	assert_eq(int(options["runs"]), 5)
	assert_true(bool(options["ranks"]))
	assert_eq_deep(options["kits"], ["best", "full"])
	assert_eq_deep(options["cohesion"], [0.0, -20.0])
	assert_eq(int(options["seed"]), 3)
	assert_eq(str(options["name"]), "x")


func test_with_no_options_it_plays_today_two_hundred_times_without_kit() -> void:
	var options := Balance.parse_options(PackedStringArray())
	assert_eq_deep(options["rules"], ["today"])
	assert_eq(int(options["runs"]), 200)
	assert_false(bool(options["ranks"]))
	assert_eq_deep(options["kits"], ["none"])
	assert_eq_deep(options["cohesion"], [0.0])


func test_an_unknown_rule_set_kit_or_option_is_refused() -> void:
	assert_string_contains(str(Balance.parse_options(PackedStringArray(["--rules", "today,nonsense"])).get("error", "")),
		"nonsense")
	assert_string_contains(str(Balance.parse_options(PackedStringArray(["--kit", "plenty"])).get("error", "")), "plenty")
	assert_string_contains(str(Balance.parse_options(PackedStringArray(["--colour", "red"])).get("error", "")), "colour")


func test_every_rule_set_turns_every_switch_off_but_its_own() -> void:
	for rules: String in Balance.RULE_SETS:
		var overrides := Balance.rule_overrides(rules)
		assert_eq(overrides.size(), Balance.SWITCHES.size(), rules)
		for switch: String in Balance.SWITCHES:
			assert_eq(bool(overrides[switch]), (Balance.RULE_SETS[rules] as Array).has(switch), "%s: %s" % [rules, switch])


# --- The roster and the parties --------------------------------------------------------


func test_the_roster_is_the_starting_six_and_the_twelve_cast() -> void:
	assert_eq(_roster.size(), 18)
	var at_the_ends := 0
	for entry: Dictionary in _roster:
		var rank := int(entry["rank"])
		at_the_ends += 1 if rank == 1 or rank == _data.ranks.size() else 0
	assert_gt(at_the_ends, 0)
	assert_eq(Balance.make_roster(_data, true).size(), 18 * 3 - at_the_ends, "nobody below F or above S")


func test_every_party_that_meets_its_rules_meets_them() -> void:
	for quest: Quest in Balance.all_quests(_data):
		for kind: String in Balance.KINDS:
			var party := Balance.build_party(quest, kind, _roster, _people, _data, false)
			if party.is_empty() or not bool(party["exact"]):
				continue
			var members: Array[Adventurer] = party["members"]
			var where := "%s %s" % [quest.id, kind]
			assert_eq(members.size(), quest.party_size, where)
			assert_eq(_rank_sum(members), Balance.target_rank(quest, kind, _data) * quest.party_size, where)
			assert_eq(_uncovered(members, quest), 1 if kind == "thin" else 0, where)


func test_the_four_kinds_on_one_quest() -> void:
	# q013: an E job, Negotiation and Heavy combat, for two.
	var quest := Quest.from_def(_data.quest_def("q013"), _data, 1)
	var e := _data.rank_value("E")
	var expected := {"fair": e, "weak": e - 1, "strong": e + 1, "thin": e}
	for kind: String in expected:
		var party := Balance.build_party(quest, kind, _roster, _people, _data, false)
		assert_true(bool(party["exact"]), kind)
		var members: Array[Adventurer] = party["members"]
		assert_eq(members.size(), 2, kind)
		assert_eq(_rank_sum(members), 2 * int(expected[kind]), kind)
		assert_eq(_uncovered(members, quest), 1 if kind == "thin" else 0, kind)


func test_no_party_is_one_rank_short_of_f() -> void:
	var quest := Quest.from_def(_data.quest_def("q001"), _data, 1)
	assert_eq(quest.true_rank, 1)
	assert_true(Balance.build_party(quest, "weak", _roster, _people, _data, false).is_empty())


func test_most_parties_meet_their_rules_exactly() -> void:
	var exact := 0
	var made := 0
	for quest: Quest in Balance.all_quests(_data):
		var party := Balance.build_party(quest, "fair", _roster, _people, _data, false)
		made += 1
		exact += 1 if bool(party["exact"]) else 0
	assert_gt(float(exact) / float(made), 0.8, "%d of %d fair parties are exact" % [exact, made])


func test_with_ranks_someone_may_be_played_a_rank_off_their_own() -> void:
	var roster := Balance.make_roster(_data, true)
	var people := Balance.make_people(roster, _data)
	var exact_with := 0
	var exact_without := 0
	var shifted := false
	for quest: Quest in Balance.all_quests(_data):
		var with_ranks := Balance.build_party(quest, "strong", roster, people, _data, true)
		var without := Balance.build_party(quest, "strong", _roster, _people, _data, false)
		exact_with += 1 if bool(with_ranks["exact"]) else 0
		exact_without += 1 if bool(without["exact"]) else 0
		for adventurer: Adventurer in with_ranks["members"]:
			var own := _data.rank_value(str(_data.adventurer_def(adventurer.id)["true_rank"]))
			assert_true(absi(adventurer.true_rank - own) <= 1, adventurer.id)
			if adventurer.true_rank != own:
				shifted = true
				assert_eq_deep(adventurer.effective_skills(), Adventurer.from_def(_data.adventurer_def(adventurer.id), _data).effective_skills())
	assert_true(shifted, "someone was played a rank off")
	assert_gt(exact_with, exact_without, "more strong parties meet the rules")


# --- Kit ----------------------------------------------------------------------------------


func test_the_best_kit_is_the_one_item_that_helps_most() -> void:
	# An Undead job: the silvered blade (8) beats holy water and the amulet (6).
	var quest := Quest.from_def(_data.quest_def("q016"), _data, 1)
	assert_eq_deep(Balance.kit_for(quest, 1, "best", _data), ["silvered_blade"])
	assert_eq_deep(Balance.kit_for(quest, 3, "none", _data), [])


func test_full_kit_gives_everyone_a_helping_item_best_first() -> void:
	var quest := Quest.from_def(_data.quest_def("q016"), _data, 1)
	var kit := Balance.kit_for(quest, 4, "full", _data)
	assert_eq(kit.size(), 4)
	assert_eq(kit[0], "silvered_blade")
	for item_id: String in kit:
		assert_true(Loot.helps_with(item_id, quest.visible_tags, _data), item_id)


# --- Runs and the report ----------------------------------------------------------------


func test_two_runs_with_the_same_options_give_identical_reports() -> void:
	var options := Balance.parse_options(PackedStringArray(["--runs", "3", "--kit", "none,best", "--cohesion", "0,20"]))
	var data := GameData.load_default()
	var first := Balance.run(options, data)
	var second := Balance.run(options, data)
	assert_eq(Balance.report(first), Balance.report(second))
	assert_eq(Balance.csv(first), Balance.csv(second))


func test_every_dispatch_is_counted_once_by_kind_and_once_by_band() -> void:
	var options := Balance.parse_options(PackedStringArray(["--runs", "2"]))
	var data := GameData.load_default()
	var results := Balance.run(options, data)
	var parties := 0
	for kind: String in Balance.KINDS:
		parties += int(results["parties"][kind]["made"])
	var by_kind := 0
	var by_band := 0
	for key: String in results["rows"]:
		if key.ends_with("|all"):
			by_kind += int(results["rows"][key]["n"])
		else:
			by_band += int(results["rows"][key]["n"])
	assert_eq(by_kind, parties * 2)
	assert_eq(by_band, parties * 2)


func test_the_report_says_how_to_make_it_again() -> void:
	var options := Balance.parse_options(PackedStringArray(["--runs", "1", "--ranks"]))
	var data := GameData.load_default()
	var report := Balance.report(Balance.run(options, data))
	assert_string_contains(report, Balance.command_line(options))
	assert_string_contains(report, "--ranks")
	assert_string_contains(report, "| fair |")
	assert_false(report.contains("—") or report.contains("–"), "no em or en dashes")


func _row(n: int, completed: int, deaths: int) -> Dictionary:
	return {"n": n, "completed": completed, "tiers": {}, "hurt": 0, "badly": 0, "deaths": deaths, "days": 0, "home": 0,
		"turned_back": 0}


func test_the_targets_are_the_briefs() -> void:
	var rows := {}
	for rule: String in ["today", "new"]:
		var key := "%s|none|0|%s|all"
		rows[key % [rule, "fair"]] = _row(100, 75 if rule == "today" else 70, 2 if rule == "today" else 3)
		rows[key % [rule, "strong"]] = _row(100, 88 if rule == "today" else 87, 0)
		rows[key % [rule, "weak"]] = _row(100, 50, 4 if rule == "today" else 6)
	var checks := Balance.target_checks({"rows": rows}, "new", "none", 0.0)
	assert_eq(checks.size(), 5)
	var met: Array = []
	for check: Dictionary in checks:
		met.append(check["met"])
	# Five points down is within five; one more death is over half; one point down
	# is short of today; 6 is 1.5 times 4; turned back needs the layers.
	assert_eq_deep(met, [true, false, false, true, null])
	assert_almost_eq(float(checks[0]["today"]), 75.0, 0.001)
	assert_almost_eq(float(checks[0]["now"]), 70.0, 0.001)


func test_godot_leaves_the_reports_alone() -> void:
	# Godot would read the reports' CSVs as translation tables.
	assert_true(FileAccess.file_exists("res://docs/balance/.gdignore"))


func test_the_turned_back_target_counts_fair_parties_on_easy_roads() -> void:
	var rows := {}
	for rule: String in ["today", "new"]:
		rows["%s|none|0|fair|all" % rule] = _row(100, 75, 2)
	rows["new|none|0|fair|all"]["easy"] = 50
	rows["new|none|0|fair|all"]["easy_turned"] = 4
	var check: Dictionary = Balance.target_checks({"rows": rows}, "new", "none", 0.0)[4]
	assert_almost_eq(float(check["now"]), 8.0, 0.001)
	assert_true(bool(check["met"]), "8% is within the target")
	rows["new|none|0|fair|all"]["easy_turned"] = 5
	assert_false(bool(Balance.target_checks({"rows": rows}, "new", "none", 0.0)[4]["met"]))


func test_an_easy_road_is_one_or_two_days_and_no_worse_than_the_party() -> void:
	var data := GameData.load_default()
	var members: Array[Adventurer] = [Adventurer.from_def(data.adventurer_def("hob_garrity"), data)]
	var near := Quest.from_def(H.quest("q1", {"distance_days": 1, "road": "north_road"}), data, 1)
	var far := Quest.from_def(H.quest("q1", {"distance_days": 3, "road": "north_road"}), data, 1)
	var town := Quest.from_def(H.quest("q1", {"distance_days": 0}), data, 1)
	assert_true(Balance.easy_road(near, members, data), "the north road is F")
	assert_false(Balance.easy_road(far, members, data), "three days is not near")
	assert_false(Balance.easy_road(town, members, data), "a town job has no road")
	members[0].true_rank = 1
	var mine := Quest.from_def(H.quest("q1", {"distance_days": 2, "road": "old_mine_track"}), data, 1)
	assert_false(Balance.easy_road(mine, members, data), "the C track is worse than an F party")


func test_the_layers_rule_set_turns_parties_back_on_the_road_and_today_never_does() -> void:
	var options := Balance.parse_options(PackedStringArray(["--rules", "today,layers", "--runs", "2"]))
	var data := GameData.load_default()
	var results := Balance.run(options, data)
	var turned := {"today": 0, "layers": 0}
	for key: String in results["rows"]:
		if key.ends_with("|all"):
			turned[key.get_slice("|", 0)] += int(results["rows"][key]["turned_back"])
	assert_eq(turned["today"], 0)
	assert_gt(turned["layers"], 0)
	var report := Balance.report(results)
	assert_string_contains(report, "## Where it went wrong")
	assert_string_contains(report, "### Targets: layers")
	assert_false(report.contains("—") or report.contains("–"), "no em or en dashes")


func _check_party(kind: String, quest_fields: Dictionary, members: Array) -> Dictionary:
	var typed: Array[Adventurer] = []
	for entry: Array in members:
		typed.append(Adventurer.from_def(GameData._complete_sheet(H.adventurer(entry[0], entry[1], "D", entry[2]),
			_data.classes), _data))
	return {"kind": kind, "members": typed, "quest": Quest.from_def(H.quest("q1", quest_fields), _data, 1)}


func test_each_field_skill_check_counts_the_quests_it_names() -> void:
	var survival: Dictionary = Balance.SKILL_CHECKS[0]
	var athletics: Dictionary = Balance.SKILL_CHECKS[1]
	var locks: Dictionary = Balance.SKILL_CHECKS[2]
	var fighter := [["a1", "Fighter", {}]]
	assert_true(Balance.check_applies(survival, _check_party("fair", {"distance_days": 2, "road": "fenn_road"}, fighter), _data))
	assert_false(Balance.check_applies(survival, _check_party("fair", {"distance_days": 1, "road": "north_road"}, fighter), _data),
		"a road that asks for nothing Survival supports")
	assert_false(Balance.check_applies(survival, _check_party("fair", {"distance_days": 0}, fighter), _data))
	assert_true(Balance.check_applies(athletics, _check_party("fair", {"distance_days": 1, "road": "north_road"}, fighter), _data))
	assert_false(Balance.check_applies(athletics, _check_party("fair", {"distance_days": 0}, fighter), _data))
	assert_true(Balance.check_applies(locks, _check_party("thin", {"visible_tags": ["heavy_combat", "traps"]}, fighter), _data))
	assert_false(Balance.check_applies(locks, _check_party("thin", {"visible_tags": ["heavy_combat", "arcane"]}, fighter), _data),
		"nothing softens Arcane")
	assert_false(Balance.check_applies(locks, _check_party("thin", {"visible_tags": ["traps"]},
		[["a1", "Rogue", {"skills": {"traps": 2}}]]), _data), "Traps covered")


func test_the_field_skill_checks_run_with_pooling_and_leave_the_sheets_alone() -> void:
	var options := Balance.parse_options(PackedStringArray(["--rules", "layers,pooling,hazards,return,medicine", "--runs",
		"12"]))
	var data := GameData.load_default()
	var before := JSON.stringify(data.adventurers)
	var results := Balance.run(options, data)
	assert_eq(JSON.stringify(data.adventurers), before, "every sheet as it was")
	var checks: Dictionary = results["checks"]
	for key: String in checks:
		assert_true(key.begins_with("pooling|") or key.begins_with("hazards|") or key.begins_with("return|")
			or key.begins_with("medicine|"), key)
	for index: int in range(Balance.SKILL_CHECKS.size()):
		var check: Dictionary = Balance.SKILL_CHECKS[index]
		var needs := str(check.get("needs", ""))
		var rules := needs if not needs.is_empty() else "pooling"
		assert_false(checks.has("pooling|%d|parties" % index) and rules != "pooling", "%s needs %s" % [check["label"], needs])
		assert_false(checks.has("hazards|%d|parties" % index) and (rules == "return" or rules == "medicine"),
			"%s needs %s" % [check["label"], needs])
		assert_false(checks.has("return|%d|parties" % index) and rules == "medicine", "%s needs medicine" % check["label"])
		var parties := int(checks.get("%s|%d|parties" % [rules, index], 0))
		assert_gt(parties, 0, str(check["label"]))
		assert_eq(int(checks["%s|%d|none" % [rules, index]]["n"]), parties * 12)
		assert_eq(int(checks["%s|%d|set" % [rules, index]]["n"]), parties * 12)
	# Q4's 9.5: Nessa's eyes see the Undead coming, a cautious party that sees
	# what it cannot cover turns back safe, and a silvered blade lets it go on.
	assert_lt(int(checks["hazards|3|set"]["hurt"]), int(checks["hazards|3|none"]["hurt"]),
		"Perception 2 and Lore 3 soften an Undead hazard: fewer come home hurt")
	assert_gt(int(checks["hazards|3|set"]["hazard_back"]), 0, "some, seeing it, turn back")
	assert_gt(int(checks["hazards|4|set"]["hazard_back"]), int(checks["hazards|4|none"]["hazard_back"]),
		"a cautious party that sees more turns back more")
	assert_gt(int(checks["hazards|4|set"]["hazard_back_safe"]) * 2, int(checks["hazards|4|set"]["hazard_back"]),
		"and mostly comes home safe")
	assert_lt(int(checks["hazards|5|set"]["hazard_back"]), int(checks["hazards|5|none"]["hazard_back"]),
		"lent a silvered blade, it goes on")
	# Q5's 10: a stealthy party is followed home less.
	var quiet: Dictionary = checks["return|6|none"]
	var stealthy: Dictionary = checks["return|6|set"]
	assert_gt(int(quiet["walked"]), 0)
	assert_lt(float(stealthy["followed"]) / float(stealthy["walked"]), float(quiet["followed"]) / float(quiet["walked"]),
		"Stealth 3 and 1: followed home less")
	# Q6's 11.6: a Medicine 2 member and two draughts bring fewer home badly
	# hurt from a bad job, fair or weak.
	for index: int in [7, 8]:
		var plain := Balance.badly_after_bad_work(results, "medicine", index, "none")
		var treated := Balance.badly_after_bad_work(results, "medicine", index, "set")
		assert_gt(plain, 0.0, "some bad jobs played (%d)" % index)
		assert_lt(treated, plain, "%s: %.2f badly hurt after a bad job, against %.2f" % [
			Balance.SKILL_CHECKS[index]["label"], treated, plain])
		assert_gt(int(checks["medicine|%d|set" % index]["healing_used"]), 0)
		assert_eq(int(checks["medicine|%d|none" % index]["healing_used"]), 0)
	# The brief's 8.5, with the same rolls both ways.
	assert_lt(int(checks["pooling|0|set"]["turned_back"]), int(checks["pooling|0|none"]["turned_back"]),
		"a Survival expert and a helper are turned back less")
	assert_gt(float(checks["pooling|1|set"]["days"]) / float(checks["pooling|1|set"]["home"]),
		float(checks["pooling|1|none"]["days"]) / float(checks["pooling|1|none"]["home"]), "someone at Athletics -2 is home later")
	assert_gt(int(checks["pooling|2|set"]["completed"]), int(checks["pooling|2|none"]["completed"]),
		"a Locks and devices expert completes more with Traps uncovered")
	var report := Balance.report(results)
	assert_string_contains(report, "## Field skills: pooling")
	assert_false(report.contains("## Field skills: layers"))
	assert_true(checks.has("pooling|3|skipped"))
	var pooling_section := report.get_slice("## Field skills: pooling", 1).get_slice("\n## ", 0)
	assert_false(pooling_section.contains("Nessa's eyes"), "a rule set without hazards leaves the hazard checks out")
	assert_string_contains(report.get_slice("## Field skills: hazards", 1), "Nessa's eyes")
	assert_string_contains(report, "## Hidden hazards: hazards")
	assert_false(report.contains("## Hidden hazards: pooling"))
	assert_true(checks.has("hazards|6|skipped"), "Stealth's check needs return trouble")
	assert_true(checks.has("return|7|skipped"), "the medicine check needs medicine")
	assert_string_contains(report, "## Medicine and the kit: medicine")
	assert_false(report.contains("## Medicine and the kit: return"))
	assert_string_contains(report.get_slice("## Medicine and the kit: medicine", 1), "medicine 2, healing draught, healing draught")
	assert_string_contains(report, "## Trouble on the way home: return")
	assert_false(report.contains("## Trouble on the way home: hazards"))
	assert_string_contains(report.get_slice("## Field skills: return", 1), "A Stealth expert")
	# Q5's done-when: a party coming home with loot from a C job is likelier
	# to meet trouble than one coming home from an F job. The chance, not what
	# a dozen runs drew.
	var c_job: Variant = Balance.trouble_rate(results, "return", "none", 0, "C", "loot", "chance")
	var f_job: Variant = Balance.trouble_rate(results, "return", "none", 0, "F", "any", "chance")
	assert_not_null(c_job)
	assert_not_null(f_job)
	assert_gt(float(c_job), float(f_job), "C with loot %s, F %s" % [c_job, f_job])
	assert_string_contains(report, "perception 2, lore 3")
	assert_string_contains(report, "perception 3, silvered blade")
	assert_false(report.contains("—") or report.contains("–"), "no em or en dashes")


func test_the_hazard_checks_count_quests_with_the_hazard_they_name() -> void:
	var nessa: Dictionary = Balance.SKILL_CHECKS[3]
	var blade: Dictionary = Balance.SKILL_CHECKS[5]
	var fighter := [["a1", "Fighter", {}]]
	assert_true(Balance.check_applies(nessa, _check_party("fair", {"hidden_hazards": ["undead"]}, fighter), _data))
	assert_true(Balance.check_applies(nessa, _check_party("fair", {"distance_days": 2,
		"road_hazards": [{"tag": "undead", "layer": "travel"}]}, fighter), _data), "on the road too")
	assert_false(Balance.check_applies(nessa, _check_party("fair", {"hidden_hazards": ["traps"]}, fighter), _data))
	assert_true(Balance.check_applies(blade, _check_party("fair", {"hidden_hazards": ["undead"]}, fighter), _data))
	assert_false(Balance.check_applies(blade, _check_party("fair", {"hidden_hazards": ["undead"]},
		[["a1", "Cleric", {}]]), _data), "a Cleric covers Undead")
	assert_eq(Balance._quieted(nessa, _data), ["locks_and_devices", "animal_handling"] as Array[String])


func test_a_check_alone_quiets_every_other_skill_that_softens_the_same_tags() -> void:
	assert_eq(Balance._quieted(Balance.SKILL_CHECKS[2], _data), ["perception"] as Array[String],
		"Perception softens Traps too")
	assert_eq(Balance._quieted(Balance.SKILL_CHECKS[0], _data), [] as Array[String], "a check not alone quiets nothing")


# --- The dispatch puzzle (K1) ------------------------------------------------------------


const BalancePuzzle := preload("res://tools/balance_puzzle.gd")


func _puzzle_data() -> GameData:
	var data := H.content_data()
	data.tuning = data.tuning.with_overrides(Balance.rule_overrides(Balance.PUZZLE))
	return data


func test_the_puzzle_plays_its_own_parties_and_today_beside_it() -> void:
	var options := Balance.parse_options(PackedStringArray(["--rules", "puzzle", "--runs", "1"]))
	assert_false(options.has("error"))
	assert_eq_deep(Balance.roster_rules(options), ["today"])
	var results := Balance.run(options, GameData.load_default())
	for key: String in results["rows"]:
		assert_true(key.begins_with("today|"), "the roster plays today only: %s" % key)
	for kind: String in BalancePuzzle.KINDS:
		assert_gt(int(results["puzzle"]["rows"][kind]["n"]), 0, kind)
	assert_eq(int(results["puzzle"]["rows"]["fair"]["completed"]), int(results["puzzle"]["rows"]["fair"]["n"]),
		"a fair party completes every time")
	var report := Balance.report(results)
	assert_string_contains(report, "## The dispatch puzzle")
	assert_string_contains(report, "### Targets: puzzle")
	assert_false(report.contains("## puzzle,"), "no roster tables for the puzzle")
	assert_false(report.contains("—") or report.contains("–"), "no em or en dashes")


func test_without_the_puzzle_the_report_has_no_puzzle() -> void:
	var results := Balance.run(Balance.parse_options(PackedStringArray(["--runs", "1"])), GameData.load_default())
	assert_true((results["puzzle"] as Dictionary).is_empty())
	assert_false(Balance.report(results).contains("dispatch puzzle"))


func test_a_fair_puzzle_party_covers_every_line_and_thin_and_weak_one_less() -> void:
	var data := _puzzle_data()
	var quest_list := Balance.all_quests(data)
	Balance.place_quests(quest_list, data)
	var tried := 0
	for quest: Quest in quest_list:
		var lines := BalancePuzzle.lines_of(quest, data)
		var fair := Cover.of(lines, BalancePuzzle.party(quest, "fair", data), data, false)
		for line: Dictionary in fair:
			assert_eq(int(line["short"]), 0, "%s: %s covered" % [quest.id, line["tag"]])
		for kind: String in ["thin", "weak"]:
			var held := BalancePuzzle.weakened(lines, kind)
			var members := BalancePuzzle.party(quest, kind, data)
			assert_eq(members.size(), BalancePuzzle.party(quest, "fair", data).size(), "%s: %s, same size" % [quest.id, kind])
			var covered := Cover.of(lines, members, data, false)
			var tag := str(lines[held]["tag"])
			for i: int in covered.size():
				if str(covered[i]["tag"]) != tag:
					assert_eq(int(covered[i]["short"]), 0, "%s: %s, only the held tag falls short" % [quest.id, kind])
			if kind == "weak" or int(lines[held]["level"]) == 1:
				assert_true(bool(covered[held]["gap"]), "%s: %s, a gap at %s" % [quest.id, kind, tag])
			else:
				assert_eq(int(covered[held]["reached"]), int(lines[held]["level"]) - 1, "%s: thin, one short" % quest.id)
		tried += 1
	assert_eq(tried, quest_list.size())


func test_thin_holds_the_job_line_and_weak_the_first_blood_line_it_can_see() -> void:
	var lines := [
		{"tag": "beasts", "level": 2, "stake": "job", "shown": "full"},
		{"tag": "traps", "level": 2, "stake": "blood", "shown": "blank"},
		{"tag": "wilderness", "level": 2, "stake": "blood", "shown": "full"},
	]
	assert_eq(BalancePuzzle.weakened(lines, "fair"), -1)
	assert_eq(BalancePuzzle.weakened(lines, "thin"), 0)
	assert_eq(BalancePuzzle.weakened(lines, "weak"), 2, "a blank line is not one the clerk could see to fill")
	assert_eq(BalancePuzzle.weakened(lines.slice(0, 2), "weak"), 0, "the job's line with no blood line to see")


func test_the_puzzle_targets_are_the_briefs() -> void:
	var row := func(completed: int, deaths: int) -> Dictionary:
		var out := BalancePuzzle._empty_row()
		out["n"] = 100
		out["completed"] = completed
		out["deaths"] = deaths
		return out
	var results := {"rows": {"fair": row.call(100, 0), "thin": row.call(85, 0), "weak": row.call(80, 6)}}
	var met: Array = []
	for check: Dictionary in BalancePuzzle.targets(results, 77.0, 6.0):
		met.append(check["met"])
	assert_eq_deep(met, [true, true, true])
	results["rows"]["fair"] = row.call(99, 0)
	results["rows"]["thin"] = row.call(68, 0)
	results["rows"]["weak"] = row.call(80, 7)
	met.clear()
	for check: Dictionary in BalancePuzzle.targets(results, 77.0, 6.0):
		met.append(check["met"])
	# 99%, nine points under and one death more.
	assert_eq_deep(met, [false, false, false])
	assert_eq(BalancePuzzle.targets(results, null, null)[1]["met"], null, "no today, no verdict")
