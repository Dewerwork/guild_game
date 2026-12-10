extends GutTest
## PlotChecks.warnings (plot build brief, section 8): what is not wrong but
## waits for a stage not built yet, and the drafts awaiting David.

const H := preload("res://tests/helpers.gd")
const P := preload("res://tests/plot_helpers.gd")

var _data: GameData


func before_all() -> void:
	_data = P.plot_data()


func _warnings(change: Callable) -> Array[String]:
	return PlotChecks.warnings(P.plot_content_with(change, _data))


func _br(content: Dictionary) -> Dictionary:
	return P.plot_in(content, "barrow_rising")


func test_the_samples_warnings() -> void:
	assert_eq(PlotChecks.warnings(_data), [
		"Draft: villain vesper_marlow.",
		"Waiting: plot barrow_rising has its finale (P7).",
		"Plot barrow_rising, beat drowned_bell, slip drowned_bell: the party has nothing to answer when asked.",
		"Plot barrow_rising, beat mill_lights, slip lights: the party has nothing to answer when asked.",
		"Plot barrow_rising, beat standing_stones, slip stones: the party has nothing to answer when asked.",
		"Waiting: plot barrow_rising has 1 recon check, which waits for custom quests (REC-6, P9).",
		"Draft: plot barrow_rising (12 of its 12 files).",
		"Waiting: plot cold_harvest has its finale (P7).",
		"Plot cold_harvest, beat rotten_sheaves, slip sheaves: the party has nothing to answer when asked.",
		"Plot cold_harvest, track blighted_fields is a clock (its only route is its fallback), and the ignored band of slip sheaves changes it; a clock fills on the plot's night whatever is done.",
		"Draft: plot cold_harvest (4 of its 4 files).",
	] as Array[String])


func test_the_waiting_line_leaves_out_what_a_plot_has_none_of() -> void:
	var warnings := _warnings(func(content: Dictionary) -> void:
		_br(content)["ripples"] = []
		(_br(content)["beats"] as Array).remove_at(3))
	assert_has(warnings, "Waiting: plot barrow_rising has its finale (P7).")


func test_visits_no_longer_wait() -> void:
	# Visits are built (P6).
	assert_false(PlotChecks.warnings(_data).any(func(warning: String) -> bool: return warning.contains("P6")))


func test_ripples_no_longer_wait_but_a_plot_that_never_places_them_is_named() -> void:
	# Ripples are built (P5).
	assert_false(PlotChecks.warnings(_data).any(func(warning: String) -> bool: return warning.contains("P5")))
	var warnings := _warnings(func(content: Dictionary) -> void:
		for stage: Dictionary in _br(content)["stages"]:
			stage["ripple_cap"] = 0)
	assert_has(warnings, "Plot barrow_rising has 3 ripples, but no stage places any: every ripple_cap is 0.")
	var one := _warnings(func(content: Dictionary) -> void:
		for stage: Dictionary in _br(content)["stages"]:
			stage["ripple_cap"] = 0
		(_br(content)["ripples"] as Array).resize(1))
	assert_has(one, "Plot barrow_rising has 1 ripple, but no stage places any: every ripple_cap is 0.")


func test_slips_and_their_questions_no_longer_wait() -> void:
	# Plot quests at the desk are built (P3), and their questions (P4).
	for stage: String in ["P3", "P4", "interview question"]:
		assert_false(PlotChecks.warnings(_data).any(func(warning: String) -> bool: return warning.contains(stage)), stage)


func test_a_slip_with_nothing_asked_of_it() -> void:
	var warnings := _warnings(func(content: Dictionary) -> void:
		for observation: Dictionary in P.slip_in(content, "barrow_rising", "hollin_graves", "bells")["observations"]:
			observation["mode"] = "volunteered")
	assert_has(warnings, "Plot barrow_rising, beat hollin_graves, slip bells: the party has nothing to answer when asked.")
	assert_does_not_have(PlotChecks.warnings(_data),
		"Plot barrow_rising, beat hollin_graves, slip graves: the party has nothing to answer when asked.")


func test_a_lie_that_gives_way_pressed_with_a_pressing_line() -> void:
	# Plot P4 brief, 8.1 (PB82): pressed, the client gives the truth.
	assert_false(_warnings(func(_content: Dictionary) -> void: pass).any(func(warning: String) -> bool:
		return warning.contains("never said")), "not without one")
	var warnings := _warnings(func(content: Dictionary) -> void:
		P.slip_in(content, "barrow_rising", "hollin_graves", "bells")["interview"]["questions"][0]["pressing"] = "I said no one.")
	assert_has(warnings, "Plot barrow_rising, beat hollin_graves, slip bells, question who_rings: the pressing line is never said; pressed, the client gives the truth.")


func test_a_clock_track_that_something_changes() -> void:
	var clock := "Plot barrow_rising, track risen_dead is a clock (its only route is its fallback), and %s changes it; a clock fills on the plot's night whatever is done."
	var warnings := _warnings(func(content: Dictionary) -> void:
		var track: Dictionary = _br(content)["tracks"][0]
		track["routes"] = [track["routes"][1]]
		_br(content)["ripples"][0]["track_nudge"] = {"risen_dead": 1})
	assert_has(warnings, clock % "the ignored band of slip graves")
	assert_has(warnings, clock % "ripple cold_well")


func test_recon_checks_wait_for_custom_quests() -> void:
	var warnings := _warnings(func(content: Dictionary) -> void:
		var slip := P.slip_in(content, "barrow_rising", "hollin_graves", "graves")
		slip["recon"]["checks"] = [{"type": "scout", "fact": "cold_marks", "skill": "perception", "level": 1},
			{"type": "sample", "fact": "from_below", "skill": "lore", "level": 2}])
	assert_has(warnings, "Waiting: plot barrow_rising has 3 recon checks, which wait for custom quests (REC-6, P9).")


func test_structured_effects_wait_for_world_effects() -> void:
	var warning := "Waiting: plot barrow_rising has structured effects (band standing and effects, stage effects and hall mood), which wait for world effects (P10)."
	assert_does_not_have(PlotChecks.warnings(_data), warning)
	assert_has(_warnings(func(content: Dictionary) -> void:
		_br(content)["stages"][1]["hall_mood"] = ["The hall is quiet."]), warning)
	assert_has(_warnings(func(content: Dictionary) -> void:
		P.slip_in(content, "barrow_rising", "hollin_graves", "graves")["bands"]["hollow"]["standing"] = [
			{"group": "hollin", "by": -1}]), warning)


func test_finale_helpers_wait_for_the_waves() -> void:
	assert_has(_warnings(func(content: Dictionary) -> void:
		_br(content)["finale"]["helpers"] = [{"who": "the watch"}]),
		"Waiting: plot barrow_rising's finale has helpers, which wait for the waves (P7).")


func test_a_fallback_with_no_growth() -> void:
	var warnings := _warnings(func(content: Dictionary) -> void:
		_br(content)["tracks"][1]["routes"][1]["growth"] = 0)
	assert_has(warnings,
		"Plot barrow_rising, track binding_power: the fallback route has no growth, so once its beats have run the plot may never reach its finale.")


func test_draft_lines_count_the_files() -> void:
	var warnings := _warnings(func(content: Dictionary) -> void:
		_br(content)["draft"] = false
		_br(content)["finale"]["draft"] = false
		_br(content)["beats"][0].erase("draft")
		P.villain_in(content)["draft"] = false)
	assert_has(warnings, "Draft: plot barrow_rising (7 of its 10 files).")
	assert_does_not_have(warnings, "Draft: villain vesper_marlow.")


func test_no_plots_no_plot_warnings() -> void:
	var data := H.content_data()
	data.plots.clear()
	data.villains.clear()
	for line: String in PlotChecks.warnings(data):
		fail_test("No plots, yet: " + line)
	assert_eq(PlotChecks.validate(data), [] as Array[String])
