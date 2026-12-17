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
## commit. Never record again to make a refactor pass. The campaign at scale
## is checked by tests_slow/test_golden_at_scale.gd.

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
	# The alchemy bench (K10): a material worked, and a recipe made.
	var bench := {}
	for played: Dictionary in _played:
		for action: Dictionary in (played["sim"] as Simulation).action_log:
			if str(action["action"]) == "use_bench":
				bench[str(action["args"][0])] = int(bench.get(str(action["args"][0]), 0)) + 1
	for step: String in Alchemy.STEPS:
		assert_gt(int(bench.get(step, 0)), 0, "no campaign used the bench to %s, so the golden master cannot guard it" % step)


func test_the_campaigns_go_out_into_town_and_something_comes_of_it() -> void:
	var outcomes := 0
	for played: Dictionary in _played:
		for event: Dictionary in (played["sim"] as Simulation).events.events:
			if Activities.OUTCOME_EVENTS.has(str(event["type"])):
				outcomes += 1
	assert_gt(outcomes, 0, "nothing came of an evening out, so the golden master cannot guard downtime")
	assert_true(_someone_went_out(), "nobody went out by day, so the golden master cannot guard it")


## Replays the first campaign until someone is out in Thornwick for the day.
func _someone_went_out() -> bool:
	var recorded: Dictionary = _played[0]["recorded"]
	var sim := Simulation.new(Golden.data_for(recorded), int(recorded["sim_seed"]))
	for action: Dictionary in (_played[0]["sim"] as Simulation).action_log:
		sim.apply_action(action)
		for adventurer: Adventurer in sim.adventurers:
			if Downtime.is_out(adventurer):
				return true
	return false


## News crosses the guild's door both ways, and staff pass it on at their
## posts (town-build-brief 10), so the checks on every rumour below cover
## the town and the posts too.
func test_the_campaigns_carry_news_across_the_door_and_through_the_posts() -> void:
	var seen := {}
	for played: Dictionary in _played:
		var sim: Simulation = played["sim"]
		for row: Dictionary in sim.beliefs.rows:
			if row["how"] != "gossip":
				continue
			var from := People.find(sim, str(row["from"]))
			var to := People.find(sim, str(row["knower"]))
			if from is Townsperson and to is Adventurer:
				seen["into the guild"] = true
			if from is Adventurer and to is Townsperson:
				seen["into the town"] = true
			if from is Staff or to is Staff:
				seen["at a post"] = true
	assert_eq(seen.keys().size(), 3, "news went %s; the golden master must see all three" % [seen.keys()])


func test_the_campaigns_pass_news_on_and_some_of_it_drifts() -> void:
	var rumours := 0
	var drifted := 0
	for played: Dictionary in _played:
		for row: Dictionary in (played["sim"] as Simulation).beliefs.rows:
			if row["how"] == "gossip":
				rumours += 1
				if not (row["changes"] as Dictionary).is_empty():
					drifted += 1
	assert_gt(rumours, 0, "nobody passed news on, so the golden master cannot guard gossip")
	assert_gt(drifted, 0, "no rumour drifted, so the golden master cannot guard drift")


## Gossip may change only soft facts, keeps the truth beside what was told,
## and every rumour leads back through its tellers to someone who was there,
## to news the whole hall had, or to the clerk: knowing it other than by
## rumour, or having made it up.
func test_every_rumour_agrees_with_its_event_and_leads_back_to_someone_who_knew() -> void:
	for played: Dictionary in _played:
		var sim: Simulation = played["sim"]
		for row: Dictionary in sim.beliefs.rows:
			if row["how"] != "gossip":
				continue
			var event := Gossip.event_of(sim, int(row["event"]))
			assert_false(event.is_empty(), "a rumour is of an event in the Journal, or one the clerk made up")
			var type := str(event["type"])
			for fact: Variant in row["changes"]:
				assert_true(EventLog.is_soft(type, str(fact)), "%s is a hard fact of a %s" % [fact, type])
				var actual: Variant = event["size"] if str(fact) == "size" else (event["facts"] as Dictionary).get(str(fact), "")
				assert_eq(str(row["truth"].get(fact)), str(actual), "the truth is kept beside what was told")
			var chain := sim.beliefs.chain(str(row["knower"]), int(row["event"]))
			assert_false(chain.is_empty())
			var first := chain[chain.size() - 1]
			var knew := (event["people"] as Dictionary).has(first) or (event["witnesses"] as Array).has(first) \
				or str(sim.beliefs.latest(first, int(row["event"])).get("how", "")) == "hearsay" \
				or (first == EventLog.CLERK and (Beliefs.is_unreal(int(row["event"])) or sim.knowledge.knows_on_file(int(row["event"]))))
			assert_true(knew, "%s's rumour of event %d leads back to %s, who did not know it" % [row["knower"], row["event"], first])
