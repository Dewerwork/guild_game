extends GutTest
## Misremembering (conversation requirements MEM-7, MEM-8, MEM-12, MEM-13,
## HON-7): as time goes on, someone's memory of what they were at drifts by
## their personality. They tell it bigger or play it down, shift the blame
## off themselves, or recast their own part, and they believe their
## version. Only soft facts drift; it is never marked as a lie. Behind
## memory.misremember, off in the tests' tuning, on in the game's.

const H := preload("res://tests/helpers.gd")
const ON := {"memory.misremember": true}
## Every way of misremembering, taking hold every time.
const EVERY_TIME := 100


func _named(id: String, name: String, fields: Dictionary = {}) -> Dictionary:
	var out := {"name": name}
	out.merge(fields, true)
	return H.adventurer(id, "Fighter", "D", out)


## Mira (with this temperament), Tomas and Cass, and the game's ways of
## misremembering, each taking hold every time.
func _hall(temperament: Dictionary = {}, overrides: Dictionary = ON) -> Simulation:
	var sim := H.quiet_sim({}, [_named("a1", "Mira Hale", {"temperament": temperament}), _named("a2", "Tomas Reed"),
		_named("a3", "Cass Wren")], overrides)
	var every_time: Array[Dictionary] = []
	for record: Dictionary in sim.data.misremembering:
		var copy := record.duplicate(true)
		copy["percent"] = EVERY_TIME
		every_time.append(copy)
	sim.data.misremembering.assign(every_time)
	return sim


func _event(sim: Simulation, type: String, people: Dictionary, facts: Dictionary = {}, quest_id: String = "") -> Dictionary:
	return sim.events.find(sim.events.write(sim.calendar.day, type, 2, people, facts, [], quest_id))


## Her memory of it, had this many days.
func _remember(sim: Simulation, event: Dictionary, part: String, days: int = 30, valence: int = -30) -> Dictionary:
	var memory := {"event": int(event["id"]), "part": part, "via": EventLog.via_for(part),
		"learned": sim.calendar.day - days, "valence": valence, "strength": 45, "floor": 45, "half_life": 60}
	sim.find_adventurer("a1").memories.append(memory)
	return memory


func _mira(sim: Simulation) -> Adventurer:
	return sim.find_adventurer("a1")


# --- By temperament ----------------------------------------------------------------------


func test_the_undisciplined_remember_a_hurt_as_worse_once_time_has_passed() -> void:
	var sim := _hall({"discipline": 20})
	var hurt := _event(sim, "hurt", {"a1": "hurt"}, {"condition": "Hurt", "where": "training"})
	var memory := _remember(sim, hurt, "hurt", 0)
	assert_eq(Misremember.changes(sim, _mira(sim), hurt), {}, "fresh, it is as it was")
	memory["learned"] = sim.calendar.day - sim.tuning.get_int("memory.misremember_after_days")
	assert_eq(Misremember.changes(sim, _mira(sim), hurt), {"condition": "Badly hurt", "size": 3})


func test_the_brave_play_their_own_hurts_down_and_not_what_they_saw() -> void:
	var sim := _hall({"courage": 80})
	var hurt := _event(sim, "hurt", {"a1": "hurt"}, {"condition": "Badly hurt", "where": "training"})
	_remember(sim, hurt, "hurt")
	assert_eq(Misremember.changes(sim, _mira(sim), hurt), {"condition": "Hurt", "size": 1})
	var seen := _event(sim, "hurt", {"a2": "hurt", "a1": "saw"}, {"condition": "Badly hurt"}, "q1")
	_remember(sim, seen, "saw")
	assert_eq(Misremember.changes(sim, _mira(sim), seen), {}, "someone else's hurt is as it was")


func test_the_hard_hearted_shift_blame_off_themselves_onto_someone_who_was_there() -> void:
	var sim := _hall({"empathy": 20})
	var hurt := _event(sim, "hurt", {"a2": "hurt", "a1": "saw", EventLog.CLERK: "debriefed"},
		{"condition": "Hurt", "blame": "a1"}, "q1")
	_remember(sim, hurt, "saw")
	assert_eq(Misremember.changes(sim, _mira(sim), hurt), {"blame": "a2"}, "never Cass, who was not there")
	var not_hers := _event(sim, "hurt", {"a2": "hurt", "a1": "saw", "a3": "saw"}, {"condition": "Hurt", "blame": "a3"}, "q1")
	_remember(sim, not_hers, "saw")
	assert_eq(Misremember.changes(sim, _mira(sim), not_hers), {}, "blame that was not hers stays")


func test_the_ambitious_recast_their_own_part() -> void:
	var sim := _hall({"ambition": 80})
	var pushed := _event(sim, "pushed_on", {"a1": "led", "a2": "followed"}, {"went_badly": true}, "q1")
	_remember(sim, pushed, "led")
	assert_eq(Misremember.changes(sim, _mira(sim), pushed), {"went_badly": false}, "it went well enough, to hear her")
	var blow := _event(sim, "took_the_blow", {"a1": "shielded", "a2": "spared"}, {"life": false}, "q1")
	_remember(sim, blow, "shielded", 30, 25)
	assert_eq(Misremember.changes(sim, _mira(sim), blow), {"life": true}, "the blow she took saved a life")


func test_the_modest_play_their_own_part_down() -> void:
	var sim := _hall({"empathy": 80, "ambition": 20})
	var blow := _event(sim, "took_the_blow", {"a1": "shielded", "a2": "spared"}, {"life": true}, "q1")
	_remember(sim, blow, "shielded", 30, 25)
	assert_eq(Misremember.changes(sim, _mira(sim), blow), {"life": false})


func test_someone_even_tempered_remembers_it_as_it_was() -> void:
	var sim := _hall()
	var hurt := _event(sim, "hurt", {"a1": "hurt"}, {"condition": "Hurt", "where": "training", "blame": "a1"})
	_remember(sim, hurt, "hurt")
	assert_eq(Misremember.changes(sim, _mira(sim), hurt), {})


func test_whether_it_takes_hold_is_fixed_for_the_person_and_the_event() -> void:
	var held := 0
	for event_id: int in range(1, 201):
		var first := Misremember.takes_hold("a1", event_id, "exaggerate", 50)
		assert_eq(Misremember.takes_hold("a1", event_id, "exaggerate", 50), first)
		held += 1 if first else 0
	assert_between(held, 70, 130, "about half of 200 at 50 percent")


# --- Hard facts never drift --------------------------------------------------------------


func test_only_soft_facts_drift_for_any_event_and_anyone() -> void:
	var sim := _hall({"discipline": 0, "empathy": 0, "courage": 100, "ambition": 100})
	var facts := {"condition": "Hurt", "blame": "a1", "went_badly": true, "life": false, "tier": "bad_failure",
		"rank": "C", "reason": "grief", "where": "training", "share": 10}
	for type: Variant in EventLog.TYPES:
		for part: Variant in EventLog.TYPES[type]:
			var event := _event(sim, str(type), {"a1": str(part), "a2": "saw"}, facts, "q1")
			_remember(sim, event, str(part))
			for fact: Variant in Misremember.changes(sim, _mira(sim), event):
				assert_true(EventLog.is_soft(str(type), str(fact)), "%s %s: %s is hard" % [type, part, fact])


func test_a_death_their_backstory_and_news_they_heard_are_left_alone() -> void:
	var sim := _hall({"discipline": 0})
	var died := _event(sim, "died", {"a2": "died", "a1": "saw"}, {}, "q1")
	_remember(sim, died, "saw")
	var changes := Misremember.changes(sim, _mira(sim), died)
	assert_false(changes.has("type") or changes.has("people"), "who died, and who was there, stay")
	var backstory := {"id": -1, "day": 0, "type": "hurt", "size": 2, "people": {"a1": "hurt"},
		"facts": {"condition": "Hurt"}, "quest": "", "witnesses": []}
	assert_eq(Misremember.changes(sim, _mira(sim), backstory), {}, "their own backstory")
	var heard := _event(sim, "hurt", {"a2": "hurt"}, {"condition": "Hurt", "where": "training"})
	_remember(sim, heard, EventLog.HEARD_PART)
	assert_eq(Misremember.changes(sim, _mira(sim), heard), {}, "news has gossip's drift, not this")


# --- They believe it -----------------------------------------------------------------------


func test_they_believe_their_version_and_pass_it_on() -> void:
	var sim := _hall({"discipline": 20})
	var hurt := _event(sim, "hurt", {"a1": "hurt"}, {"condition": "Hurt", "where": "training"})
	var memory := _remember(sim, hurt, "hurt")
	var believed := Gossip.believed(sim, "a1", hurt)
	assert_eq(str(believed["facts"]["condition"]), "Badly hurt")
	assert_true(bool(believed["drifted"]))
	assert_eq(str(Stances.believed_event(sim, _mira(sim), memory)["facts"]["condition"]), "Badly hurt")
	var rng := RandomNumberGenerator.new()
	assert_eq(Gossip.drift(sim, _mira(sim), memory, hurt, rng), {"condition": "Badly hurt", "size": 3},
		"she passes on her version, as she believes it")
	assert_eq(str(sim.events.find(int(hurt["id"]))["facts"]["condition"]), "Hurt", "the record is untouched")


func test_she_does_not_catch_the_clerk_out_for_telling_her_own_version() -> void:
	var sim := _hall({"discipline": 20})
	var hurt := _event(sim, "hurt", {"a1": "hurt"}, {"condition": "Hurt", "where": "training"})
	_remember(sim, hurt, "hurt")
	assert_false(Gossip.knows_better(sim, "a1", hurt, {"condition": "Badly hurt", "size": 3}), "her version")
	assert_false(Gossip.knows_better(sim, "a1", hurt, {}), "the truth")
	assert_true(Gossip.knows_better(sim, "a1", hurt, {"size": 5}), "another version")


func test_the_clerk_is_told_her_version_and_it_is_never_marked_as_a_lie() -> void:
	var overrides := ON.duplicate()
	overrides.merge({"dialog.one_thing": true, "dialog.stances": true})
	var sim := _hall({"discipline": 20}, overrides)
	sim.clerk_rank = 99
	var hurt := _event(sim, "hurt", {"a1": "hurt"}, {"condition": "Hurt", "where": "training"})
	_remember(sim, hurt, "hurt", 30, -30)
	var view: Dictionary = sim.talk("a1")["conversation"]
	var said: Dictionary = (view["transcript"] as Array)[0]
	assert_true(str(said["text"]).begins_with("I got badly hurt. "), str(said["text"]))
	assert_false(bool(said.get("lie", false)), "not a lie")
	assert_false(said.has("mark"), "no italics, no aside, at any rank")
	var row := sim.beliefs.latest(EventLog.CLERK, int(hurt["id"]))
	assert_eq(row.get("from", ""), "a1", "the clerk has it from her")
	assert_eq(row.get("changes", {}), {"condition": "Badly hurt", "size": 3}, "in her version")
	assert_eq(row.get("truth", {}), {"condition": "Hurt", "size": 2}, "the truth kept beside it")


func test_with_misremembering_off_everyone_remembers_it_as_it_was() -> void:
	var sim := _hall({"discipline": 0, "empathy": 0, "courage": 100, "ambition": 100}, {})
	var hurt := _event(sim, "hurt", {"a1": "hurt"}, {"condition": "Hurt", "where": "training", "blame": "a1"})
	_remember(sim, hurt, "hurt")
	assert_eq(Misremember.changes(sim, _mira(sim), hurt), {})
	assert_false(bool(Gossip.believed(sim, "a1", hurt)["drifted"]))


# --- Checks ------------------------------------------------------------------------------


func test_the_ways_of_misremembering_are_checked_and_drafts() -> void:
	var data := H.content_data()
	assert_eq(Misremember.validate(data), [] as Array[String], "the game's own")
	assert_gt(data.misremembering.size(), 0)
	for record: Dictionary in data.misremembering:
		assert_true(bool(record.get("draft", false)), "%s is a draft until reviewed" % record["id"])
	data.misremembering.append({"id": "bad", "when": [{"fortune": "good"}, {"trait_at_least": {"cheer": 50}}],
		"change": "sideways", "parts": ["dancer"], "percent": 140, "colour": "red"})
	data.misremembering.append({"id": "bad_set", "when": [], "change": "set", "set": {"rank": "A"}})
	var problems := "\n".join(PackedStringArray(Misremember.validate(data)))
	for expected: String in ["unknown condition fortune", "trait cheer", "changes by sideways", "part dancer", "140%",
			"unknown field colour", "sets rank"]:
		assert_string_contains(problems, expected)
