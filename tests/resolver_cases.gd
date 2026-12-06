extends RefCounted
## The fixed cases tests/test_resolver.gd replays: parties from the cast and
## the starting six, quests of every distance, kit that helps and soaks, rolls
## from 1 to 100, tired members, and the tutorial week's rails. Together they
## reach every tier, a talent sparing someone, soak, pressing on and a trip
## penalty. tests/fixtures/resolver_cases.json holds what the resolver gave
## for each, recorded before it moved out of Simulation (quest resolution
## brief, Q1), so the move is proved to change nothing.
##
## Not a test script itself (no "test_" prefix). Record again only on purpose,
## when a rule meant to change resolution does:
##   godot --headless -s tools/record_resolver_cases.gd --path .

const H := preload("res://tests/helpers.gd")
const O := preload("res://tests/onboarding_helpers.gd")

const PARTIES := [
	["maren_voss", "dunmore_pike"],
	["hob_garrity", "tamsin_ferrow"],
	["a01"],
	["edda_quill", "nessa_pryce", "linna_kesh"],
	["bram_oxley", "hal_dray", "ivo_kesh", "corvin_ashby"],
	["isaura_vell", "a03", "a05"],
]
const QUESTS := ["q004", "q010", "q014", "q019", "q024", "q029", "q032", "q036", "q040", "q044", "q047", "q048"]
const TUTORIAL_QUESTS := ["ob_t08", "ob_t09", "q026"]
const KITS := [[], ["surgeons_kit"], ["healing_draught", "silvered_blade"], ["guild_shield", "holy_water"]]
const ROLLS := [1, 20, 40, 55, 70, 85, 100]
## Fatigue that leaves someone worn out, so they weigh more as the one hurt.
const TIRED := 65
## The groups of cases: a plain campaign on two seeds, the tutorial week, and
## a campaign where courage presses a party on from a Retreat.
const GROUPS := [
	{"name": "plain_7", "seed": 7, "tutorial": false, "cases": 160},
	{"name": "plain_8", "seed": 8, "tutorial": false, "cases": 160},
	{"name": "tutorial", "seed": 1234, "tutorial": true, "cases": 42},
	# The tests' tuning leaves courage out of pressing on; this group puts it back.
	{"name": "pressing_on", "seed": 9, "tutorial": false, "cases": 84,
		"overrides": {"temperament.press_on_percent_per_point": 2}},
]


## The simulation a group's cases run in.
static func sim_for(group: Dictionary) -> Simulation:
	var overrides: Dictionary = group.get("overrides", {})
	if bool(group["tutorial"]):
		return O.tutorial(int(group["seed"]), overrides)
	return Simulation.new(H.content_data(overrides), int(group["seed"]))


## Case number i of a group: {"quest": id, "members": [ids], "kit": [item ids],
## "roll": int, "tired": bool}.
static func case_of(group: Dictionary, i: int) -> Dictionary:
	var quests: Array = TUTORIAL_QUESTS if bool(group["tutorial"]) else QUESTS
	return {
		"quest": quests[i % quests.size()],
		"members": PARTIES[(floori(float(i) / quests.size()) + i) % PARTIES.size()],
		"kit": KITS[floori(i / 5.0) % KITS.size()],
		"roll": ROLLS[(i * 3) % ROLLS.size()],
		"tired": i % 2 == 1,
	}


## The adventurers of a group, made once from their sheets. Resolution reads
## them and never changes them, so every case can share them.
static func make_roster(sim: Simulation) -> Dictionary:
	var out := {}
	for party: Array in PARTIES:
		for member_id: String in party:
			if not out.has(member_id):
				out[member_id] = Adventurer.from_def(sim.data.adventurer_def(member_id), sim.data)
	return out


## The quests of a group, made once.
static func quests_of(sim: Simulation, group: Dictionary) -> Dictionary:
	var out := {}
	for quest_id: String in (TUTORIAL_QUESTS if bool(group["tutorial"]) else QUESTS):
		out[quest_id] = Quest.from_def(sim.data.quest_def(quest_id), sim.data, sim.calendar.day)
	return out


## Resolves one case through Simulation._resolve_party, as dispatch does.
static func resolve(sim: Simulation, people: Dictionary, quests: Dictionary, spec: Dictionary) -> Party:
	var members: Array[Adventurer] = []
	for member_id: String in spec["members"]:
		var adventurer: Adventurer = people[member_id]
		adventurer.fatigue = 0
		members.append(adventurer)
	if bool(spec["tired"]):
		members[0].fatigue = TIRED
	var kit: Array[String] = []
	kit.assign(spec["kit"])
	sim.forced_rolls.append(int(spec["roll"]))
	return sim._resolve_party(quests[spec["quest"]], members, kit)


## One line for a resolved party: the parts worth reading, then a hash of the
## whole outcome (every fit term, the tier, fates, days and talents' work).
static func line(party: Party) -> String:
	var fates: Array[String] = []
	for member_id: String in party.member_ids:
		fates.append("%s:%s" % [member_id, party.fates[member_id]])
	var spared: Array[String] = []
	for entry: Dictionary in party.spared:
		spared.append("%s>%s%s" % [entry["holder"], entry["spared"], "!" if entry["life"] else ""])
	var whole := {
		"fit": party.fit, "roll": party.roll, "margin": party.margin, "tier": party.tier,
		"fates": party.fates, "work_days": party.work_days, "returns": party.returns,
		"return_day": party.return_day, "expected_return_day": party.expected_return_day,
		"spared": party.spared, "soaked": party.soaked, "pressed_on_by": party.pressed_on_by,
	}
	return "fit=%d margin=%d tier=%s/%s work=%d fates=%s spared=%s soaked=%d pressed=%s returns=%s back=%d expected=%d #%s" % [
		int(party.fit["fit"]), party.margin, str(party.tier["id"]), str(party.tier["harm"]), party.work_days,
		",".join(fates), ",".join(spared), party.soaked, party.pressed_on_by, "yes" if party.returns else "no",
		party.return_day, party.expected_return_day, JSON.stringify(whole, "", true, true).sha256_text().left(16)]


## Every line of a group, in order.
static func lines(group: Dictionary) -> Array[String]:
	var sim := sim_for(group)
	var people := make_roster(sim)
	var quests := quests_of(sim, group)
	var out: Array[String] = []
	for i: int in range(int(group["cases"])):
		out.append(line(resolve(sim, people, quests, case_of(group, i))))
	return out
