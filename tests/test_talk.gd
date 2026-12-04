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
	var party_id := int(H.send(sim, "q1", ids)["party_id"])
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
	var party_id := int(H.send(sim, "q1", ["a1", "a2"])["party_id"])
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
	assert_true(HallTalk.opener_memory(a1, sim.calendar.day, sim.tuning, sim.knowledge.told_by(a1.id)).is_empty(), "nothing to raise")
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
	sim.find_adventurer("a1").injure(Adventurer.Condition.HURT, sim.tuning, "", 0, sim.knowledge)
	sim.talk("a1")
	var asides: Array[String] = []
	for topic: String in ["keeping", "work", "yourself"]:
		var line := (sim.ask("adventurer:a1", topic, "warm")["conversation"]["transcript"] as Array).back() as Dictionary
		if line.has("aside"):
			asides.append(str(line["aside"]))
	assert_eq(asides.size(), 1, "the one hurt aside, once: %s" % str(asides))


func test_people_answers_say_what_the_pair_are_to_each_other() -> void:
	var sim := _sim([
		H.adventurer("a1", "Fighter", "D", {"chemistry": {"a2": 5, "a3": -5}, "trust": 52}),
		H.adventurer("a2", "Cleric", "D", {"chemistry": {"a1": 5}}),
		H.adventurer("a3", "Rogue", "D", {"chemistry": {"a1": 0}}),
	])
	assert_eq(sim.relations.kind_of("a1", "a2"), "friends")
	assert_eq(sim.relations.kind_of("a1", "a3"), "grudge")
	sim.talk("a1")
	var said := _texts(sim.ask("adventurer:a1", "person:a2", "warm")["conversation"])
	assert_true(said.any(func(t: String) -> bool: return t.contains("friend") or t.contains("Better than most")), str(said))
	# Naming a3 as someone they will not go out with makes a3 a topic.
	sim.ask("adventurer:a1", "work", "warm")
	said = _texts(sim.ask("adventurer:a1", "person:a3", "warm")["conversation"])
	assert_true(said.any(func(t: String) -> bool: return t.contains("forgiven")), "a grudge they hold: %s" % str(said))
	# A romance is for a clerk they trust (talk.romance_trust_at).
	sim.relations.pairs[Chemistry.pair_key("a1", "a2")]["romance"] = "couple"
	sim.end_day()
	sim.talk("a1")
	said = _texts(sim.ask("adventurer:a1", "person:a2", "warm")["conversation"])
	assert_true(said.any(func(t: String) -> bool: return t == "We get on." or t.contains("Why do you ask")), "deflected: %s" % str(said))
	sim.find_adventurer("a1").trust = 60
	sim.end_day()
	sim.talk("a1")
	said = _texts(sim.ask("adventurer:a1", "person:a2", "warm")["conversation"])
	assert_true(said.any(func(t: String) -> bool: return t.contains("together")), "told: %s" % str(said))


func _texts(view: Dictionary) -> Array:
	return (view["transcript"] as Array).map(func(line: Dictionary) -> String: return str(line["text"]))


## Everyone the lines of the open conversation refer to.
func _people_in(sim: Simulation, key: String) -> Array:
	var out: Array = []
	for line: Dictionary in (sim.conversations[key] as Conversation).transcript:
		for id: Variant in (line.get("refs", {}) as Dictionary).get("people", []):
			if not out.has(str(id)):
				out.append(str(id))
	return out


## A backstory fact names a townsperson by id, and the line that tells it
## keeps them in its refs for the clerk's knowledge, as it keeps an
## adventurer; someone named in words is not kept (town-build-brief 7.5).
func test_a_told_fact_keeps_the_townsperson_it_names() -> void:
	var sim := _sim([H.adventurer("a1", "Fighter", "D", {"facts": [
		{"id": "a1.aunt", "kind": "family", "privacy": "open", "people": ["tilly", "a2", "Old Mother Hubb"],
			"brief": "has an aunt in town", "tell": ["My aunt Tilly keeps the bakery."]},
	]}), H.adventurer("a2", "Cleric", "D", {"facts": [
		{"id": "a2.baker", "kind": "habit", "privacy": "open", "people": ["tilly"],
			"brief": "buys bread from Tilly", "tell": ["Tilly gives me yesterday's loaves."]},
	]})])
	var tilly := Townsperson.new()
	tilly.id = "tilly"
	tilly.name = "Tilly Marsh"
	sim.town[tilly.id] = tilly
	sim.talk("a1")
	assert_eq(_last_text(sim.ask("adventurer:a1", "yourself", "warm")["conversation"]), "My aunt Tilly keeps the bakery.")
	assert_eq(_people_in(sim, "adventurer:a1"), ["tilly", "a2"])
	var heard := sim.knowledge.entries.filter(func(entry: Dictionary) -> bool: return (entry["facts"] as Array).has("a1.aunt"))
	assert_eq(heard.size(), 1)
	assert_eq(heard[0]["about"], ["tilly", "a2"], "the clerk holds whom it was about")
	sim.talk("a2")
	var told: Dictionary = sim.ask("adventurer:a2", "yourself", "warm")["conversation"]
	assert_eq(_last_text(told), "Tilly gives me yesterday's loaves.")
	var recalled: Array = sim.recall("adventurer:a2", (told["transcript"] as Array).size() - 1)["entries"]
	assert_true(recalled.any(func(entry: Dictionary) -> bool: return entry["words"] == "My aunt Tilly keeps the bakery."),
		"recall links the two facts through Tilly: %s" % str(recalled))


func test_work_answers_name_who_they_would_go_with_and_who_not() -> void:
	var sim := _sim([
		H.adventurer("a1", "Fighter", "D", {"chemistry": {"a2": 6, "a3": -5}, "trust": 40, "temperament": {"sociability": 20}}),
		H.adventurer("a2", "Cleric", "D", {"temperament": {"sociability": 20}}),
		H.adventurer("a3", "Rogue", "D", {"temperament": {"sociability": 20}}),
	])
	sim.talk("a1")
	sim.ask("adventurer:a1", "work", "warm")
	var people := _people_in(sim, "adventurer:a1")
	assert_has(people, "a2", "whom they would go with")
	assert_does_not_have(people, "a3", "not yet trusted with who they would not")
	assert_eq(Array(sim.known_fallings_out("a1")), [])
	sim.find_adventurer("a1").trust = 50
	sim.end_day()
	sim.talk("a1")
	sim.ask("adventurer:a1", "work", "warm")
	people = _people_in(sim, "adventurer:a1")
	assert_has(people, "a3", "now they name them")
	assert_eq(Array(sim.known_fallings_out("a1")), ["a3"], "and the clerk knows of the falling-out")
	sim.talk("a1")
	var ids: Array = sim.conversation_view("adventurer:a1")["choices"].map(func(ch: Dictionary) -> String: return ch["id"])
	assert_has(ids, "patch:a3")


func test_patching_things_up_needs_a_roll_a_day_and_both_sides_for_a_feud() -> void:
	var sure := _patch_sim(100)
	var a1 := sure.find_adventurer("a1")
	var before := int(a1.relations["a2"]["liking"])
	sure.talk("a1")
	var said := _texts(sure.ask("adventurer:a1", "patch:a2", "warm")["conversation"])
	assert_eq(int(a1.relations["a2"]["liking"]), before + 20, "mediate.liking")
	assert_true(said.any(func(t: String) -> bool: return t.contains("For you") or t.contains("tomorrow")), str(said))
	var mediated: Array = sure.events.events.filter(func(e: Dictionary) -> bool: return e["type"] == "mediated")
	assert_eq(mediated.size(), 1)
	assert_true(mediated[0]["facts"]["worked"])
	assert_true(sure.knowledge.knows_event(int(mediated[0]["id"])))
	assert_false(sure.ask("adventurer:a1", "patch:a2", "warm")["ok"], "once a day")
	assert_eq(Array(sure.known_fallings_out("a1")), [], "settled, as far as the clerk knows")
	assert_eq(Array(sure.known_fallings_out("a2")), ["a1"], "the other side still stands")
	sure.end_day()
	var a2_table := -1
	var a1_table := -1
	for t: int in range(sure.hall_tables.size()):
		if (sure.hall_tables[t] as Array).has("a1"):
			a1_table = t
		if (sure.hall_tables[t] as Array).has("a2"):
			a2_table = t
	assert_ne(a1_table, a2_table, "a feud needs both: a2 still will not sit with a1")
	sure.talk("a2")
	sure.ask("adventurer:a2", "patch:a1", "warm")
	sure.end_day()
	assert_eq(sure._table_of("a1"), sure._table_of("a2"), "with both patched, they share a table")

	var hopeless := _patch_sim(0)
	var trust := hopeless.find_adventurer("a1").trust
	hopeless.talk("a1")
	said = _texts(hopeless.ask("adventurer:a1", "patch:a2", "pressing")["conversation"])
	assert_eq(hopeless.find_adventurer("a1").trust, trust - 1 - 2, "pressing's cost, and mediate.failed_trust")
	assert_true(said.any(func(t: String) -> bool: return t.contains("Ordering") or t.contains("Not yet") or t.contains("Leave it")), str(said))


## a1 and a2 in a feud the clerk has overheard arguing about, with the mediation roll fixed.
func _patch_sim(base_percent: int) -> Simulation:
	var sim := _sim([
		H.adventurer("a1", "Fighter", "D", {"chemistry": {"a2": -5}, "temperament": {"sociability": 60}}),
		H.adventurer("a2", "Cleric", "D", {"chemistry": {"a1": -5}, "temperament": {"sociability": 60}}),
	], {"mediate.base_percent": base_percent})
	# A feud never shares a table, so no argument to overhear: the clerk learns of it from a1's own words.
	sim.find_adventurer("a1").trust = 60
	sim.talk("a1")
	sim.ask("adventurer:a1", "work", "warm")
	sim.find_adventurer("a2").trust = 60
	sim.talk("a2")
	sim.ask("adventurer:a2", "work", "warm")
	sim.end_day()
	return sim
