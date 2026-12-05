extends GutTest
## Saving the tutorial week (onboarding brief 6.1): saved on any day of it
## and loaded, the rest of the week plays exactly as it would have. An old
## save, and a campaign without the tutorial, hold nothing of it.

const O := preload("res://tests/onboarding_helpers.gd")
const Clerk := preload("res://tools/tutorial_clerk.gd")

const LAST_DAY := 9


func _text(sim: Simulation) -> String:
	return JSON.stringify(sim.snapshot(), "", true)


func _reloaded(sim: Simulation) -> Simulation:
	var bytes := var_to_bytes(sim.snapshot())
	var loaded := Simulation.from_save(O.data(), bytes_to_var(bytes))
	if var_to_bytes(loaded.snapshot()) != bytes:
		fail_test("saved again on day %d, the bytes differ" % sim.calendar.day)
	return loaded


func test_saved_on_each_day_the_week_plays_on_the_same() -> void:
	var straight := O.tutorial()
	O.play_to(straight, LAST_DAY)
	var want := _text(straight)
	assert_false(O.ob(straight).active)
	for stop: int in range(1, 9):
		var sim := O.tutorial()
		var clerk := O.play_to(sim, stop)
		sim = _reloaded(sim)
		assert_not_null(sim.onboarding, "day %d: the week is in the save" % stop)
		while sim.calendar.day < LAST_DAY:
			clerk.play_day(sim)
		assert_eq(_text(sim).sha256_text(), want.sha256_text(), "saved on the morning of day %d" % stop)


func test_saved_in_the_middle_of_a_day_it_plays_on_the_same() -> void:
	var straight := O.tutorial()
	O.play_to(straight, LAST_DAY)
	var want := _text(straight)
	for stop: int in [1, 3, 5, 7]:
		var sim := O.tutorial()
		var clerk := O.play_to(sim, stop)
		clerk.play_until_bell(sim)
		var offered := str(Lessons.offered(O.ob(sim)).get("id", ""))
		var said := O.ob(sim).say_queue.size()
		sim = _reloaded(sim)
		assert_eq(str(Lessons.offered(O.ob(sim)).get("id", "")), offered, "the lesson on offer is kept")
		assert_eq(O.ob(sim).say_queue.size(), said, "and the lines not yet shown")
		sim.end_day()
		while sim.calendar.day < LAST_DAY:
			clerk.play_day(sim)
		assert_eq(_text(sim).sha256_text(), want.sha256_text(), "saved before the bell of day %d" % stop)


func test_everything_the_week_holds_is_saved() -> void:
	var sim := O.tutorial()
	O.play_to(sim, 4)
	var ob := O.ob(sim)
	var saved: Dictionary = sim.snapshot()["onboarding"]
	for name: String in SaveState.script_variables(ob):
		if Onboarding.SAVE_SKIP.has(name):
			continue
		assert_true(saved.has(name), "%s is saved" % name)
		assert_true(Onboarding.FIELD_KINDS.has(name), "%s has a kind" % name)
	var loaded := O.ob(_reloaded(sim))
	assert_eq(loaded.mode, "full")
	assert_eq(loaded.guide_id, ob.guide_id)
	assert_eq(loaded.roles, ob.roles)
	assert_eq(loaded.party_ids, ob.party_ids)
	assert_eq(loaded.lesson_state, ob.lesson_state)
	assert_eq(loaded.crib, ob.crib)
	assert_eq(loaded.acts.size(), ob.acts.size())
	assert_eq(loaded.guard_log, ob.guard_log)
	assert_eq(sim.onboarding_view(), _reloaded(sim).onboarding_view())


func test_after_the_week_the_record_stays_in_the_save() -> void:
	var sim := O.tutorial()
	O.play_to(sim, LAST_DAY)
	var loaded := _reloaded(sim)
	var ob := O.ob(loaded)
	assert_false(ob.active)
	assert_gt(ob.crib.size(), 0, "the crib book is kept for good")
	assert_eq(loaded.onboarding_view()["guide"]["at"], "gone")
	assert_eq(loaded.onboarding_view()["crib"].size(), ob.crib.size())


func test_a_campaign_without_the_tutorial_saves_nothing_of_it() -> void:
	var sim := O.plain()
	for day: int in range(3):
		sim.end_day()
	var saved := sim.snapshot()
	assert_false(saved.has("onboarding"))
	var loaded := Simulation.from_save(O.data(), bytes_to_var(var_to_bytes(saved)))
	assert_null(loaded.onboarding)
	assert_eq(JSON.stringify(loaded.snapshot(), "", true), JSON.stringify(saved, "", true))
