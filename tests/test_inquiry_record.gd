extends GutTest
## The inquiry record (5.6): decisions an inquiry may one day read. Later
## stages add their kinds here.

const H := preload("res://tests/helpers.gd")
const C := preload("res://tests/test_conditions.gd")


func test_signing_someone_fit_over_her_advice_is_recorded() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D")], {"requests.follow_base": 100})
	C.give(sim, "a1", "cracked_ribs")
	sim.assess("a1")
	sim.sign_fit("a1")
	assert_eq(sim.inquiry_record.size(), 1)
	var entry: Dictionary = sim.inquiry_record[0]
	assert_eq(entry["kind"], "overrule")
	assert_eq(entry["day"], sim.calendar.day)
	assert_eq(entry["who"], ["a1"])
	assert_string_contains(entry["detail"], "cracked ribs (torso)")


func test_the_record_is_kept_and_replayed_but_never_shown() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D")], {"requests.follow_base": 100})
	C.give(sim, "a1", "cracked_ribs")
	sim.assess("a1")
	sim.sign_fit("a1")
	assert_eq((sim.snapshot()["inquiry_record"] as Array).size(), 1)
	assert_eq((sim.debug_view()["inquiry_record"] as Array).size(), 1)
	assert_false(sim.view().has("inquiry_record"))
	assert_false(JSON.stringify(sim.view()).contains("over Sister Thole's advice, with"))
