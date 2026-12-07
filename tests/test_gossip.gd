extends GutTest
## Gossip between people (design 1, build brief section 5): news passes at
## the hall's tables from someone who remembers it to someone who does not
## know it, may drift on a retelling in its soft facts only, and is never
## read as first-hand by anyone told of it.

const H := preload("res://tests/helpers.gd")
## Every rumour that is weighed passes, so a test can say what passes.
const ALWAYS := {"gossip.enabled": true, "gossip.base_percent": 100, "gossip.score.cap": 100, "gossip.score.discreet": 0}


func _sim(overrides: Dictionary = {}, people: Array = []) -> Simulation:
	var all := ALWAYS.duplicate()
	all.merge(overrides, true)
	if people.is_empty():
		people = [H.adventurer("a1", "Fighter", "D"), H.adventurer("a2", "Cleric", "D"), H.adventurer("a3", "Rogue", "D"),
			H.adventurer("a4", "Monk", "D")]
	return H.quiet_sim({}, people, all)


## a1 hurt on the job, a2 there to see it, blamed on a2 if blame is given.
func _hurt(sim: Simulation, condition: String = "Hurt", blame: String = "") -> Dictionary:
	var facts := {"condition": condition}
	if not blame.is_empty():
		facts["blame"] = blame
	var id := sim._write_event("hurt", 3, {"a1": "hurt", "a2": "saw"}, facts, ["a2"], "q1")
	return sim.events.find(id)


func _memory_of(person: Adventurer, event: Dictionary) -> Dictionary:
	for memory: Dictionary in person.memories:
		if int(memory["event"]) == int(event["id"]):
			return memory
	return {}


## The listener is told by the teller, in this version, and forms the memory.
func _told(sim: Simulation, teller: String, listener: String, event: Dictionary, changes: Dictionary = {}) -> Dictionary:
	sim.beliefs.tell(teller, listener, event, sim.calendar.day, changes, Gossip.truth_of(event, changes))
	return Gossip.form_heard(sim, sim.find_adventurer(listener), event)


func _rng(seed_value: int = 1) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


# --- Second-hand is never read as first-hand (5.2) ---------------------------------


func test_a_heard_memory_is_marked_heard_and_measured_by_whom_it_is_about() -> void:
	var sim := _sim({}, [H.adventurer("a1", "Fighter", "D"), H.adventurer("a2", "Cleric", "D"),
		H.adventurer("fond", "Rogue", "D", {"chemistry": {"a1": 8}}), H.adventurer("cold", "Monk", "D", {"chemistry": {"a1": -5}})])
	var event := _hurt(sim)
	var fond := _told(sim, "a2", "fond", event)
	var cold := _told(sim, "a2", "cold", event)
	assert_eq(fond["via"], "heard")
	assert_eq(fond["part"], EventLog.HEARD_PART)
	assert_gt(int(fond["strength"]), int(cold["strength"]), "news of a friend lands harder than news of someone disliked")
	assert_eq(str(DebugView.memory_rows(sim, sim.find_adventurer("fond"))[0]["via"]), "heard", "the inspector shows it as heard")


func test_nothing_a_person_says_changes_when_the_truth_does() -> void:
	var said: Array = []
	for truth: String in ["Hurt", "Badly hurt"]:
		var sim := _sim()
		var event := _hurt(sim)
		_told(sim, "a2", "a3", event, {"condition": "Badly hurt"})
		(sim.events.find(int(event["id"]))["facts"] as Dictionary)["condition"] = truth
		var view: Dictionary = sim.talk("a3")["conversation"]
		view = sim.ask("adventurer:a3", "talk", "warm")["conversation"]
		var talk := HallTalk.new(sim, sim.find_adventurer("a3"), sim.conversations["adventurer:a3"])
		said.append([str(view["transcript"][view["transcript"].size() - 1]["text"]),
			talk._person("a1", "warm").map(func(line: Dictionary) -> String: return str(line["text"]))])
	assert_eq_deep(said[0], said[1])
	assert_string_contains(str(said[0][0]), "badly hurt", "they say it as they had it")


func test_nobody_opens_with_news_they_were_told() -> void:
	var sim := _sim({"gossip.share_morale": 0})
	var event := sim.events.find(sim._write_event("died", 5, {"a1": "died", "a2": "saw"}, {}, ["a2"], "q1"))
	sim.find_adventurer("a1").alive = false
	var memory := _told(sim, "a2", "a3", event)
	memory["strength"] = 100
	var a3 := sim.find_adventurer("a3")
	assert_true(HallTalk.opener_memory(a3, sim.calendar.day, sim.tuning, sim.knowledge.told_by("a3")).is_empty())
	var row: Dictionary = sim.view()["hall"].filter(func(r: Dictionary) -> bool: return r["id"] == "a3")[0]
	assert_false(row["has_word"], "second-hand news never lights the mark")


func test_heard_news_is_never_a_grievance() -> void:
	var sim := _sim()
	var event := sim.events.find(sim._write_event("pressed_on", 3, {"a1": "pressed_on", "a2": "member"}, {"went_badly": true},
		["a2"], "q1"))
	_told(sim, "a2", "a3", event)
	assert_true(HallLife.has_grievance(sim, sim.find_adventurer("a2"), sim.find_adventurer("a1")), "a2 was there")
	assert_false(HallLife.has_grievance(sim, sim.find_adventurer("a3"), sim.find_adventurer("a1")), "a3 only heard of it")


func test_knowing_of_a_loss_is_enough_to_need_comfort_and_it_pulls_on_morale() -> void:
	var sim := _sim()
	var event := sim.events.find(sim._write_event("died", 5, {"a1": "died", "a2": "saw"}, {}, ["a2"], "q1"))
	sim.find_adventurer("a1").alive = false
	var a3 := sim.find_adventurer("a3")
	var before := Memory.memory_pull(a3, sim.calendar.day, sim.tuning)
	_told(sim, "a2", "a3", event)
	assert_true(HallLife.needs_comfort(sim, a3))
	assert_lt(Memory.memory_pull(a3, sim.calendar.day, sim.tuning), before)


## A friend's death heard of keeps the floor a friend's death has (brief 5.2),
## so it is still told. A break-up is defining only for the two in it: news
## of one, however bitter, fades like any other.
func test_a_friends_death_heard_of_keeps_its_floor_and_a_break_up_heard_of_has_none() -> void:
	var sim := _sim({}, [H.adventurer("a1", "Fighter", "D"), H.adventurer("a2", "Cleric", "D"),
		H.adventurer("a3", "Rogue", "D", {"chemistry": {"a1": 8}}), H.adventurer("a4", "Monk", "D")])
	var died := sim.events.find(sim._write_event("died", 5, {"a1": "died", "a2": "saw"}, {}, ["a2"], "q1"))
	var grief := _told(sim, "a2", "a3", died)
	assert_eq(int(grief["floor"]), mini(sim.tuning.get_int("memory.floor.friend_died"), int(grief["strength"])))
	assert_gt(int(grief["floor"]), 0)
	var broke := sim.events.find(sim._write_event("broke_up", 5, {"a1": "left_them", "a2": "was_left"}, {"was": "partners"}, [], "", false))
	assert_eq(int(_told(sim, "a1", "a4", broke)["floor"]), 0)


func test_a_quest_is_answered_only_from_having_been_on_it() -> void:
	var sim := _sim()
	var id := sim._write_event("quest_returned", 2, {"a1": "member", "clerk": "debriefed"},
		{"tier": "disaster", "tier_name": "Disaster", "tags": [], "hidden": []}, ["a1"], "q1")
	_told(sim, "a1", "a3", sim.events.find(id))
	sim.talk("a3")
	var talk := HallTalk.new(sim, sim.find_adventurer("a3"), sim.conversations["adventurer:a3"])
	var lines := talk._quest("q1", "warm")
	assert_eq(lines.size(), 1)
	assert_true((lines[0]["refs"] as Dictionary).get("events", []).is_empty(), "nothing of theirs to tell: %s" % lines[0]["text"])


func test_news_of_someone_is_told_as_a_rumour_naming_its_source() -> void:
	var sim := _sim()
	var event := _hurt(sim)
	_told(sim, "a2", "a3", event)
	sim.talk("a3")
	var talk := HallTalk.new(sim, sim.find_adventurer("a3"), sim.conversations["adventurer:a3"])
	var lines := talk._person("a1", "warm")
	var rumour: Dictionary = lines[lines.size() - 1]
	assert_string_starts_with(str(rumour["line_id"]), "generic.rumour.hurt", "a rumour line, not one for someone who was there")
	assert_string_contains(str(rumour["text"]), sim.find_adventurer("a2").name.split(" ")[0])
	assert_true(bool(rumour["refs"]["rumour"]))


# --- The telling step (5.4) ---------------------------------------------------------


func test_a_rumour_passes_only_from_someone_who_remembers_it_to_someone_who_does_not_know_it() -> void:
	var sim := _sim()
	var event := _hurt(sim)
	var today := Gossip.new_day({})
	Gossip.at_table(sim, sim.find_adventurer("a1"), sim.find_adventurer("a2"), _rng(), today)
	assert_true(sim.beliefs.about(int(event["id"])).is_empty(), "both were there")
	Gossip.at_table(sim, sim.find_adventurer("a3"), sim.find_adventurer("a4"), _rng(), today)
	assert_true(sim.beliefs.about(int(event["id"])).is_empty(), "neither has anything to tell")
	Gossip.at_table(sim, sim.find_adventurer("a2"), sim.find_adventurer("a3"), _rng(), today)
	var rows := sim.beliefs.about(int(event["id"]))
	assert_eq(rows.size(), 1)
	assert_eq(rows[0]["how"], "gossip")
	assert_eq(rows[0]["from"], "a2")
	assert_eq(rows[0]["knower"], "a3")
	assert_eq(str(_memory_of(sim.find_adventurer("a3"), event)["via"]), "heard")
	Gossip.at_table(sim, sim.find_adventurer("a2"), sim.find_adventurer("a3"), _rng(2), today)
	assert_eq(sim.beliefs.about(int(event["id"])).size(), 1, "nobody is told what they already know")
	assert_eq_deep(sim.beliefs.chain("a3", int(event["id"])), ["a2"] as Array[String])


func test_nobody_tells_more_than_their_share_and_a_faded_memory_is_not_passed_on() -> void:
	var sim := _sim()
	for i: int in range(4):
		_hurt(sim)
	var today := Gossip.new_day({})
	Gossip.at_table(sim, sim.find_adventurer("a2"), sim.find_adventurer("a3"), _rng(), today)
	assert_eq(sim.beliefs.of("a3").size(), sim.tuning.get_int("gossip.tells_per_day"))
	Gossip.at_table(sim, sim.find_adventurer("a2"), sim.find_adventurer("a4"), _rng(), today)
	assert_eq(sim.beliefs.of("a4").size(), 0, "a2 has told all they will today")
	var faded := _sim()
	_hurt(faded)
	for memory: Dictionary in faded.find_adventurer("a2").memories:
		memory["strength"] = 10
		memory["floor"] = 0
	Gossip.at_table(faded, faded.find_adventurer("a2"), faded.find_adventurer("a3"), _rng(), Gossip.new_day({}))
	assert_eq(faded.beliefs.of("a3").size(), 0)


## What each person has to pass on is kept from day to day
## (Gossip.news_of): on every day it is exactly what a fresh look over all
## their memories finds, strong enough to tell and of something told, as new
## memories come; and each one is dropped on the first day it is too weak to
## tell (Gossip.fades_on), with the bar for small news off and on.
func test_the_news_kept_from_day_to_day_is_what_a_fresh_look_finds() -> void:
	for overrides: Dictionary in [{}, {"gossip.small_news.juice_below": 4}]:
		_check_news_kept(_sim(overrides))


func _check_news_kept(sim: Simulation) -> void:
	var a3 := sim.find_adventurer("a3")
	var rng := _rng(5)
	var start := sim.calendar.day
	var wrong: Array[String] = []
	for day: int in range(start, start + 120):
		sim.calendar.day = day
		if day - start < 30 and (day - start) % 3 == 0:
			for i: int in 3:
				var memory := _told(sim, "a2", "a3", _hurt(sim, "Badly hurt" if i == 0 else "Hurt"))
				memory["strength"] = rng.randi_range(0, 100)
				memory["half_life"] = rng.randi_range(1, 30)
				memory["floor"] = 20 if rng.randi_range(1, 6) == 1 else rng.randi_range(0, 10)
				memory["learned"] = day + rng.randi_range(-4, 4)
				memory["valence"] = rng.randi_range(-20, 20)
		var fresh: Array[int] = []
		for at: int in range(a3.memories.size()):
			var memory: Dictionary = a3.memories[at]
			var event := Gossip.event_of(sim, int(memory["event"]))
			if EventLog.is_tellable(str(event["type"])) \
					and Memory.effective(memory, day) >= Gossip.told_below(sim.tuning, memory, event):
				fresh.append(at)
		var kept: Array[int] = []
		for news: Dictionary in Gossip.news_of(sim, a3):
			kept.append(int(news["at"]))
			var below := Gossip.told_below(sim.tuning, news["memory"], news["event"])
			var fades := int(news["fades"])
			if fades == Gossip.NEVER:
				if float(news["memory"]["floor"]) < below:
					wrong.append("day %d: memory %d is never dropped, under its floor" % [day, int(news["at"])])
			elif Memory.effective(news["memory"], fades) >= below or Memory.effective(news["memory"], fades - 1) < below:
				wrong.append("day %d: memory %d is not dropped on day %d" % [day, int(news["at"]), fades])
		if kept != fresh:
			wrong.append("day %d: kept %s, a fresh look finds %s" % [day, kept, fresh])
	assert_eq(wrong, [] as Array[String])
	assert_gt(a3.memories.size(), 20)
	assert_true(Gossip.news_of(sim, a3).size() < a3.memories.size(), "by the end some have faded")
	Gossip.forget_news(a3)
	sim.calendar.day = start + 5
	assert_gt(Gossip.news_of(sim, a3).size(), 0, "looked at afresh, as on an earlier day")


## Small news (juice under gossip.small_news.juice_below) is passed on only
## while it sits with the teller at gossip.small_news.told_at, and if they
## took it badly at gossip.small_news.bad_told_at; big news while it is
## remembered at all (memory.faded_below).
func test_small_news_is_passed_on_while_fresh_and_small_bad_news_while_fresher() -> void:
	var sim := _sim({"gossip.small_news.juice_below": 4})
	var tuning := sim.tuning
	var bad := tuning.get_float("gossip.small_news.bad_told_at")
	var small := tuning.get_float("gossip.small_news.told_at")
	assert_gt(bad, small, "bad news is held to the higher bar")
	assert_gt(small, tuning.get_float("memory.faded_below"))
	var hurt := _hurt(sim)
	var died := sim.events.find(sim._write_event("died", 5, {"a1": "died", "a2": "saw"}, {}, ["a2"], "q1"))
	assert_lt(EventLog.juice("hurt"), 4)
	assert_gte(EventLog.juice("died"), 4)
	var cases := [
		[hurt, -10, bad, "small news taken badly"],
		[hurt, 10, small, "small news taken well"],
		[died, -30, tuning.get_float("memory.faded_below"), "big news"],
	]
	for row: Array in cases:
		var memory := {"valence": row[1], "strength": 50, "floor": 0, "half_life": 10, "learned": 0}
		assert_eq(Gossip.told_below(tuning, memory, row[0]), float(row[2]), str(row[3]))
	assert_eq(Gossip.told_below(_sim().tuning, {"valence": -10}, hurt),
		tuning.get_float("memory.faded_below"), "with the bar off, only fading counts")
	# A teller who holds small bad news just under the bar does not pass it
	# on; just over it, they do.
	for strength: int in [int(bad) - 1, int(bad) + 1]:
		var told := _sim({"gossip.small_news.juice_below": 4})
		var memory := _memory_of(told.find_adventurer("a2"), _hurt(told))
		memory["strength"] = strength
		memory["floor"] = 0
		memory["learned"] = told.calendar.day
		assert_lt(int(memory["valence"]), 0, "seeing someone hurt is bad news")
		Gossip.at_table(told, told.find_adventurer("a2"), told.find_adventurer("a3"), _rng(), Gossip.new_day({}))
		assert_eq(told.beliefs.of("a3").size(), 1 if strength > bad else 0, "held at %d" % strength)


func test_the_score_follows_bond_temper_juice_and_freshness() -> void:
	var sim := _sim({"gossip.base_percent": 10, "gossip.score.cap": 85, "gossip.score.discreet": 20}, [
		H.adventurer("a1", "Fighter", "D"), H.adventurer("a2", "Cleric", "D"), H.adventurer("a3", "Rogue", "D"),
		H.adventurer("chatty", "Monk", "D", {"temperament": {"sociability": 90, "discipline": 10}}),
		H.adventurer("close", "Monk", "D", {"temperament": {"sociability": 10, "discipline": 90}})])
	var hurt := _hurt(sim)
	var signed := sim.events.find(sim._write_event("signed_on", 3, {"a3": "signed", "clerk": "signed_them"}, {}, [], ""))
	var a2 := sim.find_adventurer("a2")
	var a3 := sim.find_adventurer("a3")
	var memory := _memory_of(a2, hurt)
	assert_gt(Gossip.score_of(sim, a2, memory, hurt, 80.0, a3), Gossip.score_of(sim, a2, memory, hurt, 0.0, a3), "bond")
	var heard_by_chatty := _told(sim, "a2", "chatty", hurt)
	var heard_by_close := _told(sim, "a2", "close", hurt)
	assert_gt(Gossip.score_of(sim, sim.find_adventurer("chatty"), heard_by_chatty, hurt, 0.0, null),
		Gossip.score_of(sim, sim.find_adventurer("close"), heard_by_close, hurt, 0.0, null),
		"the sociable and undisciplined pass more on")
	assert_gt(Gossip.score_of(sim, a2, memory, hurt, 0.0, null), Gossip.score_of(sim, a3, _memory_of(a3, signed), signed, 0.0, null),
		"a hurt is juicier than a signing of the same size")
	var stale := memory.duplicate()
	stale["learned"] = -60
	assert_gt(Gossip.score_of(sim, a2, memory, hurt, 0.0, a3), Gossip.score_of(sim, a2, stale, hurt, 0.0, a3), "fresh news")
	assert_eq(Gossip.score_of(sim, a2, memory, hurt, 100.0, sim.find_adventurer("a1")), 0,
		"bad news is not said to the face of the one it is about")


## Close to home is news of someone both have been on a job with or are
## anything to, or of the listener's own friend: not of anyone on the roster.
func test_news_is_close_to_home_only_of_someone_known() -> void:
	var sim := _sim({"gossip.base_percent": 0, "gossip.score.cap": 100})
	var hurt := _hurt(sim)
	var a2 := sim.find_adventurer("a2")
	var memory := _memory_of(a2, hurt)
	var stranger := Gossip.score_of(sim, a2, memory, hurt, 0.0, sim.find_adventurer("a3"))
	sim.quests_together[Chemistry.pair_key("a1", "a2")] = 1
	sim.quests_together[Chemistry.pair_key("a1", "a3")] = 2
	var both_know := Gossip.score_of(sim, a2, memory, hurt, 0.0, sim.find_adventurer("a3"))
	assert_eq(both_know - stranger, sim.tuning.get_int("gossip.score.close_to_home"), "both have been out with a1")
	sim.relations.pair_of("a1", "a4")["kind"] = "rivals"
	assert_eq(Gossip.score_of(sim, a2, memory, hurt, 0.0, sim.find_adventurer("a4")), both_know, "a1 is a4's rival")


func test_bad_news_may_be_said_to_a_friends_face() -> void:
	var sim := _sim({}, [H.adventurer("a1", "Fighter", "D", {"chemistry": {"a2": 10}}),
		H.adventurer("a2", "Cleric", "D", {"chemistry": {"a1": 10}}), H.adventurer("a3", "Rogue", "D")])
	var hurt := _hurt(sim)
	sim.relations.pair_of("a1", "a2")["kind"] = "close_friends"
	assert_gt(Gossip.score_of(sim, sim.find_adventurer("a2"), _memory_of(sim.find_adventurer("a2"), hurt), hurt, 50.0,
		sim.find_adventurer("a1")), 0)


# --- Drift (5.5) ----------------------------------------------------------------------


func test_someone_who_was_there_tells_it_as_it_was() -> void:
	var sim := _sim({"gossip.exaggerate_percent": 100, "gossip.wrong_person_percent": 100})
	var event := _hurt(sim)
	for i: int in range(20):
		assert_eq_deep(Gossip.drift(sim, sim.find_adventurer("a2"), _memory_of(sim.find_adventurer("a2"), event), event, _rng(i)), {})


func test_a_retelling_exaggerates_along_the_scale_and_blame_stays_on_the_job() -> void:
	var sim := _sim({"gossip.exaggerate_percent": 100, "gossip.wrong_person_percent": 100}, [
		H.adventurer("a1", "Fighter", "D"), H.adventurer("a2", "Cleric", "D"), H.adventurer("a3", "Rogue", "D"),
		H.adventurer("a4", "Monk", "D"), H.adventurer("a5", "Monk", "D")])
	var id := sim._write_event("hurt", 2, {"a1": "hurt", "a2": "saw", "a4": "saw"}, {"condition": "Hurt", "blame": "a2"},
		["a2", "a4"], "q1")
	var event := sim.events.find(id)
	var memory := _told(sim, "a2", "a3", event)
	for i: int in range(20):
		var changes := Gossip.drift(sim, sim.find_adventurer("a3"), memory, event, _rng(i))
		assert_eq(int(changes["size"]), 3)
		assert_eq(changes["condition"], "Badly hurt", "one step up the scale")
		assert_eq(changes["blame"], "a4", "only someone else who was on the job")
		for fact: String in changes:
			assert_true(EventLog.is_soft("hurt", fact), fact)
	_told(sim, "a3", "a5", event, {"condition": "Badly hurt", "size": 5})
	var top := Gossip.drift(sim, sim.find_adventurer("a5"), _memory_of(sim.find_adventurer("a5"), event), event, _rng())
	assert_eq(top["condition"], "Badly hurt", "nothing above the top of the scale")
	assert_eq(int(top["size"]), 5)
	var odd := sim.events.find(sim._write_event("hurt", 2, {"a1": "hurt", "a2": "saw"}, {"condition": "Bruised"}, ["a2"], "q1"))
	var told := _told(sim, "a2", "a4", odd)
	assert_false(Gossip.drift(sim, sim.find_adventurer("a4"), told, odd, _rng()).has("condition"), "a value off the scale is left alone")


func test_a_retelling_can_give_the_wrong_reason_from_the_types_list() -> void:
	var sim := _sim({"gossip.wrong_reason_percent": 100, "gossip.exaggerate_percent": 0})
	var event := sim.events.find(sim._write_event("left_guild", 4, {"a1": "left", "a2": "in_hall"}, {"reason": "grief", "why": ""},
		["a2"]))
	var memory := _told(sim, "a2", "a3", event)
	for i: int in range(10):
		var changes := Gossip.drift(sim, sim.find_adventurer("a3"), memory, event, _rng(i))
		assert_ne(changes["reason"], "grief")
		assert_has(EventLog.reasons_of("left_guild"), changes["reason"])


func test_blame_never_moves_on_news_from_town() -> void:
	var sim := _sim({"gossip.wrong_person_percent": 100})
	var event := sim.events.find(sim._write_event("hurt", 2, {"a1": "hurt", "a2": "saw"}, {"condition": "Hurt", "where": "town"},
		["a2"]))
	var memory := _told(sim, "a2", "a3", event)
	assert_false(Gossip.drift(sim, sim.find_adventurer("a3"), memory, event, _rng()).has("blame"))


# --- Hearing it (5.6) --------------------------------------------------------------------


func test_a_listener_is_moved_only_by_the_onlookers_rules() -> void:
	var sim := _sim({"gossip.share_liking": 0}, [H.adventurer("a1", "Fighter", "D"), H.adventurer("a2", "Cleric", "D"),
		H.adventurer("kind", "Rogue", "D", {"temperament": {"empathy": 80}})])
	var event := _hurt(sim)
	var kind := sim.find_adventurer("kind")
	var before := int(kind.relations["a1"]["liking"])
	sim.beliefs.tell("a2", "kind", event, sim.calendar.day)
	Gossip.hear(sim, sim.find_adventurer("a2"), kind, event, Gossip.new_day({}))
	assert_eq(int(kind.relations["a1"]["liking"]) - before, 1, "felt for them, at half what seeing it would do")


func test_a_rival_in_town_for_a_rise_in_rank_is_not_moved_again_on_hearing_of_it() -> void:
	var sim := _sim({"gossip.share_liking": 0})
	sim.relations.pair_of("a1", "a3")["kind"] = "rivals"
	var a3 := sim.find_adventurer("a3")
	var event := sim.events.find(sim._write_event("rose_a_rank", 2, {"a1": "grew"}, {}, []))
	var liking := int(a3.relations["a1"]["liking"])
	var respect := int(a3.relations["a1"]["respect"])
	sim.beliefs.tell("a2", "a3", event, sim.calendar.day)
	Gossip.hear(sim, sim.find_adventurer("a2"), a3, event, Gossip.new_day({}))
	assert_eq(int(a3.relations["a1"]["liking"]), liking)
	assert_eq(int(a3.relations["a1"]["respect"]), respect)


func test_sharing_lifts_a_pair_once_a_day() -> void:
	var sim := _sim()
	_hurt(sim)
	_hurt(sim)
	var a2 := sim.find_adventurer("a2")
	var a3 := sim.find_adventurer("a3")
	var morale := a3.morale
	var liking := int(a3.relations["a2"]["liking"])
	Gossip.at_table(sim, a2, a3, _rng(), Gossip.new_day({}))
	assert_eq(sim.beliefs.of("a3").size(), 2, "two told")
	assert_eq(a3.morale - morale, sim.tuning.get_int("gossip.share_morale"), "one lift for the day")
	assert_eq(int(a3.relations["a2"]["liking"]) - liking, sim.tuning.get_int("gossip.share_liking"))


# --- The hall (5.4, 5.7) -------------------------------------------------------------------


func _hall_day(overrides: Dictionary) -> Dictionary:
	var sim := _hall_sim(overrides)
	sim.calendar.day += 1
	return HallLife.run(sim)


## a1 and a2, fond and sociable, sit together; a1 saw a3 die.
func _hall_sim(overrides: Dictionary = {}) -> Simulation:
	var sim := _sim(overrides, [H.adventurer("a1", "Fighter", "D", {"temperament": {"sociability": 80}, "chemistry": {"a2": 8}}),
		H.adventurer("a2", "Cleric", "D", {"temperament": {"sociability": 80}, "chemistry": {"a1": 8}}),
		H.adventurer("a3", "Rogue", "D")])
	sim.events.find(sim._write_event("died", 5, {"a3": "died", "a1": "saw"}, {}, ["a1"], "q1"))
	sim.find_adventurer("a3").alive = false
	return sim


## The day's tells are counted on the simulation from the morning
## (town-build-brief 6.5), and the hall uses that count: someone who has
## told their share today tells nothing more there.
func test_the_days_share_of_tells_is_kept_on_the_simulation() -> void:
	var sim := _hall_sim()
	var died := int(sim.events.of_type("died")[0]["id"])
	sim.end_day()
	assert_true(sim.beliefs.knows("a2", died), "a1 told a2 in the hall")
	assert_eq(int(sim.telling["tells"].get("a1", 0)), 1, "and the simulation counted it")
	var spent_sim := _hall_sim()
	spent_sim.calendar.day += 1
	var spent := Gossip.new_day(spent_sim._time_together())
	spent["tells"]["a1"] = spent_sim.tuning.get_int("gossip.tells_per_day")
	HallLife.run(spent_sim, true, spent)
	assert_false(spent_sim.beliefs.knows("a2", died), "a1 had told their share today already")


func test_with_gossip_off_the_hall_is_what_it_was() -> void:
	var off := _hall_day({"gossip.enabled": false})
	var none_pass := _hall_day({"gossip.base_percent": 0, "gossip.score.cap": 0})
	assert_eq_deep(none_pass["exchanges"], off["exchanges"])
	assert_eq(none_pass["rng_state"], off["rng_state"])


func test_a_juicy_rumour_becomes_the_exchange_and_the_pair_still_makes_its_draws() -> void:
	var replaced := _hall_day({})
	var kept := _hall_day({"gossip.exchange_juice_at": 6})
	assert_eq(str(replaced["exchanges"][0]["interaction"]), "gossip")
	assert_eq(str(replaced["exchanges"][0]["parts"][0]), "teller")
	assert_ne(str(kept["exchanges"][0]["interaction"]), "gossip")
	assert_eq(replaced["rng_state"], kept["rng_state"], "the same draws from the hall's generator either way")


func test_an_overheard_rumour_is_held_from_the_teller_and_recall_shows_it() -> void:
	var sim := _sim({}, [H.adventurer("a1", "Fighter", "D", {"temperament": {"sociability": 80}, "chemistry": {"a2": 8}}),
		H.adventurer("a2", "Cleric", "D", {"temperament": {"sociability": 80}, "chemistry": {"a1": 8}}),
		H.adventurer("a3", "Rogue", "D")])
	var event := sim.events.find(sim._write_event("died", 5, {"a3": "died", "a1": "saw"}, {}, ["a1"], "q1"))
	sim.find_adventurer("a3").alive = false
	sim.end_day()
	var index := -1
	for i: int in range(sim.hall_exchanges.size()):
		if str(sim.hall_exchanges[i]["interaction"]) == "gossip" and bool(sim.hall_exchanges[i].get("audible", false)):
			index = i
	assert_gt(index, -1, "a gossip exchange to overhear")
	var view: Dictionary = sim.overhear(sim.calendar.day, index)["conversation"]
	var words := " ".join(PackedStringArray((view["transcript"] as Array).map(func(l: Dictionary) -> String: return str(l["text"]))))
	assert_string_contains(words, sim.find_adventurer("a3").name.split(" ")[0], "the rumour is in what they say")
	var held := sim.beliefs.about(int(event["id"])).filter(func(row: Dictionary) -> bool: return row["knower"] == EventLog.CLERK)
	assert_eq(held.size(), 1)
	assert_eq(held[0]["from"], "a1")
	assert_eq(held[0]["how"], "gossip")
	var entries := sim.knowledge.bearing_on({"events": [int(event["id"])]})
	assert_true(entries.any(func(entry: Dictionary) -> bool: return entry["how"] == "rumour" and entry["from"] == "a1"))
	for entry: Dictionary in entries:
		assert_false(str(entry["words"]).contains("true") or str(entry["words"]).contains("false"))


# --- The clerk hears it (5.9) ----------------------------------------------------------------


func test_whats_the_talk_tells_the_clerk_a_rumour_once_with_its_source() -> void:
	var sim := _sim()
	var event := _hurt(sim)
	_told(sim, "a2", "a3", event)
	sim.talk("a3")
	var view: Dictionary = sim.ask("adventurer:a3", "talk", "warm")["conversation"]
	var lines: Array = (sim.conversations["adventurer:a3"] as Conversation).transcript
	var said: Dictionary = lines[lines.size() - 1]
	assert_string_starts_with(str(said.get("line_id", "")), "generic.rumour.hurt")
	assert_string_contains(str(said["text"]), "Hurt".to_lower())
	var held := sim.beliefs.about(int(event["id"])).filter(func(row: Dictionary) -> bool: return row["knower"] == EventLog.CLERK)
	assert_eq(held.size(), 1)
	assert_eq(held[0]["from"], "a3")
	var recall: Array = sim.recall("adventurer:a3", view["transcript"].size() - 1)["entries"]
	assert_true(recall.any(func(entry: Dictionary) -> bool: return entry["how"] == "report"), "beside what the report said")
	var rumours := sim.knowledge.entries.filter(func(entry: Dictionary) -> bool: return entry["how"] == "rumour")
	assert_eq(rumours.size(), 1, "one entry for one rumour told")
	sim.ask("adventurer:a3", "talk", "warm")
	said = lines[lines.size() - 1]
	assert_false(str(said.get("line_id", "")).begins_with("generic.rumour."), "told once, not again: %s" % said["text"])


func test_a_faded_drifted_rumour_is_still_told_as_drifted() -> void:
	var sim := _sim()
	var event := _hurt(sim)
	var memory := _told(sim, "a2", "a3", event, {"condition": "Badly hurt"})
	memory["strength"] = 16
	memory["floor"] = 0
	H.end_days(sim, 10)
	assert_true(Memory.is_faded(memory, sim.calendar.day, sim.tuning))
	var as_believed := Gossip.believed(sim, "a3", event)
	assert_eq(as_believed["facts"]["condition"], "Badly hurt", "no pruning: the drifted version is kept, never the truth")
	var said := RumourWords.say(sim, sim.find_adventurer("a3"), as_believed, int(memory["valence"]), "a2", false, _rng())
	assert_string_contains(str(said["text"]), "badly hurt")


# --- Anyone, not only adventurers (town-build-brief 6.2) -------------------------------


## Someone who is neither an adventurer nor staff, as a townsperson will be:
## a bare Person with feelings both ways toward everyone on the roster.
func _stranger(sim: Simulation, id: String = "wenna") -> Person:
	var person := Person.new()
	person.id = id
	person.name = "Wenna Hobb"
	person.people = "human"
	person.age = 40
	for adventurer: Adventurer in sim.adventurers:
		person.relations[adventurer.id] = {"liking": 20, "trust": 50, "respect": 50, "attraction": 0}
		adventurer.relations[id] = {"liking": 20, "trust": 50, "respect": 50, "attraction": 0}
	return person


func _heard_memory(person: Person, event: Dictionary) -> Dictionary:
	for memory: Dictionary in person.memories:
		if int(memory["event"]) == int(event["id"]) and Gossip.is_heard(memory):
			return memory
	return {}


func test_someone_who_is_not_an_adventurer_hears_news_and_passes_it_on() -> void:
	var sim := _sim()
	var event := _hurt(sim)
	var wenna := _stranger(sim)
	var a2 := sim.find_adventurer("a2")
	var a3 := sim.find_adventurer("a3")
	var morale := wenna.morale
	var today := Gossip.new_day({})
	Gossip.meet(sim, a2, wenna, _rng(), today)
	assert_true(sim.beliefs.knows("wenna", int(event["id"])), "told by a2")
	assert_eq(str(sim.beliefs.latest("wenna", int(event["id"]))["from"]), "a2")
	assert_false(_heard_memory(wenna, event).is_empty(), "a heard memory, as anyone told forms")
	assert_eq(wenna.morale - morale, sim.tuning.get_int("gossip.share_morale"), "the lift of sharing")
	assert_eq(int(wenna.relations["a2"]["liking"]), 20 + sim.tuning.get_int("gossip.share_liking"))
	Gossip.meet(sim, wenna, a3, _rng(), today)
	assert_eq(str(sim.beliefs.latest("a3", int(event["id"]))["from"]), "wenna", "and they pass it on")
	assert_eq(sim.beliefs.chain("a3", int(event["id"])), ["wenna", "a2"] as Array[String], "the chain runs through them")
	assert_eq(int(today["tells"]["wenna"]), 1, "their tells count toward the day's share")


func test_the_score_and_the_drift_take_someone_who_is_not_an_adventurer() -> void:
	var sim := _sim({"gossip.exaggerate_percent": 100})
	var event := _hurt(sim)
	var wenna := _stranger(sim)
	var a2 := sim.find_adventurer("a2")
	var a3 := sim.find_adventurer("a3")
	assert_gt(Gossip.score_of(sim, a2, _memory_of(a2, event), event, 50.0, wenna), 0, "as the listener")
	sim.beliefs.tell("a2", "wenna", event, sim.calendar.day, {}, {})
	var heard := Gossip.form_heard(sim, wenna, event)
	assert_gt(Gossip.score_of(sim, wenna, heard, event, 50.0, a3), 0, "as the teller")
	assert_eq(Gossip.tellable(sim, wenna, a3, 50.0).size(), 1, "what they could tell")
	var changes := Gossip.drift(sim, wenna, heard, event, _rng())
	assert_eq(int(changes["size"]), int(event["size"]) + 1, "a retelling of theirs may drift")
	for fact: Variant in changes:
		assert_true(str(fact) == "size" or EventLog.is_soft("hurt", str(fact)), "only soft facts")
	var said := RumourWords.say(sim, wenna, Gossip.believed(sim, "wenna", event), int(heard["valence"]), "a2", false, _rng())
	assert_false(str(said.get("text", "")).is_empty(), "and they can say it")


func test_someone_who_is_not_an_adventurer_and_was_there_catches_the_clerk_out() -> void:
	var sim := _sim()
	var wenna := _stranger(sim)
	var event := sim.events.find(sim._write_event("hurt", 3, {"a1": "hurt", "wenna": "saw"}, {"condition": "Hurt"},
		["wenna"], "q1", false))
	Gossip.clerk_believes(sim, "a3", event, {"condition": "Badly hurt"})
	var caught_id := Gossip.told_by_clerk(sim, wenna, event, _rng())
	assert_gt(caught_id, 0, "they were there and know better")
	assert_eq(sim.events.find(caught_id)["people"], {"wenna": "caught_them", "a1": "about", EventLog.CLERK: "caught"})
	assert_eq(sim.marks_against, 1)


## The clerk's rumour can be traced back through a townsperson now that
## People.find finds one (town-build-brief 7.6); through someone the game
## does not hold, the trail goes cold.
func test_the_clerk_is_caught_out_through_a_townsperson() -> void:
	var sim := _sim()
	var event := _hurt(sim)
	var a2 := sim.find_adventurer("a2")
	var chain: Array[String] = ["tilly", EventLog.CLERK]
	var changes := {"condition": "Badly hurt"}
	assert_eq(Gossip.check_caught(sim, a2, event, changes, chain, _rng()), 0, "nobody called tilly is in the game")
	var tilly := Townsperson.new()
	tilly.id = "tilly"
	tilly.name = "Tilly Marsh"
	sim.town[tilly.id] = tilly
	var caught_id := Gossip.check_caught(sim, a2, event, changes, chain, _rng())
	assert_gt(caught_id, 0, "a2 was there, and the trail runs through the town to the clerk")
	assert_eq(sim.marks_against, 1)
