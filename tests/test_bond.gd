extends GutTest
## The bond with the clerk: trust and liking, kept apart from loyalty to the
## guild. What the clerk chose or said moves trust; what the guild does moves loyalty.

const H := preload("res://tests/helpers.gd")

const CLERK_DECISIONS: Array[String] = ["rated_below_claim", "rated_above_claim", "filed_other_class",
	"rating_explained", "dispatched_on_dread", "refused_with_reason", "refused_no_reason", "request_granted"]


func _defaults() -> Dictionary:
	return GameData.read_json("res://data/adventurers.json")["default_reactions"]


func _fresh() -> Adventurer:
	var adventurer := Adventurer.new()
	adventurer.loyalty = 50
	adventurer.morale = 50
	adventurer.trust = 50
	adventurer.liking = 50
	return adventurer


func test_trust_and_liking_start_from_tuning_with_liking_nudged_by_sociability() -> void:
	var sim := H.quiet_sim({}, [
		H.adventurer("plain", "Fighter", "D"),
		H.adventurer("chatty", "Bard", "D", {"temperament": {"sociability": 95}}),
		H.adventurer("quiet", "Rogue", "D", {"temperament": {"sociability": 20}}),
		H.adventurer("own", "Cleric", "D", {"trust": 70, "liking": 30}),
	])
	assert_eq(sim.find_adventurer("plain").trust, 50)
	assert_eq(sim.find_adventurer("plain").liking, 50)
	assert_eq(sim.find_adventurer("chatty").liking, 59, "45 points of sociability above 50, one point per 5")
	assert_eq(sim.find_adventurer("quiet").liking, 44)
	assert_eq(sim.find_adventurer("own").trust, 70, "a sheet may set its own")
	assert_eq(sim.find_adventurer("own").liking, 30)


func test_the_clerks_decisions_move_trust_and_not_loyalty() -> void:
	var expected := {
		"rated_below_claim": -3, "rated_above_claim": 2, "filed_other_class": -2, "rating_explained": 3,
		"dispatched_on_dread": -3, "refused_with_reason": -1, "refused_no_reason": -3, "request_granted": 2,
	}
	for event: String in expected:
		var adventurer := _fresh()
		var change := Reactions.fire(adventurer, event, _defaults())
		assert_eq(int(change["trust"]), int(expected[event]), "%s moves trust" % event)
		assert_eq(int(change["loyalty"]), 0, "%s leaves loyalty alone" % event)


func test_the_guilds_dealings_still_move_loyalty() -> void:
	for event: String in ["paid_less_than_slip", "sent_money_home_safely", "loot_bought", "searched_for"]:
		var change := Reactions.fire(_fresh(), event, _defaults())
		assert_ne(int(change["loyalty"]), 0, "%s moves loyalty" % event)
		assert_eq(int(change["trust"]), 0, "%s leaves trust alone" % event)


func test_no_sheet_moves_loyalty_on_a_clerk_decision() -> void:
	for adventurer: Dictionary in H.content_data().adventurers:
		var reactions: Dictionary = adventurer.get("reactions", {})
		for event: String in CLERK_DECISIONS:
			if reactions.has(event):
				assert_false((reactions[event] as Dictionary).has("loyalty"), "%s's %s" % [adventurer["id"], event])


func test_coming_back_from_the_dead_costs_mostly_trust() -> void:
	var change := Reactions.fire(_fresh(), "back_from_dead", _defaults())
	assert_eq(int(change["trust"]), -7)
	assert_eq(int(change["loyalty"]), -3)
	var comrade := Reactions.fire(_fresh(), "comrade_back_from_dead", _defaults())
	assert_eq(int(comrade["trust"]), -4)
	assert_eq(int(comrade["loyalty"]), -1)


func test_a_refusal_lands_by_trust() -> void:
	var options := {"welcome_reason_at": 80, "welcome_reason_morale": 2}
	assert_eq(Reactions.refusal_morale("refused_no_reason", -6, 50, options), -6, "unchanged at trust 50")
	assert_eq(Reactions.refusal_morale("refused_no_reason", -6, 100, options), 0, "nothing at trust 100")
	assert_eq(Reactions.refusal_morale("refused_no_reason", -6, 0, options), -12, "doubled at trust 0")
	assert_eq(Reactions.refusal_morale("refused_no_reason", -6, 80, options), -2)
	assert_eq(Reactions.refusal_morale("refused_with_reason", -1, 80, options), 2, "taken as looking out for them")
	assert_eq(Reactions.refusal_morale("refused_with_reason", -1, 79, options), 0)


func test_someone_who_trusts_the_clerk_takes_a_reasoned_no_kindly() -> void:
	var sim := H.with_reactions(H.single_quest_sim({}, [H.adventurer("a1", "Fighter", "D", {"trust": 85, "morale": 50})],
		{"trade.visit_chance_percent": 0, "work_requests.chance_percent": 100}))
	assert_true(sim.requests.has("a1"))
	var key := Simulation.request_key("a1")
	assert_true(sim.choose(key, "refuse_reason")["ok"])
	var adventurer := sim.find_adventurer("a1")
	assert_eq(adventurer.morale, 52)
	assert_eq(adventurer.trust, 84, "the default still moves trust a little")


func _blame_sim(posted: String, true_rank: String, chemistry: int) -> Simulation:
	var sim := H.quiet_sim({"true_rank": true_rank, "party_size": 2}, [
		H.adventurer("a1", "Fighter", "D", {"chemistry": {"a2": chemistry}}),
		H.adventurer("a2", "Cleric", "D"),
	])
	H.post(sim, "q1", posted, 2)
	H.force_margin(sim, "q1", ["a1", "a2"], 20)
	var party_id := int(sim.dispatch("q1", ["a1", "a2"])["party_id"])
	var party := sim.find_party(party_id)
	party.fates["a2"] = Outcome.FATE_BADLY_HURT
	H.end_days_until(sim, party.return_day)
	sim.debrief(party_id)
	return sim


func test_they_blame_the_clerk_for_a_friends_harm_on_a_job_posted_too_low() -> void:
	assert_eq(_blame_sim("D", "C", 6).find_adventurer("a1").trust, 42, "posted D, really C: bond.blame_trust")
	assert_eq(_blame_sim("C", "C", 6).find_adventurer("a1").trust, 50, "posted at its true rank: no blame")
	assert_eq(_blame_sim("D", "C", 0).find_adventurer("a1").trust, 50, "not a friend: no blame")


func test_leaving_still_follows_loyalty_not_trust() -> void:
	var sim := H.quiet_sim({}, [
		H.adventurer("distrusts", "Fighter", "D", {"loyalty": 60, "trust": 0}),
		H.adventurer("disloyal", "Cleric", "D", {"loyalty": 5, "trust": 100}),
	], {"loyalty.leave_at": 10})
	H.end_days(sim, 7)
	assert_true(sim.find_adventurer("distrusts").on_roster)
	# Trusting the clerk, the disloyal one comes to say goodbye first; unheard, they go that night.
	assert_true(sim.find_adventurer("disloyal").on_roster)
	assert_eq(sim.view()["requests"][0]["kind"], "farewell")
	sim.end_day()
	assert_false(sim.find_adventurer("disloyal").on_roster)


func test_a_story_beat_can_move_trust_and_liking() -> void:
	var beat := {"id": "warm", "title": "A kind word", "when": {"days_signed_at_least": 1},
		"opening": [{"speaker": "self", "text": "Thank you."}], "effects": {"trust": 6, "liking": -4}}
	var sim := H.single_quest_sim({}, [H.adventurer("a1", "Fighter", "D", {"arc": [beat]})], {"stories.max_per_day": 2})
	H.end_days(sim, 2)
	var adventurer := sim.find_adventurer("a1")
	assert_eq(adventurer.trust, 56)
	assert_eq(adventurer.liking, 46)
