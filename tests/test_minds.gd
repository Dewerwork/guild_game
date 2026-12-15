extends GutTest
## "Something on their mind" (dispatch puzzle K9; brief section 14, redesign
## section 13): it fires only from an event they know of and learned since
## the clerk last talked with them; at most one a day across the hall, the
## weightiest; the rest wait minds.wait_days and are dropped after. Each is a
## short scene at the desk that ends in a choice: a request (a promise made,
## refused or put off), a confession (on the clerk's sheet) or a lead (on
## the clerk's map). D2's opener from memory is off with it. Behind
## dialog.minds, off in the tests' tuning and, while David reads the sample,
## in the game's.

const H := preload("res://tests/helpers.gd")
const ON := {"dialog.minds": true}
## The clerk's map grows (regional map M4 to M6), for a lead.
const MAP := {"dialog.minds": true, "region.enabled": true, "route.enabled": true, "nav.enabled": true,
	"map.enabled": true, "resolution.layers": true}
const DEATH := {"id": "lost", "name": "A friend lost", "weight": 50, "events": ["died"], "parts": ["saw"],
	"about": "other", "close_at": 40, "outcomes": ["request"], "request": {"promise": "rest", "arg": ""}}
const QUARREL := {"id": "quarrel", "name": "A falling-out", "weight": 20, "events": ["relation_changed"],
	"parts": ["party"], "facts": {"to": ["grudge"]}, "about": "other", "outcomes": ["request"],
	"request": {"promise": "keep_apart", "arg": "other"}}
const HURT := {"id": "hurt", "name": "A friend hurt", "weight": 30, "events": ["hurt"], "parts": ["saw"],
	"about": "other", "close_at": 40, "outcomes": ["confession"]}
const JOB := {"id": "job", "name": "A job gone wrong", "weight": 40, "events": ["quest_returned"], "parts": ["member"],
	"facts": {"tier": ["retreat"]}, "outcomes": ["lead"]}


func _scene(id: String, outcome: String, answers: Array, lines: Array = []) -> Dictionary:
	var choices: Array = []
	for answer: Variant in answers:
		choices.append({"answer": answer, "text": "Answer %s." % answer, "reply": [{"speaker": "self", "text": "Reply %s." % answer}]})
	var said: Array = lines if not lines.is_empty() else [{"speaker": "self", "text": "There's a thing."},
		{"speaker": "clerk", "text": "Go on."}, {"speaker": "self", "text": "That's the thing."}]
	return {"id": id, "outcome": outcome, "lines": said, "choices": choices}


## Minds content of these kinds, each with one scene ending in a request
## that can be accepted, refused or put off, unless scenes are given.
func _minds(kinds: Array, scenes: Dictionary = {}) -> Dictionary:
	var by_kind := {}
	for kind: Dictionary in kinds:
		by_kind[kind["id"]] = scenes.get(kind["id"], [_scene(str(kind["id"]) + "_ask", "request", ["accept", "refuse", "later"])])
	return {"minds": {"kinds": kinds, "scenes": by_kind}}


## Mira and Tomas, who like each other, and Cass.
func _sim(kinds: Array = [DEATH, QUARREL], overrides: Dictionary = ON, scenes: Dictionary = {}, fields: Dictionary = {}) -> Simulation:
	var mira := {"name": "Mira Hale", "chemistry": {"a2": 6}}
	mira.merge(fields, true)
	var people := [H.adventurer("a1", "Fighter", "D", mira),
		H.adventurer("a2", "Fighter", "D", {"name": "Tomas Reed", "chemistry": {"a1": 6}}),
		H.adventurer("a3", "Fighter", "D", {"name": "Cass Wren"})]
	return H.quiet_sim({"region_place": "westcombe", "party_size": 2, "visible_tags": ["heavy_combat"]}, people, overrides,
		_minds(kinds, scenes))


## Mira saw Tomas die (written as an event; Tomas is left in the game).
func _death(sim: Simulation) -> int:
	return sim._write_event("died", 5, {"a2": "died"}, {}, ["a1"], "", false)


func _quarrel(sim: Simulation, a: String, b: String) -> int:
	return sim._write_event("relation_changed", 2, {a: "party", b: "party"}, {"from": "none", "to": "grudge", "who": ""}, [], "", false)


## Who is at the desk with something on their mind.
func _minded(sim: Simulation) -> Array:
	return (sim.view()["stories"] as Array).filter(func(row: Dictionary) -> bool: return bool(row.get(Minds.ROW, false))) \
		.map(func(row: Dictionary) -> String: return str(row["id"]))


func _choices(sim: Simulation, id: String) -> Array:
	return sim.conversation_view(Simulation.story_key(id))["choices"]


## The clerk answers the scene with the choice whose text is "Answer <answer>.".
func _answer(sim: Simulation, id: String, answer: String) -> void:
	for choice: Dictionary in _choices(sim, id):
		if str(choice["text"]) == "Answer %s." % answer:
			sim.choose(Simulation.story_key(id), str(choice["id"]))
			return
	fail_test("no choice %s for %s: %s" % [answer, id, _choices(sim, id)])


# --- It fires only from an event --------------------------------------------------


func test_nothing_is_on_their_mind_without_an_event() -> void:
	var sim := _sim()
	H.end_days(sim, 2)
	assert_eq(_minded(sim), [], "nothing has happened to anyone")


func test_an_event_they_saw_brings_them_to_the_desk_the_next_morning() -> void:
	var sim := _sim()
	_death(sim)
	assert_eq(_minded(sim), [], "not until the morning")
	H.end_days(sim, 1)
	assert_eq(_minded(sim), ["a1"], "Mira saw her friend die")
	var mira := sim.find_adventurer("a1")
	assert_eq(mira.mind_day, sim.calendar.day, "her one thing today")
	var view := sim.conversation_view(Simulation.story_key("a1"))
	var said: Array = view["transcript"]
	assert_eq(said.size(), 3, "three lines before the choice: %s" % [said])
	assert_eq(str(said[1]["speaker"]), "clerk", "the clerk's prompt is part of the scene")
	assert_eq((view["choices"] as Array).size(), 3, "a request: accept, refuse or later")


func test_someone_they_hardly_know_is_not_on_their_mind() -> void:
	var sim := _sim()
	sim._write_event("died", 5, {"a3": "died"}, {}, ["a1"], "", false)
	H.end_days(sim, 1)
	assert_eq(_minded(sim), [], "Mira does not like Cass enough (close_at)")


func test_with_the_switch_off_nobody_comes() -> void:
	var sim := _sim([DEATH], {})
	_death(sim)
	H.end_days(sim, 1)
	assert_eq(_minded(sim), [])
	sim.talk("a1")
	assert_eq(sim.find_adventurer("a1").mind_mark, 0, "nothing is kept with the switch off")


# --- One a day, the weightiest -------------------------------------------------------


func test_one_a_day_across_the_hall_the_weightiest_first() -> void:
	var sim := _sim()
	_quarrel(sim, "a2", "a3")
	_death(sim)
	H.end_days(sim, 1)
	assert_eq(_minded(sim), ["a1"], "a death outweighs a falling-out, and only one comes")
	_answer(sim, "a1", "refuse")
	H.end_days(sim, 1)
	assert_eq(_minded(sim).size(), 1, "the falling-out waited, and comes the next day: %s" % [_minded(sim)])
	assert_true(["a2", "a3"].has(_minded(sim)[0]))


func test_what_waits_too_long_is_dropped() -> void:
	var sim := _sim()
	_quarrel(sim, "a2", "a3")
	var tomas := sim.find_adventurer("a2")
	assert_eq(Minds.candidates(sim, tomas).size(), 1, "the falling-out is on his mind")
	sim.calendar.day += sim.tuning.get_int("minds.wait_days") + 1
	assert_eq(Minds.candidates(sim, tomas), [] as Array[Dictionary], "dropped after minds.wait_days")


func test_talking_with_them_clears_what_was_on_their_mind() -> void:
	var sim := _sim()
	_death(sim)
	sim.talk("a1")
	assert_eq(Minds.candidates(sim, sim.find_adventurer("a1")), [] as Array[Dictionary], "the clerk talked with her since")
	H.end_days(sim, 1)
	assert_eq(_minded(sim), [])


func test_a_scene_nobody_heard_is_put_away_at_night() -> void:
	var sim := _sim()
	_death(sim)
	H.end_days(sim, 1)
	var fired_on := sim.calendar.day
	sim.end_day()
	var mira := sim.find_adventurer("a1")
	assert_true(mira.mind_scene.is_empty() or int(mira.mind_scene["day"]) == sim.calendar.day,
		"yesterday's scene went back to her seat; it may come again while it waits")
	assert_ne(fired_on, sim.calendar.day)


# --- Every scene ends in a choice ----------------------------------------------------


func test_every_scene_in_the_game_ends_in_a_choice() -> void:
	var data := H.content_data()
	assert_eq(Minds.validate(data), [] as Array[String])
	assert_false((data.minds["kinds"] as Array).is_empty(), "the game has kinds")
	for kind: Dictionary in data.minds["kinds"]:
		var scenes: Array = Minds.scenes_of(data, str(kind["id"]))
		assert_false(scenes.is_empty(), "%s has scenes" % kind["id"])
		for scene: Dictionary in scenes:
			assert_gte((scene["choices"] as Array).size(), Minds.LEAST_CHOICES, "%s ends in a choice" % scene["id"])
			assert_true(bool(scene.get("draft", false)), "%s is a draft for David" % scene["id"])


func test_a_scene_with_no_real_choice_is_a_problem() -> void:
	var one := _sim([QUARREL], ON, {"quarrel": [_scene("q_one", "request", ["accept"])]})
	assert_true(Minds.validate(one.data).any(func(problem: String) -> bool: return problem.contains("2 to 3 choices")),
		"one choice is no choice")
	var no_refusal := _sim([QUARREL], ON, {"quarrel": [_scene("q_yes", "request", ["accept", "later"])]})
	assert_true(Minds.validate(no_refusal.data).any(func(problem: String) -> bool: return problem.contains("refuse")),
		"a request the clerk cannot refuse")
	var clerk_last := _sim([QUARREL], ON, {"quarrel": [_scene("q_clerk", "request", ["accept", "refuse"],
		[{"speaker": "self", "text": "One."}, {"speaker": "self", "text": "Two."}, {"speaker": "clerk", "text": "Three."}])]})
	assert_true(Minds.validate(clerk_last.data).any(func(problem: String) -> bool: return problem.contains("clerk's line")))
	var blank := _sim([QUARREL], ON, {"quarrel": [_scene("q_blank", "request", ["accept", "refuse"],
		[{"speaker": "self", "text": "About {skill}."}, {"speaker": "clerk", "text": "Go on."}, {"speaker": "self", "text": "Two."}])]})
	assert_true(Minds.validate(blank.data).any(func(problem: String) -> bool: return problem.contains("{skill} is only for a confession")))


# --- Where the choice leads ----------------------------------------------------------


func test_a_request_accepted_is_a_promise() -> void:
	var sim := _sim([QUARREL])
	var event_id := _quarrel(sim, "a1", "a3")
	H.end_days(sim, 1)
	assert_eq(_minded(sim), ["a1"], "Mira is first on the roster")
	_answer(sim, "a1", "accept")
	var mira := sim.find_adventurer("a1")
	assert_eq(mira.promises.size(), 1)
	assert_eq(str(mira.promises[0]["kind"]), "keep_apart")
	assert_eq(str(mira.promises[0]["person"]), "a3")
	assert_true(mira.mind_scene.is_empty())
	assert_true(sim.knowledge.told_by("a1").has(event_id), "she has told the clerk of it")


func test_a_request_refused_makes_no_promise() -> void:
	var sim := _sim([QUARREL])
	_quarrel(sim, "a1", "a3")
	H.end_days(sim, 1)
	_answer(sim, "a1", "refuse")
	assert_eq(sim.find_adventurer("a1").promises, [] as Array[Dictionary])
	H.end_days(sim, 1)
	assert_false(_minded(sim).has("a1"), "the clerk has talked with her since")


func test_a_request_put_off_comes_back_once_without_putting_it_off_again() -> void:
	var sim := _sim([QUARREL])
	_quarrel(sim, "a1", "a3")
	H.end_days(sim, 1)
	_answer(sim, "a1", "later")
	var mira := sim.find_adventurer("a1")
	assert_eq(mira.promises, [] as Array[Dictionary])
	var due := int(mira.mind_later["due"])
	assert_eq(due, sim.calendar.day + sim.tuning.get_int("minds.wait_days"))
	while sim.calendar.day < due - 1:
		sim.end_day()
		assert_false(_minded(sim).has("a1"), "not before its day")
	sim.end_day()
	assert_true(_minded(sim).has("a1"), "back on its day")
	var texts := _choices(sim, "a1").map(func(choice: Dictionary) -> String: return str(choice["text"]))
	assert_eq(texts, ["Answer accept.", "Answer refuse."], "no putting it off twice")
	_answer(sim, "a1", "accept")
	assert_eq(mira.promises.size(), 1)
	assert_true(mira.mind_later.is_empty())


func test_a_confession_lands_on_the_sheet() -> void:
	var sim := _sim([HURT], ON, {"hurt": [_scene("own_up", "confession", ["thank", "rebuke"],
		[{"speaker": "self", "text": "I put {skill} down too high."}, {"speaker": "clerk", "text": "Go on."},
			{"speaker": "self", "text": "Write it as it is."}])]}, {"skills_claimed": {"weapons": 5}})
	var mira := sim.find_adventurer("a1")
	var truth := Skills.level(mira, "weapons")
	assert_lt(truth, 5, "she claimed more than she has")
	sim._write_event("hurt", 2, {"a2": "hurt"}, {"condition": "Hurt", "where": "training"}, ["a1"], "", false)
	H.end_days(sim, 1)
	assert_eq(_minded(sim), ["a1"])
	var first: Dictionary = sim.conversation_view(Simulation.story_key("a1"))["transcript"][0]
	assert_eq(str(first["text"]), "I put weapons down too high.", "the skill she owns up to is named")
	assert_eq(int(mira.skill_knowledge["weapons"]["level"]), 5, "nothing on the sheet until the clerk hears it")
	_answer(sim, "a1", "rebuke")
	var known: Dictionary = mira.skill_knowledge["weapons"]
	assert_eq(str(known["state"]), Skills.CLAIMED, "her word still, not proven")
	assert_eq(int(known["level"]), truth, "at the level she owns to")
	assert_eq(str(known["by"]), Minds.CONFESSION)


func test_nobody_confesses_a_claim_that_is_true() -> void:
	var sim := _sim([HURT], ON, {"hurt": [_scene("own_up", "confession", ["thank", "rebuke"])]})
	sim._write_event("hurt", 2, {"a2": "hurt"}, {"condition": "Hurt", "where": "training"}, ["a1"], "", false)
	H.end_days(sim, 1)
	assert_eq(_minded(sim), [], "Mira claimed only what she has, so the scene does not fit")


func test_a_lead_lands_on_the_map() -> void:
	var sim := _sim([JOB], MAP, {"job": [_scene("road_home", "lead", ["note", "dismiss"],
		[{"speaker": "self", "text": "Coming home by {road}."}, {"speaker": "clerk", "text": "Go on."},
			{"speaker": "self", "text": "{words}."}])]})
	var road := str(sim.data.roads[0]["id"])
	var cell: Vector2i = Region.map().ways[road]["cells"][2]
	sim._write_event(MapNotes.SIGHTING, MapNotes.SIGHTING_SIZE, {"a1": "saw"}, {"road": road, "words": "wolves in daylight",
		"stretch": "home", "moves": false, "origin": "party:1", "x": cell.x, "y": cell.y}, [], "q1", false)
	sim._write_event("quest_returned", 3, {"a1": "member"}, {"tier": "retreat"}, [], "q1", false)
	H.end_days(sim, 1)
	assert_eq(_minded(sim), ["a1"])
	var said: Array = sim.conversation_view(Simulation.story_key("a1"))["transcript"]
	assert_eq(str(said[2]["text"]), "Wolves in daylight.")
	assert_true(MapNotes.marker_about(sim, road).is_empty(), "not on the map until the clerk takes it down")
	_answer(sim, "a1", "note")
	var marker := MapNotes.marker_about(sim, road)
	assert_false(marker.is_empty(), "on the map")
	assert_eq(str(marker["words"]), "wolves in daylight")


func test_a_lead_the_clerk_waves_off_is_not_on_the_map() -> void:
	var sim := _sim([JOB], MAP, {"job": [_scene("road_home", "lead", ["note", "dismiss"])]})
	var road := str(sim.data.roads[0]["id"])
	sim._write_event(MapNotes.SIGHTING, MapNotes.SIGHTING_SIZE, {"a1": "saw"}, {"road": road, "words": "wolves in daylight",
		"stretch": "home", "moves": false, "origin": "party:1", "x": -1, "y": -1}, [], "q1", false)
	sim._write_event("quest_returned", 3, {"a1": "member"}, {"tier": "retreat"}, [], "q1", false)
	H.end_days(sim, 1)
	_answer(sim, "a1", "dismiss")
	assert_true(MapNotes.marker_about(sim, road).is_empty())


# --- D2's opener is off with it --------------------------------------------------


func test_no_memory_opens_a_chat_with_the_switch_on() -> void:
	var on := ON.duplicate()
	on.merge({"dialog.one_thing": true, "memory.volunteer_at": 0}, true)
	var sim := _sim([DEATH], on)
	_death(sim)
	var mira := sim.find_adventurer("a1")
	assert_eq(HallTalk.mind_memory(sim, mira), {}, "what is on her mind comes to the desk instead")
	assert_false(HallTalk.has_word(sim, mira), "and does not show in the hall")
	var view: Dictionary = sim.talk("a1")["conversation"]
	assert_true(view.has("approaches"), "the question sheet at once, after a greeting")


# --- Saved -------------------------------------------------------------------------------


func test_a_scene_waiting_at_the_desk_is_saved() -> void:
	var sim := _sim([QUARREL])
	_quarrel(sim, "a1", "a3")
	H.end_days(sim, 1)
	var loaded := Simulation.from_save(sim.data, bytes_to_var(var_to_bytes(sim.snapshot())))
	assert_eq(_minded(loaded), ["a1"])
	assert_eq(loaded.find_adventurer("a1").mind_mark, sim.find_adventurer("a1").mind_mark)
	_answer(loaded, "a1", "accept")
	assert_eq(loaded.find_adventurer("a1").promises.size(), 1, "answered after loading")


func test_a_save_with_nothing_on_their_mind_holds_nothing_new() -> void:
	var sim := _sim([QUARREL], {})
	H.end_days(sim, 1)
	for row: Variant in sim.snapshot()["adventurers"]:
		for field: String in ["mind_scene", "mind_mark", "mind_later"]:
			assert_false((row as Dictionary).has(field), "%s is saved only when set" % field)
