extends GutTest
## The tutorial week with the day in three segments (dispatch puzzle K7,
## brief 12): data/onboarding/segments.json laid over the week; day 1 ends
## after two dispatches with a segment left; days 2 to 7 open with at least
## three dispatches on offer, as the segment guard counts them; the guard
## brings a job or someone to send, nothing else; the lessons' clock runs on
## the stamps pressed; and with the switch off the week is the candle week.

const O := preload("res://tests/onboarding_helpers.gd")
const SEGMENTS := {"calendar.segments": true, "calendar.slots_per_day": 3}
## Words the week may not say while only a dispatch burns a candle.
const CANDLE_WORDS: Array[String] = ["eight candles", "eight a day", "costs one candle", "costs a candle",
	"burns your first candle", "costs you a candle", "Spend your candles", "worth a candle", "debrief's candle"]

## The week, played once by the clerk who follows the guide and read by most
## tests: what was seen each morning and evening, and the dispatches each day.
var _sim: Simulation
var _mornings := {}
var _evenings := {}
var _sent := {}


func before_all() -> void:
	_sim = O.tutorial(O.SEED, SEGMENTS)
	var clerk := O.Clerk.new("full")
	var ob := O.ob(_sim)
	for day: int in range(1, 9):
		_mornings[day] = _look()
		var seen := ob.acts.size()
		if ob.active:
			clerk.play_until_bell(_sim)
		_sent[day] = ob.acts.slice(seen).filter(func(act: Dictionary) -> bool: return act["action"] == "dispatch") \
			.map(func(act: Dictionary) -> String: return str(act["args"][0]))
		_evenings[day] = _look()
		_sim.end_day()


func _look() -> Dictionary:
	var ob := O.ob(_sim)
	return {"slots_left": _sim.calendar.slots_left, "open_work": ob.open_work() if ob.active else -1,
		"board": _sim.board.duplicate(), "intake": _sim.intake.duplicate(), "active": ob.active,
		"guard": ob.guard_log.size(), "offered": str(Lessons.offered(ob).get("id", ""))}


## Every string in a record, however deep.
func _strings(value: Variant, out: Array[String]) -> Array[String]:
	if value is String:
		out.append(value)
	elif value is Dictionary:
		for key: Variant in value:
			_strings(value[key], out)
	elif value is Array:
		for item: Variant in value:
			_strings(item, out)
	return out


# --- The week as laid over -------------------------------------------------------------


func test_the_overlay_is_read_only_with_the_switch_on() -> void:
	var off := O.tutorial()
	var on := O.tutorial(O.SEED, SEGMENTS)
	assert_false(O.ob(off).content()["segments"].is_empty(), "segments.json is read either way")
	assert_eq(O.ob(off).content(), off.data.onboarding, "with the switch off the week is as written")
	assert_ne(O.ob(on).content(), on.data.onboarding)
	assert_eq(O.ob(off).start()["pinned"], ["ob_t01", "ob_t03"])
	assert_eq(O.ob(on).start()["pinned"], ["ob_t01"], "T3 waits for day 2")
	assert_eq(int(O.ob(on).block_of("ob_t03")["arrives_day"]), 2)
	assert_eq(str(O.ob(on).block_of("ob_t03")["arrives"]), "pinned", "a field left alone is kept")
	var candles := Lessons.records(off.data).filter(func(r: Dictionary) -> bool: return r["id"] == "d1_candles")[0] as Dictionary
	var parts := Lessons.records(on.data).filter(func(r: Dictionary) -> bool: return r["id"] == "d1_candles")[0] as Dictionary
	assert_string_contains(str(candles["say"]["default"]), "eight a day")
	assert_string_contains(str(parts["say"]["default"]), "three parts")
	assert_eq(parts["trigger"], candles["trigger"], "only the fields it gives change")
	var t3 := Lessons.records(on.data).filter(func(r: Dictionary) -> bool: return r["id"] == "d1_t3")[0] as Dictionary
	assert_eq(int(t3["day"]), 2, "and its lesson with it")


func test_no_lesson_or_note_speaks_of_candles_as_before() -> void:
	var content := Onboarding.content_of(O.data(SEGMENTS))
	var words: Array[String] = []
	_strings(content["lessons"], words)
	_strings(content["start"], words)
	for line: String in words:
		for candle: String in CANDLE_WORDS:
			assert_false(line.contains(candle), "%s: %s" % [candle, line])
	# The candle week still says them all.
	var written: Array[String] = []
	_strings(O.data().onboarding["lessons"], written)
	assert_true(written.any(func(line: String) -> bool: return line.contains("eight a day")))


func test_the_overlay_is_checked() -> void:
	var data := O.data(SEGMENTS)
	assert_eq(Onboarding.validate(data), [] as Array[String])
	var broken := O.data(SEGMENTS)
	broken.onboarding = broken.onboarding.duplicate()
	broken.onboarding.erase(Onboarding.OVERLAID)
	broken.onboarding["segments"] = {"start": {"nowhere": 1}, "quests": {"ob_t99": {}},
		"lessons": {"d9_none": {}, "d1_candles": {"trigger": {"kind": "no_such_thing"}}}, "files": {}}
	var problems := "\n".join(PackedStringArray(Onboarding.validate(broken)))
	assert_string_contains(problems, "may change only start, quests, lessons, not files")
	assert_string_contains(problems, "start.json's nowhere")
	assert_string_contains(problems, "the quest ob_t99")
	assert_string_contains(problems, "the lesson d9_none")
	assert_string_contains(problems, "With the day in segments: ")
	assert_string_contains(problems, "no_such_thing")


# --- The week played ---------------------------------------------------------------------


func test_day_one_ends_after_two_dispatches_with_a_segment_left() -> void:
	assert_eq(_sent[1], ["ob_t01", "ob_t02"])
	assert_does_not_have(_mornings[1]["board"], "ob_t03")
	assert_has(_mornings[2]["board"], "ob_t03", "T3 is pinned on the morning of day 2")
	assert_eq(int(_evenings[1]["slots_left"]), 1, "a segment left")
	assert_eq(int(_evenings[1]["open_work"]), 0, "and nobody more to send")
	assert_eq(int(_evenings[1]["guard"]), 0, "no fallback on day 1")
	assert_eq(Lessons.state_of(O.ob(_sim), "d1_end_early"), Lessons.DONE)


func test_days_two_to_seven_open_with_at_least_three_dispatches_on_offer() -> void:
	for day: int in range(2, 8):
		assert_gte(int(_mornings[day]["open_work"]), 3, "day %d" % day)
		assert_gte(int(_mornings[day]["open_work"]), int(_mornings[day]["slots_left"]), "day %d: one for each segment" % day)
	var sent := 0
	for day: int in range(1, 8):
		sent += (_sent[day] as Array).size()
		assert_lte((_sent[day] as Array).size(), 3, "day %d: three segments, three dispatches at most" % day)
	assert_gte(sent, 12, "jobs went out all through the week")


func test_the_guard_brings_only_a_job_or_someone_to_send() -> void:
	var ob := O.ob(_sim)
	var brings := {}
	for record: Dictionary in ob.content()["fallbacks"]:
		brings[str(record["id"])] = str(record["brings"])
	assert_gt(ob.guard_log.size(), 0, "the guard had something to do")
	for entry: Dictionary in ob.guard_log:
		assert_has(["client", "applicant"], brings[str(entry["id"])], str(entry))
		assert_true(entry["came"], str(entry))
		assert_between(int(entry["day"]), 2, 7)


func test_the_week_ends_as_before() -> void:
	var ob := O.ob(_sim)
	assert_true(_mornings[7]["active"])
	assert_false(_mornings[8]["active"])
	assert_eq(str(_evenings[7]["offered"]), "d7_leave", "she leaves when the last candle of day 7 burns")
	assert_eq(Lessons.state_of(ob, "d7_leave"), Lessons.DONE)
	assert_eq(O.dead(_sim), 0)
	for record: Dictionary in Lessons.records(_sim.data):
		var state := Lessons.state_of(ob, str(record["id"]))
		assert_has([Lessons.DONE, Lessons.SKIPPED], state, str(record["id"]))
		if bool(record.get("essential", false)):
			assert_eq(state, Lessons.DONE, "%s (essential)" % record["id"])


func test_in_each_mode_the_week_is_played_through() -> void:
	for mode: String in ["essentials", "none"]:
		var sim := O.tutorial(O.SEED, SEGMENTS)
		O.play_to(sim, 9, mode)
		assert_false(O.ob(sim).active, mode)
		assert_eq(O.dead(sim), 0, mode)


# --- The clock and the guard's rules --------------------------------------------------------


func test_the_lessons_clock_runs_on_the_stamps_pressed() -> void:
	var sim := O.tutorial(O.SEED, SEGMENTS)
	var ob := O.ob(sim)
	assert_eq(Lessons.tick(ob), 0)
	O.play_to(sim, 2)
	assert_eq(Lessons.tick(ob), ob.stamps, "every stamp moves it on, free or not")
	assert_gt(ob.stamps, 2, "more stamps than segments were pressed on day 1")
	assert_eq(ob.stamps_pressed_today(), 0, "none yet today")
	assert_false(Lessons.holds(ob, {"kind": "slots_spent", "arg": 1}))
	ob.stamped()
	assert_eq(ob.stamps_pressed_today(), 1)
	assert_true(Lessons.holds(ob, {"kind": "slots_spent", "arg": 1}), "the day moves on by the stamps pressed")
	assert_eq(sim.calendar.slots_left, 3, "a stamp counted is no segment spent")


func test_with_no_segment_left_only_a_dispatch_finds_the_pad_dry() -> void:
	var sim := O.tutorial(O.SEED, SEGMENTS)
	var ob := O.ob(sim)
	sim.calendar.slots_left = 0
	assert_true(Lessons._out_of_ink(ob, ["dispatch_form"]))
	assert_true(Lessons._out_of_ink(ob, ["press:seal:Stamp"]))
	for key: String in ["posting_form", "sign_up_form", "press:seal:SendSeal", "press:seal:OrderExam"]:
		assert_false(Lessons._out_of_ink(ob, [key]), key)
	var off := O.tutorial()
	off.calendar.slots_left = 0
	assert_true(Lessons._out_of_ink(O.ob(off), ["posting_form"]), "with candles, every stamp needs one")


func test_a_job_comes_for_someone_spare_and_an_applicant_when_nobody_is() -> void:
	var sim := O.tutorial(O.SEED, SEGMENTS)
	O.play_to(sim, 2)
	var ob := O.ob(sim)
	var client := {"id": "c", "brings": "client", "quest": "ob_fb_q01"}
	var applicant := {"id": "a", "brings": "applicant"}
	for kind: String in ["trader", "request"]:
		assert_false(ob._fallback_ready({"id": kind, "brings": kind, "who": "veteran_at_home"}), "no %s" % kind)
	if ob.spare_hands() > 0:
		assert_true(ob._fallback_ready(client))
		assert_false(ob._fallback_ready(applicant))
	for adventurer: Adventurer in sim.adventurers:
		adventurer.resting = adventurer.on_roster
	assert_lte(ob.spare_hands(), 0, "with everyone resting nobody is spare")
	assert_false(ob._fallback_ready(client), "a job nobody could take does not come")
	assert_eq(ob._fallback_ready(applicant), ob._next_applicant() != null, "someone to send does")


func test_with_the_switch_off_the_guard_counts_every_stamp_as_before() -> void:
	var sim := O.tutorial()
	O.play_to(sim, 2)
	var ob := O.ob(sim)
	assert_eq(Lessons.tick(ob), sim.calendar.slots_per_day - sim.calendar.slots_left + sim.calendar.slots_per_day,
		"the candle clock")
	assert_eq(ob._fallback_ready({"id": "a", "brings": "applicant"}), ob._next_applicant() != null,
		"an applicant may come whoever is spare")


func test_the_listening_lesson_waits_for_talk_at_a_table() -> void:
	var sim := O.tutorial(O.SEED, SEGMENTS)
	var ob := O.ob(sim)
	var record: Dictionary = Lessons.records(sim.data).filter(func(each: Dictionary) -> bool:
		return str(each["id"]) == "d3_overheard")[0]
	assert_eq(str(record["trigger"]["kind"]), "talk_to_hear")
	var talk := {"kind": "talk_to_hear"}
	sim.hall_exchanges.assign([{"audible": false}, {"audible": true, "read": true}])
	assert_false(Lessons.holds(ob, talk), "nothing at a table is left to hear")
	sim.hall_exchanges.append({"audible": true, "read": false})
	assert_true(Lessons.holds(ob, talk))
