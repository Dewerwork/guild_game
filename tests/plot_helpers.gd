extends RefCounted
## What the plot tests share (plot build brief, 15.1): the game's content
## with the sample villain and plots from tests/fixtures/plot_content/ added,
## and copies of the sample changed one way for one check.

const H := preload("res://tests/helpers.gd")

const FIXTURE := "res://tests/fixtures/plot_content"
const VILLAINS := FIXTURE + "/villains"
const PLOTS := FIXTURE + "/plots"
## A villain and a plot whose files are of a newer or a missing format (F2, F3).
const FORMATS := "res://tests/fixtures/plot_formats"


## Today's content on the brief's tuning with plots.enabled on and the
## overrides, with the sample villain and plots.
static func plot_data(overrides: Dictionary = {}) -> GameData:
	var settings := {"plots.enabled": true}
	settings.merge(overrides, true)
	var data := H.content_data(settings)
	var doc := PlotContent.read(VILLAINS, PLOTS)
	data.villains.assign(doc["villains"])
	data.plots.assign(doc["plots"])
	data.plot_problems.assign(doc["problems"])
	return data


## The sample, writable: {"villains": [...], "plots": [...]}, each plot as
## loaded (its facts, beats, ripples and finale under it).
static func fixture() -> Dictionary:
	var doc := PlotContent.read(VILLAINS, PLOTS)
	return {"villains": (doc["villains"] as Array).duplicate(true), "plots": (doc["plots"] as Array).duplicate(true)}


## data with a fresh sample, changed by change (which takes fixture()'s
## dictionary), and made read-only again as the game loads it. data is
## plot_data() when not given, so a test may share one.
static func plot_content_with(change: Callable, data: GameData = null) -> GameData:
	if data == null:
		data = plot_data()
	var content := fixture()
	change.call(content)
	data.villains.assign(PlotContent.freeze(content["villains"]))
	data.plots.assign(PlotContent.freeze(content["plots"]))
	data.plot_problems.clear()
	return data


## The problems PlotChecks finds in data (the reading problems as well).
static func problems(data: GameData) -> Array[String]:
	var out: Array[String] = data.plot_problems.duplicate()
	out.append_array(PlotChecks.validate(data))
	return out


## A campaign on plot_data, six months long (the brief fixture's one month
## would end it on day 28, before the first plot's finale).
static func plot_sim(seed: int, overrides: Dictionary = {}) -> Simulation:
	var settings := {"calendar.months_in_campaign": 6}
	settings.merge(overrides, true)
	return Simulation.new(plot_data(settings), seed)


## Plays n days with nobody at the desk: each day ends as it is.
static func play_days(sim: Simulation, n: int) -> void:
	for i: int in range(n):
		sim.end_day()


## Plays until the morning of a day, with nobody at the desk.
static func play_to(sim: Simulation, day: int) -> void:
	while sim.calendar.day < day and not sim.campaign_over:
		sim.end_day()


## Plays until a check holds in the morning, at most a number of days; false
## if it never did.
static func play_until(sim: Simulation, check: Callable, most_days: int = 200) -> bool:
	for i: int in range(most_days):
		if check.call(sim):
			return true
		sim.end_day()
	return bool(check.call(sim))


## The events the plot runner wrote, of a type ("" for every type).
static func plot_events(sim: Simulation, type: String = "") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for event: Dictionary in sim.events.events:
		if (EventLog.TYPES[event["type"]] as Array).has("villain") and (type.is_empty() or event["type"] == type):
			out.append(event)
	return out


## The running plot's state, or {}.
static func running(sim: Simulation) -> Dictionary:
	return (sim.plot_world as PlotWorld).running if sim.plot_world != null else {}


## A value of the same kind with every leaf changed and one more entry: a
## table or a list scrambled for the scramble tests.
static func scrambled(value: Variant, rng: RandomNumberGenerator) -> Variant:
	if value is Dictionary:
		var out := {}
		for key: Variant in value:
			out[key] = scrambled(value[key], rng)
		out["scrambled_%d" % rng.randi_range(1, 99)] = rng.randi_range(1, 9)
		return out
	if value is Array:
		var out: Array = []
		for each: Variant in value:
			out.append(scrambled(each, rng))
		out.append(rng.randi_range(1, 9))
		return out
	if value is String or value is StringName:
		return "%s_x" % value
	if value is bool:
		return not value
	if value is int or value is float:
		return int(value) + rng.randi_range(1, 9)
	return value


## A plot of fixture()'s by id.
static func plot_in(content: Dictionary, id: String) -> Dictionary:
	for plot: Dictionary in content["plots"]:
		if plot["id"] == id:
			return plot
	return {}


## A beat of a plot of fixture()'s by id.
static func beat_in(content: Dictionary, plot_id: String, beat_id: String) -> Dictionary:
	for beat: Dictionary in plot_in(content, plot_id)["beats"]:
		if beat["id"] == beat_id:
			return beat
	return {}


## A slip of a beat by id.
static func slip_in(content: Dictionary, plot_id: String, beat_id: String, slip_id: String) -> Dictionary:
	for slip: Dictionary in beat_in(content, plot_id, beat_id)["slips"]:
		if slip["id"] == slip_id:
			return slip
	return {}


## The villain of fixture()'s.
static func villain_in(content: Dictionary) -> Dictionary:
	return content["villains"][0]


## Copies the sample to a folder under user:// for a test that breaks its
## files on disk, and returns the folder (its villains/ and plots/ under it).
static func copy_to_disk(name: String) -> String:
	var to := "user://plot_tests/" + name
	remove_tree(to)
	_copy_tree(FIXTURE, to)
	return to


static func _copy_tree(from: String, to: String) -> void:
	DirAccess.make_dir_recursive_absolute(to)
	for file_name: String in DirAccess.get_files_at(from):
		DirAccess.copy_absolute(from.path_join(file_name), to.path_join(file_name))
	for sub: String in DirAccess.get_directories_at(from):
		_copy_tree(from.path_join(sub), to.path_join(sub))


static func remove_tree(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for file_name: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(file_name))
	for sub: String in DirAccess.get_directories_at(path):
		remove_tree(path.path_join(sub))
	DirAccess.remove_absolute(path)


## Reads a JSON file on disk, changes it, and writes it back.
static func change_file(path: String, change: Callable) -> void:
	var record: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	change.call(record)
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(record, "  "))
	file.close()


## Writes text to a file on disk.
static func write_file(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
