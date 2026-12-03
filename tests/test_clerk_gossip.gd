extends GutTest
## The clerk's part in gossip (design 2, build brief section 6): passing on
## news, making it up, quashing it, and being caught out.

const H := preload("res://tests/helpers.gd")
## Every rumour that is weighed passes, so a test can say what passes.
const ALWAYS := {"gossip.enabled": true, "gossip.base_percent": 100, "gossip.score.cap": 100, "gossip.score.discreet": 0}


func _sim(overrides: Dictionary = {}) -> Simulation:
	var all := ALWAYS.duplicate()
	all.merge(overrides, true)
	var people: Array = []
	for i: int in range(1, 7):
		people.append(H.adventurer("a%d" % i, ["Fighter", "Cleric", "Rogue", "Monk", "Ranger", "Wizard"][i - 1], "D"))
	return H.quiet_sim({}, people, all)


func _rng(seed_value: int = 1) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


## a1 hurt on the job with a2 there; the clerk has it on file unless told otherwise.
func _hurt(sim: Simulation, clerk_knows: bool = true) -> Dictionary:
	return sim.events.find(sim._write_event("hurt", 3, {"a1": "hurt", "a2": "saw"}, {"condition": "Hurt"}, ["a2"], "q1",
		clerk_knows))


## A chat with this person, open, and its context.
func _chat(sim: Simulation, person_id: String) -> HallTalk:
	sim.find_adventurer(person_id).patience_left = 50
	sim.talk(person_id)
	return HallTalk.new(sim, sim.find_adventurer(person_id), sim.conversations["adventurer:" + person_id])


func _ids(talk: HallTalk) -> Array:
	return talk.topic_choices().map(func(choice: Dictionary) -> String: return str(choice["id"]))


func _ask(sim: Simulation, person_id: String, topic_id: String) -> Dictionary:
	return sim.ask("adventurer:" + person_id, topic_id, "warm")


## The listener hears it from the teller, as gossip does, and takes it in.
func _told(sim: Simulation, teller: String, listener: String, event: Dictionary, changes: Dictionary = {}) -> void:
	sim.beliefs.tell(teller, listener, event, sim.calendar.day, changes, Gossip.truth_of(event, changes))
	Gossip.form_heard(sim, sim.find_adventurer(listener), event)


## The clerk makes something up and tells it to the listener in a chat.
func _invent(sim: Simulation, listener: String, template: String, about: String, with: String = "") -> Dictionary:
	_chat(sim, listener)
	var result := _ask(sim, listener, "invent:%s:%s:%s" % [template, about, with])
	assert_true(result["ok"], str(result.get("error", "")))
	return sim.beliefs.unreal.back()


func _caught(sim: Simulation) -> Array[Dictionary]:
	return sim.events.of_type(Gossip.CAUGHT)


# --- What is offered ----------------------------------------------------------------


func test_news_is_offered_only_from_what_the_clerk_knows() -> void:
	var sim := _sim()
	var unknown := _hurt(sim, false)
	var known := _hurt(sim)
	var ids := _ids(_chat(sim, "a3"))
	assert_has(ids, "pass:%d" % int(known["id"]), "what the clerk has on file can be passed on")
	assert_does_not_have(ids, "pass:%d" % int(unknown["id"]), "what the clerk never learned cannot")
	assert_does_not_have(_ids(_chat(sim, "a1")), "pass:%d" % int(known["id"]), "nor told to someone the file has there")
	assert_has(ids, "invent", "a rumour can always be started")
	assert_false(ids.any(func(id: String) -> bool: return id.begins_with("deny:")), "nothing to quash yet")


func test_a_chat_offers_only_the_newest_news() -> void:
	var sim := _sim({"gossip.offered": 2})
	var events: Array[Dictionary] = []
	for i: int in range(3):
		events.append(_hurt(sim))
		sim.calendar.day += 1
	var ids := _ids(_chat(sim, "a3"))
	assert_eq(ids.filter(func(id: String) -> bool: return id.begins_with("pass:")),
		["pass:%d" % int(events[2]["id"]), "pass:%d" % int(events[1]["id"])], "the two newest, newest first")


func test_a_rumour_is_offered_for_quashing_once_the_clerk_knows_they_hold_it() -> void:
	var sim := _sim()
	var event := _hurt(sim, false)
	_told(sim, "a2", "a3", event, {"condition": "Badly hurt"})
	var talk := _chat(sim, "a3")
	assert_does_not_have(_ids(talk), "deny:%d" % int(event["id"]), "the clerk does not know a3 has heard it")
	_ask(sim, "a3", "talk")
	var ids := _ids(talk)
	assert_has(ids, "deny:%d" % int(event["id"]), "a3 told the clerk")
	assert_has(ids, "drop:%d" % int(event["id"]))
	assert_does_not_have(ids, "correct:%d" % int(event["id"]), "nothing on file says otherwise")
	var choice: Dictionary = talk.topic_choices().filter(func(c: Dictionary) -> bool: return c["id"] == "deny:%d" % int(event["id"]))[0]
	assert_string_contains(str(choice["text"]), "badly hurt", "worded as they have it")


func test_what_someone_was_at_is_not_a_rumour_to_quash() -> void:
	var sim := _sim()
	var event := _hurt(sim, false)
	_chat(sim, "a2")
	_ask(sim, "a2", "talk")
	assert_eq(sim.beliefs.latest(EventLog.CLERK, int(event["id"])).get("from", ""), "a2", "a2 told the clerk what they saw")
	var ids := _ids(_chat(sim, "a2"))
	for topic: String in ["deny", "correct", "drop"]:
		assert_does_not_have(ids, "%s:%d" % [topic, int(event["id"])], "a2 was there")


func test_hidden_truths_change_none_of_the_choices() -> void:
	var sim := _sim()
	var event := _hurt(sim, false)
	_told(sim, "a2", "a3", event, {"condition": "Badly hurt"})
	_hurt(sim)
	var talk := _chat(sim, "a3")
	_ask(sim, "a3", "talk")
	var before := talk.topic_choices()
	var a3 := sim.find_adventurer("a3")
	a3.trust = 3
	a3.liking = 97
	a3.morale = 10
	a3.temperament_overrides["discipline"] = 1
	sim.find_adventurer("a1").trust = 99
	sim.beliefs.tell("a4", "a3", event, sim.calendar.day)
	assert_eq_deep(talk.topic_choices(), before)


func test_the_picks_come_from_the_roster_and_the_jobs_the_clerk_sent_them_on() -> void:
	var sim := _sim()
	sim._write_event("sent_out", 1, {"a1": "member", "a2": "member"}, {"kind": "quest"}, [], "q1")
	var picks: Dictionary = _chat(sim, "a3").invention_picks()
	var about: Array = (picks["about"] as Array).map(func(p: Dictionary) -> String: return str(p["id"]))
	assert_does_not_have(about, "a3", "not about whom they are telling")
	assert_eq(about.size(), 5)
	assert_eq((picks["quests"]["a1"] as Array).map(func(q: Dictionary) -> String: return str(q["id"])), ["q1"])
	assert_eq(picks["quests"]["a4"], [], "a4 was sent on nothing")
	assert_eq((picks["templates"] as Array).size(), sim.data.inventions.size())
	var talk := _chat(sim, "a3")
	assert_true(talk.offers("invent:lost_nerve:a1:q1"))
	assert_false(talk.offers("invent:lost_nerve:a4:q1"), "a4 was never on that job")
	assert_false(talk.offers("invent:drinking:a1:a1"), "with someone else")
	assert_false(talk.offers("invent:drinking:a3:a1"), "not about the listener")
	assert_false(talk.offers("invent"), "the picks are needed")
	assert_false(talk.offers("invent:nothing:a1:"), "an invention there is none of")
	assert_false(_ask(sim, "a3", "invent")["ok"])


# --- Passing on and making up -------------------------------------------------------


func test_news_passed_on_is_the_clerks_version_and_is_new_to_them() -> void:
	var sim := _sim()
	var event := _hurt(sim, false)
	Gossip.clerk_believes(sim, "a2", event, {"condition": "Badly hurt"})
	sim.knowledge.add_rumour(sim.calendar.day, "a2", "", -1, "a1 is badly hurt", {"events": [int(event["id"])]})
	_chat(sim, "a3")
	var result := _ask(sim, "a3", "pass:%d" % int(event["id"]))
	assert_true(result["ok"], str(result.get("error", "")))
	var row := sim.beliefs.latest("a3", int(event["id"]))
	assert_eq(row["from"], EventLog.CLERK)
	assert_eq(row["changes"], {"condition": "Badly hurt"}, "as the clerk had it")
	assert_true(Gossip.is_heard(sim.find_adventurer("a3").memories.back()))
	var transcript: Array = result["conversation"]["transcript"]
	assert_string_contains(str(transcript[transcript.size() - 2]["text"]), "badly hurt", "the clerk says it")


func test_someone_who_was_there_catches_the_clerk_out_in_a_wrong_version() -> void:
	var sim := _sim()
	var event := _hurt(sim, false)
	Gossip.clerk_believes(sim, "a3", event, {"condition": "Badly hurt"})
	sim.knowledge.add_rumour(sim.calendar.day, "a3", "", -1, "a1 is badly hurt", {"events": [int(event["id"])]})
	_chat(sim, "a2")
	assert_true(_ask(sim, "a2", "pass:%d" % int(event["id"]))["ok"])
	assert_false(sim.beliefs.knows("a2", int(event["id"])), "being there, they are told nothing new")
	assert_eq(_caught(sim).size(), 1, "a2 was there and knows better")


func test_an_invention_is_unreal_with_nothing_behind_it_and_travels() -> void:
	var sim := _sim()
	var made := _invent(sim, "a3", "carried_home", "a1", "a2")
	assert_true(Beliefs.is_unreal(int(made["id"])))
	assert_eq(int(made["stands_for"]), 0, "it stands for nothing that happened")
	assert_eq(made["type"], "rescued")
	assert_eq(made["people"], {"a1": "rescuer", "a2": "rescued"})
	assert_true(sim.events.of_type("rescued").is_empty(), "nothing written in the Journal")
	assert_eq(sim.beliefs.latest("a3", int(made["id"]))["from"], EventLog.CLERK)
	var today := Gossip.new_day({})
	Gossip.at_table(sim, sim.find_adventurer("a3"), sim.find_adventurer("a4"), _rng(), today)
	assert_eq(sim.beliefs.chain("a4", int(made["id"])), ["a3", EventLog.CLERK] as Array[String], "passed on like any news")
	assert_true(Gossip.is_heard(sim.find_adventurer("a4").memories.back()))
	var said := RumourWords.say(sim, sim.find_adventurer("a4"), Gossip.believed(sim, "a4", made), 10, "a3", false, _rng())
	assert_string_contains(str(said["text"]), "carried", "in the invention's own words")


func test_every_invention_can_be_made_and_said() -> void:
	var sim := _sim()
	sim._write_event("sent_out", 1, {"a1": "member"}, {"kind": "quest"}, [], "q1")
	for def: Dictionary in sim.data.inventions:
		var with := str({"person": "a2", "quest": "q1"}.get(Inventions.need_of(def), ""))
		var made := Inventions.make(sim, def, "a1", with)
		assert_true(EventLog.is_tellable(str(made["type"])), str(def["id"]))
		assert_false(RumourWords.gist(sim, made).contains("{"), "the gist is filled: %s" % RumourWords.gist(sim, made))
		var said := RumourWords.invented(sim, made, "a4", _rng())
		assert_false(said.is_empty() or said.contains("{"), "retold: %s" % said)
	assert_eq(sim.beliefs.unreal.back()["facts"]["rank"], sim.data.rank_letter(sim.find_adventurer("a1").rank_on_file + 1),
		"an exam a rank above theirs on file")


func test_inventions_are_checked() -> void:
	var good: Dictionary = (GameData.read_json("res://data/talk/inventions.json") as Dictionary).duplicate(true)
	assert_eq(Inventions.validate(good), [] as Array[String])
	var bad: Dictionary = good.duplicate(true)
	bad["inventions"][0]["type"] = "sent_out"
	bad["inventions"][1]["parts"] = {"about": "nobody"}
	bad["inventions"][2]["told"] = ["{person} froze"]
	bad["inventions"][3]["label"] = "Walking out — with someone"
	var problems := Inventions.validate(bad)
	for expected: String in ["not a tellable event type", "the part whom it is about", "{person}", "em or en dash"]:
		assert_true(problems.any(func(p: String) -> bool: return p.contains(expected)), "%s in %s" % [expected, problems])


# --- Quashing -----------------------------------------------------------------------


## a3 heard from a2 that a1 was badly hurt, and told the clerk so.
func _held(sim: Simulation, clerk_knows: bool = false) -> Dictionary:
	var event := _hurt(sim, clerk_knows)
	_told(sim, "a2", "a3", event, {"condition": "Badly hurt"})
	_chat(sim, "a3")
	_ask(sim, "a3", "talk")
	return event


func test_deny_works_on_enough_trust_less_for_each_other_source() -> void:
	var sim := _sim()
	var event := _held(sim)
	var a3 := sim.find_adventurer("a3")
	a3.trust = sim.tuning.get_int("gossip.deny_trust_at")
	assert_true(_ask(sim, "a3", "deny:%d" % int(event["id"]))["ok"])
	assert_true(sim.beliefs.latest("a3", int(event["id"])).has("disbelieved"))
	var memory: Dictionary = a3.memories.filter(func(m: Dictionary) -> bool: return int(m["event"]) == int(event["id"]))[0]
	assert_eq([int(memory["strength"]), int(memory["floor"])], [0, 0], "it no longer pulls on them")
	assert_does_not_have(_ids(_chat(sim, "a3")), "deny:%d" % int(event["id"]), "nothing left to deny")
	# A second source makes it harder.
	var sim2 := _sim()
	var event2 := _held(sim2)
	_told(sim2, "a4", "a3", event2)
	sim2.find_adventurer("a3").trust = sim2.tuning.get_int("gossip.deny_trust_at")
	_ask(sim2, "a3", "deny:%d" % int(event2["id"]))
	assert_false(sim2.beliefs.latest("a3", int(event2["id"])).has("disbelieved"), "heard from two, one denial is not enough")


func test_a_failed_denial_costs_trust_the_second_time() -> void:
	var sim := _sim()
	var event := _held(sim)
	var a3 := sim.find_adventurer("a3")
	a3.trust = sim.tuning.get_int("gossip.deny_trust_at") - 10
	var trust := a3.trust
	var result := Quash.deny(_chat(sim, "a3"), int(event["id"]), "warm")
	assert_false(result["worked"])
	assert_eq(a3.trust, trust, "the first failure costs nothing")
	Quash.deny(_chat(sim, "a3"), int(event["id"]), "warm")
	assert_eq(a3.trust, trust - sim.tuning.get_int("gossip.deny_failed_trust"))
	assert_false(sim.beliefs.is_quashed("a3", int(event["id"])))


func test_correct_needs_a_record_and_sets_them_right_from_the_file() -> void:
	var sim := _sim()
	var event := _held(sim, true)
	var talk := _chat(sim, "a3")
	assert_has(_ids(talk), "correct:%d" % int(event["id"]), "the file has a1 hurt, not badly hurt")
	assert_true(_ask(sim, "a3", "correct:%d" % int(event["id"]))["ok"])
	var row := sim.beliefs.latest("a3", int(event["id"]))
	assert_eq([row["from"], row["changes"], bool(row.get("corrected", false))], [EventLog.CLERK, {}, true])
	assert_false(sim.beliefs.is_quashed("a3", int(event["id"])), "the correction is passed on")
	Gossip.at_table(sim, sim.find_adventurer("a3"), sim.find_adventurer("a4"), _rng(), Gossip.new_day({}))
	assert_eq(sim.beliefs.latest("a4", int(event["id"]))["changes"], {}, "as the file has it")


func test_something_made_up_is_corrected_by_the_roster() -> void:
	var sim := _sim()
	var made := _invent(sim, "a3", "moving_on", "a1")
	var talk := _chat(sim, "a3")
	assert_has(_ids(talk), "correct:%d" % int(made["id"]), "a1 is still on the roster")
	assert_has(_ids(talk), "deny:%d" % int(made["id"]), "the clerk told a3 it")
	assert_does_not_have(_ids(talk), "correct:%d" % int(_invent(sim, "a3", "walking_out", "a1", "a2")["id"]),
		"no file says who is walking out with whom")
	Quash.correct(talk, int(made["id"]), "warm")
	assert_true(sim.beliefs.latest("a3", int(made["id"])).has("disbelieved"), "what never happened, they stop believing")


func test_drop_works_on_liking_and_discipline_and_a_failure_is_told_once_more() -> void:
	var sim := _sim()
	var event := _held(sim)
	var a3 := sim.find_adventurer("a3")
	a3.liking = sim.tuning.get_int("gossip.drop_liking_at")
	assert_true(Quash.drop(_chat(sim, "a3"), int(event["id"]), "warm")["worked"])
	assert_true(sim.beliefs.is_quashed("a3", int(event["id"])))
	assert_true(Gossip.tellable(sim, a3, sim.find_adventurer("a4"), 100.0).is_empty(), "dropped, they no longer pass it on")
	assert_does_not_have(_ids(_chat(sim, "a3")), "drop:%d" % int(event["id"]))
	assert_lt(Memory.memory_pull(a3, sim.calendar.day, sim.tuning), 0.0, "but still believe it")
	var sim2 := _sim()
	var event2 := _held(sim2)
	var b3 := sim2.find_adventurer("a3")
	b3.liking = 60
	b3.temperament_overrides["discipline"] = sim2.tuning.get_int("temperament.undisciplined_at") - 1
	assert_false(Quash.drop(_chat(sim2, "a3"), int(event2["id"]), "warm")["worked"], "undisciplined")
	var weighed := Gossip.tellable(sim2, b3, sim2.find_adventurer("a4"), 0.0)
	assert_eq(int(weighed[0]["score"]), sim2.tuning.get_int("gossip.score.cap"), "all the keener to say it")
	var told := Gossip._tell(sim2, b3, sim2.find_adventurer("a4"), _rng(), Gossip.new_day({}))
	assert_true(bool(told[0]["urged"]), "and they say the clerk did not want it said")
	assert_true(sim2.beliefs.is_quashed("a3", int(event2["id"])), "once")
	assert_true(Gossip.tellable(sim2, b3, sim2.find_adventurer("a5"), 100.0).is_empty())


func test_the_bank_says_when_the_clerk_wanted_it_kept_quiet() -> void:
	var sim := _sim()
	var event := _hurt(sim)
	var said := RumourWords.say(sim, sim.find_adventurer("a3"), Gossip.as_told(event, {}), -20, "a2", false, _rng(), true)
	assert_string_contains(str(said["text"]).to_lower(), "desk")


# --- Being caught ---------------------------------------------------------------


func test_caught_once_per_rumour_and_catcher_when_named() -> void:
	var sim := _sim({"gossip.caught.others_favour_percent": 100, "gossip.share_morale": 0})
	var made := _invent(sim, "a3", "carried_home", "a1", "a2")
	var a1 := sim.find_adventurer("a1")
	var a2 := sim.find_adventurer("a2")
	var before := [a1.morale, a2.trust, a2.morale]
	Gossip.at_table(sim, sim.find_adventurer("a3"), a2, _rng(), Gossip.new_day({}))
	var caught := _caught(sim)
	assert_eq(caught.size(), 1, "a2 knows they were never carried home")
	assert_eq(caught[0]["people"], {"a2": "caught_them", "a1": "about", EventLog.CLERK: "caught"})
	assert_eq(caught[0]["facts"]["kind"], "favourable")
	assert_eq(int(caught[0]["facts"]["rumour"]), int(made["id"]))
	assert_eq(sim.marks_against, 1)
	assert_eq(a1.morale, int(before[0]) + sim.tuning.get_int("gossip.caught.subject_favour_morale"), "it favoured a1")
	assert_eq(a2.trust, int(before[1]) + sim.tuning.get_int("gossip.caught.others_trust"))
	assert_eq(a2.morale, int(before[2]) + sim.tuning.get_int("gossip.caught.others_favour_morale"))
	assert_true(sim.knowledge.knows_event(int(caught[0]["id"])), "the clerk learns of it")
	_told(sim, "a4", "a2", made)
	Gossip.check_caught(sim, a2, made, {}, ["a4", "a3", EventLog.CLERK] as Array[String], _rng())
	assert_eq(_caught(sim).size(), 1, "once per rumour and catcher")


func test_the_chain_must_be_short_its_tellers_still_here_and_the_catcher_know_better() -> void:
	var sim := _sim()
	var made := _invent(sim, "a3", "moving_on", "a1")
	var long_chain: Array[String] = ["a5", "a4", "a3", EventLog.CLERK]
	assert_eq(Gossip.check_caught(sim, sim.find_adventurer("a1"), made, {}, long_chain, _rng()), 0, "one link too long")
	assert_eq(Gossip.check_caught(sim, sim.find_adventurer("a6"), made, {}, ["a3", EventLog.CLERK] as Array[String], _rng()), 0,
		"a6 knows no better")
	sim.find_adventurer("a3").on_roster = false
	assert_eq(Gossip.check_caught(sim, sim.find_adventurer("a1"), made, {}, ["a3", EventLog.CLERK] as Array[String], _rng()), 0,
		"a3 has left, so the trail goes cold")
	sim.find_adventurer("a3").on_roster = true
	assert_gt(Gossip.check_caught(sim, sim.find_adventurer("a1"), made, {}, ["a4", "a3", EventLog.CLERK] as Array[String], _rng()), 0,
		"three links, all still here")


func test_an_unkind_rumour_costs_its_subject_and_the_loss_fades_a_point_a_week() -> void:
	var sim := _sim()
	var made := _invent(sim, "a3", "moving_on", "a1")
	var a1 := sim.find_adventurer("a1")
	var start := [a1.trust, a1.liking, a1.loyalty]
	Gossip.check_caught(sim, a1, made, {}, ["a3", EventLog.CLERK] as Array[String], _rng())
	var trust := sim.tuning.get_int("gossip.caught.subject_trust")
	var liking := sim.tuning.get_int("gossip.caught.subject_liking")
	assert_eq([a1.trust, a1.liking, a1.loyalty], [int(start[0]) + trust, int(start[1]) + liking,
		int(start[2]) + sim.tuning.get_int("gossip.caught.subject_loyalty")])
	assert_eq(a1.owed_back, {"trust": -trust, "liking": -liking})
	Gossip.repay_week(sim)
	assert_eq([a1.trust, a1.liking], [int(start[0]) + trust + 1, int(start[1]) + liking + 1])
	for i: int in range(10):
		Gossip.repay_week(sim)
	assert_eq([a1.trust, a1.liking], [start[0], start[1]], "repaid, and no more")
	assert_eq(a1.owed_back, {})
	assert_eq(a1.loyalty, int(start[2]) + sim.tuning.get_int("gossip.caught.subject_loyalty"), "loyalty does not come back")


func test_news_of_it_costs_whoever_hears_it() -> void:
	var sim := _sim()
	var made := _invent(sim, "a3", "moving_on", "a1")
	var caught_id := Gossip.check_caught(sim, sim.find_adventurer("a1"), made, {}, ["a3", EventLog.CLERK] as Array[String], _rng())
	var caught := sim.events.find(caught_id)
	assert_true(EventLog.is_tellable(Gossip.CAUGHT))
	var a5 := sim.find_adventurer("a5")
	var trust := a5.trust
	sim.beliefs.tell("a1", "a5", caught, sim.calendar.day)
	Gossip.hear(sim, sim.find_adventurer("a1"), a5, caught, Gossip.new_day({}), _rng())
	assert_eq(a5.trust, trust + sim.tuning.get_int("gossip.caught.others_trust"))
	assert_eq(a5.owed_back, {"trust": -sim.tuning.get_int("gossip.caught.others_trust")})
	assert_does_not_have(_ids(_chat(sim, "a6")), "pass:%d" % caught_id, "the clerk does not pass on being caught")


func test_the_week_repays_what_is_owed() -> void:
	var sim := _sim()
	var a1 := sim.find_adventurer("a1")
	a1.trust = 40
	a1.owed_back = {"trust": 2}
	H.end_days_until(sim, sim.calendar.day + 7)
	assert_eq(a1.owed_back.get("trust", 0), 1, "a week's end gave a point back")
