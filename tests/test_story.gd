extends GutTest
## Story beats: when they happen, what they say, and what they do.

const H := preload("res://tests/helpers.gd")

const TELLING := {"stories.max_per_day": 2}


func _sim(arc: Array, fields: Dictionary = {}, others: Array = [], quest_fields: Dictionary = {}) -> Simulation:
	var sheet := {"arc": arc, "loyalty": 50, "morale": 50}
	sheet.merge(fields, true)
	var people: Array = [H.adventurer("a1", "Fighter", "D", sheet)]
	people.append_array(others)
	return H.single_quest_sim(quest_fields, people, TELLING)


func _notices(sim: Simulation, kind: String) -> Array:
	return sim.take_notices().filter(func(n: Dictionary) -> bool: return n["type"] == kind)


func _texts(view: Dictionary) -> Array:
	return (view["transcript"] as Array).map(func(line: Dictionary) -> String: return str(line["text"]))


func test_a_beat_without_choices_arrives_as_a_notice_once() -> void:
	var beat := {"id": "news", "title": "News from home", "when": {"days_signed_at_least": 2},
		"opening": [{"speaker": "narrator", "text": "A letter comes."}, {"speaker": "self", "text": "It's from Mum."}],
		"effects": {"morale": 5}}
	var sim := _sim([beat])
	sim.end_day()
	assert_eq(_notices(sim, "story"), [], "not yet on day 2")
	sim.end_day()
	var news := _notices(sim, "story")
	assert_eq(news.size(), 1)
	assert_eq(news[0]["title"], "News from home")
	assert_eq(news[0]["lines"], [{"name": "", "text": "A letter comes."}, {"name": "Adventurer a1", "text": "It's from Mum."}])
	assert_eq(sim.find_adventurer("a1").morale, 55)
	sim.end_day()
	assert_eq(_notices(sim, "story"), [], "never twice")


func test_a_beat_with_choices_brings_them_to_the_desk() -> void:
	var beat := {"id": "ask", "title": "A favour", "when": {"days_signed_at_least": 1},
		"opening": [{"speaker": "self", "text": "Can I ask you something?"}],
		"choices": [
			{"text": "Of course.", "reply": [{"speaker": "self", "text": "Thank you."}], "effects": {"loyalty": 8}},
			{"text": "Not now.", "reply": [{"speaker": "self", "text": "Right."}], "effects": {"loyalty": -5}},
		]}
	var sim := _sim([beat])
	sim.end_day()
	assert_eq(sim.view()["stories"].size(), 1)
	var key := Simulation.story_key("a1")
	var view := sim.conversation_view(key)
	assert_eq(_texts(view), ["Can I ask you something?"])
	assert_eq(view["choices"].map(func(c: Dictionary) -> String: return c["text"]), ["Of course.", "Not now."])
	var after: Dictionary = sim.choose(key, "choice_1")["conversation"]
	assert_eq(_texts(after), ["Can I ask you something?", "Of course.", "Thank you."])
	assert_true(after["ended"])
	assert_eq(sim.find_adventurer("a1").loyalty, 58)
	assert_true(sim.view()["stories"].is_empty(), "they leave the desk")


func test_the_first_branch_that_holds_plays() -> void:
	var beat := {"id": "harvest", "title": "Harvest", "when": {"fund_at_least": 100},
		"opening": [{"speaker": "narrator", "text": "The fund is full."}],
		"branches": [
			{"when": {"morale_at_least": 60}, "lines": [{"speaker": "self", "text": "I'm staying."}], "effects": {"fund_closed": true}},
			{"when": {}, "lines": [{"speaker": "self", "text": "I'm going home."}], "effects": {"leave": "went home."}},
		]}
	var happy := _sim([beat], {"morale": 70})
	happy.find_adventurer("a1").funds = {"mill_fund": 100}
	happy.end_day()
	var stays := _notices(happy, "story")
	assert_eq(stays[0]["lines"][1]["text"], "I'm staying.")
	assert_true(happy.find_adventurer("a1").on_roster)
	assert_true(happy.find_adventurer("a1").fund_def().is_empty(), "nothing more goes to the fund")
	var low := _sim([beat], {"morale": 40})
	low.find_adventurer("a1").funds = {"mill_fund": 100}
	low.end_day()
	var notices := low.take_notices()
	var kinds: Array = notices.map(func(n: Dictionary) -> String: return n["type"])
	assert_eq(kinds, ["story", "departure"], "what they said, then that they have gone")
	assert_eq(notices[0]["lines"][1]["text"], "I'm going home.")
	var left: Array = notices.filter(func(n: Dictionary) -> bool: return n["type"] == "departure")
	assert_eq(left[0]["reason"], "story")
	assert_eq(left[0]["why"], "went home.")
	assert_false(low.find_adventurer("a1").on_roster)


func test_debrief_conditions_hold_only_the_morning_after() -> void:
	var beat := {"id": "first_blood", "when": {"debrief_others_hurt": true},
		"opening": [{"speaker": "self", "text": "That was my fault."}], "effects": {"flag": "solo_only"}}
	var sim := _sim([beat], {}, [H.adventurer("a2", "Cleric", "D")])
	var party_id := H.post_and_dispatch(sim, ["a1", "a2"], 20)
	sim.find_party(party_id).fates = {"a1": Outcome.FATE_NONE, "a2": Outcome.FATE_HURT}
	H.end_days_until(sim, sim.find_party(party_id).return_day)
	sim.debrief(party_id)
	assert_eq(sim.find_adventurer("a1").completed_quests, 1)
	sim.end_day()
	assert_has(sim.find_adventurer("a1").story_flags, "solo_only")


func test_solo_only_refuses_to_go_with_others_but_goes_alone() -> void:
	var sim := _sim([], {"never_refuses": true}, [H.adventurer("a2", "Cleric", "D")])
	sim.find_adventurer("a1").story_flags.append("solo_only")
	H.post(sim, "q1", "D")
	assert_false(sim.dispatch("q1", ["a1", "a2"])["ok"], "not with someone else")
	assert_true(sim.dispatch("q1", ["a1"])["ok"], "alone is fine")


func test_beats_can_follow_one_another_and_wait_for_flags() -> void:
	var first := {"id": "one", "when": {"days_signed_at_least": 1}, "opening": [{"speaker": "self", "text": "One."}],
		"effects": {"flag": "ready"}}
	var second := {"id": "two", "when": {"after_beat": "one", "flag": "ready"}, "opening": [{"speaker": "self", "text": "Two."}]}
	var sim := _sim([second, first])
	sim.end_day()
	assert_eq(_notices(sim, "story")[0]["lines"][0]["text"], "One.", "one beat a morning, the first that holds")
	sim.end_day()
	assert_eq(_notices(sim, "story")[0]["lines"][0]["text"], "Two.")


func test_effects_can_reach_the_other_person_in_the_scene() -> void:
	var beat := {"id": "teach", "with": "a2", "when": {"days_signed_at_least": 1},
		"opening": [{"speaker": "other", "text": "Let me show you."}],
		"effects": {"chemistry": {"a2": 3}, "other": {"flag": "kit_willing", "chemistry": {"a1": 3}}}}
	# Neither banters nor argues at the hall table, so only the beat moves their feelings.
	var sim := _sim([beat], {"temperament": {"sociability": 60}}, [H.adventurer("a2", "Paladin", "C", {"temperament": {"sociability": 40}})])
	sim.end_day()
	var notice: Dictionary = _notices(sim, "story")[0]
	assert_eq(notice["lines"][0]["name"], "Adventurer a2")
	assert_has(sim.find_adventurer("a2").story_flags, "kit_willing")
	assert_eq(int(sim.find_adventurer("a1").relations["a2"]["liking"]), 30, "chemistry moves liking, ten to a point")
	assert_eq(Chemistry.feeling(sim.find_adventurer("a2"), sim.find_adventurer("a1"), sim.tuning), 3.0)


func test_rest_keeps_them_in_town_but_off_the_board_until_it_is_over() -> void:
	var beat := {"id": "rest", "when": {"days_signed_at_least": 1}, "opening": [{"speaker": "self", "text": "I need a few days."}],
		"effects": {"rest_days": 3}}
	var sim := _sim([beat])
	sim.end_day()
	var adventurer := sim.find_adventurer("a1")
	assert_true(adventurer.is_in_town())
	assert_false(adventurer.is_available())
	H.end_days(sim, 3)
	assert_true(adventurer.is_available(), "back on day 5")


func test_no_more_than_the_days_limit_of_beats_happen_in_a_morning() -> void:
	var beat := {"id": "hello", "when": {"days_signed_at_least": 1}, "opening": [{"speaker": "self", "text": "Hello."}]}
	var people: Array = []
	for i: int in range(4):
		people.append(H.adventurer("p%d" % i, "Fighter", "D", {"arc": [beat]}))
	var sim := H.single_quest_sim({}, people, {"stories.max_per_day": 2})
	sim.end_day()
	assert_eq(_notices(sim, "story").size(), 2)
	sim.end_day()
	assert_eq(_notices(sim, "story").size(), 2, "the rest the next morning")


func test_story_beats_never_move_the_main_rolls() -> void:
	var beat := {"id": "hello", "when": {"days_signed_at_least": 1}, "opening": [{"speaker": "self", "text": "Hello."}],
		"choices": [{"text": "Hello.", "reply": [{"speaker": "self", "text": "Bye."}], "effects": {}}]}
	var with_story := _sim([beat])
	var without := _sim([])
	with_story.end_day()
	without.end_day()
	with_story.choose(Simulation.story_key("a1"), "choice_1")
	assert_eq(with_story.rng.state, without.rng.state)


func test_the_fixture_tuning_tells_no_stories() -> void:
	var sim := H.single_quest_sim({}, [H.adventurer("a1", "Fighter", "D", {"arc": [
		{"id": "hello", "when": {}, "opening": [{"speaker": "self", "text": "Hello."}]}]})])
	H.end_days(sim, 3)
	assert_eq(_notices(sim, "story"), [])


## A content sim where Tamsin is signed and stories are told.
func _with_tamsin() -> Simulation:
	var sim := Simulation.new(H.content_data(), 5)
	H.sign(sim, "tamsin_ferrow", "Fighter", "F")
	sim.tuning = sim.tuning.with_overrides(TELLING)
	sim.data.tuning = sim.tuning
	return sim


func test_every_beat_in_the_cast_is_valid_and_every_arc_can_happen() -> void:
	var data := GameData.load_default()
	assert_eq(data.validate(), [] as Array[String])
	for def: Dictionary in data.adventurers:
		if int(def["arrives_day"]) == 0:
			continue
		for beat: Dictionary in def["arc"]:
			if beat["id"] != "sign_up":
				assert_true(beat.has("when"), "%s.%s has a when" % [def["id"], beat["id"]])


func test_tamsin_stays_after_the_harvest_if_her_spirits_are_high() -> void:
	var sim := _with_tamsin()
	var tamsin := sim.find_adventurer("tamsin_ferrow")
	tamsin.funds = {"mill_fund": 3000}
	tamsin.fired_beats.append("the_letter")
	tamsin.morale = 75
	tamsin.morale_base = 75
	sim.end_day()
	assert_has(tamsin.fired_beats, "harvest")
	assert_true(tamsin.on_roster, "she stays")
	assert_true(tamsin.fund_def().is_empty(), "the mill is paid for")


func test_tamsin_goes_home_after_the_harvest_if_her_spirits_are_low() -> void:
	var sim := _with_tamsin()
	var tamsin := sim.find_adventurer("tamsin_ferrow")
	tamsin.funds = {"mill_fund": 3000}
	tamsin.fired_beats.append("the_letter")
	tamsin.morale = 30
	tamsin.morale_base = 30
	sim.end_day()
	assert_has(tamsin.fired_beats, "harvest")
	assert_false(tamsin.on_roster, "she goes home")
	var left := sim.take_notices().filter(func(n: Dictionary) -> bool: return n["type"] == "departure")
	assert_eq(left[0]["reason"], "story")


func test_tamsins_first_blood_brings_her_to_the_desk() -> void:
	var sim := _with_tamsin()
	var tamsin := sim.find_adventurer("tamsin_ferrow")
	tamsin.last_debrief = {"day": sim.calendar.day, "tags": [], "hidden": [], "completed": true, "self_hurt": false,
		"others_hurt": true, "badly_hurt": [], "partners": ["a01"]}
	sim.end_day()
	assert_has(sim.view()["stories"].map(func(r: Dictionary) -> String: return r["id"]), "tamsin_ferrow")
	var choices: Array = sim.conversation_view(Simulation.story_key("tamsin_ferrow"))["choices"]
	assert_between(choices.size(), 2, 3)
