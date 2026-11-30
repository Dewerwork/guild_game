extends GutTest
## Talents: each does what its sheet says.

const H := preload("res://tests/helpers.gd")


func _with(talents: Array, fields: Dictionary = {}) -> Dictionary:
	var out := {"talents": talents}
	out.merge(fields, true)
	return out


func test_every_talent_on_every_sheet_exists_and_has_known_effects() -> void:
	var data := GameData.load_default()
	assert_eq(Talents.validate(data.talents), [] as Array[String])
	for def: Dictionary in data.adventurers:
		for talent_id: Variant in def.get("talents", []):
			assert_true(data.talents.has(str(talent_id)), "%s: %s" % [def["id"], talent_id])


func test_loot_talents_add_up_and_grow_the_shares() -> void:
	var sim := H.single_quest_sim({"reward": 400}, [
		H.adventurer("a1", "Cleric", "D", _with(["pack_mule"])),
		H.adventurer("a2", "Cleric", "D", _with(["broad_back"])),
	])
	var party_id := H.post_and_dispatch(sim, ["a1", "a2"], 20)
	H.end_days_until(sim, 4)
	var report: Dictionary = sim.debrief(party_id)["report"]
	assert_eq(report["share"], floori(360.0 * 1.15 / 2.0), "10% and 5% more loot on 360 split two ways")
	assert_eq(sim.money.desk_budget, 200 + 40, "the desk's fee is unchanged")


func test_a_tag_talent_adds_fit_on_quests_with_that_tag() -> void:
	var sim := H.single_quest_sim({"visible_tags": ["beasts"]}, [
		H.adventurer("a1", "Druid", "D", _with(["beast_speaker"])), H.adventurer("a2", "Druid", "D")])
	var with_talent := sim.debug_fit_preview("q1", ["a1"])
	var without := sim.debug_fit_preview("q1", ["a2"])
	assert_eq(with_talent["talents"], 5.0)
	assert_eq(int(with_talent["fit"]) - int(without["fit"]), 5)


func test_hazard_relief_halves_a_hidden_hazards_cost() -> void:
	var sim := H.single_quest_sim({"visible_tags": [], "hidden_hazards": ["traps"]}, [
		H.adventurer("a1", "Fighter", "D", _with(["sappers_eye"])), H.adventurer("a2", "Fighter", "D")])
	assert_eq(sim.debug_fit_preview("q1", ["a1"])["surprise"], -5.0)
	assert_eq(sim.debug_fit_preview("q1", ["a2"])["surprise"], -10.0)


func test_a_short_job_suits_someone_first_through_the_door() -> void:
	var sim := H.single_quest_sim({"work_days": 1}, [H.adventurer("a1", "Monk", "D", _with(["first_through_the_door"]))])
	assert_eq(sim.debug_fit_preview("q1", ["a1"])["talents"], 5.0)
	var long := H.single_quest_sim({"work_days": 3}, [H.adventurer("a1", "Monk", "D", _with(["first_through_the_door"]))])
	assert_eq(long.debug_fit_preview("q1", ["a1"])["talents"], 0.0)


func test_a_silver_tongue_gets_a_costly_job_paid_in_full() -> void:
	var sheet := _with(["silver_tongue"], {"reactions": {"paid_less_than_slip": {"loyalty": -8}}, "loyalty": 50})
	var sim := H.single_quest_sim({"reward": 400}, [H.adventurer("a1", "Bard", "D", sheet)])
	var party_id := H.post_and_dispatch(sim, ["a1"], 5)
	H.end_days_until(sim, sim.find_party(party_id).return_day)
	var report: Dictionary = sim.debrief(party_id)["report"]
	assert_eq(report["outcome"], "Costly success")
	assert_eq(report["payment"], 400, "paid in full, not three quarters")
	assert_eq(sim.find_adventurer("a1").loyalty, 50, "not paid short, so no grudge")


func test_a_morale_cushion_halves_the_partys_morale_losses() -> void:
	var hurt := {"reactions": {"party_member_hurt": {"morale": -10}}, "morale": 50}
	var plain := H.single_quest_sim({}, [H.adventurer("a1", "Cleric", "D", hurt), H.adventurer("a2", "Cleric", "D")])
	var cushioned := H.single_quest_sim({}, [
		H.adventurer("a1", "Cleric", "D", hurt), H.adventurer("a2", "Bard", "D", _with(["a_tune_for_the_road"]))])
	for sim: Simulation in [plain, cushioned]:
		var party_id := H.post_and_dispatch(sim, ["a1", "a2"], 20)
		sim.find_party(party_id).fates = {"a1": Outcome.FATE_NONE, "a2": Outcome.FATE_HURT}
		H.end_days_until(sim, sim.find_party(party_id).return_day)
		sim.debrief(party_id)
	assert_eq(plain.find_adventurer("a1").morale, 40)
	assert_eq(cushioned.find_adventurer("a1").morale, 45)


func test_the_plan_keeps_a_costly_job_to_the_slips_days() -> void:
	var plain := H.single_quest_sim({"work_days": 2}, [H.adventurer("a1", "Wizard", "D")])
	var planned := H.single_quest_sim({"work_days": 2}, [H.adventurer("a1", "Wizard", "D", _with(["the_plan"]))])
	var plain_party := plain.find_party(H.post_and_dispatch(plain, ["a1"], 5))
	var planned_party := planned.find_party(H.post_and_dispatch(planned, ["a1"], 5))
	assert_eq(plain_party.work_days, 3, "half as long again")
	assert_eq(planned_party.work_days, 2)


func test_an_old_campaigner_brings_the_party_home_a_day_sooner() -> void:
	var plain := H.single_quest_sim({"distance_days": 2, "work_days": 2}, [H.adventurer("a1", "Ranger", "D")])
	var seasoned := H.single_quest_sim({"distance_days": 2, "work_days": 2}, [H.adventurer("a1", "Ranger", "D", _with(["old_campaigner"]))])
	var plain_party := plain.find_party(H.post_and_dispatch(plain, ["a1"], 20))
	var seasoned_party := seasoned.find_party(H.post_and_dispatch(seasoned, ["a1"], 20))
	assert_eq(seasoned_party.return_day, plain_party.return_day - 1)
	assert_true(seasoned_party.return_day >= 1 + 2 * 2 + 1, "never sooner than there, back, and a day's work")


func test_a_shield_wall_takes_the_one_injury() -> void:
	var sim := H.single_quest_sim({}, [
		H.adventurer("a1", "Fighter", "D", _with(["shield_wall"])),
		H.adventurer("a2", "Cleric", "D"), H.adventurer("a3", "Cleric", "D")])
	var party := sim.find_party(H.post_and_dispatch(sim, ["a1", "a2", "a3"], -10))
	assert_eq(str(party.tier["id"]), "retreat")
	assert_eq(party.fates, {"a1": Outcome.FATE_HURT, "a2": Outcome.FATE_NONE, "a3": Outcome.FATE_NONE})


func test_holding_the_line_saves_one_life_in_a_disaster() -> void:
	# Two F-ranks on a D-rank job, so a disaster is within the roll's reach.
	var plain := H.single_quest_sim({}, [H.adventurer("a1", "Paladin", "F"), H.adventurer("a2", "Cleric", "F")])
	var held := H.single_quest_sim({}, [
		H.adventurer("a1", "Paladin", "F", _with(["hold_the_line"])), H.adventurer("a2", "Cleric", "F")])
	var plain_party := plain.find_party(H.post_and_dispatch(plain, ["a1", "a2"], -50))
	var held_party := held.find_party(H.post_and_dispatch(held, ["a1", "a2"], -50))
	assert_eq(str(held_party.tier["id"]), "disaster")
	assert_eq(plain_party.fates.values().count(Outcome.FATE_DEAD), 1)
	assert_eq(held_party.fates.values().count(Outcome.FATE_DEAD), 0)
	assert_eq(held_party.fates.values().count(Outcome.FATE_BADLY_HURT), 2)


func test_shoulder_to_the_door_spares_an_ally() -> void:
	var sim := H.single_quest_sim({}, [
		H.adventurer("a1", "Fighter", "D", _with(["shoulder_to_the_door"])), H.adventurer("a2", "Cleric", "D")])
	var party := sim.find_party(H.post_and_dispatch(sim, ["a1", "a2"], -10))
	assert_eq(str(party.tier["id"]), "retreat")
	assert_eq(party.fates["a2"], Outcome.FATE_NONE, "whoever the injury fell on, the ally avoids it")
