extends GutTest
## Hiding injuries: what the holder knows, what they keep quiet, and what the
## clerk's file shows. No view may show a condition the clerk does not know of.

const H := preload("res://tests/helpers.gd")
const C := preload("res://tests/test_conditions.gd")

const ON := {"conditions.named": 1, "conditions.hiding": 1, "requests.follow_base": 100}
## Brave and ambitious: hides what does not hurt too much.
const BOLD := {"temperament": {"courage": 85, "ambition": 85}}
## Careful and modest: owns up to everything.
const MEEK := {"temperament": {"courage": 30, "ambition": 20}}


func _sim(fields: Dictionary = {}, overrides: Dictionary = {}, sheet: Dictionary = BOLD, extras: Dictionary = {}) -> Simulation:
	var all := ON.duplicate()
	all.merge(overrides, true)
	return H.quiet_sim(fields, [H.adventurer("a1", "Fighter", "D", sheet)], all, extras)


## Sends a1 out on q1 to come home hurt (a Costly success), and returns the party id.
func _hurt_and_home(sim: Simulation) -> int:
	var party_id := H.post_and_dispatch(sim, ["a1"], 5)
	H.end_days_until(sim, sim.find_party(party_id).return_day)
	return party_id


func test_the_bold_hide_a_wound_and_the_meek_own_up_to_it() -> void:
	var bold := _sim({"visible_tags": ["heavy_combat"]})
	_hurt_and_home(bold)
	var hidden: Dictionary = bold.find_adventurer("a1").conditions[0]
	assert_true(hidden["aware"], "they know")
	assert_true(hidden["hidden"], "they keep it quiet")
	assert_false(bold.knowledge.knows_condition(hidden), "so the clerk does not know")
	var meek := _sim({"visible_tags": ["heavy_combat"]}, {}, MEEK)
	_hurt_and_home(meek)
	var owned: Dictionary = meek.find_adventurer("a1").conditions[0]
	assert_false(owned["hidden"])
	assert_true(meek.knowledge.knows_condition(owned))


func test_no_view_shows_a_hidden_condition() -> void:
	var sim := _sim({"visible_tags": ["heavy_combat"]})
	var party_id := _hurt_and_home(sim)
	var report: Dictionary = sim.debrief(party_id)["report"]
	var adventurer := sim.find_adventurer("a1")
	assert_eq(adventurer.condition, Adventurer.Condition.HURT, "the truth")
	var file: Dictionary = sim.adventurer_view(adventurer)
	assert_eq(file["condition"], "Healthy")
	assert_eq(file["conditions"], [] as Array[Dictionary])
	assert_eq(file["look"], "")
	assert_true(file["available"])
	assert_eq(file["history"][0]["condition"], "unhurt")
	assert_eq(report["injuries"], [], "the debrief lists only what was admitted")
	assert_false(JSON.stringify(sim.view()).contains(str(adventurer.conditions[0]["name"])), "nowhere in the view")
	assert_eq(sim.debug_view()["hidden_at_debrief"], 1)
	assert_eq(sim.week_summary(sim.calendar.week())["injuries"], 0, "the week counts what was admitted")


func test_an_admitted_wound_is_named_at_the_debrief() -> void:
	var sim := _sim({"visible_tags": ["heavy_combat"]}, {}, MEEK)
	var party_id := _hurt_and_home(sim)
	var report: Dictionary = sim.debrief(party_id)["report"]
	var cond: Dictionary = sim.find_adventurer("a1").conditions[0]
	assert_string_contains(report["text"], "came back with %s" % Conditions.label(cond).to_lower())
	assert_eq(sim.adventurer_view(sim.find_adventurer("a1"))["conditions"][0]["uid"], cond["uid"])


func test_what_bars_going_out_or_shows_plainly_cannot_be_hidden() -> void:
	var sim := _sim()
	var adventurer := sim.find_adventurer("a1")
	var broken_leg := C.give(sim, "a1", "broken_leg", false)
	var gut := C.give(sim, "a1", "gut_wound", false)
	var ribs := C.give(sim, "a1", "cracked_ribs", false)
	assert_false(Conditions.hides(adventurer, broken_leg, sim.tuning), "bars going out")
	assert_false(Conditions.hides(adventurer, gut, sim.tuning), "visible and serious")
	assert_true(Conditions.hides(adventurer, ribs, sim.tuning))


func test_nobody_hides_what_they_do_not_know_they_have() -> void:
	var sim := _sim()
	var cold := C.give(sim, "a1", "grave_cold", false)
	cold["aware"] = false
	assert_false(Conditions.hides(sim.find_adventurer("a1"), cold, sim.tuning))


func test_a_hurt_of_the_mind_is_hidden_by_those_who_mask_their_spirits() -> void:
	var sim := _sim({}, {}, {"masks_morale": true})
	var shaken := C.give(sim, "a1", "shaken", false)
	assert_true(Conditions.hides(sim.find_adventurer("a1"), shaken, sim.tuning))


func test_a_hidden_condition_that_worsens_past_hiding_becomes_known() -> void:
	var extras := {"conditions": C.conditions_with("cracked_ribs", {"untreated": {"after_days": 2, "chance_percent": 100, "becomes": "punctured_lung"}})}
	var sim := _sim({}, {}, BOLD, extras)
	var ribs := C.give(sim, "a1", "cracked_ribs", false)
	ribs["hidden"] = true
	H.end_days(sim, 2)
	assert_eq(ribs["id"], "punctured_lung")
	assert_true(sim.knowledge.knows_condition(ribs))
	assert_true(sim.day_log.any(func(line: String) -> bool: return line.contains("can no longer hide it")))
	assert_false(sim.adventurer_view(sim.find_adventurer("a1"))["available"])


func test_an_unknown_condition_that_bars_going_out_shows_as_a_refusal_at_the_desk() -> void:
	var sim := _sim()
	H.post(sim, "q1", "D")
	var leg := C.give(sim, "a1", "broken_leg", false)
	assert_true(sim.adventurer_view(sim.find_adventurer("a1"))["available"], "the form offers them")
	var slots := sim.calendar.slots_left
	var result := H.send(sim, "q1", ["a1"])
	assert_false(result["ok"])
	assert_eq(result["refused_by"], "a1")
	assert_eq(sim.calendar.slots_left, slots, "a refusal at the desk uses no slot")
	assert_true(sim.knowledge.knows_condition(leg), "and now the clerk knows")
	assert_false(sim.adventurer_view(sim.find_adventurer("a1"))["available"])
