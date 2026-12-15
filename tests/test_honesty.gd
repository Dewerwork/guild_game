extends GutTest
## Lies, dodges and holding back (Honesty; build brief section 9): the four
## answers, the gates they replace, lies kept and told again, contradictions,
## catching a lie by rank, and the debrief, which moved over unchanged.

const H := preload("res://tests/helpers.gd")
const Golden := preload("res://tools/golden.gd")

## Honesty on, with the game's own honest_at: the tests' tuning has every
## temperament honest.
const ON := {"honesty.enabled": true, "gossip.enabled": true, "temperament.honest_at": 50}


# --- The debrief moved over ---------------------------------------------------------------


func test_at_a_debrief_only_the_dishonest_lie_whatever_their_trust_and_loyalty() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D")], ON)
	var a1 := sim.find_adventurer("a1")
	for honesty: int in [0, 30, 49, 50, 51, 80, 100]:
		a1.temperament_overrides["honesty"] = honesty
		for trust: int in [0, 50, 100]:
			for loyalty: int in [0, 50, 100]:
				a1.trust = trust
				a1.loyalty = loyalty
				assert_eq(DebriefTalk.tells_true(a1, sim.tuning), Honesty.is_honest(a1, sim.tuning),
					"honesty %d, trust %d, loyalty %d" % [honesty, trust, loyalty])


# --- The choice --------------------------------------------------------------------------


func _sim(sheets: Array) -> Simulation:
	return H.quiet_sim({}, sheets, ON)


func _choose(sim: Simulation, who: Adventurer, kind: String, privacy: String, approach: String, direct: bool = false,
		low: bool = false) -> String:
	return Honesty.choose(who, Honesty.matter(kind, privacy, sim.tuning, direct), approach, sim.approach_def(approach),
		sim.tuning, low)


func test_the_four_answers_follow_the_scores() -> void:
	var sim := _sim([H.adventurer("a1", "Fighter", "D")])
	var a1 := sim.find_adventurer("a1")
	a1.loyalty = 50
	a1.trust = 50
	# A guarded fact of their past: concealment 20 + 20; telling 20 + 7.5 and 10 for warmth.
	assert_eq(_choose(sim, a1, "backstory", "guarded", "warm"), "hold_back", "37.5 against 40, and honest")
	assert_eq(_choose(sim, a1, "backstory", "open", "warm"), "tell", "nothing to protect")
	a1.trust = 60
	assert_eq(_choose(sim, a1, "backstory", "guarded", "warm"), "tell", "41.5 against 40")
	assert_eq(_choose(sim, a1, "backstory", "guarded", "warm", false, true), "hold_back", "low patience adds 10")
	a1.trust = 50
	assert_eq(_choose(sim, a1, "backstory", "guarded", "pressing"), "tell", "pressing adds 16: 43.5")
	a1.temperament_overrides["courage"] = 10
	assert_eq(_choose(sim, a1, "backstory", "guarded", "pressing"), "hold_back", "unless they dislike it: 50 to hide")
	a1.temperament_overrides.erase("courage")
	a1.trust = 60
	assert_eq(_choose(sim, a1, "backstory", "guarded", "businesslike"), "hold_back", "business is no help with the past")
	assert_eq(_choose(sim, a1, "quest", "guarded", "businesslike"), "tell", "but adds 10 for work: 41.5")
	a1.trust = 0
	a1.loyalty = 0
	assert_eq(_choose(sim, a1, "backstory", "guarded", "warm"), "dodge", "a wide gap, and honest: they change the subject")
	a1.temperament_overrides["honesty"] = 10
	assert_eq(_choose(sim, a1, "backstory", "guarded", "warm"), "lie", "a wide gap, and not honest")
	a1.trust = 50
	a1.loyalty = 50
	assert_eq(_choose(sim, a1, "backstory", "guarded", "warm"), "dodge", "a narrow gap: they dodge")
	assert_eq(_choose(sim, a1, "backstory", "guarded", "warm", true), "lie", "asked straight out, holding back would give it away")


func test_an_honest_person_never_lies_and_the_rest_never_merely_hold_back() -> void:
	var sim := _sim([H.adventurer("a1", "Fighter", "D")])
	var a1 := sim.find_adventurer("a1")
	var seen := {}
	for honesty: int in [10, 49, 50, 90]:
		a1.temperament_overrides["honesty"] = honesty
		for courage: int in [10, 60]:
			a1.temperament_overrides["courage"] = courage
			for trust: int in range(0, 101, 10):
				a1.trust = trust
				for loyalty: int in [0, 50, 100]:
					a1.loyalty = loyalty
					for kind: String in Honesty.KINDS:
						for privacy: String in ["guarded", "secret"]:
							for approach: String in ["warm", "businesslike", "pressing"]:
								for direct: bool in [false, true]:
									var said := _choose(sim, a1, kind, privacy, approach, direct)
									seen[said] = true
									if Honesty.is_honest(a1, sim.tuning):
										assert_ne(said, "lie", "honesty %d never lies" % honesty)
									else:
										assert_ne(said, "hold_back", "honesty %d lies or dodges rather than say less" % honesty)
	assert_eq(seen.keys().size(), 4, "every answer turns up: %s" % str(seen.keys()))


func test_deeper_matters_open_as_trust_rises() -> void:
	var sim := _sim([H.adventurer("a1", "Fighter", "D")])
	var a1 := sim.find_adventurer("a1")
	a1.loyalty = 100
	var opens_at := {}
	for privacy: String in ["open", "guarded", "secret"]:
		opens_at[privacy] = 101
		for trust: int in range(0, 101):
			a1.trust = trust
			var told := _choose(sim, a1, "backstory", privacy, "warm") == "tell"
			if told and int(opens_at[privacy]) == 101:
				opens_at[privacy] = trust
			assert_eq(told, trust >= int(opens_at[privacy]), "%s at trust %d: once told, told above" % [privacy, trust])
	assert_eq(int(opens_at["open"]), 0)
	assert_lt(int(opens_at["open"]), int(opens_at["guarded"]))
	assert_lt(int(opens_at["guarded"]), int(opens_at["secret"]))
	assert_lt(int(opens_at["secret"]), 101, "even a secret, for the trusted: %s" % str(opens_at))


# --- The hall: the gates it replaces ---------------------------------------------------------


func _said_a_lie(sim: Simulation, person: String) -> bool:
	return (sim.conversations["adventurer:" + person] as Conversation).transcript.any(func(line: Dictionary) -> bool:
		return bool(line.get("lie", false)))


func _last_text(view: Dictionary) -> String:
	var transcript: Array = view["transcript"]
	return str(transcript[transcript.size() - 1]["text"])


func _texts(view: Dictionary) -> Array:
	return (view["transcript"] as Array).map(func(line: Dictionary) -> String: return str(line["text"]))


func _guarded_sim(trust: int) -> Simulation:
	return _sim([H.adventurer("a1", "Fighter", "D", {"trust": trust, "facts": [
		{"id": "a1.open", "kind": "trade", "privacy": "open", "brief": "kept goats", "tell": ["I kept goats."]},
		{"id": "a1.guarded", "kind": "loss", "privacy": "guarded", "brief": "lost a brother", "tell": ["I had a brother."]},
		{"id": "a1.secret", "kind": "secret", "privacy": "secret", "brief": "stole a bell", "tell": ["I stole a bell."]},
	]})])


func test_the_cases_of_the_talk_tests_hold_with_honesty_on() -> void:
	var low := _guarded_sim(50)
	low.talk("a1")
	assert_eq(_last_text(low.ask("adventurer:a1", "yourself", "warm")["conversation"]), "I kept goats.", "open facts first")
	assert_ne(_last_text(low.ask("adventurer:a1", "yourself", "warm")["conversation"]), "I had a brother.", "not with trust 50")
	var pressed := _guarded_sim(50)
	pressed.talk("a1")
	pressed.ask("adventurer:a1", "yourself", "warm")
	assert_eq(_last_text(pressed.ask("adventurer:a1", "yourself", "pressing")["conversation"]), "I had a brother.",
		"pressing draws it out")
	var trusted := _guarded_sim(60)
	trusted.talk("a1")
	trusted.ask("adventurer:a1", "yourself", "warm")
	assert_eq(_last_text(trusted.ask("adventurer:a1", "yourself", "warm")["conversation"]), "I had a brother.")
	trusted.end_day()
	trusted.talk("a1")
	assert_ne(_last_text(trusted.ask("adventurer:a1", "yourself", "warm")["conversation"]), "I stole a bell.",
		"not a secret at trust 62")

	var sim := _sim([
		H.adventurer("a1", "Fighter", "D", {"chemistry": {"a2": 5}, "trust": 52}),
		H.adventurer("a2", "Cleric", "D", {"chemistry": {"a1": 5}}),
	])
	sim.relations.pairs[Chemistry.pair_key("a1", "a2")]["romance"] = "couple"
	sim.talk("a1")
	var said := _texts(sim.ask("adventurer:a1", "person:a2", "warm")["conversation"])
	assert_true(said.any(func(t: String) -> bool: return t == "We get on." or t.contains("Why do you ask")), "held back: %s" % str(said))
	sim.find_adventurer("a1").trust = 60
	sim.end_day()
	sim.talk("a1")
	said = _texts(sim.ask("adventurer:a1", "person:a2", "warm")["conversation"])
	assert_true(said.any(func(t: String) -> bool: return t.contains("together")), "told: %s" % str(said))


func test_a_hidden_condition_is_owned_up_to_held_back_or_lied_about() -> void:
	var sim := _sim([H.adventurer("a1", "Fighter", "D")])
	var a1 := sim.find_adventurer("a1")
	var cond := a1.add_condition(sim.data.condition_def("cracked_ribs"), "torso", sim.calendar.day, "test")
	cond["hidden"] = true
	cond["aware"] = true
	a1.trust = 0
	a1.loyalty = 0
	a1.temperament_overrides["honesty"] = 10
	sim.talk("a1")
	var view: Dictionary = sim.ask("adventurer:a1", "keeping", "warm")["conversation"]
	assert_false(sim.knowledge.knows_condition(cond), "a lie keeps it hidden")
	assert_true(_said_a_lie(sim, "a1"), "and is recorded as one")
	assert_true((view["transcript"] as Array).all(func(line: Dictionary) -> bool: return not line.has("lie")),
		"which the view never carries")
	a1.trust = 100
	a1.loyalty = 100
	sim.end_day()
	sim.talk("a1")
	sim.ask("adventurer:a1", "keeping", "warm")
	assert_true(sim.knowledge.knows_condition(cond), "owned up to")
	assert_false(bool(cond["hidden"]))
	var found := sim.events.of_type("condition_found")
	assert_eq(found.size(), 1)
	assert_eq(str(found[0]["facts"]["where"]), "hall")


# --- A lie is kept --------------------------------------------------------------------------------


## a1, not honest and with no trust in the clerk, is courting a2; a3 and a4
## are about the hall.
func _courting_sim() -> Simulation:
	var sim := _sim([
		H.adventurer("a1", "Fighter", "D", {"chemistry": {"a2": 5}, "trust": 0, "loyalty": 0, "temperament": {"honesty": 10}}),
		H.adventurer("a2", "Cleric", "D", {"chemistry": {"a1": 5}}),
		H.adventurer("a3", "Rogue", "D"),
		H.adventurer("a4", "Mage", "D"),
	])
	var courting := sim._write_event("courting", 3, {"a1": "approached", "a2": "approached_by"}, {}, [], "", false)
	sim.relations.pairs[Chemistry.pair_key("a1", "a2")]["romance"] = "courting"
	# Already told as news, so they do not open with it.
	sim.knowledge.note_told("a1", courting)
	sim.find_adventurer("a1").trust = 0
	sim.find_adventurer("a1").loyalty = 0
	return sim


func _courting(sim: Simulation) -> Dictionary:
	return sim.events.of_type("courting")[0]


func _lies_by(sim: Simulation, liar: String) -> Array:
	return sim.beliefs.unreal.filter(func(event: Dictionary) -> bool: return str(event.get("lie_by", "")) == liar)


func _ask_about_a2(sim: Simulation, approach: String = "warm") -> Array:
	sim.talk("a1")
	sim.ask("adventurer:a1", "person:a2", approach)
	return (sim.conversations["adventurer:a1"] as Conversation).transcript


func test_a_liar_asked_twice_tells_the_same_lie_and_it_is_kept_once() -> void:
	var sim := _courting_sim()
	var said := _ask_about_a2(sim)
	assert_true(said.any(func(line: Dictionary) -> bool: return bool(line.get("lie", false))), "a lie: %s" % str(said))
	sim.end_day()
	said = _ask_about_a2(sim)
	assert_true(said.any(func(line: Dictionary) -> bool: return bool(line.get("lie", false))), "the same again")
	var lies := _lies_by(sim, "a1")
	assert_eq(lies.size(), 1, "one unreal event for it")
	var lie: Dictionary = lies[0]
	assert_eq(str(lie["type"]), Honesty.DENIAL)
	assert_eq(int(lie["stands_for"]), int(_courting(sim)["id"]))
	assert_eq(lie["people"], {"a1": "denied"})
	var rows := sim.beliefs.about(int(lie["id"]))
	assert_eq(rows.filter(func(row: Dictionary) -> bool: return row["knower"] == "a1" and row["how"] == "lie").size(), 1)
	assert_eq(rows.filter(func(row: Dictionary) -> bool: return row["knower"] == EventLog.CLERK and row["from"] == "a1").size(), 1,
		"the clerk has it from them once")
	assert_eq(sim.knowledge.rumours_held_by("a1", sim.beliefs, sim.events), [] as Array[int],
		"their own account, not a rumour of theirs to quash")


func test_a_secret_lied_about_says_there_is_nothing_to_tell() -> void:
	var sim := _sim([H.adventurer("a1", "Fighter", "D", {"trust": 0, "loyalty": 0, "temperament": {"honesty": 10},
		"facts": [{"id": "a1.secret", "kind": "secret", "privacy": "secret", "brief": "stole a bell", "tell": ["I stole a bell."]}]})])
	sim.talk("a1")
	sim.ask("adventurer:a1", "yourself", "warm")
	var transcript := (sim.conversations["adventurer:a1"] as Conversation).transcript
	var line: Dictionary = transcript[transcript.size() - 1]
	assert_true(bool(line.get("lie", false)), str(line))
	assert_eq(str(line["line_id"]).get_slice(".", 2), "yourself", "the nothing-to-tell answer: %s" % line["line_id"])
	assert_true(_lies_by(sim, "a1").is_empty(), "a backstory lie is not kept: its event's id is not kept across a load")


# --- Contradictions -----------------------------------------------------------------------------


func _contradictions(sim: Simulation, person: String) -> Array:
	sim.talk(person)
	var out: Array = []
	for choice: Dictionary in sim.conversation_view("adventurer:" + person)["choices"]:
		if Contradictions.TOPICS.has(str(choice["id"]).get_slice(":", 0)):
			out.append("%s | %s | %s" % [choice["id"], choice["text"], choice["heading"]])
	return out


## Changes everything true about the lie that the clerk has no way to know:
## the liar's hidden scores and the truth kept beside the rows.
func _scramble(sim: Simulation) -> void:
	var a1 := sim.find_adventurer("a1")
	a1.trust = 97
	a1.loyalty = 3
	a1.attributes["charisma"] = 3
	a1.temperament_overrides["honesty"] = 77
	for row: Dictionary in sim.beliefs.rows:
		row["truth"] = {"scrambled": true}


func test_a_contradiction_is_offered_only_when_the_clerk_holds_another_account_or_a_record() -> void:
	var sim := _courting_sim()
	_ask_about_a2(sim)
	var courting := _courting(sim)
	var lie: Dictionary = _lies_by(sim, "a1")[0]
	assert_eq(_contradictions(sim, "a1"), [], "nothing to put to them")
	sim.beliefs.add(EventLog.CLERK, courting, "told", "a3", sim.calendar.day)
	var heard := _contradictions(sim, "a1")
	assert_eq(heard.size(), 1, str(heard))
	assert_true(str(heard[0]).begins_with("heard_otherwise:%d" % int(lie["id"])), str(heard))
	assert_true(str(heard[0]).contains(HallTalk.short_name(sim.find_adventurer("a3").name)), "names who told it otherwise")
	assert_true(str(heard[0]).ends_with("| People"), "under the topic the lie was told in")
	sim.knowledge.add_heard(sim.calendar.day, "a2", "", -1, "a2 spoke of it", {"events": [int(courting["id"])]})
	var both := _contradictions(sim, "a1")
	assert_eq(both.size(), 2, str(both))
	assert_true(str(both[1]).begins_with("file_says:%d" % int(lie["id"])), str(both))
	_scramble(sim)
	assert_eq(_contradictions(sim, "a1"), both, "scrambling the truth changes nothing offered")
	assert_eq(_contradictions(sim, "a2"), [], "only to the liar")


func test_a_lie_owned_up_to_sets_the_clerk_right_and_costs_whoever_was_named() -> void:
	var sim := _courting_sim()
	_ask_about_a2(sim)
	var courting := _courting(sim)
	var lie: Dictionary = _lies_by(sim, "a1")[0]
	sim.beliefs.add(EventLog.CLERK, courting, "told", "a3", sim.calendar.day)
	var a1 := sim.find_adventurer("a1")
	var a3 := sim.find_adventurer("a3")
	a1.trust = 100
	a1.loyalty = 100
	var before := a3.trust
	sim.end_day()
	sim.talk("a1")
	sim.ask("adventurer:a1", "heard_otherwise:%d" % int(lie["id"]), "pressing")
	assert_eq(a3.trust, before - sim.tuning.get_int("honesty.named_source_trust"), "the liar now knows who talked")
	assert_true(sim.beliefs.ever_marked(EventLog.CLERK, int(lie["id"]), "disbelieved"), "the clerk no longer believes it")
	assert_true(sim.beliefs.ever_marked("a1", int(lie["id"]), "dropped"), "and they tell it no more")
	assert_true(sim.knowledge.knows_on_file(int(courting["id"])), "the clerk has the truth from them")
	assert_false(sim.knowledge.bearing_on({"facts": ["romance:" + Chemistry.pair_key("a1", "a2")]}).is_empty(),
		"and the romance as told")
	assert_eq(_contradictions(sim, "a1"), [], "nothing left to put to them")
	assert_false(a1.flags.has(Honesty.CAUGHT_OUT))


func test_holding_to_a_lie_the_file_contradicts_is_being_caught_out() -> void:
	var sim := _courting_sim()
	_ask_about_a2(sim)
	var courting := _courting(sim)
	var lie: Dictionary = _lies_by(sim, "a1")[0]
	sim.knowledge.add_heard(sim.calendar.day, "a2", "", -1, "a2 spoke of it", {"events": [int(courting["id"])]})
	sim.end_day()
	sim.talk("a1")
	sim.ask("adventurer:a1", "file_says:%d" % int(lie["id"]), "warm")
	var transcript := (sim.conversations["adventurer:a1"] as Conversation).transcript
	var held: Dictionary = transcript[transcript.size() - 1]
	assert_true(bool(held.get("lie", false)), "held to, straight out: a lie")
	assert_true(sim.find_adventurer("a1").flags.has(Honesty.CAUGHT_OUT))
	assert_false(sim.beliefs.ever_marked(EventLog.CLERK, int(lie["id"]), "disbelieved"), "the clerk still holds it from them")

	# A rumour a4 has from a1, and told the clerk: now always corrected.
	var hurt_id := sim._write_event("hurt", 2, {"a3": "hurt"}, {}, [], "", false)
	var hurt := sim.events.find(hurt_id)
	sim.beliefs.add("a4", hurt, "gossip", "a1", sim.calendar.day)
	sim.beliefs.add(EventLog.CLERK, hurt, "told", "a4", sim.calendar.day)
	assert_true(Quash.from_caught_out(sim, "a4", hurt_id))
	sim.talk("a4")
	var ids: Array = sim.conversation_view("adventurer:a4")["choices"].map(func(c: Dictionary) -> String: return str(c["id"]))
	assert_true(ids.has("correct:%d" % hurt_id), str(ids))
	sim.ask("adventurer:a4", "correct:%d" % hurt_id, "warm")
	assert_true(sim.beliefs.ever_marked("a4", hurt_id, "disbelieved"), "with nothing on file, they stop believing it")
	sim.find_adventurer("a1").clear_flag(Honesty.CAUGHT_OUT)
	assert_false(Quash.from_caught_out(sim, "a4", hurt_id))


# --- Catching a lie by rank ---------------------------------------------------------------------


func test_a_lie_is_marked_as_the_clerks_rank_and_the_liars_charisma_allow() -> void:
	var expected := {0: "", 1: "aside", 3: "aside", 4: "italics", 5: "italics"}
	for rank: int in expected:
		for charisma: int in [8, 12, 15, 18, 19]:
			var sim := _courting_sim()
			sim.clerk_rank = rank
			sim.find_adventurer("a1").attributes["charisma"] = charisma
			var said := _ask_about_a2(sim)
			var lie: Dictionary = said.filter(func(line: Dictionary) -> bool: return bool(line.get("lie", false)))[0]
			var mark := str(expected[rank]) if Honesty.read_score(sim) >= charisma else ""
			assert_eq(str(lie.get("mark", "")), mark, "rank %d, charisma %d" % [rank, charisma])
			if mark == "aside":
				assert_false(str(lie.get("aside", "")).is_empty(), "a shifty aside goes with an aside mark")
			var shown: Array = sim.conversation_view("adventurer:a1")["transcript"]
			var marked := shown.filter(func(line: Dictionary) -> bool: return line.has("mark"))
			assert_eq(marked.size(), 0 if mark.is_empty() else 1, "the view carries the mark")
			assert_true(shown.all(func(line: Dictionary) -> bool: return not line.has("lie")), "and never the lie")


## The random player, asking each person about themselves and how they are
## keeping before it chats as it would, and watching every line said.
class Watcher extends "res://tools/random_player.gd":
	var said: Array[Dictionary] = []

	func _chat(sim: Simulation, key: String) -> void:
		# What is on their mind first (OnMind), or a question for the clerk
		# (stage D7), answered plainly: the questions follow.
		var opened := sim.conversation_view(key)
		if not opened.is_empty() and (opened["choices"] as Array).any(func(c: Dictionary) -> bool: return c["id"] == "say_nothing"):
			sim.choose(key, "say_nothing")
		if not opened.is_empty() and (opened["choices"] as Array).any(func(c: Dictionary) -> bool: return c["id"] == "answer:1"):
			sim.choose(key, "answer:1")
		for topic: String in ["yourself", "keeping", "yourself"]:
			var view := sim.conversation_view(key)
			if view.is_empty() or view["ended"]:
				break
			var approaches: Array = view.get("approaches", [])
			sim.ask(key, topic, str(approaches[rng.randi_range(0, approaches.size() - 1)]["id"]))
		super._chat(sim, key)
		var chat: Conversation = sim.conversations.get(key)
		var who := sim.find_adventurer(key.get_slice(":", 1))
		if chat == null or who == null:
			return
		for line: Dictionary in chat.transcript:
			said.append({"line": line, "charisma": who.attribute("charisma", sim.tuning), "read": Honesty.read_score(sim),
				"rank": sim.clerk_rank})


func test_over_a_campaign_a_mark_falls_only_on_a_lie_the_clerk_can_read() -> void:
	var settings := Golden.SETTINGS.duplicate()
	settings.merge(ON, true)
	# Only two of the cast fall below the game's honest_at, and at the draft
	# lie gap someone who trusts the clerk as most do dodges. Here half the
	# cast are not honest, and any of them who will not tell, lies. Three
	# months: in the first, hardly anyone is asked what they would lie about,
	# and with items in play (dispatch puzzle K2) two bring too few lies to be
	# sure that some fall where the clerk cannot read them.
	settings["temperament.honest_at"] = 80
	settings["honesty.lie_gap"] = 0
	settings["calendar.months_in_campaign"] = 3
	# What they hide is a condition from a job, so the jobs come in at once,
	# not from their causes out on the region map (M8).
	settings["seed.enabled"] = false
	var lies := 0
	var marks := 0
	for rank: int in range(6):
		var sim := Simulation.new(H.content_data(settings), int(Golden.CAMPAIGNS[0]["sim_seed"]))
		sim.clerk_rank = rank
		var player := Watcher.new(int(Golden.CAMPAIGNS[0]["player_seed"]) + rank)
		player.play_campaign(sim)
		for seen: Dictionary in player.said:
			# The clerk may be promoted in the campaign: the mark is the rank's
			# when it was said.
			var at := int(seen["rank"])
			var expected := "italics" if at >= sim.tuning.get_int("clerk.italics_from_rank") \
				else ("aside" if at >= sim.tuning.get_int("clerk.aside_from_rank") else "")
			var line: Dictionary = seen["line"]
			var lie := bool(line.get("lie", false))
			var readable := int(seen["read"]) >= int(seen["charisma"])
			lies += 1 if lie else 0
			marks += 1 if line.has("mark") else 0
			if line.has("mark"):
				assert_true(lie, "a mark only on a lie: %s" % str(line))
			assert_eq(str(line.get("mark", "")), expected if lie and readable else "",
				"rank %d, read %d, charisma %d: %s" % [at, seen["read"], seen["charisma"], str(line)])
	assert_gt(lies, 0, "the campaigns tell lies")
	assert_gt(marks, 0, "and some are read")
	assert_lt(marks, lies, "and some are not")
