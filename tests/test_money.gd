extends GutTest
## Fees, commission, the desk budget, and what exams cost it.

const H := preload("res://tests/helpers.gd")


func test_client_payment_uses_the_tier_multiplier() -> void:
	var tuning := H.brief_tuning()
	assert_eq(Money.client_payment(200, Outcome.tier_by_id("triumph", tuning)), 250)
	assert_eq(Money.client_payment(200, Outcome.tier_by_id("clean_success", tuning)), 200)
	assert_eq(Money.client_payment(200, Outcome.tier_by_id("costly_success", tuning)), 150)
	assert_eq(Money.client_payment(90, Outcome.tier_by_id("costly_success", tuning)), 68, "67.5 rounds up")


func test_guild_fee_is_ten_percent_rounded_half_up() -> void:
	var tuning := H.brief_tuning()
	assert_eq(Money.guild_fee(400, tuning), 40)
	assert_eq(Money.guild_fee(125, tuning), 13, "12.5 rounds up")
	assert_eq(Money.guild_fee(74, tuning), 7, "7.4 rounds down")


func test_a_completed_quest_pays_the_desk_its_fee_and_the_player_a_flat_commission() -> void:
	var sim := H.single_quest_sim({"reward": 400}, [H.adventurer("a1", "Cleric", "D")])
	var party_id := H.post_and_dispatch(sim, ["a1"], 20)
	H.end_days_until(sim, sim.find_party(party_id).return_day)
	var report: Dictionary = sim.debrief(party_id)["report"]
	assert_eq(report["result"], "completed")
	assert_eq(report["payment"], 400)
	assert_eq(report["guild_fee"], 40)
	assert_eq(sim.money.desk_budget, 240, "fee goes into the desk budget")
	assert_eq(sim.money.purse, 5, "flat commission")
	assert_eq(sim.view()["completed_this_week"], 1)


func test_a_failed_quest_pays_nothing() -> void:
	var sim := H.single_quest_sim({}, [H.adventurer("a1", "Cleric", "D")])
	var party_id := H.post_and_dispatch(sim, ["a1"], -10)
	H.end_days_until(sim, sim.find_party(party_id).return_day)
	var report: Dictionary = sim.debrief(party_id)["report"]
	assert_eq(report["result"], "back_on_board")
	assert_eq(sim.money.desk_budget, 200)
	assert_eq(sim.money.purse, 0)
