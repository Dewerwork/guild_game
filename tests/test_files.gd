extends GutTest
## The adventurer file's actions in the simulation: Talk and notes. (Topics,
## approaches and patience are covered in test_talk.gd.)
## (The rank test is covered in test_money.gd.)

const H := preload("res://tests/helpers.gd")


func _sim() -> Simulation:
	return Simulation.new(H.content_data(), 4)


func _texts(view: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for line: Dictionary in view["transcript"]:
		out.append(str(line["text"]))
	return out


func _choice_ids(view: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for choice: Dictionary in view["choices"]:
		out.append(str(choice["id"]))
	return out


func test_talk_opens_with_a_greeting_and_is_free() -> void:
	var sim := _sim()
	var result := sim.talk("a01")
	assert_true(result["ok"])
	var view: Dictionary = result["conversation"]
	assert_eq(view["transcript"].size(), 1)
	assert_true(sim.find_adventurer("a01").greetings.has(view["transcript"][0]["text"]), "a greeting")
	assert_eq(view["transcript"][0]["name"], "Bryn Ashdown")
	var without_people := Array(_choice_ids(view)).filter(func(id: String) -> bool: return not id.begins_with("person:"))
	assert_eq(PackedStringArray(without_people), PackedStringArray(["keeping", "yourself", "work", "goodbye"]))
	assert_true(_choice_ids(view).size() > 4, "and the people the clerk saw them sit with")
	assert_eq(sim.calendar.slots_left, 8, "talking uses no time")


func test_asking_how_they_are_brings_an_injury_line_when_hurt() -> void:
	var sim := _sim()
	sim.talk("a02")
	var healthy := _texts(sim.ask("adventurer:a02", "keeping", "warm")["conversation"])
	assert_has(sim.data.talk_topics["topics"]["keeping"]["ask"]["warm"], healthy[-2], "the clerk's line")
	assert_false((sim.data.injury_lines["hurt"] as Array).has(healthy[-1]), "no injury line when healthy")

	var adventurer := sim.find_adventurer("a02")
	adventurer.injure(Adventurer.Condition.HURT, sim.tuning)
	sim.talk("a02")
	var hurt_line := _texts(sim.ask("adventurer:a02", "keeping", "warm")["conversation"])[-1]
	assert_true((sim.data.injury_lines["hurt"] as Array).has(hurt_line), "a Hurt line: %s" % hurt_line)
	adventurer.injure(Adventurer.Condition.BADLY_HURT, sim.tuning)
	sim.talk("a02")
	var badly_line := _texts(sim.ask("adventurer:a02", "keeping", "warm")["conversation"])[-1]
	assert_true((sim.data.injury_lines["badly_hurt"] as Array).has(badly_line), "a Badly hurt line: %s" % badly_line)


func test_each_story_is_told_once() -> void:
	var sim := _sim()
	var adventurer := sim.find_adventurer("a03")
	var tells: Array[String] = []
	for fact: Dictionary in adventurer.facts:
		tells.append(str(fact["tell"][0]))
	sim.talk("a03")
	var told: Array[String] = []
	for i: int in range(adventurer.facts.size()):
		var view: Dictionary = sim.ask("adventurer:a03", "yourself", "warm")["conversation"]
		var said := _texts(view)
		told.append(said[-2] if view["ended"] else said[-1])
	for line: String in told:
		assert_true(tells.has(line), "a story from their facts: %s" % line)
		assert_eq(told.count(line), 1, "told once: %s" % line)
	sim.end_day()
	sim.talk("a03")
	var again := _texts(sim.ask("adventurer:a03", "yourself", "warm")["conversation"])[-1]
	assert_false(tells.has(again), "the next day, a reminder rather than the same story")


func test_goodbye_uses_a_goodbye_line_and_ends_the_chat() -> void:
	var sim := _sim()
	sim.talk("a04")
	var view: Dictionary = sim.choose("adventurer:a04", "goodbye")["conversation"]
	assert_true(sim.find_adventurer("a04").goodbyes.has(_texts(view)[-1]), "a goodbye line")
	assert_true(view["ended"])
	assert_eq(view["choices"].size(), 0)
	assert_false(sim.ask("adventurer:a04", "keeping", "warm")["ok"], "nothing more to say")
	assert_true(sim.talk("a04")["ok"], "a new chat can start")


func test_talk_is_refused_for_someone_away() -> void:
	var sim := H.single_quest_sim({}, [H.adventurer("a1", "Cleric", "D")])
	sim.talk("a1")
	H.post_and_dispatch(sim, ["a1"], 20)
	assert_false(sim.talk("a1")["ok"])
	assert_false(sim.choose("adventurer:a1", "goodbye")["ok"], "a chat cannot go on once they have left")


func test_talk_is_seeded_and_never_moves_the_main_rolls() -> void:
	var first := _sim()
	var second := _sim()
	var rolls_before := first.rng.state
	for adventurer_id: String in ["a01", "a03", "a05"]:
		first.talk(adventurer_id)
		second.talk(adventurer_id)
		first.ask(Simulation.chat_key(adventurer_id), "yourself", "warm")
		second.ask(Simulation.chat_key(adventurer_id), "yourself", "warm")
		assert_eq(_texts(first.conversation_view(Simulation.chat_key(adventurer_id))),
			_texts(second.conversation_view(Simulation.chat_key(adventurer_id))), adventurer_id)
	assert_eq(first.rng.state, rolls_before, "the simulation's own generator is untouched")


func test_notes_are_kept_in_the_file_and_cost_nothing() -> void:
	var sim := _sim()
	assert_eq(sim.adventurer_view(sim.find_adventurer("a04"))["notes"], "")
	assert_true(sim.set_notes("a04", "Claims D. Ward story sounds shaky.")["ok"])
	sim.end_day()
	assert_eq(sim.adventurer_view(sim.find_adventurer("a04"))["notes"], "Claims D. Ward story sounds shaky.")
	assert_eq(sim.calendar.slots_left, 8)


func test_the_file_lists_past_quests_in_words() -> void:
	var sim := H.single_quest_sim({"title": "Rats Again"}, [H.adventurer("a1", "Cleric", "D")])
	var party_id := H.post_and_dispatch(sim, ["a1"], 5)
	H.end_days_until(sim, sim.find_party(party_id).return_day)
	sim.debrief(party_id)
	var history: Array = sim.adventurer_view(sim.find_adventurer("a1"))["history"]
	assert_eq(history.size(), 1)
	assert_eq(history[0]["quest"], "Rats Again")
	assert_eq(history[0]["outcome"], "Costly success")
	assert_eq(history[0]["condition"], "hurt")
