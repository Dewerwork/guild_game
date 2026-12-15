extends GutTest
## Every piece of state says what kind of thing it is (FieldKinds): the world
## now, what happened, the clerk's record, content, work in progress, derived,
## a holder of other state, or bookkeeping. A new variable must be given a
## kind the day it is added. The kinds agree with what is saved and with what
## is hidden: content and caches are what a save leaves out, and nothing the
## clerk wrote down is a hidden truth.

const H := preload("res://tests/helpers.gd")
const PlotHelpers := preload("res://tests/plot_helpers.gd")
const DIALOG_FIXTURE := "res://tests/fixtures/dialog_test.json"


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


func test_every_variable_has_a_kind_and_every_kind_is_one_of_the_eight() -> void:
	var cases := _cases()
	var count := 0
	for label: String in cases:
		var kinds := FieldKinds.of(cases[label])
		var held := SaveState.script_variables(cases[label])
		for name: String in held:
			assert_true(kinds.has(name), "%s.%s has a kind in FIELD_KINDS" % [label, name])
			count += 1
		for name: String in kinds:
			assert_true(held.has(name), "%s has no variable %s; take it off FIELD_KINDS." % [label, name])
			assert_true(FieldKinds.KINDS.has(str(kinds[name])), "%s.%s is of a known kind (%s)" % [label, name, kinds[name]])
		for name: String in FieldKinds.mixed_of(cases[label]):
			assert_true(held.has(name), "%s has no variable %s; take it off MIXED." % [label, name])
	assert_gt(count, 440, "every state class was looked at")


func test_kinds_agree_with_what_a_save_leaves_out() -> void:
	var cases := _cases()
	for label: String in cases:
		var kinds := FieldKinds.of(cases[label])
		var skip := SaveState.skipped_of(cases[label])
		for name: String in skip:
			var kind := str(kinds.get(name, ""))
			var allowed := ["content", "derived", "meta", "temporary"]
			# Saved after all, under a name of its own or only where it is used:
			# then the class must write and read it itself.
			if str(skip[name]).ends_with("(save_extra)") and not allowed.has(kind):
				assert_true(cases[label].has_method("save_extra") and cases[label].has_method("load_extra"),
					"%s.%s is saved by save_extra, so %s writes it and reads it back" % [label, name, label])
				continue
			assert_true(allowed.has(kind), "%s.%s is not saved, so it is content, derived, bookkeeping or between steps, not %s" % [label, name, kind])
		for name: String in kinds:
			if str(kinds[name]) == "content" and label != "Staff":
				assert_true(skip.has(name), "%s.%s is content, so a save leaves it out" % [label, name])
		for name: String in SaveState.objects_of(cases[label]):
			assert_true(["holds", "meta"].has(str(kinds.get(name, ""))), "%s.%s holds other state (or a generator)" % [label, name])


func test_nothing_the_clerk_wrote_down_is_a_hidden_truth() -> void:
	var cases := _cases()
	for label: String in Visibility.HIDDEN:
		var kinds := FieldKinds.of(cases[label])
		for name: String in Visibility.HIDDEN[label]:
			assert_true(["now", "then", "content", "temporary"].has(str(kinds[name])),
				"%s.%s is hidden, so it is a truth, not the clerk's record or a tally (%s)" % [label, name, kinds[name]])
