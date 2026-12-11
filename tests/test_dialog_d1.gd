extends GutTest
## Dialog stage D1 (docs/design/dialog-direction-2026-12-04.md, section 5,
## stage 1): the worst lines stopped. Hall gossip is half-heard, a people or
## work question gets one line that answers it as asked, a stage direction
## comes only on a change, "hazy" is kept for jobs long past, the kit offer
## names the fix, no rumour says the file's word for how a job ended or
## speaks for the wrong side, and the generated adventurers have injury lines
## of their own. Each new behaviour is behind a switch in dialog.*, off in
## the tests' tuning, on in the game's.

const H := preload("res://tests/helpers.gd")
const ON := {"dialog.fragments": true, "dialog.one_answer": true, "dialog.asides_on_change": true, "dialog.hazy_rule": true}
## Every rumour that is weighed passes, so a test can say what passes.
const GOSSIP := {"gossip.enabled": true, "gossip.base_percent": 100, "gossip.score.cap": 100, "gossip.score.discreet": 0}


func _named(id: String, name: String, fields: Dictionary = {}) -> Dictionary:
	var out := {"name": name}
	out.merge(fields, true)
	return H.adventurer(id, "Fighter", "D", out)


func _transcript(view: Dictionary) -> Array:
	return view["transcript"]


func _last(view: Dictionary) -> Dictionary:
	var transcript := _transcript(view)
	return transcript[transcript.size() - 1]


# --- Hall gossip, half-heard ------------------------------------------------------


## Mira and Tomas, fond and sociable, sit together; Mira saw Wren die.
func _gossip_sim(overrides: Dictionary) -> Simulation:
	var all := GOSSIP.duplicate()
	all.merge(overrides, true)
	var sim := H.quiet_sim({}, [
		_named("a1", "Mira Hale", {"temperament": {"sociability": 80}, "chemistry": {"a2": 8}}),
		_named("a2", "Tomas Reed", {"temperament": {"sociability": 80}, "chemistry": {"a1": 8}}),
		_named("a3", "Wren Cole")], all)
	sim._write_event("died", 5, {"a3": "died", "a1": "saw"}, {}, ["a1"], "q1")
	sim.find_adventurer("a3").alive = false
	return sim


func _gossip_index(sim: Simulation) -> int:
	for i: int in range(sim.hall_exchanges.size()):
		if str(sim.hall_exchanges[i]["interaction"]) == Gossip.EXCHANGE and bool(sim.hall_exchanges[i].get("audible", false)):
			return i
	return -1


func test_overheard_gossip_is_one_line_of_narration_and_the_clerk_holds_no_version_of_it() -> void:
	var sim := _gossip_sim(ON)
	var died := int(sim.events.of_type("died")[0]["id"])
	sim.end_day()
	var index := _gossip_index(sim)
	assert_gt(index, -1, "a gossip exchange to overhear")
	var view: Dictionary = sim.overhear(sim.calendar.day, index)["conversation"]
	assert_eq(_transcript(view).size(), 1, "one line")
	var line: Dictionary = _transcript(view)[0]
	assert_eq(str(line["speaker"]), "narrator", "narrated, not said")
	var words := str(line["text"])
	for name: String in ["Mira", "Tomas", "Wren"]:
		assert_string_contains(words, name, "who told whom, and the name caught")
	assert_false(words.contains("dead") or words.contains("died"), "the rumour itself is not heard: %s" % words)
	var held := sim.beliefs.about(died).filter(func(row: Dictionary) -> bool: return row["knower"] == EventLog.CLERK)
	assert_eq(held, [], "the clerk holds no version of it")
	assert_false(sim.knowledge.bearing_on({"events": [died]}).any(func(entry: Dictionary) -> bool: return entry["how"] == "rumour"))
	var fragment: Dictionary = sim.overheard[Simulation.overheard_key(sim.calendar.day, index)]["fragment"]
	assert_eq(str(fragment["teller"]), "a1")
	assert_eq(str(fragment["listener"]), "a2")
	assert_eq(fragment["about"], ["a3"], "whom the clerk heard named, for a lead later")
	assert_eq(int(fragment["event"]), died)


func test_with_fragments_off_the_rumour_is_said_aloud_as_before() -> void:
	var sim := _gossip_sim({})
	sim.end_day()
	var index := _gossip_index(sim)
	assert_gt(index, -1)
	var view: Dictionary = sim.overhear(sim.calendar.day, index)["conversation"]
	assert_ne(str(_transcript(view)[0]["speaker"]), "narrator")
	assert_false(sim.overheard[Simulation.overheard_key(sim.calendar.day, index)].has("fragment"))


func test_what_is_caught_is_a_name_the_clerk_a_job_or_nothing() -> void:
	var sim := H.quiet_sim({}, [_named("a1", "Mira Hale"), _named("a2", "Tomas Reed"), _named("a3", "Wren Cole")], GOSSIP)
	H.post(sim, "q1", "D", 1)
	var hurt := sim.events.find(sim._write_event("hurt", 3, {"a3": "hurt", "a1": "saw"}, {"condition": "Hurt"}, ["a1"], "q1"))
	assert_eq(Fragments.caught_of(sim, hurt, "a1", "a2")["caught"], "name")
	assert_eq(Fragments.caught_of(sim, hurt, "a1", "a2")["about"], ["a3"])
	var own := sim.events.find(sim._write_event("hurt", 3, {"a1": "hurt"}, {"condition": "Hurt"}, [], "q1"))
	var job := Fragments.caught_of(sim, own, "a1", "a2")
	assert_eq(job["caught"], "job", "their own news on a job: the job's name")
	assert_eq(job["quest"], sim.quest_title("q1"))
	var warned := sim.events.find(sim._write_event("clerk_warned", 2, {EventLog.CLERK: "warned"}, {}))
	assert_eq(Fragments.caught_of(sim, warned, "a1", "a2")["caught"], "clerk")
	var visit := sim.events.find(sim._write_event("family_visit", 2, {"a1": "visitor"}, {}, [], "", false))
	assert_eq(Fragments.caught_of(sim, visit, "a1", "a2")["caught"], "nothing")


func test_every_catch_and_feeling_has_a_fragment_line() -> void:
	var data := GameData.load_default()
	var bank := LineBank.new(data)
	var rng := RandomNumberGenerator.new()
	for caught: String in Fragments.CAUGHT:
		for valence: int in [-60, 0, 60]:
			var query := {"speaker": "", "kind": "fragment", "topic": "", "approach": "",
				"facts": {"caught": caught, "valence": valence, "about_self": false}}
			var picked := bank.choose(query, [] as Array[Dictionary], {}, 1, 7, rng)
			assert_true(picked.has("line"), "%s, %d" % [caught, valence])
			assert_true(bool(picked["line"]["draft"]), "new lines are drafts for David")


# --- One line per answer -----------------------------------------------------------


func _ask(sim: Simulation, id: String, topic: String, approach: String) -> Dictionary:
	var before := _transcript(sim.conversation_view(Simulation.chat_key(id))).size()
	var view: Dictionary = sim.ask(Simulation.chat_key(id), topic, approach)["conversation"]
	var said := _transcript(view).slice(before)
	return {"asked": str(said[0]["text"]), "answer": said.slice(1)}


func test_a_person_question_gets_one_line() -> void:
	var sim := H.quiet_sim({}, [_named("a1", "Mira Hale", {"chemistry": {"a2": 9}, "trust": 80}),
		_named("a2", "Tomas Reed", {"chemistry": {"a1": 9}})], ON)
	H.post(sim, "q1", "D", 2)
	H.force_margin(sim, "q1", ["a1", "a2"], 20)
	var party_id := int(H.send(sim, "q1", ["a1", "a2"])["party_id"])
	H.end_days_until(sim, sim.find_party(party_id).return_day)
	sim.debrief(party_id)
	sim.talk("a1")
	for approach: String in ["warm", "businesslike", "pressing"]:
		sim.find_adventurer("a1").patience_left = 20
		var said := _ask(sim, "a1", "person:a2", approach)
		assert_eq((said["answer"] as Array).size(), 1, "%s: %s" % [approach, said])


func test_a_work_question_is_answered_as_it_was_asked() -> void:
	var sheet := {"dreads": ["undead"], "avoids": ["traps"], "seeks": ["beasts"], "trust": 80}
	var sim := H.quiet_sim({}, [_named("a1", "Mira Hale", sheet)], ON)
	sim.talk("a1")
	var kept_off := 0
	var put_down := 0
	for i: int in range(12):
		sim.find_adventurer("a1").patience_left = 20
		var said := _ask(sim, "a1", "work", "businesslike")
		assert_eq((said["answer"] as Array).size(), 1, "one line: %s" % said)
		var words := str(said["answer"][0]["text"]).to_lower()
		if said["asked"] == "What should I keep you off?":
			kept_off += 1
			assert_true(words.contains("undead"), "what to keep them off: their dread, to a clerk they trust: %s" % words)
		else:
			put_down += 1
			assert_true(words.contains("beast"), "what to put them down for: %s" % words)
	assert_gt(kept_off, 0, "both wordings came up")
	assert_gt(put_down, 0, "both wordings came up")
	var pressed := _ask(sim, "a1", "work", "pressing")
	assert_string_contains(str(pressed["answer"][0]["text"]).to_lower(), "undead", "what work won't you do?")


func test_asked_what_to_keep_them_off_with_nothing_to_say_they_say_so() -> void:
	var sim := H.quiet_sim({}, [_named("a1", "Mira Hale", {"seeks": ["beasts"]})], ON)
	sim.talk("a1")
	var said := _ask(sim, "a1", "work", "pressing")
	assert_eq((said["answer"] as Array).size(), 1)
	var line_ids: Array = sim.line_log.map(func(entry: Dictionary) -> String: return str(entry["line"]))
	assert_has(line_ids, "generic.answer.work.none.1", "nothing they won't do")


func test_with_one_answer_off_the_answers_are_stitched_as_before() -> void:
	var sheet := {"dreads": ["undead"], "avoids": ["traps"], "seeks": ["beasts"], "trust": 80}
	var sim := H.quiet_sim({}, [_named("a1", "Mira Hale", sheet)])
	sim.talk("a1")
	var said := _ask(sim, "a1", "work", "warm")
	assert_gt((said["answer"] as Array).size(), 1)


func test_the_wording_of_a_question_says_what_it_asks() -> void:
	var data := GameData.load_default()
	var topics: Dictionary = data.talk_topics["topics"]
	assert_eq(HallTalk.aspect_of(topics["work"], "businesslike", 1), "avoid")
	assert_eq(HallTalk.aspect_of(topics["work"], "warm", 0), "seek")
	assert_eq(HallTalk.aspect_of(topics["person"], "businesslike", 0), "work_with")
	assert_eq(HallTalk.aspect_of(topics["keeping"], "warm", 0), "", "a topic with no aspects")
	var bad := data.talk_topics.duplicate(true)
	bad["topics"]["work"]["aspects"]["warm"] = ["seek"]
	data.talk_topics = bad
	assert_true(data.validate().any(func(p: String) -> bool: return p.contains("aspects for warm")), "one for each wording")


# --- A plot job's id ------------------------------------------------------------------


func test_a_plot_jobs_id_is_read_whole() -> void:
	assert_eq(HallTalk.subject_of("quest:plot:the_drive:w04_toads:w04_toads"), "plot:the_drive:w04_toads:w04_toads")
	assert_eq(HallTalk.subject_of("quest:q12"), "q12")
	assert_eq(HallTalk.subject_of("person:a2"), "a2")
	assert_eq(HallTalk.subject_of("promise:pay:a2"), "pay")


# --- Stage directions only on a change ----------------------------------------------


func _asides(view: Dictionary) -> Array:
	return _transcript(view).filter(func(line: Dictionary) -> bool: return not str(line.get("aside", "")).is_empty())


func test_a_stage_direction_comes_only_when_something_has_changed_and_once_a_conversation() -> void:
	var sim := H.quiet_sim({}, [_named("a1", "Mira Hale")], ON)
	sim.talk("a1")
	for topic: String in ["keeping", "yourself", "work"]:
		sim.ask(Simulation.chat_key("a1"), topic, "warm")
	assert_eq(_asides(sim.conversation_view(Simulation.chat_key("a1"))), [], "nothing has changed: no stage direction")
	sim.choose(Simulation.chat_key("a1"), "goodbye")
	sim.end_day()
	var a1 := sim.find_adventurer("a1")
	a1.morale = 5
	var view: Dictionary = sim.talk("a1")["conversation"]
	for topic: String in ["keeping", "yourself", "work"]:
		view = sim.ask(Simulation.chat_key("a1"), topic, "warm")["conversation"]
	assert_eq(_asides(view).size(), 1, "their spirits have dropped: one stage direction, %s" % str(_transcript(view)))
	assert_eq(str(a1.seen_at_desk.get("morale_band", "")), "low", "what the clerk saw is kept")
	sim.choose(Simulation.chat_key("a1"), "goodbye")
	sim.end_day()
	a1.morale = 5
	view = sim.talk("a1")["conversation"]
	view = sim.ask(Simulation.chat_key("a1"), "keeping", "warm")["conversation"]
	assert_eq(_asides(view), [], "still low, as last time: nothing new to see")


func test_with_asides_on_change_off_every_answer_may_carry_one() -> void:
	var sim := H.quiet_sim({}, [_named("a1", "Mira Hale", {"morale": 5})])
	sim.talk("a1")
	var view: Dictionary = {}
	for topic: String in ["keeping", "yourself", "work"]:
		view = sim.ask(Simulation.chat_key("a1"), topic, "warm")["conversation"]
	assert_gt(_asides(view).size(), 1, "the old way: a mood aside on each answer")


# --- "Hazy" only for a job long past ------------------------------------------------


func _faded_quest_sim(overrides: Dictionary) -> Simulation:
	var sheet := {"dreads": ["heavy_combat"]}
	var sim := H.quiet_sim({"visible_tags": ["heavy_combat"]}, [_named("a1", "Mira Hale", sheet)], overrides)
	H.post(sim, "q1", "D", 1)
	H.force_margin(sim, "q1", ["a1"], 20)
	var party_id := int(H.send(sim, "q1", ["a1"])["party_id"])
	H.end_days_until(sim, sim.find_party(party_id).return_day)
	sim.debrief(party_id)
	for memory: Dictionary in sim.find_adventurer("a1").memories:
		memory["floor"] = 0
	return sim


func _quest_answer(sim: Simulation, approach: String) -> String:
	sim.talk("a1")
	return str(_last(sim.ask(Simulation.chat_key("a1"), "quest:q1", approach)["conversation"])["text"])


func test_a_recent_job_is_never_hazy_even_once_it_has_faded() -> void:
	var sim := _faded_quest_sim(ON)
	H.end_days(sim, 12)
	var faded := false
	for memory: Dictionary in sim.find_adventurer("a1").memories:
		faded = faded or Memory.is_faded(memory, sim.calendar.day, sim.tuning)
	assert_true(faded, "the memory has faded")
	var answer := _quest_answer(sim, "warm")
	assert_false(answer.contains("hazy") or answer.contains("Can't say much"), answer)


func test_a_job_long_past_may_be_hazy_but_not_to_a_pressing_question() -> void:
	var sim := _faded_quest_sim(ON.merged({"calendar.months_in_campaign": 6}, true))
	H.end_days(sim, sim.tuning.get_int("dialog.hazy_after_days") + 2)
	var warm := _quest_answer(sim, "warm")
	assert_true(warm.contains("hazy") or warm.contains("Can't say much"), warm)
	sim.choose(Simulation.chat_key("a1"), "goodbye")
	sim.end_day()
	var pressed := _quest_answer(sim, "pressing")
	assert_false(pressed.contains("hazy") or pressed.contains("Can't say much"), pressed)


# --- Words: the file's results, points of view, the kit, injuries ----------------------


func test_nobody_says_the_files_word_for_how_a_job_ended() -> void:
	var data := GameData.load_default()
	var said: Dictionary = EventLog.record("quest_returned").get("tier_words", {})
	for tier: Dictionary in data.tuning.tiers():
		assert_false(str(said.get(str(tier["id"]), "")).is_empty(), "words for %s" % tier["id"])
	assert_false(str(EventLog.record("quest_returned")["gist"]).contains("{tier}"), "the clerk's gist says how it ended plainly")
	var sim := H.quiet_sim({}, [_named("a1", "Mira Hale")], GOSSIP)
	H.post(sim, "q1", "D", 1)
	var event := sim.events.find(sim._write_event("quest_returned", 2, {"a1": "member"},
		{"tier": "clean_success", "tier_name": "Clean success"}, [], "q1"))
	var gist := RumourWords.gist(sim, event)
	assert_false(gist.to_lower().contains("clean success"), gist)
	assert_string_contains(gist, "with the job done")
	for line: Dictionary in LineBank.new(data).lines:
		if str(line["source"]) == "generic" and str(line["kind"]) == "rumour":
			for text: Variant in line["text"]:
				assert_false(str(text).contains("{tier}"), "%s says the file's word" % line["id"])


func test_a_rumour_line_in_the_first_person_is_only_for_the_side_it_speaks_for() -> void:
	var bank := LineBank.new(GameData.load_default())
	var rng := RandomNumberGenerator.new()
	for type: String in ["broke_up", "courting", "took_the_blow", "rescued"]:
		var query := {"speaker": "", "kind": "rumour", "topic": "", "approach": "", "facts": {"event_type": type,
			"first_hand": true, "about_self": false, "role": "saw", "drifted": false, "blamed": false, "valence": 0}}
		var picked := bank.choose(query, [] as Array[Dictionary], {}, 1, 7, rng)
		assert_true(picked.has("line"), type)
		var words := " %s " % str(picked["text"])
		assert_false(words.contains(" me ") or words.contains(" me.") or words.contains("I've ended") or words.contains(" and I "),
			"someone who only saw it: %s" % words)


func test_every_kit_offer_names_its_fix() -> void:
	var data := GameData.load_default()
	var offers := 0
	for sheet: Dictionary in data.adventurers:
		for item: Variant in sheet.get("inventory", []):
			if item is Dictionary and (item as Dictionary).get("fix") is Dictionary:
				var offer := str(((item["fix"] as Dictionary).get("offer", {}) as Dictionary).get("text", ""))
				assert_false(offer.is_empty(), "%s's %s" % [sheet["id"], item["item"]])
				assert_false(offer.contains("seeing to"), "names the fix: %s" % offer)
				offers += 1
	assert_eq(offers, 4)


func test_the_generated_adventurers_have_their_own_injury_lines() -> void:
	var data := GameData.load_default()
	var generated := data.adventurers.filter(func(sheet: Dictionary) -> bool: return str(sheet["id"]).begins_with("a0"))
	assert_eq(generated.size(), 6)
	for sheet: Dictionary in generated:
		for key: String in ["hurt", "badly_hurt"]:
			assert_false(((sheet.get("voice", {}) as Dictionary).get(key, []) as Array).is_empty(), "%s %s" % [sheet["id"], key])
		assert_has(sheet["draft_fields"], "voice", "a draft for David")
	var sim := Simulation.new(data, 1)
	var own := LineBank.voice_lines_of(sim.find_adventurer("a01")).filter(func(line: Dictionary) -> bool:
		return str(line["topic"]) == "keeping" and (line["when"] as Array).has({"condition": "hurt"}))
	assert_eq(own.size(), 1, "Bryn answers \"How are you keeping?\" hurt in his own words")
	assert_eq(str(own[0]["speaker"]), "a01")


func test_an_opener_that_names_a_job_needs_one() -> void:
	# Hurt in the drill yard, Hal has no job to name; hurt on one, he does.
	var data := GameData.load_default()
	var bank := LineBank.new(data)
	var rng := RandomNumberGenerator.new()
	var query := {"speaker": "hal_dray", "kind": "opener", "topic": "",
		"facts": {"event_type": "hurt", "role": "hurt", "where": "drill"}}
	var picked := bank.choose(query, [], {}, 1, 14, rng)
	assert_false(str(picked.get("text", "")).contains("{quest}"), str(picked.get("text", "")))
	query["facts"]["where"] = "quest"
	assert_eq(str(bank.choose(query, [], {}, 1, 14, rng)["line"]["id"]), "hal.opener.hurt")
	for line: Dictionary in bank.lines:
		if line["kind"] == "opener" and JSON.stringify(line["text"]).contains("{quest}") \
				and (line["when"] as Array).has({"event_type": "hurt"}):
			assert_has(line["when"], {"where": "quest"}, "%s names a job" % line["id"])
