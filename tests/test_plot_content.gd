extends GutTest
## The villain and plots load from their folders in the exported shape (plot
## build brief, 6.1 and 6.2): the sample from tests/fixtures/plot_content/,
## the formats from tests/fixtures/plot_formats/.

const H := preload("res://tests/helpers.gd")
const P := preload("res://tests/plot_helpers.gd")

var _data: GameData


func before_all() -> void:
	_data = P.plot_data()


func test_the_sample_loads_in_its_shape() -> void:
	assert_eq(_data.plot_problems, [] as Array[String], "nothing wrong in reading")
	assert_eq(_data.villains.size(), 1)
	assert_eq(_data.villains[0]["id"], "vesper_marlow")
	assert_eq(_data.villains[0]["agents"][0]["id"], "absalom_grieve")
	assert_eq(_data.plots.map(func(plot: Dictionary) -> String: return plot["id"]), ["barrow_rising", "cold_harvest"],
		"plots in id order")
	var plot: Dictionary = _data.plots[0]
	for key: String in PlotContent.LOADED_KEYS:
		assert_true(plot.has(key), "a loaded plot has %s" % key)
	assert_eq(plot["beats"].map(func(beat: Dictionary) -> String: return beat["id"]),
		["drowned_bell", "hollin_graves", "mill_lights", "quiet_stranger", "standing_stones", "whispers_at_the_mill"],
		"beats in file-name order")
	assert_eq(plot["ripples"].map(func(ripple: Dictionary) -> String: return ripple["id"]),
		["cold_well", "night_carts", "reeve_notice"], "ripples in file-name order")
	assert_eq(plot["finale"]["plot"], "barrow_rising")
	assert_eq(plot["facts"], plot["facts_file"]["facts"], "facts are facts.json's list")
	assert_eq(plot["facts"].size(), 3)


func test_the_game_has_the_drive() -> void:
	var data := H.content_data()
	assert_eq(data.villains.size(), 1)
	assert_eq(data.villains[0]["id"], "lazar_scarle")
	assert_eq(data.plots.size(), 1)
	assert_eq(data.plots[0]["id"], "the_drive")
	assert_eq(data.plot_problems.size(), 0)


func test_a_missing_folder_is_no_content() -> void:
	var doc := PlotContent.read("res://tests/fixtures/no_such_folder/villains", "res://tests/fixtures/no_such_folder/plots")
	assert_eq(doc["villains"], [])
	assert_eq(doc["plots"], [])
	assert_eq(doc["problems"], [] as Array[String])


func test_loaded_records_are_read_only() -> void:
	var plot: Dictionary = _data.plots[0]
	assert_true(plot.is_read_only(), "the plot")
	assert_true((plot["tracks"] as Array).is_read_only(), "its tracks")
	assert_true((plot["beats"][1]["slips"][0]["bands"]["ignored"] as Dictionary).is_read_only(), "a band, deep down")
	assert_true((_data.villains[0]["agents"] as Array).is_read_only(), "the villain's agents")


func test_a_file_with_no_format_leaves_its_plot_out() -> void:
	var doc := PlotContent.read(P.VILLAINS, P.FORMATS + "/plots")
	assert_has(doc["problems"], "tests/fixtures/plot_formats/plots/no_format_plot/plot.json has no \"format\"; every villain and plot file carries \"format\": 1.")
	assert_false(doc["plots"].any(func(plot: Dictionary) -> bool: return plot["id"] == "no_format_plot"))


func test_a_newer_format_leaves_its_plot_out() -> void:
	var doc := PlotContent.read(P.VILLAINS, P.FORMATS + "/plots")
	assert_has(doc["problems"], "tests/fixtures/plot_formats/plots/newer_finale/finale.json is format 2, and this game reads format 1; the plot newer_finale is left out until the game is updated.")
	assert_eq(doc["plots"], [], "neither plot can run")
	assert_eq(doc["villains"].size(), 1, "the villain still loads")


func test_a_newer_villain_leaves_out_every_plot() -> void:
	var doc := PlotContent.read(P.FORMATS + "/newer_villain", P.PLOTS)
	assert_has(doc["problems"], "tests/fixtures/plot_formats/newer_villain/vesper_marlow.json is format 2, and this game reads format 1.")
	assert_has(doc["problems"], "The villain's file is newer than this game reads, so every plot is left out until the game is updated.")
	assert_eq(doc["villains"], [])
	assert_eq(doc["plots"], [])


func test_the_problems_reach_validate() -> void:
	var data := H.content_data()
	var doc := PlotContent.read(P.VILLAINS, P.FORMATS + "/plots")
	data.villains.assign(doc["villains"])
	data.plot_problems.assign(doc["problems"])
	var problems := data.validate()
	for problem: String in doc["problems"]:
		assert_has(problems, problem)


func test_lookups() -> void:
	assert_eq(PlotContent.villain(_data)["id"], "vesper_marlow")
	assert_eq(PlotContent.plot(_data, "cold_harvest")["id"], "cold_harvest")
	assert_eq(PlotContent.plot(_data, "no_such_plot"), {})
	assert_eq(PlotContent.first_plot(_data), "barrow_rising")
	var plot := PlotContent.plot(_data, "barrow_rising")
	assert_eq(PlotContent.track(plot, "binding_power")["threshold"], 8)
	assert_eq(PlotContent.track_of_route(plot, "old_bones"), "binding_power")
	assert_eq(PlotContent.track_of_route(plot, "no_such_route"), "")
	assert_eq(PlotContent.beat(plot, "standing_stones")["route"], "stolen_stones")
	var scope := PlotContent.facts_in_scope(_data, plot)
	for fact: String in ["bell_before_the_rising", "cold_marks", "black_candle_stubs", "grieve_pays_in_old_coin"]:
		assert_true(scope.has(fact), "%s is in the plot's scope" % fact)
	assert_false(scope.has("grain_smells_of_graves"), "another plot's fact is not")


func test_first_plot_is_empty_when_it_is_not_one() -> void:
	var data := P.plot_content_with(func(content: Dictionary) -> void:
		P.plot_in(content, "cold_harvest")["start"]["after"] = "")
	assert_eq(PlotContent.first_plot(data), "", "two plots start the game")


func test_a_line_says_its_first_variant_whose_flags_hold() -> void:
	var line := {"text": "Plain.", "variants": [
		{"requires": ["a", "b"], "excludes": [], "text": "Both."},
		{"requires": ["a"], "excludes": ["c"], "text": "A, not C."},
		{"requires": [], "excludes": ["a"], "text": "Not A."}]}
	var world := PlotWorld.new()
	assert_eq(PlotLines.say(line, null), "Not A.", "with no world, no flag is set")
	world.flags["a"] = 1
	assert_eq(PlotLines.say(line, world), "A, not C.")
	world.flags["c"] = 2
	assert_eq(PlotLines.say(line, world), "Plain.", "none holds: its text")
	world.flags["b"] = 3
	assert_eq(PlotLines.say(line, world), "Both.", "the first that holds")
	assert_eq(PlotLines.say("Words.", world), "Words.", "a line may be words")
	assert_eq(PlotLines.texts(line), ["Plain.", "Both.", "A, not C.", "Not A."] as Array[String])
	assert_eq(PlotLines.flags(line), ["a", "b", "a", "c", "a"] as Array[String])
	assert_true(PlotLines.is_blank({"text": " ", "variants": []}))
	assert_false(PlotLines.is_blank("Words."))
