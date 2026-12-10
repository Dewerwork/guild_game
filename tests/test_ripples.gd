extends GutTest
## Ripples (plot P5 brief): placed at the week's end up to the stage's cap,
## chosen by weight, clearer under pressure; active by route, progress,
## flags, times and cooldown; the nudge on placing; a quest ripple waiting
## for an ordinary job that matches it and lapsing if none comes; each
## surface showing and teaching at its clarity's confidence, from its own
## source; what waits dropped when the plot ends; saved and loaded; nothing
## without plots (RIP-1 to RIP-7, FCT-3).

const H := preload("res://tests/helpers.gd")
const PlotHelpers := preload("res://tests/plot_helpers.gd")

const PLOT := "barrow_rising"
const CARTS := "night_carts"
const REEVE := "reeve_notice"
const WELL := "cold_well"
const STONES_FACT := "barrow_rising/stones_carted_north"
const WELL_FACT := "barrow_rising/sour_well_water"


func _sim(change: Callable = func(_content: Dictionary) -> void: pass) -> Simulation:
	return Simulation.new(PlotHelpers.plot_content_with(change,
		PlotHelpers.plot_data({"calendar.months_in_campaign": 6})), 1)


func _world(sim: Simulation) -> PlotWorld:
	return sim.plot_world


func _plot(sim: Simulation) -> Dictionary:
	return PlotContent.plot(sim.data, PLOT)


static func _ripple_in(content: Dictionary, id: String) -> Dictionary:
	for ripple: Dictionary in PlotHelpers.plot_in(content, PLOT)["ripples"]:
		if ripple["id"] == id:
			return ripple
	return {}


func _ids(ripples: Array) -> Array:
	return ripples.map(func(ripple: Dictionary) -> String: return str(ripple["id"]))


## A quest from the ordinary pool, made as the intake makes one, under an id
## of its own.
func _quest(sim: Simulation, def_id: String) -> Quest:
	var quest := Quest.from_def(sim.data.quest_def(def_id), sim.data, sim.calendar.day, "%s_ripple_test" % def_id)
	sim.quests[quest.id] = quest
	return quest


## A ripple waiting since yesterday at a clarity.
func _waiting(sim: Simulation, ripple_id: String, clarity: String, attach: String = Ripples.QUEST) -> void:
	_world(sim).ripples_waiting.append({"plot": PLOT, "ripple": ripple_id, "clarity": clarity,
		"day": sim.calendar.day - 1, "attach": attach})


## A party back from a quest, having reached the job, its lead the first of
## the roster.
func _party_on(sim: Simulation, quest: Quest) -> Party:
	var party := Party.new()
	party.id = 900
	party.quest_id = quest.id
	party.member_ids.append(sim.adventurers[0].id)
	party.lead_id = sim.adventurers[0].id
	party.reached_work = true
	return party


# --- Pressure and confidence (RIP-3, RIP-6) -------------------------------------------


func test_pressure_sets_the_clarity() -> void:
	# RIP-3, PB91: active ÷ cap up to 1 faint, up to 2 clear, over 2 plain.
	assert_eq(Ripples.clarity_for(1, 1), "faint")
	assert_eq(Ripples.clarity_for(2, 2), "faint")
	assert_eq(Ripples.clarity_for(3, 2), "clear")
	assert_eq(Ripples.clarity_for(4, 2), "clear")
	assert_eq(Ripples.clarity_for(5, 2), "plain")
	assert_eq(Ripples.clarity_for(3, 1), "plain")


func test_each_clarity_teaches_at_its_confidence() -> void:
	# RIP-6.
	assert_eq(Ripples.confidence("faint"), "hearsay")
	assert_eq(Ripples.confidence("clear"), "likely")
	assert_eq(Ripples.confidence("plain"), "reported")


# --- Active (RIP-1; PB89) -----------------------------------------------------------------


func test_a_ripple_is_active_on_its_route_within_its_progress() -> void:
	var sim := _sim()
	assert_eq(_ids(Ripples.active(sim, _plot(sim))), [CARTS],
		"the carts on the route in use; the reeve's notice waits for 40%, the well for its route")
	PlotHelpers.running(sim)["tracks"]["risen_dead"]["route"] = "dead_livestock"
	assert_eq(_ids(Ripples.active(sim, _plot(sim))), [WELL], "the well once its route is in use")


func test_a_ripple_is_active_only_while_its_flags_hold() -> void:
	var sim := _sim(func(content: Dictionary) -> void:
		_ripple_in(content, CARTS)["requires"] = ["hollin_graves_salted"])
	assert_eq(Ripples.active(sim, _plot(sim)), [] as Array[Dictionary])
	_world(sim).flags["hollin_graves_salted"] = sim.calendar.day
	assert_eq(_ids(Ripples.active(sim, _plot(sim))), [CARTS])
	var excluded := _sim(func(content: Dictionary) -> void:
		_ripple_in(content, CARTS)["excludes"] = ["hollin_graves_salted"])
	_world(excluded).flags["hollin_graves_salted"] = excluded.calendar.day
	assert_eq(Ripples.active(excluded, _plot(excluded)), [] as Array[Dictionary])


func test_a_ripple_used_up_cooling_down_or_waiting_is_not_active() -> void:
	var sim := _sim()
	var key := Ripples.key(PLOT, CARTS)
	_world(sim).ripples[key] = {"times": 2, "last_day": -30}
	assert_eq(Ripples.active(sim, _plot(sim)), [] as Array[Dictionary], "used up: max_times 2")
	_world(sim).ripples[key] = {"times": 1, "last_day": sim.calendar.day - 13}
	assert_eq(Ripples.active(sim, _plot(sim)), [] as Array[Dictionary], "cooling down: 14 days")
	_world(sim).ripples[key] = {"times": 1, "last_day": sim.calendar.day - 14}
	assert_eq(_ids(Ripples.active(sim, _plot(sim))), [CARTS], "cooled")
	_waiting(sim, CARTS, "faint")
	assert_eq(Ripples.active(sim, _plot(sim)), [] as Array[Dictionary], "already placed and waiting")


func test_no_limit_with_max_times_0() -> void:
	var sim := _sim(func(content: Dictionary) -> void: _ripple_in(content, CARTS)["max_times"] = 0)
	_world(sim).ripples[Ripples.key(PLOT, CARTS)] = {"times": 40, "last_day": -30}
	assert_eq(_ids(Ripples.active(sim, _plot(sim))), [CARTS])


# --- Placing (RIP-2, RIP-7; PB89, PB90) ------------------------------------------------------


func test_the_week_places_up_to_the_cap_and_writes_it() -> void:
	var sim := _sim()
	Ripples.place(sim, _plot(sim))
	assert_eq(_world(sim).ripples_waiting, [{"plot": PLOT, "ripple": CARTS, "clarity": "faint",
		"day": sim.calendar.day, "attach": Ripples.QUEST}], "one active, cap 1: faint, waiting for a job")
	var placed := PlotHelpers.plot_events(sim, "ripple_placed")
	assert_eq(placed.size(), 1)
	assert_eq(placed[0]["facts"], {"plot": PLOT, "ripple": CARTS, "clarity": "faint", "attach": Ripples.QUEST})
	assert_eq(placed[0]["people"], {}, "about no one")


func test_more_active_than_the_cap_comes_clearer_and_the_cap_holds() -> void:
	var sim := _sim(func(content: Dictionary) -> void:
		_ripple_in(content, REEVE)["progress"] = [0, 100])
	Ripples.place(sim, _plot(sim))
	var waiting := _world(sim).ripples_waiting
	assert_eq(waiting.size(), 1, "cap 1")
	assert_eq(str(waiting[0]["clarity"]), "clear", "two active over a cap of 1")


func test_a_cap_of_0_places_nothing() -> void:
	var sim := _sim(func(content: Dictionary) -> void:
		for stage: Dictionary in PlotHelpers.plot_in(content, PLOT)["stages"]:
			stage["ripple_cap"] = 0)
	Ripples.place(sim, _plot(sim))
	assert_eq(_world(sim).ripples_waiting, [])
	assert_eq(PlotHelpers.plot_events(sim, "ripple_placed"), [] as Array[Dictionary])


func test_the_choice_is_by_weight_on_the_plot_stream() -> void:
	# The same seed and day draw the same; a weight of 1 against 50 is rarely chosen.
	var heavy := func(content: Dictionary) -> void:
		_ripple_in(content, REEVE)["progress"] = [0, 100]
		_ripple_in(content, REEVE)["weight"] = 50
	var data := PlotHelpers.plot_content_with(heavy, PlotHelpers.plot_data())
	var reeve := 0
	for each_seed: int in range(1, 11):
		var sim := Simulation.new(data, each_seed)
		Ripples.place(sim, _plot(sim))
		var again := Simulation.new(data, each_seed)
		Ripples.place(again, _plot(again))
		assert_eq(_world(sim).ripples_waiting, _world(again).ripples_waiting, "seed %d draws the same" % each_seed)
		if str(_world(sim).ripples_waiting[0]["ripple"]) == REEVE:
			reeve += 1
	assert_gt(reeve, 7, "the heavy one nearly always")


func test_the_nudge_is_applied_when_placed() -> void:
	# RIP-7, PB90: on the ripple's own route for its track, on the route in use for another.
	var sim := _sim(func(content: Dictionary) -> void:
		_ripple_in(content, CARTS)["track_nudge"] = {"risen_dead": 2, "binding_power": 1})
	var tracks: Dictionary = PlotHelpers.running(sim)["tracks"]
	var dead := int(tracks["risen_dead"]["value"])
	var power := int(tracks["binding_power"]["value"])
	Ripples.place(sim, _plot(sim))
	assert_eq(int(tracks["risen_dead"]["value"]), dead + 2)
	assert_eq(int(tracks["risen_dead"]["by_route"].get("hollin_dead", 0)), 2)
	assert_eq(int(tracks["binding_power"]["value"]), power + 1)
	assert_eq(int(tracks["binding_power"]["by_route"].get(str(tracks["binding_power"]["route"]), 0)), 1,
		"on the route in use")


func test_the_week_end_places_and_the_finale_stops_it() -> void:
	var sim := _sim()
	PlotHelpers.play_to(sim, 7)
	sim.end_day()
	assert_eq(PlotHelpers.plot_events(sim, "ripple_placed").size(), 1, "placed at the first week's end")
	var finale_set := _sim()
	PlotHelpers.running(finale_set)["finale"] = {"set_day": 1, "night": 99}
	PlotHelpers.play_to(finale_set, 8)
	assert_eq(PlotHelpers.plot_events(finale_set, "ripple_placed"), [] as Array[Dictionary],
		"never once the finale is set")


# --- Waiting for a job (RIP-4; PB92) -------------------------------------------------------


func test_a_quest_ripple_attaches_to_a_matching_ordinary_quest_from_the_next_day() -> void:
	var sim := _sim()
	var goats := _quest(sim, "q001")
	_world(sim).ripples_waiting.append({"plot": PLOT, "ripple": CARTS, "clarity": "clear", "day": sim.calendar.day,
		"attach": Ripples.QUEST})
	Ripples.attach(sim, goats)
	assert_eq(_world(sim).ripples_on, {}, "not on the day it was placed")
	_world(sim).ripples_waiting[0]["day"] = sim.calendar.day - 1
	Ripples.attach(sim, goats)
	assert_eq(_world(sim).ripples_on, {goats.id: {"plot": PLOT, "ripple": CARTS, "clarity": "clear", "settled": false}},
		"the goats are beasts")
	assert_eq(_world(sim).ripples_waiting, [])
	assert_eq(_world(sim).ripples[Ripples.key(PLOT, CARTS)], {"times": 1, "last_day": sim.calendar.day},
		"surfaced when it attached")


func test_a_quest_must_match_every_attach_field_given() -> void:
	var sim := _sim()
	var goats := _quest(sim, "q001")
	var match_on := func(fields: Dictionary) -> bool:
		var attach := {"to": "quest", "tags": [], "place": "", "road": "", "client": ""}
		attach.merge(fields, true)
		return Ripples.matches(sim, goats, attach)
	assert_true(match_on.call({}), "nothing asked")
	assert_true(match_on.call({"tags": ["undead", "beasts"]}), "any tag")
	assert_false(match_on.call({"tags": ["undead"]}))
	assert_true(match_on.call({"road": goats.road}))
	assert_false(match_on.call({"road": "no_such_road"}))
	assert_true(match_on.call({"client": goats.client_id}))
	assert_false(match_on.call({"client": "nobody_at_all"}))
	assert_false(match_on.call({"place": "temple"}), "the goats have no place")
	assert_false(match_on.call({"tags": ["beasts"], "road": "no_such_road"}), "every field")


func test_one_ripple_a_quest_and_never_a_plot_quest() -> void:
	var sim := _sim(func(content: Dictionary) -> void: _ripple_in(content, CARTS)["attach"]["tags"] = [])
	var goats := _quest(sim, "q001")
	_waiting(sim, CARTS, "faint")
	_waiting(sim, CARTS, "plain")
	Ripples.attach(sim, goats)
	Ripples.attach(sim, goats)
	assert_eq(_world(sim).ripples_on.size(), 1)
	assert_eq(str(_world(sim).ripples_on[goats.id]["clarity"]), "faint", "the first placed first")
	var plot_quest := Quest.new()
	plot_quest.id = "plot:barrow_rising:hollin_graves:graves"
	plot_quest.def_id = plot_quest.id
	Ripples.attach(sim, plot_quest)
	assert_false(_world(sim).ripples_on.has(plot_quest.id))


func test_a_quest_ripple_lapses_after_its_days_counting_nothing() -> void:
	var sim := _sim()
	var days := sim.tuning.get_int("plots.ripple_days")
	_world(sim).ripples_waiting.append({"plot": PLOT, "ripple": CARTS, "clarity": "faint",
		"day": sim.calendar.day - days, "attach": Ripples.QUEST})
	Ripples.morning(sim)
	assert_eq(_world(sim).ripples_waiting.size(), 1, "still waiting on its last day")
	_world(sim).ripples_waiting[0]["day"] = sim.calendar.day - days - 1
	Ripples.morning(sim)
	assert_eq(_world(sim).ripples_waiting, [], "lapsed")
	assert_false(_world(sim).ripples.has(Ripples.key(PLOT, CARTS)), "never counted")


func test_ordinary_slips_at_the_intake_take_a_waiting_ripple() -> void:
	var sim := _sim(func(content: Dictionary) -> void: _ripple_in(content, CARTS)["attach"]["tags"] = [])
	_world(sim).ripples_waiting.append({"plot": PLOT, "ripple": CARTS, "clarity": "faint", "day": sim.calendar.day,
		"attach": Ripples.QUEST})
	assert_true(PlotHelpers.play_until(sim, func(s: Simulation) -> bool: return not _world(s).ripples_on.is_empty(), 4),
		"an ordinary client came in and took it")
	var quest_id := str(_world(sim).ripples_on.keys()[0])
	assert_true(sim.intake.has(quest_id))
	assert_false(Quest.is_plot_def((sim.quests[quest_id] as Quest).def_id))


# --- The surfaces (RIP-5, RIP-6; PB93 to PB98) ------------------------------------------------


func test_the_question_is_on_the_clients_sheet_and_teaches_at_its_clarity() -> void:
	var sim := _sim(func(content: Dictionary) -> void: _ripple_in(content, CARTS)["attach"]["tags"] = [])
	_world(sim).ripples_waiting.append({"plot": PLOT, "ripple": CARTS, "clarity": "clear", "day": sim.calendar.day,
		"attach": Ripples.QUEST})
	assert_true(PlotHelpers.play_until(sim, func(s: Simulation) -> bool: return not _world(s).ripples_on.is_empty(), 4))
	var quest_id := str(_world(sim).ripples_on.keys()[0])
	sim.see_client(quest_id)
	var key := Simulation.intake_key(quest_id)
	var view := sim.conversation_view(key)
	assert_true(view.has("approaches"), "the dial, for the question")
	var asked: Array = (view["choices"] as Array).filter(func(choice: Dictionary) -> bool:
		return str(choice["id"]) == "slip:ripple:" + CARTS)
	assert_eq(asked.size(), 1)
	assert_eq(str(asked[0]["text"]), "Ask about the road out.")
	assert_false(bool(asked[0]["long"]))
	var before := (view["transcript"] as Array).size()
	assert_true(sim.ask(key, "slip:ripple:" + CARTS, "businesslike")["ok"])
	var said: Array = (sim.conversation_view(key)["transcript"] as Array).slice(before)
	assert_eq(str(said[0]["text"]), "You ask about the road out.")
	assert_string_starts_with(str(said[1]["text"]), "There's been carts on it at night")
	var known: Dictionary = _world(sim).known[STONES_FACT]
	assert_eq([known["how"], known["confidence"]], [CaseNotes.HEARD, "likely"])
	assert_false(sim.ask(key, "slip:ripple:" + CARTS, "warm")["ok"], "asked once")


func test_the_line_and_the_find_come_at_the_first_debrief_that_reached_the_job() -> void:
	var sim := _sim()
	var goats := _quest(sim, "q001")
	_world(sim).ripples_on[goats.id] = {"plot": PLOT, "ripple": CARTS, "clarity": "plain", "settled": false}
	var away := _party_on(sim, goats)
	away.reached_work = false
	assert_eq(Ripples.settle(sim, away, goats, {}), {}, "nothing for a party that never got there")
	var party := _party_on(sim, goats)
	var parts := Ripples.settle(sim, party, goats, {})
	var line: Dictionary = parts["plot_observations"][0]
	assert_eq(line["who"], party.lead_id, "said by the lead")
	assert_string_starts_with(str(line["text"]), "Somebody's carting stone")
	assert_eq([line["fact"], line["asked"], line["confidence"]], [STONES_FACT, false, "reported"])
	var find_id := PlotContent.ripple_find_id(PLOT, CARTS, "plain")
	assert_eq(parts["plot_held"], [find_id])
	assert_eq(Ripples.settle(sim, _party_on(sim, goats), goats, {}), {}, "once")
	party.report = {"plot_observations": parts["plot_observations"]}
	line["told"] = true
	PlotResults.heard(sim, party)
	assert_eq([_world(sim).known[STONES_FACT]["how"], _world(sim).known[STONES_FACT]["confidence"]],
		[CaseNotes.NOTICED, "reported"])


func test_the_find_is_evidence_whose_appraisal_teaches_at_its_clarity() -> void:
	var sim := _sim()
	var faint := sim.data.item_def(PlotContent.ripple_find_id(PLOT, CARTS, "faint"))
	assert_eq([faint["name"], faint["plot_kind"], faint["plot_fact"], faint["plot_confidence"]],
		["A chip of grey stone", "evidence", STONES_FACT, "hearsay"], "words are its name")
	var clear := sim.data.item_def(PlotContent.ripple_find_id(PLOT, CARTS, "clear"))
	assert_eq([clear["name"], clear["value"]], ["A chip of carved grey stone", 0])
	CaseNotes.appraised(sim, faint)
	assert_eq([_world(sim).known[STONES_FACT]["how"], _world(sim).known[STONES_FACT]["confidence"]],
		[CaseNotes.APPRAISED, "hearsay"])
	assert_eq(sim.data.item_def(PlotContent.ripple_find_id(PLOT, "no_such_ripple", "faint")), {})


func test_a_lost_haul_brings_no_find() -> void:
	var sim := _sim()
	var goats := _quest(sim, "q001")
	_world(sim).ripples_on[goats.id] = {"plot": PLOT, "ripple": CARTS, "clarity": "faint", "settled": false}
	var party := _party_on(sim, goats)
	party.loot_lost = true
	var parts := Ripples.settle(sim, party, goats, {})
	assert_false(parts.has("plot_held"))
	assert_eq((parts["plot_observations"] as Array).size(), 1, "the line all the same")


func test_gossip_is_overheard_from_tomorrow_and_teaches_when_heard() -> void:
	var sim := _sim()
	PlotHelpers.running(sim)["tracks"]["risen_dead"]["route"] = "dead_livestock"
	Ripples.place(sim, _plot(sim))
	var passing := _world(sim).passing
	assert_eq(passing.size(), 1)
	assert_eq(str(passing[0]["text"]), "Someone says the milk's been turning early out past the mill.")
	assert_true(sim.data.lines_generic["lines"].any(func(line: Dictionary) -> bool:
		return line["kind"] == Ripples.OVERHEARD and (line["text"] as Array).has(passing[0]["who"])),
		"said by one of the shared overheard lines")
	assert_eq(_world(sim).ripples[Ripples.key(PLOT, WELL)]["times"], 1, "surfaced when placed")
	sim.end_day()
	var index := int(sim.view()["passing"][0]["index"])
	assert_true(sim.hear_passing(index)["ok"])
	var known: Dictionary = _world(sim).known[WELL_FACT]
	assert_eq([known["how"], known["from"], known["confidence"]],
		[CaseNotes.OVERHEARD, Ripples.source(PLOT, WELL), "hearsay"])
	assert_eq(CaseNotes.from_words(sim, known), "Overheard in the hall")


func test_a_gossip_line_may_name_who_says_it() -> void:
	var sim := _sim(func(content: Dictionary) -> void:
		_ripple_in(content, WELL)["surfaces"]["gossip"]["faint"] = {"who": "A drover, at the counter",
			"text": "The milk's turning."})
	PlotHelpers.running(sim)["tracks"]["risen_dead"]["route"] = "dead_livestock"
	Ripples.place(sim, _plot(sim))
	assert_eq(str(_world(sim).passing[0]["who"]), "A drover, at the counter")


func test_a_notice_is_posted_the_next_morning_and_learned() -> void:
	var sim := _sim()
	PlotHelpers.running(sim)["progress"] = 50
	PlotHelpers.running(sim)["tracks"]["risen_dead"]["value"] = 12
	var plot := _plot(sim)
	PlotHelpers.running(sim)["stage"] = "the_dead_walk"
	Ripples.place(sim, plot)
	assert_true(_world(sim).ripples_waiting.any(func(waiting: Dictionary) -> bool: return waiting["ripple"] == REEVE))
	assert_false(_world(sim).known.has(WELL_FACT), "not before it is posted")
	sim.take_notices()
	Ripples.morning(sim)
	var posted := sim.take_notices().filter(func(notice: Dictionary) -> bool: return notice["type"] == Ripples.NOTICE)
	assert_eq(posted.size(), 1)
	assert_eq(str(_world(sim).known[WELL_FACT]["how"]), CaseNotes.READ)
	assert_eq(CaseNotes.from_words(sim, _world(sim).known[WELL_FACT]), "In the morning notices")
	assert_false(_world(sim).ripples_waiting.any(func(waiting: Dictionary) -> bool: return waiting["ripple"] == REEVE))


func test_one_ripple_is_one_source_however_often_it_is_heard() -> void:
	# PB97: hearsay from the same ripple twice stays hearsay.
	var sim := _sim()
	var key := WELL_FACT
	CaseNotes.learn(sim, key, CaseNotes.OVERHEARD, Ripples.source(PLOT, WELL), "hearsay")
	CaseNotes.learn(sim, key, CaseNotes.READ, Ripples.source(PLOT, WELL), "hearsay")
	assert_eq(str(_world(sim).known[key]["confidence"]), "hearsay")
	CaseNotes.learn(sim, key, CaseNotes.READ, Ripples.source(PLOT, REEVE), "hearsay")
	assert_eq(str(_world(sim).known[key]["confidence"]), "likely", "another ripple is another source")


# --- The plot's end, saving, and no plots ------------------------------------------------------


func test_what_waits_is_dropped_when_the_plot_ends() -> void:
	var sim := _sim()
	_waiting(sim, CARTS, "faint")
	_waiting(sim, REEVE, "faint", Ripples.MORNING)
	Ripples.ended(sim, PLOT)
	assert_eq(_world(sim).ripples_waiting, [])


func test_ripples_are_saved_and_loaded() -> void:
	var sim := _sim()
	var goats := _quest(sim, "q001")
	_waiting(sim, CARTS, "clear")
	_world(sim).ripples[Ripples.key(PLOT, WELL)] = {"times": 1, "last_day": 1}
	_world(sim).ripples_on[goats.id] = {"plot": PLOT, "ripple": CARTS, "clarity": "faint", "settled": false}
	var saved := SaveState.write(_world(sim))
	var loaded := PlotWorld.new()
	SaveState.read(loaded, saved)
	assert_eq(loaded.ripples, _world(sim).ripples)
	assert_eq(loaded.ripples_waiting, _world(sim).ripples_waiting)
	assert_eq(loaded.ripples_on, _world(sim).ripples_on)


func test_nothing_without_plots() -> void:
	var sim := Simulation.new(H.content_data(), 1)
	var goats := Quest.from_def(sim.data.quest_def("q001"), sim.data, 1, "q001_test")
	Ripples.attach(sim, goats)
	assert_eq(Ripples.on(sim, goats), {})
	assert_eq(Ripples.question(sim, goats), {})
	assert_eq(PlotInterview.questions(sim, goats), [])
