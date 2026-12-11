extends GutTest
## Kit: flawed gear costs fit until it is seen to, and seeing to it takes
## the owner's say-so. Also updating the file: re-filing and re-rating.

const H := preload("res://tests/helpers.gd")


func _sword(willing: Dictionary = {}, cost: int = 30) -> Dictionary:
	return {"inventory": [
		{"item": "Old sword", "type": "Weapon, poor", "effect": "Takes 5 off her fit.", "value": 15, "fit": -5,
			"fix": {"called": "old sword", "how": "reforged", "cost": cost, "willing": willing,
				"offer": {"text": "That old sword could be reforged."},
				"accept": ["Thank you."], "refuse": ["It was Grandad's."]}},
		{"item": "Boots", "type": "Clothing", "effect": "None", "value": 10},
	], "loyalty": 60}


func _choice_ids(view: Dictionary) -> Array:
	return view["choices"].map(func(c: Dictionary) -> String: return c["id"])


func _last_line(view: Dictionary) -> String:
	return str((view["transcript"] as Array)[-1]["text"])


func test_flawed_kit_costs_fit_until_it_is_seen_to() -> void:
	var sim := H.single_quest_sim({}, [H.adventurer("a1", "Fighter", "D", _sword())])
	assert_eq(sim.debug_fit_preview("q1", ["a1"])["kit"], -5.0)
	sim.talk("a1")
	sim.choose(Simulation.chat_key("a1"), "see_to_kit")
	assert_eq(sim.debug_fit_preview("q1", ["a1"])["kit"], 0.0)


func test_seeing_to_kit_needs_their_say_so_and_the_desk_pays() -> void:
	var sim := H.single_quest_sim({}, [H.adventurer("a1", "Fighter", "D", _sword({"loyalty_at_least": 71}))])
	var key := Simulation.chat_key("a1")
	sim.talk("a1")
	assert_has(_choice_ids(sim.conversation_view(key)), "see_to_kit")
	assert_eq(sim.conversation_view(key)["choices"][_choice_ids(sim.conversation_view(key)).find("see_to_kit")]["text"],
		"That old sword could be reforged.", "the offer names the fix")
	var refused: Dictionary = sim.choose(key, "see_to_kit")["conversation"]
	assert_eq(_last_line(refused), "It was Grandad's.")
	assert_eq(sim.money.desk_budget, 200, "nothing paid")
	assert_eq(sim.debug_fit_preview("q1", ["a1"])["kit"], -5.0)
	sim.find_adventurer("a1").loyalty = 75
	sim.talk("a1")
	var agreed: Dictionary = sim.choose(key, "see_to_kit")["conversation"]
	assert_eq(_last_line(agreed), "Thank you.")
	assert_eq(sim.money.desk_budget, 170)
	assert_eq(sim.week_summary(1)["desk_spending"], 30)
	sim.talk("a1")
	assert_false(_choice_ids(sim.conversation_view(key)).has("see_to_kit"), "nothing left to see to")


func test_someone_who_has_quested_with_the_right_person_agrees() -> void:
	var sim := H.single_quest_sim({}, [
		H.adventurer("a1", "Fighter", "D", _sword({"loyalty_at_least": 99, "or_quested_with": "a2"})),
		H.adventurer("a2", "Paladin", "D")])
	var party_id := H.post_and_dispatch(sim, ["a1", "a2"], 20)
	H.end_days_until(sim, 4)
	sim.debrief(party_id)
	sim.talk("a1")
	assert_eq(_last_line(sim.choose(Simulation.chat_key("a1"), "see_to_kit")["conversation"]), "Thank you.")


func test_the_file_shows_kit_and_what_has_been_seen_to() -> void:
	var sim := H.single_quest_sim({}, [H.adventurer("a1", "Fighter", "D", _sword({}, 0))])
	var before: Array = sim.adventurer_view(sim.find_adventurer("a1"))["kit"]
	assert_eq(before, [{"item": "Old sword", "type": "Weapon, poor", "state": ""}, {"item": "Boots", "type": "Clothing", "state": ""}])
	sim.talk("a1")
	sim.choose(Simulation.chat_key("a1"), "see_to_kit")
	assert_eq(sim.adventurer_view(sim.find_adventurer("a1"))["kit"][0]["state"], "reforged")
	assert_eq(sim.money.desk_budget, 200, "a free fix costs nothing")


func test_the_four_flawed_items_in_the_cast_can_be_seen_to() -> void:
	var data := GameData.load_default()
	var fixable := []
	for def: Dictionary in data.adventurers:
		for item: Dictionary in def.get("inventory", []):
			if item.has("fix"):
				fixable.append(def["id"])
	fixable.sort()
	assert_eq(fixable, ["bram_oxley", "corvin_ashby", "hal_dray", "tamsin_ferrow"])


func test_refiling_away_from_their_own_class_is_felt_once() -> void:
	var sim := H.single_quest_sim({}, [H.adventurer("a1", "Wizard", "C", {
		"class_claimed": "Wizard", "class_best": "Sorcerer", "loyalty": 50,
		"reactions": {"filed_other_class": {"loyalty": -10}}})])
	assert_true(sim.find_adventurer("a1").is_misfiled())
	assert_true(sim.set_file("a1", "class", "Sorcerer")["ok"])
	var isaura := sim.find_adventurer("a1")
	assert_false(isaura.is_misfiled())
	assert_eq(isaura.loyalty, 40)
	sim.set_file("a1", "class", "Warlock")
	assert_eq(isaura.loyalty, 40, "already filed away from her own class")
	sim.set_file("a1", "class", "Wizard")
	assert_eq(isaura.loyalty, 40, "going back is no grievance")
	assert_false(sim.set_file("a1", "class", "Juggler")["ok"])


func test_rerating_reacts_only_when_it_crosses_their_claim() -> void:
	# Someone signed at the desk is unexamined, so their rank can be changed on file.
	var sim := H.single_quest_sim({}, [H.applicant("a1", "Fighter", "D", 1, {"morale": 50,
		"reactions": {"rated_below_claim": {"morale": -5}, "rated_above_claim": {"morale": 3}}})])
	H.sign(sim, "a1", "Fighter", "D")
	var adventurer := sim.find_adventurer("a1")
	adventurer.morale = 50
	sim.set_file("a1", "rank", "E")
	assert_eq(adventurer.morale, 45)
	sim.set_file("a1", "rank", "F")
	assert_eq(adventurer.morale, 45, "still below; no new grievance")
	sim.set_file("a1", "rank", "C")
	assert_eq(adventurer.morale, 48)
	assert_eq(sim.adventurer_view(adventurer)["rank_on_file"], "C")
	var slots := sim.calendar.slots_left
	sim.set_file("a1", "rank", "D")
	assert_eq(sim.calendar.slots_left, slots, "updating the file is free")
