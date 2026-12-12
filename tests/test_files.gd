extends GutTest
## The adventurer file's actions in the simulation: Talk and notes. (Topics,
## approaches and patience are covered in test_talk.gd.)
## (Exams are covered in test_exams.gd.)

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

	# Maelis has her own words for it (dialog D1); someone without them uses
	# the shared ones.
	var voice: Dictionary = sim.data.adventurer_def("a02")["voice"]
	var adventurer := sim.find_adventurer("a02")
	adventurer.injure(Adventurer.Condition.HURT, sim.tuning, "", 0, sim.knowledge)
	sim.talk("a02")
	var hurt_line := _texts(sim.ask("adventurer:a02", "keeping", "warm")["conversation"])[-1]
	assert_true((voice["hurt"] as Array).has(hurt_line), "a Hurt line in her words: %s" % hurt_line)
	adventurer.injure(Adventurer.Condition.BADLY_HURT, sim.tuning, "", 0, sim.knowledge)
	sim.talk("a02")
	var badly_line := _texts(sim.ask("adventurer:a02", "keeping", "warm")["conversation"])[-1]
	assert_true((voice["badly_hurt"] as Array).has(badly_line), "a Badly hurt line in her words: %s" % badly_line)
	adventurer.sheet.erase("voice")
	sim.talk("a02")
	var shared := _texts(sim.ask("adventurer:a02", "keeping", "warm")["conversation"])[-1]
	assert_true((sim.data.injury_lines["badly_hurt"] as Array).has(shared), "a shared Badly hurt line: %s" % shared)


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


# --- The shelf (files_view) ----------------------------------------------------------


func _section_of(sim: Simulation, id: String) -> String:
	for row: Dictionary in sim.files_view():
		if row["id"] == id:
			return str(row["section"])
	return ""


func test_every_file_is_on_its_shelf_and_applicants_have_none() -> void:
	var sim := _sim()
	var rows := sim.files_view()
	assert_false(rows.is_empty())
	for row: Dictionary in rows:
		assert_eq(row.keys().size(), 6, "only what the file shows: %s" % str(row.keys()))
		for key: String in ["id", "name", "section", "class_on_file", "rank_on_file", "examined"]:
			assert_true(row.has(key), key)
	for applicant: Dictionary in sim.view()["applicants"]:
		assert_eq(_section_of(sim, str(applicant["id"])), "", "%s has no file before signing" % applicant["id"])
	var names: Array = rows.map(func(r: Dictionary) -> String: return str(r["name"]))
	var sorted := names.duplicate()
	sorted.sort()
	assert_eq(names, sorted, "by name")


func test_a_file_moves_shelves_as_they_go_away_come_back_and_die() -> void:
	var sim := H.single_quest_sim({"distance_days": 1, "work_days": 1},
		[H.adventurer("a1", "Fighter", "D"), H.adventurer("a2", "Cleric", "D")])
	assert_eq(_section_of(sim, "a1"), "roster")
	# A job far beyond them: they will not come back.
	var party_id := H.post_and_dispatch(sim, ["a1"], -70)
	assert_eq(_section_of(sim, "a1"), "away", "out on the job")
	for i: int in range(80):
		if str(sim.view()["tracking"][0]["status"]) == "Overdue":
			break
		sim.end_day()
	assert_eq(_section_of(sim, "a1"), "away", "nothing hidden: overdue, whatever became of them")
	assert_true(sim.mark_missing(party_id)["ok"])
	assert_eq(_section_of(sim, "a1"), "away", "missing is still away")
	assert_true(sim.mark_dead(party_id)["ok"])
	assert_eq(_section_of(sim, "a1"), "closed", "marked dead, the file is closed")
	assert_false(sim.adventurer_view(sim.find_adventurer("a1")).is_empty(), "and still opens")


func test_someone_who_leaves_has_their_file_closed() -> void:
	var sim := H.single_quest_sim({}, [H.adventurer("a1", "Fighter", "D"), H.adventurer("a2", "Cleric", "D")])
	sim._leave_guild(sim.find_adventurer("a1"), "quit")
	assert_eq(_section_of(sim, "a1"), "closed")
	assert_eq(_section_of(sim, "a2"), "roster")
