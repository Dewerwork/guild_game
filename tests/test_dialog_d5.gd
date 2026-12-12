extends GutTest
## Dialog stage D5 (docs/design/dialog-direction-2026-12-04.md, section 5,
## stage 5, and 3.4 and 3.5; David's decisions 1 and 2): long gaps, plain
## filler, the hall. Someone's own lines, and stance and link lines, once
## heard are spent for a season, then two; asked again with nothing new
## since, they say something plain and the question drops off the sheet
## until something new comes in; the generic hall scenes give way to
## glimpses, and a pair's own scene gets first call while it is not spent.
## Behind dialog.long_gaps and dialog.glimpses, off in the tests' tuning, on
## in the game's.

const H := preload("res://tests/helpers.gd")
const ON := {"dialog.leads": true, "dialog.follow_ups": true, "dialog.one_answer": true, "dialog.asides_on_change": true,
	"dialog.long_gaps": true}
const HALL := {"dialog.glimpses": true, "dialog.long_gaps": true, "dialog.fragments": true}


func _named(id: String, name: String, fields: Dictionary = {}) -> Dictionary:
	var out := {"name": name}
	out.merge(fields, true)
	return H.adventurer(id, "Fighter", "D", out)


## Mira and Tomas back from a job, debriefed; Cass at home.
func _back_from_a_job(overrides: Dictionary = ON, mira: Dictionary = {}) -> Simulation:
	var sim := H.quiet_sim({}, [_named("a1", "Mira Hale", mira), _named("a2", "Tomas Reed"), _named("a3", "Cass Wren")],
		overrides)
	H.post(sim, "q1", "D", 2)
	H.force_margin(sim, "q1", ["a1", "a2"], 20)
	var party_id := int(H.send(sim, "q1", ["a1", "a2"])["party_id"])
	H.end_days_until(sim, sim.find_party(party_id).return_day)
	sim.debrief(party_id)
	return sim


func _ids(sim: Simulation, id: String) -> Array:
	return (sim.conversation_view(Simulation.chat_key(id))["choices"] as Array).map(
		func(choice: Dictionary) -> String: return str(choice["id"]))


func _ask(sim: Simulation, topic: String) -> String:
	var key := Simulation.chat_key("a1")
	assert_true(sim.ask(key, topic, "warm")["ok"], "%s can be asked" % topic)
	var said: Array = sim.conversation_view(key)["transcript"]
	return str(said[said.size() - 1]["text"])


func _last_line(sim: Simulation) -> Dictionary:
	var id := str(sim.line_log[sim.line_log.size() - 1]["line"])
	for line: Dictionary in sim.line_bank.lines:
		if line["id"] == id:
			return line
	return {"id": id}


func _returned(sim: Simulation) -> int:
	return int(sim.events.with("a1", "quest_returned")[0]["id"])


func _bank_line(id: String, speaker: String, kind: String = "answer", topic: String = "keeping", when: Array = []) -> Dictionary:
	return {"id": id, "speaker": speaker, "kind": kind, "topic": topic, "approach": [], "when": when,
		"text": ["%s said." % id], "aside": "", "draft": false, "repeatable": false, "source": "sheet"}


## A bank of the given lines alone, and who is asking.
func _choose(lines: Array[Dictionary], heard: Dictionary, times: Dictionary, day: int, spent_on: bool = true) -> String:
	var bank := LineBank.new()
	for line: Dictionary in lines:
		bank.lines.append(line)
		var key := "%s|%s" % [line["kind"], line["topic"]]
		if not bank._by_key.has(key):
			bank._by_key[key] = []
		(bank._by_key[key] as Array).append(bank.lines.size() - 1)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var spent := {"times": times, "start": 84, "most": 168} if spent_on else {}
	var query := {"speaker": "a1", "kind": str(lines[0]["kind"]), "topic": str(lines[0]["topic"]), "approach": "",
		"facts": {"condition": "healthy", "morale_band": "steady"}, "need_condition": false}
	var none: Array[Dictionary] = []
	var picked := bank.choose(query, none, heard, day, 7, rng, spent)
	var forced := str((picked.get("trace", {}) as Dictionary).get("note", "")).begins_with("every line heard")
	return ("forced " if forced else "") + str(picked["line"]["id"])


# --- Spent for a long gap --------------------------------------------------------------


func test_the_gap_starts_at_a_season_and_doubles_to_two() -> void:
	assert_eq(SpentLines.gap(84, 168, 1), 84)
	assert_eq(SpentLines.gap(84, 168, 2), 168)
	assert_eq(SpentLines.gap(84, 168, 3), 168, "never more than two seasons")
	var sim := H.quiet_sim({}, [_named("a1", "Mira Hale")], ON)
	assert_eq(sim.tuning.get_int("talk.spent_days"), 84)
	assert_eq(sim.tuning.get_int("talk.spent_max_days"), 168)


func test_their_own_line_once_heard_is_spent_for_a_season_then_two() -> void:
	var own := _bank_line("own", "a1")
	var shared := _bank_line("shared", "")
	var lines: Array[Dictionary] = [own, shared]
	# Heard once on day 10: spent until day 94, then back.
	assert_eq(_choose(lines, {"own#0": 10, "shared#0": 90}, {"own#0": 1}, 93), "forced shared", "spent for a season")
	assert_eq(_choose(lines, {"own#0": 10, "shared#0": 90}, {"own#0": 1}, 94), "own", "back after a season")
	# Heard twice: spent for two seasons.
	assert_eq(_choose(lines, {"own#0": 10, "shared#0": 170}, {"own#0": 2}, 177), "shared", "the shared line, a week on")
	assert_eq(_choose(lines, {"own#0": 10, "shared#0": 177}, {"own#0": 2}, 178), "own", "back after two seasons")


func test_shared_lines_and_greetings_keep_the_short_gap() -> void:
	var lines: Array[Dictionary] = [_bank_line("shared", "")]
	assert_eq(_choose(lines, {"shared#0": 10}, {"shared#0": 5}, 17), "shared", "a shared line is back in a week")
	# With everything heard lately, the one said again is a shared line, not
	# one of theirs still spent.
	var both: Array[Dictionary] = [_bank_line("own", "a1"), _bank_line("shared", "")]
	assert_eq(_choose(both, {"own#0": 10, "shared#0": 90}, {"own#0": 1}, 93), "forced shared")
	var greeting := _bank_line("hello", "a1", "greeting", "")
	assert_eq(_choose([greeting] as Array[Dictionary], {"hello#0": 10}, {"hello#0": 3}, 17), "hello",
		"their own greeting too")
	var marked := _bank_line("marked", "a1")
	marked["repeatable"] = true
	assert_eq(_choose([marked] as Array[Dictionary], {"marked#0": 10}, {"marked#0": 3}, 17), "marked",
		"and a line marked repeatable")


func test_a_stance_line_is_spent_for_long_in_anyones_mouth() -> void:
	var stance := _bank_line("stance.worry", "", "stance", "worry")
	var other := _bank_line("stance.worry.2", "", "stance", "worry")
	var lines: Array[Dictionary] = [stance, other]
	assert_eq(_choose(lines, {"stance.worry#0": 10, "stance.worry.2#0": 20}, {"stance.worry#0": 1, "stance.worry.2#0": 1}, 50),
		"forced stance.worry", "both spent a month on")
	assert_true(SpentLines.long_gap(stance))
	assert_false(SpentLines.long_gap(_bank_line("fact", "", "fact", "")), "a fact sentence is plain and said again")


func test_a_line_of_theirs_never_heard_beats_one_that_has_come_back() -> void:
	# The one come back names more conditions, and still loses.
	var back := _bank_line("back", "a1", "answer", "keeping", [{"condition": "healthy"}])
	var fresh := _bank_line("fresh", "a1")
	var lines: Array[Dictionary] = [back, fresh]
	assert_eq(_choose(lines, {"back#0": 10}, {"back#0": 1}, 300), "fresh")
	assert_eq(_choose(lines, {"back#0": 10}, {"back#0": 1}, 300, false), "back", "without long gaps, the closer fit")


func test_with_long_gaps_off_their_own_lines_come_back_in_a_week() -> void:
	var lines: Array[Dictionary] = [_bank_line("own", "a1")]
	assert_eq(_choose(lines, {"own#0": 10}, {"own#0": 1}, 17, false), "own")
	var sim := _back_from_a_job({"dialog.leads": true, "dialog.one_answer": true})
	sim.talk("a1")
	_ask(sim, "quest:q1")
	_ask(sim, "quest:q1")
	assert_ne(str(_last_line(sim)["kind"]), "plain", "asked again, they answer again")
	assert_true(_ids(sim, "a1").has("quest:q1"), "and the job stays on the sheet")
	assert_eq(sim.knowledge.dry, {})


func test_what_the_clerk_hears_is_counted_for_the_gap() -> void:
	var sim := _back_from_a_job()
	sim.talk("a1")
	_ask(sim, "keeping")
	var mira := sim.find_adventurer("a1")
	assert_false(mira.heard_times.is_empty())
	for key: Variant in mira.heard_lines:
		assert_true(mira.heard_times.has(key), "%s counted" % key)


# --- Nothing new, and off the sheet ----------------------------------------------------


func test_asked_again_about_a_job_with_nothing_new_they_say_so_plainly_and_it_drops_off() -> void:
	var sim := _back_from_a_job()
	sim.talk("a1")
	_ask(sim, "quest:q1")
	assert_ne(str(_last_line(sim)["kind"]), "plain", "the first time, an answer")
	var said := _ask(sim, "quest:q1")
	assert_eq(str(_last_line(sim)["kind"]), "plain", "then something plain: %s" % said)
	assert_eq(str(_last_line(sim)["topic"]), "quest")
	assert_false(_ids(sim, "a1").has("quest:q1"), "and the job is off the sheet")
	assert_false(_ids(sim, "a1").has("go_on"), "with nothing to follow up")
	# Tomas tells the clerk something of the job with Mira in it.
	sim.knowledge.add_heard(sim.calendar.day, "a2", "adventurer:a2", 3, "We were on it together.",
		{"events": [_returned(sim)], "people": ["a1"]})
	assert_true(_ids(sim, "a1").has("quest:q1"), "something new on the job brings it back")


func test_asked_again_about_work_with_nothing_new_it_drops_off_until_something_happens_to_them() -> void:
	var sim := _back_from_a_job()
	sim.talk("a1")
	_ask(sim, "work")
	_ask(sim, "work")
	assert_eq(str(_last_line(sim)["kind"]), "plain")
	assert_eq(str(_last_line(sim)["topic"]), "work")
	assert_false(_ids(sim, "a1").has("work"))
	# The clerk sees her hurt in the yard.
	var hurt := sim.events.write(sim.calendar.day, "hurt", 2, {"a1": "hurt"}, {"condition": "Hurt", "where": "training"}, [], "")
	sim.knowledge.add_event(sim.calendar.day, sim.events.find(hurt), "Mira was hurt in the yard.")
	assert_true(_ids(sim, "a1").has("work"), "something that happened to her brings it back")


func test_nothing_to_tell_of_themselves_or_the_talk_drops_off_the_sheet() -> void:
	var overrides := ON.duplicate()
	overrides["gossip.enabled"] = true
	var sim := H.quiet_sim({}, [_named("a1", "Mira Hale"), _named("a2", "Tomas Reed")], overrides)
	sim.talk("a1")
	# What they have to tell of themselves, then nothing.
	for i: int in range(6):
		if not _ids(sim, "a1").has("yourself"):
			break
		_ask(sim, "yourself")
	assert_eq(str(_last_line(sim).get("topic", "")), "yourself.nothing")
	assert_false(_ids(sim, "a1").has("yourself"), "off the sheet")
	_ask(sim, "talk")
	assert_eq(str(_last_line(sim)["topic"]), "talk.nothing")
	assert_false(_ids(sim, "a1").has("talk"), "off the sheet")
	assert_true(_ids(sim, "a1").has("keeping"), "how they are keeping never drops off")
	# Off the sheet for good is no punishment for asking: it is kept on the
	# clerk's record, and the next day it is still off.
	assert_true(SpentLines.is_dry(sim, "a1", "talk"))


func test_nothing_on_a_road_takes_the_roads_off_until_a_sighting() -> void:
	var sim := H.quiet_sim({}, [_named("a1", "Mira Hale")], ON)
	assert_false(SpentLines.is_dry(sim, "a1", "road:north"))
	sim.knowledge.note_dry("a1", "roads")
	assert_true(SpentLines.is_dry(sim, "a1", "road:north"), "nothing on one road is every road")
	assert_true(SpentLines.is_dry(sim, "a1", "roads"))
	var hurt := sim.events.write(sim.calendar.day, "hurt", 2, {"a1": "hurt"}, {"condition": "Hurt", "where": "training"}, [], "")
	sim.knowledge.add_event(sim.calendar.day, sim.events.find(hurt), "Mira was hurt in the yard.")
	assert_true(SpentLines.is_dry(sim, "a1", "roads"), "a road stays off whatever else happens to them")


func test_the_plain_line_is_in_their_voice_type() -> void:
	var sim := _back_from_a_job(ON, {"temperament": {"courage": 85, "empathy": 50, "ambition": 50}})
	assert_eq(Stances.voice_type(sim, sim.find_adventurer("a1")), "bold")
	sim.talk("a1")
	_ask(sim, "quest:q1")
	var said := _ask(sim, "quest:q1")
	# Two records in the bold voice since stage D8: either may be said.
	assert_true(str(_last_line(sim)["id"]).begins_with("generic.plain.quest.bold"), said)
	assert_has(_last_line(sim)["when"], {"voice": "bold"}, said)


func test_a_plain_line_about_a_person_names_them() -> void:
	var sim := _back_from_a_job()
	sim.talk("a1")
	_ask(sim, "person:a2")
	var said := _ask(sim, "person:a2")
	assert_eq(str(_last_line(sim)["kind"]), "plain", said)
	assert_true(said.contains("Tomas"), said)
	assert_false(said.contains("{"), said)


func test_their_news_is_not_brought_up_again_once_how_they_take_it_is_spent() -> void:
	var overrides := ON.duplicate()
	overrides.merge({"dialog.one_thing": true, "dialog.stances": true}, true)
	var sim := H.quiet_sim({}, [_named("a1", "Mira Hale", {"chemistry": {"a2": 6}}), _named("a2", "Tomas Reed")], overrides)
	var event_id := sim.events.write(sim.calendar.day, "hurt", 2, {"a2": "hurt"}, {"condition": "Badly hurt", "where": "training"}, [], "")
	var memory := {"event": event_id, "part": EventLog.HEARD_PART, "via": EventLog.via_for(EventLog.HEARD_PART),
		"learned": sim.calendar.day, "valence": -25, "strength": 40, "floor": 40, "half_life": 60}
	sim.find_adventurer("a1").memories.append(memory)
	var mira := sim.find_adventurer("a1")
	# Every worry line for her voice type heard yesterday.
	for line: Dictionary in sim.line_bank.lines:
		if str(line["kind"]) == "stance" and str(line["topic"]) == "worry":
			for i: int in range((line["text"] as Array).size()):
				SpentLines.note(sim.tuning, mira, "%s#%d" % [line["id"], i], sim.calendar.day - 1)
	var view: Dictionary = sim.talk("a1")["conversation"]
	var opening := str((view["transcript"] as Array)[0]["text"])
	assert_false(opening.contains("Tomas got badly hurt"), "not said with a spent stance line: %s" % opening)


# --- The hall ---------------------------------------------------------------------------


## Three at one table where two of them argue, from the second morning.
func _arguing(overrides: Dictionary = HALL, a_fields: Dictionary = {}) -> Simulation:
	var a := {"temperament": {"sociability": 60}, "chemistry": {"b": -0.5, "c": 2}}
	a.merge(a_fields, true)
	var sim := H.quiet_sim({}, [
		H.adventurer("a", "Fighter", "D", a),
		H.adventurer("b", "Cleric", "D", {"temperament": {"sociability": 60}, "chemistry": {"a": -0.5, "c": 2}}),
		H.adventurer("c", "Rogue", "D", {"temperament": {"sociability": 55}, "chemistry": {"a": 2, "b": 2}}),
	], overrides)
	sim.end_day()
	return sim


func _argument(sim: Simulation) -> int:
	for i: int in range(sim.hall_exchanges.size()):
		if sim.hall_exchanges[i]["interaction"] == "argument":
			return i
	return -1


func test_the_generic_scenes_give_way_to_a_glimpse() -> void:
	var sim := _arguing()
	var index := _argument(sim)
	assert_gt(index, -1, "they argue")
	var exchange: Dictionary = sim.hall_exchanges[index]
	assert_true(bool(exchange["audible"]))
	assert_true(str(exchange["exchange_id"]).begins_with("glimpse.argument."), str(exchange["exchange_id"]))
	var lines: Array = exchange["lines"]
	assert_eq(lines.size(), 1, "one line")
	assert_eq(str(lines[0]["speaker"]), "narrator")
	var text := str(lines[0]["text"])
	assert_false(text.contains("{"), text)
	assert_true(text.contains(HallTalk.short_name(sim.find_adventurer("a").name)) \
		or text.contains(HallTalk.short_name(sim.find_adventurer("b").name)), text)
	sim.overhear(sim.calendar.day, index)
	assert_true(sim.knowledge.entries.back()["words"] == text, "the clerk notes what was seen")


func test_with_glimpses_off_the_generic_scene_is_overheard() -> void:
	var sim := _arguing({})
	var exchange: Dictionary = sim.hall_exchanges[_argument(sim)]
	assert_false(str(exchange["exchange_id"]).begins_with("glimpse."))
	assert_gt((exchange["lines"] as Array).size(), 1, "spoken lines")


func test_a_pair_s_own_scene_gets_first_call_and_is_then_spent() -> void:
	var written := {"id": "a_b_row", "interaction": "argument", "people": ["a", "b"],
		"lines": [{"by": "a", "text": ["You left the gate open."]}, {"by": "b", "text": ["I did not."]}]}
	var sim := _arguing(HALL, {"exchanges": [written]})
	var exchange: Dictionary = sim.hall_exchanges[_argument(sim)]
	assert_eq(str(exchange["exchange_id"]), "a_b_row", "their own scene")
	var bank := sim.exchange_bank
	var a := sim.find_adventurer("a")
	var b := sim.find_adventurer("b")
	var rng := RandomNumberGenerator.new()
	var spent := SpentLines.scene_terms(sim.tuning, {"a_b_row": 1})
	var facts := sim._exchange_facts(a, b)
	var later := bank.choose("argument", a, b, facts, {"a_b_row": 10}, 93, 7, rng, spent, true)
	assert_true(bool(later["trace"]["forced"]), "spent for a season once overheard")
	later = bank.choose("argument", a, b, facts, {"a_b_row": 10}, 94, 7, rng, spent, true)
	assert_false(bool(later["trace"]["forced"]), "and back after it")
	var none := bank.choose("banter", a, b, facts, {}, 94, 7, rng, spent, true)
	assert_false(none.has("exchange"), "no generic scene when only written ones are asked for")


func test_a_pair_with_a_fresh_scene_of_their_own_is_overheard_first() -> void:
	var exchanges: Array[Dictionary] = [
		{"a": "x", "b": "y", "notable": true}, {"a": "a", "b": "b", "notable": false}, {"a": "c", "b": "d", "notable": false}]
	var bank := ExchangeBank.new()
	assert_eq(HallLife.audible(exchanges, bank, ["a", "b", "c", "d", "x", "y"], 1), [0] as Array[int], "notable first")
	assert_eq(HallLife.audible(exchanges, bank, ["a", "b", "c", "d", "x", "y"], 1, {1: true}), [1] as Array[int],
		"a fresh scene of their own first")


func test_gossip_at_a_table_stays_half_heard() -> void:
	assert_true(Fragments.on(H.quiet_sim({}, [_named("a1", "Mira Hale")], HALL).tuning))
	var sim := H.quiet_sim({}, [_named("a1", "Mira Hale")], HALL)
	var exchange := {"interaction": Gossip.EXCHANGE, "a": "a1", "b": "a1"}
	assert_true(Glimpses.say(sim, exchange, {}, {}, RandomNumberGenerator.new()).is_empty(), "no glimpse for gossip")


# --- Content -----------------------------------------------------------------------------


func test_every_interaction_but_gossip_has_a_glimpse_and_all_are_drafts() -> void:
	var data := H.content_data()
	assert_eq(Glimpses.validate(data), [] as Array[String])
	var ids := data.glimpses.map(func(record: Dictionary) -> String: return str(record["id"]))
	for interaction: String in HallLife.INTERACTIONS:
		if interaction != Gossip.EXCHANGE:
			assert_true(ids.has(interaction), interaction)
	for record: Dictionary in data.glimpses:
		assert_true(bool(record.get("draft", false)), "%s is a draft" % record["id"])
	var counts := Glimpses.counts(data)
	assert_gte(int(counts["lines"]), 30)
	assert_has(data.warnings(), "Draft: glimpses, %d of %d." % [data.glimpses.size(), data.glimpses.size()])


func test_glimpses_and_plain_lines_are_checked() -> void:
	var data := H.content_data()
	data.glimpses.append({"id": "juggling", "lines": [{"when": [{"liking_above": 5}], "text": ["{a} juggles {c}."]}]})
	var problems := Glimpses.validate(data)
	for expected: String in ["not an interaction", "unknown condition liking_above", "unknown placeholder {c}",
			"no line without conditions"]:
		assert_true(problems.any(func(p: String) -> bool: return p.contains(expected)), "%s in %s" % [expected, problems])
	var bank := LineBank.new()
	bank.lines.append(_bank_line("generic.plain.odd", "", "plain", "keeping"))
	assert_true(bank.validate(data).any(func(p: String) -> bool: return p.contains("a plain line is for")))


func test_every_plain_line_is_a_draft_and_fills_its_names() -> void:
	var data := H.content_data()
	var plain := 0
	for line: Dictionary in LineBank.new(data).lines:
		if str(line["kind"]) != "plain":
			continue
		plain += (line["text"] as Array).size()
		assert_true(bool(line["draft"]), str(line["id"]))
		for text: Variant in line["text"]:
			var filled := LineBank.fill(str(text), {"name": "Mira", "person": "Tomas", "quest": "Rats in the Cellar"})
			assert_false(filled.contains("{"), filled)
	assert_gte(plain, 15)
	for subject: String in SpentLines.PLAIN_SUBJECTS:
		assert_true(LineBank.new(data).fits_any({"speaker": "x", "kind": "plain", "topic": subject, "approach": "",
			"facts": {}}), "%s has a line for anyone" % subject)
