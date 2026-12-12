extends GutTest
## Dialog stage D8 (docs/design/dialog-direction-2026-12-04.md, section 5,
## stage 8): the writing pass, for the gaps the curious player's report
## showed. The generated people answer in their voice types as well as the
## shared default (dialog.voiced_answers, off in the tests' tuning, on in the
## game's); Hob, Tamsin and Corvin, the cast who ran dry first, and Garrick
## Stone have their own words where they fell back on shared lines.

const H := preload("res://tests/helpers.gd")
const Golden := preload("res://tools/golden.gd")
const ON := {"dialog.voiced_answers": true}
## The shared answers written by voice type ("generic.voiced.<topic>.<voice>").
const TOPICS: Array[String] = ["keeping", "person", "excuse", "work_open", "work_none", "yourself_nothing", "quest_good",
	"quest_mixed", "quest_bad"]
const BOLD := {"temperament": {"courage": 85, "empathy": 50, "ambition": 50}}


func _named(id: String, name: String, fields: Dictionary = {}) -> Dictionary:
	var out := {"name": name}
	out.merge(fields, true)
	return H.adventurer(id, "Fighter", "D", out)


func _sim(overrides: Dictionary, fields: Dictionary = BOLD) -> Simulation:
	return H.quiet_sim({}, [_named("a1", "Mira Hale", fields), _named("a2", "Tomas Reed")], overrides)


func _ask(sim: Simulation, topic: String) -> String:
	var key := Simulation.chat_key("a1")
	assert_true(sim.ask(key, topic, "warm")["ok"], "%s can be asked" % topic)
	var said: Array = sim.conversation_view(key)["transcript"]
	return str(said[said.size() - 1]["text"])


## The line of their last answer: an aside after it is passed over.
func _last_id(sim: Simulation) -> String:
	for i: int in range(sim.line_log.size() - 1, -1, -1):
		var id := str(sim.line_log[i]["line"])
		if not id.contains(".aside."):
			return id
	return ""


func _lines_of(bank: LineBank, speaker: String) -> Array:
	return bank.lines.filter(func(line: Dictionary) -> bool: return str(line["speaker"]) == speaker)


# --- Shared answers by voice type ------------------------------------------------------


func test_with_the_switch_on_a_generated_person_answers_in_their_voice_type() -> void:
	var sim := _sim(ON)
	assert_eq(Stances.voice_type(sim, sim.find_adventurer("a1")), "bold")
	sim.talk("a1")
	var said := _ask(sim, "keeping")
	assert_eq(_last_id(sim), "generic.voiced.keeping.bold", said)


func test_with_the_switch_off_they_answer_in_the_shared_default() -> void:
	var sim := _sim({})
	sim.talk("a1")
	var said := _ask(sim, "keeping")
	assert_true(_last_id(sim).begins_with("generic."), said)
	assert_false(_last_id(sim).begins_with("generic.voiced."), said)


func test_once_their_voices_words_are_heard_the_shared_default_comes_next() -> void:
	var sim := _sim(ON)
	sim.talk("a1")
	var said: Array[String] = []
	for i: int in range(3):
		said.append(_ask(sim, "keeping"))
		assert_eq(_last_id(sim), "generic.voiced.keeping.bold", said[i])
	assert_eq(said.size(), 3)
	assert_ne(said[0], said[1])
	assert_ne(said[1], said[2])
	assert_ne(said[0], said[2])
	var fourth := _ask(sim, "keeping")
	assert_false(_last_id(sim).begins_with("generic.voiced."), "the voice's three heard this week, the default comes next: " + fourth)
	assert_false(said.has(fourth), fourth)


func test_someone_with_stance_lines_of_their_own_speaks_no_voice_type() -> void:
	var own := BOLD.duplicate(true)
	own["lines"] = [{"id": "mira.stance.worry", "kind": "stance", "topic": "worry", "text": ["Mira will see."]}]
	var sim := _sim(ON, own)
	assert_eq(Stances.voice_type(sim, sim.find_adventurer("a1")), "", "the hand-written cast and Garrick speak none")
	sim.talk("a1")
	var said := _ask(sim, "keeping")
	assert_false(_last_id(sim).begins_with("generic.voiced."), said)


func test_the_steady_voice_has_its_own_words_besides_the_default() -> void:
	var sim := _sim(ON, {"temperament": {"courage": 50, "empathy": 50, "ambition": 50}})
	assert_eq(Stances.voice_type(sim, sim.find_adventurer("a1")), "steady")
	sim.talk("a1")
	_ask(sim, "keeping")
	assert_eq(_last_id(sim), "generic.voiced.keeping.steady")


func test_each_shared_answer_is_written_in_every_voice_type() -> void:
	var data := H.content_data()
	var bank := LineBank.new(data)
	assert_eq(bank.validate(data), [])
	var by_id := {}
	for line: Dictionary in bank.lines:
		by_id[line["id"]] = line
	var voices: Array = data.voices.map(func(record: Dictionary) -> String: return str(record["id"]))
	assert_eq(voices.size(), 5)
	for topic: String in TOPICS:
		for voice: String in voices:
			var id := "generic.voiced.%s.%s" % [topic, voice]
			assert_true(by_id.has(id), "%s is written" % id)
			if not by_id.has(id):
				continue
			var line: Dictionary = by_id[id]
			assert_has(line["when"], {"voice": voice}, id)
			assert_between((line["text"] as Array).size(), 2, 3, "%s has two or three wordings" % id)
	for subject: String in SpentLines.PLAIN_SUBJECTS:
		for voice: String in voices:
			assert_true(by_id.has("generic.plain.%s.%s.more" % [subject, voice]), "plain %s in a %s voice" % [subject, voice])
	assert_true(by_id.has("generic.answer.person.shared.any.2"))


func test_the_new_lines_are_drafts_in_plain_words() -> void:
	var bank := LineBank.new(H.content_data())
	var checked := 0
	for line: Dictionary in bank.lines:
		var id := str(line["id"])
		if not (id.begins_with("generic.voiced.") or (id.begins_with("generic.plain.") and id.ends_with(".more"))
				or id == "generic.answer.person.shared.any.2"):
			continue
		checked += 1
		assert_true(bool(line["draft"]), "%s waits for review" % id)
		for text: Variant in line["text"]:
			var words := str(text)
			assert_false(words.contains("—") or words.contains("–") or words.contains(" - "), "%s has no dashes" % id)
			assert_false(words.to_lower().contains("desk"), "%s says nothing of the desk" % id)
			var left := words.replace("{person}", "")
			assert_false(left.contains("{"), "%s fills only {person}: %s" % [id, words])
	assert_eq(checked, 61)


# --- Their own words for the gaps -----------------------------------------------------------


func test_the_three_who_ran_dry_first_have_their_own_words_for_the_gaps() -> void:
	var bank := LineBank.new(H.content_data())
	for who: String in ["hob_garrity", "tamsin_ferrow", "corvin_ashby"]:
		var drafts := _lines_of(bank, who).filter(func(line: Dictionary) -> bool: return bool(line["draft"]))
		var topics := {}
		for line: Dictionary in drafts:
			topics["%s|%s" % [line["kind"], line["topic"]]] = true
		for key: String in ["answer|person", "answer|person.shared", "answer|yourself.nothing", "answer|quest", "plain|quest",
				"plain|person"]:
			assert_true(topics.has(key), "%s has new words for %s" % [who, key])
		# Someone they think neither well nor ill of: their own, not "{person}'s all right."
		var middling := drafts.filter(func(line: Dictionary) -> bool:
			return str(line["topic"]) == "person" and str(line["id"]).ends_with(".middling"))
		assert_eq(middling.size(), 1, who)
	var corvin := _lines_of(bank, "corvin_ashby").filter(func(line: Dictionary) -> bool:
		return str(line["topic"]) == "dodge.backstory" and not line.has("turn"))
	assert_eq(corvin.size(), 2, "Corvin dodges in his own words, and pressed")


func test_a_line_of_theirs_beats_the_shared_one_for_someone_they_think_neither_well_nor_ill_of() -> void:
	var bank := LineBank.new(H.content_data())
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var none: Array[Dictionary] = []
	for who: String in ["hob_garrity", "tamsin_ferrow", "corvin_ashby"]:
		var query := {"speaker": who, "kind": "answer", "topic": "person", "approach": "",
			"facts": {"condition": "healthy", "morale_band": "steady", "feeling": 1.0, "person": "x"}}
		var picked := bank.choose(query, none, {}, 10, 7, rng)
		assert_eq(str(picked["line"]["speaker"]), who, str(picked["trace"]))


func test_corvins_turning_points_say_his_new_dodges_in_their_own_words() -> void:
	var data := H.content_data()
	for turn: Dictionary in data.turns:
		if str(turn["who"]) != "corvin_ashby":
			continue
		var replaced: Array = (turn["lines"] as Array).map(func(line: Dictionary) -> String: return str(line.get("replaces", "")))
		assert_has(replaced, "corvin.dodge", "%s says his dodge in its own words" % turn["id"])
		assert_has(replaced, "corvin.dodge.pressed", turn["id"])
	assert_eq(Turns.validate(data), [])


func test_garrick_has_his_own_words_and_speaks_of_himself_by_name() -> void:
	var bank := LineBank.new(H.content_data())
	var own := _lines_of(bank, "a06")
	var topics := {}
	for line: Dictionary in own:
		topics["%s|%s" % [line["kind"], line["topic"]]] = true
	for key: String in ["answer|keeping", "answer|person", "answer|person.shared", "excuse|", "answer|work.open",
			"answer|work.none", "answer|yourself.nothing", "answer|quest", "plain|quest", "plain|person", "plain|work"]:
		assert_true(topics.has(key), "Garrick has his own words for %s" % key)
	var first_person := RegEx.create_from_string("\\b(I|I'm|I'd|I've|I'll|me|my|mine)\\b")
	for line: Dictionary in own:
		for text: Variant in line["text"]:
			assert_null(first_person.search(str(text)), "Garrick never says I: %s" % text)


func test_the_golden_campaigns_answer_in_voice_types() -> void:
	assert_true(bool(Golden.SETTINGS.get("dialog.voiced_answers", false)))
	assert_false(Golden.old_save_settings().has("dialog.voiced_answers"))
	assert_true(bool(GameData.load_default().tuning.value("dialog.voiced_answers")), "on in the game")
	assert_false(bool(H.content_data().tuning.value("dialog.voiced_answers")), "off in the tests' tuning")
