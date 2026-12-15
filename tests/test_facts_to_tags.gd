extends GutTest
## Facts and the bestiary, stage K5 (docs/design/dispatch-puzzle-build-brief.md,
## 10): a creature gives its tags at the bestiary's levels, a pack or many
## adds its pack rise and one or a few do not, a creature's tag the quest
## lacks is added and one only a wrong name gave is not, the map's rules are
## the roads' own, clients name the creature until the day and then only
## describe it, look-alikes take one more question, and the checks on the
## bestiary and the facts. Off, nothing changes.

const H := preload("res://tests/helpers.gd")
const ON := {"resolution.puzzle": true, "interview.facts": true}
## A bestiary made for these tests, so the game's own can be rewritten freely.
const BESTIARY := [
	{"id": "rat", "name": "Rat", "signs": ["sacks chewed", "a cat gone"], "tags": [{"tag": "beasts", "level": 1}],
		"pack_adds": 1, "draft": true},
	{"id": "spirit", "name": "Spirit", "signs": ["wet prints", "rattling chains"], "tags": [{"tag": "undead", "level": 3}],
		"pack_adds": 0, "draft": true},
	{"id": "lizard", "name": "Lizard", "signs": ["stone sheep", "long as a cart"], "tags": [{"tag": "beasts", "level": 3}],
		"pack_adds": 0, "draft": true},
	{"id": "bird", "name": "Bird", "signs": ["stone sheep", "a snake's tail"], "tags": [{"tag": "beasts", "level": 2}],
		"pack_adds": 1, "draft": true},
	{"id": "hydra", "name": "Hydra", "signs": ["many heads"],
		"tags": [{"tag": "beasts", "level": 5}, {"tag": "wilderness", "level": 2}], "pack_adds": 2, "draft": true},
]


func _data(quest_list: Array = [], overrides: Dictionary = ON, bestiary: Array = BESTIARY) -> GameData:
	return H.custom_data(quest_list, [], overrides, {"bestiary": bestiary.duplicate(true)})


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


# --- Creature to tags --------------------------------------------------------------------


func test_a_creature_gives_its_tags_at_the_bestiarys_levels() -> void:
	var data := _data()
	assert_eq_deep(FactsToTags.creature_lines("spirit", "one", data), [{"tag": "undead", "level": 3}])
	assert_eq_deep(FactsToTags.creature_lines("hydra", "one", data),
		[{"tag": "beasts", "level": 5}, {"tag": "wilderness", "level": 2}])
	# A creature not in the bestiary gives nothing.
	assert_eq_deep(FactsToTags.creature_lines("nobody", "one", data), [])


func test_a_pack_or_many_adds_the_pack_rise_and_one_or_a_few_do_not() -> void:
	var data := _data()
	for count: String in ["one", "few"]:
		assert_eq(int(FactsToTags.creature_lines("rat", count, data)[0]["level"]), 1, count)
	for count: String in ["pack", "many"]:
		assert_eq(int(FactsToTags.creature_lines("rat", count, data)[0]["level"]), 2, count)
	var hydras := FactsToTags.creature_lines("hydra", "pack", data)
	assert_eq(int(hydras[0]["level"]), data.tuning.get_int("skills.max_level"), "never above the top level")
	assert_eq(int(hydras[1]["level"]), 4)
	assert_eq(int(FactsToTags.creature_lines("spirit", "many", data)[0]["level"]), 3, "a creature that adds nothing")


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
	assert_eq(FactsToTags.look_alikes("lizard", ["stone sheep"], data), ["bird"] as Array[String])
	assert_eq(FactsToTags.look_alikes("lizard", ["stone sheep", "long as a cart"], data), [] as Array[String])
	assert_eq(FactsToTags.look_alikes("lizard", [], data), [] as Array[String], "no signs given, nothing to match")
	var asked := _quest(data, {"facts": _facts("lizard", "one", {"signs": ["stone sheep"], "more": "Long as a cart, he said.",
		"more_signs": ["long as a cart"]})})
	assert_eq(FactsToTags.more_signs(asked, data), "Long as a cart, he said.")
	var plain := _quest(_data(), {"facts": _facts("spirit", "one", {"signs": ["wet prints"], "more": "Small feet."})})
	assert_eq(FactsToTags.more_signs(plain, _data()), "", "nothing to tell apart, nothing more to ask")


func test_the_intake_asks_what_it_looks_like_and_notes_the_answer() -> void:
	var sim := H.quiet_sim({"facts": _facts("lizard", "one", {"signs": ["stone sheep"], "more": "Long as a cart, he said.",
		"more_signs": ["long as a cart"]})}, [H.adventurer("a1", "Fighter", "D")], ON, {"bestiary": BESTIARY.duplicate(true)})
	var key := Simulation.intake_key("q1")
	sim.see_client("q1")
	var offered: Array = sim.conversation_view(key)["choices"].map(func(choice: Dictionary) -> String: return str(choice["id"]))
	assert_has(offered, "ask_looks")
	assert_true(sim.choose(key, "ask_looks")["ok"])
	assert_string_contains(H.said(sim, key), "Long as a cart, he said.")
	assert_has(sim.quests["q1"].notes, "Long as a cart, he said.")


func test_the_intake_does_not_ask_when_nothing_needs_telling_apart() -> void:
	var sim := H.quiet_sim({"facts": _facts("spirit", "one", {"signs": ["wet prints"]})}, [H.adventurer("a1", "Fighter", "D")],
		ON, {"bestiary": BESTIARY.duplicate(true)})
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


# --- The tracking book -------------------------------------------------------------------


func test_the_tracking_book_has_the_whole_bestiary_with_the_switch_on_and_none_off() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D")], ON, {"bestiary": BESTIARY.duplicate(true)})
	var book: Dictionary = sim.view()["bestiary"]
	assert_eq((book["entries"] as Array).size(), BESTIARY.size(), "complete from the start")
	var lizard: Dictionary = book["entries"][2]
	assert_eq(str(lizard["name"]), "Lizard")
	assert_eq(lizard["lines"], ["%s 3" % sim.data.tag_label("beasts")])
	assert_eq(lizard["look_alikes"], ["Bird"])
	assert_eq(str(book["entries"][0]["pack"]), "A pack raises each line by 1.")
	assert_eq(str(lizard["pack"]), "A pack raises nothing.")
	assert_gt((book["rules"] as Array).size(), 2, "the count rule and the map's")
	var off := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D")], {"resolution.puzzle": true},
		{"bestiary": BESTIARY.duplicate(true)})
	assert_false(off.view().has("bestiary"))


# --- Checks ------------------------------------------------------------------------------


func _problems(facts: Variant, fields: Dictionary = {}, bestiary: Array = BESTIARY) -> Array[String]:
	var quest_fields := {"facts": facts}
	quest_fields.merge(fields, true)
	var data := _data([H.quest("q1", quest_fields)], ON, bestiary)
	return FactsToTags.validate(data)


func _has(problems: Array[String], words: String) -> bool:
	return problems.any(func(problem: String) -> bool: return problem.contains(words))


func test_good_facts_pass() -> void:
	assert_eq(_problems(_facts("lizard", "one", {"signs": ["stone sheep"], "more": "Long.", "more_signs": ["long as a cart"],
		"wrong_creature": "rat", "draft": true})), [] as Array[String])
	assert_eq(_problems(_facts(null, "one")), [] as Array[String], "facts with no creature")


func test_the_facts_are_checked() -> void:
	assert_true(_has(_problems("rats"), "should be an object"))
	assert_true(_has(_problems(_facts("dragon", "one")), "not in the bestiary"))
	assert_true(_has(_problems(_facts("rat", "a lot")), "count"))
	assert_true(_has(_problems(_facts("rat", "one", {"described": ""})), "described"))
	assert_true(_has(_problems(_facts("rat", "one", {"signs": ["wet prints"]})), "does not give"))
	assert_true(_has(_problems(_facts("rat", "one", {"wrong_creature": "rat"})), "wrong creature"))
	assert_true(_has(_problems(_facts("rat", "one", {"wrong_creature": "dragon"})), "wrong creature"))
	assert_true(_has(_problems(_facts("rat", "one", {"colour": "grey"})), "unknown field"))
	assert_true(_has(_problems(_facts("lizard", "one", {"signs": ["stone sheep"]})), "give more"))
	assert_true(_has(_problems(_facts("lizard", "one", {"signs": ["stone sheep"], "more": "Grey."})), "do not tell it from bird"))
	assert_true(_has(_problems(_facts("rat", "one"), {"puzzle": {"tags": [{"tag": "beasts", "level": 1, "stake": "job"}]}}),
		"both facts and its own puzzle"))


func test_the_bestiary_is_checked() -> void:
	var bad := [
		{"id": "a", "name": "", "signs": [], "tags": [], "pack_adds": -1},
		{"id": "b", "name": "B", "signs": ["x"], "tags": [{"tag": "nothing", "level": 1}], "colour": "red"},
		{"id": "c", "name": "C", "signs": ["y"], "tags": [{"tag": "beasts", "level": 9}]},
		{"id": "c", "name": "C again", "signs": ["z"], "tags": [{"tag": "beasts", "level": 1}]},
	]
	var problems := FactsToTags.validate(_data([], ON, bad))
	for words: String in ["has no name", "needs signs", "needs tags", "pack_adds below 0", "unknown tag", "unknown field",
			"outside 1 to", "written twice"]:
		assert_true(_has(problems, words), words)


func test_the_switch_and_the_day_are_checked() -> void:
	var data := _data([], {"interview.facts": "yes", "interview.name_creature_until_day": -1})
	var problems := FactsToTags.validate(data)
	assert_true(_has(problems, "interview.facts"))
	assert_true(_has(problems, "name_creature_until_day"))


## The sample David approved at K5: nine creatures and the facts of eight
## quests. Everything else in the bestiary and every other quest's facts
## are drafts.
const APPROVED_CREATURES: Array[String] = ["barrow_wight", "basilisk", "boar", "cockatrice", "drowned_spirit", "fox",
	"ghoul", "giant_rat", "giant_wasp"]
const APPROVED_FACTS: Array[String] = ["q003", "q006", "q009", "q014", "q018", "q027", "q033", "q037"]


func test_the_games_bestiary_and_facts_pass_with_the_switch_on_and_only_the_sample_is_approved() -> void:
	var data := H.content_data(ON)
	assert_gt(data.bestiary.size(), 0)
	for def: Dictionary in data.bestiary:
		var approved := APPROVED_CREATURES.has(str(def["id"]))
		assert_eq(bool(def.get("draft", false)), not approved,
			"%s is %s" % [def["id"], "approved" if approved else "a draft until David approves it"])
	for def: Dictionary in data.quests:
		if def.has("facts"):
			var approved := APPROVED_FACTS.has(str(def["id"]))
			assert_eq(bool(def["facts"].get("draft", false)), not approved,
				"%s's facts are %s" % [def["id"], "approved" if approved else "a draft"])
	assert_eq(FactsToTags.validate(data), [] as Array[String])
	assert_true(bool(GameData.load_default().tuning.value("interview.facts")), "on in the game since the sample was approved")
