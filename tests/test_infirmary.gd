extends GutTest
## The infirmary: Sister Thole's assessments and her bias, beds, treatments,
## her late clearing, the clerk's signature over her advice, and the morning
## round of walk-ins, walk-outs, visits and deaths.

const H := preload("res://tests/helpers.gd")
const C := preload("res://tests/test_conditions.gd")

## Requests always followed, unless a test says otherwise.
const FOLLOW := {"requests.follow_base": 100}


func _sim(sheets: Array = [{}], overrides: Dictionary = {}) -> Simulation:
	var people: Array = []
	for i: int in range(sheets.size()):
		people.append(H.adventurer("a%d" % (i + 1), "Fighter", "D", sheets[i]))
	var all := FOLLOW.duplicate()
	all.merge(overrides, true)
	return H.quiet_sim({}, people, all)


func _thole(sim: Simulation) -> Staff:
	return sim.staff["margery_thole"]


## A condition gained on a guild quest, so the desk pays to treat it.
static func from_quest(sim: Simulation, adventurer_id: String, cond_id: String) -> Dictionary:
	var cond := C.give(sim, adventurer_id, cond_id)
	cond["source"] = "quest:99"
	return cond


static func text_of(report: Dictionary) -> String:
	return "\n".join(PackedStringArray(report["lines"]))


func test_an_assessment_finds_a_hidden_wound_and_keeps_them_back() -> void:
	var sim := _sim()
	var ribs := C.give(sim, "a1", "cracked_ribs", false)
	ribs["hidden"] = true
	var budget := sim.money.desk_budget
	var result := sim.assess("a1")
	assert_true(result["ok"])
	assert_true(sim.knowledge.knows_condition(ribs))
	assert_eq(sim.calendar.slots_left, 7, "stamped")
	assert_eq(sim.money.desk_budget, budget - 5, "the desk pays")
	var text := text_of(result["report"])
	assert_string_contains(text, "Cracked ribs, torso. Moderate.")
	assert_string_contains(text, "They told me it was nothing")
	assert_string_contains(text, "M. Thole, Infirmary.")
	var file: Dictionary = result["adventurer"]
	assert_true(file["held"])
	assert_eq(file["clear_day"], sim.calendar.day + 6 + 2, "two days after the ribs heal")
	assert_eq(file["reports"][0]["kind"], "assessment")


func test_she_writes_low_spirits_until_the_clerk_names_the_hurt() -> void:
	var sim := _sim()
	var shock := C.give(sim, "a1", "battle_shock", false)
	var trust := _thole(sim).trust
	var first: Dictionary = sim.assess("a1")["report"]
	assert_false(sim.knowledge.knows_condition(shock), "not listed")
	assert_string_contains(text_of(first), "Low spirits; rest and broth.")
	var named: Dictionary = sim.assess("a1", "mind")["report"]
	assert_true(sim.knowledge.knows_condition(shock), "listed once named")
	assert_string_contains(text_of(named), "You asked me to look for it")
	assert_eq(_thole(sim).trust, trust - 1, "she does not like being told")


func test_naming_one_hurt_of_the_mind_lists_only_that_one() -> void:
	var sim := _sim()
	var shock := C.give(sim, "a1", "battle_shock", false)
	var grief := C.give(sim, "a1", "grief", false)
	sim.assess("a1", "grief")
	assert_true(sim.knowledge.knows_condition(grief))
	assert_false(sim.knowledge.knows_condition(shock))


func test_a_practised_liar_who_is_not_in_pain_gets_past_her_once() -> void:
	var sim := _sim([{"field_skills": {"deception": 3}}])
	var worn := C.give(sim, "a1", "exhaustion", false)
	worn["hidden"] = true
	var ribs := C.give(sim, "a1", "cracked_ribs", false)
	ribs["hidden"] = true
	sim.assess("a1")
	assert_false(sim.knowledge.knows_condition(worn), "no pain to give it away")
	assert_true(sim.knowledge.knows_condition(ribs), "the ribs hurt, so she finds them")
	sim.assess("a1")
	assert_true(sim.knowledge.knows_condition(worn), "found on the second look")


func test_lasting_harm_is_found_on_the_first_look_and_keeps_nobody_back() -> void:
	var sim := _sim()
	var knees := C.give(sim, "a1", "old_knees", false)
	knees["hidden"] = true
	var report: Dictionary = sim.assess("a1")["report"]
	assert_true(sim.knowledge.knows_condition(knees))
	assert_string_contains(text_of(report), "Old, and not getting better.")
	assert_string_contains(text_of(report), "Fit for duty")
	assert_false(sim.find_adventurer("a1").held)


func test_a_magical_condition_is_noted_but_not_named() -> void:
	var sim := _sim()
	var cold := C.give(sim, "a1", "grave_cold", false)
	cold["aware"] = false
	var report: Dictionary = sim.assess("a1")["report"]
	assert_true(sim.knowledge.knows_condition(cold))
	assert_false(sim.knowledge.condition_named(cold))
	assert_string_contains(text_of(report), "cold to the touch, not mine")
	var row: Dictionary = sim.adventurer_view(sim.find_adventurer("a1"))["conditions"][0]
	assert_string_contains(row["name"], "Something cold to the touch")
	assert_eq(row["treatments"], [] as Array[String], "nothing to offer for what she cannot name")


func test_four_beds_and_then_rest_at_home_at_half_the_speed() -> void:
	var sim := _sim([{}, {}, {}, {}, {}])
	for i: int in range(1, 5):
		var cond := from_quest(sim, "a%d" % i, "cracked_ribs")
		assert_true(sim.treat("a%d" % i, int(cond["uid"]), "care")["ok"], "a%d gets a bed" % i)
	assert_eq(sim.beds.size(), 4)
	var fifth := from_quest(sim, "a5", "cracked_ribs")
	var slots := sim.calendar.slots_left
	var refused := sim.treat("a5", int(fifth["uid"]), "care")
	assert_false(refused["ok"])
	assert_eq(refused["error"], "No bed is free.")
	assert_eq(sim.calendar.slots_left, slots, "refused before the stamp")
	var at_home := sim.treat("a5", int(fifth["uid"]), "rest")
	assert_true(at_home["ok"])
	assert_true(at_home["at_home"])
	assert_eq(int(fifth["bonus_left"]), 0, "half of one day's rest is nothing")
	assert_false(sim.find_adventurer("a5").in_bed)
	assert_true(sim.discharge("a1")["ok"])
	assert_eq(sim.beds.size(), 3)
	assert_false(sim.find_adventurer("a1").in_bed)


func test_someone_in_a_bed_is_not_offered_for_a_quest() -> void:
	var sim := _sim()
	var cond := from_quest(sim, "a1", "cracked_ribs")
	sim.treat("a1", int(cond["uid"]), "care")
	assert_false(sim.adventurer_view(sim.find_adventurer("a1"))["available"])


func test_care_saves_days_and_a_bed_is_paid_for_each_night() -> void:
	var sim := _sim()
	var cond := from_quest(sim, "a1", "cracked_ribs")
	var budget := sim.money.desk_budget
	sim.treat("a1", int(cond["uid"]), "care")
	assert_eq(sim.money.desk_budget, budget - 10, "care is 10 copper")
	H.end_days(sim, 2)
	assert_eq(sim.money.desk_budget, budget - 10 - 2 * 2, "and 2 a night for the bed")
	assert_true(sim.find_adventurer("a1").in_bed)
	sim.end_day()
	assert_eq(sim.find_adventurer("a1").conditions.size(), 0, "six days of healing in three")
	assert_false(sim.find_adventurer("a1").in_bed, "nothing left to treat, so home")
	assert_eq(sim.money.desk_budget, budget - 10 - 2 * 2, "no charge for the morning they leave")


func test_she_signs_them_fit_two_days_after_the_last_known_condition_heals() -> void:
	var sim := _sim()
	C.give(sim, "a1", "deep_cut")
	sim.assess("a1")
	var adventurer := sim.find_adventurer("a1")
	var trust := _thole(sim).trust
	H.end_days(sim, 4)
	assert_eq(adventurer.conditions.size(), 0, "healed in four days")
	assert_true(adventurer.held, "but not yet signed fit")
	H.end_days(sim, 1)
	assert_true(adventurer.held)
	sim.end_day()
	assert_false(adventurer.held, "signed fit two days after")
	assert_true(sim.day_log.any(func(line: String) -> bool: return line.contains("signed Adventurer a1 fit")))
	assert_eq(_thole(sim).trust, trust + 2, "you let her date stand")


func test_after_anything_badly_hurt_she_takes_three_days() -> void:
	var sim := _sim([{}], {"injury.badly_hurt_heal_days": 2})
	sim.find_adventurer("a1").injure(Adventurer.Condition.BADLY_HURT, sim.tuning, "", 0, sim.knowledge)
	sim.assess("a1")
	var adventurer := sim.find_adventurer("a1")
	assert_eq(sim.adventurer_view(adventurer)["clear_day"], sim.calendar.day + 2 + 3)
	H.end_days(sim, 4)
	assert_true(adventurer.held)
	sim.end_day()
	assert_false(adventurer.held)


func test_an_unknown_condition_never_moves_her_date() -> void:
	var sim := _sim()
	C.give(sim, "a1", "deep_cut")
	sim.assess("a1")
	var estimate := int(sim.adventurer_view(sim.find_adventurer("a1"))["clear_day"])
	C.give(sim, "a1", "broken_fingers", false)
	assert_eq(sim.adventurer_view(sim.find_adventurer("a1"))["clear_day"], estimate)


func test_she_keeps_them_off_a_quest_until_the_clerk_signs_them_fit() -> void:
	var sim := _sim()
	H.post(sim, "q1", "D")
	C.give(sim, "a1", "cracked_ribs")
	sim.assess("a1")
	var slots := sim.calendar.slots_left
	var refused := H.send(sim, "q1", ["a1"])
	assert_false(refused["ok"])
	assert_string_contains(refused["error"], "Sister Thole has not cleared")
	assert_eq(sim.calendar.slots_left, slots)
	var signed := sim.sign_fit("a1")
	assert_true(signed["ok"])
	assert_string_contains(signed["line"], "your name on the paper")
	assert_eq(sim.calendar.slots_left, slots - 1, "signing is stamped")
	H.force_margin(sim, "q1", ["a1"], 20)
	var sent := H.send(sim, "q1", ["a1"])
	assert_true(sent["ok"])
	assert_eq(sim.find_party(int(sent["party_id"])).overruled_ids, ["a1"] as Array[String])
	assert_false(sim.find_adventurer("a1").signed_fit, "a signature ends when they leave town")


func test_nobody_signs_fit_someone_she_is_not_keeping_or_who_cannot_go() -> void:
	var sim := _sim([{}, {}])
	assert_false(sim.sign_fit("a1")["ok"], "she is not keeping a1 back")
	C.give(sim, "a2", "broken_leg")
	sim.assess("a2")
	assert_false(sim.sign_fit("a2")["ok"], "a broken leg bars going out")
	assert_eq(sim.inquiry_record.size(), 0)


func test_an_overruled_quest_that_fails_costs_them_her_and_the_ribs() -> void:
	var sim := _sim([
		{"temperament": {"ambition": 80}, "reactions": {"overrule_failed": {"trust": -17}}},
		{"reactions": {"overrule_failed_party": {"loyalty": -11}}},
	])
	H.post(sim, "q1", "D", 2)
	var ribs := C.give(sim, "a1", "cracked_ribs")
	sim.assess("a1")
	sim.sign_fit("a1")
	var nurse := _thole(sim)
	var trust := nurse.trust
	var spirits := nurse.morale
	H.force_margin(sim, "q1", ["a1", "a2"], -10)
	var party_id := int(H.send(sim, "q1", ["a1", "a2"])["party_id"])
	assert_eq(sim.find_party(party_id).tier["id"], "retreat")
	H.end_days_until(sim, sim.find_party(party_id).return_day)
	var trust1 := sim.find_adventurer("a1").trust
	var loyalty2 := sim.find_adventurer("a2").loyalty
	sim.debrief(party_id)
	assert_eq(sim.find_adventurer("a1").trust, trust1 - 17, "the clerk's judgement failed them")
	assert_eq(sim.find_adventurer("a2").loyalty, loyalty2 - 11, "the ribs cost the party five, so they feel it too")
	assert_eq(ribs["id"], "punctured_lung", "worse for the trip")
	assert_eq(nurse.trust, trust - 10)
	assert_eq(nurse.morale, spirits - 5)


func test_an_overruled_quest_that_goes_well_is_taken_as_trust_by_the_ambitious() -> void:
	var sim := _sim([{"temperament": {"ambition": 80}, "reactions": {"overrule_trusted": {"trust": 7}}}])
	H.post(sim, "q1", "D")
	C.give(sim, "a1", "deep_cut")
	sim.assess("a1")
	sim.sign_fit("a1")
	var trust := _thole(sim).trust
	H.force_margin(sim, "q1", ["a1"], 20)
	var party_id := int(H.send(sim, "q1", ["a1"])["party_id"])
	H.end_days_until(sim, sim.find_party(party_id).return_day)
	var bond := sim.find_adventurer("a1").trust
	sim.debrief(party_id)
	assert_eq(sim.find_adventurer("a1").trust, bond + 7)
	assert_eq(_thole(sim).trust, trust - 1)


func test_someone_she_cleared_who_dies_on_the_next_quest_hurts_her() -> void:
	var sim := H.quiet_sim({"true_rank": "B"}, [H.adventurer("a1", "Fighter", "D"), H.adventurer("a2", "Fighter", "D")], FOLLOW)
	H.post(sim, "q1", "D", 2)
	for id: String in ["a1", "a2"]:
		sim.find_adventurer(id).cleared_by_staff = true
	var spirits := _thole(sim).morale
	H.force_margin(sim, "q1", ["a1", "a2"], -50)
	var party := sim.find_party(int(H.send(sim, "q1", ["a1", "a2"])["party_id"]))
	assert_eq(party.tier["id"], "disaster")
	var dead := party.member_ids.size() - party.survivor_ids().size()
	assert_gt(dead, 0)
	H.end_days_until(sim, party.return_day)
	sim.debrief(party.id)
	assert_eq(_thole(sim).morale, spirits - 10 * dead)


func test_someone_dying_in_a_bed_leaves_last_words() -> void:
	var sim := _sim([{"last_words": ["Tell my mother I kept the ring."]}], {"conditions.grave_untreated_death_percent": 100})
	var ribs := from_quest(sim, "a1", "cracked_ribs")
	sim.treat("a1", int(ribs["uid"]), "care")
	C.give(sim, "a1", "septic_wound")
	var spirits := _thole(sim).morale
	H.end_days(sim, 2)
	assert_false(sim.find_adventurer("a1").alive)
	assert_eq(sim.beds.size(), 0)
	var died := sim.take_notices().filter(func(notice: Dictionary) -> bool: return notice["type"] == "died_in_town")
	assert_eq(died.size(), 1)
	assert_true(died[0]["in_bed"])
	assert_eq(died[0]["last_words"], "Tell my mother I kept the ring.")
	assert_string_contains(died[0]["staff_line"], "written them in the book")
	assert_eq(_thole(sim).morale, spirits - 8)


func test_someone_in_pain_walks_in_on_their_own() -> void:
	var sim := _sim([{}], {"infirmary.walk_in_percent": 100})
	var ribs := C.give(sim, "a1", "cracked_ribs", false)
	ribs["hidden"] = true
	sim.end_day()
	var adventurer := sim.find_adventurer("a1")
	assert_true(sim.knowledge.knows_condition(ribs), "assessed without a stamp")
	assert_true(adventurer.in_bed)
	assert_true(sim.day_log.any(func(line: String) -> bool: return line.contains("came into the infirmary on their own")))


func test_the_desk_pays_for_a_quests_harm_and_they_pay_for_their_own() -> void:
	var sim := _sim([{}, {}, {}])
	var budget := sim.money.desk_budget
	var quest_ribs := from_quest(sim, "a1", "cracked_ribs")
	var own_ribs := C.give(sim, "a2", "cracked_ribs")
	assert_eq(sim.treat("a1", int(quest_ribs["uid"]), "care")["paid_by"], "desk")
	assert_eq(sim.money.desk_budget, budget - 10)
	var coin := sim.find_adventurer("a2").coin
	assert_eq(sim.treat("a2", int(own_ribs["uid"]), "care")["paid_by"], "a2")
	assert_eq(sim.find_adventurer("a2").coin, coin - 10)
	assert_eq(sim.money.desk_budget, budget - 10, "the desk paid nothing for a2")
	var poor := sim.find_adventurer("a3")
	poor.coin = 3
	var broke := C.give(sim, "a3", "cracked_ribs")
	var slots := sim.calendar.slots_left
	var refused := sim.treat("a3", int(broke["uid"]), "care")
	assert_false(refused["ok"])
	assert_eq(refused["line"], "I can't pay for that.", "the plain line, with no default voice in a test")
	assert_eq(sim.calendar.slots_left, slots - 1, "a refusal costs the slot already spent")
	assert_eq(poor.reports[0]["kind"], "refusal")


func test_they_may_refuse_to_be_assessed_and_say_why() -> void:
	var sim := _sim([{}], {"requests.follow_base": 0, "requests.follow_min": 0})
	var budget := sim.money.desk_budget
	var result := sim.assess("a1")
	assert_false(result["ok"])
	assert_eq(result["refused_by"], "a1")
	assert_ne(str(result["line"]), "")
	assert_eq(sim.calendar.slots_left, 7, "the slot is spent")
	assert_eq(sim.money.desk_budget, budget, "nothing paid")
	assert_eq(sim.find_adventurer("a1").reports[0]["title"], "Would not be assessed")


func test_temple_healing_cures_on_its_day_and_costs_her_trust() -> void:
	var sim := _sim()
	var lung := from_quest(sim, "a1", "punctured_lung")
	var budget := sim.money.desk_budget
	var trust := _thole(sim).trust
	assert_true(sim.treat("a1", int(lung["uid"]), "temple")["ok"])
	assert_eq(sim.money.desk_budget, budget - 140, "by severity: serious")
	assert_eq(_thole(sim).trust, trust - 2)
	sim.end_day()
	assert_eq(sim.find_adventurer("a1").conditions.size(), 0, "cured overnight")
	assert_false(sim.find_adventurer("a1").in_bed)


func test_a_treatment_that_is_not_for_the_condition_is_refused() -> void:
	var sim := _sim()
	var knees := C.give(sim, "a1", "old_knees")
	assert_false(sim.treat("a1", int(knees["uid"]), "care")["ok"])
	var shaken := C.give(sim, "a1", "shaken")
	assert_false(sim.treat("a1", int(shaken["uid"]), "talking")["ok"], "talking is sitting with them")
	assert_false(sim.treat("a1", int(knees["uid"]), "wardwork")["ok"], "wardwork is for what is magical (R7)")
	assert_eq(sim.calendar.slots_left, 8)


func test_sitting_with_someone_eases_a_hurt_of_the_mind_a_step_a_day() -> void:
	var sim := _sim()
	var shock := C.give(sim, "a1", "battle_shock")
	assert_true(sim.sit_with("a1")["ok"])
	assert_eq(shock["id"], "nightmares")
	assert_false(sim.sit_with("a1")["ok"], "once a day")
	sim.end_day()
	sim.sit_with("a1")
	assert_eq(shock["id"], "shaken")
	sim.end_day()
	sim.sit_with("a1")
	assert_eq(sim.find_adventurer("a1").conditions.size(), 0)
	assert_eq(sim.calendar.slots_left, 8, "free")


func test_easing_a_hurt_of_the_mind_in_her_infirmary_moves_her() -> void:
	var sim := _sim()
	var ribs := from_quest(sim, "a1", "cracked_ribs")
	sim.treat("a1", int(ribs["uid"]), "care")
	C.give(sim, "a1", "shaken")
	var trust := _thole(sim).trust
	sim.sit_with("a1")
	assert_eq(_thole(sim).count("mind_eased_in_bed"), 1)
	assert_eq(_thole(sim).trust, trust + 4)


func test_a_fitted_limb_gives_back_half_of_what_a_loss_took() -> void:
	var sim := _sim()
	var adventurer := sim.find_adventurer("a1")
	var dexterity := adventurer.attribute("dexterity", sim.tuning)
	var hand := C.give(sim, "a1", "lost_hand")
	assert_eq(adventurer.attribute("dexterity", sim.tuning), dexterity - 3)
	var uid := H.stock(sim, "iron_hook")
	var away := sim.fit_limb("a1", uid)
	assert_false(away["ok"], "not until it lies on Sister Thole's table (CAR-10)")
	assert_string_contains(str(away["error"]), "on the desk")
	assert_true(sim.move_item(uid, "infirmary")["ok"])
	assert_true(sim.fit_limb("a1", uid)["ok"])
	assert_eq(hand["fitted"], "iron_hook")
	assert_eq(adventurer.attribute("dexterity", sim.tuning), dexterity - 2, "half of three, rounded")
	assert_almost_eq(Conditions.fit_of(hand), -2.5, 0.001)
	assert_eq(H.stored_uid(sim, "iron_hook"), -1, "the hook has left the armoury")
	var leg := H.stock(sim, "wooden_leg")
	sim.move_item(leg, "infirmary")
	assert_false(sim.fit_limb("a1", leg)["ok"], "a leg does nothing for a hand")


func test_a_fitted_limb_cannot_be_sent_out_as_kit() -> void:
	var sim := _sim()
	H.post(sim, "q1", "D")
	var uid := H.stock(sim, "wooden_leg")
	var result := H.send(sim, "q1", ["a1"], [uid])
	assert_false(result["ok"])


func test_a_friend_visits_someone_in_a_bed() -> void:
	# The same night with and without a friend fond enough to visit: the
	# visit is the difference (the treatment's own memory moves both alike).
	var night := func(chemistry: int) -> Simulation:
		var made := _sim([{}, {"chemistry": {"a1": chemistry}}])
		var ribs := from_quest(made, "a1", "cracked_ribs")
		made.treat("a1", int(ribs["uid"]), "care")
		var patient := made.find_adventurer("a1")
		patient.morale_base = 40
		patient.morale = 40
		made.end_day()
		return made
	var sim: Simulation = night.call(8)
	var alone: Simulation = night.call(0)
	assert_eq(sim.find_adventurer("a1").morale, alone.find_adventurer("a1").morale + 2)
	assert_true(sim.day_log.any(func(line: String) -> bool: return line.contains("Adventurer a2 visited Adventurer a1")))
	assert_false(alone.day_log.any(func(line: String) -> bool: return line.contains("visited Adventurer a1")))


func test_someone_restless_walks_out_and_she_reports_it_by_name() -> void:
	var sim := _sim([{"temperament": {"ambition": 80, "discipline": 30}}], {"infirmary.walkout_percent": 100})
	var ribs := from_quest(sim, "a1", "cracked_ribs")
	sim.treat("a1", int(ribs["uid"]), "care")
	sim.end_day()
	assert_false(sim.find_adventurer("a1").in_bed)
	assert_true(sim.day_log.any(func(line: String) -> bool: return line.contains("Adventurer a1 walked out of a bed")))
	assert_eq(sim.find_adventurer("a1").reports[0]["kind"], "walkout")


func test_the_infirmary_view_shows_her_beds_and_who_she_is_keeping_back() -> void:
	var sim := _sim([{}, {}])
	var ribs := from_quest(sim, "a1", "cracked_ribs")
	sim.treat("a1", int(ribs["uid"]), "care")
	C.give(sim, "a2", "deep_cut")
	sim.assess("a2")
	var room: Dictionary = sim.view()["infirmary"]
	assert_eq(room["bed_count"], 4)
	assert_eq(room["beds"].size(), 1)
	assert_eq(room["beds"][0]["id"], "a1")
	assert_eq(room["held"].size(), 1)
	assert_eq(room["held"][0]["id"], "a2")
	assert_eq(room["greeting"], "Clerk. Four beds, one full, and one of them lying to me.")


## The rooms plan's stage 1 "done when", with Hal Dray's own sheet: he comes
## back from a hard quest and says nothing; the debrief lists nothing; an
## assessment finds it; Sister Thole will clear him two days after it heals;
## you sign him fit early and send him out; the quest fails, he and his party
## take it hard, the injury gets worse, and her trust drops.
func test_hal_says_it_was_a_scratch() -> void:
	var hal: Dictionary = GameData.read_json("res://data/cast/hal_dray.json")
	hal["arrives_day"] = 0
	var data := H.custom_data([H.quest("q1", {"visible_tags": ["heavy_combat"]}), H.quest("q2", {"party_size": 2})],
		[hal, H.adventurer("a2", "Cleric", "D")],
		{"conditions.named": 1, "conditions.hiding": 1, "requests.follow_base": 200,
		"intake.min_slips_per_day": 2, "intake.max_slips_per_day": 2, "trade.visit_chance_percent": 0,
		"work_requests.chance_percent": 0})
	var sim := H.with_reactions(Simulation.new(data, 3))
	H.post(sim, "q1", "D")
	H.post(sim, "q2", "D", 2)
	H.force_margin(sim, "q1", ["hal_dray"], 5)
	var first := int(H.send(sim, "q1", ["hal_dray"])["party_id"])
	H.end_days_until(sim, sim.find_party(first).return_day)
	var report: Dictionary = sim.debrief(first)["report"]
	var hurt: Dictionary = sim.find_adventurer("hal_dray").conditions[0]
	assert_true(hurt["hidden"], "he says it was a scratch")
	assert_eq(report["injuries"], [], "the debrief lists nothing")
	sim.assess("hal_dray")
	assert_true(sim.knowledge.knows_condition(hurt), "the assessment finds it")
	var file: Dictionary = sim.adventurer_view(sim.find_adventurer("hal_dray"))
	assert_true(file["held"])
	assert_eq(file["clear_day"], sim.calendar.day + int(hurt["heal_left"]) + 2, "two days after it heals")
	var nurse := _thole(sim)
	var trust := nurse.trust
	assert_true(sim.sign_fit("hal_dray")["ok"])
	H.force_margin(sim, "q2", ["hal_dray", "a2"], -10)
	var second := int(H.send(sim, "q2", ["hal_dray", "a2"])["party_id"])
	H.end_days_until(sim, sim.find_party(second).return_day)
	var hal_morale := sim.find_adventurer("hal_dray").morale
	var was := str(hurt["id"])
	var heal_left := int(hurt["heal_left"])
	sim.debrief(second)
	assert_lt(sim.find_adventurer("hal_dray").morale, hal_morale, "Hal takes it hard")
	assert_true(str(hurt["id"]) != was or int(hurt["heal_left"]) > heal_left, "the injury is worse")
	assert_eq(nurse.trust, trust - 10, "and her trust drops")
