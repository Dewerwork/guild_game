extends GutTest
## Visits and chases (plot P6 brief): the sample's quiet_stranger, Absalom
## Grieve, comes to the desk on his beat's day; the scene teaches its fact and
## sets its flags; he is let go or chased, and a chase's result does what it
## says; a caught agent is questioned once; one nobody hears leaves at the
## day's end; and nothing of it exists without plots.

const P := preload("res://tests/plot_helpers.gd")
const H := preload("res://tests/helpers.gd")

const SEED := 1
const STRANGER := "quiet_stranger"
const KEY := "visit:quiet_stranger"
const AGENT := "absalom_grieve"
const HELD_KEY := "visit:held_absalom_grieve"
const AT := "barrow_rising/quiet_stranger"
const SAID := "barrow_rising/stranger_paid_masses"
const SIGIL := "barrow_rising/hand_sigil"
const COIN := "villain/grieve_pays_in_old_coin"


func _data(change: Callable = Callable()) -> GameData:
	var data := P.plot_data({"calendar.months_in_campaign": 6})
	return P.plot_content_with(change, data) if change.is_valid() else data


## A campaign on the sample, changed by change, played to the morning the
## stranger is at the desk.
func _at_the_desk(change: Callable = Callable()) -> Simulation:
	var sim := Simulation.new(_data(change), SEED)
	var came := func(s: Simulation) -> bool: return _world(s) != null and _world(s).visits.has(STRANGER)
	assert_true(P.play_until(sim, came, 60), "the stranger came")
	return sim


func _world(sim: Simulation) -> PlotWorld:
	return sim.plot_world


func _visit(content: Dictionary) -> Dictionary:
	return P.beat_in(content, "barrow_rising", STRANGER)["visit"]


func _results(content: Dictionary) -> Array:
	return _visit(content)["exit"]["chase"]["results"]


func _choice_ids(sim: Simulation, key: String = KEY) -> Array:
	return (sim.conversation_view(key)["choices"] as Array).map(func(choice: Dictionary) -> String: return choice["id"])


func _texts(sim: Simulation, key: String = KEY) -> Array:
	return (sim.conversation_view(key)["transcript"] as Array).map(func(line: Dictionary) -> String: return line["text"])


func _events(sim: Simulation, type: String) -> Array:
	return P.plot_events(sim, type).map(func(event: Dictionary) -> Dictionary: return event["facts"])


## Someone in the hall to send: the first there, or the first on the roster
## brought into the hall.
func _pursuer(sim: Simulation) -> Adventurer:
	if PlotVisits.in_hall(sim).is_empty():
		for adventurer: Adventurer in sim.adventurers:
			if adventurer.on_roster and adventurer.alive:
				adventurer.place = Adventurer.Place.IN_TOWN
				adventurer.room_today = ""
				adventurer.resting = false
				break
	assert_gt(PlotVisits.in_hall(sim).size(), 0, "someone is in the hall")
	return PlotVisits.in_hall(sim)[0]


## Hears the stranger to his exit and sends the pursuer after him: the
## result's index.
func _chase(sim: Simulation, pursuer: Adventurer) -> int:
	assert_true(sim.choose(KEY, AT + "/line/counter/2")["ok"])
	assert_true(sim.choose(KEY, AT + "/chase")["ok"])
	assert_true(sim.choose(KEY, "send:%s" % pursuer.id)["ok"])
	var chases := _events(sim, "plot_chase")
	assert_eq(chases.size(), 1, "one chase")
	return int(chases[0]["result"]) if not chases.is_empty() else -1


# --- Arrival -------------------------------------------------------------------


func test_the_stranger_comes_on_his_beats_day_and_waits_at_the_counter() -> void:
	var sim := _at_the_desk()
	var state: Dictionary = P.running(sim)["beats"][STRANGER]
	assert_eq(int(state["appeared"]), sim.calendar.day)
	assert_eq(int(state["day"]), sim.calendar.day, "on his drawn day")
	assert_eq(_world(sim).agents[AGENT], "active", "an agent seen is active")
	assert_eq(sim.view()["visitors"], [{"id": STRANGER, "key": KEY, "name": "A stranger", "figure": "Merchant"}])
	assert_eq(_texts(sim), ["A thin man in good black comes in out of the rain and waits his turn.",
		"\"I'm told you send folk out to Hollin. A sad place. I paid for masses there once.\""],
		"his opening lines are said before the clerk comes over")
	var names := (sim.conversation_view(KEY)["transcript"] as Array).map(func(line: Dictionary) -> String: return line["name"])
	assert_eq(names, ["", "A stranger"], "narration, then the stranger, unnamed")
	assert_eq(_choice_ids(sim), [AT + "/line/counter/1", AT + "/line/counter/2"])


func test_a_visit_waits_for_its_awareness_and_flags() -> void:
	var sim := Simulation.new(_data(func(content: Dictionary) -> void:
		_visit(content)["when"] = {"awareness_at_least": 90, "flags": []}), SEED)
	P.play_to(sim, 40)
	assert_eq(int(P.running(sim)["beats"][STRANGER]["appeared"]), -1)
	assert_false(_world(sim).visits.has(STRANGER))
	var beats := {}
	for beat: Dictionary in sim.debug_view()["plot"]["plot"]["beats"]:
		beats[beat["id"]] = beat
	assert_eq(beats[STRANGER]["waiting"], "the visit waits for awareness 90%")
	_world(sim).awareness = 90
	sim.end_day()
	assert_true(_world(sim).visits.has(STRANGER), "he comes the morning it holds")
	var flagged := Simulation.new(_data(func(content: Dictionary) -> void:
		_visit(content)["when"] = {"awareness_at_least": 0, "flags": ["hollin_graves_salted"]}), SEED)
	P.play_to(flagged, 40)
	assert_false(_world(flagged).visits.has(STRANGER))
	assert_eq(PlotVisits.why_waiting(flagged, P.beat_in(P.fixture(), "barrow_rising", STRANGER)), "",
		"the sample's own when holds")


# --- The scene -----------------------------------------------------------------------


func test_a_choice_teaches_its_fact_seen_at_the_desk_and_sets_its_flags() -> void:
	var sim := _at_the_desk()
	assert_true(sim.choose(KEY, AT + "/line/counter/1")["ok"])
	var known: Dictionary = _world(sim).known[SAID]
	assert_eq([known["how"], known["confidence"], known["from"]], ["saw", "reported", "visit:barrow_rising:quiet_stranger"])
	assert_true(_world(sim).has_flag("grieve_was_asked"))
	assert_eq(_texts(sim).slice(2), ["Ask why he paid.", "\"For the plague dead. Someone ought to remember them.\"",
		"He tips his hat and goes out into the rain."], "his answer, then the exit")
	assert_has(_choice_ids(sim), AT + "/let_go")
	assert_eq(CaseNotes.from_words(sim, _world(sim).known[SAID]), "Seen at the desk")


func test_letting_him_go_sets_the_let_go_flags_and_he_leaves() -> void:
	var sim := _at_the_desk()
	sim.choose(KEY, AT + "/line/counter/2")
	assert_true(sim.choose(KEY, AT + "/let_go")["ok"])
	var view := sim.conversation_view(KEY)
	assert_true(view["ended"])
	assert_eq(view["end_reason"], "let_go")
	assert_eq(_texts(sim).back(), "You let him go.")
	assert_true(_world(sim).has_flag("grieve_let_go"))
	assert_false(_world(sim).has_flag("grieve_followed"))
	assert_eq(_world(sim).visits, {})
	assert_eq(sim.view()["visitors"], [])
	assert_eq(_events(sim, "plot_visit"), [{"plot": "barrow_rising", "beat": STRANGER, "visitor": AGENT, "answer": "let_go"}])


func test_no_chase_without_a_candle_or_anyone_in_the_hall() -> void:
	var sim := _at_the_desk()
	sim.choose(KEY, AT + "/line/counter/2")
	_pursuer(sim)
	assert_has(_choice_ids(sim), AT + "/chase")
	var slots := sim.calendar.slots_left
	sim.calendar.slots_left = 0
	assert_eq(_choice_ids(sim), [AT + "/let_go"], "no candle left")
	sim.calendar.slots_left = slots
	for adventurer: Adventurer in sim.adventurers:
		adventurer.room_today = "library"
	assert_eq(_choice_ids(sim), [AT + "/let_go"], "nobody in the hall")


func test_the_send_step_names_everyone_in_the_hall() -> void:
	var sim := _at_the_desk()
	sim.choose(KEY, AT + "/line/counter/2")
	_pursuer(sim)
	sim.choose(KEY, AT + "/chase")
	var expected: Array = PlotVisits.in_hall(sim).map(func(one: Adventurer) -> String: return "send:%s" % one.id)
	expected.append(AT + "/let_go_after_all")
	assert_eq(_choice_ids(sim), expected)
	var first: Adventurer = PlotVisits.in_hall(sim)[0]
	assert_eq((sim.conversation_view(KEY)["choices"] as Array)[0]["text"], "(Send %s.)" % first.name)


# --- The chase -------------------------------------------------------------------------


func test_the_margin_is_ratings_less_levels_and_the_first_result_reached_is_used() -> void:
	var data := _data()
	var adventurer := Adventurer.from_def(data.adventurers[0], data)
	var tests := [{"skill": "athletics", "level": 2}, {"skill": "athletics", "level": 1}]
	var rating := PlotResults.rating_in(data, adventurer, "athletics")
	assert_eq(PlotVisits.margin_of(data, adventurer, tests), 2 * rating - 3)
	var results := [{"min_margin": 2}, {"min_margin": 0}, {"min_margin": -1}]
	assert_eq(PlotVisits.result_for(results, 5), 0)
	assert_eq(PlotVisits.result_for(results, 2), 0)
	assert_eq(PlotVisits.result_for(results, 1), 1)
	assert_eq(PlotVisits.result_for(results, -1), 2)
	assert_eq(PlotVisits.result_for(results, -4), 2, "the last when none is reached")


func test_a_chase_stamps_runs_and_tells_what_came_of_it() -> void:
	var sim := _at_the_desk()
	var pursuer := _pursuer(sim)
	var slots := sim.calendar.slots_left
	var index := _chase(sim, pursuer)
	assert_eq(sim.calendar.slots_left, slots - sim.tuning.get_int("slot_costs.chase"), "one candle")
	var view := sim.conversation_view(KEY)
	assert_true(view["ended"])
	assert_eq(view["end_reason"], "chased")
	var chase: Dictionary = _events(sim, "plot_chase")[0]
	assert_eq([chase["plot"], chase["beat"], chase["pursuer"]], ["barrow_rising", STRANGER, pursuer.id])
	var base := PlotVisits.margin_of(sim.data, pursuer, [{"skill": "athletics", "level": 2}])
	assert_between(int(chase["margin"]), base - 2, base + 2, "with luck of -2 to 2")
	assert_eq(index, 0 if int(chase["margin"]) >= 2 else 1)
	var results: Array = P.beat_in(P.fixture(), "barrow_rising", STRANGER)["visit"]["exit"]["chase"]["results"]
	assert_eq(_texts(sim).back(), results[index]["text"])
	assert_true(_world(sim).has_flag("grieve_followed"), "the chase's own flags, whatever the result")
	assert_false(_world(sim).has_flag("grieve_let_go"))
	assert_eq(_events(sim, "plot_visit")[0]["answer"], "chased")
	if index == 0:
		assert_eq(_world(sim).known[SIGIL]["from"], pursuer.id)
	else:
		assert_eq(_world(sim).agents[AGENT], "gone")


func test_the_best_result_teaches_its_fact_from_the_pursuer() -> void:
	var sim := _at_the_desk(func(content: Dictionary) -> void: _results(content)[0]["min_margin"] = -99)
	var pursuer := _pursuer(sim)
	assert_eq(_chase(sim, pursuer), 0)
	var known: Dictionary = _world(sim).known[SIGIL]
	assert_eq([known["how"], known["confidence"], known["from"]], ["saw", "reported", pursuer.id])
	assert_eq(CaseNotes.from_words(sim, known), "Seen by %s, giving chase" % pursuer.name)
	assert_eq(_texts(sim).back(), "You catch him at the corner; ash smears his glove in a spread hand.")


func test_the_worst_result_sets_the_agents_status() -> void:
	var sim := _at_the_desk(func(content: Dictionary) -> void: _results(content)[0]["min_margin"] = 99)
	assert_eq(_chase(sim, _pursuer(sim)), 1)
	assert_eq(_world(sim).agents[AGENT], "gone")
	assert_false(_world(sim).known.has(SIGIL))


func test_harm_comes_to_the_pursuer() -> void:
	for harm: String in ["hurt", "badly_hurt"]:
		var sim := _at_the_desk(func(content: Dictionary) -> void:
			_results(content)[0]["min_margin"] = -99
			_results(content)[0]["harm"] = harm)
		var pursuer := _pursuer(sim)
		_chase(sim, pursuer)
		var from_the_chase := pursuer.conditions.filter(func(cond: Dictionary) -> bool: return cond["source"] == "chase:quiet_stranger")
		assert_eq(from_the_chase.map(func(cond: Dictionary) -> String: return cond["id"]), [harm], "%s: the general condition" % harm)
		assert_true(pursuer.alive)


func test_a_deadly_chase_is_a_death_in_town() -> void:
	var sim := _at_the_desk(func(content: Dictionary) -> void:
		_results(content)[0]["min_margin"] = -99
		_results(content)[0]["harm"] = "dead")
	var pursuer := _pursuer(sim)
	_chase(sim, pursuer)
	assert_false(pursuer.alive)
	assert_false(pursuer.on_roster)
	var deaths := sim.notices.filter(func(notice: Dictionary) -> bool: return notice["type"] == "died_in_town")
	assert_eq(deaths.map(func(notice: Dictionary) -> String: return notice["id"]), [pursuer.id])


func test_a_dropped_piece_is_left_at_the_counter_and_teaches_by_appraisal() -> void:
	var sim := _at_the_desk(func(content: Dictionary) -> void:
		_results(content)[0]["min_margin"] = -99
		_results(content)[0]["item"] = "A black glove, ash in its seams")
	_chase(sim, _pursuer(sim))
	var id := PlotContent.chase_find_id("barrow_rising", STRANGER, 0)
	var stored := sim.armoury.filter(func(entry: Dictionary) -> bool: return entry["item"] == id)
	assert_eq(stored.size(), 1)
	assert_eq(stored[0]["room"], "desk", "at the counter")
	var item := sim.data.item_def(id)
	assert_eq([item["name"], item["plot_kind"], item["plot_fact"], item["value"]],
		["A black glove, ash in its seams", "evidence", SIGIL, 0])
	assert_eq(sim.data.item_def(PlotContent.chase_find_id("barrow_rising", STRANGER, 1)), {},
		"a result with no item drops nothing")


# --- Caught agents ---------------------------------------------------------------------


func test_a_caught_agent_is_questioned_at_the_desk_the_next_morning() -> void:
	var sim := _at_the_desk(func(content: Dictionary) -> void:
		_results(content)[0]["min_margin"] = -99
		_results(content)[0]["agent_status"] = "caught")
	_chase(sim, _pursuer(sim))
	assert_eq(_world(sim).agents[AGENT], "caught")
	assert_eq(_world(sim).held[AGENT], {"day": sim.calendar.day, "questioned": false, "plot": "barrow_rising"})
	assert_false(_world(sim).visits.has("held_" + AGENT), "not today")
	sim.end_day()
	assert_eq(sim.view()["visitors"], [{"id": "held_" + AGENT, "key": HELD_KEY, "name": "Absalom Grieve",
		"figure": "Merchant"}], "named, brought by the watch")
	assert_eq(_texts(sim, HELD_KEY), ["The watch bring Absalom Grieve to the desk in irons, to be asked what they know.",
		"Grieve smiles at the bars as if they were an old joke. \"She'll not miss me.\""])
	assert_eq(_choice_ids(sim, HELD_KEY), ["held/%s/done" % AGENT], "no chase for someone in irons")
	assert_false(_world(sim).known.has(COIN))
	assert_true(sim.choose(HELD_KEY, "held/%s/done" % AGENT)["ok"])
	var known: Dictionary = _world(sim).known[COIN]
	assert_eq([known["how"], known["confidence"], known["from"]], ["questioned", "reported", "held:" + AGENT])
	assert_eq(CaseNotes.from_words(sim, known), "Questioned at the desk")
	assert_true(_world(sim).held[AGENT]["questioned"])
	assert_eq(_events(sim, "plot_visit").back(), {"plot": "barrow_rising", "beat": "", "visitor": AGENT,
		"answer": "questioned"})
	sim.end_day()
	assert_false(_world(sim).visits.has("held_" + AGENT), "once")


func test_a_held_agent_nobody_hears_is_still_there_the_next_day() -> void:
	var sim := _at_the_desk(func(content: Dictionary) -> void:
		_results(content)[0]["min_margin"] = -99
		_results(content)[0]["agent_status"] = "caught")
	_chase(sim, _pursuer(sim))
	sim.end_day()
	sim.end_day()
	assert_true(_world(sim).visits.has("held_" + AGENT))
	assert_false(sim.conversation_view(HELD_KEY)["ended"])
	assert_false(_world(sim).held[AGENT]["questioned"])


func test_without_a_written_questioning_the_facts_come_at_once() -> void:
	var sim := _at_the_desk(func(content: Dictionary) -> void:
		_results(content)[0]["min_margin"] = -99
		_results(content)[0]["agent_status"] = "caught"
		P.villain_in(content)["agents"][0]["if_caught"]["scene"] = [])
	_chase(sim, _pursuer(sim))
	assert_false(_world(sim).known.has(COIN), "not the same day")
	sim.end_day()
	assert_false(_world(sim).visits.has("held_" + AGENT))
	assert_eq(_world(sim).known[COIN]["how"], "questioned")
	assert_true(_world(sim).held[AGENT]["questioned"])


func test_a_band_can_catch_an_agent_too() -> void:
	var sim := P.plot_sim(SEED)
	P.play_to(sim, 10)
	var plot := PlotContent.plot(sim.data, "barrow_rising")
	PlotResults.apply_effects(sim, plot, PlotContent.beat(plot, "hollin_graves"),
		{"flags": [], "tracks": {}, "awareness": 0, "agent_status": {AGENT: "caught"}, "hall_talk": []})
	assert_eq(_world(sim).held[AGENT]["day"], 10)
	sim.end_day()
	assert_true(_world(sim).visits.has("held_" + AGENT))


# --- The day's end, saving, and no plots ---------------------------------------------


func test_a_stranger_nobody_hears_leaves_at_the_days_end_as_let_go() -> void:
	var sim := _at_the_desk()
	sim.end_day()
	assert_false(_world(sim).visits.has(STRANGER))
	assert_true(_world(sim).has_flag("grieve_let_go"))
	assert_eq(_events(sim, "plot_visit"), [{"plot": "barrow_rising", "beat": STRANGER, "visitor": AGENT, "answer": "unheard"}])
	assert_has(sim.day_log, PlotVisits.LINES["unheard"])
	assert_false(sim.conversations.has(KEY), "the talk is let go of the next morning")


func test_a_save_with_the_stranger_at_the_desk_loads_and_plays_on() -> void:
	var sim := _at_the_desk()
	var back := SaveFile.unpack(SaveFile.pack(sim.snapshot(), {}, "x"), "x")
	var data := _data()
	assert_eq(SaveFile.missing(back["game"], data), [] as Array[String])
	var loaded := Simulation.from_save(data, back["game"])
	assert_eq(JSON.stringify(loaded.conversation_view(KEY)), JSON.stringify(sim.conversation_view(KEY)))
	assert_true(loaded.choose(KEY, AT + "/line/counter/1")["ok"])
	assert_true(sim.choose(KEY, AT + "/line/counter/1")["ok"])
	assert_eq(JSON.stringify(loaded.snapshot()), JSON.stringify(sim.snapshot()), "the same game")


func test_the_graph_is_made_from_the_scenes() -> void:
	var data := _data()
	assert_false(data.dialogs.has(PlotVisits.GRAPH))
	Simulation.new(data, SEED)
	var nodes := PlotVisits.graph_nodes(data)
	for id: String in [AT + "/line/door", AT + "/line/counter", AT + "/line/why", AT + "/exit", AT + "/send", AT + "/gone",
			AT + "/chased", "held/%s/in" % AGENT, "held/%s/line/cell" % AGENT, "held/%s/done" % AGENT, "rest"]:
		assert_true(nodes.has(id), id)
	assert_eq(nodes[AT + "/line/door"]["next"], AT + "/line/counter")
	assert_eq(nodes[AT + "/line/why"]["next"], AT + "/exit", "a line with no next goes to the exit")
	assert_eq(nodes[AT + "/line/counter"]["choices"][0]["effects"], [{"reveal": "stranger_paid_masses"},
		{"set_flags": ["grieve_was_asked"]}])
	assert_true(data.dialogs.has(PlotVisits.GRAPH), "made when the game is made")


func test_nothing_comes_without_plots() -> void:
	var data := H.content_data()
	var sim := Simulation.new(data, SEED)
	assert_false(data.dialogs.has(PlotVisits.GRAPH), "plots off: no graph, though the game's villain has a questioning")
	P.play_to(sim, 20)
	assert_false(sim.view().has("visitors"))
	data.plots.clear()
	data.villains.clear()
	assert_eq(PlotVisits.graph_nodes(data), {}, "no content, no graph")
