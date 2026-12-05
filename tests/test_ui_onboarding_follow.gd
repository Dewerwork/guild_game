extends GutTest
## Proof that the tutorial week can be followed by someone who knows nothing
## but what is on screen: tools/mark_follower.gd plays it, clicking only what
## is marked and pressing only the key an arrow shows. If it cannot finish a
## lesson, the test names the step it was stuck on.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const Follower := preload("res://tools/mark_follower.gd")
const Clerk := preload("res://tools/tutorial_clerk.gd")

## Lessons the follower cannot finish from the marks alone yet. None is
## essential. Each is a hole in the hand-holding still to be closed; a
## lesson that joins this list without being written here fails the test.
const KNOWN_HOLES: Array[String] = ["d3_overheard", "d4_mark", "d4_appraise", "d4_armoury", "d4_talk"]

var main: Main
var stage: SubViewport


func before_each() -> void:
	# The follower clicks where things are on screen, so the screen has a
	# window of its own, full size and out from under the test runner's.
	stage = SubViewport.new()
	stage.size = Vector2i(1920, 1080)
	stage.handle_input_locally = true
	stage.gui_embed_subwindows = true
	add_child_autofree(stage)
	main = MainScene.instantiate() as Main
	main.start_seed = 1234
	main.stamp_seconds = 0.0
	main.use_settings = false
	main.skip_moves = true
	main.start_tutorial = true
	stage.add_child(main)
	await wait_process_frames(2)


func after_each() -> void:
	await wait_process_frames(2)


func _ob() -> Onboarding:
	return main.sim.onboarding as Onboarding


## Every essential lesson of a day, and how it ended.
func _essentials(day: int) -> Dictionary:
	var out := {}
	for record: Dictionary in Lessons.records(main.sim.data):
		if int(record.get("day", 0)) == day and bool(record.get("essential", false)):
			out[str(record["id"])] = Lessons.state_of(_ob(), str(record["id"]))
	return out


func _assert_all_done(day: int, follower: Follower) -> void:
	var states := _essentials(day)
	for lesson_id: String in states:
		assert_eq(str(states[lesson_id]), Lessons.DONE, "%s on day %d. %s" % [lesson_id, day, follower.stuck])


func test_the_first_day_can_be_followed_from_the_letter_to_the_bell() -> void:
	var follower := Follower.new(main)
	var done := await follower.play(func() -> bool: return int(main.sim.view()["day"]) >= 2, 600)
	if not done:
		gut.p("\n".join(PackedStringArray(follower.log)))
	assert_true(done, "the day is played to its end. %s" % follower.stuck)
	_assert_all_done(1, follower)


func test_the_whole_week_can_be_followed_to_her_leaving() -> void:
	var follower := Follower.new(main)
	var done := await follower.play(func() -> bool: return int(main.sim.view()["day"]) >= 8, 2000)
	if not done:
		gut.p("\n".join(PackedStringArray(follower.log.slice(-40))))
	assert_true(done, "seven days are played to their ends. %s" % follower.stuck)
	assert_eq(str(main.sim.onboarding_view()["guide"]["at"]), "gone", "she has gone")
	for day: int in range(1, 8):
		_assert_all_done(day, follower)
	# Nothing essential was let go, and nothing new has joined the holes.
	for hole: String in follower.holes:
		var lesson_id := hole.get_slice("/", 0)
		assert_has(KNOWN_HOLES, lesson_id, "the marks did not get this lesson done: %s" % hole)
		for record: Dictionary in Lessons.records(main.sim.data):
			if str(record["id"]) == lesson_id:
				assert_false(bool(record.get("essential", false)), "an essential lesson was let go: %s" % hole)
	for row: Dictionary in main.sim.view()["hall"]:
		assert_false(bool(row.get("dead", false)), "nobody dies in her week")
