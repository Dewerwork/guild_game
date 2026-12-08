extends GutTest
## Saving a game with a plot running (plot build brief, 11.6 and 15.6): saved
## and loaded at four points of the sample plot, both games play on alike. A
## game without plots saves as it did.

const Golden := preload("res://tools/golden.gd")
const PlotHelpers := preload("res://tests/plot_helpers.gd")

## Days of seed 1: a window open (Hollin's), the morning the finale is set,
## the gap between the plots, and the second plot started 20% worse.
const POINTS := {"a window open": 14, "the finale set": 57, "between plots": 62, "the second plot running": 70}
## Days played on after each load.
const PLAY_ON := 12


## A saved game, through bytes, loaded on the same content.
func _through_a_save(sim: Simulation) -> Simulation:
	var back := SaveFile.unpack(SaveFile.pack(sim.snapshot(), {}, "x"), "x")
	assert_true(back["ok"], str(back.get("error", "")))
	return Simulation.from_save(sim.data, back["game"])


func _digest(sim: Simulation) -> String:
	return JSON.stringify(sim.snapshot(), "", true).sha256_text()


func test_a_game_saved_mid_plot_plays_on_as_the_one_that_was_not() -> void:
	for point: String in POINTS:
		var sim := PlotHelpers.plot_sim(1)
		PlotHelpers.play_to(sim, int(POINTS[point]))
		assert_true(sim.snapshot().has("plot_world"), "the plot is saved (%s)" % point)
		var loaded := _through_a_save(sim)
		assert_eq(_digest(loaded), _digest(sim), "the loaded game is the game (%s)" % point)
		for i: int in range(PLAY_ON):
			sim.end_day()
			loaded.end_day()
			assert_eq(_digest(loaded), _digest(sim), "day %d after %s" % [loaded.calendar.day, point])
		assert_eq(Golden.changed_parts(Golden.digests(sim), Golden.digests(loaded)), [] as Array[String])
		assert_eq(PlotHelpers.plot_events(loaded).size(), PlotHelpers.plot_events(sim).size())


func test_the_saved_plot_holds_what_was_running() -> void:
	var sim := PlotHelpers.plot_sim(1)
	PlotHelpers.play_to(sim, int(POINTS["the finale set"]))
	var loaded := _through_a_save(sim)
	var world: PlotWorld = loaded.plot_world
	assert_eq(world.running, (sim.plot_world as PlotWorld).running)
	assert_eq(world.running["finale"]["night"], int(POINTS["the finale set"]))
	assert_eq(world.flags, (sim.plot_world as PlotWorld).flags)
	assert_eq([world.awareness, world.reactions_fired], [(sim.plot_world as PlotWorld).awareness, [2]])
	loaded.end_day()
	assert_eq(loaded.fallen_places.keys(), ["temple", "market_square"])
	var again := _through_a_save(loaded)
	assert_eq(again.fallen_places, loaded.fallen_places, "the fallen places are saved")
	assert_eq((again.plot_world as PlotWorld).next, (loaded.plot_world as PlotWorld).next)


func test_a_game_without_plots_saves_as_before() -> void:
	var sim := Golden.play(Golden.CAMPAIGNS[0])
	var saved := sim.snapshot()
	assert_false(saved.has("plot_world") or saved.has("fallen_places"), "nothing of the plots is in the save")
	var loaded := _through_a_save(sim)
	assert_null(loaded.plot_world)
	assert_eq(loaded.fallen_places, {})
	assert_eq(Plots.saved(PlotHelpers.plot_sim(1, {"plots.enabled": false})), {}, "nor with plots off")
