extends GutTest
## The debrief sheet, like every view, shows only what the clerk knows: a hurt
## someone keeps quiet stays off it.

const H := preload("res://tests/helpers.gd")
const C := preload("res://tests/test_conditions.gd")


func test_a_hurt_kept_quiet_stays_off_the_debrief_sheet() -> void:
	var sim := H.quiet_sim({"visible_tags": ["beasts"]}, [H.adventurer("a1", "Fighter", "D")], {})
	var party_id := H.post_and_dispatch(sim, ["a1"], 20)
	H.end_days_until(sim, sim.find_party(party_id).return_day)
	assert_true(sim.debrief(party_id)["ok"])
	var adventurer := sim.find_adventurer("a1")
	assert_eq(adventurer.known_condition_name(sim.knowledge), "Healthy", "back from a clean job, as far as the clerk knows")
	C.give(sim, "a1", "hurt", false)
	assert_eq(adventurer.condition_name(), "Hurt", "the truth")
	var sheet: Dictionary = sim.conversation_view(Simulation.debrief_key(party_id))["sheet"]
	var row: Dictionary = (sheet["members"] as Array)[0]
	assert_eq(row["condition"], "Healthy", "only what the clerk knows")
