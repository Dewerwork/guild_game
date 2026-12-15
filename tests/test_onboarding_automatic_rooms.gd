extends GutTest
## The tutorial week with the rooms running themselves (dispatch puzzle K8,
## brief 13.1): data/onboarding/automatic_rooms.json laid over the week,
## after segments.json when the day is in segments too. Sister Thole's
## lessons are a look at the Infirmary and the temple, training is done on
## the chit after the exam lesson, Mirabel's appraisal lesson does not load,
## none of them asks for a stamp, and with the switch off the week is as it
## was.

const O := preload("res://tests/onboarding_helpers.gd")
const SEGMENTS := {"calendar.segments": true, "calendar.slots_per_day": 3}
const ON := {"calendar.segments": true, "calendar.slots_per_day": 3, "rooms.automatic": true}
## The orders the switch retires, which no lesson may wait for.
const RETIRED: Array[String] = ["assess", "treat", "appraise", "send_to_room"]
## The lessons the overlay rewrites.
const REWRITTEN: Array[String] = ["d4_train", "d5_assess", "d5_treat"]

## The week, played once with both switches on by the clerk who follows the
## guide.
var _sim: Simulation


func before_all() -> void:
	_sim = O.tutorial(O.SEED, ON)
	O.play_to(_sim, 9)


func _record(sim: Simulation, lesson_id: String) -> Dictionary:
	for record: Dictionary in Lessons.records(sim.data):
		if str(record["id"]) == lesson_id:
			return record
	return {}


## Every action a condition waits for, however deep.
func _actions(condition: Variant, out: Array[String]) -> Array[String]:
	if condition is Dictionary:
		if str(condition.get("kind", "")) == "action":
			out.append(str(condition.get("arg", "")))
		_actions(condition.get("arg"), out)
	elif condition is Array:
		for part: Variant in condition:
			_actions(part, out)
	return out


# --- The week as laid over -------------------------------------------------------------


func test_the_overlay_is_laid_only_with_the_switch_on() -> void:
	var off := O.tutorial(O.SEED, SEGMENTS)
	var on := O.tutorial(O.SEED, ON)
	assert_false((off.data.onboarding["automatic_rooms"] as Dictionary).is_empty(), "automatic_rooms.json is read either way")
	assert_false(_record(off, "d4_appraise").is_empty(), "with the switch off the appraisal lesson loads")
	assert_eq(str(_record(off, "d4_train")["done_when"]["arg"]), "send_to_room")
	assert_true(_record(on, "d4_appraise").is_empty(), "Mirabel's lesson is retired")
	var train := _record(on, "d4_train")
	assert_eq(str(train["done_when"]["arg"]), "train")
	assert_has(train["after"], "d4_mark", "training comes after the exam lesson")
	assert_eq(str(train["guide"]), "outgoing_clerk", "a field it leaves alone is kept")
	var candles := _record(on, "d1_candles")
	assert_string_contains(str(candles["say"]["default"]), "three parts", "segments.json is laid first")


func test_without_the_day_in_segments_it_is_laid_over_the_week_as_written() -> void:
	var sim := O.tutorial(O.SEED, {"rooms.automatic": true})
	assert_true(_record(sim, "d4_appraise").is_empty())
	assert_has(_actions(_record(sim, "d5_treat")["done_when"], [] as Array[String]), "temple_heal")
	assert_string_contains(str(_record(sim, "d1_candles")["say"]["default"]), "eight a day", "the candle week's own words")
	assert_eq(Onboarding.validate(O.data({"rooms.automatic": true})), [] as Array[String])


func test_no_lesson_waits_for_an_order_the_switch_retires() -> void:
	for record: Dictionary in Lessons.records(_sim.data):
		var waits: Array[String] = []
		_actions(record.get("done_when", {}), waits)
		for step: Variant in record.get("steps", []):
			_actions((step as Dictionary).get("done_when", {}), waits)
		for action: String in waits:
			assert_does_not_have(RETIRED, action, str(record["id"]))
	for lesson_id: String in REWRITTEN:
		assert_eq(int(_record(_sim, lesson_id).get("stamps", 0)), 0, "%s asks for no stamp" % lesson_id)


func test_the_overlay_is_checked() -> void:
	assert_eq(Onboarding.validate(O.data(ON)), [] as Array[String])
	var broken := O.data(ON)
	broken.onboarding = broken.onboarding.duplicate()
	broken.onboarding.erase(Onboarding.OVERLAID)
	broken.onboarding["automatic_rooms"] = {"start": {"nowhere": 1},
		"lessons": {"d9_none": {}, "d5_treat": {"done_when": {"kind": "no_such_thing"}}}, "files": {}}
	var problems := "\n".join(PackedStringArray(Onboarding.validate(broken)))
	assert_string_contains(problems, "onboarding/automatic_rooms.json may change only start, quests, lessons, not files")
	assert_string_contains(problems, "onboarding/automatic_rooms.json changes start.json's nowhere")
	assert_string_contains(problems, "onboarding/automatic_rooms.json changes the lesson d9_none")
	assert_string_contains(problems, "With the rooms running themselves: ")
	assert_string_contains(problems, "no_such_thing")


# --- The week played ---------------------------------------------------------------------


func test_the_week_is_played_through_with_every_essential_lesson_done() -> void:
	var ob := O.ob(_sim)
	assert_false(ob.active)
	assert_eq(O.dead(_sim), 0)
	assert_false(ob.lesson_state.has("d4_appraise"), "a retired lesson never begins")
	for record: Dictionary in Lessons.records(_sim.data):
		var state := Lessons.state_of(ob, str(record["id"]))
		assert_has([Lessons.DONE, Lessons.SKIPPED], state, str(record["id"]))
		if bool(record.get("essential", false)):
			assert_eq(state, Lessons.DONE, "%s (essential)" % record["id"])
	for lesson_id: String in REWRITTEN:
		assert_eq(Lessons.state_of(ob, lesson_id), Lessons.DONE, lesson_id)


func test_the_temple_is_offered_and_nobody_is_ordered_assessed_or_treated() -> void:
	var ob := O.ob(_sim)
	var hurt := ob.role("hurt_of_party_b")
	assert_not_null(hurt)
	# The clerk who follows the guide sends for the temple when the desk can
	# pay; the lesson is done by looking at the card in her book either way.
	var temple := ob.count_acts("temple_heal", true, hurt.id)
	var looked := ob.seen.any(func(entry: Dictionary) -> bool: return str(entry["what"]) == "order_book")
	assert_true(temple > 0 or looked, "the temple sent for, or her book looked at")
	assert_eq(ob.count_acts("assess", true), 0, "nobody was sent in to be assessed")
	assert_eq(ob.count_acts("treat", true), 0, "nor ordered treated")


func test_with_the_desk_short_of_the_fee_her_book_is_enough() -> void:
	var sim := O.tutorial(O.SEED, ON)
	var clerk := O.play_to(sim, 5)
	# Far short: the day's fees cannot make it up.
	sim.money.spend(sim.money.desk_budget + 1000)
	clerk.play_until_bell(sim)
	var ob := O.ob(sim)
	assert_eq(ob.count_acts("temple_heal", true), 0, "no fee, no temple")
	assert_eq(Lessons.state_of(ob, "d5_treat"), Lessons.DONE, "the card was looked at")


func test_someone_trains_a_skill_and_not_the_exam_candidate() -> void:
	var ob := O.ob(_sim)
	var trained := ob.acts.filter(func(act: Dictionary) -> bool: return act["action"] == "train")
	assert_gt(trained.size(), 0)
	var candidate := ob.role("day1_applicant")
	for act: Dictionary in trained:
		assert_eq(int(act["day"]), 4)
		assert_ne(str(act["args"][0]), candidate.id if candidate != null else "", "the exam's candidate is not sent away")
	assert_eq(Lessons.state_of(ob, "d4_mark"), Lessons.DONE, "and the exam was run")
	assert_eq(ob.count_acts("send_to_room", true), 0)


func test_in_each_mode_the_week_is_played_through() -> void:
	for mode: String in ["essentials", "none"]:
		var sim := O.tutorial(O.SEED, ON)
		O.play_to(sim, 9, mode)
		assert_false(O.ob(sim).active, mode)
		assert_eq(O.dead(sim), 0, mode)
