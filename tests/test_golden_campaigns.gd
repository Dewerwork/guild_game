extends GutTest
## The golden master: whole campaigns, every feature on, must end exactly as
## recorded in tests/fixtures/golden_campaigns.json. A refactor changes how the
## code is arranged, never what the game does, so it must leave this passing.
##
## If a change to what the game does is intended (a rule, the content, the
## random player), record again with tools/record_golden.gd and say so in the
## commit. Never record again to make a refactor pass.
##
## It checks the results, not determinism: that every action replays exactly,
## every feature on, is test_interview.gd's random-months test.

const Golden := preload("res://tools/golden.gd")

## Each recorded campaign, played once for the whole script: {"recorded", "sim"}.
var _played: Array[Dictionary] = []


func before_all() -> void:
	var doc: Dictionary = GameData.read_json(Golden.FIXTURE)
	for recorded: Dictionary in doc.get("campaigns", []):
		_played.append({"recorded": recorded, "sim": Golden.play(recorded)})


func test_the_fixture_holds_every_campaign_with_the_same_settings() -> void:
	var doc: Dictionary = GameData.read_json(Golden.FIXTURE)
	# Through JSON both ways, so a whole number reads the same from the file.
	var settings: Variant = JSON.parse_string(JSON.stringify(Golden.SETTINGS))
	assert_eq(JSON.stringify(doc.get("settings", {}), "", true), JSON.stringify(settings, "", true),
		"tools/golden.gd's settings changed: record again with tools/record_golden.gd")
	assert_eq(_played.size(), Golden.CAMPAIGNS.size(), "one recording for each campaign in tools/golden.gd")


func test_every_campaign_ends_exactly_as_recorded() -> void:
	for played: Dictionary in _played:
		var recorded: Dictionary = played["recorded"]
		var sim: Simulation = played["sim"]
		var now := Golden.digests(sim)
		var was: Dictionary = recorded["digests"]
		var changed: Array[String] = []
		for key: String in was:
			if str(now.get(key, "")) != str(was[key]):
				changed.append(key)
		for key: String in now:
			if not was.has(key):
				changed.append(key)
		assert_eq(changed, [] as Array[String],
			"Seeds %d/%d ended differently in: %s. Recorded %s, now %s. A refactor must not change this; if the change is intended, record again with tools/record_golden.gd." % [
				int(recorded["sim_seed"]), int(recorded["player_seed"]), ", ".join(changed),
				JSON.stringify(recorded["headline"]), JSON.stringify(JSON.parse_string(JSON.stringify(Golden.headline(sim))))])


func test_the_campaigns_use_every_room() -> void:
	var runs := {}
	var yard_lines := 0
	for played: Dictionary in _played:
		var headline := Golden.headline(played["sim"])
		yard_lines += int(headline["yard_log_lines"])
		for kind: String in headline["runs"]:
			runs[kind] = int(runs.get(kind, 0)) + int(headline["runs"][kind])
	for kind: String in Golden.RUN_KINDS:
		assert_gt(int(runs.get(kind, 0)), 0, "no campaign ran a %s, so the golden master cannot guard it" % kind)
	assert_gt(yard_lines, 0, "no campaign trained anyone, so the golden master cannot guard training")
