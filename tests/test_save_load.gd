extends GutTest
## Save and load (architecture 2.7). A campaign with every feature on is
## played; then it is played again, and at many points along the way, at the
## ends of days and in the middle of them, the game is saved to bytes and
## thrown away, and a fresh one loaded from the bytes plays on. Every later
## action's result, every day's view and the end must be what playing
## straight through gave. So nothing that matters is missing from a save.

const Golden := preload("res://tools/golden.gd")
const H := preload("res://tests/helpers.gd")

## Days after which the game is saved and loaded.
const DAY_STOPS: Array[int] = [1, 2, 6, 13, 20, 27, 34, 48]
## How many more saves fall in the middle of days.
const MID_DAY_STOPS := 24


## What each action gave, and the view after each day, as short texts.
func _play(campaign: Dictionary, actions: Array, stops: Dictionary) -> Dictionary:
	var sim := Simulation.new(Golden.data_for(campaign), int(campaign["sim_seed"]))
	var results: Array[String] = []
	var saves := 0
	for i: int in range(actions.size()):
		var action: Dictionary = actions[i]
		var text := JSON.stringify(sim.apply_action(action), "", true)
		if str(action["action"]) == "end_day":
			text += JSON.stringify(sim.view(), "", true)
		results.append(text.sha256_text())
		if stops.has(i):
			var bytes := var_to_bytes(sim.snapshot())
			sim = Simulation.from_save(Golden.data_for(campaign), bytes_to_var(bytes))
			if var_to_bytes(sim.snapshot()) != bytes:
				fail_test("saved again after action %d (%s), the bytes differ" % [i, action["action"]])
			saves += 1
	return {"results": results, "end": JSON.stringify(sim.snapshot(), "", true), "saves": saves, "sim": sim}


func _stops(actions: Array) -> Dictionary:
	var stops := {}
	var day := 1
	for i: int in range(actions.size()):
		if str(actions[i]["action"]) == "end_day":
			if DAY_STOPS.has(day):
				stops[i] = true
			day += 1
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261202
	for n: int in range(MID_DAY_STOPS):
		stops[rng.randi_range(0, actions.size() - 2)] = true
	return stops


func _first_difference(straight: Array, loaded: Array, actions: Array) -> String:
	for i: int in range(straight.size()):
		if str(straight[i]) != str(loaded[i]):
			return "action %d (%s %s) went differently after a load" % [i, actions[i]["action"], actions[i]["args"]]
	return ""


func test_a_loaded_game_plays_on_exactly_as_the_one_saved() -> void:
	for campaign: Dictionary in [Golden.CAMPAIGNS[0], Golden.CAMPAIGNS[1]]:
		var actions: Array = Golden.play(campaign).action_log.duplicate(true)
		var straight := _play(campaign, actions, {})
		var stops := _stops(actions)
		var loaded := _play(campaign, actions, stops)
		assert_eq(int(loaded["saves"]), stops.size())
		assert_gt(stops.size(), 25, "saved and loaded many times")
		assert_eq(_first_difference(straight["results"], loaded["results"], actions), "", "seeds %s" % campaign)
		assert_eq(Golden.changed_parts(JSON.parse_string(straight["end"]), JSON.parse_string(loaded["end"])),
			[] as Array[String], "the two campaigns end the same")


func test_a_save_keeps_whole_numbers_and_number_keys() -> void:
	var sim := Golden.play(Golden.CAMPAIGNS[1])
	var back: Dictionary = bytes_to_var(var_to_bytes(sim.snapshot()))
	assert_true(back["next_uid" if back.has("next_uid") else "_next_uid"] is int)
	assert_true(back["rng_seed"] is int)
	var loaded := Simulation.from_save(Golden.data(), back)
	assert_eq(loaded.calendar.day, sim.calendar.day)
	assert_eq(loaded.adventurers.size(), sim.adventurers.size())
	assert_eq(loaded.staff.keys(), sim.staff.keys(), "the staff in their order")
	assert_eq(loaded.quests.keys(), sim.quests.keys())
	assert_eq(loaded.conversations.keys(), sim.conversations.keys(), "conversations in their order")
	assert_false(loaded.visits.is_empty(), "the examiner has visited")
	for start_day: Variant in loaded.visits:
		assert_true(start_day is int, "a visit's first day is a whole number")
		for day: Variant in (loaded.visits[start_day] as Dictionary).get("seats", {}):
			assert_true(day is int, "a seat's day is a whole number")
	assert_eq(JSON.stringify(loaded.visits), JSON.stringify(sim.visits))
	assert_eq(JSON.stringify(loaded.view(), "", true), JSON.stringify(sim.view(), "", true), "and the screen shows the same")


func test_what_comes_from_content_is_the_contents_own_after_a_load() -> void:
	var sim := Golden.play(Golden.CAMPAIGNS[0])
	var data := Golden.data()
	var loaded := Simulation.from_save(data, bytes_to_var(var_to_bytes(sim.snapshot())))
	var first := loaded.adventurers[0]
	assert_true(is_same(first.sheet, data.adventurer_def(first.id)), "a sheet is the content's, not a copy")
	var member: Staff = loaded.staff.values()[0]
	assert_true(is_same(member.def, data.staff_def(member.id)))
	assert_true(is_same(loaded.tuning, data.tuning))
	for key: Variant in loaded.conversations:
		assert_not_null((loaded.conversations[key] as Conversation).graph, "%s has its dialogue" % key)


func test_a_successor_and_someone_back_from_the_dead_survive_a_load() -> void:
	var sim := Simulation.new(H.content_data(), 3)
	var hugh: Staff = sim.staff["hugh_tallis"]
	var lark := str((hugh.def["returning"] as Dictionary)["id"])
	sim.someone_elses_dead_returns(hugh, lark)
	var retiree := sim.adventurers[0]
	sim.take_on_successor(retiree.id, "orderly")
	var loaded := Simulation.from_save(H.content_data(), bytes_to_var(var_to_bytes(sim.snapshot())))
	assert_not_null(loaded.find_adventurer(lark), "she is still here")
	assert_eq(loaded.find_adventurer(lark).name, sim.find_adventurer(lark).name)
	assert_eq(loaded.find_adventurer(lark).arrives_day, sim.find_adventurer(lark).arrives_day)
	var orderly: Staff = loaded.staff["orderly_%s" % retiree.id]
	assert_eq(JSON.stringify(orderly.def), JSON.stringify((sim.staff[orderly.id] as Staff).def), "the record made when they were taken on")
	assert_eq(JSON.stringify(loaded.snapshot(), "", true), JSON.stringify(sim.snapshot(), "", true))
