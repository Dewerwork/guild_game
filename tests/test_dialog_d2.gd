extends GutTest
## Dialog stage D2 (docs/design/dialog-direction-2026-12-04.md, section 5,
## stage 2, and 3.1): one thing on their mind. A memory they open a chat
## with is a beat the clerk answers: a reply that asks is answered with the
## lines already written for the job, the person or how they are; one that
## acknowledges it gets a short reply; or the clerk says nothing. A story
## scene, a request at the desk and an opener share one day: whoever has
## brought the clerk one thing today greets them plainly in the hall. Behind
## dialog.one_thing, off in the tests' tuning, on in the game's.

const H := preload("res://tests/helpers.gd")
## A job that went well is on her mind (its memory is 35 strong).
const ON := {"dialog.one_thing": true, "dialog.one_answer": true, "memory.volunteer_at": 30}


func _named(id: String, name: String, fields: Dictionary = {}) -> Dictionary:
	var out := {"name": name}
	out.merge(fields, true)
	return H.adventurer(id, "Fighter", "D", out)


func _transcript(view: Dictionary) -> Array:
	return view["transcript"]


func _ids(view: Dictionary) -> Array:
	return (view["choices"] as Array).map(func(choice: Dictionary) -> String: return str(choice["id"]))


## Mira and Tomas back from a job that went well, debriefed.
func _back_from_a_job(overrides: Dictionary = ON, margin: int = 20) -> Simulation:
	var sim := H.quiet_sim({}, [_named("a1", "Mira Hale", {"chemistry": {"a2": 6}}), _named("a2", "Tomas Reed")], overrides)
	H.post(sim, "q1", "D", 2)
	H.force_margin(sim, "q1", ["a1", "a2"], margin)
	var party_id := int(H.send(sim, "q1", ["a1", "a2"])["party_id"])
	H.end_days_until(sim, sim.find_party(party_id).return_day)
	sim.debrief(party_id)
	return sim


func _last_line_id(sim: Simulation) -> String:
	return str(sim.line_log[sim.line_log.size() - 1]["line"])


func _reply_index(view: Dictionary, text: String) -> String:
	for choice: Dictionary in view["choices"]:
		if str(choice["text"]) == text:
			return str(choice["id"])
	return ""


# --- The opener is a beat ---------------------------------------------------------


func test_a_memory_opens_the_chat_and_the_clerk_answers_it_before_the_sheet() -> void:
	var sim := _back_from_a_job()
	var mira := sim.find_adventurer("a1")
	var memory := HallTalk.mind_memory(sim, mira)
	assert_false(memory.is_empty(), "something on her mind")
	var view: Dictionary = sim.talk("a1")["conversation"]
	assert_eq(_transcript(view).size(), 1, "one line: what is on her mind")
	assert_true(_transcript(view)[0].get("can_recall", false), "it tells of something that happened")
	var ids := _ids(view)
	assert_eq(ids[ids.size() - 1], "say_nothing", "saying nothing is last")
	assert_between(ids.size(), 2, OnMind.MOST + 1, "two or three replies and saying nothing")
	assert_false(view.has("approaches"), "no question sheet until it is answered")
	assert_eq(mira.mind_day, sim.calendar.day, "her one thing today")


func test_what_happened_is_answered_with_the_lines_for_that_job_and_costs_no_patience() -> void:
	var sim := _back_from_a_job()
	var mira := sim.find_adventurer("a1")
	var view: Dictionary = sim.talk("a1")["conversation"]
	var asked := _reply_index(view, "What happened out there?")
	assert_ne(asked, "", "a job: asked what happened: %s" % [view["choices"]])
	var patience := mira.patience_left
	var before := _transcript(view).size()
	var after: Dictionary = sim.choose(Simulation.chat_key("a1"), asked)["conversation"]
	var said := _transcript(after).slice(before)
	assert_eq(said.size(), 2, "the clerk's reply, and one line back: %s" % [said])
	assert_eq(str(said[0]["text"]), "What happened out there?")
	var line := str(sim.line_log[sim.line_log.size() - 1]["line"])
	var answered: Dictionary = sim.line_bank.lines.filter(func(l: Dictionary) -> bool: return l["id"] == line).front() \
		if sim.line_bank.lines.any(func(l: Dictionary) -> bool: return l["id"] == line) else {}
	assert_eq(str(answered.get("topic", "")).get_slice(".", 0), "quest", "a line written for the job: %s" % line)
	assert_eq(mira.patience_left, patience, "a reply to her own news costs dialog.reply_patience: none")
	assert_true(after.has("approaches"), "then the question sheet")


func test_a_reply_that_acknowledges_it_gets_a_short_reply() -> void:
	var sim := _back_from_a_job()
	var view: Dictionary = sim.talk("a1")["conversation"]
	var praised := _reply_index(view, "Good work.")
	assert_ne(praised, "", "a job that went well: %s" % [view["choices"]])
	var liking := sim.find_adventurer("a1").liking
	sim.choose(Simulation.chat_key("a1"), praised)
	var line := str(sim.line_log[sim.line_log.size() - 1]["line"])
	assert_true(line.begins_with("generic.reply"), "a short reply: %s" % line)
	assert_gte(sim.find_adventurer("a1").liking, liking, "a warm word lands as warm")


func test_saying_nothing_says_nothing_and_opens_the_sheet() -> void:
	var sim := _back_from_a_job()
	var view: Dictionary = sim.talk("a1")["conversation"]
	var before := _transcript(view).size()
	var after: Dictionary = sim.choose(Simulation.chat_key("a1"), "say_nothing")["conversation"]
	assert_eq(_transcript(after).size(), before, "no line from the clerk, none from her")
	assert_true(after.has("approaches"), "the question sheet")
	assert_has(_ids(after), "keeping")


# --- One thing a day --------------------------------------------------------------


func test_she_brings_one_thing_a_day() -> void:
	var sim := _back_from_a_job()
	sim.talk("a1")
	sim.choose(Simulation.chat_key("a1"), "say_nothing")
	sim.choose(Simulation.chat_key("a1"), "goodbye")
	var again: Dictionary = sim.talk("a1")["conversation"]
	assert_string_contains(_last_line_id(sim), "greeting", "a plain greeting the second time today")
	assert_true(again.has("approaches"), "and the sheet at once")


func test_a_request_at_the_desk_is_her_one_thing() -> void:
	var sim := _back_from_a_job()
	var mira := sim.find_adventurer("a1")
	assert_false(HallTalk.mind_memory(sim, mira).is_empty())
	DeskVisits.open_request(sim, mira)
	assert_true(HallTalk.mind_memory(sim, mira).is_empty(), "she asked for work today")
	sim.talk("a1")
	assert_string_contains(_last_line_id(sim), "greeting", "so the hall gets a greeting")


func test_a_story_scene_due_comes_before_asking_for_work() -> void:
	var beat := {"id": "ask", "title": "A favour", "when": {"days_signed_at_least": 1},
		"opening": [{"speaker": "self", "text": "Can I ask you something?"}],
		"choices": [{"text": "Of course.", "reply": [{"speaker": "self", "text": "Thank you."}]}]}
	var asking := ON.duplicate()
	asking.merge({"stories.max_per_day": 2, "work_requests.chance_percent": 100, "work_requests.max_per_day": 5,
		"work_requests.cooldown_days": 0}, true)
	var sim := H.single_quest_sim({}, [H.adventurer("a1", "Fighter", "D", {"arc": [beat], "temperament": {"ambition": 90}})], asking)
	sim.end_day()
	assert_has(sim.stories, "a1", "the story scene")
	assert_does_not_have(sim.requests, "a1", "not a request as well")
	assert_eq(sim.find_adventurer("a1").mind_day, sim.calendar.day)


func test_with_one_thing_off_the_memory_is_said_at_the_opening_as_before() -> void:
	var sim := _back_from_a_job({"dialog.one_answer": true, "memory.volunteer_at": 30})
	var view: Dictionary = sim.talk("a1")["conversation"]
	assert_true(_transcript(view)[0].get("can_recall", false), "she opens with it")
	assert_true(view.has("approaches"), "and the sheet comes straight after")
	assert_false(_ids(view).any(func(id: String) -> bool: return id.begins_with("reply:")))
	assert_eq(sim.find_adventurer("a1").mind_day, -1000, "nothing kept")


# --- The replies -------------------------------------------------------------------


func test_every_event_someone_can_open_with_has_replies() -> void:
	var data := GameData.load_default()
	var bank := LineBank.new(data)
	var types := {}
	for line: Dictionary in bank.lines:
		if line["kind"] != "opener":
			continue
		for condition: Dictionary in line["when"]:
			if condition.has("event_type"):
				types[str(condition["event_type"])] = true
	for type: String in types:
		var record := OnMind.record_for(data, type)
		assert_false(record.is_empty(), "%s has replies" % type)
		assert_false((record.get("replies", []) as Array).is_empty(), type)
	assert_eq(data.replies.filter(func(r: Dictionary) -> bool: return bool(r.get("default", false))).size(), 1)
	for record: Dictionary in data.replies:
		for reply: Dictionary in record["replies"]:
			assert_true(bool(reply.get("draft", false)), "%s: \"%s\" is a draft for David" % [record["id"], reply["text"]])


func test_the_replies_fit_how_it_went_and_ask_only_what_can_be_answered() -> void:
	var sim := _back_from_a_job()
	var mira := sim.find_adventurer("a1")
	var promise := sim.events.find(sim._write_event("promise_broken", 2, {"a1": "promised", EventLog.CLERK: "promised_them"}))
	var broken := OnMind.replies_for(sim, mira, {"event": int(promise["id"]), "valence": -40})
	assert_eq(broken.map(func(r: Dictionary) -> String: return r["text"]), ["I know. I'm sorry.", "It couldn't be helped."],
		"only the replies for a broken promise")
	var died := sim.events.find(sim._write_event("died", 5, {"a2": "died", "a1": "saw"}, {}, ["a1"], "q1"))
	sim.find_adventurer("a2").alive = false
	var grief := OnMind.replies_for(sim, mira, {"event": int(died["id"]), "valence": -60})
	assert_false(grief.any(func(r: Dictionary) -> bool: return r["then"] == "ask"), "nobody to ask about: the dead are not asked after")
	var hurt := sim.events.find(sim._write_event("hurt", 2, {"a1": "hurt"}, {"where": "drill", "condition": "Hurt"}))
	var asked := OnMind.replies_for(sim, mira, {"event": int(hurt["id"]), "valence": -30})
	assert_eq(asked[0]["topic"], "keeping", "a hurt with no job is asked after as how she is")
	for replies: Array in [broken, grief, asked]:
		assert_lte(replies.size(), OnMind.MOST)


func test_the_replies_are_checked() -> void:
	var data := GameData.load_default()
	data.replies.append({"id": "bad", "events": ["hurt", "nope"], "ask": [],
		"replies": [{"text": "What?", "approach": "loud", "then": "ask", "valence": "great"}]})
	var problems := OnMind.validate(data)
	var said := "\n".join(PackedStringArray(problems))
	for expected: String in ["unknown event type nope", "both answer hurt", "needs an approach", "nothing to ask about", "valence great"]:
		assert_string_contains(said, expected)
	data.replies.append({"id": "other2", "default": true, "events": [], "replies": [{"text": "Oh.", "approach": "warm", "then": "nod"}]})
	assert_string_contains("\n".join(PackedStringArray(OnMind.validate(data))), "exactly one record with \"default\": true")


func test_the_players_answer_what_is_on_their_mind() -> void:
	const Curious := preload("res://tools/curious_player.gd")
	var sim := _back_from_a_job()
	sim.talk("a1")
	var view := sim.conversation_view(Simulation.chat_key("a1"))
	assert_eq(Curious.new(1)._reply(view["choices"]), "reply:0", "the curious player asks first")
