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
		"Waiting: plot barrow_rising has 5 quest slips (plot quests at the desk, P3), 1 ripple (P5), 1 visit (P6) and its finale (P7).",
		"Waiting: plot barrow_rising has 1 recon check, which waits for custom quests (REC-6, P9).",
		"Draft: plot barrow_rising (10 of its 10 files).",
		"Waiting: plot cold_harvest has 1 quest slip (plot quests at the desk, P3) and its finale (P7).",
		"Draft: plot cold_harvest (4 of its 4 files).",
	] as Array[String])


func test_the_waiting_line_leaves_out_what_a_plot_has_none_of() -> void:
	var warnings := _warnings(func(content: Dictionary) -> void:
		_br(content)["ripples"] = []
		(_br(content)["beats"] as Array).remove_at(3))
	assert_has(warnings,
		"Waiting: plot barrow_rising has 5 quest slips (plot quests at the desk, P3) and its finale (P7).")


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
	for line: String in PlotChecks.warnings(data):
		fail_test("No plots, yet: " + line)
	assert_eq(PlotChecks.validate(data), [] as Array[String])
