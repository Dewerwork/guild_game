extends GutTest
## Word from the client (LAY-9): a party that did the job and never came home
## is not heard from, but the client is. overdue.job_done_word_days after the
## day the slip said they would be back, word comes that the job is done; the
## guild is paid, and the party stays in the tracking book.

const H := preload("res://tests/helpers.gd")
const LAYERS := {"resolution.layers": true, "roll.max_drops_tier": true}


func _sim(quest_fields: Dictionary = {}) -> Simulation:
	return H.quiet_sim(quest_fields, [H.adventurer("a1", "Fighter", "D"), H.adventurer("a2", "Cleric", "D")], LAYERS)


## Sends a1 and a2 with these margins; asserts they went.
func _send(sim: Simulation, margins: Dictionary) -> Party:
	H.post(sim, "q1", "D", 2)
	H.force_margins(sim, "q1", ["a1", "a2"], margins)
	var sent := H.send(sim, "q1", ["a1", "a2"])
	assert_true(bool(sent["ok"]), str(sent.get("error", "")))
	return sim.find_party(int(sent.get("party_id", 0)))


func _words(sim: Simulation) -> Array:
	return sim.events.events.filter(func(event: Dictionary) -> bool: return event["type"] == "job_done_word")


func test_a_job_done_by_a_party_lost_on_the_way_home_is_paid_when_word_comes() -> void:
	var sim := _sim()
	var party := _send(sim, {"travel": 20, "main": 50, "return": -300})
	assert_eq(str(party.tier["id"]), "triumph")
	assert_eq(str(party.layers[2]["tier"]["id"]), "wipe_out")
	assert_false(party.returns)
	assert_eq(party.word_day, party.expected_return_day + sim.tuning.get_int("overdue.job_done_word_days"))
	var quest: Quest = sim.quests["q1"]
	H.end_days_until(sim, party.word_day - 1)
	assert_eq(quest.status, Quest.Status.AWAY, "nothing before the day")
	assert_eq(_words(sim).size(), 0)
	var money := sim.money.desk_budget
	var completed: int = sim._current_week().completed
	sim.end_day()
	assert_eq(sim.calendar.day, party.word_day)
	assert_eq(quest.status, Quest.Status.COMPLETED, "the job is done")
	assert_gt(sim.money.desk_budget, money, "and the guild is paid its fee")
	assert_eq(sim._current_week().completed, completed + 1)
	assert_true(party.word_paid)
	assert_eq(_words(sim).size(), 1)
	var notices := sim.notices.filter(func(notice: Dictionary) -> bool: return notice["type"] == "job_done_word")
	assert_eq(notices.size(), 1)
	assert_eq(notices[0]["party_id"], party.id)
	assert_true(party.in_tracking_book(), "nobody has seen them: they stay in the tracking book")
	sim.end_day()
	assert_eq(_words(sim).size(), 1, "word comes once")


func test_the_clerk_hears_it_and_the_party_did_not() -> void:
	var sim := _sim()
	var party := _send(sim, {"travel": 20, "main": 50, "return": -300})
	H.end_days_until(sim, party.word_day)
	var event: Dictionary = _words(sim)[0]
	assert_eq(str(event["people"][EventLog.CLERK]), "got_word")
	assert_eq(str(event["people"]["a1"]), "not_seen_since")
	assert_eq(str(event["quest"]), "q1")


func test_no_word_for_a_job_not_done() -> void:
	var sim := _sim()
	var party := _send(sim, {"travel": 20, "main": -300})
	assert_eq(str(party.tier["id"]), "wipe_out")
	assert_eq(party.word_day, 0)


func test_no_word_for_a_party_lost_on_the_road_out() -> void:
	var sim := _sim()
	var party := _send(sim, {"travel": -300})
	assert_false(party.reached_work)
	assert_eq(party.word_day, 0)


func test_no_word_for_a_retrieval_the_road_home_took_back() -> void:
	var sim := _sim({"retrieve": true})
	var party := _send(sim, {"travel": 20, "main": 50, "return": -300})
	assert_eq(str(party.tier["id"]), "retreat", "the thing never reached the client")
	assert_eq(party.word_day, 0)


func test_no_word_for_a_party_that_comes_home() -> void:
	var sim := _sim()
	var party := _send(sim, {"travel": 20, "main": 50, "return": 20})
	assert_true(party.returns)
	assert_eq(party.word_day, 0)


func test_with_layers_off_there_is_no_word() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D")])
	H.post(sim, "q1", "D")
	sim.forced_rolls.append(int(sim.debug_fit_preview("q1", ["a1"])["fit"]) + 300)
	var party := sim.find_party(int(H.send(sim, "q1", ["a1"])["party_id"]))
	assert_false(party.returns)
	assert_eq(party.word_day, 0)
