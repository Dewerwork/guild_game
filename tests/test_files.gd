extends GutTest
## The adventurer file's actions in the simulation: Talk and notes.
## (The rank test is covered in test_money.gd.)

const H := preload("res://tests/helpers.gd")


func _sim() -> Simulation:
	return Simulation.new(H.content_data(), 4)


func test_talk_gives_a_greeting_or_hint_line_and_is_free() -> void:
	var sim := _sim()
	var adventurer := sim.find_adventurer("a01")
	var allowed: Array[String] = []
	allowed.append_array(adventurer.greetings)
	allowed.append_array(adventurer.hints)
	for i: int in range(20):
		var result := sim.talk("a01")
		assert_true(result["ok"])
		assert_true(allowed.has(result["line"]), "\"%s\" is a greeting or hint" % result["line"])
		assert_eq(result["injury_line"], "", "no injury line when healthy")
	assert_eq(sim.calendar.slots_left, 8, "talking uses no time")


func test_talk_adds_a_line_about_the_injury_when_hurt() -> void:
	var sim := _sim()
	var adventurer := sim.find_adventurer("a02")
	adventurer.injure(Adventurer.Condition.HURT, sim.tuning)
	var hurt_line := str(sim.talk("a02")["injury_line"])
	assert_true((sim.data.injury_lines["hurt"] as Array).has(hurt_line), "a Hurt line: %s" % hurt_line)
	adventurer.injure(Adventurer.Condition.BADLY_HURT, sim.tuning)
	var badly_line := str(sim.talk("a02")["injury_line"])
	assert_true((sim.data.injury_lines["badly_hurt"] as Array).has(badly_line), "a Badly hurt line: %s" % badly_line)


func test_talk_is_refused_for_someone_away() -> void:
	var sim := H.single_quest_sim({}, [H.adventurer("a1", "Cleric", "D")])
	H.post_and_dispatch(sim, ["a1"], 20)
	assert_false(sim.talk("a1")["ok"])


func test_talk_draws_from_the_seeded_generator() -> void:
	var first := _sim()
	var second := _sim()
	for i: int in range(5):
		assert_eq(first.talk("a03")["line"], second.talk("a03")["line"], "talk %d" % i)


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
