extends GutTest
## The clerk's map and the field notes (plot P11 brief; FCT-4, MAP-1, MAP-2,
## MAP-10, MRK-1, MRK-5, MRK-6, MRK-9): a fact that lands on the map is a
## marker at its place, a region place on its cell or a town place on the
## guild's; one that lands in the notes is in the field notes; both, both.
## The sample's binding stone lands on both, at a town place; its cold
## marks in the notes, changed where a rule needs it.

const P := preload("res://tests/plot_helpers.gd")
const TrackingBook := preload("res://ui/desk/tracking_book.gd")

const PLOT := "barrow_rising"
const COLD := "barrow_rising/cold_marks"
const COLD_TEXT := "Frost marks on the grass around each opened grave, in high summer."
const STONE := "barrow_rising/binding_stone"
const FROM_BELOW := "barrow_rising/from_below"
const HOLLIN := "hollin"


func _sim(change: Callable = Callable()) -> Simulation:
	var data := P.plot_data({"calendar.months_in_campaign": 6})
	if change.is_valid():
		data = P.plot_content_with(change, data)
	var sim := Simulation.new(data, 1)
	P.play_days(sim, 1)
	assert_not_null(sim.plot_world)
	return sim


func _cold_on_the_map(content: Dictionary) -> void:
	_cold(content)["lands"] = "map"
	_cold(content)["region_place"] = HOLLIN


func _cold(content: Dictionary) -> Dictionary:
	for fact: Dictionary in P.beat_in(content, PLOT, "hollin_graves")["facts"]:
		if fact["id"] == "cold_marks":
			return fact
	return {}


func _map(sim: Simulation) -> Dictionary:
	return sim.view()["clerk_map"]


func _notes_texts(sim: Simulation) -> Array:
	var out: Array = []
	for place: Dictionary in sim.view()["case_notes"]:
		for line: Dictionary in place["lines"]:
			out.append(str(line["text"]))
	return out


func _marker_texts(sim: Simulation) -> Array:
	var out: Array = []
	for place: Dictionary in _map(sim)["places"]:
		for marker: Dictionary in place["markers"]:
			out.append(str(marker["text"]))
	return out


# --- Where a fact lands (FCT-4) ---------------------------------------------------


func test_the_map_is_empty_until_a_fact_that_lands_on_it_is_known() -> void:
	var sim := _sim()
	assert_eq(_map(sim)["places"], [])
	assert_eq(_map(sim)["guild"], PlotContent.region_map()["guild"])
	CaseNotes.learn(sim, FROM_BELOW, CaseNotes.NOTICED, "someone", "reported")
	assert_eq(_map(sim)["places"], [], "a fact for the notes is not on the map")
	assert_eq(_notes_texts(sim).size(), 1)


func test_a_fact_on_the_map_only_is_not_in_the_field_notes() -> void:
	var sim := _sim(_cold_on_the_map)
	CaseNotes.learn(sim, COLD, CaseNotes.APPRAISED, CaseNotes.APPRAISAL, "confirmed")
	assert_eq(_notes_texts(sim), [])
	assert_eq(_marker_texts(sim), [COLD_TEXT])
	assert_true(CaseNotes.knows(sim, COLD), "the clerk knows it all the same (FCT-8)")


func test_a_fact_on_both_is_in_both() -> void:
	var sim := _sim()
	CaseNotes.learn(sim, STONE, CaseNotes.NOTICED, "someone", "reported")
	var text := str(CaseNotes.fact(sim.data, STONE)["text"])
	assert_eq(_notes_texts(sim), [text])
	assert_eq(_marker_texts(sim), [text])


# --- Markers (MAP-10, MRK-1, MRK-5, MRK-6, MRK-9) -------------------------------


func test_a_marker_sits_on_its_region_places_cell() -> void:
	var sim := _sim(_cold_on_the_map)
	CaseNotes.learn(sim, COLD, CaseNotes.APPRAISED, CaseNotes.APPRAISAL, "confirmed")
	var hollin: Dictionary = PlotContent.region_map()["places"][HOLLIN]
	var place: Dictionary = _map(sim)["places"][0]
	assert_eq([place["id"], place["name"], place["x"], place["y"], place["survey"]],
		[HOLLIN, hollin["name"], hollin["x"], hollin["y"], hollin["survey"]])
	var marker: Dictionary = place["markers"][0]
	assert_eq([marker["sure"], marker["confidence"], marker["from"], marker["ago"], marker["stale"], marker["spread"]],
		["Confirmed", "confirmed", "Appraised in the Magic Room", "today", false, 0])


func test_a_town_places_marker_sits_on_the_guilds_cell() -> void:
	var sim := _sim()
	CaseNotes.learn(sim, STONE, CaseNotes.NOTICED, "someone", "hearsay")
	var guild: Dictionary = PlotContent.region_map()["guild"]
	var place: Dictionary = _map(sim)["places"][0]
	assert_eq([place["id"], place["name"], place["x"], place["y"], place["survey"]],
		["country_round", str(sim.data.place_def("country_round")["name"]), guild["x"], guild["y"], ""])
	assert_eq(int(place["markers"][0]["spread"]), ClerkMap.SPREAD["hearsay"], "a rough area for hearsay")


func test_a_marker_narrows_as_the_clerk_grows_sure() -> void:
	var sim := _sim()
	var spreads: Array = []
	for each: Array in [["a", "hearsay"], ["b", "hearsay"], ["c", "reported"], ["d", "reported"]]:
		CaseNotes.learn(sim, STONE, CaseNotes.NOTICED, each[0], each[1])
		spreads.append(int(_map(sim)["places"][0]["markers"][0]["spread"]))
	assert_eq(spreads, [3, 2, 1, 0], "hearsay, likely, reported, confirmed")


func test_a_stale_marker_is_struck_and_still_there() -> void:
	var sim := _sim(func(content: Dictionary) -> void: _stale_cold(content))
	CaseNotes.learn(sim, COLD, CaseNotes.NOTICED, "a", "reported")
	(sim.plot_world as PlotWorld).flags["hollin_graves_salted"] = sim.calendar.day
	sim.end_day()
	var marker: Dictionary = _map(sim)["places"][0]["markers"][0]
	assert_eq([marker["text"], marker["stale"]], [COLD_TEXT, true])


func _stale_cold(content: Dictionary) -> void:
	_cold_on_the_map(content)
	_cold(content)["stale_after"] = "hollin_graves_salted"


func test_markers_and_places_newest_first() -> void:
	var sim := _sim(_cold_on_the_map)
	CaseNotes.learn(sim, STONE, CaseNotes.NOTICED, "a", "reported")
	sim.end_day()
	CaseNotes.learn(sim, COLD, CaseNotes.NOTICED, "a", "reported")
	var places: Array = _map(sim)["places"]
	assert_eq(places.map(func(place: Dictionary) -> String: return place["id"]), [HOLLIN, "country_round"])
	assert_eq(str(places[1]["markers"][0]["ago"]), "yesterday")


func test_an_unknown_fact_is_never_on_the_map() -> void:
	# TST-5, FCT-7: only what the clerk knows.
	var sim := _sim(_cold_on_the_map)
	var before := _map(sim)
	(sim.plot_world as PlotWorld).flags["hollin_graves_salted"] = sim.calendar.day
	assert_eq(_map(sim), before)
	assert_false(str(_map(sim)).contains(COLD_TEXT))


func test_no_map_without_a_plot() -> void:
	var sim := Simulation.new(P.H.content_data(), 1)
	assert_false(sim.view().has("clerk_map"))


# --- The checks -----------------------------------------------------------------


func test_a_fact_on_the_map_may_be_placed_by_its_region_place_alone() -> void:
	var data := P.plot_content_with(_cold_on_the_map, P.plot_data())
	assert_false(P.problems(data).any(func(line: String) -> bool: return line.contains("lands on the map")))
	data = P.plot_content_with(func(content: Dictionary) -> void: _cold(content)["lands"] = "map", P.plot_data())
	assert_true(P.problems(data).any(func(line: String) -> bool: return line.contains("lands on the map but has no place")))


# --- The tracking book ------------------------------------------------------------


func test_the_tracking_book_has_field_notes_and_the_map() -> void:
	var sim := _sim(_cold_on_the_map)
	var book := TrackingBook.new()
	add_child_autofree(book)
	book.open_book(sim.view())
	assert_null(book.find_child("MapPlace_0", true, false), "no map page before a marker")
	CaseNotes.learn(sim, COLD, CaseNotes.APPRAISED, CaseNotes.APPRAISAL, "confirmed")
	book.show_view(sim.view())
	assert_null(book.find_child("CasePlace_0", true, false), "nothing in the field notes")
	var marker := book.find_child("MapMarker_0_0", true, false) as Label
	assert_not_null(marker)
	assert_eq(marker.text, COLD_TEXT)
	assert_not_null(book.find_child("RequestForm", true, false), "the request form is offered from the map page")
	CaseNotes.learn(sim, STONE, CaseNotes.NOTICED, "a", "reported")
	book.show_view(sim.view())
	assert_not_null(book.find_child("CasePlace_0", true, false), "the field notes")
	assert_not_null(book.find_child("MapPlace_1", true, false), "two places on the map")
	assert_eq(book.find_children("RequestForm", "", true, false).size(), 1, "offered once")


func test_with_the_clerks_map_its_facts_are_drawn_on_it_not_written_out() -> void:
	var data := P.plot_data({"calendar.months_in_campaign": 6, "region.enabled": true, "route.enabled": true,
		"nav.enabled": true, "map.enabled": true})
	var sim := Simulation.new(P.plot_content_with(_cold_on_the_map, data), 1)
	P.play_days(sim, 1)
	CaseNotes.learn(sim, COLD, CaseNotes.APPRAISED, CaseNotes.APPRAISAL, "confirmed")
	var plot := (sim.region_map_view()["markers"] as Array).filter(func(mark: Dictionary) -> bool:
		return bool(mark.get("plot", false)))
	assert_eq(plot.size(), 1, "drawn on the clerk's map (MAP-10)")
	var said := str(plot[0]["texts"][0])
	assert_string_contains(said, COLD_TEXT)
	assert_string_contains(said, CaseNotes.sure_words("confirmed"), "how sure, as the page said")
	assert_eq(int(plot[0]["heard_day"]), sim.calendar.day, "when, for the age filter")
	var book := TrackingBook.new()
	add_child_autofree(book)
	book.open_book(sim.view())
	assert_null(book.find_child("MapPlace_0", true, false), "not written out in the tracking book")
	assert_not_null(book.find_child("RequestForm", true, false), "the request form still offered, from the field notes")
