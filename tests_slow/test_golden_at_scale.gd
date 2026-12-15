extends GutTest
## The golden master at version 1's scale: the first two months of a year
## with about 100 people (tools/scale_world.gd), every feature on, must play
## out exactly as recorded in tests/fixtures/golden_at_scale.json. It guards
## what only shows in a crowded guild: a hundred people's relationships,
## memories and news, and a party marked dead that comes home with its dead.
##
## It takes minutes, so it is not in the everyday suite. Run it before merging
## a refactor, from the project folder:
##
##   godot --headless -s tools/run_tests.gd --path . -- --module=slow
##
## The checks and the rules for recording again are the everyday golden
## master's (tests/test_golden_campaigns.gd); record this one with
## tools/record_golden.gd -- --scale. Until 15 December 2026 it played the
## whole year (README, "The slow test").

const Golden := preload("res://tools/golden.gd")

## Each recorded campaign, played and replayed once: {"recorded", "sim", "trace"}.
var _played: Array[Dictionary] = []


func before_all() -> void:
	var doc: Dictionary = GameData.read_json(Golden.SCALE_FIXTURE)
	for recorded: Dictionary in doc.get("campaigns", []):
		var sim := Golden.play(recorded)
		_played.append({"recorded": recorded, "sim": sim, "trace": Golden.trace(recorded, sim.action_log)})


func test_the_fixture_holds_the_campaign_with_the_same_settings() -> void:
	var doc: Dictionary = GameData.read_json(Golden.SCALE_FIXTURE)
	assert_eq(JSON.stringify(doc.get("settings", {}), "", true), Golden.as_recorded(Golden.settings_for(true)),
		"the settings changed: record again with tools/record_golden.gd -- --scale")
	assert_eq(_played.size(), Golden.SCALE_CAMPAIGNS.size())
	# The world starts with PEOPLE; someone else's dead may walk back in (R8).
	for played: Dictionary in _played:
		assert_true((played["sim"] as Simulation).adventurers.size() >= Golden.ScaleWorld.PEOPLE, "played at scale")


func test_the_campaign_ends_exactly_as_recorded() -> void:
	for played: Dictionary in _played:
		var recorded: Dictionary = played["recorded"]
		var changed := Golden.changed_parts(recorded["digests"], Golden.digests(played["sim"]))
		assert_eq(changed, [] as Array[String], "The campaign at scale ended differently in: %s. Recorded %s, now %s." % [
			", ".join(changed), JSON.stringify(recorded["headline"]), Golden.as_recorded(Golden.headline(played["sim"]))])


func test_every_day_of_the_campaign_plays_and_shows_the_same() -> void:
	for played: Dictionary in _played:
		var day := Golden.first_different_day((played["recorded"] as Dictionary).get("trace", []), played["trace"]["days"])
		assert_eq(day, 0, "The campaign at scale went differently from day %d." % day)


func test_a_replay_of_the_campaign_ends_as_the_play_did() -> void:
	for played: Dictionary in _played:
		var changed := Golden.changed_parts(Golden.digests(played["sim"]), played["trace"]["digests"])
		assert_eq(changed, [] as Array[String], "Replaying the campaign at scale ended differently in: %s" % ", ".join(changed))


func test_the_campaign_uses_every_room() -> void:
	for played: Dictionary in _played:
		var headline := Golden.headline(played["sim"])
		for kind: String in Golden.RUN_KINDS:
			assert_gt(int((headline["runs"] as Dictionary).get(kind, 0)), 0, "the campaign at scale ran no %s" % kind)
		assert_gt(int(headline["yard_log_lines"]), 0, "the campaign at scale trained nobody")


## Saved and loaded six times across the campaign (at a day's end a quarter,
## half and three quarters of the way through, and forty actions after each),
## it still ends as it did played straight through.
func test_the_campaign_survives_being_saved_and_loaded() -> void:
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
		assert_eq(changed, [] as Array[String], "After saving and loading, the campaign at scale ended differently in: %s" % ", ".join(changed))


## The one bug in the game the whole year ever found (2 December 2026): the
## deaths the desk has seen are not the Journal's deaths. A party the desk
## marked dead can come home later with its dead, and those deaths were seen
## when it was marked, not again. A refactor that looked them up in the
## Journal matched on the everyday campaigns and not at scale. In the year,
## this happened only on day 51 (q048: marked dead on day 48, home on day 51),
## which is why the campaign at scale plays 56 days. If a change plays it away,
## this golden master no longer guards it: find seeds that keep it.
func test_a_party_marked_dead_comes_home_with_its_dead() -> void:
	for played: Dictionary in _played:
		var sim: Simulation = played["sim"]
		var marked_dead := {}
		var died_after := []
		for event: Dictionary in sim.events.events:
			var people: Dictionary = event["people"]
			for id: String in people:
				if people[id] == "marked_dead":
					marked_dead[id] = true
				elif people[id] == "died" and marked_dead.has(id):
					died_after.append(id)
		assert_gt(died_after.size(), 0,
			"no party marked dead came home with its dead, so the campaign at scale cannot guard the deaths the desk has seen")
