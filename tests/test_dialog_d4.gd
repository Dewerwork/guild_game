extends GutTest
## Dialog stage D4 (docs/design/dialog-direction-2026-12-04.md, section 5,
## stage 4, and 3.8 and 3.10): stances and links. The game supplies facts and
## the writing supplies feelings: news on someone's mind is said as a plain
## fact sentence (data/facts/), then how they take it, a stance line
## (data/stances/) in their own voice or their voice type's
## (data/voices/), or the earlier job they tie it to (a link). Behind
## dialog.stances and dialog.links, off in the tests' tuning, on in the
## game's.

const H := preload("res://tests/helpers.gd")
const ON := {"dialog.one_thing": true, "dialog.one_answer": true, "dialog.stances": true, "dialog.links": true}


func _named(id: String, name: String, fields: Dictionary = {}) -> Dictionary:
	var out := {"name": name}
	out.merge(fields, true)
	return H.adventurer(id, "Fighter", "D", out)


## Mira (with the given sheet fields), Tomas and Cass in the hall.
func _hall(mira: Dictionary = {}, overrides: Dictionary = ON) -> Simulation:
	return H.quiet_sim({}, [_named("a1", "Mira Hale", mira), _named("a2", "Tomas Reed"), _named("a3", "Cass Wren")],
		overrides)


func _event(sim: Simulation, type: String, people: Dictionary, facts: Dictionary = {}, quest_id: String = "") -> int:
	return sim.events.write(sim.calendar.day, type, 2, people, facts, [], quest_id)


## A memory of the event, as strong as given, kept by whoever is named.
func _remember(sim: Simulation, who: String, event_id: int, part: String, valence: int, strength: int = 40) -> Dictionary:
	var memory := {"event": event_id, "part": part, "via": EventLog.via_for(part), "learned": sim.calendar.day,
		"valence": valence, "strength": strength, "floor": strength, "half_life": 60}
	sim.find_adventurer(who).memories.append(memory)
	return memory


## Tomas badly hurt in the yard; Mira heard of it.
func _tomas_hurt(sim: Simulation, condition: String = "Badly hurt", quest_id: String = "") -> Dictionary:
	var facts := {"condition": condition} if not quest_id.is_empty() else {"condition": condition, "where": "training"}
	var event_id := _event(sim, "hurt", {"a2": "hurt"}, facts, quest_id)
	return _remember(sim, "a1", event_id, EventLog.HEARD_PART, -25)


func _stance(sim: Simulation, memory: Dictionary) -> String:
	return Stances.pick(sim, sim.find_adventurer("a1"), memory)


func _opening(sim: Simulation) -> String:
	var view: Dictionary = sim.talk("a1")["conversation"]
	return str((view["transcript"] as Array)[0]["text"])


func _logged(sim: Simulation) -> Array:
	return sim.line_log.map(func(row: Dictionary) -> String: return str(row["line"]))


func _line_text(sim: Simulation, id: String) -> Array:
	for line: Dictionary in sim.line_bank.lines:
		if line["id"] == id:
			return line["text"] if line["text"] is Array else [line["text"]]
	return []


# --- The stance picker -------------------------------------------------------------------


func test_their_own_news_is_pleased_or_shaken_by_how_it_went() -> void:
	var sim := _hall()
	var event_id := _event(sim, "quest_returned", {"a1": "member"})
	assert_eq(_stance(sim, _remember(sim, "a1", event_id, "member", 30)), "pleased")
	assert_eq(_stance(sim, _remember(sim, "a1", event_id, "member", -30)), "shaken")
	assert_eq(_stance(sim, _remember(sim, "a1", event_id, "member", 0)), "", "a job that was neither is no stance")


func test_a_friend_hurt_is_worry_and_a_friend_doing_well_is_pride() -> void:
	var sim := _hall({"chemistry": {"a2": 6}})
	assert_eq(Stances.bond(sim, sim.find_adventurer("a1"), sim.find_adventurer("a2")), "close")
	assert_eq(_stance(sim, _tomas_hurt(sim)), "worry")
	var rose := _event(sim, "rose_a_rank", {"a2": "grew"}, {"rank": "C"})
	assert_eq(_stance(sim, _remember(sim, "a1", rose, EventLog.HEARD_PART, 10)), "pride")


func test_someone_else_doing_well_is_envy_to_the_ambitious_and_admiration_to_the_rest() -> void:
	var sim := _hall({"temperament": {"ambition": 70}})
	var rose := _event(sim, "rose_a_rank", {"a2": "grew"}, {"rank": "C"})
	assert_eq(Stances.bond(sim, sim.find_adventurer("a1"), sim.find_adventurer("a2")), "distant")
	assert_eq(_stance(sim, _remember(sim, "a1", rose, EventLog.HEARD_PART, 10)), "envy")
	sim = _hall()
	rose = _event(sim, "rose_a_rank", {"a2": "grew"}, {"rank": "C"})
	assert_eq(_stance(sim, _remember(sim, "a1", rose, EventLog.HEARD_PART, 10)), "admiration")


func test_a_rivals_rise_to_someone_without_ambition_is_no_stance() -> void:
	var sim := _hall({"chemistry": {"a2": -6}})
	assert_eq(Stances.bond(sim, sim.find_adventurer("a1"), sim.find_adventurer("a2")), "rival")
	var rose := _event(sim, "rose_a_rank", {"a2": "grew"}, {"rank": "C"})
	var memory := _remember(sim, "a1", rose, EventLog.HEARD_PART, 10)
	assert_eq(_stance(sim, memory), "", "neutral")
	assert_true(Stances.news_memory(sim, sim.find_adventurer("a1")).is_empty(), "and a neutral stance is not spoken")


func test_someone_hurt_on_a_job_is_told_you_so_to_the_hard_and_unease_to_the_rest() -> void:
	var sim := _hall({"temperament": {"empathy": 30}})
	assert_eq(_stance(sim, _tomas_hurt(sim, "Hurt", "q1")), "told_you_so")
	sim = _hall({"temperament": {"empathy": 60}})
	assert_eq(_stance(sim, _tomas_hurt(sim, "Hurt", "q1")), "unease")
	sim = _hall({"temperament": {"empathy": 60}})
	assert_eq(_stance(sim, _tomas_hurt(sim, "Hurt")), "", "not on a job: nobody saw it coming")


func test_someone_hurt_on_a_job_they_were_on_is_guilt() -> void:
	var sim := _hall({"temperament": {"empathy": 60}})
	var event_id := _event(sim, "hurt", {"a2": "hurt", "a1": "saw"}, {"condition": "Badly hurt"}, "q1")
	assert_eq(_stance(sim, _remember(sim, "a1", event_id, "saw", -20)), "guilt")


func test_a_death_is_grief_close_or_distant_and_a_return_from_the_dead_is_relief() -> void:
	var sim := _hall({"chemistry": {"a2": 6, "a3": 0}})
	sim.find_adventurer("a2").alive = false
	var died := _event(sim, "died", {"a2": "died"}, {}, "q1")
	assert_eq(_stance(sim, _remember(sim, "a1", died, EventLog.HEARD_PART, -40)), "grief_close")
	var cass := _event(sim, "died", {"a3": "died"}, {}, "q1")
	assert_eq(_stance(sim, _remember(sim, "a1", cass, EventLog.HEARD_PART, -20)), "grief_distant")
	sim = _hall({"chemistry": {"a2": 6}})
	var back := _event(sim, "came_back", {"a2": "came_back"})
	assert_eq(_stance(sim, _remember(sim, "a1", back, EventLog.HEARD_PART, 20)), "relief",
		"relief outweighs worry and pride")


func test_brought_home_by_someone_is_grateful_and_bringing_a_friend_home_is_relief() -> void:
	var sim := _hall({"chemistry": {"a2": 6}})
	var event_id := _event(sim, "rescued", {"a1": "rescued", "a2": "rescuer"}, {}, "q1")
	assert_eq(_stance(sim, _remember(sim, "a1", event_id, "rescued", 30)), "grateful", "not relief at being found")
	sim = _hall({"chemistry": {"a2": 6}})
	event_id = _event(sim, "rescued", {"a2": "rescued", "a1": "rescuer"}, {}, "q1")
	assert_eq(_stance(sim, _remember(sim, "a1", event_id, "rescuer", 30)), "relief")
	sim = _hall({"temperament": {"ambition": 70}})
	event_id = _event(sim, "took_the_blow", {"a2": "shielded", "a1": "spared"}, {"life": true}, "q1")
	assert_eq(_stance(sim, _remember(sim, "a1", event_id, "spared", 30)), "grateful", "not envy of whoever saved her")


# --- Voice types -------------------------------------------------------------------------


func test_a_generated_adventurer_speaks_in_the_voice_type_their_temperament_gives() -> void:
	var cases := [[{}, "steady"], [{"courage": 30}, "timid"], [{"empathy": 70}, "warm"], [{"ambition": 70}, "proud"],
		[{"courage": 80}, "bold"], [{"courage": 30, "empathy": 70}, "timid"]]
	for case: Array in cases:
		var sim := _hall({"temperament": case[0]})
		assert_eq(Stances.voice_type(sim, sim.find_adventurer("a1")), case[1], "%s" % [case[0]])


func test_a_voice_type_on_the_sheet_wins_and_the_cast_speak_only_their_own_lines() -> void:
	var sim := _hall({"voice_type": "warm", "temperament": {"courage": 20}})
	assert_eq(Stances.voice_type(sim, sim.find_adventurer("a1")), "warm")
	var own := {"lines": [{"id": "mira.stance.worry", "kind": "stance", "topic": "worry", "text": "I'll look in on them.",
		"draft": true}]}
	sim = _hall(own)
	var mira := sim.find_adventurer("a1")
	assert_eq(Stances.voice_type(sim, mira), "", "stance lines of her own: no voice type")
	assert_true(Stances.has_line(sim, mira, "worry"))
	assert_false(Stances.has_line(sim, mira, "pride"), "no shared line for a stance she has none of")


# --- What they open with -----------------------------------------------------------------


func test_news_of_a_friend_hurt_opens_with_the_fact_then_how_they_take_it() -> void:
	var sim := _hall({"chemistry": {"a2": 6}})
	var memory := _tomas_hurt(sim)
	var mira := sim.find_adventurer("a1")
	assert_eq(HallTalk.mind_memory(sim, mira), memory, "the news is on her mind")
	var said := _opening(sim)
	assert_has(_logged(sim), "fact.hurt.other")
	assert_has(_logged(sim), "stance.worry.steady")
	assert_true(said.begins_with("Tomas got badly hurt. "), said)
	var stance := str(_line_text(sim, "stance.worry.steady")[0]).replace("{person}", "Tomas")
	assert_true(said.ends_with(stance), "the stance line follows the fact: %s" % said)
	assert_true(sim.knowledge.told_by("a1").has(int(memory["event"])), "the clerk has it from her")
	assert_true(Stances.news_memory(sim, mira).is_empty(), "told, it is not on her mind again")


func test_a_condition_the_scale_does_not_name_reads_as_hurt() -> void:
	var sim := _hall({"chemistry": {"a2": 6}})
	_tomas_hurt(sim, "a sprained ankle")
	assert_true(_opening(sim).begins_with("Tomas got hurt. "))


func test_news_that_names_no_job_is_said_without_one() -> void:
	var sim := _hall({"chemistry": {"a2": 6}})
	var made := sim.beliefs.add_unreal(sim.calendar.day, "rescued", {"a2": "rescued", "a3": "rescuer"}, {})
	_remember(sim, "a1", int(made["id"]), EventLog.HEARD_PART, -20)
	var said := _opening(sim)
	assert_true(said.begins_with("Tomas had to be brought home. "), said)


func test_their_own_job_is_a_fact_and_a_stance_when_no_opener_of_their_own_fits() -> void:
	var sim := _hall()
	var event_id := _event(sim, "hurt", {"a1": "hurt"}, {"condition": "Hurt", "where": "training"})
	_remember(sim, "a1", event_id, "hurt", -30, 45)
	var said := _opening(sim)
	assert_has(_logged(sim), "fact.hurt.self")
	assert_has(_logged(sim), "stance.shaken.steady")
	assert_true(said.begins_with("I got hurt. "), said)


func test_an_opener_of_their_own_comes_before_a_fact_and_a_stance() -> void:
	var own := {"lines": [{"id": "mira.opener.hurt", "kind": "opener", "when": [{"event_type": "hurt"}],
		"text": "Took a knock in the yard. Nothing broken.", "draft": true}]}
	var sim := _hall(own)
	var event_id := _event(sim, "hurt", {"a1": "hurt"}, {"condition": "Hurt", "where": "training"})
	_remember(sim, "a1", event_id, "hurt", -30, 45)
	assert_eq(_opening(sim), "Took a knock in the yard. Nothing broken.")
	assert_does_not_have(_logged(sim), "fact.hurt.self")


func test_news_of_someone_she_takes_no_stance_on_is_not_on_her_mind() -> void:
	var sim := _hall({"chemistry": {"a2": -6}})
	var rose := _event(sim, "rose_a_rank", {"a2": "grew"}, {"rank": "C"})
	_remember(sim, "a1", rose, EventLog.HEARD_PART, 10, 60)
	assert_true(HallTalk.mind_memory(sim, sim.find_adventurer("a1")).is_empty())


func test_news_below_stance_at_is_not_on_her_mind() -> void:
	var sim := _hall({"chemistry": {"a2": 6}})
	var event_id := _event(sim, "hurt", {"a2": "hurt"}, {"condition": "Hurt", "where": "training"})
	_remember(sim, "a1", event_id, EventLog.HEARD_PART, -10, int(sim.tuning.get_float("dialog.stance_at")) - 1)
	assert_true(Stances.news_memory(sim, sim.find_adventurer("a1")).is_empty())


func test_the_replies_to_news_are_about_the_one_it_happened_to() -> void:
	var sim := _hall({"chemistry": {"a2": 6}})
	var memory := _tomas_hurt(sim)
	var view: Dictionary = sim.talk("a1")["conversation"]
	var texts := (view["choices"] as Array).map(func(choice: Dictionary) -> String: return str(choice["text"]))
	assert_has(texts, "Were you close?")
	assert_has(texts, "I'm sorry to hear it.")
	assert_does_not_have(texts, "Good news, that.", "the replies fit how it went")
	var replies := OnMind.replies_for(sim, sim.find_adventurer("a1"), memory)
	assert_eq(str(replies[0]["topic"]), "person:a2", "asking is asking about him")


# --- Links -------------------------------------------------------------------------------


## Mira and Tomas back from q1 together, Mira's memory of it strong; then,
## days later, Tomas hurt in the yard and Mira hears of it.
func _hurt_after_a_job_together() -> Simulation:
	var sim := _hall({"chemistry": {"a2": 6}})
	H.post(sim, "q1", "D", 2)
	H.force_margin(sim, "q1", ["a1", "a2"], 20)
	var party_id := int(H.send(sim, "q1", ["a1", "a2"])["party_id"])
	H.end_days_until(sim, sim.find_party(party_id).return_day)
	sim.debrief(party_id)
	var mira := sim.find_adventurer("a1")
	for memory: Dictionary in mira.memories:
		memory["strength"] = 50
		memory["floor"] = 50
	sim.knowledge.note_told("a1", int(sim.events.with("a1", "quest_returned")[0]["id"]))
	H.end_days(sim, 2)
	_remember(sim, "a1", _event(sim, "hurt", {"a2": "hurt"}, {"condition": "Hurt", "where": "training"}),
		EventLog.HEARD_PART, -10, 60)
	return sim


func test_news_of_someone_she_was_on_a_job_with_is_tied_to_that_job() -> void:
	var sim := _hurt_after_a_job_together()
	var mira := sim.find_adventurer("a1")
	var news := Stances.news_memory(sim, mira)
	assert_false(news.is_empty())
	var link := Stances.link_for(sim, mira, news)
	assert_eq(str(link.get("link", "")), "person")
	assert_eq(str(link.get("earlier", "")), "q1")
	var said := _opening(sim)
	assert_true(_logged(sim).any(func(id: String) -> bool: return id.begins_with("generic.link.person")), "%s" % [_logged(sim)])
	assert_string_contains(said, sim.quest_title("q1"), "the earlier job by name")
	assert_false(_logged(sim).any(func(id: String) -> bool: return id.begins_with("stance.")), "a link in place of the stance")


func test_without_links_the_stance_is_said() -> void:
	var overrides := ON.duplicate()
	overrides["dialog.links"] = false
	var sim := _hall({"chemistry": {"a2": 6}}, overrides)
	_tomas_hurt(sim)
	_opening(sim)
	assert_has(_logged(sim), "stance.worry.steady")


func test_the_same_kind_of_job_is_a_link_by_job() -> void:
	var sim := _hall()
	var then := _event(sim, "quest_returned", {"a1": "member"}, {"tags": ["undead"]}, "q1")
	_remember(sim, "a1", then, "member", 20, 50)
	H.end_days(sim, 1)
	var now := _event(sim, "hurt", {"a2": "hurt"}, {"condition": "Hurt", "tags": ["undead"]}, "q9")
	var link := Stances.link_for(sim, sim.find_adventurer("a1"), _remember(sim, "a1", now, EventLog.HEARD_PART, -10))
	assert_eq(link, {"link": "job", "earlier": "q1", "person": ""})


# --- Off, and the checks -----------------------------------------------------------------


func test_with_stances_off_news_is_not_on_her_mind_and_her_own_opens_as_before() -> void:
	var overrides := ON.duplicate()
	overrides["dialog.stances"] = false
	overrides["dialog.links"] = false
	var sim := _hall({"chemistry": {"a2": 6}}, overrides)
	_tomas_hurt(sim)
	assert_true(HallTalk.mind_memory(sim, sim.find_adventurer("a1")).is_empty())
	sim.talk("a1")
	assert_false(_logged(sim).any(func(id: String) -> bool: return id.begins_with("fact.") or id.begins_with("stance.")))


func test_stances_voices_and_facts_are_checked() -> void:
	var data := H.content_data()
	assert_eq(Stances.validate(data), [] as Array[String], "the game's own")
	data.stances.append({"id": "bad", "when": [{"fortune": "great"}, {"wobbly": true}, {"event_type": "nope"},
		{"trait_at_least": {"cheer": 50}}], "colour": "red"})
	data.voices.append({"id": "loud", "when": [{"whose": "self", "bond": "close"}]})
	data.facts.append({"id": "not_an_event", "lines": []})
	data.stances.append({"id": "parts", "when": [{"my_part": "dancer"}]})
	data.adventurers.append({"id": "zz", "voice_type": "mumbling"})
	var problems := "\n".join(PackedStringArray(Stances.validate(data)))
	for expected: String in ["fortune to be great", "unknown condition wobbly", "event type nope", "trait cheer", "part dancer",
			"unknown field colour", "not a one-key object", "Fact not_an_event", "voice type mumbling"]:
		assert_string_contains(problems, expected)


func test_every_new_stance_voice_and_fact_is_a_draft_and_fills_its_names_right() -> void:
	var data := H.content_data()
	for record: Dictionary in data.stances + data.voices + data.facts:
		assert_true(bool(record.get("draft", false)), "%s is a draft until reviewed" % record["id"])
	for record: Dictionary in data.facts:
		for line: Dictionary in record["lines"]:
			assert_true(bool(line.get("draft", record.get("draft", false))), str(line["id"]))
			var about_self := (line.get("when", []) as Array).has({"about_self": true})
			for text: String in (line["text"] if line["text"] is Array else [line["text"]]):
				assert_eq(text.contains("{person}"), not about_self,
					"%s: their own news in the first person, anyone else's by name: %s" % [line["id"], text])
	for record: Dictionary in data.stances:
		for line: Dictionary in record.get("lines", []):
			for text: String in (line["text"] if line["text"] is Array else [line["text"]]):
				assert_false(text.contains("{quest}") or text.contains("{condition}"),
					"%s never restates the fact: %s" % [line["id"], text])
