extends GutTest
## The Drive on the game's own content with plots on (TST-3, as a smoke
## test until P7 plays the night). The random player plays the first forty
## days, sending parties and asking the plot's questions at the desk and in
## the debriefs: every one of month one's signs and wave one's jobs reaches
## the desk and is settled, later jobs are drawn, a party is sent, the clerk
## learns a fact from a party's answer and one from a client's, and the days
## replay exactly from their actions. And the night is day 164 whatever is
## done.

const H := preload("res://tests/helpers.gd")
const PlotHelpers := preload("res://tests/plot_helpers.gd")
const RandomPlayer := preload("res://tools/random_player.gd")

const DAYS := 40
## Month one's four signs and wave one's four jobs: every window closes before
## day 40.
const FIRST_MONTH: Array[String] = ["m1_rook", "m1_morning_glory", "m1_kell_giant", "m1_east_foxes",
	"w01_abbey_rats", "w02_tan_pits", "w03_herons", "w04_toads"]


func _drive_sim() -> Simulation:
	return Simulation.new(H.content_data({"plots.enabled": true, "calendar.months_in_campaign": 6}), 3)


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
	assert_gt(beats.size(), FIRST_MONTH.size(), "later jobs are drawn too")
	for beat_id: String in FIRST_MONTH:
		assert_true(beats.has(beat_id), "%s was drawn" % beat_id)
		for slip_id: String in beats.get(beat_id, {}).get("slips", {}):
			assert_ne(str(beats[beat_id]["slips"][slip_id]["band"]), "", "%s was settled" % beat_id)
	assert_gt(world.quests.size(), 0, "parties went on the Drive's jobs")
	assert_gt(world.known.size(), 0, "a party's answer went into the case notes")
	assert_false(CaseNotes.view(sim).is_empty())
	# Plot P4 brief, 8.4: the random player asks the plot clients' own questions.
	assert_true(sim.events.events.any(func(event: Dictionary) -> bool:
		return event["type"] == "plot_fact_learned" and str(event["facts"].get("how", "")) == CaseNotes.HEARD),
		"a client's answer at the desk went into the case notes")
	var replay := _drive_sim()
	for action: Dictionary in sim.action_log:
		replay.apply_action(action)
	assert_eq(JSON.stringify(replay.snapshot()), JSON.stringify(sim.snapshot()), "it replays")
	gut.p("Drive jobs sent: %d. Facts known: %d. Passing lines: %d. Causes opened: %d." % [
		world.quests.size(), world.known.size(), world.passing.size(), world.causes.size()])


## The night is day 164 whatever is done (DES-4a; FIN-1): the clock fills on
## the morning of day 164, the finale is set for that night, and knowing the
## date only warns.
func test_the_night_is_day_164() -> void:
	var sim := _drive_sim()
	PlotHelpers.play_to(sim, 163)
	var world: PlotWorld = sim.plot_world
	assert_true((world.running["finale"] as Dictionary).is_empty(), "nothing is set on day 163")
	CaseNotes.learn(sim, CaseNotes.key_for(sim.data, "the_drive", "night_is_the_dark_of_the_moon"), CaseNotes.NOTICED,
		"", "likely", "")
	sim.end_day()
	assert_eq(sim.calendar.day, 164)
	assert_eq(int(world.running["finale"].get("set_day", -1)), 164, "the clock filled this morning")
	assert_eq(int(world.running["finale"].get("night", -1)), 164, "the night is tonight, warned or not")
	assert_true(sim.notices.any(func(notice: Dictionary) -> bool: return str(notice["type"]) == PlotDesk.NOTICE),
		"the date known brings its notice")
