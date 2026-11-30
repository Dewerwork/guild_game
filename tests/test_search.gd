extends GutTest
## Sending someone after a party in the tracking book: news runs and rescues.

const H := preload("res://tests/helpers.gd")


func _sim(quest_fields: Dictionary, adventurers: Array) -> Simulation:
	return H.with_reactions(H.quiet_sim(quest_fields, adventurers))


## Queues the roll that gives a rescue party this margin.
func _force_rescue(sim: Simulation, member_ids: Array, margin: int) -> void:
	var members: Array[Adventurer] = []
	for member_id: Variant in member_ids:
		members.append(sim.find_adventurer(str(member_id)))
	var fit := int(sim._rescue_fit(members, sim.quests["q1"])["fit"])
	sim.forced_rolls.append(fit - margin)


func _tracking_row(sim: Simulation, party_id: int) -> Dictionary:
	for row: Dictionary in sim.view()["tracking"]:
		if int(row["id"]) == party_id:
			return row
	return {}


func _disaster_sim() -> Simulation:
	return _sim({"distance_days": 1, "work_days": 2}, [
		H.adventurer("a1", "Rogue", "F"), H.adventurer("a2", "Wizard", "F"),
		H.adventurer("a3", "Paladin", "C"), H.adventurer("a4", "Cleric", "C")])


func test_search_orders_are_checked_and_stamped() -> void:
	var sim := _sim({}, [H.adventurer("a1", "Cleric", "D"), H.adventurer("a2", "Rogue", "D"), H.adventurer("a3", "Rogue", "D")])
	var party_id := H.post_and_dispatch(sim, ["a1"], 20)
	assert_false(sim.send_search(party_id, "news", ["a2", "a3"])["ok"], "a news run is one runner")
	assert_false(sim.send_search(party_id, "rescue", [])["ok"], "a rescue needs someone")
	assert_false(sim.send_search(99, "news", ["a2"])["ok"], "no such party")
	assert_false(sim.send_search(party_id, "picnic", ["a2"])["ok"])
	assert_false(sim.send_search(party_id, "news", ["a1"])["ok"], "a1 is away")
	assert_eq(sim.calendar.slots_left, 6, "nothing stamped yet")
	var sent := sim.send_search(party_id, "news", ["a2"])
	assert_true(sent["ok"])
	assert_eq(sim.calendar.slots_left, 5)
	assert_eq(sim.find_adventurer("a2").place, Adventurer.Place.AWAY)
	assert_true(_tracking_row(sim, party_id)["searching"])
	assert_eq(_tracking_row(sim, int(sent["party_id"]))["kind"], "news")
	assert_false(sim.send_search(party_id, "news", ["a3"])["ok"], "one search at a time")
	assert_false(sim.send_search(int(sent["party_id"]), "news", ["a3"])["ok"], "nobody goes after the searchers")


func test_a_news_run_finds_a_party_at_work_and_when_it_will_really_be_back() -> void:
	var sim := _sim({"distance_days": 2, "work_days": 4}, [H.adventurer("a1", "Cleric", "D"), H.adventurer("a2", "Rogue", "D")])
	var party_id := H.post_and_dispatch(sim, ["a1"], 5)
	var party := sim.find_party(party_id)
	assert_eq(party.tier["id"], "costly_success")
	assert_eq(party.expected_return_day, 9)
	assert_eq(party.return_day, 12, "six days of work and a day for the wound")
	sim.end_day()
	var runner_id := int(sim.send_search(party_id, "news", ["a2"])["party_id"])
	var runner := sim.find_party(runner_id)
	assert_eq(runner.expected_return_day, 6)
	H.end_days_until(sim, 6)
	var report: Dictionary = sim.debrief(runner_id)["report"]
	assert_eq(report["kind"], "news")
	assert_string_contains(str(report["text"]), "about day 12")
	var row := _tracking_row(sim, party_id)
	assert_eq(row["known_return_day"], 12)
	assert_string_contains(str(row["news"]), "going well")
	assert_eq(sim.find_adventurer("a2").place, Adventurer.Place.IN_TOWN, "the runner is back in the hall")


func test_a_news_run_finds_a_wiped_out_party_which_can_then_be_marked_dead_at_once() -> void:
	var sim := _sim({"distance_days": 1, "work_days": 1}, [
		H.adventurer("a1", "Rogue", "F"), H.adventurer("a2", "Wizard", "F"), H.adventurer("a3", "Cleric", "D")])
	var party_id := H.post_and_dispatch(sim, ["a1", "a2"], -70)
	assert_false(sim.find_party(party_id).returns)
	H.end_days_until(sim, 3)
	var runner_id := int(sim.send_search(party_id, "news", ["a3"])["party_id"])
	H.end_days_until(sim, 5)
	var report: Dictionary = sim.debrief(runner_id)["report"]
	assert_string_contains(str(report["text"]), "None of them made it")
	var row := _tracking_row(sim, party_id)
	assert_true(row["can_mark_dead"])
	assert_eq(row["status"], "Overdue", "not marked missing")
	assert_true(sim.mark_dead(party_id)["ok"], "confirmed lost, so it can be marked dead at once")


func test_a_rescue_in_time_saves_those_who_would_have_died() -> void:
	var sim := _disaster_sim()
	var party_id := H.post_and_dispatch(sim, ["a1", "a2"], -50)
	var party := sim.find_party(party_id)
	assert_eq(party.tier["id"], "disaster")
	var doomed: Array[String] = []
	for member_id: String in party.member_ids:
		if party.fates[member_id] == Outcome.FATE_DEAD:
			doomed.append(member_id)
	assert_eq(doomed.size(), 1)
	assert_eq(party.return_day, 13)
	sim.end_day()
	_force_rescue(sim, ["a3", "a4"], 20)
	var rescue_id := int(sim.send_search(party_id, "rescue", ["a3", "a4"])["party_id"])
	var rescue := sim.find_party(rescue_id)
	assert_eq(rescue.finding["rescue"], "saved")
	assert_eq(party.fates[doomed[0]], Outcome.FATE_BADLY_HURT)
	assert_true(sim.find_adventurer(doomed[0]).alive)
	assert_eq(party.return_day, rescue.return_day, "they come home with the rescue")
	assert_eq(rescue.return_day, 5)

	H.end_days_until(sim, 5)
	assert_eq(sim.view()["waiting_debrief"].size(), 2)
	var rescue_report: Dictionary = sim.debrief(rescue_id)["report"]
	assert_string_contains(str(rescue_report["text"]), "got them out")
	assert_eq(sim.week_summary(1)["rescued"], 1)
	var loyalty := sim.find_adventurer(doomed[0]).loyalty
	var report: Dictionary = sim.debrief(party_id)["report"]
	assert_eq((report["deaths"] as Array).size(), 0)
	assert_eq((report["injuries"] as Array).size(), 2)
	assert_string_contains(str(report["text"]), "If the rescue hadn't come")
	# Rescued +15 and searched for +3, less 3 for a comrade badly hurt.
	assert_eq(sim.find_adventurer(doomed[0]).loyalty, loyalty + 15)


func test_a_rescue_too_late_saves_nobody() -> void:
	var sim := _disaster_sim()
	var party_id := H.post_and_dispatch(sim, ["a1", "a2"], -50)
	H.end_days_until(sim, 10)
	_force_rescue(sim, ["a3", "a4"], 20)
	var rescue_id := int(sim.send_search(party_id, "rescue", ["a3", "a4"])["party_id"])
	var rescue := sim.find_party(rescue_id)
	assert_eq(rescue.finding["rescue"], "too_late", "day 11 is past expected day 5 plus the window of 4")
	assert_eq(sim.find_party(party_id).rescued_ids.size(), 0)
	H.end_days_until(sim, rescue.return_day)
	var report: Dictionary = sim.debrief(rescue_id)["report"]
	assert_string_contains(str(report["text"]), "too late")
	assert_eq(sim.find_party(party_id).known_dead_ids.size(), 1)


func test_a_rescue_that_cannot_get_through_comes_back_hurt() -> void:
	var sim := _disaster_sim()
	var party_id := H.post_and_dispatch(sim, ["a1", "a2"], -50)
	sim.end_day()
	_force_rescue(sim, ["a3", "a4"], -10)
	var rescue_id := int(sim.send_search(party_id, "rescue", ["a3", "a4"])["party_id"])
	var rescue := sim.find_party(rescue_id)
	assert_eq(rescue.tier["id"], "retreat")
	assert_eq(rescue.finding["rescue"], "failed")
	assert_eq(sim.find_party(party_id).rescued_ids.size(), 0, "nobody saved")
	var hurt := 0
	for member_id: String in rescue.member_ids:
		if rescue.fates[member_id] == Outcome.FATE_HURT:
			hurt += 1
	assert_eq(hurt, 1)


func test_a_rescue_for_a_party_doing_fine_is_a_wasted_trip() -> void:
	var sim := _sim({"distance_days": 1, "work_days": 3}, [H.adventurer("a1", "Cleric", "D"), H.adventurer("a2", "Paladin", "C")])
	var party_id := H.post_and_dispatch(sim, ["a1"], 20)
	_force_rescue(sim, ["a2"], 20)
	var rescue_id := int(sim.send_search(party_id, "rescue", ["a2"])["party_id"])
	var rescue := sim.find_party(rescue_id)
	assert_eq(rescue.finding["rescue"], "not_needed")
	H.end_days_until(sim, rescue.return_day)
	sim.debrief(rescue_id)
	assert_eq(sim.find_adventurer("a2").morale, 57)


func test_a_runner_sent_somewhere_far_too_hard_for_them_may_come_back_hurt() -> void:
	var sim := H.quiet_sim({"true_rank": "C", "claimed_rank": "C"}, [H.adventurer("a1", "Paladin", "B"), H.adventurer("a2", "Rogue", "F")],
		{"search.news_hurt_percent": 100})
	var party_id := H.post_and_dispatch(sim, ["a1"], 20)
	var runner_id := int(sim.send_search(party_id, "news", ["a2"])["party_id"])
	var runner := sim.find_party(runner_id)
	assert_eq(runner.fates["a2"], Outcome.FATE_HURT)
	assert_eq(runner.return_day, runner.expected_return_day + 1, "a wound slows them down")


func test_a_party_someone_went_after_draws_no_complaints() -> void:
	var sim := _sim({}, [H.adventurer("a1", "Rogue", "F"), H.adventurer("a2", "Wizard", "F"), H.adventurer("a3", "Cleric", "D")])
	var party_id := H.post_and_dispatch(sim, ["a1", "a2"], -70)
	H.end_days_until(sim, 6)
	sim.send_search(party_id, "news", ["a3"])
	H.end_days_until(sim, 15)
	assert_eq(sim.week_summary(2)["complaints"], 0)


func test_anyone_who_would_refuse_the_job_will_not_go_after_it_either() -> void:
	var refusals := {"refusal.morale_at": 20, "refusal.dread_morale_at": 45, "refusal.rank_gap": 2, "refusal.brave_at": 50}
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D"),
		H.adventurer("a2", "Rogue", "D", {"morale": 15, "voice": {"wont_go": ["Not today."]}})], refusals)
	var party_id := H.post_and_dispatch(sim, ["a1"], 20)
	var slots := sim.calendar.slots_left
	var result := sim.send_search(party_id, "news", ["a2"])
	assert_false(result["ok"])
	assert_eq(result["error"], "Adventurer a2 won't go: “Not today.”")
	assert_eq(sim.calendar.slots_left, slots, "a refusal uses no time slot")
	assert_false(_tracking_row(sim, party_id)["searching"])

