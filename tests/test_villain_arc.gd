extends GutTest
## The villain across plots (plot P8 brief): lessons learned at a plot's end,
## an agent who doesn't come back, the hunt opening once the clerk knows
## what it needs and taking the place of the plot that would come next, the
## hunt's endings, and an agent's awareness reactions heard in the hall.
## The sample changed one way where a rule needs it: its second plot,
## cold_harvest, made the hunt.

const P := preload("res://tests/plot_helpers.gd")
const H := preload("res://tests/helpers.gd")

const SEED := 1
const AGENT := "absalom_grieve"
const STRANGER := "quiet_stranger"
const LESSON := "watch_the_guild"
const LESSON_FLAG := "marlow_watches_the_guild"
const HUNT := "cold_harvest"
const NEED := "black_candle_stubs"
const NEED_KEY := "villain/black_candle_stubs"


func _sim_with(change: Callable) -> Simulation:
	return Simulation.new(P.plot_content_with(change, P.plot_data({"calendar.months_in_campaign": 6})), SEED)


func _world(sim: Simulation) -> PlotWorld:
	return sim.plot_world


func _events(sim: Simulation, type: String) -> Array:
	return P.plot_events(sim, type).map(func(event: Dictionary) -> Dictionary: return event["facts"])


## Fills every track of the running plot, so the finale is set next morning.
func _fill_tracks(sim: Simulation) -> void:
	var plot := PlotContent.plot(sim.data, str(P.running(sim)["plot"]))
	for track: Dictionary in plot["tracks"]:
		P.running(sim)["tracks"][track["id"]]["value"] = int(track["threshold"])


## Ends the running plot: its tracks filled, its finale set next morning and
## played that night, with nobody at the desk.
func _end_the_plot(sim: Simulation) -> void:
	_fill_tracks(sim)
	P.play_days(sim, 2)


## The sample with cold_harvest as the hunt, needing a villain fact; ending
## is written on each of its results when not "".
func _hunted(content: Dictionary, ending: String = "") -> void:
	P.villain_in(content)["hunt"] = {"needs": [NEED], "plot": HUNT}
	var start: Dictionary = P.plot_in(content, HUNT)["start"]
	start["after"] = ""
	start["modifiers"] = []
	if not ending.is_empty():
		for result: Dictionary in P.plot_in(content, HUNT)["finale"]["results"]:
			result["ending"] = ending


func _hunt_sim(ending: String = "") -> Simulation:
	return _sim_with(func(content: Dictionary) -> void: _hunted(content, ending))


func _learn_the_need(sim: Simulation) -> void:
	CaseNotes.learn(sim, NEED_KEY, "told", "test", "reported")


## A campaign whose first plot is held (no place lost): its first part is
## removed by a flag set at the start, its second by stones_broken.
func _held_sim() -> Simulation:
	var sim := _sim_with(_salted)
	_world(sim).flags["stones_broken"] = 1
	_world(sim).flags["hollin_graves_salted"] = 1
	return sim


func _salted(content: Dictionary) -> void:
	P.plot_in(content, "barrow_rising")["finale"]["parts"][0]["removed_by"] = ["hollin_graves_salted"]


## An agent reaction for the sample's agent, at a level.
func _reaction(level: int, effects: Array = []) -> Dictionary:
	return {"level": level, "text": "Grieve asks after the guild's night hours.", "hall_talk": [{"who": "A carter",
		"text": "Some merchant was in the Wheatsheaf asking which nights the guild keeps a lamp lit. Paid in old coin."}],
		"effects": effects}


func _with_reactions(reactions: Array) -> Callable:
	return func(content: Dictionary) -> void: P.villain_in(content)["agents"][0]["reactions"] = reactions


# --- Lessons --------------------------------------------------------------------


func test_a_lesson_is_learned_at_the_end_of_a_plot_once_with_its_flags() -> void:
	var sim := _held_sim()
	P.play_to(sim, 3)
	_end_the_plot(sim)
	var ended: Dictionary = _world(sim).history[0]
	assert_eq(ended["result"], "town_held")
	assert_eq(ended["lessons"], [LESSON], "the history lists the lesson")
	assert_eq(_world(sim).lessons, [LESSON])
	assert_true(_world(sim).has_flag(LESSON_FLAG), "its sets flags are set")
	assert_has(ended["flags"], LESSON_FLAG, "among the plot's flags")
	assert_eq(_events(sim, "lesson_learned"), [{"plot": "barrow_rising", "lesson": LESSON}])
	assert_eq(VillainArc.learn(sim, HUNT, "town_held"), [] as Array[String], "a lesson is learned once")
	assert_eq(_world(sim).lessons, [LESSON])


func test_a_lesson_after_another_result_is_not_learned() -> void:
	var sim := P.plot_sim(SEED)
	assert_eq(VillainArc.learn(sim, "barrow_rising", "town_broken"), [] as Array[String])
	assert_eq(_world(sim).lessons, [])
	assert_false(_world(sim).has_flag(LESSON_FLAG))
	assert_eq(_events(sim, "lesson_learned"), [])


func test_a_lesson_with_no_results_follows_any_result_once_its_flags_hold() -> void:
	var sim := _sim_with(_any_result_once_left_alone)
	assert_eq(VillainArc.learn(sim, "barrow_rising", "town_broken"), [] as Array[String], "its flag is not set")
	_world(sim).flags["hollin_left_alone"] = 1
	assert_eq(VillainArc.learn(sim, "barrow_rising", "town_broken"), [LESSON] as Array[String])


func _any_result_once_left_alone(content: Dictionary) -> void:
	var lesson: Dictionary = P.villain_in(content)["villain_lessons"][0]
	lesson["after_results"] = []
	lesson["requires"] = ["hollin_left_alone"]


func test_the_sample_played_with_nobody_at_the_desk_learns_nothing() -> void:
	var sim := P.plot_sim(SEED)
	P.play_to(sim, 3)
	_end_the_plot(sim)
	assert_ne(_world(sim).history[0]["result"], "town_held")
	assert_eq([_world(sim).history[0]["lessons"], _world(sim).lessons], [[], []])


# --- Agents ---------------------------------------------------------------------


func test_an_active_agent_who_does_not_return_is_gone_at_the_plots_end() -> void:
	var sim := _sim_with(func(content: Dictionary) -> void: P.villain_in(content)["agents"][0]["returns"] = false)
	P.play_to(sim, 3)
	_world(sim).agents[AGENT] = "active"
	_end_the_plot(sim)
	assert_eq(_world(sim).agents[AGENT], "gone")
	var beat := PlotContent.beat(PlotContent.plot(sim.data, "barrow_rising"), STRANGER)
	assert_eq(PlotVisits.why_waiting(sim, beat), "the visitor is gone", "his visit never comes")
	assert_false(PlotVisits.may_come(sim, beat))


func test_an_agent_who_returns_or_was_never_seen_stays_as_they_were() -> void:
	var sim := P.plot_sim(SEED)
	_world(sim).agents[AGENT] = "active"
	VillainArc.agents_after(sim)
	assert_eq(_world(sim).agents[AGENT], "active", "the sample's agent returns")
	sim = _sim_with(func(content: Dictionary) -> void: P.villain_in(content)["agents"][0]["returns"] = false)
	VillainArc.agents_after(sim)
	assert_eq(_world(sim).agents[AGENT], "unseen", "an agent never seen is not gone")


func test_a_caught_or_dead_agent_never_visits() -> void:
	var sim := P.plot_sim(SEED)
	var beat := PlotContent.beat(PlotContent.plot(sim.data, "barrow_rising"), STRANGER)
	for status: String in ["caught", "dead", "gone"]:
		_world(sim).agents[AGENT] = status
		assert_eq(VillainArc.out_of_play(sim, AGENT), status)
		assert_eq(PlotVisits.why_waiting(sim, beat), "the visitor is gone")
	_world(sim).agents[AGENT] = "active"
	assert_eq(VillainArc.out_of_play(sim, AGENT), "")


# --- The hunt -------------------------------------------------------------------


func test_the_hunt_opens_the_morning_the_clerk_knows_what_it_needs() -> void:
	var sim := _hunt_sim()
	P.play_days(sim, 2)
	assert_eq(_world(sim).hunt, "closed", "nothing known yet")
	_learn_the_need(sim)
	assert_eq(_world(sim).hunt, "closed", "it opens in the morning")
	sim.end_day()
	assert_eq(_world(sim).hunt, "open")
	assert_eq(_events(sim, "hunt_opened"), [{"plot": HUNT}])
	assert_eq(_world(sim).next, {}, "a plot is running: the hunt waits for its end")


func test_a_hunt_with_no_needs_or_no_plot_never_opens() -> void:
	var sim := _sim_with(_hunt_needing_nothing)
	P.play_days(sim, 3)
	assert_eq(_world(sim).hunt, "closed", "no needs")
	sim = P.plot_sim(SEED)
	_learn_the_need(sim)
	P.play_days(sim, 2)
	assert_eq(_world(sim).hunt, "closed", "the sample has no hunt")


func _hunt_needing_nothing(content: Dictionary) -> void:
	_hunted(content)
	P.villain_in(content)["hunt"]["needs"] = []


func test_the_open_hunt_starts_the_morning_after_the_running_plot_ends() -> void:
	var sim := _hunt_sim()
	P.play_to(sim, 3)
	_learn_the_need(sim)
	sim.end_day()
	_end_the_plot(sim)
	var ended: Dictionary = _world(sim).history[0]
	assert_eq(ended["plot"], "barrow_rising")
	var running := P.running(sim)
	assert_eq([running["plot"], running["start_day"], running["worse_percent"]], [HUNT, int(ended["end_day"]) + 1, 0],
		"the hunt, the next morning, at worse share 0")
	assert_false(running.has(VillainArc.AFTER_HUNT), "no plot was waiting")


func test_between_plots_the_hunt_takes_the_place_of_the_waiting_plot() -> void:
	var sim := _hunt_sim()
	P.play_to(sim, 3)
	_end_the_plot(sim)
	assert_eq(_world(sim).next, {}, "nothing follows the first plot but the hunt, still closed")
	var waiting := {"plot": "barrow_rising", "day": sim.calendar.day + 20, "worse_percent": 10}
	_world(sim).next = waiting.duplicate()
	_learn_the_need(sim)
	sim.end_day()
	var day := sim.calendar.day
	assert_eq(_world(sim).next, {"plot": HUNT, "day": day + 1, "worse_percent": 0, VillainArc.AFTER_HUNT: waiting})
	sim.end_day()
	assert_eq(P.running(sim)["plot"], HUNT)
	assert_eq(P.running(sim)[VillainArc.AFTER_HUNT], waiting, "the waiting plot rides in the hunt")
	assert_eq(_world(sim).next, {})


func test_the_villain_who_escapes_the_hunt_comes_back_with_the_plot_that_waited() -> void:
	var sim := _hunt_sim()
	P.play_to(sim, 3)
	_learn_the_need(sim)
	sim.end_day()
	_end_the_plot(sim)
	var waiting := {"plot": "barrow_rising", "day": 1, "worse_percent": 10}
	P.running(sim)[VillainArc.AFTER_HUNT] = waiting
	_end_the_plot(sim)
	assert_eq(_world(sim).history[1]["plot"], HUNT)
	assert_eq(_world(sim).hunt, "escaped", "no ending written: the villain escapes")
	var end_day := int(_world(sim).history[1]["end_day"])
	assert_eq([P.running(sim)["plot"], P.running(sim)["start_day"], P.running(sim)["worse_percent"]],
		["barrow_rising", end_day + 1, 10], "the plot that waited, never before the next morning")
	assert_eq(VillainArc.next_after(sim, PlotContent.plot(sim.data, "barrow_rising"), "town_broken", {}), {},
		"the hunt never reopens once it has run")
	assert_eq(_world(sim).hunt, "escaped")


func test_the_villain_caught_in_the_hunt_ends_the_plots() -> void:
	var sim := _hunt_sim("caught")
	P.play_to(sim, 3)
	_learn_the_need(sim)
	sim.end_day()
	_end_the_plot(sim)
	P.running(sim)[VillainArc.AFTER_HUNT] = {"plot": "barrow_rising", "day": 1, "worse_percent": 0}
	_end_the_plot(sim)
	assert_eq(_world(sim).hunt, "caught")
	assert_eq([P.running(sim), _world(sim).next], [{}, {}], "nothing follows, not even the plot that waited")
	P.play_days(sim, 10)
	assert_eq([P.running(sim), _world(sim).history.size()], [{}, 2], "no plot starts again; the game goes on")
	assert_false(sim.campaign_over)


func test_a_hunt_results_ending_is_the_hunts_state() -> void:
	var sim := _hunt_sim("killed")
	var plot := PlotContent.plot(sim.data, HUNT)
	var result := str(plot["finale"]["results"][0]["id"])
	assert_eq(VillainArc.ending_of(plot, result), "killed")
	assert_eq(VillainArc.ending_of(plot, "no_such_result"), "escaped")
	assert_eq(VillainArc.ending_of(PlotContent.plot(sim.data, "barrow_rising"), "town_held"), "escaped",
		"a result without an ending")


func test_the_hunts_need_is_keyed_where_the_fact_lives() -> void:
	var data := P.plot_data()
	assert_eq(VillainArc.need_key(data, NEED), NEED_KEY, "the villain's own fact")
	var plot_fact := str(PlotContent.plot(data, "barrow_rising")["facts"][0]["id"])
	assert_eq(VillainArc.need_key(data, plot_fact), "barrow_rising/%s" % plot_fact, "a plot's fact")


# --- Agent reactions -------------------------------------------------------------


func test_an_agent_reaction_fires_once_and_the_hall_hears_it() -> void:
	var sim := _sim_with(_with_reactions([_reaction(3)]))
	var heard := _world(sim).passing.size()
	Plots._add_awareness(sim, 2)
	assert_eq(_events(sim, "agent_reacted"), [], "not yet at its level")
	Plots._add_awareness(sim, 1)
	assert_eq(_events(sim, "agent_reacted"), [{"agent": AGENT, "level": 3}])
	assert_has(_world(sim).reactions_fired, "%s:3" % AGENT)
	assert_eq(_world(sim).passing.size(), heard + 1)
	var line: Dictionary = _world(sim).passing.back()
	assert_eq([line["who"], line["from_day"]], ["A carter", sim.calendar.day + 1], "heard in the hall from tomorrow")
	Plots._add_awareness(sim, 5)
	Plots._add_awareness(sim, -10)
	Plots._add_awareness(sim, 10)
	assert_eq(_events(sim, "agent_reacted").size(), 1, "once")
	assert_eq(_world(sim).passing.size(), heard + 1)


func test_a_caught_agent_does_not_react() -> void:
	var sim := _sim_with(_with_reactions([_reaction(3)]))
	_world(sim).agents[AGENT] = "caught"
	Plots._add_awareness(sim, 10)
	assert_eq(_events(sim, "agent_reacted"), [])
	assert_false(_world(sim).reactions_fired.has("%s:3" % AGENT))
	assert_eq(_world(sim).reactions_fired, [2, 4], "the villain's own reactions still fire")


# --- Checks ---------------------------------------------------------------------


func test_the_sample_with_a_hunt_endings_and_agent_reactions_is_clean() -> void:
	var data := P.plot_content_with(_hunt_caught_with_a_reaction, P.plot_data())
	assert_eq(P.problems(data), [] as Array[String])


func _hunt_caught_with_a_reaction(content: Dictionary) -> void:
	_hunted(content, "caught")
	P.villain_in(content)["agents"][0]["reactions"] = [_reaction(3)]


func _ending_off_the_hunt(content: Dictionary) -> void:
	P.plot_in(content, "barrow_rising")["finale"]["results"][0]["ending"] = "caught"


func test_an_ending_on_a_plot_that_is_not_the_hunt_is_a_problem() -> void:
	var data := P.plot_content_with(_ending_off_the_hunt, P.plot_data())
	assert_has(P.problems(data),
		"Plot barrow_rising, finale, result town_held: an ending is for the hunt's results, and this plot is not the hunt.")


func test_an_ending_that_is_not_one_of_the_three_is_a_problem() -> void:
	var data := P.plot_content_with(func(content: Dictionary) -> void: _hunted(content, "fled"), P.plot_data())
	var found := P.problems(data).filter(func(problem: String) -> bool: return problem.contains("ending is \"fled\""))
	assert_eq(found.size(), (P.plot_in(P.fixture(), HUNT)["finale"]["results"] as Array).size(), "one for each result")


func test_agent_reaction_levels_run_from_1_and_are_each_used_once() -> void:
	var data := P.plot_content_with(_with_reactions([_reaction(0), _reaction(5), _reaction(5)]), P.plot_data())
	var problems := P.problems(data)
	assert_has(problems, "Villain vesper_marlow, agent absalom_grieve: an awareness reaction is at level 0; levels run from 1 to 100.")
	assert_has(problems, "Villain vesper_marlow, agent absalom_grieve: two awareness reactions are at level 5.")


func test_agent_reaction_price_effects_wait_for_the_market() -> void:
	var price := {"kind": "price", "item_kind": "food", "percent": 20}
	var data := P.plot_content_with(_with_reactions([_reaction(3, [price])]), P.plot_data())
	assert_has(PlotChecks.warnings(data),
		"Waiting: villain vesper_marlow, agent absalom_grieve has price effects, which wait for a hook in the market.")
	data = P.plot_content_with(_with_reactions([_reaction(3, [{"kind": "notice", "text": "The mill is shut."}])]), P.plot_data())
	assert_false(PlotChecks.warnings(data).any(func(line: String) -> bool: return line.contains("price effects")))


func test_an_agent_reaction_effect_of_no_kind_is_a_problem() -> void:
	var data := P.plot_content_with(_with_reactions([_reaction(3, [{"kind": "burn", "place": "farm"}])]), P.plot_data())
	assert_false(P.problems(data).filter(func(line: String) -> bool: return line.contains("burn")).is_empty())


# --- Without plots ---------------------------------------------------------------


func test_without_plots_nothing_of_it_runs() -> void:
	var sim := Simulation.new(H.content_data({}), SEED)
	P.play_days(sim, 3)
	assert_null(sim.plot_world)
	for type: String in ["lesson_learned", "hunt_opened", "agent_reacted"]:
		assert_eq(P.plot_events(sim, type), [] as Array[Dictionary])
