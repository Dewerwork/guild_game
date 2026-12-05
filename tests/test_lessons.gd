extends GutTest
## The lessons engine (onboarding brief 6.9), on lesson records written for
## the test: conditions, order, one lesson on offer at a time, done early,
## nudged and dropped, the three modes, crib pages, and what never loads.

const O := preload("res://tests/onboarding_helpers.gd")


## A lesson record for the test.
func _lesson(id: String, trigger: Dictionary, done_when: Dictionary, more: Dictionary = {}) -> Dictionary:
	var record := {"id": id, "day": 1, "trigger": trigger, "done_when": done_when,
		"say": {"default": "say %s" % id}, "nudge": {"default": "nudge %s" % id}, "early": {"default": "early %s" % id},
		"crib_page": {"title": "Page %s" % id, "text": "Text %s" % id}}
	record.merge(more, true)
	return record


func _c(kind: String, arg: Variant = "", more: Dictionary = {}) -> Dictionary:
	var out := {"kind": kind, "arg": arg}
	out.merge(more, true)
	return out


## A tutorial campaign whose lessons are these, the guide's question answered
## (unless mode is ""), and her lines so far taken.
func _sim(lessons: Array, mode: String = "full") -> Simulation:
	var data := O.data()
	data.onboarding = data.onboarding.duplicate()
	data.onboarding["lessons"] = lessons
	var sim := Simulation.new(data, O.SEED, true, true)
	if not mode.is_empty():
		O.ob(sim).guide().flags.append("mode_%s" % mode)
		O.ob(sim).settle()
	return sim


func _states(sim: Simulation) -> Dictionary:
	return O.lessons(sim)


func _said(sim: Simulation) -> Array:
	return sim.take_guide_lines().map(func(line: Dictionary) -> String: return str(line["text"]))


## Spends candles on nothing, and lets the week take notice.
func _burn(sim: Simulation, candles: int = 1) -> void:
	sim.calendar.spend(candles)
	O.ob(sim).settle()


func test_every_condition_kind_is_known_to_the_engine_and_the_validator() -> void:
	var sim := _sim([])
	var ob := O.ob(sim)
	var samples := {"all_of": [_c("always")], "any_of": [_c("always")], "not": _c("always"), "slots_spent": 0, "debriefs_waiting": 0}
	for kind: String in Lessons.CONDITIONS:
		var condition := _c(kind, samples.get(kind, ""))
		assert_typeof(Lessons.holds(ob, condition), TYPE_BOOL)
		assert_eq(Lessons._condition_problems("x", condition, sim.data).filter(func(problem: String) -> bool:
			return problem.contains("unknown condition")), [] as Array[String], kind)
	assert_gte(Lessons.CONDITIONS.size(), 24, "every kind the brief lists, and the ones the lessons needed")
	for kind: String in ["day_start", "action", "talked", "asked_twice", "ducked_out", "noted", "client_detail", "refused_request",
			"party_returned", "overdue", "no_work_left", "last_candle", "looked_in", "overheard", "asked_talk", "rumour_about",
			"corrected", "recalled", "quarrel_open", "quarrel_settled", "all_of", "any_of", "not"]:
		assert_has(Lessons.CONDITIONS, kind)
	assert_false(Lessons.holds(ob, {}), "an empty condition never holds")
	assert_false(Lessons.holds(ob, _c("no_such_kind")))
	assert_gt(Lessons._condition_problems("x", _c("no_such_kind"), sim.data).size(), 0)
	assert_gt(Lessons._condition_problems("x", _c("talked", "no_such_role"), sim.data).size(), 0)


func test_conditions_read_what_has_happened() -> void:
	var sim := _sim([])
	var ob := O.ob(sim)
	assert_true(Lessons.holds(ob, _c("always")))
	assert_true(Lessons.holds(ob, _c("mode_chosen")))
	assert_true(Lessons.holds(ob, _c("not", _c("last_candle"))))
	assert_true(Lessons.holds(ob, _c("all_of", [_c("always"), _c("applicant_waiting")])))
	assert_false(Lessons.holds(ob, _c("all_of", [_c("always"), _c("last_candle")])))
	assert_true(Lessons.holds(ob, _c("any_of", [_c("last_candle"), _c("always")])))
	# What is at the counter and on the board.
	var client := str(sim.intake[0])
	assert_true(Lessons.holds(ob, _c("client_waiting", client)))
	assert_false(Lessons.holds(ob, _c("posted", client)))
	assert_true(Lessons.holds(ob, _c("on_board", str(sim.board[0]))))
	assert_false(Lessons.holds(ob, _c("party_returned", "party_a")))
	assert_false(Lessons.holds(ob, _c("overdue", "party_b")))
	# Things looked at on the screen.
	assert_false(Lessons.holds(ob, _c("seen", "desk_top")))
	sim.noticed("desk_top")
	assert_true(Lessons.holds(ob, _c("seen", "desk_top")))
	assert_false(Lessons.holds(ob, _c("recalled")))
	sim.noticed("recall")
	assert_true(Lessons.holds(ob, _c("recalled")))
	# Actions, today or ever, and of whom.
	assert_false(Lessons.holds(ob, _c("looked_in", "yard")))
	sim.look_in("yard")
	assert_true(Lessons.holds(ob, _c("looked_in", "yard")))
	assert_true(Lessons.holds(ob, _c("action", "look_in")))
	assert_false(Lessons.holds(ob, _c("looked_in", "infirmary")))
	var veteran := ob.role("veteran_at_home")
	assert_not_null(veteran)
	assert_false(Lessons.holds(ob, _c("talked", "veteran_at_home")))
	sim.talk(veteran.id)
	var key := Simulation.chat_key(veteran.id)
	var view := sim.conversation_view(key)
	var topics: Array = (view["choices"] as Array).filter(func(choice: Dictionary) -> bool: return choice.get("topic", false))
	sim.ask(key, str(topics[0]["id"]), str(view["approaches"][0]["id"]))
	assert_true(Lessons.holds(ob, _c("talked", "veteran_at_home")))
	assert_false(Lessons.holds(ob, _c("asked_twice", "veteran_at_home")))
	assert_false(Lessons.holds(ob, _c("noted")))
	sim.set_notes(veteran.id, "A note.")
	assert_true(Lessons.holds(ob, _c("noted")))
	# Candles.
	assert_false(Lessons.holds(ob, _c("slots_spent", 2)))
	_burn(sim, 2)
	assert_true(Lessons.holds(ob, _c("slots_spent", 2)))
	_burn(sim, sim.calendar.slots_left)
	assert_true(Lessons.holds(ob, _c("last_candle")))
	# Yesterday's actions are not today's, unless asked for ever.
	sim.end_day()
	assert_false(Lessons.holds(ob, _c("action", "look_in")))
	assert_true(Lessons.holds(ob, _c("action", "look_in", {"ever": true})))
	assert_true(Lessons.holds(ob, _c("party_returned", "party_a")), "day 2: the first party is home")


func test_one_lesson_is_offered_at_a_time_in_order() -> void:
	var sim := _sim([
		_lesson("one", _c("always"), _c("seen", "a")),
		_lesson("two", _c("always"), _c("seen", "b")),
		_lesson("three", _c("always"), _c("seen", "c"), {"after": ["two"]}),
	], "")
	var ob := O.ob(sim)
	assert_eq(_states(sim), {"one": "offered", "two": "waiting", "three": "waiting"})
	assert_eq(_said(sim), ["say one"])
	assert_eq(str(Lessons.offered(ob)["id"]), "one")
	sim.noticed("a")
	assert_eq(_states(sim), {"one": "done", "two": "offered", "three": "waiting"}, "the next is offered as the first is done")
	assert_eq(_said(sim), ["say two"])
	sim.noticed("b")
	assert_eq(_states(sim), {"one": "done", "two": "done", "three": "offered"})
	sim.noticed("c")
	assert_eq(_states(sim), {"one": "done", "two": "done", "three": "done"})
	assert_true(Lessons.offered(ob).is_empty())


func test_a_lesson_waits_for_the_ones_it_comes_after() -> void:
	var sim := _sim([
		_lesson("later", _c("always"), _c("seen", "b"), {"after": ["first"]}),
		_lesson("first", _c("seen", "go"), _c("seen", "a")),
	], "")
	assert_eq(_states(sim), {"later": "waiting", "first": "waiting"}, "neither can be offered yet")
	# Done out of turn, the later one still waits: it is not even done early.
	sim.noticed("b")
	assert_eq(_states(sim)["later"], "waiting")
	sim.noticed("go")
	assert_eq(_states(sim)["first"], "offered")
	sim.noticed("a")
	assert_eq(_states(sim), {"later": "done", "first": "done"}, "then it is done at once")


func test_a_lesson_is_offered_only_on_its_days_and_put_away_after() -> void:
	var sim := _sim([
		_lesson("today", _c("seen", "never"), _c("seen", "x")),
		_lesson("tomorrow", _c("always"), _c("seen", "y"), {"day": 2}),
		_lesson("any_day", _c("seen", "z"), _c("seen", "zz"), {"day": 0}),
	], "")
	assert_eq(_states(sim), {"today": "waiting", "tomorrow": "waiting", "any_day": "waiting"})
	sim.noticed("y")
	assert_eq(_states(sim)["tomorrow"], "waiting", "not done before its day")
	sim.end_day()
	assert_eq(_states(sim), {"today": "skipped", "tomorrow": "done", "any_day": "waiting"},
		"a day's lessons are put away with the day; the next day's begin, and what was seen already counts")


func test_done_before_it_was_offered_it_is_done_quietly_with_its_early_line() -> void:
	var sim := _sim([
		_lesson("blocker", _c("always"), _c("seen", "never")),
		_lesson("quiet", _c("always"), _c("seen", "a")),
		_lesson("also", _c("always"), _c("seen", "a")),
		_lesson("wordless", _c("always"), _c("seen", "b"), {"early": {"default": ""}}),
	], "")
	_said(sim)
	sim.noticed("a")
	assert_eq(_states(sim), {"blocker": "offered", "quiet": "done", "also": "done", "wordless": "waiting"})
	assert_eq(_said(sim), ["early quiet"], "one early line a slot at most (B11)")
	sim.noticed("b")
	assert_eq(_states(sim)["wordless"], "done")
	assert_eq(_said(sim), [], "and none where the lesson has none")
	_burn(sim)
	sim.noticed("a")
	assert_eq(_said(sim), [], "a lesson is only ever done once")


func test_a_lesson_that_is_only_something_said_is_done_by_being_said() -> void:
	var sim := _sim([
		_lesson("remark", _c("slots_spent", 2), _c("always")),
	], "")
	assert_eq(_states(sim), {"remark": "waiting"}, "not done before she has said it")
	assert_eq(_said(sim), [])
	_burn(sim, 2)
	assert_eq(_states(sim), {"remark": "done"})
	assert_eq(_said(sim), ["say remark"])


func test_an_offered_lesson_is_nudged_once_then_let_go() -> void:
	var sim := _sim([
		_lesson("slow", _c("always"), _c("seen", "never"), {"nudge_after": 1, "drop_after": 2, "essential": true}),
		_lesson("next", _c("always"), _c("seen", "x"), {"essential": true}),
	], "essentials")
	var ob := O.ob(sim)
	assert_eq(_said(sim), ["say slow"])
	sim.noticed("something else")
	assert_eq(_states(sim)["slow"], "offered", "no candle has gone by")
	_burn(sim)
	assert_eq(_states(sim)["slow"], "nudged")
	assert_eq(_said(sim), ["nudge slow"])
	_burn(sim)
	assert_eq(_states(sim)["slow"], "nudged", "nudged once only")
	assert_eq(_said(sim), [])
	_burn(sim)
	assert_eq(_states(sim), {"slow": "skipped", "next": "offered"}, "dropped, and the next one offered")
	assert_eq(_said(sim), ["say next"])
	assert_eq(ob.crib.map(func(page: Dictionary) -> String: return str(page["lesson"])), ["slow"], "a skipped lesson still writes its page")
	# With no numbers of its own a lesson waits the engine's.
	assert_eq([Lessons.NUDGE_AFTER, Lessons.DROP_AFTER], [2, 3])


func test_shown_all_of_it_a_lesson_waits_and_is_never_dropped() -> void:
	var sim := _sim([
		_lesson("slow", _c("always"), _c("seen", "never"), {"nudge_after": 1, "drop_after": 2}),
		_lesson("next", _c("always"), _c("seen", "x")),
	])
	_said(sim)
	_burn(sim, 6)
	assert_eq(_states(sim), {"slow": "nudged", "next": "waiting"}, "it waits for the player")
	sim.noticed("let_go")
	assert_eq(_states(sim), {"slow": "skipped", "next": "offered"}, "the player may let it go")


func test_a_lesson_in_steps_is_walked_in_order() -> void:
	var sim := _sim([
		_lesson("walk", _c("always"), _c("seen", "end"), {"steps": [
			{"task": "First", "how": "Click the first.", "points_at": "counter", "done_when": _c("seen", "one")},
			{"task": "Second", "how": "Press Down.", "points_at": "desk_lip", "done_when": _c("seen", "two"), "say": "Now the second."},
			{"task": "Third", "how": "Click the third.", "done_when": _c("seen", "end")},
		]}),
	])
	var ob := O.ob(sim)
	_said(sim)
	var task: Dictionary = sim.onboarding_view()["task"]
	assert_eq([task["text"], task["how"], task["step"], task["of"]], ["First", "Click the first.", 1, 3])
	assert_eq(ob.pointing, ["counter"])
	sim.noticed("one")
	assert_eq(_said(sim), ["Now the second."])
	assert_eq(ob.pointing, ["desk_lip"])
	sim.noticed("two")
	task = sim.onboarding_view()["task"]
	assert_eq([task["text"], task["step"]], ["Third", 3])
	sim.noticed("end")
	assert_eq(_states(sim), {"walk": "done"})
	assert_true((sim.onboarding_view()["task"] as Dictionary).is_empty(), "nothing left to do")


func test_a_stuck_player_is_told_how() -> void:
	var sim := _sim([
		_lesson("walk", _c("always"), _c("seen", "end"), {"task": "Do it", "how": "Click the thing."}),
	])
	_said(sim)
	sim.noticed("stuck")
	assert_eq(_said(sim), ["Click the thing."], "the how, in her voice")
	sim.noticed("stuck")
	assert_eq(_said(sim), ["nudge walk"], "then her nudge")
	sim.noticed("stuck")
	assert_eq(_said(sim), ["Click the thing."])


func test_an_urgent_lesson_takes_the_offer_and_gives_it_back() -> void:
	var sim := _sim([
		_lesson("patient", _c("always"), _c("seen", "a")),
		_lesson("urgent", _c("seen", "alarm"), _c("seen", "b"), {"urgent": true}),
	], "")
	var ob := O.ob(sim)
	assert_eq(_said(sim), ["say patient"])
	sim.noticed("alarm")
	assert_eq(_states(sim), {"patient": "waiting", "urgent": "offered"})
	assert_eq(_said(sim), ["say urgent"])
	sim.noticed("b")
	assert_eq(_states(sim), {"patient": "offered", "urgent": "done"})
	assert_eq(_said(sim), [], "her first line is not said twice")
	assert_eq(str(Lessons.offered(ob)["id"]), "patient")


func test_marks_follow_the_lesson_on_offer() -> void:
	var sim := _sim([
		_lesson("first", _c("always"), _c("seen", "a"), {"points_at": ["the_board", "person:veteran_at_home", "party:party_b"]}),
		_lesson("second", _c("always"), _c("seen", "b"), {"points_at": ["snuffer"]}),
	], "")
	var ob := O.ob(sim)
	var veteran := ob.role("veteran_at_home")
	assert_eq(sim.onboarding_view()["points_at"], ["the_board", "person:%s" % veteran.id, "party:%d" % ob.party_of("party_b").id],
		"roles become the people and parties they name today")
	sim.noticed("a")
	assert_eq(sim.onboarding_view()["points_at"], ["snuffer"])
	sim.noticed("b")
	assert_eq(sim.onboarding_view()["points_at"], [], "and go when the lesson is done")


func test_the_guides_first_question_sets_the_mode() -> void:
	var lessons := [
		_lesson("core", _c("seen", "x"), _c("seen", "a"), {"essential": true}),
		_lesson("extra", _c("seen", "x"), _c("seen", "b")),
	]
	for index: int in range(Onboarding.MODES.size()):
		var sim := _sim(lessons, "")
		var ob := O.ob(sim)
		assert_eq(ob.mode, "")
		assert_false(ob.guide().scene.is_empty(), "she has a word waiting")
		assert_true(sim.talk_staff(ob.guide_id)["ok"])
		var key := Simulation.staff_key(ob.guide_id)
		var answers: Array = (sim.conversation_view(key)["choices"] as Array).filter(func(choice: Dictionary) -> bool:
			return str(choice["id"]).begins_with("scene_"))
		assert_eq(answers.size(), 3, "three answers")
		sim.choose(key, str(answers[index]["id"]))
		assert_eq(ob.mode, Onboarding.MODES[index])
		assert_eq(sim.onboarding_view()["mode"], Onboarding.MODES[index])
		match Onboarding.MODES[index]:
			"full":
				assert_eq(_states(sim), {"core": "waiting", "extra": "waiting"})
				assert_eq(ob.crib.size(), 0)
			"essentials":
				assert_eq(_states(sim), {"core": "waiting", "extra": "skipped"}, "only the essential ones are left")
				assert_eq(ob.crib.size(), 1)
			"none":
				assert_eq(_states(sim), {"core": "skipped", "extra": "skipped"})
				assert_eq(ob.crib.size(), 2, "she hands the whole book over")
				sim.take_guide_lines()
				sim.noticed("x")
				sim.noticed("a")
				assert_eq(_said(sim), [], "and says nothing more")
		# The start state, the guard and the rails run in every mode.
		assert_true(ob.no_deaths())
		assert_not_null(ob.party_of("party_b"))


func test_pages_are_written_in_the_order_lessons_finish() -> void:
	var sim := _sim([
		_lesson("a", _c("always"), _c("seen", "a")),
		_lesson("b", _c("always"), _c("seen", "b")),
		_lesson("no_page", _c("always"), _c("seen", "c"), {"crib_page": {}}),
	], "")
	sim.noticed("b")
	sim.noticed("c")
	sim.noticed("a")
	var ob := O.ob(sim)
	assert_eq(ob.crib.map(func(page: Dictionary) -> String: return str(page["title"])), ["Page b", "Page a"])
	assert_eq(sim.onboarding_view()["crib"], [{"title": "Page b", "text": "Text b", "steps": []}, {"title": "Page a", "text": "Text a", "steps": []}])


func test_a_lesson_for_a_system_not_built_never_loads() -> void:
	var lessons := [
		_lesson("built", _c("always"), _c("seen", "a")),
		_lesson("later", _c("always"), _c("seen", "b"), {"requires_system": "regional_map"}),
	]
	var sim := _sim(lessons, "")
	assert_eq(Lessons.records(sim.data).map(func(record: Dictionary) -> String: return str(record["id"])), ["built"])
	assert_eq(_states(sim), {"built": "offered"})
	sim.noticed("b")
	assert_eq(O.ob(sim).crib.size(), 0)


func test_lines_name_the_people_and_jobs_they_are_about() -> void:
	var data := O.data()
	var client := ""
	for quest_id: String in data.onboarding["quests"]:
		if int((data.onboarding["quests"][quest_id]["onboarding"] as Dictionary).get("arrives_day", 0)) == 1:
			client = quest_id
	var sim := _sim([
		_lesson("named", _c("always"), _c("seen", "a"), {"about": "veteran_at_home", "quest": client,
			"say": {"default": "Ask {name} about {quest}."}}),
	], "")
	var veteran := O.ob(sim).role("veteran_at_home")
	var lines := sim.take_guide_lines()
	assert_eq(lines.size(), 1)
	assert_eq(str(lines[0]["text"]), "Ask %s about %s." % [HallTalk.short_name(veteran.name), (sim.quests[client] as Quest).title])
	assert_eq(str(lines[0]["who"]), O.ob(sim).guide_id)
	assert_true(lines[0]["is_guide"])
	assert_eq(str(lines[0]["lesson"]), "named")


func test_a_room_keeper_gives_their_rooms_lesson() -> void:
	var sim := _sim([
		_lesson("in_the_yard", _c("always"), _c("seen", "a"), {"guide": "yard_master"}),
	], "")
	var keeper := StaffPosts.holder(sim.staff, "yard_master")
	var lines := sim.take_guide_lines()
	assert_eq(str(lines[0]["who"]), keeper.id)
	assert_false(lines[0]["is_guide"])
	assert_eq(str(lines[0]["room"]), keeper.room)


func test_the_validator_catches_a_bad_record() -> void:
	var data := O.data()
	data.onboarding = data.onboarding.duplicate()
	var bad := _lesson("bad", _c("no_such_kind"), _c("talked", "nobody_at_all"), {"after": ["missing"], "points_at": ["nowhere"],
		"guide": "no_such_post", "about": "no_such_role", "quest": "no_such_quest", "say": {"nepo": "only a variant"},
		"crib_page": {"title": "Half a page"}})
	bad.erase("nudge")
	bad.erase("early")
	data.onboarding["lessons"] = [bad, {"id": "empty"}]
	var problems := Lessons.validate(data)
	for needle: String in ["unknown condition", "nobody_at_all", "missing", "nowhere", "no_such_post", "no_such_role", "no_such_quest",
			"no default", "crib page", "has no trigger", "has no done_when", "no line to say"]:
		assert_true(problems.any(func(problem: String) -> bool: return problem.contains(needle)), "a problem mentions: %s" % needle)
	# The real records have none, and every one has a default line.
	assert_eq(Lessons.validate(O.data()), [] as Array[String])
	for record: Dictionary in Lessons.records(O.data()):
		assert_ne(Lessons._line(record, "say") + Lessons._line(record, "done"), "", str(record["id"]))


func test_when_the_week_ends_whatever_is_left_is_put_away() -> void:
	var sim := _sim([
		_lesson("all_week", _c("seen", "never"), _c("seen", "x"), {"day": 0}),
	], "full")
	var ob := O.ob(sim)
	for day: int in range(7):
		assert_eq(_states(sim), {"all_week": "waiting"})
		sim.end_day()
	assert_false(ob.active)
	assert_eq(_states(sim), {"all_week": "skipped"})
	assert_eq(ob.crib.size(), 1)
	sim.noticed("never")
	assert_eq(_states(sim), {"all_week": "skipped"}, "and nothing moves after")
