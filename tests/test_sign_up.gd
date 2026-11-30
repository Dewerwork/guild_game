extends GutTest
## The sign-up desk: applicants arrive, are heard out, filed and signed.

const H := preload("res://tests/helpers.gd")

const KEY := "sign_up:n1"


func _sim(applicant_fields: Dictionary = {}, overrides: Dictionary = {}) -> Simulation:
	var data := H.custom_data([H.quest("q1")], [
		H.adventurer("a1", "Cleric", "D"),
		H.applicant("n1", "Fighter", "E", 1, applicant_fields),
	], H.ONE_SLIP_A_DAY.merged(overrides, true))
	return Simulation.new(data, 1)


func _texts(view: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for line: Dictionary in view["transcript"]:
		out.append(str(line["text"]))
	return out


func test_an_applicant_waits_at_the_desk_on_their_day_and_is_not_on_the_roster() -> void:
	var sim := _sim({"arrives_day": 2})
	assert_true(sim.view()["applicants"].is_empty(), "nobody on day 1")
	sim.end_day()
	var applicants: Array = sim.view()["applicants"]
	assert_eq(applicants.size(), 1)
	assert_eq(applicants[0]["name"], "Adventurer n1")
	assert_eq(applicants[0]["looks_like"], "Fighter")
	assert_false(applicants[0]["seen"])
	for adventurer: Dictionary in sim.view()["hall"]:
		assert_ne(adventurer["id"], "n1", "not in the hall yet")
	assert_false(sim.talk("n1")["ok"], "no chat with someone not signed")


func test_seeing_them_opens_the_form_with_who_they_say_they_are() -> void:
	var sim := _sim({"class_claimed": "Wizard", "class_best": "Sorcerer", "claimed_rank": "D", "true_rank": "E"})
	var talk: Dictionary = sim.see_applicant("n1")["conversation"]
	var form: Dictionary = talk["form"]
	assert_true(form["open"])
	assert_eq(form["claimed_class"], "Wizard")
	assert_eq(form["claimed_rank"], "D")
	assert_eq(form["class"], "", "no class on file until the clerk writes one")
	assert_false(form.has("tested_rank"))
	var shown := talk.duplicate(true)
	(shown["form"] as Dictionary).erase("classes")
	assert_false(JSON.stringify(shown).contains("Sorcerer"), "the best class never shows")
	assert_eq((form["classes"] as Array).size(), 12, "every class is offered")
	assert_eq(form["notes"], ["I'm n1. I'd like to sign on."], "the pitch is noted in their words")


func test_questions_are_noted_and_cost_patience() -> void:
	var sim := _sim()
	sim.see_applicant("n1")
	var before: int = (sim.conversations[KEY] as Conversation).patience
	var view: Dictionary = sim.choose(KEY, "ask_experience")["conversation"]
	assert_eq(_texts(view)[-1], "Some work here and there.")
	assert_has(view["form"]["notes"], "Some work here and there.")
	assert_eq((sim.conversations[KEY] as Conversation).patience, before - 1)
	assert_false(sim.choose(KEY, "ask_experience")["ok"], "asked once only")


func test_signing_needs_a_class_and_a_rank_and_a_slot() -> void:
	var sim := _sim()
	assert_false(sim.sign_up("n1")["ok"], "not seen yet")
	sim.see_applicant("n1")
	var refused := sim.sign_up("n1")
	assert_false(refused["ok"])
	assert_eq(refused["error"], "The form still needs a class and a rank.")
	assert_true(sim.set_sign_up("n1", "class", "Fighter")["ok"])
	assert_false(sim.set_sign_up("n1", "class", "Juggler")["ok"], "no such class")
	assert_true(sim.set_sign_up("n1", "rating", "E")["ok"])
	var slots := sim.calendar.slots_left
	var signed := sim.sign_up("n1")
	assert_true(signed["ok"])
	assert_eq(sim.calendar.slots_left, slots - 1, "signing is stamped")
	assert_true(signed["conversation"]["ended"])
	assert_eq(signed["conversation"]["end_reason"], "signed")
	assert_true(sim.view()["applicants"].is_empty())
	var in_hall := false
	for adventurer: Dictionary in sim.view()["hall"]:
		if adventurer["id"] == "n1":
			in_hall = true
			assert_eq(adventurer["class"], "Fighter")
			assert_eq(adventurer["rank_on_file"], "E")
			assert_eq(adventurer["signed_day"], 1)
			assert_true(adventurer["available"], "free to send out at once")
	assert_true(in_hall, "signed and in the hall")
	assert_eq(sim.week_summary(1)["signed"], 1)


func test_the_file_starts_with_what_was_noted_at_the_desk() -> void:
	var sim := _sim()
	sim.see_applicant("n1")
	sim.choose(KEY, "ask_motivation")
	H.sign(sim, "n1", "Fighter", "E")
	var file := sim.adventurer_view(sim.find_adventurer("n1"))
	assert_eq(file["notes"], "I'm n1. I'd like to sign on.\nThe pay.")


func test_filing_them_in_another_class_is_the_clerks_call() -> void:
	var sim := _sim({"class_claimed": "Fighter", "class_best": "Monk"})
	H.sign(sim, "n1", "Monk", "E")
	var adventurer := sim.find_adventurer("n1")
	assert_eq(adventurer.adventurer_class, "Monk")
	assert_false(adventurer.is_misfiled(), "filed in the class that suits them")
	var other := _sim({"class_claimed": "Fighter", "class_best": "Monk"})
	H.sign(other, "n1", "Fighter", "E")
	assert_true(other.find_adventurer("n1").is_misfiled(), "filed as they claimed, which does not suit them")


func test_the_applicant_reacts_to_the_class_and_rank_written_down() -> void:
	var sim := _sim({"sign_up": {
		"pitch": ["Hello."], "experience": ["Some."], "motivation": ["Pay."], "limits": ["None."],
		"react_class_other": ["Not what I'd have said."], "react_rank_below": ["That stings."],
	}})
	sim.see_applicant("n1")
	assert_eq(_texts(sim.set_sign_up("n1", "class", "Rogue")["conversation"])[-1], "Not what I'd have said.")
	assert_eq(_texts(sim.set_sign_up("n1", "rating", "F")["conversation"])[-1], "That stings.")
	assert_true(_texts(sim.set_sign_up("n1", "rating", "E")["conversation"])[-1].length() > 0, "a line for a fair rank too")


func test_explaining_a_low_rating_is_offered_only_when_it_is_below_their_claim() -> void:
	var sim := _sim()
	sim.see_applicant("n1")
	assert_false(sim.conversation_view(KEY)["choices"].any(func(c: Dictionary) -> bool: return c["id"] == "explain_rating"))
	sim.set_sign_up("n1", "rating", "F")
	assert_true(sim.choose(KEY, "explain_rating")["ok"])
	assert_true(sim.find_adventurer("n1").rating_explained)


func test_a_rank_test_at_the_desk_shows_on_the_form() -> void:
	var sim := _sim({"claimed_rank": "D", "true_rank": "E"})
	sim.see_applicant("n1")
	var budget := sim.money.desk_budget
	var result := sim.rank_test("n1")
	assert_true(result["ok"])
	assert_eq(result["rank"], "E")
	assert_eq(sim.money.desk_budget, budget - 20)
	assert_eq(result["conversation"]["form"]["tested_rank"], "E")
	assert_eq(_texts(result["conversation"])[-1], "Adventurer n1 sits the rank test, and tests at E.")
	H.sign(sim, "n1", "Fighter", "E")
	assert_eq(sim.adventurer_view(sim.find_adventurer("n1"))["tested_rank"], "E", "the test is on file")


func test_turning_an_applicant_away_sends_them_off_for_good() -> void:
	var sim := _sim()
	assert_true(sim.turn_away_applicant("n1")["ok"])
	assert_true(sim.view()["applicants"].is_empty())
	assert_eq(sim.find_adventurer("n1").place, Adventurer.Place.LEFT)
	assert_false(sim.see_applicant("n1")["ok"])
	assert_eq(sim.week_summary(1)["applicants_lost"], 1)
	H.end_days(sim, 3)
	assert_true(sim.view()["applicants"].is_empty(), "they do not come back")


func test_saying_no_in_the_conversation_also_turns_them_away() -> void:
	var sim := _sim()
	sim.see_applicant("n1")
	var view: Dictionary = sim.choose(KEY, "turn_away")["conversation"]
	assert_eq(view["end_reason"], "turned_away")
	assert_true(sim.view()["applicants"].is_empty())


func test_an_applicant_left_waiting_gives_up_overnight() -> void:
	var sim := _sim({"sign_up": {"patience": 2, "pitch": ["Hi."], "experience": ["A"], "motivation": ["B"], "limits": ["C"]}})
	sim.end_day()
	assert_eq(sim.view()["applicants"].size(), 1, "still waiting after one night")
	sim.end_day()
	assert_true(sim.view()["applicants"].is_empty(), "gone after the second")
	assert_eq(sim.find_adventurer("n1").place, Adventurer.Place.LEFT)
	assert_eq(sim.week_summary(1)["applicants_lost"], 1)


func test_running_out_of_patience_at_the_desk_walks_them_out() -> void:
	var sim := _sim({"sign_up": {"patience": 2, "pitch": ["Hi."], "experience": ["A"], "motivation": ["B"], "limits": ["C"]}})
	sim.see_applicant("n1")
	sim.choose(KEY, "ask_experience")
	var view: Dictionary = sim.choose(KEY, "ask_motivation")["conversation"]
	assert_eq(view["end_reason"], "walked_out")
	assert_true(sim.view()["applicants"].is_empty())


func test_the_sign_up_desk_never_moves_the_main_rolls() -> void:
	var sim := _sim()
	var before := sim.rng.state
	sim.see_applicant("n1")
	sim.choose(KEY, "ask_experience")
	H.sign(sim, "n1", "Fighter", "E")
	assert_eq(sim.rng.state, before)


func test_tamsin_is_the_first_sign_up_of_the_campaign() -> void:
	var sim := Simulation.new(H.content_data(), 7)
	var applicants: Array = sim.view()["applicants"]
	assert_eq(applicants.size(), 1)
	assert_eq(applicants[0]["id"], "tamsin_ferrow")
	var talk: Dictionary = sim.see_applicant("tamsin_ferrow")["conversation"]
	assert_eq(talk["form"]["claimed_class"], "Fighter")
	assert_eq(talk["form"]["claimed_rank"], "F")
	var limits: Dictionary = sim.choose("sign_up:tamsin_ferrow", "ask_limits")["conversation"]
	assert_string_contains(_texts(limits)[-1], "Nothing", "she will not admit to her dread")
