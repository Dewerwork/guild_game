extends GutTest
## Trouble on the way home (quest resolution Q5, RET-1 to RET-5, SKL-8, RD-6,
## B21): each term of the chance and the hold on it, notable loot, what can
## follow and where it comes from, the draw from the party's own generator,
## what follows met as a hidden hazard of the road home (seen or not, pushed
## past or turned back from), Stealth, and nothing following a party that
## never reached the work or never comes home.

const H := preload("res://tests/helpers.gd")
const RETURN_ON := {"resolution.layers": true, "roll.max_drops_tier": true, "resolution.pooling": true,
	"resolution.hazards": true, "resolution.return": true, "sheet.field_min": -3}
## No noticing skill and no Stealth, whatever a class's sheet might give.
const QUIET := {"perception": 0, "lore": 0, "animal_handling": 0, "locks_and_devices": 0, "stealth": 0}
## A D-rank job on the North Road (F): two days out, nothing hidden.
const JOB := {"visible_tags": ["heavy_combat"], "distance_days": 2, "road": "north_road"}

var _data: GameData


func before_each() -> void:
	_data = H.content_data(RETURN_ON)


func _member(id: String, fields: Dictionary = {}, cls: String = "Fighter") -> Adventurer:
	var all := {"field_skills": QUIET.duplicate()}
	all.merge(fields, true)
	return Adventurer.from_def(GameData._complete_sheet(H.adventurer(id, cls, "D", all), _data.classes), _data)


## The context the resolver reads. rolls: {"travel", "main", "return"} and any
## of "discover", "push", "follow" and "encounter".
func _ctx(quest_fields: Dictionary, members: Array, rolls: Dictionary = {}) -> Dictionary:
	var typed: Array[Adventurer] = []
	typed.assign(members)
	var quest := Quest.from_def(H.quest("q1", quest_fields), _data, 1)
	var talents := Talents.combine(typed, _data)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var layer_rolls := rolls.duplicate(true)
	layer_rolls.erase("main")
	return {"quest": quest, "members": typed, "kit": [] as Array[String], "talents": talents,
		"extras": Resolver.party_extras(typed, quest, talents, _data), "rival_pairs": 0, "day": 1, "seed": 3,
		"party_id": 1, "main_roll": int(rolls.get("main", 5)), "rng": rng, "onboarding": null, "data": _data,
		"layer_rolls": layer_rolls}


func _state(ctx: Dictionary, fates: Dictionary = {}) -> Dictionary:
	var all := {}
	for adventurer: Adventurer in ctx["members"]:
		all[adventurer.id] = fates.get(adventurer.id, Outcome.FATE_NONE)
	return {"fates": all, "fatigue": {}, "carried": {}, "spent": {}, "main_bonus": 0, "held_back": {}}


## A tier as the work ended, bringing no loot unless asked.
func _tier(id: String, loot: int = 0) -> Dictionary:
	var tier := Outcome.tier_by_id(id, _data.tuning).duplicate()
	tier["loot"] = loot
	return tier


func _chance(ctx: Dictionary, tier: Dictionary, fates: Dictionary = {}) -> int:
	var road := Roads.for_quest(ctx["quest"], _data)
	return int(ReturnTrouble.chance(ctx, road, _state(ctx, fates), tier)["chance"])


## No loot is ever notable: what follows comes from the job's own tags.
func _no_notable_loot() -> void:
	_data.tuning = _data.tuning.with_overrides({"return.notable_loot_value": 100000})


func _layer(result: Dictionary, layer_name: String) -> Dictionary:
	for layer: Dictionary in result["layers"]:
		if str(layer["layer"]) == layer_name:
			return layer
	return {}


# --- The chance (RET-2) ------------------------------------------------------------------------


func test_the_chance_starts_at_twenty_five_and_adds_five_for_each_day_out() -> void:
	var members := [_member("a1")]
	assert_eq(_chance(_ctx(JOB, members), _tier("clean_success")), 25 + 5 * 2)
	var far := JOB.duplicate()
	far["distance_days"] = 5
	assert_eq(_chance(_ctx(far, members), _tier("clean_success")), 25 + 5 * 5)


func test_a_road_more_dangerous_than_the_job_adds_five_for_each_rank_above_it() -> void:
	var job := JOB.duplicate()
	job["road"] = "barrow_road"
	job["true_rank"] = "F"
	job["claimed_rank"] = "F"
	assert_eq(_chance(_ctx(job, [_member("a1")]), _tier("clean_success")), 25 + 10 + 5 * 2, "the Barrow Road is D: two above F")
	job["true_rank"] = "B"
	assert_eq(_chance(_ctx(job, [_member("a1")]), _tier("clean_success")), 25 + 10, "a road below the job adds nothing")


func test_how_the_work_went_moves_the_chance_and_worse_than_a_retreat_counts_as_one() -> void:
	var want := {"triumph": -10.0, "clean_success": 0.0, "costly_success": 10.0, "retreat": 20.0,
		"bad_failure": 20.0, "disaster": 20.0}
	for tier_id: String in want:
		assert_eq(ReturnTrouble.tier_term(tier_id, _data.tuning), want[tier_id], tier_id)
	var ctx := _ctx(JOB, [_member("a1")])
	assert_eq(_chance(ctx, _tier("triumph")), 25)
	assert_eq(_chance(ctx, _tier("retreat")), 55)
	assert_eq(_chance(ctx, _tier("disaster")), 55)


func test_carrying_what_the_party_went_to_fetch_adds_twenty() -> void:
	var job := JOB.duplicate()
	job["retrieve"] = true
	var ctx := _ctx(job, [_member("a1")])
	var road := Roads.for_quest(ctx["quest"], _data)
	var got := ReturnTrouble.chance(ctx, road, _state(ctx), _tier("clean_success"))
	assert_true(bool(got["carrying"]))
	assert_false(bool(got["notable"]), "no loot")
	assert_eq(int(got["chance"]), 35 + 20)
	var lost := ReturnTrouble.chance(ctx, road, _state(ctx), _tier("retreat"))
	assert_false(bool(lost["carrying"]), "a retreat brings nothing back")
	assert_eq(int(lost["chance"]), 35 + 20)


func test_notable_loot_is_the_debriefs_loot_worth_sixty_or_more() -> void:
	var job := {"visible_tags": ["undead"], "distance_days": 2, "road": "north_road"}
	var ctx := _ctx(job, [_member("a1")])
	var tier := _tier("clean_success", 2)
	var worth := 0
	for item_id: String in Loot.roll(ctx["quest"], tier, 1, _data, "3|loot:1"):
		worth += int(_data.item_def(item_id)["value"])
	assert_gt(worth, 0, "the rank and tier bring loot")
	assert_eq(ReturnTrouble.notable_loot(ctx, _state(ctx), tier), worth >= 60)
	_data.tuning = _data.tuning.with_overrides({"return.notable_loot_value": worth})
	assert_true(ReturnTrouble.notable_loot(ctx, _state(ctx), tier), "worth exactly the bar")
	var road := Roads.for_quest(ctx["quest"], _data)
	var got := ReturnTrouble.chance(ctx, road, _state(ctx), tier)
	assert_true(bool(got["carrying"]))
	assert_eq(int(got["chance"]), 35 + 20)
	_data.tuning = _data.tuning.with_overrides({"return.notable_loot_value": worth + 1})
	assert_false(ReturnTrouble.notable_loot(ctx, _state(ctx), tier), "worth a copper less than the bar")
	assert_false(ReturnTrouble.notable_loot(ctx, _state(ctx), _tier("clean_success", 0)), "no loot at all")
	assert_false(ReturnTrouble.notable_loot(ctx, _state(ctx, {"a1": Outcome.FATE_DEAD}), tier), "nobody left to carry it")


func test_stealth_takes_five_off_for_each_pooled_point() -> void:
	var quiet := [_member("a1"), _member("a2")]
	var sneaky := [_member("a1", {"field_skills": {"stealth": 2}}), _member("a2")]
	var ctx := _ctx(JOB, sneaky)
	var pools := FieldSkills.pools(ctx["members"], _data)
	assert_gt(int(pools["stealth"]), 0)
	assert_eq(FieldSkills.amount("encounters", pools, _data), -5.0 * int(pools["stealth"]))
	assert_eq(_chance(ctx, _tier("clean_success")), _chance(_ctx(JOB, quiet), _tier("clean_success")) - 5 * int(pools["stealth"]))


func test_stealth_counts_only_from_members_with_a_say() -> void:
	var ctx := _ctx(JOB, [_member("a1", {"field_skills": {"stealth": 3}}), _member("a2")])
	assert_eq(_chance(ctx, _tier("clean_success"), {"a1": Outcome.FATE_BADLY_HURT}), 35, "carried home, not sneaking")
	assert_eq(_chance(ctx, _tier("clean_success"), {"a1": Outcome.FATE_DEAD}), 35)


func test_the_chance_is_held_between_nothing_and_return_encounter_max() -> void:
	var ctx := _ctx(JOB, [_member("a1")])
	_data.tuning = _data.tuning.with_overrides({"return.encounter_base": 200})
	assert_eq(_chance(ctx, _tier("clean_success")), 90)
	_data.tuning = _data.tuning.with_overrides({"return.encounter_base": -100})
	assert_eq(_chance(ctx, _tier("clean_success")), 0)


# --- What follows (RET-3, RD-6) ----------------------------------------------------------------


func test_what_follows_comes_from_the_quests_own_tags_hidden_ones_too() -> void:
	var quest := Quest.from_def(H.quest("q1", {"visible_tags": ["negotiation"], "hidden_hazards": ["undead"],
		"distance_days": 2, "road": "north_road"}), _data, 1)
	var options := ReturnTrouble.candidates(quest, Roads.for_quest(quest, _data), false, _data)
	var tags: Array[String] = []
	for option: Dictionary in options:
		assert_eq(str(option["from"]), ReturnTrouble.FROM_QUEST)
		assert_false(str(option["line"]).is_empty())
		tags.append(str(option["tag"]))
	assert_eq(tags, ["heavy_combat", "negotiation", "undead"] as Array[String],
		"a negotiation can send men after the party, or someone to argue")


func test_a_road_above_the_job_adds_its_own_encounters() -> void:
	var fields := {"visible_tags": ["traps"], "distance_days": 2, "road": "barrow_road", "true_rank": "F", "claimed_rank": "F"}
	var quest := Quest.from_def(H.quest("q1", fields), _data, 1)
	var options := ReturnTrouble.candidates(quest, Roads.for_quest(quest, _data), false, _data)
	var from_road := options.filter(func(option: Dictionary) -> bool: return option["from"] == ReturnTrouble.FROM_ROAD)
	assert_eq(from_road.size(), 2, "the Barrow Road's undead and beasts")
	assert_eq(str(from_road[0]["tag"]), "undead")
	assert_eq(int(from_road[0]["weight"]), 3)
	assert_eq(str(from_road[0]["line"]), str(_data.return_trouble["road"]["undead"]))
	fields["true_rank"] = "D"
	quest = Quest.from_def(H.quest("q1", fields), _data, 1)
	options = ReturnTrouble.candidates(quest, Roads.for_quest(quest, _data), false, _data)
	assert_false(options.any(func(option: Dictionary) -> bool: return option["from"] == ReturnTrouble.FROM_ROAD),
		"a road no worse than the job keeps its own to itself")


func test_a_party_carrying_something_can_meet_bandits() -> void:
	var quest := Quest.from_def(H.quest("q1", JOB), _data, 1)
	var road := Roads.for_quest(quest, _data)
	assert_false(ReturnTrouble.candidates(quest, road, false, _data).any(
		func(option: Dictionary) -> bool: return option["from"] == ReturnTrouble.FROM_LOOT))
	var loot := ReturnTrouble.candidates(quest, road, true, _data).filter(
		func(option: Dictionary) -> bool: return option["from"] == ReturnTrouble.FROM_LOOT)
	assert_eq(loot.size(), 2)


func test_whether_and_what_are_drawn_from_the_partys_own_generator() -> void:
	var ctx := _ctx({"visible_tags": ["negotiation"], "distance_days": 2, "road": "north_road"}, [_member("a1")])
	var road := Roads.for_quest(ctx["quest"], _data)
	var followed := 0
	var tags := {}
	for party_id: int in range(200):
		ctx["party_id"] = party_id
		var state := _state(ctx)
		var got := ReturnTrouble.follow(ctx, road, state, _tier("clean_success"))
		assert_eq(int(got["chance"]), 35)
		assert_eq_deep(state["encounter"], got["encounter"])
		var again := ReturnTrouble.follow(ctx, road, _state(ctx), _tier("clean_success"))
		assert_eq_deep(again["encounter"], got["encounter"])
		if not (got["encounter"] as Dictionary).is_empty():
			followed += 1
			tags[str(got["encounter"]["tag"])] = true
			assert_eq(str(got["encounter"]["from"]), ReturnTrouble.FROM_QUEST)
	assert_between(followed, 50, 90, "about 35% of 200")
	assert_eq(tags.keys().size(), 2, "both of what a negotiation can send")


func test_the_forced_hook_decides_whether_and_the_draw_still_decides_what() -> void:
	var ctx := _ctx(JOB, [_member("a1")], {"encounter": true})
	var road := Roads.for_quest(ctx["quest"], _data)
	var got := ReturnTrouble.follow(ctx, road, _state(ctx), _tier("triumph"))
	assert_eq(str(got["encounter"]["tag"]), "heavy_combat")
	assert_eq(str(got["encounter"]["line"]), str(_data.return_trouble["quest_tags"]["heavy_combat"][0]["line"]))
	ctx["layer_rolls"] = {"encounter": false}
	_data.tuning = _data.tuning.with_overrides({"return.encounter_base": 200})
	assert_true((ReturnTrouble.follow(ctx, road, _state(ctx), _tier("triumph"))["encounter"] as Dictionary).is_empty())


# --- Met as a hidden hazard of the road home (RET-4) -------------------------------------------


func test_what_follows_is_one_more_hidden_hazard_of_the_road_home_only() -> void:
	var quest := Quest.from_def(H.quest("q1", {"visible_tags": ["heavy_combat"], "distance_days": 2,
		"road_hazards": [{"tag": "beasts", "layer": "return"}]}), _data, 1)
	var so_far := {"encounter": {"tag": "beasts", "from": ReturnTrouble.FROM_QUEST, "line": "Teeth."}}
	assert_eq(LayerFit.hazards_of(LayerFit.RETURN, quest, so_far), ["beasts", "beasts"] as Array[String],
		"the road's own beasts, and the ones that followed")
	assert_eq(LayerFit.hazards_of(LayerFit.RETURN, quest), ["beasts"] as Array[String])
	assert_eq(LayerFit.hazards_of(LayerFit.TRAVEL, quest, so_far), [] as Array[String])
	assert_eq(LayerFit.hazards_of(LayerFit.MAIN, quest, so_far), [] as Array[String])


func test_an_encounter_unseen_costs_the_road_home_as_a_hidden_hazard() -> void:
	_no_notable_loot()
	var members := [_member("a1"), _member("a2")]
	var calm := Resolver.resolve(_ctx(JOB, members, {"travel": 5, "main": 5, "return": 5, "encounter": false,
		"discover": {"return": false}}))
	var followed := Resolver.resolve(_ctx(JOB, members, {"travel": 5, "main": 5, "return": 5, "encounter": true,
		"discover": {"return": false}}))
	var home := _layer(followed, LayerFit.RETURN)
	assert_eq(str(home["encounter"]["tag"]), "heavy_combat")
	assert_eq(str(home["encounter"]["from"]), ReturnTrouble.FROM_QUEST)
	assert_eq(int(home["encounter_chance"]),
		35 + int(ReturnTrouble.tier_term(str(_layer(followed, LayerFit.MAIN)["tier"]["id"]), _data.tuning)))
	assert_eq((home["hazards"] as Array).size(), 1)
	var met: Dictionary = home["hazards"][0]
	assert_eq(str(met["tag"]), "heavy_combat")
	assert_false(bool(met["discovered"]))
	assert_true(bool(met["covered"]), "Fighters cover heavy combat")
	assert_eq(float(home["fit"]["surprise"]), float(met["term"]))
	assert_lt(float(met["term"]), 0.0)
	var calm_home := _layer(calm, LayerFit.RETURN)
	assert_true((calm_home["encounter"] as Dictionary).is_empty())
	assert_eq(int(home["fit"]["fit"]), int(calm_home["fit"]["fit"]) + SimMath.round_half_up(float(met["term"])))


func test_an_encounter_seen_and_not_covered_can_be_turned_back_from() -> void:
	_no_notable_loot()
	var job := {"visible_tags": ["undead"], "distance_days": 2, "road": "north_road"}
	var members := [_member("a1"), _member("a2")]
	var result := Resolver.resolve(_ctx(job, members, {"travel": 5, "main": 5, "return": 100, "encounter": true,
		"discover": {"return": true}, "push": {"return": false}}))
	var home := _layer(result, LayerFit.RETURN)
	assert_eq(str(home["encounter"]["tag"]), "undead")
	var met: Dictionary = home["hazards"][0]
	assert_true(bool(met["discovered"]))
	assert_false(bool(met["covered"]), "no Fighter covers undead")
	assert_eq(str(met["choice"]), Hazards.TURNED_BACK)
	assert_eq(str(home["tier"]["harm"]), "none", "the long way round, nobody hurt")
	assert_true(bool(result["tier"]["completed"]), "the work stands")


func test_an_encounter_seen_and_not_covered_can_be_pushed_past() -> void:
	_no_notable_loot()
	var job := {"visible_tags": ["undead"], "distance_days": 2, "road": "north_road"}
	var result := Resolver.resolve(_ctx(job, [_member("a1"), _member("a2")], {"travel": 5, "main": 5, "return": 5,
		"encounter": true, "discover": {"return": true}, "push": {"return": true}}))
	var met: Dictionary = _layer(result, LayerFit.RETURN)["hazards"][0]
	assert_eq(str(met["choice"]), Hazards.PUSHED_ON)
	assert_eq(float(met["term"]), _data.tuning.get_float("hazard.pushed_on"))


func test_the_debrief_tells_what_followed_the_party_home() -> void:
	var party := Party.new()
	var talk := DebriefTalk.new(_data, party, Quest.new(), [], null)
	party.layers.assign([{"layer": LayerFit.TRAVEL, "encounter": {}}, {"layer": LayerFit.RETURN, "encounter": {}}])
	assert_true(talk.pred_followed_home(false))
	assert_eq(talk.lookup_encounter_line(), "")
	party.layers[1]["encounter"] = {"tag": "undead", "from": ReturnTrouble.FROM_QUEST, "line": "Something followed us out."}
	assert_true(talk.pred_followed_home(true))
	assert_eq(talk.lookup_encounter_line(), "Something followed us out.")


# --- When nothing can follow (RET-1) -----------------------------------------------------------


func test_nothing_follows_a_party_that_never_reached_the_work() -> void:
	var result := Resolver.resolve(_ctx(JOB, [_member("a1")], {"travel": 100, "encounter": true}))
	assert_false(bool(result["reached_work"]))
	assert_true(_layer(result, LayerFit.RETURN).is_empty(), "no road home walked")


func test_nothing_follows_a_party_with_nobody_coming_home() -> void:
	var overrides := {}
	for index: int in range(_data.tuning.tiers().size()):
		overrides["tiers.%d.returns" % index] = false
	_data.tuning = _data.tuning.with_overrides(overrides)
	var result := Resolver.resolve(_ctx(JOB, [_member("a1")], {"travel": 5, "main": 5, "encounter": true}))
	assert_false(bool(result["tier"]["returns"]), "however the work went, nobody comes home")
	assert_true(_layer(result, LayerFit.RETURN).is_empty())


func test_nothing_follows_with_the_switch_off_or_on_a_job_with_no_road() -> void:
	_data.tuning = _data.tuning.with_overrides({"resolution.return": false})
	var result := Resolver.resolve(_ctx(JOB, [_member("a1")], {"travel": 5, "main": 5, "return": 5, "encounter": true}))
	var home := _layer(result, LayerFit.RETURN)
	assert_true((home["encounter"] as Dictionary).is_empty())
	assert_false(home.has("encounter_chance"))
	assert_true((home["hazards"] as Array).is_empty())
	_data.tuning = _data.tuning.with_overrides({"resolution.return": true, "resolution.hazards": false})
	assert_false(ReturnTrouble.on(_data.tuning), "what follows is a hidden hazard: it needs Q4's switch")
	_data.tuning = _data.tuning.with_overrides({"resolution.hazards": true})
	var here := Resolver.resolve(_ctx({"visible_tags": ["heavy_combat"], "distance_days": 0}, [_member("a1")],
		{"main": 5, "encounter": true}))
	assert_true(_layer(here, LayerFit.RETURN).is_empty(), "no road, no road home")


# --- The table -----------------------------------------------------------------------------------


func test_the_table_is_valid_and_its_problems_are_named() -> void:
	assert_eq_deep(ReturnTrouble.validate(_data), [])
	var table: Dictionary = _data.return_trouble.duplicate(true)
	table["quest_tags"]["dragons"] = [{"tag": "beasts", "weight": 1, "line": "Big."}]
	table["quest_tags"]["beasts"] = [{"tag": "beasts", "weight": 0, "line": ""}]
	(table["road"] as Dictionary).erase("undead")
	table["carrying"] = []
	table["weather"] = {}
	_data.return_trouble = table
	_data.tuning = _data.tuning.with_overrides({"return.encounter_by_tier": {"heroic": 5}})
	var problems := ReturnTrouble.validate(_data)
	for words: String in ["unknown tag dragons", "beasts needs a weight above 0", "beasts has no line",
			"has no line for it", "carrying must be a list", "unknown field, weather", "names heroic"]:
		assert_true(problems.any(func(p: String) -> bool: return p.contains(words)), words + ": " + str(problems))
