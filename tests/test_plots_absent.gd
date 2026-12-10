extends GutTest
## With no plots in the data (The Drive taken out), turning plots on changes nothing (plot build
## brief, 15.8; TST-2, LOD-4): golden campaign 0, played on today's content
## with plots.enabled on, plays day by day and ends as recorded.

const Golden := preload("res://tools/golden.gd")
const H := preload("res://tests/helpers.gd")


func test_golden_campaign_0_with_plots_on_and_no_plots_plays_as_recorded() -> void:
	var doc: Dictionary = GameData.read_json(Golden.FIXTURE)
	var recorded: Dictionary = doc["campaigns"][0]
	assert_false(bool(recorded.get("scale", false)), "campaign 0 is on today's content")
	var settings := Golden.SETTINGS.duplicate()
	settings["plots.enabled"] = true
	var data := H.content_data(settings)
	data.plots.clear()
	data.villains.clear()
	assert_true(data.plots.is_empty(), "with the plots taken out")
	var sim := Golden.play(recorded, data)
	assert_null(sim.plot_world, "no plot state is made")
	assert_eq(sim.fallen_places, {})
	assert_eq(Golden.changed_parts(recorded["digests"], Golden.digests(sim)), [] as Array[String],
		"it ends exactly as recorded")
	var trace := Golden.trace(recorded, sim.action_log, data)
	assert_eq(Golden.first_different_day(recorded.get("trace", []), trace["days"]), 0, "and every day plays alike")
	# Plot P3 brief, 13: nothing of the case notes or the hall's passing talk.
	var view := sim.view()
	assert_false(view.has("case_notes"), "no Case notes page")
	assert_false(view.has("passing"), "no passing talk")
	assert_false(view.has("custom"), "no form for a request of the guild's own")
