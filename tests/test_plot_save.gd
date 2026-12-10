extends GutTest
## Saving a game with a plot running (plot build brief, 11.6 and 15.6): saved
## and loaded at four points of the sample plot, both games play on alike. A
## game without plots saves as it did.

const Golden := preload("res://tools/golden.gd")
const PlotHelpers := preload("res://tests/plot_helpers.gd")
const H := preload("res://tests/helpers.gd")

const GRAVES := "plot:barrow_rising:hollin_graves:graves"
const STONES := "plot:barrow_rising:standing_stones:stones"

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


## Saved and loaded now, the game plays on as the one that was not.
func _plays_on_alike(sim: Simulation, point: String) -> void:
	var loaded := _through_a_save(sim)
	assert_eq(SaveFile.missing(sim.snapshot(), sim.data), [] as Array[String], "nothing is missing (%s)" % point)
	assert_eq(_digest(loaded), _digest(sim), "the loaded game is the game (%s)" % point)
	for i: int in range(PLAY_ON):
		sim.end_day()
		loaded.end_day()
	assert_eq(_digest(loaded), _digest(sim), "%d days after %s" % [PLAY_ON, point])


## The first free adventurer who will go on a quest, sent. The party.
func _send_one(sim: Simulation, quest_id: String) -> Party:
	for adventurer: Adventurer in sim.adventurers:
		if adventurer.is_offered(sim.knowledge):
			var sent := H.send(sim, quest_id, [adventurer.id])
			if sent["ok"]:
				return sim.find_party(int(sent["party_id"]))
	fail_test("nobody would go on %s" % quest_id)
	return null


func test_plot_quests_and_a_request_save_and_play_on_alike() -> void:
	# Plot P3 brief, 13: a plot quest at the desk mid-interview, one away,
	# one waiting for its debrief, and a request of the guild's own away.
	var sim := PlotHelpers.plot_sim(1)
	assert_true(PlotHelpers.play_until(sim, func(s: Simulation) -> bool: return s.intake.has(GRAVES), 40))
	sim.see_client(GRAVES)
	sim.set_form(GRAVES, "rating", "D")
	_plays_on_alike(sim, "a plot quest at the desk mid-interview")

	var away := PlotHelpers.plot_sim(1)
	assert_true(PlotHelpers.play_until(away, func(s: Simulation) -> bool: return s.intake.has(GRAVES), 40))
	assert_true(H.post(away, GRAVES, "D", 1)["ok"])
	var party := _send_one(away, GRAVES)
	party.returns = true
	party.word_day = 0
	party.return_day = away.calendar.day + PLAY_ON + 2
	_plays_on_alike(away, "a plot quest away")
	PlotHelpers.play_to(away, party.return_day)
	assert_eq(party.state, Party.State.WAITING_DEBRIEF)
	_plays_on_alike(away, "a plot quest waiting for its debrief")

	var request := PlotHelpers.plot_sim(1)
	assert_true(PlotHelpers.play_until(request, func(s: Simulation) -> bool: return s.intake.has(STONES), 60))
	var plot := PlotContent.plot(request.data, "barrow_rising")
	var beat := PlotContent.beat(plot, "standing_stones")
	Causes.after_band(request, plot, beat, beat["slips"][0], "hollow")
	CaseNotes.learn(request, "barrow_rising/binding_stone", CaseNotes.NOTICED, "someone", "reported")
	var written := request.write_request("barrow_on_gallows_hill", Causes.DEAL)
	var sent := _send_one(request, str(written["quest_id"]))
	sent.returns = true
	sent.word_day = 0
	sent.return_day = request.calendar.day + 3
	var loaded := _through_a_save(request)
	var quest: Quest = loaded.quests[str(written["quest_id"])]
	assert_eq([quest.title, quest.true_rank, quest.distance_days], ["Deal with it: the barrow on Gallows Hill",
		request.data.rank_value("C"), 2], "the request is rebuilt from what was written")
	_plays_on_alike(request, "a request of the guild's own away")


func test_a_plot_client_saved_mid_interview_keeps_what_was_asked() -> void:
	# Plot P4 brief, 11 (PB71): the questions asked are the conversation's flags.
	var sim := PlotHelpers.plot_sim(1)
	assert_true(PlotHelpers.play_until(sim, func(s: Simulation) -> bool: return s.intake.has(GRAVES), 40))
	sim.see_client(GRAVES)
	var key := Simulation.intake_key(GRAVES)
	assert_true(sim.ask(key, "slip:what_seen", "warm")["ok"])
	var loaded := _through_a_save(sim)
	assert_eq(loaded.conversation_view(key), sim.conversation_view(key), "the same sheet")
	assert_false(loaded.ask(key, "slip:what_seen", "warm")["ok"], "what was asked stays asked")
	assert_true(loaded.ask(key, "slip:anything_taken", "pressing")["ok"])
	assert_true(sim.ask(key, "slip:anything_taken", "pressing")["ok"])
	_plays_on_alike(sim, "a plot client asked two questions")
