extends GutTest
## Facts and the bestiary, stage K5 (docs/design/dispatch-puzzle-build-brief.md,
## 10): a creature gives its tags at the bestiary's levels, a pack or many
## adds its pack rise and one or a few do not, a creature's tag the quest
## lacks is added and one only a wrong name gave is not, the map's rules are
## the roads' own, clients name the creature until the day and then only
## describe it, look-alikes take one more question, and the checks on the
## bestiary and the facts. Off, nothing changes.

const H := preload("res://tests/helpers.gd")
const BOOKS := preload("res://tests/book_fixtures.gd")
const ON := {"resolution.puzzle": true, "interview.facts": true}
const LEARNING := {"resolution.puzzle": true, "interview.facts": true, "books.learning": true}


func _data(quest_list: Array = [], overrides: Dictionary = ON, bestiary: Array = BOOKS.BESTIARY,
		perils: Array = BOOKS.PERILS) -> GameData:
	return H.custom_data(quest_list, [], overrides, BOOKS.extras(bestiary, perils))


func _facts(creature: Variant, count: String, more: Dictionary = {}) -> Dictionary:
	var out := {"creature": creature, "count": count, "signs": [], "described": "Something is in the cellar."}
	out.merge(more, true)
	return out


func _quest(data: GameData, fields: Dictionary, day: int = 1) -> Quest:
	var def := H.quest("q1", fields)
	data.quests.append(def)
	data._quests_by_id["q1"] = def
	return Quest.from_def(def, data, day)


func _lines(quest: Quest, data: GameData) -> Array[String]:
	var out: Array[String] = []
	for line: Dictionary in Puzzle.of(quest, data)["tags"]:
		out.append("%s %d %s %s" % [line["tag"], int(line["level"]), line["shown"], line["stake"]])
	return out


## Lines as "tag level".
func _levels(lines: Array[Dictionary]) -> Array[String]:
	var out: Array[String] = []
	for line: Dictionary in lines:
		out.append("%s %d" % [line["tag"], int(line["level"])])
	return out


# --- Creature to tags --------------------------------------------------------------------


func test_a_creature_gives_its_tags_at_the_bestiarys_levels() -> void:
	var data := _data()
	assert_eq_deep(FactsToTags.creature_lines("spirit", "one", data),
		[{"tag": "undead", "level": 3, "count": "best", "stake": "blood"}] as Array[Dictionary])
	assert_eq(_levels(FactsToTags.creature_lines("hydra", "one", data)), ["beasts 5", "wilderness 2"] as Array[String])
	# A creature not in the bestiary gives nothing.
	assert_eq_deep(FactsToTags.creature_lines("nobody", "one", data), [] as Array[Dictionary])


func test_a_count_above_the_usual_group_adds_and_one_at_or_below_it_does_not() -> void:
	var data := _data()
	# The rat comes in a few: one, a pair or a few add nothing, a pack 1 and many 2.
	for count: String in ["one", "pair", "few"]:
		assert_eq(_levels(FactsToTags.creature_lines("rat", count, data)), ["beasts 1"] as Array[String], count)
	assert_eq(_levels(FactsToTags.creature_lines("rat", "pack", data)), ["beasts 2"] as Array[String])
	assert_eq(_levels(FactsToTags.creature_lines("rat", "many", data)), ["beasts 3"] as Array[String])
	# A swarm creature's level already assumes many.
	assert_eq(_levels(FactsToTags.creature_lines("wasp", "many", data)), ["flying 2"] as Array[String], "a swarm adds nothing")
	# A pack creature adds only for many.
	assert_eq(_levels(FactsToTags.creature_lines("goblin", "pack", data)), ["heavy_combat 1", "traps 1"] as Array[String])
	assert_eq(_levels(FactsToTags.creature_lines("goblin", "many", data)), ["heavy_combat 2", "traps 2"] as Array[String])
	# An entry's own figure for a count, never above the top level.
	var hydras := FactsToTags.creature_lines("hydra", "pack", data)
	assert_eq(int(hydras[0]["level"]), data.tuning.get_int("skills.max_level"), "never above the top level")
	assert_eq(int(hydras[1]["level"]), 4, "the hydra's pack adds its own 2")


func test_the_clients_want_picks_force_or_bargain() -> void:
	var data := _data()
	assert_eq(_levels(FactsToTags.creature_lines("goblin", "one", data, "bargain")), ["negotiation 1"] as Array[String])
	assert_eq(_levels(FactsToTags.creature_lines("spirit", "one", data, "bargain")), ["undead 3"] as Array[String],
		"a creature with no way by bargain is dealt with by force")


func test_a_peril_gives_its_lines_and_how_far_it_runs_adds() -> void:
	var data := _data()
	assert_eq(_levels(FactsToTags.peril_lines("clasp", "spot", data)), ["traps 1", "arcane 2"] as Array[String])
	assert_eq(_levels(FactsToTags.peril_lines("clasp", "through", data)), ["traps 2", "arcane 3"] as Array[String])
	assert_eq(_levels(FactsToTags.peril_lines("clasp", "everywhere", data)), ["traps 3", "arcane 4"] as Array[String])


func test_a_creature_and_a_peril_on_one_tag_make_one_line_one_harder() -> void:
	var data := _data([], LEARNING)
	# Goblins that set traps (traps 1) in a trapped tomb (traps 2): one line at 3.
	var lines := FactsToTags.fact_lines(_facts("goblin", "few", {"peril": "tomb_traps", "runs": "spot"}), data)
	assert_eq(_levels(lines), ["heavy_combat 1", "traps 3"] as Array[String])
	assert_true(bool(lines[1].get("both", false)), "the line knows both books gave it")
	# Never above the top level.
	var top := data.tuning.get_int("skills.max_level")
	var hydra := FactsToTags.fact_lines(_facts("hydra", "pack", {"peril": "bog", "runs": "everywhere"}), data)
	assert_eq(_levels(hydra), ["beasts %d" % top, "wilderness 5"] as Array[String], "4 and 4 stack to 5")


func test_a_peril_alone_gives_its_lines_blank() -> void:
	var data := _data([], LEARNING)
	var quest := _quest(data, {"true_rank": "D", "visible_tags": ["traps"], "hidden_hazards": ["arcane"],
		"facts": _facts(null, "one", {"peril": "clasp", "runs": "through"})})
	assert_eq(_lines(quest, data), ["traps 2 blank job", "arcane 3 blank blood"] as Array[String])
	assert_eq(FactsToTags.slip_tags(quest, data), [] as Array[String], "the slip lists neither of the peril's tags")


func test_a_peril_counts_only_with_the_books_learning() -> void:
	var data := _data()
	var quest := _quest(data, {"true_rank": "D", "visible_tags": ["traps"], "hidden_hazards": ["arcane"],
		"facts": _facts(null, "one", {"peril": "clasp", "runs": "through"})})
	assert_eq_deep(FactsToTags.of(quest, data), {})
	assert_eq(_lines(quest, data), ["traps 3 full job", "arcane 3 blank blood"] as Array[String], "the quest's own lines")
	assert_eq(FactsToTags.slip_tags(quest, data), ["traps"] as Array[String])
	# Beside a creature, only the creature's lines.
	var lines := FactsToTags.fact_lines(_facts("goblin", "few", {"peril": "tomb_traps", "runs": "spot"}), data)
	assert_eq(_levels(lines), ["heavy_combat 1", "traps 1"] as Array[String])


func test_with_the_books_learning_a_line_takes_the_entrys_counting_and_stake() -> void:
	var data := _data([], LEARNING)
	var fields := {"true_rank": "C", "visible_tags": ["traps", "beasts"], "facts": _facts("rat", "pack")}
	var lines: Array = Puzzle.of(_quest(data, fields), data)["tags"]
	assert_eq(str(lines[1]["rule"]), str(data.tuning.value("books.whole_rule")), "the rat is the whole party's work")
	assert_eq(str(lines[1]["stake"]), "reward", "the rat stakes the reward")
	assert_eq(str(lines[0]["stake"]), "job", "the quest's first line still stakes the job")
	var off := _data()
	var plain: Array = Puzzle.of(_quest(off, fields), off)["tags"]
	assert_eq(str(plain[1]["rule"]), "best", "without, as K5 had it")
	assert_eq(str(plain[1]["stake"]), "blood")


## A slip always stakes the job on some line (Puzzle.default_lines): where
## every line the books give stakes less, the first stakes the job.
func test_a_slip_whose_entries_stake_no_job_stakes_it_on_its_first_line() -> void:
	var data := _data([], LEARNING)
	var lines: Array = Puzzle.of(_quest(data, {"true_rank": "C", "visible_tags": ["beasts"], "facts": _facts("rat", "pack")}),
		data)["tags"]
	assert_eq(str(lines[0]["stake"]), "job")


func test_the_bestiary_drives_the_slip_lines_and_leaves_the_rest_as_they_were() -> void:
	var data := _data()
	var quest := _quest(data, {"true_rank": "C", "claimed_rank": "C", "visible_tags": ["beasts", "traps"],
		"facts": _facts("rat", "pack")})
	assert_eq(_lines(quest, data), ["beasts 2 blank job", "traps 4 full blood"] as Array[String],
		"the rat's line at its level with the pack rise, for the clerk to write; traps at the rank's level")


func test_a_creatures_tag_the_quest_lacks_is_added_as_a_line() -> void:
	var data := _data()
	var quest := _quest(data, {"true_rank": "D", "visible_tags": ["traps"], "facts": _facts("hydra", "one")})
	assert_eq(_lines(quest, data), ["traps 3 full job", "beasts 5 blank blood", "wilderness 2 blank blood"] as Array[String])


func test_a_wrong_name_drops_the_line_only_that_name_gave() -> void:
	var data := _data()
	var quest := _quest(data, {"true_rank": "D", "claimed_rank": "E", "visible_tags": ["beasts"], "hidden_hazards": ["undead"],
		"facts": _facts("spirit", "one", {"wrong_creature": "rat"})})
	assert_eq(_lines(quest, data), ["undead 3 blank job"] as Array[String],
		"no rats, so no beasts line; the spirit's line stakes the job")
	assert_eq(FactsToTags.slip_tags(quest, data), [] as Array[String], "the slip lists neither creature's tags")


func test_the_slip_lists_no_creatures_tag() -> void:
	var data := _data()
	var quest := _quest(data, {"visible_tags": ["beasts", "traps"], "facts": _facts("lizard", "one")})
	assert_eq(FactsToTags.slip_tags(quest, data), ["traps"] as Array[String])


func test_off_nothing_changes() -> void:
	for overrides: Dictionary in [{"resolution.puzzle": true, "interview.facts": false},
			{"resolution.puzzle": false, "interview.facts": true}]:
		var data := _data([], overrides)
		var with_facts := _quest(data, {"true_rank": "C", "visible_tags": ["beasts"], "facts": _facts("rat", "pack")}, 90)
		var plain := Quest.from_def(H.quest("q2", {"true_rank": "C", "visible_tags": ["beasts"]}), data, 90)
		assert_eq_deep(Puzzle.default_lines(with_facts, data), Puzzle.default_lines(plain, data))
		assert_eq(FactsToTags.slip_tags(with_facts, data), ["beasts"] as Array[String])
		assert_eq(with_facts.client_text, "A quest made for a test.", "the opener is the client's own text")


# --- Naming and describing ----------------------------------------------------------------


func test_clients_name_the_creature_until_the_day_then_only_describe_it() -> void:
	var data := _data()
	var until := data.tuning.get_int("interview.name_creature_until_day")
	var fields := {"client_text": "Rats in the cellar.", "facts": _facts("rat", "many", {"described": "Sacks chewed through."})}
	assert_eq(_quest(data, fields, until).client_text, "Rats in the cellar.")
	assert_eq(_quest(_data(), fields, until + 1).client_text, "Sacks chewed through.")


func test_signs_another_creature_shares_take_one_more_question() -> void:
	var data := _data()
	assert_eq(FactsToTags.look_alikes("lizard", ["stone_sheep"], data), ["bird"] as Array[String])
	assert_eq(FactsToTags.look_alikes("lizard", ["stone_sheep", "long_as_a_cart"], data), [] as Array[String])
	assert_eq(FactsToTags.look_alikes("lizard", [], data), [] as Array[String], "no signs given, nothing to match")
	var asked := _quest(data, {"facts": _facts("lizard", "one", {"signs": ["stone_sheep"], "more": "Long as a cart, he said.",
		"more_signs": ["long_as_a_cart"]})})
	assert_eq(FactsToTags.more_signs(asked, data), "Long as a cart, he said.")
	var plain := _quest(_data(), {"facts": _facts("spirit", "one", {"signs": ["wet_prints"], "more": "Small feet."})})
	assert_eq(FactsToTags.more_signs(plain, _data()), "", "nothing to tell apart, nothing more to ask")


func test_the_intake_asks_what_it_looks_like_and_notes_the_answer() -> void:
	var sim := H.quiet_sim({"facts": _facts("lizard", "one", {"signs": ["stone_sheep"], "more": "Long as a cart, he said.",
		"more_signs": ["long_as_a_cart"]})}, [H.adventurer("a1", "Fighter", "D")], ON, BOOKS.extras())
	var key := Simulation.intake_key("q1")
	sim.see_client("q1")
	var offered: Array = sim.conversation_view(key)["choices"].map(func(choice: Dictionary) -> String: return str(choice["id"]))
	assert_has(offered, "ask_looks")
	assert_true(sim.choose(key, "ask_looks")["ok"])
	assert_string_contains(H.said(sim, key), "Long as a cart, he said.")
	assert_has(sim.quests["q1"].notes, "Long as a cart, he said.")


func test_the_intake_does_not_ask_when_nothing_needs_telling_apart() -> void:
	var sim := H.quiet_sim({"facts": _facts("spirit", "one", {"signs": ["wet_prints"]})}, [H.adventurer("a1", "Fighter", "D")],
		ON, BOOKS.extras())
	var key := Simulation.intake_key("q1")
	sim.see_client("q1")
	var offered: Array = sim.conversation_view(key)["choices"].map(func(choice: Dictionary) -> String: return str(choice["id"]))
	assert_does_not_have(offered, "ask_looks")


# --- The map -----------------------------------------------------------------------------


func test_the_map_rules_are_the_tables_the_roads_lines_come_from() -> void:
	var data := _data()
	var rules := FactsToTags.map_rules(data)
	var terrain_tags: Dictionary = data.tuning.value("region.terrain_tags")
	for terrain: String in terrain_tags:
		for tag: Variant in terrain_tags[terrain]:
			assert_true(rules.any(func(rule: String) -> bool: return rule.contains(data.tag_label(str(tag)))),
				"the rules name %s" % tag)
	for letter: String in ["F", "E", "D", "C", "B"]:
		assert_string_contains(rules.back(), "%s %d" % [letter, Skills.rank_level(data, letter)])
	# A road drawn through the map gives its terrain's tag at the level its danger has.
	var road := {"tags_out": ["wilderness"], "danger_rank": data.rank_value("C")}
	var lines := Puzzle.route_lines(LayerFit.TRAVEL, road, data)
	assert_eq(str(lines[0]["tag"]), "wilderness")
	assert_eq(int(lines[0]["level"]), Skills.rank_level(data, "C"))


# --- The books' view -----------------------------------------------------------------------


func test_the_view_has_both_books_with_the_switch_on_and_none_off() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D")], ON, BOOKS.extras())
	var books: Dictionary = sim.view()["books"]
	assert_eq((books["bestiary"]["entries"] as Array).size(), BOOKS.BESTIARY.size(), "every creature, complete from the start")
	assert_eq((books["perils"]["entries"] as Array).size(), BOOKS.PERILS.size())
	assert_gt((books["bestiary"]["rules"] as Array).size(), 2, "the count rule and the map's")
	var off := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D")], {"resolution.puzzle": true}, BOOKS.extras())
	assert_false(off.view().has("books"))


# --- Checks ------------------------------------------------------------------------------


func _problems(facts: Variant, fields: Dictionary = {}, bestiary: Array = BOOKS.BESTIARY) -> Array[String]:
	var quest_fields := {"facts": facts}
	quest_fields.merge(fields, true)
	var data := _data([H.quest("q1", quest_fields)], ON, bestiary)
	return FactsToTags.validate(data)


func _has(problems: Array[String], words: String) -> bool:
	return problems.any(func(problem: String) -> bool: return problem.contains(words))


func test_good_facts_pass() -> void:
	assert_eq(_problems(_facts("lizard", "one", {"signs": ["stone_sheep"], "more": "Long.", "more_signs": ["long_as_a_cart"],
		"wrong_creature": "rat", "folk_name": "stone lizard", "draft": true})), [] as Array[String])
	assert_eq(_problems(_facts(null, "one", {"peril": "clasp", "runs": "spot"})), [] as Array[String], "a peril and no creature")
	assert_eq(_problems(_facts("goblin", "few", {"want": "bargain", "peril": "tomb_traps", "runs": "through"})),
		[] as Array[String], "a creature and a peril, bargained with")


func test_the_facts_are_checked() -> void:
	assert_true(_has(_problems("rats"), "should be an object"))
	assert_true(_has(_problems(_facts("dragon", "one")), "not in the bestiary"))
	assert_true(_has(_problems(_facts("rat", "a lot")), "count"))
	assert_true(_has(_problems(_facts("rat", "one", {"described": ""})), "described"))
	assert_true(_has(_problems(_facts("rat", "one", {"signs": ["wet_prints"]})), "neither its creature nor its peril"))
	assert_eq(_problems(_facts(null, "one", {"peril": "clasp", "runs": "spot", "signs": ["numb_hand"]})), [] as Array[String], "a peril's own sign")
	assert_true(_has(_problems(_facts("rat", "one", {"wrong_creature": "rat"})), "wrong creature"))
	assert_true(_has(_problems(_facts("rat", "one", {"wrong_creature": "dragon"})), "wrong creature"))
	assert_true(_has(_problems(_facts("rat", "one", {"colour": "grey"})), "unknown field"))
	assert_true(_has(_problems(_facts("lizard", "one", {"signs": ["stone_sheep"]})), "give more"))
	assert_true(_has(_problems(_facts("lizard", "one", {"signs": ["stone_sheep"], "more": "Grey."})), "do not tell it from bird"))
	assert_true(_has(_problems(_facts(null, "one")), "neither a creature nor a peril"))
	assert_true(_has(_problems(_facts("rat", "one", {"want": "money"})), "want"))
	assert_true(_has(_problems(_facts("rat", "one", {"want": "bargain"})), "no way by bargain"))
	assert_true(_has(_problems(_facts("rat", "one", {"folk_name": "hooter"})), "folk names"))
	assert_true(_has(_problems(_facts(null, "one", {"peril": "pit"})), "not in the book of perils"))
	assert_true(_has(_problems(_facts(null, "one", {"peril": "clasp", "runs": "far"})), "runs far"))
	assert_true(_has(_problems(_facts("rat", "one"), {"puzzle": {"tags": [{"tag": "beasts", "level": 1, "stake": "job"}]}}),
		"both facts and its own puzzle"))


func test_the_switch_and_the_day_are_checked() -> void:
	var data := _data([], {"interview.facts": "yes", "interview.name_creature_until_day": -1})
	var problems := FactsToTags.validate(data)
	assert_true(_has(problems, "interview.facts"))
	assert_true(_has(problems, "name_creature_until_day"))


func test_the_games_facts_pass_and_are_drafts_but_for_the_approved_sample() -> void:
	var data := H.content_data(ON)
	assert_gt(data.bestiary.size(), 0)
	# David approved the sample (brief 10.7): its eight quests' facts are no longer drafts.
	var sample := ["q003", "q006", "q009", "q014", "q018", "q027", "q033", "q037"]
	for def: Dictionary in data.quests:
		if def.has("facts") and not sample.has(str(def["id"])):
			assert_true(bool(def["facts"].get("draft", false)), "%s's facts are a draft" % def["id"])
	assert_eq(FactsToTags.validate(data), [] as Array[String])
	assert_true(bool(GameData.load_default().tuning.value("interview.facts")), "on in the game since K5")


## Every ordinary quest with facts asks, through the books, the level its
## true rank asks: the books moved no balance (K-32). A quest whose lines
## should differ says so here.
func test_each_quest_with_facts_asks_its_true_ranks_level() -> void:
	# With the books learning the perils count too (K-40).
	for overrides: Dictionary in [ON, LEARNING]:
		var data := H.content_data(overrides)
		for def: Dictionary in data.quests:
			if not def.has("facts"):
				continue
			var level := Skills.rank_level(data, str(def["true_rank"]))
			for line: Dictionary in FactsToTags.fact_lines(def["facts"], data):
				assert_eq(int(line["level"]), level, "%s's %s line" % [def["id"], line["tag"]])
