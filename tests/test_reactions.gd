extends GutTest
## Pay, loyalty and morale: what happens to an adventurer moves their spirits
## the way their own sheet says.

const H := preload("res://tests/helpers.gd")


func _sim(adventurer_list: Array, quest_fields: Dictionary = {}) -> Simulation:
	var sim := H.single_quest_sim(quest_fields, adventurer_list)
	return sim


func test_a_reaction_moves_loyalty_and_morale_and_stays_between_0_and_100() -> void:
	var adventurer := Adventurer.new()
	adventurer.sheet = {"reactions": {"paid": {"loyalty": 30, "morale": -80}}}
	adventurer.loyalty = 90
	adventurer.morale = 40
	var change := Reactions.fire(adventurer, "paid", {})
	assert_eq(adventurer.loyalty, 100)
	assert_eq(adventurer.morale, 0)
	assert_eq_deep(change, {"loyalty": 10, "morale": -40, "trust": 0, "liking": 0})


func test_a_sheet_without_its_own_reaction_uses_the_default() -> void:
	var adventurer := Adventurer.new()
	adventurer.morale = 50
	Reactions.fire(adventurer, "hurt", {"hurt": {"morale": -5}})
	assert_eq(adventurer.morale, 45)
	Reactions.fire(adventurer, "nothing_happened", {"hurt": {"morale": -5}})
	assert_eq(adventurer.morale, 45, "an event nobody reacts to changes nothing")


func test_a_once_reaction_only_counts_the_first_time() -> void:
	var adventurer := Adventurer.new()
	adventurer.morale = 50
	var defaults := {"first_completed_quest": {"morale": 10, "once": true}}
	Reactions.fire(adventurer, "first_completed_quest", defaults)
	Reactions.fire(adventurer, "first_completed_quest", defaults)
	assert_eq(adventurer.morale, 60)


func test_morale_drifts_back_toward_where_it_settles() -> void:
	var adventurer := Adventurer.new()
	adventurer.morale = 57
	Reactions.drift(adventurer, 2, 60)
	assert_eq(adventurer.morale, 59)
	Reactions.drift(adventurer, 2, 60)
	assert_eq(adventurer.morale, 60, "never past it")
	adventurer.morale = 70
	Reactions.drift(adventurer, 2, 60)
	assert_eq(adventurer.morale, 68)


func test_events_need_known_names_and_only_paired_with_names_someone() -> void:
	assert_true(Reactions.is_known("paid"))
	assert_true(Reactions.is_known("paired_with:maren_voss"))
	assert_false(Reactions.is_known("paired_with"), "pairing names someone")
	assert_false(Reactions.is_known("paid:someone"))
	assert_false(Reactions.is_known("fell_over"))


func test_the_survivors_split_the_pay_and_it_goes_toward_their_fund() -> void:
	var sim := _sim([
		H.adventurer("a1", "Cleric", "D", {"fund": {"id": "mill_fund", "target": 3000}, "sends_home_percent": 100}),
		H.adventurer("a2", "Cleric", "D"),
	], {"reward": 400})
	var party_id := H.post_and_dispatch(sim, ["a1", "a2"], 20)
	H.end_days_until(sim, 4)
	var report: Dictionary = sim.debrief(party_id)["report"]
	assert_eq(report["payment"], 400)
	assert_eq(report["guild_fee"], 40)
	assert_eq(report["share"], 180, "360 split between two")
	assert_string_contains(report["text"], "180 copper each")
	assert_eq(sim.find_adventurer("a1").earned, 180)
	assert_eq(sim.find_adventurer("a2").earned, 180)
	assert_eq(sim.find_adventurer("a1").funds, {"mill_fund": 180})
	assert_true(sim.find_adventurer("a2").funds.is_empty(), "no fund, nothing put aside")
	assert_eq(sim.adventurer_view(sim.find_adventurer("a1"))["earned"], 180, "the file shows what they earned")


func test_pay_and_injuries_move_spirits_the_way_their_sheet_says() -> void:
	var sheet := {"reactions": {
		"paid": {"morale": 6},
		"first_completed_quest": {"morale": 10, "once": true},
		"paid_less_than_slip": {"loyalty": -8},
		"party_member_hurt": {"morale": -15},
		"party_member_badly_hurt": {"loyalty": -10},
	}, "loyalty": 60, "morale": 50}
	var sim := _sim([H.adventurer("a1", "Cleric", "D", sheet), H.adventurer("a2", "Cleric", "D")])
	# A costly success: paid three quarters, and one of the two comes back hurt.
	var party_id := H.post_and_dispatch(sim, ["a1", "a2"], 5)
	var party := sim.find_party(party_id)
	party.fates = {"a1": Outcome.FATE_NONE, "a2": Outcome.FATE_HURT}
	H.end_days_until(sim, party.return_day)
	var morale_before := sim.find_adventurer("a1").morale
	sim.debrief(party_id)
	var tamsin_like := sim.find_adventurer("a1")
	assert_eq(tamsin_like.loyalty, 60 - 8, "paid less than the slip promised")
	assert_eq(tamsin_like.morale, morale_before + 6 + 10 - 15, "paid, a first job, and a friend hurt")


func test_being_sent_on_a_dreaded_tag_and_paired_with_a_friend() -> void:
	var sim := _sim([
		H.adventurer("a1", "Cleric", "D", {"dreads": ["undead"], "morale": 50, "loyalty": 50,
			"reactions": {"dispatched_on_dread": {"morale": -5}, "paired_with:a2": {"loyalty": 5}}}),
		H.adventurer("a2", "Cleric", "D"),
	], {"visible_tags": ["undead"]})
	H.post_and_dispatch(sim, ["a1", "a2"], 20)
	assert_eq(sim.find_adventurer("a1").morale, 45)
	assert_eq(sim.find_adventurer("a1").loyalty, 55)


func test_morale_counts_in_the_fit() -> void:
	var data := H.custom_data([H.quest("q1")], [H.adventurer("a1", "Cleric", "D")], {
		"fit.per_high_morale_member": 3, "fit.per_low_morale_member": -5})
	var members: Array[Dictionary] = [{"class": "Cleric", "rank": 4, "hurt": false, "morale": 80}]
	var quest := {"true_rank": 4, "party_size": 1, "visible_tags": [], "hidden_hazards": []}
	assert_eq(Fit.breakdown(members, quest, data)["morale"], 3.0)
	members[0]["morale"] = 20
	assert_eq(Fit.breakdown(members, quest, data)["morale"], -5.0)
	members[0]["morale"] = 50
	assert_eq(Fit.breakdown(members, quest, data)["morale"], 0.0)


func test_low_spirits_show_when_you_ask_unless_they_hide_them() -> void:
	var data := H.content_data()
	var sim := Simulation.new(data, 3)
	var adventurer := sim.find_adventurer("a01")
	adventurer.morale = 10
	sim.talk("a01")
	var line := str((sim.ask("adventurer:a01", "keeping", "warm")["conversation"]["transcript"] as Array)[-1]["text"])
	assert_has(data.default_voice["keeping_low"], line, "Bryn admits to it")
	adventurer.masks_morale = true
	sim.talk("a01")
	line = str((sim.ask("adventurer:a01", "keeping", "warm")["conversation"]["transcript"] as Array)[-1]["text"])
	assert_has(data.default_voice["keeping"], line, "someone who hides it says they are fine")


func test_a_cast_member_has_their_say_in_the_debrief() -> void:
	var sim := _sim([H.adventurer("a1", "Cleric", "D", {"voice": {"success": ["We did it."], "failure": ["My fault."]}})])
	var party_id := H.post_and_dispatch(sim, ["a1"], 20)
	H.end_days_until(sim, 4)
	var report: Dictionary = sim.debrief(party_id)["report"]
	assert_string_contains(report["text"], "Adventurer a1: “We did it.”")
	assert_eq(report["voices"], [{"name": "Adventurer a1", "text": "We did it."}])
