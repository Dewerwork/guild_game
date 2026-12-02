extends GutTest
## The golden master: whole campaigns, every feature on, must play out exactly
## as recorded in tests/fixtures/golden_campaigns.json. A refactor changes how
## the code is arranged, never what the game does, so it must leave this
## passing.
##
## Two checks (see tools/golden.gd): the final snapshot, part by part, and the
## trace, day by day: every action's result and the view at each day's end.
## Restructuring how the simulation stores its state changes the first but
## never the second. If only the snapshot's layout changed, record again in
## the same commit as the change and say so.
##
## If a change to what the game does is intended (a rule, the content, the
## random player), record again with tools/record_golden.gd and say so in the
## commit. Never record again to make a refactor pass. The full year at scale
## is checked by tests_slow/test_golden_year_at_scale.gd.

const Golden := preload("res://tools/golden.gd")

## Each recorded campaign, played and replayed once for the whole script:
## {"recorded", "sim", "trace"}.
var _played: Array[Dictionary] = []


func before_all() -> void:
	var doc: Dictionary = GameData.read_json(Golden.FIXTURE)
	for recorded: Dictionary in doc.get("campaigns", []):
		var sim := Golden.play(recorded)
		_played.append({"recorded": recorded, "sim": sim, "trace": Golden.trace(recorded, sim.action_log)})


func test_the_fixture_holds_every_campaign_with_the_same_settings() -> void:
	var doc: Dictionary = GameData.read_json(Golden.FIXTURE)
	assert_eq(JSON.stringify(doc.get("settings", {}), "", true), Golden.as_recorded(Golden.settings_for(false)),
		"tools/golden.gd's settings changed: record again with tools/record_golden.gd")
	assert_eq(_played.size(), Golden.CAMPAIGNS.size(), "one recording for each campaign in tools/golden.gd")


func test_every_campaign_ends_exactly_as_recorded() -> void:
	for played: Dictionary in _played:
		var recorded: Dictionary = played["recorded"]
		var changed := Golden.changed_parts(recorded["digests"], Golden.digests(played["sim"]))
		assert_eq(changed, [] as Array[String],
			"Seeds %d/%d ended differently in: %s. Recorded %s, now %s. A refactor must not change this; if only the snapshot's layout changed, or the change is intended, record again with tools/record_golden.gd." % [
				int(recorded["sim_seed"]), int(recorded["player_seed"]), ", ".join(changed),
				JSON.stringify(recorded["headline"]), Golden.as_recorded(Golden.headline(played["sim"]))])


func test_every_day_plays_and_shows_the_same() -> void:
	for played: Dictionary in _played:
		var recorded: Dictionary = played["recorded"]
		var day := Golden.first_different_day(recorded.get("trace", []), played["trace"]["days"])
		assert_eq(day, 0,
			"Seeds %d/%d went differently from day %d: an action's result, or the view at the day's end, changed. A refactor must not change this; if the change is intended, record again with tools/record_golden.gd." % [
				int(recorded["sim_seed"]), int(recorded["player_seed"]), day])


func test_a_replay_of_each_campaign_ends_as_the_play_did() -> void:
	for played: Dictionary in _played:
		var recorded: Dictionary = played["recorded"]
		var changed := Golden.changed_parts(Golden.digests(played["sim"]), played["trace"]["digests"])
		assert_eq(changed, [] as Array[String], "Seeds %d/%d: replaying the action log ended differently in: %s" % [
			int(recorded["sim_seed"]), int(recorded["player_seed"]), ", ".join(changed)])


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
