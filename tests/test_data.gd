extends GutTest
## The data files follow the brief's content rules.

const H := preload("res://tests/helpers.gd")

const BRIEF_CLASSES := {
	"Barbarian": ["heavy_combat", "wilderness"],
	"Bard": ["negotiation", "arcane"],
	"Cleric": ["undead", "negotiation"],
	"Druid": ["beasts", "wilderness"],
	"Fighter": ["heavy_combat", "beasts"],
	"Monk": ["heavy_combat", "traps"],
	"Paladin": ["undead", "heavy_combat"],
	"Ranger": ["wilderness", "flying"],
	"Rogue": ["traps", "negotiation"],
	"Sorcerer": ["arcane", "flying"],
	"Warlock": ["arcane", "undead"],
	"Wizard": ["arcane", "traps"],
}

var data: GameData


func before_all() -> void:
	data = GameData.load_default()


func test_the_data_files_load_and_validate() -> void:
	var problems := data.validate()
	assert_eq(problems.size(), 0, "\n".join(PackedStringArray(problems)))


func test_ranks_run_f_to_s() -> void:
	assert_eq(PackedStringArray(data.ranks), PackedStringArray(["F", "E", "D", "C", "B", "A", "S"]))
	assert_eq(data.rank_value("F"), 1)
	assert_eq(data.rank_value("S"), 7)


func test_classes_match_the_brief() -> void:
	assert_eq(data.tags.size(), 8, "eight demand tags")
	assert_eq(data.classes.size(), BRIEF_CLASSES.size())
	for cls: String in BRIEF_CLASSES:
		assert_true(data.classes.has(cls), cls)
		assert_eq(PackedStringArray(data.classes.get(cls, [])), PackedStringArray(BRIEF_CLASSES[cls]), cls)
	for tag: String in data.tags:
		assert_ne(data.tag_label(tag), "", "%s has a label" % tag)
		assert_ne(str(data.hazard_lines.get(tag, "")), "", "%s has a hazard line" % tag)
		assert_ne(str(data.loot_from.get(tag, "")), "", "%s says where its loot comes from" % tag)


func test_at_least_45_quests_ranked_f_to_c() -> void:
	assert_true(data.quests.size() >= 45, "%d quests" % data.quests.size())
	for quest: Dictionary in data.quests:
		for field: String in ["claimed_rank", "true_rank"]:
			var rank := data.rank_value(quest[field])
			assert_between(rank, 1, 4, "%s %s" % [quest["id"], field])


func test_true_rank_mix_is_about_60_25_15() -> void:
	var same := 0
	var harder := 0
	var easier := 0
	for quest: Dictionary in data.quests:
		var difference := data.rank_value(quest["true_rank"]) - data.rank_value(quest["claimed_rank"])
		assert_between(difference, -1, 1, "%s is at most one rank off" % quest["id"])
		if difference == 0:
			same += 1
		elif difference > 0:
			harder += 1
		else:
			easier += 1
	var total := float(data.quests.size())
	assert_between(same / total, 0.55, 0.65, "same rank: %d" % same)
	assert_between(harder / total, 0.20, 0.30, "one harder: %d" % harder)
	assert_between(easier / total, 0.10, 0.20, "one easier: %d" % easier)


func test_about_one_quest_in_three_has_a_single_hidden_hazard() -> void:
	var with_hazard := 0
	for quest: Dictionary in data.quests:
		var hazards: Array = quest["hidden_hazards"]
		assert_true(hazards.size() <= 1, "%s has at most one hazard" % quest["id"])
		if hazards.size() == 1:
			with_hazard += 1
			assert_false((quest["visible_tags"] as Array).has(hazards[0]), "%s hazard is not a visible tag" % quest["id"])
	assert_between(with_hazard / float(data.quests.size()), 0.28, 0.38, "%d with a hazard" % with_hazard)


func test_quest_numbers_are_in_range() -> void:
	var size_four := 0
	var with_deadline := 0
	var reward_by_rank := {"F": 100, "E": 200, "D": 400, "C": 800}
	for quest: Dictionary in data.quests:
		var id := str(quest["id"])
		var tag_count := (quest["visible_tags"] as Array).size()
		assert_between(tag_count, 1, 3, id + " visible tags")
		assert_between(int(quest["party_size"]), 1, 4, id + " party size")
		if int(quest["party_size"]) == 4:
			size_four += 1
		assert_between(int(quest["distance_days"]), 1, 3, id + " distance")
		assert_between(int(quest["work_days"]), 1, 3, id + " work days")
		var target: int = reward_by_rank[quest["claimed_rank"]]
		assert_between(int(quest["reward"]), int(target * 0.75), int(target * 1.25), id + " reward")
		if quest["deadline_days"] != null:
			with_deadline += 1
			var trip := 2 * int(quest["distance_days"]) + int(quest["work_days"])
			assert_true(int(quest["deadline_days"]) >= trip, id + " deadline leaves time for the trip")
		var sentences := str(quest["client_text"]).count(". ") + 1
		assert_between(sentences, 2, 3, id + " client text is two or three sentences")
	assert_true(size_four <= data.quests.size() / 6.0, "party sizes are mostly 1 to 3")
	assert_between(with_deadline / float(data.quests.size()), 0.4, 0.6, "about half have a deadline")


func test_the_six_starting_adventurers_follow_the_rules() -> void:
	var starting: Array[Dictionary] = []
	for adventurer: Dictionary in data.adventurers:
		if int(adventurer["arrives_day"]) == 0:
			starting.append(adventurer)
	assert_eq(starting.size(), 6)
	var classes_used := {}
	var covered := {}
	var true_ranks := {"F": 0, "E": 0, "D": 0}
	var overclaimers := 0
	for adventurer: Dictionary in starting:
		var id := str(adventurer["id"])
		classes_used[adventurer["class"]] = true
		for tag: String in data.classes[adventurer["class"]]:
			covered[tag] = true
		true_ranks[adventurer["true_rank"]] = int(true_ranks.get(adventurer["true_rank"], 0)) + 1
		var claim_gap := data.rank_value(adventurer["claimed_rank"]) - data.rank_value(adventurer["true_rank"])
		assert_true(claim_gap == 0 or claim_gap == 1, id + " claims the truth or one higher")
		if claim_gap == 1:
			overclaimers += 1
		for field: String in ["greetings", "goodbyes", "facts"]:
			assert_eq((adventurer[field] as Array).size(), 3, "%s has three %s" % [id, field])
	assert_eq(classes_used.size(), 6, "six different classes")
	assert_eq(covered.size(), 8, "together they cover all eight tags")
	assert_eq_deep(true_ranks, {"F": 2, "E": 2, "D": 2})
	assert_eq(overclaimers, 2, "two claim one rank higher")


func test_tuning_has_the_same_keys_as_the_brief_fixture() -> void:
	var live := GameData.load_default().tuning.leaf_paths()
	var brief := H.brief_tuning().leaf_paths()
	live.sort()
	brief.sort()
	assert_eq(PackedStringArray(live), PackedStringArray(brief), "data/tuning.json and tests/fixtures/tuning_brief.json have the same keys")


func test_setting_the_simulations_tuning_reaches_the_classes_that_read_the_data() -> void:
	var sim := Simulation.new(H.content_data(), 1)
	assert_same(sim.data.tuning, sim.tuning, "one set of numbers from the start")
	sim.tuning = sim.tuning.with_overrides({"loot.ambition_percent_per_point": 0.5})
	assert_same(sim.data.tuning, sim.tuning, "an override reaches DebriefTalk, Loot, Growth and the rest")
	assert_eq(sim.data.tuning.get_float("loot.ambition_percent_per_point"), 0.5)


func test_tiers_are_ordered_best_first_with_a_catch_all_last() -> void:
	var tiers := H.brief_tuning().tiers()
	for i: int in range(tiers.size() - 1):
		assert_ne(tiers[i]["min_margin"], null, "only the last tier has no minimum")
		if i > 0:
			assert_lt(int(tiers[i]["min_margin"]), int(tiers[i - 1]["min_margin"]), "tier %d" % i)
	assert_eq(tiers[tiers.size() - 1]["min_margin"], null)


func test_every_quest_has_a_client_and_every_tag_has_rumours() -> void:
	for quest: Dictionary in data.quests:
		var client: Dictionary = quest["client"] if quest["client"] is Dictionary else Quest.client_block(data, str(quest["client"]))
		assert_ne(str(client.get("name", "")), "", "%s has a client" % quest["id"])
		var hazards: Array = (quest["hidden_hazards"] as Array).duplicate()
		for entry: Variant in quest.get("road_hazards", []):
			hazards.append(str(entry["tag"]))
		for tag: Variant in quest.get("rumours", {}):
			assert_has(hazards, tag, "%s's own rumour is about a hazard of its own, at the work or on the road" % quest["id"])
	for tag: String in data.tags:
		assert_eq((data.rumour_lines[tag] as Array).size(), 3, "%s has three rumours" % tag)


func test_every_name_a_conversation_may_use_has_its_method() -> void:
	var contexts := {
		"quest_intake": Interview.new(data, Quest.new(), null),
		"adventurer_talk": HallTalk.new(Simulation.new(data, 1), Adventurer.new(), null),
		"sign_up": SignUp.new(data, Adventurer.new(), null),
		"work_request": WorkRequest.new(data, Adventurer.new(), null),
		"story": Story.new(data, Adventurer.new(), {}, null),
		"debrief": DebriefTalk.new(data, Party.new(), Quest.new(), [], null),
		"trade_talk": TradeTalk.new(data, Market.Trader.new(), null),
		"farewell": Farewell.new(data, Adventurer.new(), null, data.tuning, "loyalty", "", ""),
		"staff_talk": StaffTalk.new(Simulation.new(data, 1), Staff.from_def(data.staff_def("margery_thole")), null),
		"kin": KinTalk.new({}, null, "", "", "", "", "", false),
	}
	assert_eq(contexts.size(), GameData.DIALOG_FILES.size(), "every conversation is checked")
	for graph_name: String in contexts:
		var ctx: Object = contexts[graph_name]
		var spec := GameData.dialog_spec(graph_name)
		assert_eq(ctx.call("spec"), spec)
		for item: Variant in (spec["public"] as Array) + (spec["private"] as Array):
			assert_true(ctx.has_method("pred_%s" % item), "%s: pred_%s" % [graph_name, item])
		for item: Variant in spec["effects"]:
			assert_true(ctx.has_method("eff_%s" % item), "%s: eff_%s" % [graph_name, item])
		for item: Variant in spec["lookups"]:
			assert_true(ctx.has_method("lookup_%s" % item), "%s: lookup_%s" % [graph_name, item])
		for item: Variant in spec["public_lookups"]:
			assert_has(spec["lookups"], item, "%s: public lookup %s is a lookup" % [graph_name, item])


func test_drafted_fields_are_warnings_not_problems() -> void:
	var warnings := data.warnings()
	for line: String in warnings:
		gut.p(line)
	# The starting six's sheets wait for David (quest resolution B36): their
	# attributes, field skills and kit, and their own words when hurt (dialog
	# D1), and nothing else but their skills.
	var drafts := warnings.filter(func(line: String) -> bool:
		return line.begins_with("Draft:") and not line.begins_with("Draft: villain") \
				and not line.begins_with("Draft: plot") and not line.begins_with("Draft: event") \
				and not line.begins_with("Draft: replies") and not line.begins_with("Draft: leads") \
				and not line.begins_with("Draft: stances") and not line.begins_with("Draft: voice types") \
				and not line.begins_with("Draft: facts") and not line.begins_with("Draft: misremembering") \
				and not line.begins_with("Draft: glimpses") and not line.begins_with("Draft: turning points") \
				and not line.begins_with("Draft: questions") and not line.begins_with("Draft: the tutorial's"))
	# The dispatch puzzle's skills wait for him as well (K0): the table, the
	# aspects, the grants at 2, and every sheet's levels and what the guild
	# has already seen of them.
	var skill_drafts := drafts.filter(func(line: String) -> bool:
		return line.begins_with("Draft: skills,") or line.begins_with("Draft: aspects,") or line.contains(" grants ") \
				or ["skill_levels", "skills_proven"].has(line.get_slice(" ", 2)))
	assert_has(skill_drafts, "Draft: skills, 24 of 24.")
	assert_has(skill_drafts, "Draft: aspects, 7 of 7.")
	for sheet: Dictionary in data.adventurers:
		assert_true(skill_drafts.has("Draft: %s skill_levels is %s." % [sheet["id"], sheet["skill_levels"]]),
			"%s's skill levels are a draft" % sheet["id"])
	drafts = drafts.filter(func(line: String) -> bool: return not skill_drafts.has(line))
	# K6: the odd readings the stone gives three of the cast.
	var odd := drafts.filter(func(line: String) -> bool: return line.get_slice(" ", 2) == "odd_reading")
	assert_eq(odd.map(func(line: String) -> String: return line.get_slice(" ", 1)), ["bram_oxley", "isaura_vell", "nessa_pryce"])
	drafts = drafts.filter(func(line: String) -> bool: return not odd.has(line))
	# K9: what is on their mind, every kind and scene, until he has read them.
	var minds := drafts.filter(func(line: String) -> bool: return line.begins_with("Draft: minds,"))
	assert_eq(minds.size(), 1, str(minds))
	drafts = drafts.filter(func(line: String) -> bool: return not minds.has(line))
	assert_eq(drafts.size(), 24, str(drafts))
	for line: String in drafts:
		assert_true(["attributes", "field_skills", "inventory", "voice"].has(line.get_slice(" ", 2)), line)
		assert_true(["a01", "a02", "a03", "a04", "a05", "a06"].has(line.get_slice(" ", 1)), "%s is one of the six" % line)
	# The tutorial's words for the day in segments (K7).
	assert_has(warnings, "Draft: the tutorial's words for the day in segments (onboarding/segments.json).")
	# The words for how a job ended wait for him too (dialog D1).
	assert_has(warnings, "Draft: event quest_returned, gist, tier_words.")
	# And the clerk's replies to what is on someone's mind (dialog D2).
	assert_has(warnings, "Draft: replies job, 4 of 4.")
	# And how the clerk words a lead (dialog D3).
	assert_has(warnings, "Draft: leads, %d of %d." % [data.leads.size(), data.leads.size()])
	# And the stances, voice types and fact sentences (dialog D4).
	assert_has(warnings, "Draft: stances, %d of %d." % [data.stances.size(), data.stances.size()])
	assert_has(warnings, "Draft: voice types, %d of %d." % [data.voices.size(), data.voices.size()])
	assert_has(warnings, "Draft: facts, %d of %d." % [data.facts.size(), data.facts.size()])
	# And the ways people misremember.
	assert_has(warnings, "Draft: misremembering, %d of %d." % [data.misremembering.size(), data.misremembering.size()])
	# And the glimpses of the hall (dialog D5).
	assert_has(warnings, "Draft: glimpses, %d of %d." % [data.glimpses.size(), data.glimpses.size()])
	# And the cast's turning points (dialog D6).
	assert_has(warnings, "Draft: turning points, %d of %d." % [data.turns.size(), data.turns.size()])
	# And the questions for the clerk (dialog D7).
	assert_has(warnings, "Draft: questions, %d of %d." % [data.questions.size(), data.questions.size()])
	# A field drafted again is listed, and is still no problem.
	var hob: Dictionary = data.adventurer_def("hob_garrity")
	var knees: Dictionary = (hob["conditions"] as Array)[0]
	hob["draft_fields"] = ["years_adventuring"]
	knees["draft"] = true
	warnings = data.warnings()
	var problems := data.validate()
	hob.erase("draft_fields")
	knees.erase("draft")
	assert_true(warnings.has("Draft: hob_garrity starts with old_knees."), str(warnings))
	assert_true(warnings.has("Draft: hob_garrity years_adventuring is 36."), str(warnings))
	assert_eq(problems.size(), 0, "a draft is not a problem")


func test_the_conditions_cover_every_kind_and_the_staff_load() -> void:
	var kinds := {}
	for id: String in data.condition_order:
		kinds[str(data.conditions[id]["kind"])] = true
	for kind: String in Conditions.KINDS:
		assert_true(kinds.has(kind), kind)
	assert_gte(data.conditions.size(), 40)
	assert_false(data.staff_def("margery_thole").is_empty())
	assert_false(data.report_lines("assessment", "margery_thole").is_empty())


func test_every_tradesperson_haggles_their_own_way() -> void:
	var seen := {}
	for trader: Dictionary in data.traders:
		assert_true(trader.get("bargain") is Dictionary, "%s has a bargain profile" % trader["id"])
		var profile := Market.bargain_profile(trader)
		assert_gt(int(profile["temper"]), 0, "%s puts up with some haggling" % trader["id"])
		assert_false((profile["soft_on"] as Array).is_empty(), "%s has a soft spot" % trader["id"])
		seen[JSON.stringify([profile["soft_on"], profile["hard_on"]])] = true
	assert_eq(seen.size(), data.traders.size(), "no two haggle alike")
