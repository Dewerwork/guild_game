extends GutTest
## Every piece of the game's state is in a snapshot (SaveState): every script
## variable of every state class is saved under its own name, unless the
## class's SAVE_SKIP excuses it with a reason. So a new variable is saved the
## day it is added, and the only way to leave one out is to say why. What is
## saved is plain data all the way down: a variable holding an object must be
## declared in SAVE_OBJECTS, or this test fails.

const H := preload("res://tests/helpers.gd")
const PlotHelpers := preload("res://tests/plot_helpers.gd")
const Golden := preload("res://tools/golden.gd")
const DIALOG_FIXTURE := "res://tests/fixtures/dialog_test.json"


## Each state class and an instance of it.
func _cases() -> Dictionary:
	var sim := Simulation.new(H.content_data(), 1234)
	return {
		"Simulation": sim, "Calendar": sim.calendar, "Money": sim.money, "Adventurer": sim.adventurers[0],
		"Staff": sim.staff.values()[0], "Townsperson": Townsperson.new(), "Trader": sim.traders[0], "Quest": Quest.new(),
		"Party": Party.new(),
		"TestRun": TestRun.new(), "Bargain": Bargain.new(), "WeekStats": WeekStats.new(1),
		"Conversation": Conversation.new(DialogScript.from_file(DIALOG_FIXTURE), "test", "test"),
		"Relations": sim.relations, "EventLog": sim.events, "ClerkKnowledge": sim.knowledge,
		"Beliefs": sim.beliefs, "PlotWorld": _plot_world(),
	}


## The plots' World tables, mid-plot on the sample plot: a window has closed
## and a flag is set.
func _plot_world() -> PlotWorld:
	var sim := PlotHelpers.plot_sim(1234)
	PlotHelpers.play_to(sim, 25)
	return sim.plot_world


func test_every_variable_is_saved_or_excused_with_a_reason() -> void:
	var cases := _cases()
	for label: String in cases:
		var object: Object = cases[label]
		var saved := SaveState.write(object)
		var skip := SaveState.skipped_of(object)
		for name: String in SaveState.script_variables(object):
			if skip.has(name):
				assert_gt(str(skip[name]).length(), 10, "%s.%s is left out with a reason" % [label, name])
				assert_false(saved.has(name), "%s.%s is left out" % [label, name])
			else:
				assert_true(saved.has(name), "%s.%s is saved" % [label, name])


func test_every_listed_variable_exists() -> void:
	var cases := _cases()
	for label: String in cases:
		var object: Object = cases[label]
		var held := SaveState.script_variables(object)
		for name: String in SaveState.skipped_of(object):
			assert_true(held.has(name), "%s has no variable %s; take it off SAVE_SKIP." % [label, name])
		for name: String in SaveState.objects_of(object):
			assert_true(held.has(name), "%s has no variable %s; take it off SAVE_OBJECTS." % [label, name])


## Where in a saved value something that is not plain data sits, or "".
func _not_plain(value: Variant, at: String) -> String:
	if value is Object or value is Callable:
		return at
	if value is Array:
		for i: int in range((value as Array).size()):
			var found := _not_plain(value[i], "%s[%d]" % [at, i])
			if not found.is_empty():
				return found
	elif value is Dictionary:
		for key: Variant in value:
			var found := _not_plain(value[key], "%s.%s" % [at, key])
			if not found.is_empty():
				return found
	return ""


func test_a_played_campaign_saves_as_plain_data_and_survives_bytes() -> void:
	var sim := Golden.play(Golden.CAMPAIGNS[0])
	var saved := sim.snapshot()
	assert_eq(_not_plain(saved, "save"), "", "an object in the save: declare its variable in SAVE_OBJECTS")
	var back: Variant = bytes_to_var(var_to_bytes(saved))
	assert_eq(JSON.stringify(back, "", true), JSON.stringify(saved, "", true), "nothing is lost as bytes")
	assert_eq(var_to_bytes(back), var_to_bytes(saved))
	assert_true(saved.has("rng_seed") and saved.has("action_log"), "the seed and the actions are saved too")
	for name: String in ["adventurers", "quests", "parties", "conversations", "staff", "runs", "traders", "weeks"]:
		assert_false((saved[name] as Variant).is_empty() if saved[name] is Array or saved[name] is Dictionary else true, "%s were saved" % name)


func test_a_snapshot_does_not_share_anything_with_the_game() -> void:
	var sim := Simulation.new(H.content_data(), 1234)
	var saved := sim.snapshot()
	var before := JSON.stringify(saved, "", true)
	H.end_days(sim, 3)
	assert_eq(JSON.stringify(saved, "", true), before, "playing on does not change what was saved")
