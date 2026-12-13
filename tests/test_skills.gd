extends GutTest
## The dispatch puzzle's skills, stage K0 (docs/design/dispatch-puzzle-build-brief.md,
## section 5): 24 skills, three to a tag, each a pair of the seven aspects;
## the classes' grants; every sheet's true levels and the clerk's view of
## them; and the old tag ratings left exactly as they were.

const H := preload("res://tests/helpers.gd")

## Every sheet's tag ratings, skill(tag), as they were before K0 (5c93218).
## Nothing in K0 may move them: the fit still reads them.
const TAGS_BEFORE := {
	"a01": {"beasts": 1, "heavy_combat": 1}, "a02": {"negotiation": 1, "undead": 1},
	"a03": {"flying": 1, "wilderness": 1}, "a04": {"arcane": 1, "traps": 1},
	"a05": {"negotiation": 1, "traps": 1}, "a06": {"heavy_combat": 1, "wilderness": 1},
	"bram_oxley": {"beasts": 2, "heavy_combat": 1, "wilderness": 2}, "corvin_ashby": {"arcane": 1, "negotiation": 2},
	"dunmore_pike": {"heavy_combat": 2, "traps": 1}, "edda_quill": {"arcane": 1, "negotiation": 1, "undead": 2},
	"hal_dray": {"heavy_combat": 2, "traps": 1}, "hob_garrity": {"beasts": 2, "flying": 1, "wilderness": 3},
	"isaura_vell": {"arcane": 3, "flying": 1}, "ivo_kesh": {"negotiation": 1, "traps": 1},
	"linna_kesh": {"arcane": 2, "traps": 1}, "maren_voss": {"heavy_combat": 2, "negotiation": 1, "undead": 3},
	"nessa_pryce": {"arcane": 2, "undead": 2}, "tamsin_ferrow": {"beasts": 1, "heavy_combat": 1, "wilderness": 1}}

var _data: GameData


func before_all() -> void:
	_data = H.content_data()


func _member(id: String) -> Adventurer:
	return Adventurer.from_def(_data.adventurer_def(id), _data)


## Someone made for a test, with no skill levels written: K-17 gives them.
func _made(cls: String, rank: String, fields: Dictionary = {}, data: GameData = null) -> Adventurer:
	var with := data if data != null else _data
	return Adventurer.from_def(GameData._complete_sheet(H.adventurer("x", cls, rank, fields), with.classes), with)


func test_the_content_holds_together() -> void:
	assert_eq(Skills.validate(_data), [] as Array[String])


func test_the_grid_has_24_skills_in_24_cells_and_four_spare() -> void:
	assert_eq(_data.aspects.size(), 7)
	var cells := {}
	for skill_id: String in _data.skill_order:
		cells[Skills.cell_of(Skills.def_of(_data, skill_id))] = skill_id
	assert_eq(_data.skill_order.size(), 24)
	assert_eq(cells.size(), 24, "no two skills share a pair of aspects")
	# Seven aspects make 28 unordered pairs, a pair of one aspect included.
	var pairs := 0
	var ids := _data.aspects.keys()
	for i: int in ids.size():
		for j: int in range(i, ids.size()):
			pairs += 1
	assert_eq(pairs - cells.size(), 4, "four cells are spare")


func test_the_aspects_pair_with_their_opposites() -> void:
	var opposite := func(id: String) -> String: return str(_data.aspects[id]["opposite"])
	assert_eq([opposite.call("fire"), opposite.call("water")], ["water", "fire"])
	assert_eq([opposite.call("wind"), opposite.call("earth")], ["earth", "wind"])
	assert_eq([opposite.call("mind"), opposite.call("body")], ["body", "mind"])
	assert_eq(opposite.call("soul"), "soul")


func test_each_tag_has_exactly_three_skills() -> void:
	assert_eq(_data.tags.size(), 8)
	for tag: String in _data.tags:
		assert_eq(Skills.for_tag(_data, tag).size(), 3, tag)
	assert_eq(Skills.for_tag(_data, "wilderness"), ["survival", "pathfinding", "climbing"] as Array[String],
		"in the table's order")
	assert_eq(Skills.cell_of(Skills.def_of(_data, "weapons")), "body+fire")
	assert_eq(Skills.cell_of(Skills.def_of(_data, "climbing")), "body+body")


func test_every_class_grants_skills_in_its_own_tags() -> void:
	assert_eq(_data.class_grants.keys().size(), _data.classes.size())
	for cls: String in _data.classes:
		var grants: Array = _data.class_grants[cls]
		assert_gt(grants.size(), 0, cls)
		for grant: Dictionary in grants:
			assert_has(_data.classes[cls], Skills.tag_of(_data, str(grant["skill"])), "%s grants %s" % [cls, grant["skill"]])
			assert_between(int(grant["level"]), 1, 2, "%s grants %s at 1 or 2" % [cls, grant["skill"]])


func test_validation_finds_what_is_wrong() -> void:
	var skills_doc: Dictionary = GameData.read_json("res://data/skills.json")
	var list: Array = skills_doc["skills"]
	list[1] = (list[1] as Dictionary).merged({"aspects": ["body", "fire"]}, true)
	list[2] = (list[2] as Dictionary).merged({"tag": "sailing"}, true)
	list.append((list[3] as Dictionary).duplicate())
	var data := H.custom_data([], [H.adventurer("x", "Fighter", "D", {
		"skill_levels": {"weapons": 7, "juggling": 1}, "skills_proven": {"weapons": "claim", "shield_work": "rumour"}})],
		{}, {"skills": skills_doc})
	data.class_grants["Fighter"].append({"skill": "spellcraft", "level": 1})
	data.class_grants["Fighter"].append({"skill": "weapons", "level": 1})
	data.class_grants["Monk"] = []
	var problems := Skills.validate(data)
	for line: String in problems:
		gut.p(line)
	var expected: Array[String] = [
		"Skills weapons and shield_work are both body+fire; each pair of aspects is one skill.",
		"Skill tactics covers an unknown tag: sailing.",
		"data/skills.json lists survival twice.",
		"Class Monk grants no skills.",
		"Class Fighter grants spellcraft, which covers arcane, not one of its tags.",
		"Class Fighter grants weapons twice.",
		"Adventurer x's skill_levels has weapons outside 0 to 6.",
		"Adventurer x's skill_levels names an unknown skill: juggling.",
		"Adventurer x's skills_proven says weapons was seen by claim; it should be one of stone, bout, card or trial.",
		"Adventurer x's skills_proven says shield_work was seen by rumour; it should be one of stone, bout, card or trial."]
	for line: String in expected:
		assert_has(problems, line)
	assert_eq(problems.size(), expected.size())


func test_the_rank_levels_follow_k1() -> void:
	var levels := ["F", "E", "D", "C", "B", "A", "S"].map(func(letter: String) -> int: return Skills.rank_level(_data, letter))
	assert_eq(levels, [1, 2, 3, 4, 5, 6, 6])
	assert_eq(_data.tuning.get_int("skills.max_level"), 6)


func test_every_sheet_in_play_has_levels_and_the_clerks_view() -> void:
	assert_eq(_data.adventurers.size(), 18, "the starting six and the twelve")
	for def: Dictionary in _data.adventurers:
		var who := str(def["id"])
		assert_true(def.has("skill_levels"), "%s's levels are written by hand" % who)
		assert_has(def.get("draft_fields", []), "skill_levels", "%s's levels are a draft" % who)
		var member := Adventurer.from_def(def, _data)
		assert_false(member.skill_levels.is_empty(), who)
		assert_false(member.skill_knowledge.is_empty(), who)
		var best := 0
		for skill_id: String in member.skill_levels:
			best = maxi(best, Skills.level(member, skill_id))
		assert_almost_eq(best, Skills.rank_level(_data, str(def["true_rank"])), 1,
			"%s's best skill sits near their true rank's level" % who)
		for grant: Dictionary in _data.class_grants[member.class_best]:
			assert_true(Skills.level(member, str(grant["skill"])) >= int(grant["level"]),
				"%s has what a %s is granted: %s" % [who, member.class_best, grant["skill"]])


func test_the_tag_ratings_are_as_they_were() -> void:
	for def: Dictionary in _data.adventurers:
		var member := Adventurer.from_def(def, _data)
		var now := {}
		for tag: String in _data.tags:
			if member.skill(tag) != 0:
				now[tag] = member.skill(tag)
		assert_eq(now, TAGS_BEFORE[member.id], member.id)


func test_a_sheet_with_no_levels_gets_its_class_grants_at_its_rank() -> void:
	# K-17: the class's highest grant (the first, on a tie) at the rank's
	# level, the rest one below, never below the grant.
	assert_eq(_made("Fighter", "C").skill_levels, {"weapons": 4, "shield_work": 3})
	assert_eq(_made("Fighter", "F").skill_levels, {"weapons": 2, "shield_work": 1}, "never below the grant")
	assert_eq(_made("Fighter", "S").skill_levels, {"weapons": 6, "shield_work": 5})
	assert_eq(_made("Wizard", "D").skill_levels, {"spellcraft": 2, "ritual_lore": 3}, "the highest grant leads")
	assert_eq(_made("Cleric", "B").skill_levels, {"holy_rites": 5, "medicine": 4, "persuasion": 4}, "the first on a tie")
	var low := H.custom_data([], [], {"skills.max_level": 4})
	assert_eq(_made("Fighter", "S", {}, low).skill_levels, {"weapons": 4, "shield_work": 4}, "never above the top")


func test_a_returning_sheet_gets_levels_by_the_rule() -> void:
	var lark := GameData._complete_sheet(_data.staff_def("hugh_tallis")["returning"], _data.classes)
	var member := Adventurer.from_def(lark, _data)
	assert_eq(member.skill_levels, {"persuasion": 3, "insight": 2}, "a Bard of D")
	# They claim C: what a Bard of C has.
	assert_eq(member.skill_knowledge, {
		"persuasion": Skills.entry(Skills.CLAIMED, 4, 0, "claim"), "insight": Skills.entry(Skills.CLAIMED, 3, 0, "claim")})


func test_an_honest_sheet_claims_its_true_levels_on_the_day_it_comes() -> void:
	var dunmore := _member("dunmore_pike")
	assert_eq(dunmore.skill_knowledge.keys().size(), dunmore.skill_levels.keys().size())
	for skill_id: String in dunmore.skill_levels:
		assert_eq(dunmore.skill_knowledge[skill_id], Skills.entry(Skills.CLAIMED, dunmore.skill_levels[skill_id], 25, "claim"))
	assert_eq(Skills.state_of(dunmore, "tactics"), "blank", "a skill he never mentions is blank")


func test_a_misfiled_or_misranked_sheet_claims_what_its_file_says() -> void:
	# Hal is a Monk who files as a Fighter: he claims a Fighter's skills.
	var hal := _member("hal_dray")
	assert_eq(_claims(hal), {"weapons": 3, "shield_work": 2})
	assert_eq(Skills.level(hal, "weapons"), 0, "and has none of them")
	assert_eq(Skills.state_of(hal, "tactics"), "blank", "his true best is not on the clerk's sheet")
	# Bram is a Druid of E who files as a Barbarian of F; Isaura a Sorcerer
	# filed as a Wizard; Ivo claims a rank above his own.
	assert_eq(_claims(_member("bram_oxley")), {"weapons": 2, "climbing": 1})
	assert_eq(_claims(_member("isaura_vell")), {"spellcraft": 3, "ritual_lore": 4})
	assert_eq(_claims(_member("ivo_kesh")), {"locks_and_devices": 2, "stealth": 1, "deception": 1})
	# Nobody's claims hold a skill outside the class they give.
	for def: Dictionary in _data.adventurers:
		var member := Adventurer.from_def(def, _data)
		if member.class_claimed == member.class_best and str(def["claimed_rank"]) == str(def["true_rank"]):
			continue
		var granted: Array = _data.class_grants[member.class_claimed].map(func(grant: Dictionary) -> String: return str(grant["skill"]))
		for skill_id: String in _claims(member):
			assert_has(granted, skill_id, "%s claims only what a %s has" % [member.id, member.class_claimed])


func test_a_sheet_may_write_its_own_claims() -> void:
	var member := _made("Rogue", "E", {"skills_claimed": {"deception": 4}, "arrives_day": 3})
	assert_eq(member.skill_knowledge, {"deception": Skills.entry(Skills.CLAIMED, 4, 3, "claim")})


func test_what_the_guild_has_seen_is_proven() -> void:
	# K-3: the starting six's work before day 1, Maren's and Corvin's cards.
	var maren := _member("maren_voss")
	for skill_id: String in ["holy_rites", "weapons", "shield_work"]:
		assert_eq(maren.skill_knowledge[skill_id], Skills.entry(Skills.PROVEN, Skills.level(maren, skill_id), 30, "card"))
	assert_eq(Skills.state_of(maren, "tactics"), Skills.CLAIMED)
	assert_eq(_member("corvin_ashby").skill_knowledge["persuasion"]["state"], Skills.PROVEN)
	assert_eq(_member("a01").skill_knowledge["weapons"], Skills.entry(Skills.PROVEN, 3, 0, "card"))
	# Kit claims an archer of E and is one of F: what the guild saw stands.
	assert_eq(_member("a03").skill_knowledge["archery"], Skills.entry(Skills.PROVEN, 1, 0, "card"))
	var proven := 0
	for def: Dictionary in _data.adventurers:
		for entry: Dictionary in Adventurer.from_def(def, _data).skill_knowledge.values():
			if entry["state"] == Skills.PROVEN:
				proven += 1
	assert_eq(proven, 10, "the six's lead skills, Maren's three and Corvin's one, and no more")


func test_the_best_level_for_a_tag() -> void:
	var hob := _member("hob_garrity")
	assert_eq(Skills.best_for_tag(hob, "wilderness", _data), 4)
	assert_eq(Skills.best_skill_for_tag(hob, "wilderness", _data), "survival", "the first in the table on a tie")
	assert_eq(Skills.best_for_tag(hob, "beasts", _data), 3)
	assert_eq(Skills.best_skill_for_tag(hob, "beasts", _data), "tracking")
	var hal := _member("hal_dray")
	assert_eq(Skills.best_skill_for_tag(hal, "heavy_combat", _data), "tactics")
	assert_eq([Skills.best_for_tag(hal, "undead", _data), Skills.best_skill_for_tag(hal, "undead", _data)], [0, ""])


func test_any_skill_can_be_learned_up_to_the_top() -> void:
	var bryn := _member("a01")
	var knew := bryn.skill_knowledge.duplicate(true)
	assert_true(Skills.raise(bryn, "tracking", _data), "out of class")
	assert_eq(Skills.level(bryn, "tracking"), 1)
	assert_eq(bryn.skill_knowledge, knew, "the clerk's view is not changed")
	for i: int in 3:
		assert_true(Skills.raise(bryn, "weapons", _data))
	assert_eq(Skills.level(bryn, "weapons"), 6)
	assert_false(Skills.raise(bryn, "weapons", _data), "six is the top")
	assert_false(Skills.raise(bryn, "juggling", _data), "not a skill")
	assert_eq(bryn.skill("heavy_combat"), 1, "the tag rating does not move")


func test_levels_and_the_clerks_view_are_saved_and_loaded() -> void:
	var sim := Simulation.new(H.content_data(), 7)
	var bryn := sim.find_adventurer("a01")
	Skills.raise(bryn, "tracking", sim.data)
	bryn.skill_knowledge["tracking"] = Skills.entry(Skills.PROVEN, 1, 1, "bout")
	var bytes := SaveFile.pack(sim.snapshot(), {}, "skills")
	var back := SaveFile.unpack(bytes, "skills")
	assert_true(back["ok"])
	var loaded := Simulation.from_save(H.content_data(), back["game"])
	var again := loaded.find_adventurer("a01")
	assert_eq(again.skill_levels, bryn.skill_levels)
	assert_eq(again.skill_knowledge, bryn.skill_knowledge)


func test_a_save_from_before_k0_loads_with_the_sheets_levels() -> void:
	var sim := Simulation.new(H.content_data(), 7)
	var game := bytes_to_var(var_to_bytes(sim.snapshot())) as Dictionary
	for record: Dictionary in game["adventurers"]:
		record.erase("skill_levels")
		record.erase("skill_knowledge")
	var loaded := Simulation.from_save(H.content_data(), game)
	for member: Adventurer in loaded.adventurers:
		var sheet := Adventurer.from_def(_data.adventurer_def(member.id), _data)
		assert_false(member.skill_levels.is_empty(), member.id)
		assert_eq(member.skill_levels, sheet.skill_levels, member.id)
		assert_eq(member.skill_knowledge, sheet.skill_knowledge, member.id)


func _claims(member: Adventurer) -> Dictionary:
	var out := {}
	for skill_id: String in member.skill_knowledge:
		var entry: Dictionary = member.skill_knowledge[skill_id]
		if entry["state"] == Skills.CLAIMED:
			out[skill_id] = entry["level"]
	return out


# --- A rank gained (K1) --------------------------------------------------------------------


func test_with_the_puzzle_on_a_rank_up_raises_the_lead_skill_and_the_milestone_s_tag() -> void:
	var data := H.content_data({"resolution.puzzle": true})
	var bram := Adventurer.from_def(data.adventurer_def("bram_oxley"), data)
	var known := bram.skill_knowledge.duplicate(true)
	Growth.rank_up(bram, 1, data)
	assert_eq(data.rank_letter(bram.true_rank), "D")
	assert_eq(Skills.level(bram, "survival"), 3, "the lead, the first of his 2s in the table, rises to D's level")
	assert_eq(Skills.level(bram, "animal_handling"), 3, "D's milestone raises beasts: his best skill for it")
	assert_eq(Skills.level(bram, "tracking"), 1)
	assert_eq(bram.skill("beasts"), 3, "the old tag rating rises as it did")
	assert_eq(bram.skill_knowledge, known, "a rank proves no skill")


func test_with_the_puzzle_off_a_rank_up_leaves_the_skill_levels_alone() -> void:
	var bram := _member("bram_oxley")
	var levels := bram.skill_levels.duplicate()
	Growth.rank_up(bram, 1, _data)
	assert_eq(bram.skill_levels, levels)


func test_a_lead_already_at_the_rank_s_level_stays() -> void:
	var data := H.content_data({"resolution.puzzle": true})
	var hob := Adventurer.from_def(data.adventurer_def("hob_garrity"), data)
	var levels := hob.skill_levels.duplicate()
	Skills.rank_up(hob, {}, data)
	assert_eq(hob.skill_levels, levels, "pathfinding 4 is already a C's level")


func test_a_milestone_tag_with_no_skill_of_theirs_gives_its_first_at_one() -> void:
	var fighter := _made("Fighter", "D")
	Skills.rank_up(fighter, {"skills": {"flying": 2}}, _data)
	assert_eq(Skills.level(fighter, Skills.for_tag(_data, "flying")[0]), 1)
