extends GutTest
## The line bank: which line is said, the 7-day rule, placeholders, and the
## checks that keep every line sayable.

const H := preload("res://tests/helpers.gd")


func _bank(generic: Array, sheet_lines: Array = []) -> LineBank:
	var data := H.custom_data([H.quest("q1")], [H.adventurer("a1", "Fighter", "D", {"lines": sheet_lines})], {},
		{"lines_generic": {"lines": generic}})
	return LineBank.new(data)


func _line(id: String, when: Array = [], text: Array = ["Words."], extra: Dictionary = {}) -> Dictionary:
	var out := {"id": id, "kind": "answer", "topic": "keeping", "when": when, "text": text}
	out.merge(extra, true)
	return out


func _choose(bank: LineBank, facts: Dictionary, heard: Dictionary = {}, day: int = 10, approach: String = "warm") -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var empty: Array[Dictionary] = []
	return bank.choose({"speaker": "a1", "kind": "answer", "topic": "keeping", "approach": approach, "facts": facts},
		empty, heard, day, 7, rng)


func test_the_most_specific_line_that_fits_wins() -> void:
	var bank := _bank([
		_line("plain"),
		_line("low", [{"morale_band": "low"}]),
		_line("low_hurt", [{"morale_band": "low"}, {"condition": "hurt"}]),
	])
	assert_eq(_choose(bank, {"morale_band": "low", "condition": "hurt"})["line"]["id"], "low_hurt")
	assert_eq(_choose(bank, {"morale_band": "low", "condition": "healthy"})["line"]["id"], "low")
	assert_eq(_choose(bank, {"morale_band": "high", "condition": "healthy"})["line"]["id"], "plain")


func test_their_own_line_and_a_named_approach_count_for_more() -> void:
	var bank := _bank([_line("generic", [{"morale_band": "low"}])], [_line("own")])
	assert_eq(_choose(bank, {"morale_band": "low"})["line"]["id"], "own", "own (2) beats one condition (1)")
	bank = _bank([_line("any"), _line("warm", [], ["Warm words."], {"approach": ["warm"]})])
	assert_eq(_choose(bank, {})["line"]["id"], "warm")
	assert_eq(_choose(bank, {}, {}, 10, "pressing")["line"]["id"], "any", "a line for warmth is not said to pressing")


func test_ties_go_to_the_line_heard_longest_ago() -> void:
	var bank := _bank([_line("first"), _line("second")])
	assert_eq(_choose(bank, {}, {"first#0": 1, "second#0": 2}, 20)["line"]["id"], "first")
	assert_eq(_choose(bank, {}, {"first#0": 3, "second#0": 2}, 20)["line"]["id"], "second")


func test_a_line_is_not_heard_twice_within_seven_days() -> void:
	var bank := _bank([_line("only", [], ["One.", "Two."])])
	var picked := _choose(bank, {}, {"only#0": 5}, 8)
	assert_eq(picked["text"], "Two.", "the variant heard on day 5 is dropped until day 12")
	picked = _choose(bank, {}, {"only#0": 5, "only#1": 6}, 8)
	assert_eq(picked["text"], "One.", "with every variant heard, the one heard longest ago")
	picked = _choose(bank, {}, {"only#0": 5, "only#1": 6}, 12)
	assert_eq(picked["text"], "One.", "free again after seven days")


func test_in_a_chat_their_own_lines_wait_a_week_and_a_fallback_fills_in() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D", {"voice": {"keeping": ["Grand.", "Fine."]}})])
	var said: Array[String] = []
	for day: int in range(4):
		sim.talk("a1")
		said.append(str(sim.ask("adventurer:a1", "keeping", "warm")["conversation"]["transcript"][-1]["text"]))
		sim.end_day()
	assert_true(["Grand.", "Fine."].has(said[0]) and ["Grand.", "Fine."].has(said[1]))
	assert_ne(said[0], said[1], "the other variant the next day")
	assert_false(["Grand.", "Fine."].has(said[2]), "both heard this week, so the fallback: %s" % said[2])
	assert_eq(said[3], said[0], "with everything heard this week, the line heard longest ago")


func test_placeholders_fill_with_a_neutral_word_when_missing() -> void:
	assert_eq(LineBank.fill("{person} took a blow at {quest}.", {"person": "Tamsin", "quest": "The Fold"}),
		"Tamsin took a blow at The Fold.")
	assert_eq(LineBank.fill("{tag} work suits me.", {"tag": "heavy combat"}), "Heavy combat work suits me.", "a capital to start")
	assert_eq(LineBank.fill("I was with {person}.", {}), "I was with someone.")
	assert_eq(LineBank.fill("({name} sighs.)", {"name": "bram"}), "(Bram sighs.)")


func test_the_voice_already_on_a_sheet_is_read_as_lines() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D", {
		"voice": {"keeping": ["Grand."], "keeping_low": ["Not great."], "ask_work": ["Anything with goats."]},
		"seeks": ["beasts"]})])
	sim.talk("a1")
	assert_eq(str(sim.ask("adventurer:a1", "keeping", "warm")["conversation"]["transcript"][-1]["text"]), "Grand.")
	sim.find_adventurer("a1").morale = 10
	assert_eq(str(sim.ask("adventurer:a1", "keeping", "warm")["conversation"]["transcript"][-1]["text"]), "Not great.")
	var work: Array = sim.ask("adventurer:a1", "work", "warm")["conversation"]["transcript"]
	assert_has(work.map(func(l: Dictionary) -> String: return str(l["text"])), "Anything with goats.")


func test_the_generic_lines_cover_everything_the_simulation_can_ask_for() -> void:
	var data := H.content_data()
	assert_eq_deep(LineBank.new(data).validate(data), [])
	var thinned: Dictionary = data.lines_generic.duplicate(true)
	thinned["lines"] = (thinned["lines"] as Array).filter(func(l: Dictionary) -> bool: return not (l["kind"] == "opener" and JSON.stringify(l["when"]).contains("rose_a_rank")))
	data.lines_generic = thinned
	var problems := LineBank.new(data).validate(data)
	assert_true(problems.any(func(p: String) -> bool: return p.contains("opener") and p.contains("rose_a_rank")), str(problems))


func test_validation_catches_lines_that_cannot_work() -> void:
	var data := H.content_data()
	var bad := [
		_line("unknown_condition", [{"phase_of_moon": "full"}]),
		_line("contradiction", [{"valence_at_least": 20}, {"valence_at_most": -20}]),
		_line("unknown_placeholder", [], ["Hello {mood}."]),
		_line("italic", [], ["[i]Lies.[/i]"]),
		{"id": "bad_kind", "kind": "whisper", "text": ["Psst."]},
		{"id": "bad_topic", "kind": "answer", "topic": "weather", "text": ["Rain."]},
		_line("bad_approach", [], ["Hm."], {"approach": ["sly"]}),
	]
	var lines: Array = (data.lines_generic["lines"] as Array).duplicate(true)
	lines.append_array(bad)
	data.lines_generic = {"lines": lines}
	var problems := LineBank.new(data).validate(data)
	for id: String in ["unknown_condition", "contradiction", "unknown_placeholder", "italic", "bad_kind", "bad_topic", "bad_approach"]:
		assert_true(problems.any(func(p: String) -> bool: return p.contains(id)), "%s is caught: %s" % [id, problems])


## Everything drafted before 3 December was approved then; the town's new
## lines wait for review as drafts (town-build-brief, section 19).
func test_drafts_are_counted_not_failed() -> void:
	var data := H.content_data()
	var drafted := LineBank.new(data).draft_count()
	var lines: Array = (data.lines_generic["lines"] as Array).duplicate(true)
	assert_false(bool((lines[0] as Dictionary).get("draft", false)), "approved on 3 December")
	(lines[0] as Dictionary)["draft"] = true
	data.lines_generic = {"lines": lines}
	var bank := LineBank.new(data)
	assert_eq(bank.draft_count(), drafted + 1, "a line drafted again is counted")
	assert_eq_deep(bank.validate(data), [])


func test_over_a_random_campaign_nothing_is_heard_again_within_a_week() -> void:
	var LineReport := load("res://tools/line_report.gd")
	var RandomPlayer := load("res://tools/random_player.gd")
	var sim := Simulation.new(H.content_data({"calendar.months_in_campaign": 2}), 42)
	RandomPlayer.new(42).play_campaign(sim)
	assert_gt(sim.line_log.size(), 30, "plenty was said")
	var too_soon: Array = LineReport.repeats(sim.line_log, 7, false)
	assert_eq(too_soon, [], "only when every line that fitted had been heard that week")
