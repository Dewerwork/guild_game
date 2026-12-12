extends GutTest
## Dialog stage D6 (docs/design/dialog-direction-2026-12-04.md, section 5,
## stage 6, and 3.9): turning points. Each waits on what has happened to the
## person, plays one beat when it comes, and from then on some of their
## lines are said in new words. At most one a person a season. Behind
## dialog.turns, off in the tests' tuning, on in the game's.

const H := preload("res://tests/helpers.gd")
const ON := {"dialog.turns": true, "stories.max_per_day": 2}


func _sheet(fields: Dictionary = {}) -> Dictionary:
	var sheet := {"name": "Mira Hale", "loyalty": 50, "morale": 50, "arc": [], "seeks": ["beasts"],
		"lines": [
			{"id": "a1.work.seek", "kind": "answer", "topic": "work.seek", "text": ["Anything that pays."]},
			{"id": "a1.excuse", "kind": "excuse", "text": ["I'll let you get on."]},
		],
		"voice": {"keeping": ["Fine, thanks."]},
		"greetings": ["Morning."]}
	sheet.merge(fields, true)
	return H.adventurer("a1", "Fighter", "D", sheet)


## A turning point of Mira's, waiting by default on a flag the test sets.
func _turn(name: String, when: Dictionary = {}, fields: Dictionary = {}) -> Dictionary:
	var turn := {"id": "a1." + name, "who": "a1", "title": name.capitalize(),
		"when": when if not when.is_empty() else {"flag": name},
		"opening": [{"speaker": "narrator", "text": "Mira comes to the desk."}, {"speaker": "self", "text": "I've been thinking."}],
		"lines": [{"replaces": "a1.work.seek", "text": ["Something near town, if there is."]}]}
	turn.merge(fields, true)
	return turn


func _sim(turns: Array, overrides: Dictionary = ON, others: Array = []) -> Simulation:
	var people: Array = [_sheet()]
	people.append_array(others)
	return H.single_quest_sim({}, people, overrides, {"turns": turns})


func _flag(sim: Simulation, flag: String) -> void:
	sim.find_adventurer("a1").set_flag(flag)


func _titles(sim: Simulation) -> Array:
	return sim.take_notices().filter(func(n: Dictionary) -> bool: return n["type"] == "story").map(
		func(n: Dictionary) -> String: return str(n["title"]))


func _hurt(sim: Simulation, who: String, condition: String = "Badly hurt") -> void:
	sim._write_event("hurt", 3, {who: "hurt"}, {"condition": condition}, [], "q1")


## The ids of the lines that could be said for this query, theirs and the bank's.
func _candidates(sim: Simulation, kind: String, topic: String) -> Array:
	var a1 := sim.find_adventurer("a1")
	var query := {"speaker": "a1", "kind": kind, "topic": topic, "approach": "", "need_condition": false,
		"facts": {"condition": "healthy", "morale_band": "steady"}}
	query.merge(Turns.for_query(sim, a1))
	var rng := RandomNumberGenerator.new()
	var picked := sim.line_bank.choose(query, LineBank.voice_lines_of(a1), {}, sim.calendar.day, 7, rng)
	return ((picked["trace"] as Dictionary)["candidates"] as Array).map(func(c: Dictionary) -> String: return str(c["id"]))


# --- When they come -------------------------------------------------------------


func test_a_turning_point_waits_for_what_has_happened_and_plays_once() -> void:
	var sim := _sim([_turn("shaken", {"been_through": {"type": "hurt", "part": "hurt", "facts": {"condition": "Badly hurt"}}})])
	sim.end_day()
	assert_eq(_titles(sim), [], "nothing has happened to her yet")
	_hurt(sim, "a1", "Hurt")
	sim.end_day()
	assert_eq(_titles(sim), [], "a light hurt is not enough")
	_hurt(sim, "a1")
	sim.end_day()
	var news := sim.take_notices().filter(func(n: Dictionary) -> bool: return n["type"] == "story")
	assert_eq(news.size(), 1)
	assert_eq(news[0]["title"], "Shaken")
	assert_eq(news[0]["lines"], [{"name": "", "text": "Mira comes to the desk."}, {"name": "Mira Hale", "text": "I've been thinking."}])
	var a1 := sim.find_adventurer("a1")
	assert_eq(a1.turned, {"a1.shaken": sim.calendar.day})
	assert_true(a1.fired_beats.has("a1.shaken"))
	var scenes := sim.events.with("a1", "story_scene")
	assert_eq(scenes.size(), 1)
	assert_eq(scenes[0]["facts"]["beat"], "a1.shaken")
	sim.end_day()
	assert_eq(_titles(sim), [], "never twice")


func test_with_turns_off_none_comes() -> void:
	var sim := _sim([_turn("shaken")], {"stories.max_per_day": 2})
	_flag(sim, "shaken")
	sim.end_day()
	assert_eq(_titles(sim), [])
	assert_eq(sim.find_adventurer("a1").turned, {})
	assert_eq(_candidates(sim, "answer", "work.seek").filter(func(id: String) -> bool: return id.contains("@")), [])


func test_at_most_one_a_season() -> void:
	var overrides := ON.duplicate()
	overrides["dialog.turn_gap_days"] = 5
	var sim := _sim([_turn("first", {"flag": "go"}), _turn("second", {"flag": "go"})], overrides)
	_flag(sim, "go")
	sim.end_day()
	assert_eq(_titles(sim), ["First"])
	var first_day := int(sim.find_adventurer("a1").turned["a1.first"])
	while sim.calendar.day < first_day + 4:
		sim.end_day()
		assert_eq(_titles(sim), [], "not within the gap")
	sim.end_day()
	assert_eq(_titles(sim), ["Second"])
	assert_eq(int(sim.find_adventurer("a1").turned["a1.second"]), first_day + 5)
	assert_eq(H.brief_tuning().get_int("dialog.turn_gap_days"), 84, "a season in the game")


func test_story_beats_of_their_arc_come_first() -> void:
	var arc := [{"id": "news", "title": "News", "when": {"flag": "go"}, "opening": [{"speaker": "self", "text": "A letter came."}]}]
	var people: Array = [_sheet({"arc": arc})]
	var sim := H.single_quest_sim({}, people, ON, {"turns": [_turn("first", {"flag": "go"})]})
	_flag(sim, "go")
	sim.end_day()
	assert_eq(_titles(sim), ["News"])
	sim.end_day()
	assert_eq(_titles(sim), ["First"])


func test_a_turning_point_with_choices_brings_them_to_the_desk() -> void:
	var turn := _turn("steadier", {}, {
		"choices": [{"text": "Good.", "reply": [{"speaker": "self", "text": "Thank you."}], "effects": {"loyalty": 6}}],
		"effects": {"temperament": {"courage": 20}}})
	var sim := _sim([turn])
	_flag(sim, "steadier")
	sim.end_day()
	assert_eq(sim.view()["stories"].size(), 1)
	var key := Simulation.story_key("a1")
	var after: Dictionary = sim.choose(key, "choice_1")["conversation"]
	assert_eq((after["transcript"] as Array).map(func(line: Dictionary) -> String: return str(line["text"])),
		["Mira comes to the desk.", "I've been thinking.", "Good.", "Thank you."])
	var a1 := sim.find_adventurer("a1")
	assert_eq(a1.loyalty, 56, "the choice's effects")
	assert_eq(a1.temperament("courage", sim.tuning), 20, "the change is for good")
	assert_true(a1.turned.has("a1.steadier"))


# --- What they change -----------------------------------------------------------


func test_afterwards_a_line_of_theirs_is_said_in_new_words() -> void:
	var overrides := ON.duplicate()
	overrides["dialog.one_answer"] = true
	var sim := _sim([_turn("shaken")], overrides)
	assert_has(_candidates(sim, "answer", "work.seek"), "a1.work.seek")
	assert_does_not_have(_candidates(sim, "answer", "work.seek"), "a1.work.seek@shaken", "not before it happens")
	_flag(sim, "shaken")
	sim.end_day()
	var after := _candidates(sim, "answer", "work.seek")
	assert_has(after, "a1.work.seek@shaken")
	assert_does_not_have(after, "a1.work.seek", "the old line is not said again")
	# In a chat at the desk.
	sim.talk("a1")
	var key := Simulation.chat_key("a1")
	assert_true(sim.ask(key, "work", "warm")["ok"])
	var said: Array = sim.conversation_view(key)["transcript"]
	assert_eq(str(said[said.size() - 1]["text"]), "Something near town, if there is.")


func test_a_changed_voice_replaces_their_greeting_and_how_they_are() -> void:
	var turn := _turn("quieter", {}, {"lines": [],
		"voice": {"greetings": ["Morning. What's on the board?"], "keeping": ["Getting on with things."]}})
	var sim := _sim([turn])
	assert_has(_candidates(sim, "greeting", ""), "a1.voice.greetings")
	_flag(sim, "quieter")
	sim.end_day()
	var greetings := _candidates(sim, "greeting", "")
	assert_has(greetings, "a1.voice.greetings@quieter")
	assert_does_not_have(greetings, "a1.voice.greetings")
	var keeping := _candidates(sim, "answer", "keeping")
	assert_has(keeping, "a1.voice.keeping@quieter")
	assert_does_not_have(keeping, "a1.voice.keeping")


func test_a_new_line_of_theirs_comes_with_it() -> void:
	var turn := _turn("talker", {}, {"lines": [
		{"id": "a1.excuse.talker", "kind": "excuse", "text": ["I could talk all day. I won't."]}]})
	var sim := _sim([turn])
	assert_does_not_have(_candidates(sim, "excuse", ""), "a1.excuse.talker")
	_flag(sim, "talker")
	sim.end_day()
	var after := _candidates(sim, "excuse", "")
	assert_has(after, "a1.excuse.talker")
	assert_has(after, "a1.excuse", "a new line replaces nothing")


func test_where_two_replace_the_same_line_the_later_one_is_said() -> void:
	var overrides := ON.duplicate()
	overrides["dialog.turn_gap_days"] = 1
	var later := _turn("later", {"flag": "later", "turned": "earlier"},
		{"lines": [{"replaces": "a1.work.seek", "text": ["Anything at all."]}]})
	var sim := _sim([_turn("earlier"), later], overrides)
	_flag(sim, "earlier")
	sim.end_day()
	assert_has(_candidates(sim, "answer", "work.seek"), "a1.work.seek@earlier")
	_flag(sim, "later")
	sim.end_day()
	assert_true(sim.find_adventurer("a1").turned.has("a1.later"))
	var now := _candidates(sim, "answer", "work.seek")
	assert_has(now, "a1.work.seek@later")
	assert_does_not_have(now, "a1.work.seek@earlier")
	assert_does_not_have(now, "a1.work.seek")


func test_what_they_have_turned_is_saved() -> void:
	var sim := _sim([_turn("shaken")])
	_flag(sim, "shaken")
	sim.end_day()
	var loaded := Simulation.from_save(sim.data, sim.snapshot())
	assert_eq(loaded.find_adventurer("a1").turned, sim.find_adventurer("a1").turned)
	assert_false(loaded.find_adventurer("a1").turned.is_empty())
	assert_has(_candidates(loaded, "answer", "work.seek"), "a1.work.seek@shaken")


# --- Their own conditions ---------------------------------------------------------


func _pair(sim: Simulation, a: String, b: String) -> void:
	sim.relations.ensure(sim.find_adventurer(a), sim.find_adventurer(b), sim.tuning, sim.quests_together, sim.calendar.day)


func test_been_through_counts_their_part_and_the_facts() -> void:
	var sim := _sim([], ON, [H.adventurer("a2", "Fighter", "D", {"name": "Tomas Reed"})])
	var a1 := sim.find_adventurer("a1")
	var twice := _turn("t", {"been_through": {"type": "hurt", "part": ["hurt", "saw"], "facts": {"condition": ["Hurt", "Badly hurt"]}, "at_least": 2}})
	assert_false(Turns.holds(sim, a1, twice))
	sim._write_event("hurt", 2, {"a2": "hurt", "a1": "saw"}, {"condition": "Hurt"}, [], "q1")
	assert_false(Turns.holds(sim, a1, twice), "once")
	sim._write_event("hurt", 2, {"a2": "hurt"}, {"condition": "Hurt"}, [], "q1")
	assert_false(Turns.holds(sim, a1, twice), "she had no part in it")
	sim._write_event("hurt", 2, {"a1": "hurt"}, {"condition": "Scratched"}, [], "q1")
	assert_false(Turns.holds(sim, a1, twice), "not those facts")
	_hurt(sim, "a1")
	assert_true(Turns.holds(sim, a1, twice))
	var both := _turn("u", {"been_through": [{"type": "hurt", "part": "hurt"}, {"type": "died"}]})
	assert_false(Turns.holds(sim, a1, both), "every one in a list must hold")


func test_turned_and_not_turned() -> void:
	var sim := _sim([])
	var a1 := sim.find_adventurer("a1")
	var after := _turn("after", {"turned": "first"})
	var unless := _turn("unless", {"not_turned": "a1.first"})
	assert_false(Turns.holds(sim, a1, after))
	assert_true(Turns.holds(sim, a1, unless))
	a1.turned["a1.first"] = 3
	assert_true(Turns.holds(sim, a1, after))
	assert_false(Turns.holds(sim, a1, unless))


func test_close_died_is_someone_close_dying_since_they_signed_on() -> void:
	var sim := _sim([], ON, [H.adventurer("a2", "Fighter", "D", {"name": "Tomas Reed"}),
		H.adventurer("a3", "Fighter", "D", {"name": "Cass Wren"})])
	var a1 := sim.find_adventurer("a1")
	var turn := _turn("t", {"close_died": true})
	_pair(sim, "a1", "a2")
	_pair(sim, "a1", "a3")
	sim._write_event("died", 5, {"a3": "died"}, {}, [], "q1")
	assert_false(Turns.holds(sim, a1, turn), "not close")
	sim.relations.pairs[Chemistry.pair_key("a1", "a2")]["kind"] = "close_friends"
	assert_false(Turns.holds(sim, a1, turn), "alive")
	sim._write_event("died", 5, {"a2": "died", "a1": "saw"}, {}, [], "q1")
	assert_true(Turns.holds(sim, a1, turn))
	assert_false(Turns.holds(sim, a1, _turn("u", {"close_died": false})))


func test_mentoring_is_being_someone_s_mentor() -> void:
	var sim := _sim([], ON, [H.adventurer("a2", "Fighter", "F", {"name": "Tomas Reed"})])
	var a1 := sim.find_adventurer("a1")
	var turn := _turn("t", {"mentoring": true})
	_pair(sim, "a1", "a2")
	var pair: Dictionary = sim.relations.pairs[Chemistry.pair_key("a1", "a2")]
	pair["kind"] = "mentor"
	pair["who"] = "a2"
	assert_false(Turns.holds(sim, a1, turn), "the pupil is not mentoring")
	pair["who"] = "a1"
	assert_true(Turns.holds(sim, a1, turn))


# --- Checks --------------------------------------------------------------------


func test_turning_points_are_checked() -> void:
	var bad := [
		_turn("nobody", {}, {"who": "a9"}),
		_turn("not_hers", {}, {"lines": [{"replaces": "a2.work.seek", "text": ["No."]}]}),
		_turn("nothing", {}, {"lines": []}),
		_turn("whenever", {}, {"when": {}}),
		_turn("odd", {"been_through": {"type": "hurt", "part": "bystander"}, "turned": "never", "soon": true}),
		_turn("loud", {}, {"voice": {"shouting": ["Hey!"]}, "colour": "red"}),
	]
	var data := H.custom_data([H.quest("q1")], [_sheet()], ON, {"turns": bad})
	var problems := Turns.validate(data)
	for expected: String in [
		"Turning point a1.nobody is for a9, who is not one of the hand-written cast.",
		"Turning point a1.not_hers replaces a2.work.seek, which is not a line of theirs.",
		"Turning point a1.nothing changes none of their lines: a turning point replaces some.",
		"Turning point a1.whenever waits on nothing: give it conditions on what has happened to them.",
		"Turning point a1.odd waits on hurt with part bystander, which it does not have.",
		"Turning point a1.odd waits on never, which is not a turning point of theirs.",
		"Turning point a1.odd waits for unknown condition soon.",
		"Turning point a1.loud changes unknown voice field shouting.",
		"Turning point a1.loud has unknown field colour.",
	]:
		assert_has(problems, expected)
	var good := H.custom_data([H.quest("q1")], [_sheet()], ON, {"turns": [_turn("fine", {"been_through": {"type": "hurt", "part": "hurt"}})]})
	assert_eq(Turns.validate(good), [])


func test_the_written_ones_wait_for_review() -> void:
	var data := H.content_data()
	assert_eq(Turns.validate(data), [])
	var by_who := {}
	for turn: Dictionary in data.turns:
		by_who[turn["who"]] = int(by_who.get(turn["who"], 0)) + 1
		assert_true(bool(turn.get("draft", false)), "%s is a draft" % turn["id"])
	# Every hand-written character of the cast has three or four.
	var cast: Array = data.record_files["cast"]
	assert_eq(cast.size(), 12)
	for entry: Variant in cast:
		var who := str((entry as Array)[1])
		assert_between(int(by_who.get(who, 0)), 3, 4, "%s has three or four" % who)
	var bank := LineBank.new(data)
	assert_eq(bank.validate(data), [])
	var originals := {}
	for line: Dictionary in bank.lines:
		originals[line["id"]] = line
	for who: String in by_who:
		var lines := bank.turn_lines(who)
		for line: Dictionary in lines:
			assert_true(bool(line["draft"]), "%s is a draft" % line["id"])
			for text: Variant in line["text"]:
				assert_false(str(text).contains("—") or str(text).contains("–"), "%s has no dashes" % line["id"])
	for turn: Dictionary in data.turns:
		var changed := (turn.get("lines", []) as Array).size() + (turn.get("voice", {}) as Dictionary).size()
		assert_gte(changed, 4, "%s changes enough of their lines to be heard" % turn["id"])
		for line: Variant in turn.get("lines", []):
			var target := str((line as Dictionary).get("replaces", ""))
			if originals.has(target):
				assert_ne(line["text"], originals[target]["text"], "%s says it in new words" % target)
