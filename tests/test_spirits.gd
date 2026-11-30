extends GutTest
## Morale and loyalty, adventurers at the counter, and people leaving.

const H := preload("res://tests/helpers.gd")


func _sim(adventurers: Array = [], overrides: Dictionary = {}) -> Simulation:
	var who := adventurers if not adventurers.is_empty() else [H.adventurer("a1", "Cleric", "D")]
	return H.with_reactions(H.quiet_sim({}, who, overrides))


func _ask(sim: Simulation, adventurer_id: String, kind: String, extra: Dictionary = {}) -> Adventurer:
	var adventurer := sim.find_adventurer(adventurer_id)
	adventurer.request = {"kind": kind, "day": sim.calendar.day, "text": "Words."}
	adventurer.request.merge(extra, true)
	return adventurer


func test_spirits_never_reach_the_screen() -> void:
	var sim := Simulation.new(H.content_data(H.QUIET), 1)
	for adventurer: Dictionary in sim.view()["hall"]:
		for key: String in ["morale", "loyalty", "mood"]:
			assert_false(adventurer.has(key), "%s is not on screen" % key)
	assert_eq(sim.find_adventurer("a03").morale, 78)
	assert_eq(sim.find_adventurer("a03").loyalty, 45)


func test_requests_come_from_their_own_generator() -> void:
	var busy := Simulation.new(H.content_data({"requests.chance_percent": 100}), 5)
	var again := Simulation.new(H.content_data({"requests.chance_percent": 100}), 5)
	var none := Simulation.new(H.content_data({"requests.chance_percent": 0}), 5)
	assert_eq(busy.view()["requests"].size(), 2, "at most two a day")
	assert_eq(JSON.stringify(busy.view()["requests"]), JSON.stringify(again.view()["requests"]))
	assert_eq(busy.rng.state, none.rng.state, "the main rolls are untouched")


func test_someone_after_work_takes_an_offer_and_is_settled_by_sending_them() -> void:
	var sim := _sim()
	H.post(sim, "q1", "D")
	_ask(sim, "a1", "work", {"tag": "undead"})
	var shown: Dictionary = sim.view()["requests"][0]
	assert_eq(shown["kind"], "work")
	assert_eq(shown["name"], "Adventurer a1")
	var answer := sim.offer_work("a1", "q1")
	assert_true(answer["ok"])
	assert_true(answer["accepted"])
	assert_false(str(answer["line"]).is_empty())
	assert_eq(sim.find_adventurer("a1").request_kind(), "accepted")
	assert_eq(sim.calendar.slots_left, 7, "offering is free")
	sim.dispatch("q1", ["a1"])
	assert_false(sim.find_adventurer("a1").has_request())
	assert_eq(sim.find_adventurer("a1").morale, 64, "given work")


func test_offered_work_is_judged_against_the_rank_they_claim() -> void:
	var tuning := H.brief_tuning()
	var adventurer := Adventurer.new()
	adventurer.claimed_rank = 3
	adventurer.morale = 60
	var quest := Quest.new()
	var answers: Array[String] = []
	for rating: int in [1, 2, 3, 4, 5]:
		quest.player_rating = rating
		answers.append(Spirits.answer_offer(adventurer, quest, tuning))
	assert_eq(PackedStringArray(answers), PackedStringArray(["beneath", "accept", "accept", "accept", "beyond"]))
	adventurer.morale = 80
	quest.player_rating = 5
	assert_eq(Spirits.answer_offer(adventurer, quest, tuning), "accept", "in high spirits they reach two ranks up")
	quest.player_rating = 6
	assert_eq(Spirits.answer_offer(adventurer, quest, tuning), "beyond")
	adventurer.sheet = {"never_refuses": true}
	assert_eq(Spirits.answer_offer(adventurer, quest, tuning), "accept", "some never say no")


func test_someone_who_claims_too_much_takes_slips_that_are_too_hard() -> void:
	var data := H.custom_data([H.quest("easy", {"claimed_rank": "F"}), H.quest("hard", {"claimed_rank": "E"})],
		[H.adventurer("a1", "Ranger", "F", {"claimed_rank": "E"})], {"intake.min_slips_per_day": 2, "intake.max_slips_per_day": 2}.merged(H.QUIET))
	var sim := Simulation.new(data, 1)
	H.post(sim, "easy", "F")
	H.post(sim, "hard", "E")
	var rng := RandomNumberGenerator.new()
	assert_eq(Spirits.pick_slip(sim.find_adventurer("a1"), sim.board, sim.quests, data, rng), "hard")


func test_a_plain_no_stings_more_than_a_no_with_a_reason() -> void:
	var sim := _sim([H.adventurer("a1", "Cleric", "D"), H.adventurer("a2", "Cleric", "D")])
	H.post(sim, "q1", "D")
	_ask(sim, "a1", "slip", {"quest_id": "q1"})
	_ask(sim, "a2", "slip", {"quest_id": "q1"})
	var plain := sim.refuse_request("a1")
	assert_true(plain["ok"])
	assert_eq(sim.find_adventurer("a1").morale, 55, "refused_no_reason, as adventurers.json has it")
	assert_eq(sim.find_adventurer("a1").loyalty, 57)
	assert_true(sim.refuse_request("a2", true)["ok"])
	assert_eq(sim.find_adventurer("a2").morale, 59, "refused_with_reason")
	assert_eq(sim.find_adventurer("a2").loyalty, 60)
	assert_false(sim.find_adventurer("a1").has_request())
	assert_eq(sim.calendar.slots_left, 7, "only the post was stamped")


func test_someone_whose_sheet_says_so_takes_a_reason_as_care() -> void:
	var kind := H.adventurer("a1", "Cleric", "D", {"reactions": {"refused_with_reason": {"loyalty": 5, "morale": 3}}})
	var sim := _sim([kind])
	H.post(sim, "q1", "D")
	_ask(sim, "a1", "slip", {"quest_id": "q1"})
	var result := sim.refuse_request("a1", true)
	assert_eq(sim.find_adventurer("a1").morale, 63)
	assert_eq(sim.find_adventurer("a1").loyalty, 65)
	assert_true(sim.data.request_line_list("answers", "refused_kind").has(result["line"]), "and says so")


func test_a_slip_request_lapses_when_its_quest_leaves_the_board() -> void:
	var sim := _sim([H.adventurer("a1", "Cleric", "D"), H.adventurer("a2", "Cleric", "D")])
	H.post(sim, "q1", "D")
	_ask(sim, "a1", "slip", {"quest_id": "q1"})
	var morale := sim.find_adventurer("a1").morale
	sim.dispatch("q1", ["a2"])
	assert_false(sim.find_adventurer("a1").has_request(), "someone else took it")
	sim.end_day()
	assert_eq(sim.find_adventurer("a1").morale, morale, "and nobody ignored them")


func test_an_unanswered_request_costs_morale_and_loyalty_at_night() -> void:
	var sim := _sim()
	_ask(sim, "a1", "work", {"tag": "undead"})
	sim.end_day()
	var adventurer := sim.find_adventurer("a1")
	assert_eq(adventurer.morale, 57, "less 4 at night, and a point back toward their usual by morning")
	assert_eq(adventurer.loyalty, 57)
	assert_false(adventurer.has_request())
	assert_string_contains(" ".join(PackedStringArray(sim.day_log)), "nobody answered them")


func test_hearing_someone_out_lifts_their_morale() -> void:
	var sim := _sim()
	var adventurer := _ask(sim, "a1", "talk")
	adventurer.morale = 30
	var key := Simulation.chat_key("a1")
	sim.talk("a1")
	var ids: Array[String] = []
	for choice: Dictionary in sim.conversation_view(key)["choices"]:
		ids.append(str(choice["id"]))
	assert_true(ids.has("hear_out"))
	assert_false(ids.has("persuade"))
	assert_true(sim.choose(key, "hear_out")["ok"])
	assert_eq(adventurer.morale, 42)
	assert_false(adventurer.has_request())
	var said: Array = sim.conversation_view(key)["transcript"]
	assert_eq(said[said.size() - 1]["speaker"], "adventurer")


func test_brushing_off_someone_who_wants_to_talk_hurts_a_little() -> void:
	var sim := _sim()
	_ask(sim, "a1", "talk")
	sim.refuse_request("a1")
	assert_eq(sim.find_adventurer("a1").morale, 57)


func test_too_little_morale_brings_notice_and_they_quit_at_night() -> void:
	var sim := _sim()
	sim.find_adventurer("a1").morale = 10
	sim.end_day()
	var request: Dictionary = sim.view()["requests"][0]
	assert_eq(request["kind"], "leaving")
	assert_false(str(request["text"]).is_empty())
	sim.end_day()
	var adventurer := sim.find_adventurer("a1")
	assert_eq(adventurer.departed, "quit")
	assert_false(adventurer.on_roster)
	assert_true(adventurer.alive)
	assert_eq(sim.view()["hall"].size(), 0)
	assert_eq(sim.week_summary(1)["departures"], 1)
	var kinds: Array[String] = []
	for notice: Dictionary in sim.take_notices():
		kinds.append(str(notice["type"]))
	assert_true(kinds.has("departure"))


func test_too_little_loyalty_means_they_leave_for_another_guild() -> void:
	var sim := _sim()
	sim.find_adventurer("a1").loyalty = 10
	sim.end_day()
	assert_eq(sim.find_adventurer("a1").request["reason"], "left")
	sim.end_day()
	assert_eq(sim.find_adventurer("a1").departed, "left")


func test_talking_someone_round_works_once_a_month() -> void:
	var sim := _sim()
	var adventurer := sim.find_adventurer("a1")
	var key := Simulation.chat_key("a1")
	adventurer.morale = 10
	sim.end_day()
	sim.talk("a1")
	assert_true(sim.choose(key, "persuade")["ok"])
	assert_eq(adventurer.morale, 26, "11 by the morning they gave notice, then 15 more")
	assert_eq(adventurer.loyalty, 70)
	assert_false(adventurer.has_request(), "they stay")
	sim.end_day()
	assert_true(adventurer.on_roster)

	adventurer.morale = 5
	sim.end_day()
	assert_eq(adventurer.request_kind(), "leaving")
	sim.talk("a1")
	assert_true(sim.choose(key, "persuade")["ok"], "you can still ask")
	assert_eq(adventurer.morale, 6, "but it only works once a month")
	sim.end_day()
	assert_eq(adventurer.departed, "quit")


func test_letting_someone_go_is_at_once() -> void:
	var sim := _sim()
	sim.find_adventurer("a1").morale = 10
	sim.end_day()
	var result := sim.refuse_request("a1")
	assert_true(result["ok"])
	assert_false(str(result["line"]).is_empty())
	assert_eq(sim.find_adventurer("a1").departed, "quit")
	assert_eq(sim.view()["hall"].size(), 0)


func test_idle_adventurers_grow_restless() -> void:
	var sim := _sim()
	H.end_days(sim, 6)
	assert_eq(sim.find_adventurer("a1").idle_days, 6)
	assert_eq(sim.find_adventurer("a1").morale, 58, "one point for each night past the fourth")


func test_someone_walking_back_after_being_marked_dead_costs_everyone_loyalty() -> void:
	var sim := _sim([H.adventurer("a1", "Rogue", "F"), H.adventurer("a2", "Wizard", "F"), H.adventurer("a3", "Cleric", "D")])
	var party_id := H.post_and_dispatch(sim, ["a1", "a2"], -50)
	var party := sim.find_party(party_id)
	H.end_days_until(sim, party.expected_return_day + 1)
	sim.mark_missing(party_id)
	sim.mark_dead(party_id)
	H.end_days_until(sim, party.return_day)
	assert_eq(sim.find_adventurer("a3").loyalty, 55)
	assert_eq(sim.find_adventurer(party.survivor_ids()[0]).loyalty, 45, "everyone's 5, and 10 more for those who came back")


func test_the_chat_lets_slip_how_they_feel_about_the_guild() -> void:
	var sim := _sim()
	var key := Simulation.chat_key("a1")
	sim.find_adventurer("a1").loyalty = 10
	sim.talk("a1")
	sim.choose(key, "the_guild")
	var said: Array = sim.conversation_view(key)["transcript"]
	var line := str(said[said.size() - 1]["text"])
	var low_lines := ["I hear the guild in Carrow pays better. And listens.", "Some days I wonder why I stay.",
		"Do you want the honest answer? Not much."]
	assert_true(low_lines.has(line), "a disloyal answer: %s" % line)
