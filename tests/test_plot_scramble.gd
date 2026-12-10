extends GutTest
## The plot runs unseen (plot build brief, 15.4; TST-5): played to mid-plot
## (a route changed by a block, a window open, a stage turned) and to the
## morning its finale is set, every hidden field of the plots' World tables
## is changed in turn and nothing the screen can read changes. No view's text
## holds the words of a fact the clerk does not know (one they know is in
## the field notes), a flag, a track's or a route's name, or the villain's
## or an agent's name.

const PlotHelpers := preload("res://tests/plot_helpers.gd")
const H := preload("res://tests/helpers.gd")
const GRAVES := "plot:barrow_rising:hollin_graves:graves"
const BELLS := "plot:barrow_rising:hollin_graves:bells"
const STONES := "plot:barrow_rising:standing_stones:stones"

## Seed 1's days: day 28 has stolen_stones just blocked, the stage just
## turned and the drowned bell's window open; day 57 has the finale set.
const STOPS: Array[int] = [28, 57]

var _rng := RandomNumberGenerator.new()


## Everything the screen can read, as text by where it comes from (as
## tests/test_scramble.gd reads it).
func _screen(sim: Simulation) -> Dictionary:
	var out := {"view": JSON.stringify(sim._build_view()), "files_view": JSON.stringify(sim.files_view()),
		"staff_view": JSON.stringify(sim.staff_view())}
	for adventurer: Adventurer in sim.adventurers:
		var id := adventurer.id
		out["file_view %s" % id] = JSON.stringify(sim.file_view(id))
		out["tests_for %s" % id] = JSON.stringify(sim.tests_for(id))
		out["training_options %s" % id] = JSON.stringify(sim.training_options(id))
		out["training_rooms %s" % id] = JSON.stringify(sim.training_rooms(id))
		out["reading_options %s" % id] = JSON.stringify(sim.reading_options(id))
	for key: Variant in sim.conversations:
		out["conversation_view %s" % key] = JSON.stringify(sim.conversation_view(str(key)))
	return out


func _other(how: String, was: Variant) -> Variant:
	match how:
		"percent":
			return (int(was) + _rng.randi_range(20, 80)) % 101
		"word":
			return "%s_x" % was
		"table", "list":
			return PlotHelpers.scrambled(was, _rng)
	fail_test("no way to change a %s" % how)
	return was


func _differences(before: Dictionary, after: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for key: String in before:
		if str(after.get(key, "")) != str(before[key]):
			out.append(key)
	return out


## Every word of the plots the screen must never show: a fact's only while
## the clerk does not know it (since P5 a morning notice can teach one with
## nobody at the desk).
func _secret_words(sim: Simulation) -> Array[String]:
	var words: Array[String] = []
	var known := {}
	for key: Variant in (sim.plot_world as PlotWorld).known:
		known[str(CaseNotes.fact(sim.data, str(key)).get("text", ""))] = true
	var the_villain := PlotContent.villain(sim.data)
	var people: Array = [the_villain]
	people.append_array(the_villain["agents"])
	for person: Dictionary in people:
		words.append_array([str(person["name"]), str(person["short_name"])])
	for plot: Dictionary in sim.data.plots:
		for fact: Dictionary in PlotContent.facts_in_scope(sim.data, plot).values():
			if not known.has(str(fact["text"])):
				words.append(str(fact["text"]))
		for track: Dictionary in plot["tracks"]:
			words.append_array([str(track["id"]), str(track["name"])])
			for route: Dictionary in track["routes"]:
				words.append_array([str(route["id"]), str(route["name"])])
	words.append_array((sim.plot_world as PlotWorld).flags.keys())
	return words


func test_no_hidden_plot_field_reaches_the_screen() -> void:
	_rng.seed = 20261208
	var sim := PlotHelpers.plot_sim(1)
	var leaks: Array[String] = []
	var changed := 0
	for stop: int in STOPS:
		PlotHelpers.play_to(sim, stop)
		var world: PlotWorld = sim.plot_world
		var before := _screen(sim)
		assert_eq(_differences(before, _screen(sim)), [] as Array[String], "building the screen twice gives the same")
		for field: String in Visibility.HIDDEN["PlotWorld"]:
			var was: Variant = world.get(field)
			var kept: Variant = was.duplicate(true) if was is Dictionary or was is Array else was
			world.set(field, _other(str(Visibility.HIDDEN["PlotWorld"][field]), was))
			changed += 1
			for where: String in _differences(before, _screen(sim)):
				leaks.append("day %d: PlotWorld.%s shows in %s" % [stop, field, where])
			world.set(field, kept)
		var stolen := sim.fallen_places.duplicate(true)
		sim.fallen_places["guildhall_x"] = {"plot": "scrambled", "day": 1}
		for where: String in _differences(before, _screen(sim)):
			leaks.append("day %d: the fallen places show in %s" % [stop, where])
		sim.fallen_places = stolen
		assert_eq(_differences(before, _screen(sim)), [] as Array[String], "everything was put back on day %d" % stop)
	assert_eq(changed, STOPS.size() * Visibility.HIDDEN["PlotWorld"].size())
	assert_eq(leaks, [] as Array[String], "the screen can tell a hidden truth of the plots")


func test_no_view_holds_a_word_of_the_plots() -> void:
	var sim := PlotHelpers.plot_sim(1)
	var found: Array[String] = []
	for stop: int in STOPS:
		PlotHelpers.play_to(sim, stop)
		var screen := _screen(sim)
		var words := _secret_words(sim)
		assert_gt(words.size(), 20)
		for where: String in screen:
			for word: String in words:
				if str(screen[where]).contains(word):
					found.append("day %d: %s holds \"%s\"" % [stop, where, word])
	assert_eq(found, [] as Array[String])


func test_the_runs_mid_plot_reach_what_the_stops_say() -> void:
	var sim := PlotHelpers.plot_sim(1)
	PlotHelpers.play_to(sim, STOPS[0])
	var running := PlotHelpers.running(sim)
	assert_eq([running["tracks"]["binding_power"]["route"], running["tracks"]["binding_power"]["route_day"]],
		["old_bones", STOPS[0]], "a route changed")
	assert_eq([running["stage"], running["stage_day"]], ["the_dead_walk", STOPS[0]], "a stage turned")
	assert_ne(running["beats"]["drowned_bell"]["appeared"], -1)
	assert_eq(running["beats"]["drowned_bell"]["slips"], {}, "a window open")
	PlotHelpers.play_to(sim, STOPS[1])
	assert_eq(PlotHelpers.running(sim)["finale"]["night"], STOPS[1], "the finale set")


## Each hidden field of the plots' World tables changed in turn: where the
## screen showed it.
func _leaks(sim: Simulation, label: String) -> Array[String]:
	var out: Array[String] = []
	var world: PlotWorld = sim.plot_world
	var before := _screen(sim)
	for field: String in Visibility.HIDDEN["PlotWorld"]:
		var was: Variant = world.get(field)
		var kept: Variant = was.duplicate(true) if was is Dictionary or was is Array else was
		world.set(field, _other(str(Visibility.HIDDEN["PlotWorld"][field]), was))
		for where: String in _differences(before, _screen(sim)):
			out.append("%s: PlotWorld.%s shows in %s" % [label, field, where])
		world.set(field, kept)
	assert_eq(_differences(before, _screen(sim)), [] as Array[String], "everything was put back: %s" % label)
	return out


func test_a_plot_quest_at_the_desk_away_and_debriefed_shows_nothing_hidden() -> void:
	# Plot P3 brief, 13: a plot quest at the desk, one away, one debriefed.
	_rng.seed = 20261210
	var sim := PlotHelpers.plot_sim(1)
	assert_true(PlotHelpers.play_until(sim, func(s: Simulation) -> bool: return s.intake.has(GRAVES), 40))
	var leaks := _leaks(sim, "at the desk")
	assert_true(H.post(sim, GRAVES, "D", 1)["ok"])
	var party_id := 0
	for adventurer: Adventurer in sim.adventurers:
		if party_id == 0 and adventurer.is_offered(sim.knowledge):
			var sent := H.send(sim, GRAVES, [adventurer.id])
			if sent["ok"]:
				party_id = int(sent["party_id"])
	assert_gt(party_id, 0, "someone went")
	var party := sim.find_party(party_id)
	party.returns = true
	leaks.append_array(_leaks(sim, "away"))
	PlotHelpers.play_to(sim, party.return_day)
	assert_true(sim.debrief(party_id)["ok"])
	leaks.append_array(_leaks(sim, "debriefed"))
	assert_eq(leaks, [] as Array[String], "the screen can tell a hidden truth of a plot quest")


func test_a_plot_client_mid_interview_shows_nothing_hidden() -> void:
	# Plot P4 brief, 11: which questions are open rests on what was asked and
	# what the clerk knows, both the clerk's own; a line's lie is never in a view.
	_rng.seed = 20261212
	var sim := PlotHelpers.plot_sim(1)
	assert_true(PlotHelpers.play_until(sim, func(s: Simulation) -> bool: return s.intake.has(BELLS), 40))
	sim.see_client(GRAVES)
	assert_true(sim.ask(Simulation.intake_key(GRAVES), "slip:what_seen", "warm")["ok"], "a fact heard")
	sim.see_client(BELLS)
	assert_true(sim.ask(Simulation.intake_key(BELLS), "slip:who_rings", "warm")["ok"], "a lie told")
	assert_eq(_leaks(sim, "mid-interview"), [] as Array[String], "the screen can tell a hidden truth of an interview")
	var said: Array = sim.conversation_view(Simulation.intake_key(BELLS))["transcript"]
	assert_false(said.any(func(line: Dictionary) -> bool: return line.has("lie")), "a line's lie is never in a view")


func test_a_request_with_a_cause_behind_it_shows_nothing_hidden() -> void:
	# Plot P3 brief, 13: scrambling the causes changes no view, with a request
	# of the guild's own on the desk and away (CAU-4).
	_rng.seed = 20261211
	var sim := PlotHelpers.plot_sim(1)
	assert_true(PlotHelpers.play_until(sim, func(s: Simulation) -> bool: return s.intake.has(STONES), 60))
	var plot := PlotContent.plot(sim.data, "barrow_rising")
	var beat := PlotContent.beat(plot, "standing_stones")
	Causes.after_band(sim, plot, beat, beat["slips"][0], "hollow")
	CaseNotes.learn(sim, "barrow_rising/binding_stone", CaseNotes.NOTICED, "someone", "reported")
	var written := sim.write_request("barrow_on_gallows_hill", Causes.DEAL)
	assert_true(written["ok"])
	var leaks := _leaks(sim, "a request on the desk")
	var party_id := 0
	for adventurer: Adventurer in sim.adventurers:
		if party_id == 0 and adventurer.is_offered(sim.knowledge):
			var sent := H.send(sim, str(written["quest_id"]), [adventurer.id])
			if sent["ok"]:
				party_id = int(sent["party_id"])
	assert_gt(party_id, 0, "someone went")
	leaks.append_array(_leaks(sim, "a request away"))
	assert_eq(leaks, [] as Array[String], "the screen can tell where a cause is")
