extends GutTest
## The plot runner's events and the inspector's plot page (plot build brief,
## 13.3 and 13.4): each of the eleven types is written when its rule says,
## with its facts; none reaches the clerk, anyone's memories or the hall.

const PlotHelpers := preload("res://tests/plot_helpers.gd")
const DebugText := preload("res://ui/debug_text.gd")

const TYPES: Array[String] = ["plot_started", "route_changed", "stage_changed", "beat_appeared", "beat_resolved",
	"finale_set", "place_fell", "plot_ended", "ripple_placed", "plot_visit", "finale_part"]


var _sim: Simulation


func before_all() -> void:
	_sim = PlotHelpers.plot_sim(1)
	PlotHelpers.play_to(_sim, 70)


func test_each_type_is_written_with_its_facts() -> void:
	var facts := {
		"plot_started": ["plot", "worse_percent", "routes"],
		"route_changed": ["plot", "track", "from", "to", "why"],
		"stage_changed": ["plot", "stage", "progress"],
		"beat_appeared": ["plot", "beat", "entry"],
		"beat_resolved": ["plot", "beat", "slip", "band", "flags", "tracks", "awareness"],
		"finale_set": ["plot", "night"],
		"place_fell": ["plot", "place", "part"],
		"plot_ended": ["plot", "result", "places_lost"],
		"ripple_placed": ["plot", "ripple", "clarity", "attach"],
		"plot_visit": ["plot", "beat", "visitor", "answer"],
		"finale_part": ["plot", "part", "sent", "tier", "result"],
	}
	for type: String in TYPES:
		var written := PlotHelpers.plot_events(_sim, type)
		assert_gt(written.size(), 0, "%s was written" % type)
		for event: Dictionary in written:
			var keys: Array = (event["facts"] as Dictionary).keys()
			keys.sort()
			var expected: Array = (facts[type] as Array).duplicate()
			expected.sort()
			assert_eq(keys, expected, "%s carries its facts" % type)
			assert_eq(event["people"], {}, "%s is about no one" % type)
			assert_eq(event["witnesses"], [])
			for fact: String in facts[type]:
				assert_true(EventLog.is_hidden(type, fact), "%s.%s is hidden" % [type, fact])


func test_the_types_are_in_the_order_the_plot_ran() -> void:
	var order: Array = PlotHelpers.plot_events(_sim).map(func(event: Dictionary) -> String: return event["type"])
	assert_eq(order[0], "plot_started")
	var ended := order.find("plot_ended")
	assert_eq(order.slice(ended - 5, ended + 1), ["finale_set", "finale_part", "place_fell", "finale_part", "place_fell",
		"plot_ended"], "each part, then the place it took as its wave ends (P7)")
	assert_eq(order[ended + 1], "plot_started", "and the next plot")


func test_nothing_reaches_the_clerk_anyones_memories_or_the_hall() -> void:
	var ids := {}
	for event: Dictionary in PlotHelpers.plot_events(_sim):
		ids[int(event["id"])] = true
	assert_gt(ids.size(), 10)
	var clerk := JSON.stringify(SaveState.write(_sim.knowledge))
	for id: int in ids:
		assert_false(_sim.knowledge.knows_event(id), "the clerk is not told of event %d" % id)
	for person: Adventurer in _sim.adventurers:
		for memory: Dictionary in person.memories:
			assert_false(ids.has(int(memory.get("event", -1))), "%s remembers no plot event" % person.name)
	for row: Dictionary in _sim.beliefs.rows:
		assert_false(ids.has(int(row["event"])), "nobody holds a belief about a plot event")
	for type: String in TYPES:
		assert_false(clerk.contains("\"%s\"" % type), "the clerk's knowledge holds no %s" % type)


func test_the_inspector_holds_the_tables() -> void:
	var sim := PlotHelpers.plot_sim(1)
	PlotHelpers.play_to(sim, 23)
	var page: Dictionary = sim.debug_view()["plot"]
	assert_true(page["enabled"])
	assert_eq(page["villain"], "Vesper Marlow")
	assert_eq(page["flags"], (sim.plot_world as PlotWorld).flags)
	var came := int(PlotHelpers.running(sim)["beats"]["quiet_stranger"]["appeared"])
	assert_eq(page["agents"], {"absalom_grieve": "active" if came >= 0 else "unseen"},
		"the stranger's agent is active once he has come to the desk")
	assert_eq(page["plot"]["id"], "barrow_rising")
	assert_eq(page["plot"]["plot_day"], 23)
	assert_eq((page["plot"]["tracks"] as Array).map(func(track: Dictionary) -> String: return track["id"]),
		["risen_dead", "binding_power"])
	var beats := {}
	for beat: Dictionary in page["plot"]["beats"]:
		beats[beat["id"]] = beat
	assert_eq(beats["mill_lights"]["waiting"], "its group first_sign went to hollin_graves")
	assert_eq(beats["quiet_stranger"]["waiting"],
		"" if came >= 0 else "its day is %d" % int(beats["quiet_stranger"]["day"]), "a visit waits only for its day")
	assert_eq(beats["hollin_graves"]["range"], [8, 12])
	assert_eq((beats["hollin_graves"]["slips"] as Array).map(func(slip: Dictionary) -> String: return slip["band"]),
		["ignored", "ignored"])
	assert_eq(page["reactions"][0]["fired"], true)


func test_the_plot_page_lists_the_tracks_and_beats() -> void:
	var sim := PlotHelpers.plot_sim(1)
	PlotHelpers.play_to(sim, 23)
	var text := DebugText.plot_text(sim.debug_view())
	assert_string_contains(text, "DEBUG: the plot page")
	for word: String in ["TRACKS", "risen_dead: ", "binding_power: ", "BEATS", "hollin_graves (quest, posted)",
			"graves: ignored on day", "FLAGS ", "hollin_left_alone (day", "VILLAIN Vesper Marlow", "Facts the clerk knows: none until P3."]:
		assert_string_contains(text, word)
	assert_string_contains(DebugText.overlay_text(sim.debug_view()), "F3 for the plot page")


func test_with_no_plots_there_is_no_plot_page() -> void:
	var data := PlotHelpers.H.content_data({"plots.enabled": true})
	data.plots.clear()
	data.villains.clear()
	var sim := Simulation.new(data, 1)
	assert_eq(sim.debug_view()["plot"], {})
	assert_string_contains(DebugText.overlay_text(sim.debug_view()), "F3 to hide")


func test_f3_turns_from_hidden_to_today_to_the_plot_page_and_back() -> void:
	var overlay: PanelContainer = autofree(load("res://ui/debug_overlay.gd").new())
	var sim := PlotHelpers.plot_sim(1)
	assert_false(overlay.visible)
	overlay.turn_page(true)
	assert_true(overlay.visible)
	overlay.show_debug(sim.debug_view())
	var text := (overlay.find_child("DebugText", true, false) as Label).text
	assert_string_contains(text, "DEBUG: today")
	overlay.turn_page(true)
	overlay.show_debug(sim.debug_view())
	assert_true(overlay.visible)
	assert_string_contains((overlay.find_child("DebugText", true, false) as Label).text, "DEBUG: the plot page")
	overlay.turn_page(true)
	assert_false(overlay.visible)
	overlay.turn_page(false)
	overlay.turn_page(false)
	assert_false(overlay.visible, "with no plots, today's page and then hidden")
