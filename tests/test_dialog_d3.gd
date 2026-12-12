extends GutTest
## Dialog stage D3 (docs/design/dialog-direction-2026-12-04.md, section 5,
## stage 3, and 3.2 and 3.3): leads, follow-ups and the index. The question
## sheet's first page is how they are keeping, a few leads the clerk has
## earned by learning something of them, and business; the subjects the
## clerk can always raise are the index, on the second page, each marked
## when there is something new on it since the clerk last asked. Asking
## spends a lead. After an answer, a follow-up goes one level deeper. Behind
## dialog.leads and dialog.follow_ups, off in the tests' tuning, on in the
## game's.

const H := preload("res://tests/helpers.gd")
const Paper := preload("res://ui/paper/paper.gd")
const QuestionSheet := preload("res://ui/talk/question_sheet.gd")
const CuriousPlayer := preload("res://tools/curious_player.gd")
const ON := {"dialog.leads": true, "dialog.follow_ups": true, "dialog.one_answer": true}

var _was_quick: bool = false


func before_each() -> void:
	_was_quick = Paper.quick


func after_each() -> void:
	Paper.quick = _was_quick


func _named(id: String, name: String, fields: Dictionary = {}) -> Dictionary:
	var out := {"name": name}
	out.merge(fields, true)
	return H.adventurer(id, "Fighter", "D", out)


## Mira and Tomas back from a job, debriefed; Cass at home.
func _back_from_a_job(overrides: Dictionary = ON) -> Simulation:
	var sim := H.quiet_sim({}, [_named("a1", "Mira Hale"), _named("a2", "Tomas Reed"), _named("a3", "Cass Wren")], overrides)
	H.post(sim, "q1", "D", 2)
	H.force_margin(sim, "q1", ["a1", "a2"], 20)
	var party_id := int(H.send(sim, "q1", ["a1", "a2"])["party_id"])
	H.end_days_until(sim, sim.find_party(party_id).return_day)
	sim.debrief(party_id)
	return sim


func _choices(sim: Simulation, id: String) -> Array:
	return sim.conversation_view(Simulation.chat_key(id))["choices"]


func _choice(sim: Simulation, id: String, choice_id: String) -> Dictionary:
	for choice: Dictionary in _choices(sim, id):
		if str(choice["id"]) == choice_id:
			return choice
	return {}


func _ids(sim: Simulation, id: String) -> Array:
	return _choices(sim, id).map(func(choice: Dictionary) -> String: return str(choice["id"]))


func _said(sim: Simulation, id: String) -> Array:
	return sim.conversation_view(Simulation.chat_key(id))["transcript"]


func _last_line(sim: Simulation) -> Dictionary:
	var id := str(sim.line_log[sim.line_log.size() - 1]["line"])
	for line: Dictionary in sim.line_bank.lines:
		if line["id"] == id:
			return line
	return {"id": id}


## The event of the job they came back from.
func _returned(sim: Simulation) -> int:
	return int(sim.events.with("a1", "quest_returned")[0]["id"])


# --- The first page and the index -----------------------------------------------------


func test_the_first_page_is_how_they_are_keeping_the_leads_and_the_rest_is_the_index() -> void:
	var sim := _back_from_a_job()
	sim.talk("a1")
	var keeping := _choice(sim, "a1", "keeping")
	assert_false(bool(keeping["more"]), "how they are keeping is on the first page")
	for topic: String in ["yourself", "work", "quest:q1", "person:a2"]:
		assert_true(bool(_choice(sim, "a1", topic).get("more", false)), "%s is on the index" % topic)
	var lead := _choice(sim, "a1", "lead:quest:q1")
	assert_false(lead.is_empty(), "the report is a lead: %s" % [_ids(sim, "a1")])
	assert_false(bool(lead["more"]), "on the first page")
	assert_string_contains(str(lead["text"]), sim.quest_title("q1"), "worded from the report: %s" % lead["text"])
	assert_eq(str(lead["heading"]), "Lately")
	assert_true(bool(_choice(sim, "a1", "quest:q1")["new"]), "the job is new: never asked")
	assert_true(_ids(sim, "a1").find("keeping") < _ids(sim, "a1").find("lead:quest:q1"), "how they are keeping, then the leads")


func test_asking_a_lead_says_it_answers_it_as_its_subject_and_spends_it() -> void:
	var sim := _back_from_a_job()
	sim.talk("a1")
	var text := str(_choice(sim, "a1", "lead:quest:q1")["text"])
	var before := _said(sim, "a1").size()
	assert_true(sim.ask(Simulation.chat_key("a1"), "lead:quest:q1", "warm")["ok"])
	var said := _said(sim, "a1").slice(before)
	assert_eq(str(said[0]["text"]), text, "the clerk says the lead as worded")
	assert_eq(str(_last_line(sim).get("topic", "")), "quest", "answered with a line written for the job")
	assert_false(_ids(sim, "a1").has("lead:quest:q1"), "asked, the lead is spent")
	assert_false(bool(_choice(sim, "a1", "quest:q1")["new"]), "and nothing is new on the job")
	assert_eq(sim.knowledge.asked_floor("a1", "quest:q1"), sim.knowledge.entries.size(), "asked once what they said was heard")


func test_asking_from_the_index_spends_the_lead_too() -> void:
	var sim := _back_from_a_job()
	sim.talk("a1")
	sim.ask(Simulation.chat_key("a1"), "quest:q1", "businesslike")
	assert_false(_ids(sim, "a1").has("lead:quest:q1"))


func test_something_learned_since_makes_the_subject_new_again() -> void:
	var sim := _back_from_a_job()
	sim.talk("a1")
	sim.ask(Simulation.chat_key("a1"), "quest:q1", "warm")
	assert_false(bool(_choice(sim, "a1", "quest:q1")["new"]))
	# Tomas tells the clerk something of the job with Mira in it.
	sim.knowledge.add_heard(sim.calendar.day, "a2", "adventurer:a2", 3, "We were on it together.",
		{"events": [_returned(sim)], "people": ["a1"]})
	assert_true(bool(_choice(sim, "a1", "quest:q1")["new"]), "something new on the job")
	assert_true(bool(_choice(sim, "a1", "person:a2")["new"]), "and on Tomas")


func test_with_the_switch_off_the_sheet_is_as_it_was() -> void:
	var sim := _back_from_a_job({"dialog.one_answer": true})
	sim.talk("a1")
	assert_false(_ids(sim, "a1").any(func(id: String) -> bool: return id.begins_with("lead:")), "no leads")
	for topic: String in ["yourself", "work", "quest:q1"]:
		assert_false(bool(_choice(sim, "a1", topic)["more"]), "%s on the first page" % topic)
		assert_false(_choice(sim, "a1", topic).has("new"), "no marks")
	sim.ask(Simulation.chat_key("a1"), "quest:q1", "warm")
	assert_eq(sim.knowledge.asked, {}, "nothing kept of what was asked")


func test_a_lead_is_for_something_learned_lately() -> void:
	var overrides := ON.duplicate()
	overrides["dialog.lead_days"] = 1
	var sim := _back_from_a_job(overrides)
	H.end_days(sim, 2)
	sim.talk("a1")
	assert_false(_ids(sim, "a1").has("lead:quest:q1"), "the report is old news")
	assert_true(bool(_choice(sim, "a1", "quest:q1")["new"]), "but the job is still new on the index")


func test_at_most_leads_shown_and_one_of_each_wording() -> void:
	var sim := _back_from_a_job()
	var leads := Leads.for_person(sim, sim.find_adventurer("a1"))
	assert_lte(leads.size(), sim.tuning.get_int("dialog.leads_shown"))
	var records := leads.map(func(lead: Dictionary) -> String: return str(lead["record"]))
	for record: String in records:
		assert_eq(records.count(record), 1, "one lead of each wording")


# --- Leads from what was said and seen ------------------------------------------------------


## Something that befell Mira, with Tomas there, that the clerk has not had
## from anyone yet.
func _hurt_on_the_road(sim: Simulation) -> int:
	return sim.events.write(sim.calendar.day, "hurt", 2, {"a1": "hurt", "a2": "saw"}, {"condition": "Hurt"})


func _heard_leads(sim: Simulation) -> Array[Dictionary]:
	return Leads.for_person(sim, sim.find_adventurer("a1")).filter(func(lead: Dictionary) -> bool:
		return lead["record"] == "heard")


func test_someone_telling_of_them_is_a_lead_until_they_have_told_it_themselves() -> void:
	var sim := _back_from_a_job()
	var hurt := _hurt_on_the_road(sim)
	sim.knowledge.add_heard(sim.calendar.day, "a2", "adventurer:a2", 3, "She took a blow on the road.",
		{"events": [hurt], "people": ["a1"]})
	var heard := _heard_leads(sim)
	assert_eq(heard.size(), 1, "Tomas spoke of her: %s" % [Leads.for_person(sim, sim.find_adventurer("a1"))])
	if heard.is_empty():
		return
	assert_eq(str(heard[0]["text"]), "Tomas spoke of you.")
	assert_eq(str(heard[0]["target"]), "person:a2", "asked as Tomas")
	sim.knowledge.note_told("a1", hurt)
	assert_true(_heard_leads(sim).is_empty(), "once she has told the clerk of it herself, no lead")


func test_the_same_thing_told_again_is_no_lead() -> void:
	var sim := _back_from_a_job()
	sim.knowledge.add_heard(sim.calendar.day, "a2", "adventurer:a2", 3, "We were on it together.",
		{"events": [_returned(sim)], "people": ["a1"]})
	assert_true(_heard_leads(sim).is_empty(), "the clerk had the job from the report already")
	var hurt := _hurt_on_the_road(sim)
	sim.knowledge.add_heard(sim.calendar.day, "a2", "adventurer:a2", 3, "She took a blow on the road.",
		{"events": [hurt], "people": ["a1"]})
	assert_eq(_heard_leads(sim).size(), 1, "news, the first time")
	sim.knowledge.note_asked("a1", "person:a2")
	sim.knowledge.add_heard(sim.calendar.day, "a2", "adventurer:a2", 3, "She took a blow on the road.",
		{"events": [hurt], "people": ["a1"]})
	assert_true(_heard_leads(sim).is_empty(), "asked once, the same told again is no lead")


func test_how_someone_feels_about_them_is_no_lead() -> void:
	var sim := _back_from_a_job()
	sim.knowledge.add_heard(sim.calendar.day, "a2", "adventurer:a2", 3, "Mira's all right.", {"people": ["a1"]})
	assert_true(Leads.for_person(sim, sim.find_adventurer("a1")).all(func(lead: Dictionary) -> bool: return lead["record"] != "heard"))


func test_gossip_half_heard_at_a_table_is_a_lead_on_both_their_sheets() -> void:
	var sim := _back_from_a_job()
	var key := "overheard:%d:0" % sim.calendar.day
	sim.overheard[key] = {"day": sim.calendar.day, "fragment": {"teller": "a1", "listener": "a2", "about": ["a3"],
		"event": _returned(sim), "line": "x#0"}}
	sim.knowledge.add_overheard(sim.calendar.day, key, ["a1", "a2"], "Mira leans across to Tomas.", 0)
	for id: String in ["a1", "a2"]:
		var leads := Leads.for_person(sim, sim.find_adventurer(id)).filter(func(lead: Dictionary) -> bool:
			return lead["record"] == "fragment_name")
		assert_eq(leads.size(), 1, "on %s's sheet" % id)
		assert_eq(str(leads[0]["text"]), "I heard Cass's name at your table.")
		assert_eq(str(leads[0]["target"]), "person:a3", "asked as Cass")


func test_what_they_have_already_told_the_clerk_is_no_lead() -> void:
	var sim := _back_from_a_job()
	sim.knowledge.note_told("a1", _returned(sim))
	assert_true(Leads.for_person(sim, sim.find_adventurer("a1")).all(func(lead: Dictionary) -> bool:
		return lead["target"] != "quest:q1"), "she told the clerk of the job")


# --- Follow-ups --------------------------------------------------------------------------------


func test_after_a_person_go_on_tells_what_they_lived_through_together() -> void:
	var sim := _back_from_a_job()
	sim.talk("a1")
	sim.ask(Simulation.chat_key("a1"), "person:a2", "warm")
	assert_eq(str(_last_line(sim).get("topic", "")), "person", "one answer: how she finds him")
	assert_has(_ids(sim, "a1"), "go_on", "the clerk knows they were on a job together")
	assert_does_not_have(_ids(sim, "a1"), "two_of_you", "she has said how she feels")
	assert_eq(_ids(sim, "a1")[0], "go_on", "a follow-up comes first")
	assert_eq(str(_choice(sim, "a1", "go_on")["heading"]), "", "with no heading")
	sim.ask(Simulation.chat_key("a1"), "go_on", "warm")
	assert_eq(str(_last_line(sim).get("topic", "")), "person.shared", "one level deeper: the job they were on")
	assert_does_not_have(_ids(sim, "a1"), "go_on", "once")


func test_go_on_after_a_person_only_when_they_have_something_with_them_to_tell() -> void:
	var sim := _back_from_a_job()
	# The clerk knows they were on the job together, but she holds no memory
	# of it now: "Go on." would have nothing behind it.
	sim.find_adventurer("a1").memories.clear()
	sim.talk("a1")
	sim.ask(Simulation.chat_key("a1"), "person:a2", "warm")
	assert_does_not_have(_ids(sim, "a1"), "go_on")


func test_after_work_the_other_side_of_it() -> void:
	var sim := _back_from_a_job()
	sim.find_adventurer("a1").avoids.assign(["beasts"])
	sim.talk("a1")
	sim.ask(Simulation.chat_key("a1"), "work", "warm")
	assert_has(_ids(sim, "a1"), "rather_not")
	assert_does_not_have(_ids(sim, "a1"), "suits_you", "she has said what suits her")
	sim.ask(Simulation.chat_key("a1"), "rather_not", "warm")
	assert_eq(str(_last_line(sim).get("topic", "")), "work.avoid")
	assert_false(_ids(sim, "a1").any(func(id: String) -> bool: return Leads.FOLLOW_TOPICS.has(id)), "nothing more to follow")


func test_a_follow_up_is_only_offered_straight_after_its_answer() -> void:
	var sim := _back_from_a_job()
	sim.talk("a1")
	sim.ask(Simulation.chat_key("a1"), "work", "warm")
	sim.ask(Simulation.chat_key("a1"), "keeping", "warm")
	assert_false(_ids(sim, "a1").any(func(id: String) -> bool: return Leads.FOLLOW_TOPICS.has(id)))


func test_go_on_after_a_job_only_when_the_clerk_knows_something_befell_them() -> void:
	var sim := _back_from_a_job()
	sim.talk("a1")
	sim.ask(Simulation.chat_key("a1"), "quest:q1", "warm")
	assert_eq(Leads.knows_incident(sim, "a1", "q1"), false, "a job that went well")
	assert_does_not_have(_ids(sim, "a1"), "go_on")


func test_a_follow_up_with_nothing_behind_it_gets_a_plain_line() -> void:
	var sim := _back_from_a_job()
	sim.talk("a1")
	sim.ask(Simulation.chat_key("a1"), "work", "warm")
	var hall := sim.conversations[Simulation.chat_key("a1")] as Conversation
	hall.flags.append(Leads.SAID_FLAG + "avoid")
	var talk := HallTalk.new(sim, sim.find_adventurer("a1"), hall)
	var said := talk.answer("rather_not", "warm")
	assert_eq(said.size(), 1)
	assert_eq(str(_last_line(sim).get("topic", "")), "follow.none", "said already: %s" % [said])


func test_with_follow_ups_off_none_is_offered() -> void:
	var sim := _back_from_a_job({"dialog.leads": true, "dialog.one_answer": true})
	sim.talk("a1")
	sim.ask(Simulation.chat_key("a1"), "person:a2", "warm")
	assert_false(_ids(sim, "a1").any(func(id: String) -> bool: return Leads.FOLLOW_TOPICS.has(id)))


# --- The content, the sheet and the curious player ---------------------------------------------


func test_every_lead_record_is_checked_and_a_draft() -> void:
	var data := GameData.load_default()
	assert_eq(Leads.validate(data), [] as Array[String])
	assert_gt(data.leads.size(), 20)
	for record: Dictionary in data.leads:
		assert_true(bool(record.get("draft", false)), "%s is a draft for David" % record["id"])
	data.leads.append({"id": "bad", "knowledge": ["guessed"], "events": ["hurt"], "parts": ["nobody"], "target": "weather",
		"text": ["Well?"]})
	var problems := " ".join(PackedStringArray(Leads.validate(data)))
	for word: String in ["guessed", "nobody", "weather"]:
		assert_string_contains(problems, word)


func test_the_index_marks_what_is_new_in_faint_ink() -> void:
	Paper.quick = true
	var sheet := QuestionSheet.new()
	add_child_autofree(sheet)
	sheet.lay_at(Vector2(100, 40))
	var topic := func(id: String, text: String, heading: String, more: bool, fresh: bool) -> Dictionary:
		return {"id": id, "text": text, "heading": heading, "topic": true, "more": more, "new": fresh}
	sheet.open_for("Mira Hale", {"key": "adventurer:a1", "player": "clerk", "ended": false,
		"approaches": [{"id": "warm", "label": "Warm"}], "transcript": [],
		"choices": [topic.call("keeping", "How are you keeping?", "Them", false, false),
			topic.call("lead:quest:q1", "I read the report on \"The Mill\".", "Lately", false, false),
			topic.call("quest:q1", "\"The Mill\"", "Quests", true, true),
			topic.call("quest:q2", "\"The Weir\"", "Quests", true, false),
			{"id": "goodbye", "text": "That's all, thanks."}]})
	await wait_process_frames(3)
	var mark := sheet.find_child("New_quest_q1", true, false) as Label
	assert_not_null(mark, "the job with something new is marked")
	assert_eq(mark.text, "(new)")
	assert_null(sheet.find_child("New_quest_q2", true, false), "the other is not")


func test_the_curious_player_follows_follow_ups_and_leads_first() -> void:
	var player := CuriousPlayer.new(1)
	var choices := [{"id": "keeping", "topic": true}, {"id": "lead:quest:q1", "topic": true}, {"id": "go_on", "topic": true}]
	var none: Array[String] = []
	assert_eq(player._next_topic(null, "a1", choices, none), "lead:quest:q1", "in the order offered")
	choices.erase(choices[1])
	assert_eq(player._next_topic(null, "a1", choices, none), "go_on")
