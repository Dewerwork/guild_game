extends GutTest
## Offering a job at the counter (L5; DSP-1 to DSP-9, SIM-4): offer() asks
## each member by the refusal rules dispatch() used to apply, for free; an
## answer holds all day in the same company; a refusal is taken to heart
## once a day; dispatch() sends only a party that was offered the job today
## and all agreed; someone who asked for the job agrees unasked; and asking
## never touches the main generator.

const H := preload("res://tests/helpers.gd")
const C := preload("res://tests/test_conditions.gd")

const REFUSALS := {"refusal.morale_at": 20, "refusal.dread_morale_at": 45, "refusal.rank_gap": 2, "refusal.brave_at": 50,
	"refusal.grudge_at": -50}


func _sim(sheets: Array, quest_fields: Dictionary = {}, overrides: Dictionary = {}) -> Simulation:
	var list: Array = []
	for i: int in range(sheets.size()):
		list.append(H.adventurer("a%d" % (i + 1), ["Fighter", "Cleric", "Rogue"][i % 3], "D", sheets[i]))
	var all := REFUSALS.duplicate()
	all.merge(overrides, true)
	return H.quiet_sim(quest_fields, list, all)


func _answer(result: Dictionary, adventurer_id: String) -> Dictionary:
	for answer: Dictionary in result["answers"]:
		if answer["id"] == adventurer_id:
			return answer
	return {}


func _count(sim: Simulation, text: String) -> int:
	return sim.day_log.filter(func(line: String) -> bool: return line.contains(text)).size()


func test_each_member_answers_by_the_old_refusal_rules() -> void:
	var sim := _sim([{"morale": 15, "voice": {"wont_go": ["Not today."]}}, {"morale": 60}])
	H.post(sim, "q1", "D", 2)
	var result := sim.offer("q1", ["a1", "a2"])
	assert_true(result["ok"])
	assert_false(result["all_agree"])
	assert_eq(result["answers"].size(), 2, "everyone is asked, not just up to the first no")
	assert_eq_deep(_answer(result, "a1"), {"id": "a1", "agrees": false, "line": "Not today.", "reason": "low_spirits",
		"person": "", "tag": ""})
	assert_true(_answer(result, "a2")["agrees"])
	assert_false(str(_answer(result, "a2")["line"]).is_empty(), "a yes is said out loud too")
	assert_eq_deep(sim.offers["q1"]["members"], ["a1", "a2"])
	# The rest of the rules, one at a time.
	var dread := _sim([{"morale": 40, "dreads": ["undead"]}])
	H.post(dread, "q1", "D")
	assert_eq(_answer(dread.offer("q1", ["a1"]), "a1")["reason"], "dread")
	assert_eq(_answer(dread.offer("q1", ["a1"]), "a1")["tag"], "undead")
	var timid := _sim([{"temperament": {"courage": 30}}], {"claimed_rank": "B", "true_rank": "B"})
	H.post(timid, "q1", "B")
	assert_eq(_answer(timid.offer("q1", ["a1"]), "a1")["reason"], "rank")
	var never := _sim([{"morale": 5, "never_refuses": true, "dreads": ["undead"]}])
	H.post(never, "q1", "D")
	assert_true(never.offer("q1", ["a1"])["all_agree"])


func test_a_grudge_is_refused_and_another_companion_can_change_the_answer() -> void:
	var sim := _sim([{}, {}, {}])
	H.post(sim, "q1", "D", 2)
	sim.find_adventurer("a1").relations["a2"] = {"liking": -60}
	var with_a2 := sim.offer("q1", ["a1", "a2"])
	assert_eq(_answer(with_a2, "a1")["reason"], "grudge")
	assert_eq(_answer(with_a2, "a1")["person"], "a2")
	assert_true(_answer(with_a2, "a2")["agrees"], "a2 bears no grudge back")
	assert_true(sim.offer("q1", ["a1", "a3"])["all_agree"], "with someone else, a1 will go")


func test_the_same_ask_gets_the_same_answer_and_words_all_day() -> void:
	var sim := _sim([{}, {}])
	H.post(sim, "q1", "D", 2)
	sim.find_adventurer("a1").relations["a2"] = {"liking": -60}
	var first := _answer(sim.offer("q1", ["a1", "a2"]), "a1")
	var heard := sim.find_adventurer("a1").heard_lines.duplicate()
	for i: int in range(3):
		assert_eq_deep(_answer(sim.offer("q1", ["a2", "a1"]), "a1"), first)
	assert_eq(JSON.stringify(sim.find_adventurer("a1").heard_lines), JSON.stringify(heard), "the line is not picked again")
	# Even if things change in the meantime: the answer is the day's.
	sim.find_adventurer("a1").relations["a2"] = {"liking": 0}
	assert_false(sim.offer("q1", ["a1", "a2"])["all_agree"])


func test_a_new_day_asks_afresh() -> void:
	var sim := _sim([{"morale": 15}])
	H.post(sim, "q1", "D")
	assert_false(sim.offer("q1", ["a1"])["all_agree"])
	sim.find_adventurer("a1").morale = 60
	assert_false(sim.offer("q1", ["a1"])["all_agree"], "still no today")
	sim.end_day()
	assert_true(sim.offer("q1", ["a1"])["all_agree"], "asked again tomorrow, yes")
	assert_true(sim.offer_answers.keys().all(func(key: String) -> bool: return key.begins_with("%d|" % sim.calendar.day)),
		"yesterday's answers are gone")


func test_a_refusal_is_taken_to_heart_once_a_day() -> void:
	var sim := _sim([{"morale": 15}, {}, {}])
	H.post(sim, "q1", "D", 2)
	sim.offer("q1", ["a1", "a2"])
	sim.offer("q1", ["a1", "a2"])
	sim.offer("q1", ["a1", "a3"])
	assert_eq(_count(sim, "Adventurer a1 would not go"), 1, "one line in the day book, however often asked")
	assert_eq(sim.refusals_seen["a1"]["reason"], "low_spirits")
	sim.end_day()
	sim.offer("q1", ["a1", "a2"])
	assert_eq(_count(sim, "Adventurer a1 would not go"), 1, "and once again the next day")


func test_dispatch_without_an_accepted_offer_is_refused_and_costs_nothing() -> void:
	var sim := _sim([{}, {}, {"morale": 15}])
	H.post(sim, "q1", "D", 2)
	var slots := sim.calendar.slots_left
	var unasked := sim.dispatch("q1", ["a1", "a2"])
	assert_false(unasked["ok"])
	assert_eq(unasked["error"], Simulation.ASK_FIRST)
	assert_eq(sim.calendar.slots_left, slots)
	assert_true(sim.desk_slips.has("q1"), "the slip stays where it was")
	sim.offer("q1", ["a1", "a2"])
	assert_eq(sim.dispatch("q1", ["a1", "a3"])["error"], Simulation.ASK_FIRST, "not the party that was asked")
	var uid := int(sim.armoury[0]["uid"]) if not sim.armoury.is_empty() else -1
	if uid >= 0:
		assert_eq(sim.dispatch("q1", ["a1", "a2"], [uid])["error"], Simulation.ASK_FIRST, "not the kit that was offered")
	sim.offer("q1", ["a1", "a3"])
	assert_eq(sim.dispatch("q1", ["a1", "a3"])["error"], Simulation.ASK_FIRST, "not when someone said no")
	assert_eq(sim.calendar.slots_left, slots, "none of it spends a slot")
	assert_true(sim.offer("q1", ["a2", "a1"])["all_agree"])
	assert_true(sim.dispatch("q1", ["a1", "a2"])["ok"], "the order of names does not matter")
	assert_eq(sim.calendar.slots_left, slots - sim.tuning.get_int("slot_costs.dispatch"), "sending spends its slot")
	assert_false(sim.offers.has("q1"), "the offer is used up")


func test_yesterdays_offer_does_not_send_anyone() -> void:
	var sim := _sim([{}])
	H.post(sim, "q1", "D")
	assert_true(sim.offer("q1", ["a1"])["all_agree"])
	sim.end_day()
	assert_eq(sim.dispatch("q1", ["a1"])["error"], Simulation.ASK_FIRST)


func test_someone_who_asked_for_the_job_agrees_unasked() -> void:
	var data := H.custom_data([H.quest("q1", {"visible_tags": ["beasts"]})],
		[H.adventurer("a1", "Druid", "D", {"temperament": {"ambition": 30}}), H.adventurer("a2", "Druid", "D")],
		{"intake.min_slips_per_day": 1, "intake.max_slips_per_day": 1, "work_requests.max_per_day": 1})
	var sim := Simulation.new(data, 1)
	sim.tuning = sim.tuning.with_overrides(REFUSALS)
	sim.data.tuning = sim.tuning
	H.post_and_pin(sim, "q1", "D")
	sim.tuning = sim.tuning.with_overrides({"work_requests.chance_percent": 100})
	sim.data.tuning = sim.tuning
	sim.end_day()
	assert_eq(str(sim.request_quests.get("a1", "")), "q1", "a1 came asking for q1")
	for id: String in ["a1", "a2"]:
		sim.find_adventurer(id).morale = 10
	var result := sim.offer("q1", ["a1"])
	assert_true(result["all_agree"], "they asked for it, so they are not asked")
	assert_eq(_answer(result, "a1")["reason"], "asked_for_it")
	assert_false(_answer(sim.offer("q1", ["a2"]), "a2")["agrees"], "someone else as low refuses")
	sim.tuning = sim.tuning.with_overrides({"work_requests.chance_percent": 0})
	sim.data.tuning = sim.tuning
	sim.end_day()
	assert_false(sim.offer("q1", ["a1"])["all_agree"], "the next day, they are asked like anyone")


func test_an_unknown_barring_condition_is_owned_up_to_once() -> void:
	var sim := _sim([{}])
	H.post(sim, "q1", "D")
	var leg := C.give(sim, "a1", "broken_leg", false)
	var result := sim.offer("q1", ["a1"])
	assert_eq(_answer(result, "a1")["reason"], "barred")
	assert_true(leg["known"], "now the clerk knows")
	var found := sim.events.events.filter(func(e: Dictionary) -> bool: return e["type"] == "condition_found")
	assert_eq(found.size(), 1)
	assert_eq(found[0]["facts"]["where"], "desk")
	var again := sim.offer("q1", ["a1"])
	assert_false(again["ok"], "known now, they are not asked: greyed at the counter")
	assert_string_contains(str(again["error"]), "not available")
	assert_eq(sim.events.events.filter(func(e: Dictionary) -> bool: return e["type"] == "condition_found").size(), 1)


func test_someone_held_by_sister_thole_is_not_offered_until_signed_fit() -> void:
	var sim := _sim([{}])
	H.post(sim, "q1", "D")
	sim.find_adventurer("a1").held = true
	assert_string_contains(str(sim.offer("q1", ["a1"])["error"]), "Sister Thole has not cleared")


func test_a_replay_offers_and_sends_just_the_same() -> void:
	var sim := _sim([{"morale": 15}, {}, {}])
	H.post(sim, "q1", "D", 2)
	sim.offer("q1", ["a1", "a2"])
	sim.offer("q1", ["a3", "a2"])
	sim.dispatch("q1", ["a2", "a3"])
	sim.end_day()
	var replay := _sim([{"morale": 15}, {}, {}])
	for action: Dictionary in sim.action_log:
		replay.apply_action(action)
	assert_eq(JSON.stringify(replay.snapshot()), JSON.stringify(sim.snapshot()))
	assert_eq(sim.action_log.filter(func(a: Dictionary) -> bool: return a["action"] == "offer").size(), 2, "offers are recorded")


func test_asking_never_changes_a_quest_outcome() -> void:
	var asked := _sim([{"morale": 15}, {}, {}])
	H.post(asked, "q1", "D", 2)
	var state := asked.rng.state
	for i: int in range(3):
		asked.offer("q1", ["a1", "a2"])
		asked.offer("q1", ["a1", "a3"])
	assert_eq(asked.rng.state, state, "offering draws nothing from the main generator")
	asked.offer("q1", ["a2", "a3"])
	var sent := int(asked.dispatch("q1", ["a2", "a3"])["party_id"])
	var straight := _sim([{"morale": 15}, {}, {}])
	H.post(straight, "q1", "D", 2)
	straight.offer("q1", ["a2", "a3"])
	var same := int(straight.dispatch("q1", ["a2", "a3"])["party_id"])
	assert_eq_deep(asked.find_party(sent).fates, straight.find_party(same).fates)
	assert_eq_deep(asked.find_party(sent).tier, straight.find_party(same).tier)
