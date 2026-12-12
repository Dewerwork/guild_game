extends GutTest
## Dialog stage D7 (docs/design/dialog-direction-2026-12-04.md, section 5,
## stage 7, and 3.6): they ask the clerk. Now and then the one thing on
## someone's mind is a question for the clerk. The clerk answers it, or says
## nothing; the answer is kept on the one who asked, lands warm, plain or
## cold, and some answers come back once in a later chat. Behind
## dialog.questions, off in the tests' tuning, on in the game's.

const H := preload("res://tests/helpers.gd")
const ON := {"dialog.one_thing": true, "dialog.questions": true, "calendar.months_in_campaign": 4}


func _named(id: String, name: String, fields: Dictionary = {}) -> Dictionary:
	var out := {"name": name}
	out.merge(fields, true)
	return H.adventurer(id, "Fighter", "D", out)


## A shared question, asked of anyone who speaks in a voice type.
func _question(name: String, fields: Dictionary = {}) -> Dictionary:
	var question := {"id": name, "about": "meals", "when": {},
		"ask": {"default": ["Have you eaten today, clerk?"], "timid": ["Sorry. Have you eaten today?"]},
		"silence": {"default": ["None of my business."]},
		"answers": [
			{"id": "not_yet", "text": "Not yet.", "lands": "warm", "reply": {"default": ["There's a baker down the road."]},
				"later": {"default": ["Did you get to that baker?"]}},
			{"id": "have", "text": "I have, thanks.", "lands": "plain", "reply": {"default": ["Good."]}},
			{"id": "board", "text": "When the board's clear.", "lands": "cold", "reply": {"default": ["I only asked."]}},
		]}
	question.merge(fields, true)
	return question


## One of Mira's own, in her own words.
func _own(name: String, fields: Dictionary = {}) -> Dictionary:
	var question := {"id": "a1." + name, "who": "a1", "about": "home", "when": {},
		"ask": ["Where are you from, clerk?"], "silence": ["Fair enough."],
		"answers": [
			{"id": "coast", "text": "The coast.", "lands": "warm", "reply": ["I've never seen the sea."]},
			{"id": "here", "text": "Here.", "lands": "plain", "reply": ["Then you'll know the pie shop."]},
		]}
	question.merge(fields, true)
	return question


func _sim(questions: Array, mira: Dictionary = {}, overrides: Dictionary = ON, others: Array = []) -> Simulation:
	var people: Array = [_named("a1", "Mira Hale", mira)]
	people.append_array(others)
	return H.quiet_sim({}, people, overrides, {"questions": questions})


## Mira speaks only her own lines: a stance line of her own means no voice type.
const OWN_VOICE := {"lines": [{"id": "a1.stance.worry", "kind": "stance", "topic": "worry", "text": ["I'll look in on them."]}]}


func _transcript(view: Dictionary) -> Array:
	return view["transcript"]


func _ids(view: Dictionary) -> Array:
	return (view["choices"] as Array).map(func(choice: Dictionary) -> String: return str(choice["id"]))


func _talk(sim: Simulation, who: String = "a1") -> Dictionary:
	return sim.talk(who)["conversation"]


func _choose(sim: Simulation, choice_id: String, who: String = "a1") -> Dictionary:
	return sim.choose(Simulation.chat_key(who), choice_id)["conversation"]


func _bye(sim: Simulation, who: String = "a1") -> void:
	sim.choose(Simulation.chat_key(who), "goodbye")


## Days pass. Anything they brought to the desk meanwhile (asking for work)
## is set aside, so today is free for a question.
func _days(sim: Simulation, days: int) -> void:
	for i: int in range(days):
		sim.end_day()
	for adventurer: Adventurer in sim.adventurers:
		adventurer.mind_day = -1000


# --- The question is a beat --------------------------------------------------------


func test_a_question_opens_the_chat_and_waits_for_an_answer() -> void:
	var sim := _sim([_question("eaten")])
	var mira := sim.find_adventurer("a1")
	var view := _talk(sim)
	assert_eq(_transcript(view).size(), 1, "one line: her question")
	assert_eq(str(_transcript(view)[0]["text"]), "Have you eaten today, clerk?")
	assert_eq(_ids(view), ["answer:0", "answer:1", "answer:2", "no_answer"], "the answers, then saying nothing")
	assert_eq((view["choices"] as Array).map(func(c: Dictionary) -> String: return str(c["text"])),
		["Not yet.", "I have, thanks.", "When the board's clear.", "[Say nothing.]"])
	assert_false(view.has("approaches"), "no question sheet until it is answered")
	assert_eq(mira.mind_day, sim.calendar.day, "her one thing today")
	assert_eq(mira.asked_clerk["eaten"]["answer"], "", "asked, not yet answered")
	assert_eq(mira.asked_clerk["eaten"]["about"], "meals")


func test_the_answer_is_kept_and_she_says_something_back() -> void:
	var sim := _sim([_question("eaten")])
	var before := _transcript(_talk(sim)).size()
	var after := _choose(sim, "answer:0")
	var said := _transcript(after).slice(before)
	assert_eq(said.map(func(e: Dictionary) -> String: return str(e["text"])), ["Not yet.", "There's a baker down the road."])
	assert_eq(str(said[0]["speaker"]), "clerk")
	assert_eq(str(sim.line_log[sim.line_log.size() - 1]["line"]), "question.eaten.not_yet.reply")
	assert_eq(sim.find_adventurer("a1").asked_clerk["eaten"]["answer"], "not_yet")
	assert_true(after.has("approaches"), "then the question sheet")
	assert_has(_ids(after), "keeping")


func test_saying_nothing_is_kept_too_and_she_says_so() -> void:
	var sim := _sim([_question("eaten")])
	var before := _transcript(_talk(sim)).size()
	var after := _choose(sim, "no_answer")
	var said := _transcript(after).slice(before)
	assert_eq(said.map(func(e: Dictionary) -> String: return str(e["text"])), ["None of my business."], "no line from the clerk")
	assert_eq(sim.find_adventurer("a1").asked_clerk["eaten"]["answer"], "")
	assert_true(after.has("approaches"))


func test_how_the_answer_lands() -> void:
	var changes := {}
	for choice: String in ["answer:0", "answer:1", "answer:2", "no_answer"]:
		var sim := _sim([_question("eaten")], {"liking": 50})
		_talk(sim)
		_choose(sim, choice)
		changes[choice] = sim.find_adventurer("a1").liking - 50
	assert_eq(changes, {"answer:0": 2, "answer:1": 0, "answer:2": -2, "no_answer": -1},
		"warm, plain, cold and saying nothing (dialog.question_*_liking)")


# --- When they ask ----------------------------------------------------------------


func test_each_asks_once_and_nothing_more_for_a_while() -> void:
	var sim := _sim([_question("eaten"), _question("from")])
	var mira := sim.find_adventurer("a1")
	_talk(sim)
	_choose(sim, "answer:1")
	_bye(sim)
	var first := mira.asked_clerk.keys()
	assert_eq(first.size(), 1)
	_days(sim, 1)
	assert_true(Questions.due(sim, mira).is_empty(), "nothing within dialog.question_gap_days")
	_days(sim, sim.tuning.get_int("dialog.question_gap_days"))
	var next := Questions.due(sim, mira)
	assert_false(next.is_empty())
	assert_does_not_have(first, str(next["id"]), "the other one, never the same twice")
	mira.asked_clerk[str(next["id"])] = {"day": sim.calendar.day - 100, "answer": "", "about": "", "later": -1}
	_days(sim, sim.tuning.get_int("dialog.question_gap_days"))
	assert_true(Questions.due(sim, mira).is_empty(), "both asked")


func test_a_shared_question_is_not_asked_again_in_the_hall_within_a_week() -> void:
	var sim := _sim([_question("eaten")], {}, ON, [_named("a2", "Tomas Reed")])
	_talk(sim)
	_choose(sim, "answer:1")
	assert_true(Questions.due(sim, sim.find_adventurer("a2")).is_empty(), "Mira asked it today")
	_days(sim, sim.tuning.get_int("dialog.question_shared_gap_days"))
	assert_eq(str(Questions.due(sim, sim.find_adventurer("a2")).get("id", "")), "eaten", "a week on, Tomas may")


func test_a_question_is_her_one_thing_for_the_day() -> void:
	var sim := _sim([_question("eaten")])
	var mira := sim.find_adventurer("a1")
	mira.mind_day = sim.calendar.day
	assert_true(Questions.due(sim, mira).is_empty(), "she has brought the clerk something already")
	var view := _talk(sim)
	assert_true(view.has("approaches"), "a plain greeting and the sheet")
	assert_true(mira.asked_clerk.is_empty())


func test_with_questions_off_none_is_asked() -> void:
	for overrides: Dictionary in [{"dialog.one_thing": true}, {"dialog.questions": true}]:
		var sim := _sim([_question("eaten")], {}, overrides)
		var view := _talk(sim)
		assert_does_not_have(_ids(view), "no_answer", "%s" % [overrides])
		assert_true(sim.find_adventurer("a1").asked_clerk.is_empty())


# --- Who asks what ----------------------------------------------------------------


func test_a_shared_question_is_asked_in_their_voice_type() -> void:
	var timid := _sim([_question("eaten")], {"temperament": {"courage": 20}})
	assert_eq(Stances.voice_type(timid, timid.find_adventurer("a1")), "timid")
	assert_eq(str(_transcript(_talk(timid))[0]["text"]), "Sorry. Have you eaten today?")
	assert_eq(str(timid.line_log[timid.line_log.size() - 1]["line"]), "question.eaten.ask.timid")
	var bold := _sim([_question("eaten")], {"temperament": {"courage": 80}})
	assert_eq(str(_transcript(_talk(bold))[0]["text"]), "Have you eaten today, clerk?", "no bold wording: the default")


func test_the_cast_ask_their_own_in_their_own_words_and_no_shared_ones() -> void:
	var sim := _sim([_question("eaten"), _own("home")], OWN_VOICE)
	var mira := sim.find_adventurer("a1")
	assert_eq(str(Questions.due(sim, mira)["id"]), "a1.home")
	assert_eq(str(_transcript(_talk(sim))[0]["text"]), "Where are you from, clerk?")
	_choose(sim, "answer:0")
	_bye(sim)
	_days(sim, sim.tuning.get_int("dialog.question_gap_days") + 1)
	assert_true(Questions.due(sim, mira).is_empty(), "she never asks a shared one")
	# Someone else never asks hers.
	var other := _sim([_own("home")], {}, ON, [_named("a2", "Tomas Reed")])
	assert_true(Questions.due(other, other.find_adventurer("a2")).is_empty())


# --- Their own conditions -----------------------------------------------------------


func test_a_question_about_a_job_waits_for_one_back_lately_and_names_it() -> void:
	var question := _question("job", {"when": {"last_job": {"within_days": 3, "tier": ["triumph", "clean_success"]}},
		"ask": {"default": ["What did you make of \"{quest}\", clerk?"]},
		"answers": [
			{"id": "good", "text": "Well done.", "lands": "warm", "reply": {"default": ["I'll tell them."]},
				"later": {"default": ["I told them what you said of \"{quest}\"."]}},
			{"id": "slow", "text": "Slow.", "lands": "cold", "reply": {"default": ["Next time."]}},
		]})
	var sim := _sim([question], {}, ON, [_named("a2", "Tomas Reed")])
	var mira := sim.find_adventurer("a1")
	assert_true(Questions.due(sim, mira).is_empty(), "no job yet")
	sim.events.write(sim.calendar.day, "quest_returned", 3, {"a1": "member"}, {"tier": "retreat"}, [], "q1")
	assert_true(Questions.due(sim, mira).is_empty(), "a job that went badly")
	sim.events.write(sim.calendar.day, "quest_returned", 3, {"a1": "member"}, {"tier": "clean_success"}, [], "q1")
	assert_false(Questions.due(sim, mira).is_empty(), "back from one that went well")
	var title := sim.quest_title("q1")
	assert_eq(str(_transcript(_talk(sim))[0]["text"]), "What did you make of \"%s\", clerk?" % title)
	assert_eq(mira.asked_clerk["job"]["quest"], "q1", "the job is kept, for what she says later")
	_choose(sim, "answer:0")
	_bye(sim)
	_days(sim, sim.tuning.get_int("dialog.question_later_days"))
	assert_eq(str(_transcript(_talk(sim))[0]["text"]), "I told them what you said of \"%s\"." % title)
	# Too long ago.
	var late := _sim([question])
	late.events.write(late.calendar.day, "quest_returned", 3, {"a1": "member"}, {"tier": "triumph"}, [], "q1")
	_days(late, 4)
	assert_true(Questions.due(late, late.find_adventurer("a1")).is_empty(), "more than three days back")


func test_days_signed_at_most_and_asked() -> void:
	var new_here := _question("new_here", {"when": {"days_signed_at_most": 3}})
	var sim := _sim([new_here])
	assert_true(Questions.due(sim, sim.find_adventurer("a1")).is_empty(), "the roster the clerk found is not new")
	sim.find_adventurer("a1").signed_day = sim.calendar.day
	assert_false(Questions.due(sim, sim.find_adventurer("a1")).is_empty(), "signed on at the counter today")
	_days(sim, 5)
	assert_true(Questions.due(sim, sim.find_adventurer("a1")).is_empty(), "no longer new")
	var follow := _own("why", {"when": {"asked": "home"}})
	var own := _sim([follow, _own("home")], OWN_VOICE)
	var mira := own.find_adventurer("a1")
	assert_eq(str(Questions.due(own, mira)["id"]), "a1.home", "the follow-on waits for the first")
	mira.asked_clerk["a1.home"] = {"day": own.calendar.day - 100, "answer": "here", "about": "home", "later": -1}
	assert_eq(str(Questions.due(own, mira)["id"]), "a1.why")


# --- It comes back ------------------------------------------------------------------


func test_an_answer_comes_back_once_in_place_of_a_greeting() -> void:
	var sim := _sim([_question("eaten")])
	var mira := sim.find_adventurer("a1")
	_talk(sim)
	_choose(sim, "answer:0")
	_bye(sim)
	_days(sim, sim.tuning.get_int("dialog.question_later_days") - 1)
	assert_true(Questions.later_due(sim, mira).is_empty(), "not yet")
	_days(sim, 1)
	assert_eq(Questions.later_due(sim, mira), ["eaten", "not_yet"])
	var view := _talk(sim)
	assert_eq(str(_transcript(view)[0]["text"]), "Did you get to that baker?", "in place of her greeting")
	assert_eq(int(mira.asked_clerk["eaten"]["later"]), sim.calendar.day)
	_bye(sim)
	_days(sim, 1)
	assert_true(Questions.later_due(sim, mira).is_empty(), "once")
	assert_eq(str(_transcript(_talk(sim))[0]["text"]), "Hello.")


func test_an_answer_without_a_later_line_and_saying_nothing_never_come_back() -> void:
	for choice: String in ["answer:1", "no_answer"]:
		var sim := _sim([_question("eaten")])
		_talk(sim)
		_choose(sim, choice)
		_bye(sim)
		_days(sim, sim.tuning.get_int("dialog.question_later_days") + 1)
		assert_true(Questions.later_due(sim, sim.find_adventurer("a1")).is_empty(), choice)


func test_what_they_asked_is_saved() -> void:
	var sim := _sim([_question("eaten")])
	_talk(sim)
	_choose(sim, "answer:0")
	_bye(sim)
	sim.end_day()
	var loaded := Simulation.from_save(sim.data, sim.snapshot())
	assert_eq(loaded.find_adventurer("a1").asked_clerk, sim.find_adventurer("a1").asked_clerk)
	assert_eq(loaded.find_adventurer("a1").asked_clerk["eaten"]["answer"], "not_yet")


# --- Room for the clerk's background ----------------------------------------------


func test_an_answer_may_be_keyed_by_the_clerk_s_background_and_says_the_default() -> void:
	var question := _question("from", {"answers": [
		{"id": "coast", "text": {"default": "From the coast.", "guild_school": "From the guild school."}, "lands": "warm",
			"reply": {"default": ["The coast."]}},
		{"id": "here", "text": "From here.", "lands": "plain", "reply": {"default": ["Here."]}},
	]})
	var sim := _sim([question])
	assert_eq(Questions.validate(sim.data), [])
	var view := _talk(sim)
	assert_eq(str((view["choices"] as Array)[0]["text"]), "From the coast.")


# --- Checks -------------------------------------------------------------------------


func test_questions_are_checked() -> void:
	var bad := [
		_question("a.b"),
		_own("nobody", {"who": "a9", "id": "a9.nobody"}),
		_own("voiced", {"ask": {"default": ["Hm?"]}}),
		_question("odd", {"when": {"last_job": {"within_days": 2, "tier": "won"}, "asked": "never", "soon": true}, "colour": "red"}),
		_question("one", {"answers": [{"id": "a", "text": "A.", "lands": "warm", "reply": {"default": ["Oh."]}}]}),
		_question("bad_answers", {"answers": [
			{"id": "a", "text": "", "lands": "sideways", "reply": {"default": []}},
			{"id": "a", "text": {"noble": "Hm."}, "lands": "warm", "reply": {"shouting": ["Hey!"]}, "later": []},
		]}),
		_question("no_silence", {"silence": {"timid": ["Oh."]}}),
	]
	var data := H.custom_data([H.quest("q1")], [_named("a1", "Mira Hale")], ON, {"questions": bad})
	var problems := Questions.validate(data)
	for expected: String in [
		"Question a.b is shared, so its id has no dot.",
		"Question a9.nobody is for a9, who is not one of the hand-written cast.",
		"Question a1.voiced's ask is keyed by voice type; one of the cast speaks in their own voice.",
		"Question odd has unknown field colour.",
		"Question odd waits on a job ended won, which is not a way a job ends.",
		"Question odd waits on question never, which there is not.",
		"Question odd waits for unknown condition soon.",
		"Question one needs two or three answers.",
		"Question bad_answers's answer a has no words.",
		"Question bad_answers's answer a needs lands: warm, plain, cold.",
		"Question bad_answers's answer a's reply has no wordings.",
		"Question bad_answers's answer a needs an id of its own, with no dot.",
		"Question bad_answers's answer a's words are keyed by background and need a \"default\".",
		"Question bad_answers's answer a's reply names voice type shouting, which data/voices/ does not have.",
		"Question bad_answers's answer a's reply is keyed by voice type and needs a \"default\".",
		"Question bad_answers's answer a's later has no wordings.",
		"Question no_silence's silence is keyed by voice type and needs a \"default\".",
	]:
		assert_has(problems, expected)
	var good := H.custom_data([H.quest("q1")], [_named("a1", "Mira Hale")], ON, {"questions": [_question("eaten"), _own("home")]})
	assert_eq(Questions.validate(good), [])


func test_the_written_ones_wait_for_review() -> void:
	var data := H.content_data()
	assert_eq(Questions.validate(data), [])
	var bank := LineBank.new(data)
	assert_eq(bank.validate(data), [])
	var by_who := {}
	var shared := 0
	var voices := data.voices.map(func(record: Dictionary) -> String: return str(record["id"]))
	for question: Dictionary in data.questions:
		assert_true(bool(question.get("draft", false)), "%s is a draft" % question["id"])
		if question.has("who"):
			by_who[question["who"]] = int(by_who.get(question["who"], 0)) + 1
			continue
		shared += 1
		# Asked in every voice type: steady's is the default.
		for voice: String in voices:
			assert_true(voice == "steady" or (question["ask"] as Dictionary).has(voice), "%s asks in a %s voice" % [question["id"], voice])
	assert_between(shared, 8, 12, "about ten shared")
	# Every hand-written character of the cast has two or three of their own.
	var cast: Array = data.record_files["cast"]
	for entry: Variant in cast:
		var who := str((entry as Array)[1])
		assert_between(int(by_who.get(who, 0)), 2, 3, "%s has two or three" % who)
	for line: Dictionary in bank.lines:
		if str(line["kind"]) != Questions.KIND:
			continue
		assert_true(bool(line["draft"]), "%s is a draft" % line["id"])
		for text: Variant in line["text"]:
			assert_false(str(text).contains("—") or str(text).contains("–"), "%s has no dashes" % line["id"])
			assert_false(str(text).to_lower().contains("the desk"), "%s says nothing of the desk" % line["id"])
			if str(line["topic"]).ends_with(".later"):
				assert_false(str(text).contains("?"), "%s asks nothing: it is said in place of a greeting" % line["id"])
	for question: Dictionary in data.questions:
		for answer: Dictionary in question["answers"]:
			var words := Questions.answer_text(answer)
			assert_false(words.contains("—") or words.contains("–"), "%s %s has no dashes" % [question["id"], answer["id"]])
	var warnings := data.warnings()
	assert_has(warnings, "Draft: questions, %d of %d." % [data.questions.size(), data.questions.size()])


func test_the_question_lines_are_filed_as_questions_in_the_report() -> void:
	var TranscriptDump := load("res://tools/transcript_dump.gd")
	assert_eq(TranscriptDump.category_of_line(Questions.KIND, "eaten.ask"), "Questions for the clerk")
