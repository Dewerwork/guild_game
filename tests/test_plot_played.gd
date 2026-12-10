extends GutTest
## The sample plots played by a careless clerk (plot P3 brief, 13; TST-3 as a
## smoke test until the Drive's content brings the golden plot): the random
## player plays a whole campaign on the fixture, sending parties, hearing
## the hall and writing requests of the guild's own. Nothing goes wrong, the
## first plot ends, the case notes have lines, and the campaign replays
## exactly from its actions.

const PlotHelpers := preload("res://tests/plot_helpers.gd")
const RandomPlayer := preload("res://tools/random_player.gd")


func test_a_campaign_on_the_sample_plays_through() -> void:
	var sim := PlotHelpers.plot_sim(1)
	RandomPlayer.new(7).play_campaign(sim)
	assert_true(sim.campaign_over, "the campaign ran to its end")
	var world: PlotWorld = sim.plot_world
	assert_not_null(world, "a plot started")
	assert_gt(world.history.size(), 0, "the first plot ended")
	assert_gt(world.known.size(), 0, "the case notes have lines")
	assert_false(CaseNotes.view(sim).is_empty())
	var sent := sim.parties.filter(func(party: Party) -> bool: return Quest.is_plot_def(str(sim.quests[party.quest_id].def_id)))
	assert_gt(sent.size(), 0, "parties went on plot jobs")
	for action_name: String in ["hear_passing", "write_request"]:
		assert_true(sim.action_log.any(func(action: Dictionary) -> bool: return action["action"] == action_name),
			"%s was used" % action_name)
	var replay := PlotHelpers.plot_sim(1)
	for action: Dictionary in sim.action_log:
		replay.apply_action(action)
	assert_eq(JSON.stringify(replay.snapshot()), JSON.stringify(sim.snapshot()), "it replays")
	gut.p("Plot jobs sent: %d. Facts known: %d. Passing lines: %d. Requests written: %d. Causes opened: %d." % [
		sent.size(), world.known.size(), world.passing.size(), world.custom.size(), world.causes.size()])
