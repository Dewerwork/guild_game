extends GutTest
## Passing talk (plot P3 brief, 8.7; PB59): a stranger's line at the counter
## end of the hall. A band's hall talk is up for plots.passing_days from the
## next morning; a plot's hall day on its plot day only; at most
## plots.passing_per_day a day, oldest first; heard once, as overheard talk
## (DEB-8, EFF-7).

const PlotHelpers := preload("res://tests/plot_helpers.gd")


func _sim() -> Simulation:
	var sim := PlotHelpers.plot_sim(1)
	PlotHelpers.play_days(sim, 1)
	assert_not_null(sim.plot_world, "the plot has started")
	return sim


func _whos(sim: Simulation) -> Array:
	return sim.view().get("passing", []).map(func(row: Dictionary) -> String: return row["who"])


func test_band_talk_is_up_for_three_days_from_the_next_morning() -> void:
	var sim := _sim()
	PlotResults.add_passing(sim, "A carter, at the counter", "Quiet on the Fenn road.")
	assert_eq(_whos(sim), [], "not today")
	for i: int in range(3):
		sim.end_day()
		assert_eq(_whos(sim), ["A carter, at the counter"], "day %d after" % (i + 1))
	sim.end_day()
	assert_eq(_whos(sim), [], "gone after three days")


func test_a_hall_day_is_heard_on_its_plot_day_only() -> void:
	# EFF-7: the sample's carter on plot day 30, the shepherd on day 31.
	var sim := _sim()
	var start := int(PlotHelpers.running(sim)["start_day"])
	PlotHelpers.play_to(sim, start + 28)
	assert_does_not_have(_whos(sim), "A carter, at the counter")
	sim.end_day()
	assert_eq(_whos(sim), ["A carter, at the counter"], "plot day 30")
	sim.end_day()
	assert_eq(_whos(sim), ["A shepherd from the downs, at the counter"], "plot day 31, and the carter gone")


func test_at_most_two_a_day_oldest_first() -> void:
	var sim := _sim()
	for who: String in ["First", "Second", "Third"]:
		PlotResults.add_passing(sim, who, "Words.")
	sim.end_day()
	assert_eq(_whos(sim), ["First", "Second"])


func test_a_line_is_heard_once_as_overheard_talk() -> void:
	var sim := _sim()
	PlotResults.add_passing(sim, "A weaver from Tanners' Row, at the counter", "The bells rang all week.")
	sim.end_day()
	var index := int(sim.view()["passing"][0]["index"])
	assert_false(sim.view()["passing"][0].has("text"), "only who says it, until it is heard")
	var heard := sim.hear_passing(index)
	assert_true(heard["ok"])
	var transcript: Array = heard["conversation"]["transcript"]
	assert_eq(transcript.map(func(line: Dictionary) -> String: return line["text"]),
		["A weaver from Tanners' Row, at the counter", "The bells rang all week."])
	assert_eq(str(transcript[0]["speaker"]), "narrator")
	assert_eq(_whos(sim), [], "heard")
	assert_false(sim.hear_passing(index)["ok"], "once")
	var noted := sim.knowledge.entries.filter(func(entry: Dictionary) -> bool:
		return entry["how"] == "overheard" and str(entry["conversation"]) == PlotResults.PASSING + str(index))
	assert_eq(noted.size(), 1)
	assert_true(str(noted[0]["words"]).contains("The bells rang all week."))
	assert_eq(sim.conversation_view(PlotResults.PASSING + str(index))["transcript"], transcript, "readable again")


func test_nothing_to_hear_without_a_plot() -> void:
	var sim := Simulation.new(PlotHelpers.H.content_data(), 1)
	assert_false(sim.view().has("passing"))
	assert_false(sim.hear_passing(0)["ok"])


# --- On the screen ---------------------------------------------------------------


const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const TrackingBook := preload("res://ui/desk/tracking_book.gd")


func test_the_hall_shows_a_mark_that_opens_the_line_in_the_talk_view() -> void:
	var main := MainScene.instantiate() as Main
	main.start_seed = 11
	main.stamp_seconds = 0.0
	main.use_settings = false
	main.skip_moves = true
	add_child_autofree(main)
	var sim := _sim()
	PlotResults.add_passing(sim, "A carter, at the counter", "Quiet on the Fenn road.")
	sim.end_day()
	main.use_simulation(sim)
	main.refresh()
	var index := int(sim.view()["passing"][0]["index"])
	var mark := main.hall.find_child("Passing_%d" % index, true, false) as BaseButton
	assert_not_null(mark, "a mark at the counter end")
	mark.pressed.emit()
	await wait_process_frames(2)
	assert_eq(main.view_manager.current(), "talk", "heard in the talk view")
	assert_eq(sim.view()["passing"], [], "heard once")
	main.hall.show_view(sim.view())
	await wait_process_frames(2)
	assert_null(main.hall.find_child("Passing_%d" % index, true, false), "its mark is gone from the hall")


func test_the_tracking_book_has_a_case_notes_page_once_a_fact_is_known() -> void:
	var sim := _sim()
	var book := TrackingBook.new()
	add_child_autofree(book)
	book.open_book(sim.view())
	assert_null(book.find_child("CasePlace_0", true, false), "no page before anything is known")
	CaseNotes.learn(sim, "barrow_rising/cold_marks", CaseNotes.APPRAISED, CaseNotes.APPRAISAL, "confirmed")
	book.show_view(sim.view())
	var note := book.find_child("CaseNote_0_0", true, false) as Label
	assert_not_null(note)
	assert_eq(note.text, "Frost marks on the grass around each opened grave, in high summer.")
