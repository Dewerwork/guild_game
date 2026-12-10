extends GutTest
## The Drive played by a careless clerk (TST-3, as a smoke test until the
## rest of the Drive is converted): on the game's own content with plots on,
## the random player plays the first forty days, sending parties and asking
## the plot's questions in their debriefs. Every one of month one's signs and
## wave one's jobs reaches the desk and is settled, some party is sent, the
## clerk learns a fact from a party's answer, and the days replay exactly from
## their actions.

const H := preload("res://tests/helpers.gd")
const RandomPlayer := preload("res://tools/random_player.gd")

const DAYS := 40


func _drive_sim() -> Simulation:
	return Simulation.new(H.content_data({"plots.enabled": true}), 3)


func _play(sim: Simulation, player: RandomPlayer) -> void:
	while not sim.campaign_over and sim.calendar.day < DAYS:
		player.play_day(sim)


func test_the_drive_s_first_month_plays_through() -> void:
	var sim := _drive_sim()
	assert_eq(sim.data.plot_problems.size(), 0, "the Drive loads clean")
	_play(sim, RandomPlayer.new(21))
	var world: PlotWorld = sim.plot_world
	assert_not_null(world, "the Drive started")
	assert_eq(str(world.running.get("plot", "")), "the_drive", "and is running on day %d" % DAYS)
	var beats: Dictionary = world.running["beats"]
	assert_eq(beats.size(), 8, "month one's four signs and wave one's four jobs")
	for beat_id: String in beats:
		for slip_id: String in beats[beat_id]["slips"]:
			assert_ne(str(beats[beat_id]["slips"][slip_id]["band"]), "", "%s was settled" % beat_id)
	assert_gt(world.quests.size(), 0, "parties went on the Drive's jobs")
	assert_gt(world.known.size(), 0, "a party's answer went into the case notes")
	assert_false(CaseNotes.view(sim).is_empty())
	var replay := _drive_sim()
	for action: Dictionary in sim.action_log:
		replay.apply_action(action)
	assert_eq(JSON.stringify(replay.snapshot()), JSON.stringify(sim.snapshot()), "it replays")
	gut.p("Drive jobs sent: %d. Facts known: %d. Passing lines: %d. Causes opened: %d." % [
		world.quests.size(), world.known.size(), world.passing.size(), world.causes.size()])
