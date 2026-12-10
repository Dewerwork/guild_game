extends GutTest
## The clerk's case notes (plot P3 brief, section 9): a fact learned and how
## sure the clerk is of it, rising with a second source; staleness; the
## page, grouped by place, newest first; and nothing of it without a plot
## (FCT-2, FCT-3, FCT-5, FCT-6, PB57, PB58, PB61).

const PlotHelpers := preload("res://tests/plot_helpers.gd")

const PLOT := "barrow_rising"


func _sim(change: Callable = func(_content: Dictionary) -> void: pass) -> Simulation:
	var sim := Simulation.new(PlotHelpers.plot_content_with(change,
		PlotHelpers.plot_data({"calendar.months_in_campaign": 6})), 1)
	PlotHelpers.play_days(sim, 1)
	assert_not_null(sim.plot_world)
	return sim


func _known(sim: Simulation, key: String) -> Dictionary:
	return (sim.plot_world as PlotWorld).known.get(key, {})


func test_a_fact_is_written_down_at_the_confidence_given() -> void:
	var sim := _sim()
	CaseNotes.learn(sim, "barrow_rising/cold_marks", CaseNotes.NOTICED, "tamsin", "reported", "Hollin")
	var entry := _known(sim, "barrow_rising/cold_marks")
	assert_eq([entry["how"], entry["from"], entry["day"], entry["confidence"], entry["sources"], entry["stale"]],
		[CaseNotes.NOTICED, "tamsin", sim.calendar.day, "reported", ["tamsin"], false])
	assert_eq(PlotHelpers.plot_events(sim, "plot_fact_learned").map(func(e: Dictionary) -> Dictionary: return e["facts"]),
		[{"plot": PLOT, "fact": "cold_marks", "how": CaseNotes.NOTICED, "confidence": "reported"}])


func test_a_second_source_raises_it_and_a_lower_one_never_lowers_it() -> void:
	# FCT-3.
	var sim := _sim()
	var key := "barrow_rising/cold_marks"
	CaseNotes.learn(sim, key, CaseNotes.NOTICED, "a", "hearsay")
	CaseNotes.learn(sim, key, CaseNotes.NOTICED, "a", "hearsay")
	assert_eq(str(_known(sim, key)["confidence"]), "hearsay", "the same source counts once")
	CaseNotes.learn(sim, key, CaseNotes.NOTICED, "b", "hearsay")
	assert_eq(str(_known(sim, key)["confidence"]), "likely", "hearsay from two: likely")
	CaseNotes.learn(sim, key, CaseNotes.NOTICED, "c", "reported")
	assert_eq(str(_known(sim, key)["confidence"]), "reported")
	CaseNotes.learn(sim, key, CaseNotes.NOTICED, "d", "reported")
	assert_eq(str(_known(sim, key)["confidence"]), "confirmed", "reported by two")
	CaseNotes.learn(sim, key, CaseNotes.NOTICED, "e", "hearsay")
	assert_eq(str(_known(sim, key)["confidence"]), "confirmed", "never lowered")
	assert_eq(_known(sim, key)["sources"], ["a", "b", "c", "d", "e"])


func test_a_fact_that_does_not_exist_is_not_written() -> void:
	var sim := _sim()
	CaseNotes.learn(sim, "barrow_rising/no_such_fact", CaseNotes.NOTICED, "a", "reported")
	assert_true((sim.plot_world as PlotWorld).known.is_empty())


func test_a_fact_goes_stale_when_its_flag_is_set() -> void:
	# FCT-6.
	var sim := _sim(func(content: Dictionary) -> void:
		for fact: Dictionary in PlotHelpers.beat_in(content, PLOT, "hollin_graves")["facts"]:
			if fact["id"] == "cold_marks":
				fact["stale_after"] = "hollin_graves_salted")
	CaseNotes.learn(sim, "barrow_rising/cold_marks", CaseNotes.NOTICED, "a", "reported")
	sim.end_day()
	assert_false(bool(_known(sim, "barrow_rising/cold_marks")["stale"]))
	(sim.plot_world as PlotWorld).flags["hollin_graves_salted"] = sim.calendar.day
	sim.end_day()
	assert_true(bool(_known(sim, "barrow_rising/cold_marks")["stale"]))
	assert_true(bool(sim.view()["case_notes"][0]["lines"][0]["stale"]), "struck through on the page")


func test_the_page_groups_by_place_newest_first() -> void:
	# FCT-5, 9.3: the region map's name, else the town place's, else not placed.
	var sim := _sim(func(content: Dictionary) -> void:
		for fact: Dictionary in PlotHelpers.beat_in(content, PLOT, "hollin_graves")["facts"]:
			if fact["id"] == "cold_marks":
				fact["region_place"] = "hollin")
	assert_eq(sim.view()["case_notes"], [], "nothing known yet")
	var who: Adventurer = sim.adventurers[0]
	CaseNotes.learn(sim, "barrow_rising/binding_stone", CaseNotes.NOTICED, who.id, "reported", "Hollin")
	CaseNotes.learn(sim, "barrow_rising/from_below", CaseNotes.NOTICED, who.id, "reported")
	sim.end_day()
	sim.end_day()
	CaseNotes.learn(sim, "barrow_rising/cold_marks", CaseNotes.APPRAISED, CaseNotes.APPRAISAL, "confirmed")
	var page: Array = sim.view()["case_notes"]
	assert_eq(page.map(func(group: Dictionary) -> String: return group["place"]),
		[str(PlotContent.region_places()["hollin"]), "Not placed", str(sim.data.place_def("country_round")["name"])],
		"places by their newest fact, then by name")
	var cold: Dictionary = page[0]["lines"][0]
	assert_eq([cold["text"], cold["sure"], cold["from"], cold["ago"]],
		["Frost marks on the grass around each opened grave, in high summer.", "Confirmed", "Appraised in the Magic Room",
			"today"])
	var stone: Dictionary = page[2]["lines"][0]
	assert_eq([stone["sure"], stone["from"], stone["ago"]], ["Reported", "%s, back from Hollin" % who.name, "two days ago"])


func test_the_page_and_the_hall_talk_are_not_there_without_a_plot() -> void:
	# TST-2, PB61.
	var sim := Simulation.new(PlotHelpers.H.content_data(), 1)
	var view := sim.view()
	assert_false(view.has("case_notes"))
	assert_false(view.has("passing"))
	CaseNotes.learn(sim, "barrow_rising/cold_marks", CaseNotes.NOTICED, "a", "reported")
	assert_null(sim.plot_world)
