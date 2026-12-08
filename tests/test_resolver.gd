extends GutTest
## Resolver (quest resolution brief, Q1): resolution moved out of
## Simulation._resolve_party with no change in play. The fixed cases in
## tests/resolver_cases.gd were recorded on the code before the move; every
## one must still come out the same, and the cases must reach every tier and
## every rule resolution applies.

const H := preload("res://tests/helpers.gd")
const Cases := preload("res://tests/resolver_cases.gd")
const FIXTURE := "res://tests/fixtures/resolver_cases.json"

var _recorded: Dictionary = {}


func before_all() -> void:
	_recorded = (GameData.read_json(FIXTURE) as Dictionary)["groups"]


func _group(group_name: String) -> Dictionary:
	for group: Dictionary in Cases.GROUPS:
		if group["name"] == group_name:
			return group
	return {}


## Every line of a group against the recording, naming the first few that differ.
func _check_group(group_name: String) -> void:
	var group := _group(group_name)
	var now := Cases.lines(group)
	var then: Array = _recorded[group_name]
	assert_eq(now.size(), then.size(), "%s: how many cases" % group_name)
	var differ: Array[String] = []
	for i: int in range(mini(now.size(), then.size())):
		if now[i] != str(then[i]):
			differ.append("case %d %s\n  was: %s\n  now: %s" % [i, JSON.stringify(Cases.case_of(group, i)), then[i], now[i]])
	assert_true(differ.is_empty(), "%s: %d cases differ. First:\n%s" % [group_name, differ.size(),
		"\n".join(differ.slice(0, 3))])


func _all_lines() -> Array[String]:
	var out: Array[String] = []
	for group_name: String in _recorded:
		for line: Variant in _recorded[group_name]:
			out.append(str(line))
	return out


func _field(line: String, key: String) -> String:
	var start := line.find(" %s=" % key) + key.length() + 2
	if line.begins_with("%s=" % key):
		start = key.length() + 1
	return line.substr(start, line.find(" ", start) - start)


# --- Nothing moved ---------------------------------------------------------------


func test_a_plain_campaign_resolves_as_it_did_before_the_move() -> void:
	_check_group("plain_7")
	_check_group("plain_8")


func test_the_tutorial_week_resolves_as_it_did_before_the_move() -> void:
	_check_group("tutorial")


func test_pressing_on_resolves_as_it_did_before_the_move() -> void:
	_check_group("pressing_on")


# --- The cases reach everything ---------------------------------------------------


func test_the_cases_reach_every_tier() -> void:
	var seen := {}
	for line: String in _all_lines():
		seen[_field(line, "tier").get_slice("/", 0)] = true
	for tier: Dictionary in H.brief_tuning().tiers():
		assert_true(seen.has(tier["id"]), "no case reaches %s" % tier["id"])


func test_the_cases_reach_talents_soak_pressing_on_and_deaths() -> void:
	var spared := 0
	var lives := 0
	var soaked := 0
	var pressed := 0
	var dead := 0
	var lost := 0
	for line: String in _all_lines():
		var who := _field(line, "spared")
		spared += 1 if not who.is_empty() else 0
		lives += 1 if who.contains("!") else 0
		soaked += 1 if _field(line, "soaked") != "0" else 0
		pressed += 1 if not _field(line, "pressed").is_empty() else 0
		dead += 1 if line.contains(":dead") else 0
		lost += 1 if _field(line, "returns") == "no" else 0
	assert_gt(spared, 0, "a talent spared someone harm")
	assert_gt(lives, 0, "a talent saved a life")
	assert_gt(soaked, 0, "kit soaked harm")
	assert_gt(pressed, 0, "someone pressed on from a Retreat")
	assert_gt(dead, 0, "someone died")
	assert_gt(lost, 0, "a party did not come home")


func test_the_cases_reach_a_trip_penalty() -> void:
	# Hob's knees: on a three-day trip, he comes home hurt when nothing worse happened.
	var group := _group("plain_7")
	var data := H.content_data()
	var found := false
	for i: int in range(int(group["cases"])):
		var spec := Cases.case_of(group, i)
		if not (spec["members"] as Array).has("hob_garrity"):
			continue
		if int(data.quest_def(str(spec["quest"]))["distance_days"]) < 3:
			continue
		var line := str(_recorded["plain_7"][i])
		if _field(line, "tier").ends_with("/none"):
			assert_string_contains(line, "hob_garrity:hurt")
			found = true
	assert_true(found, "a case sends Hob three days out on a job that hurts nobody")


func test_the_tutorial_week_kills_nobody_in_any_case() -> void:
	for line: Variant in _recorded["tutorial"]:
		assert_false(str(line).contains(":dead"), str(line))
		assert_eq(_field(str(line), "returns"), "yes", str(line))


# --- The resolver itself -------------------------------------------------------------


func test_dispatch_gives_what_the_resolver_gives_for_the_same_context() -> void:
	var sim := Simulation.new(H.content_data(), 11)
	var people := Cases.make_roster(sim)
	var members: Array[Adventurer] = [people["maren_voss"], people["dunmore_pike"]]
	var quest := Quest.from_def(sim.data.quest_def("q029"), sim.data, 1)
	var kit: Array[String] = ["guild_shield"]
	var ctx := sim._resolve_context(quest, members, kit, Talents.combine(members, sim.data), sim._next_party_id)
	ctx["main_roll"] = 90
	var twin := RandomNumberGenerator.new()
	twin.seed = sim.rng.seed
	twin.state = sim.rng.state
	ctx["rng"] = twin
	var result := Resolver.resolve(ctx)

	sim.forced_rolls.append(90)
	var party := sim._resolve_party(quest, members, kit)
	assert_eq_deep(party.fit, result["fit"])
	assert_eq(party.roll, 90)
	assert_eq(party.margin, int(result["margin"]))
	assert_eq_deep(party.tier, result["tier"])
	assert_eq_deep(party.fates, result["fates"])
	assert_eq(party.work_days, int(result["work_days"]))
	assert_eq(party.returns, bool(result["returns"]))
	assert_eq(party.return_day, int(result["return_day"]))
	assert_eq(party.expected_return_day, int(result["expected_return_day"]))
	assert_eq_deep(party.spared, result["spared"])
	assert_eq(party.soaked, int(result["soaked"]))
	assert_eq(party.pressed_on_by, str(result["pressed_on_by"]))


func test_the_fit_preview_is_the_resolvers_fit() -> void:
	var sim := H.quiet_sim({"visible_tags": ["undead"]}, [H.adventurer("a1", "Cleric", "D"), H.adventurer("a2", "Fighter", "E")])
	var blade := H.stock(sim, "silvered_blade")
	var members: Array[Adventurer] = [sim.find_adventurer("a1"), sim.find_adventurer("a2")]
	var quest: Quest = sim.quests["q1"]
	var expected := Resolver.fit({"quest": quest, "members": members, "kit": ["silvered_blade"],
		"extras": sim._fit_extras(members, quest, Talents.combine(members, sim.data)), "data": sim.data})
	assert_eq_deep(sim.debug_fit_preview("q1", ["a1", "a2"], [blade]), expected)
	assert_gt(float(expected["armoury"]), 0.0, "the blade counts")


func test_the_resolver_needs_no_simulation() -> void:
	var data := H.content_data()
	var members: Array[Adventurer] = []
	for member_id: String in ["hob_garrity", "tamsin_ferrow"]:
		members.append(Adventurer.from_def(data.adventurer_def(member_id), data))
	var quest := Quest.from_def(data.quest_def("q024"), data, 1)
	var talents := Talents.combine(members, data)
	var outcomes: Array[Dictionary] = []
	for i: int in range(2):
		var rng := RandomNumberGenerator.new()
		rng.seed = 42
		outcomes.append(Resolver.resolve({
			"quest": quest, "members": members, "kit": [], "talents": talents,
			"extras": Resolver.party_extras(members, quest, talents, data),
			"day": 1, "seed": 42, "party_id": 1, "main_roll": 70, "rng": rng, "onboarding": null, "data": data,
		}))
	assert_eq_deep(outcomes[0], outcomes[1])
	assert_eq(int(outcomes[0]["expected_return_day"]), 1 + 2 * quest.distance_days + quest.work_days)
	assert_eq_deep((outcomes[0]["fates"] as Dictionary).keys(), ["hob_garrity", "tamsin_ferrow"])
