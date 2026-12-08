extends GutTest
## The golden master at version 1's scale: a full year of 12 months with about
## 100 people (tools/scale_world.gd), every feature on, must play out exactly as
## recorded in tests/fixtures/golden_year_at_scale.json. It guards what only
## shows over a long campaign or a crowded hall: the examiner's visits, the
## wards running dry, a year of memories and relationships.
##
## It takes minutes, so it is not in the everyday suite. Run it before merging
## anything that restructures the simulation, from the project folder:
##
##   godot --headless -d -s addons/gut/gut_cmdln.gd --path . -gconfig=res://.gutconfig_slow.json
##
## The checks and the rules for recording again are the everyday golden
## master's (tests/test_golden_campaigns.gd); record this one with
## tools/record_golden.gd -- --scale.

const Golden := preload("res://tools/golden.gd")

## Each recorded campaign, played and replayed once: {"recorded", "sim", "trace"}.
var _played: Array[Dictionary] = []


func before_all() -> void:
	var doc: Dictionary = GameData.read_json(Golden.SCALE_FIXTURE)
	for recorded: Dictionary in doc.get("campaigns", []):
		var sim := Golden.play(recorded)
		_played.append({"recorded": recorded, "sim": sim, "trace": Golden.trace(recorded, sim.action_log)})


func test_the_fixture_holds_the_year_with_the_same_settings() -> void:
	var doc: Dictionary = GameData.read_json(Golden.SCALE_FIXTURE)
	assert_eq(JSON.stringify(doc.get("settings", {}), "", true), Golden.as_recorded(Golden.settings_for(true)),
		"the settings changed: record again with tools/record_golden.gd -- --scale")
	assert_eq(_played.size(), Golden.SCALE_CAMPAIGNS.size())
	# The world starts with PEOPLE; someone else's dead may walk back in (R8).
	for played: Dictionary in _played:
		assert_true((played["sim"] as Simulation).adventurers.size() >= Golden.ScaleWorld.PEOPLE, "played at scale")


func test_the_year_ends_exactly_as_recorded() -> void:
	for played: Dictionary in _played:
		var recorded: Dictionary = played["recorded"]
		var changed := Golden.changed_parts(recorded["digests"], Golden.digests(played["sim"]))
		assert_eq(changed, [] as Array[String], "The year at scale ended differently in: %s. Recorded %s, now %s." % [
			", ".join(changed), JSON.stringify(recorded["headline"]), Golden.as_recorded(Golden.headline(played["sim"]))])


func test_every_day_of_the_year_plays_and_shows_the_same() -> void:
	for played: Dictionary in _played:
		var day := Golden.first_different_day((played["recorded"] as Dictionary).get("trace", []), played["trace"]["days"])
		assert_eq(day, 0, "The year at scale went differently from day %d." % day)


func test_a_replay_of_the_year_ends_as_the_play_did() -> void:
	for played: Dictionary in _played:
		var changed := Golden.changed_parts(Golden.digests(played["sim"]), played["trace"]["digests"])
		assert_eq(changed, [] as Array[String], "Replaying the year ended differently in: %s" % ", ".join(changed))


func test_the_year_uses_every_room() -> void:
	for played: Dictionary in _played:
		var headline := Golden.headline(played["sim"])
		for kind: String in Golden.RUN_KINDS:
			assert_gt(int((headline["runs"] as Dictionary).get(kind, 0)), 0, "the year ran no %s" % kind)
		assert_gt(int(headline["yard_log_lines"]), 0, "the year trained nobody")


## Saved and loaded six times across the year (at the end of a day, and at
## whatever action falls a quarter of the way into the next), the year still
## ends as it did played straight through.
func test_the_year_survives_being_saved_and_loaded() -> void:
	for played: Dictionary in _played:
		var recorded: Dictionary = played["recorded"]
		var actions: Array = (played["sim"] as Simulation).action_log
		var stops := {}
		for part: int in [1, 2, 3]:
			var at := actions.size() * part / 4
			while str(actions[at]["action"]) != "end_day":
				at += 1
			stops[at] = true
			stops[at + 40] = true
		var sim := Simulation.new(Golden.data_for(recorded), int(recorded["sim_seed"]))
		for i: int in range(actions.size()):
			sim.apply_action(actions[i])
			if stops.has(i):
				sim = Simulation.from_save(Golden.data_for(recorded), bytes_to_var(var_to_bytes(sim.snapshot())))
		var changed := Golden.changed_parts(Golden.digests(played["sim"]), Golden.digests(sim))
		assert_eq(changed, [] as Array[String], "After saving and loading, the year ended differently in: %s" % ", ".join(changed))
