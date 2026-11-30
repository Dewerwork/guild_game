extends GutTest
## Overheard talk: what the clerk can overhear, what reading it does, and
## that it is gone next day; and the exchange bank behind it.

const H := preload("res://tests/helpers.gd")


## Three at one table where two of them argue, from the second morning.
func _arguing_sim(overrides: Dictionary = {}) -> Simulation:
	var sim := H.quiet_sim({}, [
		H.adventurer("a", "Fighter", "D", {"temperament": {"sociability": 60}, "chemistry": {"b": -0.5, "c": 2}}),
		H.adventurer("b", "Cleric", "D", {"temperament": {"sociability": 60}, "chemistry": {"a": -0.5, "c": 2}}),
		H.adventurer("c", "Rogue", "D", {"temperament": {"sociability": 55}, "chemistry": {"a": 2, "b": 2}}),
	], overrides)
	sim.end_day()
	return sim


func _argument_index(sim: Simulation) -> int:
	for i: int in range(sim.hall_exchanges.size()):
		if sim.hall_exchanges[i]["interaction"] == "argument":
			return i
	return -1


func test_what_can_be_overheard_matches_what_the_hall_decided() -> void:
	var sim := _arguing_sim()
	var audible: Array = sim.view()["overheard"]
	assert_true(audible.size() >= 1 and audible.size() <= sim.tuning.get_int("hall.overheard_per_day"))
	assert_eq(int(audible[0]["index"]), _argument_index(sim), "the notable one first")
	assert_eq(int(audible[0]["table"]), 0)
	assert_false(audible[0]["read"])
	for row: Dictionary in audible:
		var exchange: Dictionary = sim.hall_exchanges[int(row["index"])]
		assert_true(exchange["audible"])
		assert_false((exchange["lines"] as Array).is_empty(), "its words were chosen in the morning")
		assert_eq(int(row["day"]), sim.calendar.day)
	for key: String in ["a", "b", "exchange_id", "lines"]:
		assert_false(audible[0].has(key), "the bubble gives away only the table")


func test_reading_an_exchange_tells_the_clerk_who_said_what() -> void:
	var sim := _arguing_sim()
	var index := _argument_index(sim)
	var result := sim.overhear(sim.calendar.day, index)
	assert_true(result["ok"])
	var view: Dictionary = result["conversation"]
	assert_eq(view["key"], "overheard:%d:%d" % [sim.calendar.day, index])
	assert_true(view["ended"])
	var transcript: Array = view["transcript"]
	assert_true(transcript.size() >= 1)
	assert_true(["Adventurer a", "Adventurer b"].has(transcript[0]["name"]))
	assert_true(transcript[0]["can_recall"])
	var overheard := sim.knowledge.entries.filter(func(e: Dictionary) -> bool: return e["how"] == "overheard")
	assert_eq(overheard.size(), 1)
	assert_eq_deep(overheard[0]["about"], ["a", "b"])
	assert_true(sim.knowledge.knows_event(int(sim.hall_exchanges[index]["event"])), "the argument is now known")
	assert_true(sim.view()["overheard"][0]["read"])
	assert_eq(sim.conversation_view(view["key"])["transcript"], transcript, "and can be read again")
	assert_true(sim.recall(view["key"], 0)["ok"])


func test_an_overheard_argument_makes_both_a_topic_and_offers_to_patch_it_up() -> void:
	var sim := _arguing_sim()
	sim.overhear(sim.calendar.day, _argument_index(sim))
	sim.talk("a")
	var ids: Array = sim.conversation_view("adventurer:a")["choices"].map(func(ch: Dictionary) -> String: return ch["id"])
	assert_has(ids, "person:b")
	assert_has(ids, "patch:b")
	sim.talk("b")
	ids = sim.conversation_view("adventurer:b")["choices"].map(func(ch: Dictionary) -> String: return ch["id"])
	assert_has(ids, "patch:a")
	sim.talk("c")
	ids = sim.conversation_view("adventurer:c")["choices"].map(func(ch: Dictionary) -> String: return ch["id"])
	assert_does_not_have(ids, "patch:a", "c had no part in it")


func test_unread_exchanges_are_gone_at_the_end_of_the_day() -> void:
	var sim := _arguing_sim()
	var day := sim.calendar.day
	var index := _argument_index(sim)
	sim.end_day()
	assert_false(sim.overhear(day, index)["ok"], "yesterday's talk is gone")
	assert_false(sim.overhear(sim.calendar.day, 99)["ok"])
	assert_eq(sim.knowledge.entries.filter(func(e: Dictionary) -> bool: return e["how"] == "overheard").size(), 0)


func test_a_replay_reads_the_same_words() -> void:
	var first := _arguing_sim()
	first.overhear(first.calendar.day, _argument_index(first))
	first.end_day()
	var replay := Simulation.new(first.data, first.rng_seed)
	for action: Dictionary in first.action_log:
		replay.apply_action(action)
	assert_eq(JSON.stringify(replay.snapshot()), JSON.stringify(first.snapshot()))
	assert_eq(JSON.stringify(replay.overheard), JSON.stringify(first.overheard))


func test_a_written_exchange_wins_over_a_generic_one_and_nothing_repeats_within_a_week() -> void:
	var a_sheet := H.adventurer("a", "Fighter", "D", {"exchanges": [
		{"id": "a_b.banter.ours", "interaction": "banter", "people": ["a", "b"],
		 "lines": [{"by": "a", "text": ["Ours."]}, {"by": "b", "text": ["Always."]}]}]})
	var data := H.custom_data([H.quest("q1")], [a_sheet, H.adventurer("b", "Cleric", "D"), H.adventurer("c", "Rogue", "D")])
	var bank := ExchangeBank.new(data)
	assert_eq_deep(bank.validate(), [])
	assert_true(bank.has_written("b", "a"))
	var sim := Simulation.new(data, 1)
	var a := sim.find_adventurer("a")
	var b := sim.find_adventurer("b")
	var c := sim.find_adventurer("c")
	var facts := {"liking_ab": 50, "liking_ba": 50, "liking_min": 50, "kind": "friends", "romance": "", "compatibility": 50,
		"feud": false, "grieving": false, "morale_band": "steady", "condition": "healthy"}
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	assert_eq(bank.choose("banter", a, b, facts, {}, 10, 7, rng)["exchange"]["id"], "a_b.banter.ours")
	assert_true(str(bank.choose("banter", a, c, facts, {}, 10, 7, rng)["exchange"]["id"]).begins_with("generic.banter."), "not for a and c")
	assert_true(str(bank.choose("banter", a, b, facts, {"a_b.banter.ours": 8}, 10, 7, rng)["exchange"]["id"]).begins_with("generic.banter."),
		"heard two days ago, so a generic one")
	assert_eq(bank.choose("banter", a, b, facts, {"a_b.banter.ours": 2}, 10, 7, rng)["exchange"]["id"], "a_b.banter.ours",
		"free again after a week")
	var said := bank.fill(bank.exchanges[bank.exchanges.size() - 1], a, b, rng)
	assert_eq(said[0]["text"], "Ours.")
	assert_eq(said[0]["name"], "Adventurer a")


func test_the_exchange_bank_is_checked() -> void:
	var data := H.content_data()
	assert_eq_deep(ExchangeBank.new(data).validate(), [])
	var thinned: Dictionary = data.lines_exchanges.duplicate(true)
	thinned["exchanges"] = (thinned["exchanges"] as Array).filter(func(e: Dictionary) -> bool: return not str(e["id"]).begins_with("generic.comfort.cold"))
	data.lines_exchanges = thinned
	var problems := ExchangeBank.new(data).validate()
	assert_true(problems.any(func(p: String) -> bool: return p.contains("comfort") and p.contains("cold")), str(problems))
	var bad := H.custom_data([H.quest("q1")], [H.adventurer("a", "Fighter", "D", {"exchanges": [
		{"id": "x", "interaction": "sulking", "when": [{"weather": "wet"}], "lines": [{"by": "c", "text": ["Hm. [i]no[/i]"]}]}]})])
	problems = ExchangeBank.new(bad).validate()
	for word: String in ["sulking", "weather", "by a or b", "italics"]:
		assert_true(problems.any(func(p: String) -> bool: return p.contains(word)), "%s: %s" % [word, problems])
