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


## Today's content on the brief's tuning, with the sample villain and plots.
static func plot_data(overrides: Dictionary = {}) -> GameData:
	var data := H.content_data(overrides)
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
