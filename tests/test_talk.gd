extends GutTest
## Talking in the hall: topics from what the clerk knows, approaches,
## patience, guarded matters, and what is on someone's mind.

const H := preload("res://tests/helpers.gd")


func _sim(people: Array, overrides: Dictionary = {}, quest_fields: Dictionary = {}) -> Simulation:
	return H.quiet_sim(quest_fields, people, overrides)


func _topic_ids(sim: Simulation, key: String) -> PackedStringArray:
	var out := PackedStringArray()
	for choice: Dictionary in sim.conversation_view(key)["choices"]:
		if choice.get("topic", false):
			out.append(str(choice["id"]))
	return out


func _last_text(view: Dictionary) -> String:
	var transcript: Array = view["transcript"]
	return str(transcript[transcript.size() - 1]["text"])


func _quest_together(sim: Simulation, ids: Array, margin: int = 20) -> int:
	H.post(sim, "q1", "D", ids.size())
	H.force_margin(sim, "q1", ids, margin)
	var party_id := int(sim.dispatch("q1", ids)["party_id"])
	H.end_days_until(sim, sim.find_party(party_id).return_day)
	sim.debrief(party_id)
	return party_id


func test_topics_come_only_from_what_the_clerk_knows() -> void:
	# a3 keeps to the walls, so the clerk never sees them with anyone; a2 shares a1's table from day 1.
	var sim := _sim([H.adventurer("a1", "Fighter", "D"), H.adventurer("a2", "Cleric", "D"),
		H.adventurer("a3", "Rogue", "D", {"temperament": {"sociability": 20}})])
	sim.talk("a1")
	assert_eq(_topic_ids(sim, "adventurer:a1"), PackedStringArray(["keeping", "yourself", "work", "person:a2"]),
		"the one the clerk has seen them sit with")
	var party_id := _quest_together(sim, ["a1", "a2"])
	sim.talk("a1")
	assert_eq(_topic_ids(sim, "adventurer:a1"), PackedStringArray(["keeping", "yourself", "work", "quest:q1", "person:a2"]),
		"the quest they went on, and the one they went with; never a3")
	# Hidden things change nothing that is offered.
	var a1 := sim.find_adventurer("a1")
	a1.trust = 5
	a1.morale = 5
	a1.memories.clear()
	a1.relations["a3"]["liking"] = 90
	assert_eq(_topic_ids(sim, "adventurer:a1"), PackedStringArray(["keeping", "yourself", "work", "quest:q1", "person:a2"]))
	assert_true(sim.find_party(party_id) != null)


func test_an_incident_left_out_of_the_report_never_becomes_a_topic_but_can_be_told() -> void:
	var sim := _sim([H.adventurer("a1", "Fighter", "D"), H.adventurer("a2", "Cleric", "D")])
	H.post(sim, "q1", "D", 2)
	H.force_margin(sim, "q1", ["a1", "a2"], 20)
	var party_id := int(sim.dispatch("q1", ["a1", "a2"])["party_id"])
	sim.find_party(party_id).spared.append({"holder": "a1", "spared": "a2", "life": false})
	H.end_days_until(sim, sim.find_party(party_id).return_day)
	sim.debrief(party_id)
	var blow: Dictionary = sim.events.events.filter(func(e: Dictionary) -> bool: return e["type"] == "took_the_blow")[0]
	assert_false(sim.knowledge.knows_event(int(blow["id"])), "the report never said so")
	sim.talk("a2")
	var before := _topic_ids(sim, "adventurer:a2")
	var view: Dictionary = sim.ask("adventurer:a2", "quest:q1", "warm")["conversation"]
	assert_eq(_topic_ids(sim, "adventurer:a2"), before, "no new topic from it")
	var told := (view["transcript"] as Array).any(func(line: Dictionary) -> bool: return str(line["text"]).contains("took a blow"))
	assert_true(told, "asked about the quest, they tell it: %s" % str(view["transcript"]))
	assert_true(sim.knowledge.knows_event(int(blow["id"])), "and now the clerk knows")


func test_patience_follows_sociability_liking_and_spirits() -> void:
	var sim := _sim([
		H.adventurer("plain", "Fighter", "D"),
		H.adventurer("chatty", "Bard", "D", {"temperament": {"sociability": 90}, "liking": 80}),
		H.adventurer("low", "Rogue", "D", {"morale": 20}),
		H.adventurer("gruff", "Monk", "D", {"temperament": {"sociability": 0}, "liking": 0, "morale": 20}),
	])
	assert_eq(sim.patience_allowance(sim.find_adventurer("plain")), 6)
	assert_eq(sim.patience_allowance(sim.find_adventurer("chatty")), 12, "6 + 4 + 2")
	assert_eq(sim.patience_allowance(sim.find_adventurer("low")), 4, "low spirits take 2")
	assert_eq(sim.patience_allowance(sim.find_adventurer("gruff")), 2, "never below talk.patience_min")


func test_patience_is_shared_across_a_days_chats_and_refills_overnight() -> void:
	var sim := _sim([H.adventurer("a1", "Fighter", "D")])
	var a1 := sim.find_adventurer("a1")
	assert_eq(a1.patience_left, 6)
	sim.talk("a1")
	sim.ask("adventurer:a1", "yourself", "warm")
	sim.talk("a1")
	assert_eq(a1.patience_left, 4, "a new chat does not refill it")
	sim.ask("adventurer:a1", "yourself", "warm")
	var view: Dictionary = sim.ask("adventurer:a1", "yourself", "warm")["conversation"]
	assert_eq(a1.patience_left, 0)
	assert_true(view["ended"], "out of patience, they excuse themselves")
	assert_eq(view["end_reason"], "done")
	var again: Dictionary = sim.talk("a1")["conversation"]
	assert_true(again["ended"], "the same day, they say so kindly")
	assert_eq((again["transcript"] as Array).size(), 1)
	sim.end_day()
	assert_eq(a1.patience_left, 6)
	assert_false(sim.talk("a1")["conversation"]["ended"])


func test_running_out_of_patience_costs_nothing() -> void:
	var sim := _sim([H.adventurer("a1", "Fighter", "D", {"temperament": {"sociability": 40, "discipline": 50}})])
	var a1 := sim.find_adventurer("a1")
	var before := [a1.loyalty, a1.morale, a1.trust, a1.liking]
	sim.talk("a1")
	while sim.conversation_view("adventurer:a1")["ended"] == false:
		sim.ask("adventurer:a1", "keeping", "businesslike")
	assert_eq(a1.patience_left, 0)
	assert_eq([a1.loyalty, a1.morale, a1.trust, a1.liking], before)


func test_each_approach_lands_as_their_temperament_takes_it() -> void:
	var sim := _sim([
		H.adventurer("social", "Bard", "D", {"temperament": {"sociability": 60}}),
		H.adventurer("shy", "Rogue", "D", {"temperament": {"sociability": 20}}),
		H.adventurer("drilled", "Monk", "D", {"temperament": {"discipline": 70}}),
		H.adventurer("brave", "Fighter", "D", {"temperament": {"courage": 80}}),
		H.adventurer("meek", "Cleric", "D", {"temperament": {"courage": 40}}),
	])
	var check := func(id: String, approach: String, liking: int, trust: int, spent: int) -> void:
		var who := sim.find_adventurer(id)
		var start := [who.liking, who.trust, who.patience_left]
		sim.talk(id)
		sim.ask(Simulation.chat_key(id), "keeping", approach)
		assert_eq(who.liking - int(start[0]), liking, "%s, %s: liking" % [id, approach])
		assert_eq(who.trust - int(start[1]), trust, "%s, %s: trust" % [id, approach])
		assert_eq(int(start[2]) - who.patience_left, spent, "%s, %s: patience" % [id, approach])
	check.call("social", "warm", 1, 0, 1)
	check.call("shy", "warm", -1, 0, 1)
	check.call("drilled", "businesslike", 1, 0, 1)
	check.call("brave", "pressing", 0, -1, 2)
	check.call("meek", "pressing", -2, -1, 2)
	var pressed := sim.events.events.filter(func(e: Dictionary) -> bool: return e["type"] == "pressed_hard")
	assert_eq(pressed.size(), 1, "only pressing that lowered liking is remembered")
	assert_eq_deep(pressed[0]["people"], {"meek": "pressed", "clerk": "pressed_them"})


func test_talk_can_raise_trust_and_liking_only_so_far_in_a_day() -> void:
	var sim := _sim([H.adventurer("a1", "Bard", "D", {"temperament": {"sociability": 90}})])
	var a1 := sim.find_adventurer("a1")
	var start := a1.liking
	sim.talk("a1")
	for i: int in range(5):
		sim.ask("adventurer:a1", "keeping", "warm")
	assert_eq(a1.liking, start + 2, "talk.bond_cap_per_day")
	sim.end_day()
	sim.talk("a1")
	sim.ask("adventurer:a1", "keeping", "warm")
	assert_eq(a1.liking, start + 3, "the cap is per day")


func _guarded_sim(trust: int) -> Simulation:
	return _sim([H.adventurer("a1", "Fighter", "D", {"trust": trust, "facts": [
		{"id": "a1.open", "kind": "trade", "privacy": "open", "brief": "kept goats", "tell": ["I kept goats."]},
		{"id": "a1.guarded", "kind": "loss", "privacy": "guarded", "brief": "lost a brother", "tell": ["I had a brother."]},
		{"id": "a1.secret", "kind": "secret", "privacy": "secret", "brief": "stole a bell", "tell": ["I stole a bell."]},
	]})])


func test_a_guarded_fact_opens_with_enough_trust_and_a_secret_never() -> void:
	var low := _guarded_sim(50)
	low.talk("a1")
	assert_eq(_last_text(low.ask("adventurer:a1", "yourself", "warm")["conversation"]), "I kept goats.", "open facts first")
	var declined := _last_text(low.ask("adventurer:a1", "yourself", "warm")["conversation"])
	assert_ne(declined, "I had a brother.", "not with trust 50")
	assert_false(low.find_adventurer("a1").told_facts.has("a1.guarded"))

	var pressed := _guarded_sim(50)
	pressed.talk("a1")
	pressed.ask("adventurer:a1", "yourself", "warm")
	assert_eq(_last_text(pressed.ask("adventurer:a1", "yourself", "pressing")["conversation"]), "I had a brother.",
		"pressing lowers the bar by talk.pressing_trust_discount")

	var trusted := _guarded_sim(60)
	trusted.talk("a1")
	trusted.ask("adventurer:a1", "yourself", "warm")
	var a1 := trusted.find_adventurer("a1")
	var before := a1.trust
	assert_eq(_last_text(trusted.ask("adventurer:a1", "yourself", "warm")["conversation"]), "I had a brother.")
	assert_eq(a1.trust, before + 2, "confiding deepens trust")
	assert_eq(trusted.events.events.filter(func(e: Dictionary) -> bool: return e["type"] == "confided").size(), 1)
	trusted.end_day()
	trusted.talk("a1")
	assert_ne(_last_text(trusted.ask("adventurer:a1", "yourself", "warm")["conversation"]), "I stole a bell.", "never a secret")


func test_a_dread_is_said_aloud_only_with_enough_trust() -> void:
	var sheet := {"dreads": ["undead"], "avoids": ["traps"], "seeks": ["beasts"]}
	sheet["trust"] = 40
	var guarded := _sim([H.adventurer("a1", "Fighter", "D", sheet)])
	guarded.talk("a1")
	var said: Array = guarded.ask("adventurer:a1", "work", "warm")["conversation"]["transcript"]
	var words := " ".join(PackedStringArray(said.map(func(l: Dictionary) -> String: return str(l["text"]))))
	assert_false(words.contains("undead"), words)
	assert_true(words.contains("traps"), "only what they avoid: %s" % words)
	sheet["trust"] = 50
	var open := _sim([H.adventurer("a1", "Fighter", "D", sheet)])
	open.talk("a1")
	said = open.ask("adventurer:a1", "work", "warm")["conversation"]["transcript"]
	words = " ".join(PackedStringArray(said.map(func(l: Dictionary) -> String: return str(l["text"]))))
	assert_true(words.contains("undead"), words)


func _bad_quest_sim(fields: Dictionary = {}) -> Simulation:
	var sheet := {"dreads": ["heavy_combat"]}
	sheet.merge(fields, true)
	var sim := _sim([H.adventurer("a1", "Fighter", "D", sheet)], {"calendar.months_in_campaign": 3}, {"visible_tags": ["heavy_combat"]})
	_quest_together(sim, ["a1"], 20)
	return sim


func test_someone_with_a_fresh_memory_opens_with_it_and_the_hall_shows_it() -> void:
	var sim := _bad_quest_sim()
	var row: Dictionary = sim.view()["hall"].filter(func(r: Dictionary) -> bool: return r["id"] == "a1")[0]
	assert_true(row["has_word"], "something on their mind")
	var view: Dictionary = sim.talk("a1")["conversation"]
	var opening := str(view["transcript"][0]["text"])
	assert_false(sim.find_adventurer("a1").greetings.has(opening), "not a plain greeting: %s" % opening)
	row = sim.view()["hall"].filter(func(r: Dictionary) -> bool: return r["id"] == "a1")[0]
	assert_false(row["has_word"], "told, so the mark goes")


func test_someone_who_hides_low_spirits_does_not_open_with_a_bad_memory() -> void:
	var sim := _bad_quest_sim({"masks_morale": true})
	var view: Dictionary = sim.talk("a1")["conversation"]
	assert_true(sim.find_adventurer("a1").greetings.has(str(view["transcript"][0]["text"])))


func test_a_faded_memory_is_not_volunteered_but_is_answered() -> void:
	var sim := _bad_quest_sim()
	var a1 := sim.find_adventurer("a1")
	# A first finished quest is a defining memory, held at a floor; this one is let go.
	for memory: Dictionary in a1.memories:
		memory["floor"] = 0
	H.end_days(sim, 12)
	assert_true(HallTalk.opener_memory(a1, sim.calendar.day, sim.tuning).is_empty(), "nothing to raise")
	var view: Dictionary = sim.talk("a1")["conversation"]
	assert_true(a1.greetings.has(str(view["transcript"][0]["text"])))
	var answer := _last_text(sim.ask("adventurer:a1", "quest:q1", "warm")["conversation"])
	assert_ne(answer, "", "still answered when asked")
	assert_true(answer.contains("hazy") or answer.contains("Can't say much"),
		"answered as a faded memory, not as a fresh bad one: %s" % answer)


func test_topics_go_through_ask_and_never_choose() -> void:
	var sim := _sim([H.adventurer("a1", "Fighter", "D")])
	sim.talk("a1")
	assert_false(sim.choose("adventurer:a1", "keeping")["ok"])
	assert_false(sim.ask("adventurer:a1", "goodbye", "warm")["ok"], "graph choices are not topics")
	assert_false(sim.ask("adventurer:a1", "keeping", "sweetly")["ok"], "a known approach")
	assert_false(sim.ask("adventurer:a1", "quest:q1", "warm")["ok"], "not a quest the clerk knows they went on")
	assert_true(sim.ask("adventurer:a1", "keeping", "warm")["ok"])
	var view := sim.conversation_view("adventurer:a1")
	assert_eq((view["approaches"] as Array).map(func(a: Dictionary) -> String: return a["id"]), ["warm", "businesslike", "pressing"])


func test_quests_and_people_past_the_most_recent_few_wait_behind_others() -> void:
	var sim := _sim([H.adventurer("a1", "Fighter", "D"), H.adventurer("a2", "Cleric", "D"), H.adventurer("a3", "Rogue", "D")],
		{"talk.recent_topics_shown": 1})
	_quest_together(sim, ["a1", "a2", "a3"])
	sim.talk("a1")
	var people := (sim.conversation_view("adventurer:a1")["choices"] as Array).filter(
		func(c: Dictionary) -> bool: return str(c["id"]).begins_with("person:"))
	assert_eq(people.size(), 2)
	assert_eq(people.filter(func(c: Dictionary) -> bool: return c["more"]).size(), 1, "one shown, one behind Others")


func test_talking_is_replayed_exactly() -> void:
	var first := _bad_quest_sim()
	for approach: String in ["warm", "pressing", "businesslike"]:
		first.talk("a1")
		first.ask("adventurer:a1", "quest:q1", approach)
		first.ask("adventurer:a1", "work", approach)
		first.end_day()
	var replay := Simulation.new(first.data, first.rng_seed)
	replay.forced_rolls.append(first.parties[0].roll)
	for action: Dictionary in first.action_log:
		replay.apply_action(action)
	assert_eq(JSON.stringify(replay.snapshot()), JSON.stringify(first.snapshot()))


func test_a_mood_aside_is_left_out_rather_than_repeated() -> void:
	var sim := _sim([H.adventurer("a1", "Fighter", "D", {"temperament": {"sociability": 100}})])
	sim.find_adventurer("a1").injure(Adventurer.Condition.HURT, sim.tuning)
	sim.talk("a1")
	var asides: Array[String] = []
	for topic: String in ["keeping", "work", "yourself"]:
		var line := (sim.ask("adventurer:a1", topic, "warm")["conversation"]["transcript"] as Array).back() as Dictionary
		if line.has("aside"):
			asides.append(str(line["aside"]))
	assert_eq(asides.size(), 1, "the one hurt aside, once: %s" % str(asides))
