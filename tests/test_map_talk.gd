extends GutTest
## Markers from conversation (regional map M6; regional-map-build-brief.md
## section 10): what a party saw on each stretch of its road is an event its
## survivors remember and gossip passes on, carrying the party as its origin
## (SRC-2). Asked about the roads in the hall, or overheard, someone puts
## what they know on the clerk's map as hearsay: two origins make it likely,
## and one origin is one however many mouths it passed through (SRC-1).

const H := preload("res://tests/helpers.gd")
const ON := {"region.enabled": true, "route.enabled": true, "nav.enabled": true, "map.enabled": true,
	"resolution.layers": true, "gossip.enabled": true}
## The words the party says of each stretch (data/road_notes.json).
const OUT_WORDS := "ambushes on it"
const HOME_WORDS := "wolves in daylight"


func _sim(overrides: Dictionary = {}) -> Simulation:
	var all := ON.duplicate()
	all.merge(overrides, true)
	var sim := H.quiet_sim({"region_place": "westcombe", "party_size": 2, "visible_tags": []},
		[H.adventurer("a1", "Fighter", "D"), H.adventurer("a2", "Cleric", "D"), H.adventurer("a3", "Rogue", "D"),
			H.adventurer("a4", "Monk", "D")], all)
	H.post(sim, "q1", "D", 2)
	return sim


func _road(sim: Simulation) -> String:
	return str(sim.data.roads[0]["id"])


func _road_cells(sim: Simulation) -> Array:
	return Region.map().ways[_road(sim)]["cells"]


## A party of these members back along the first cells of the road: ambushed
## on the way out, followed home by wolves.
func _back(sim: Simulation, id: int, members: Array[String]) -> Party:
	var cells := _road_cells(sim)
	var walked: Array = []
	for i: int in range(6):
		walked.append([(cells[i] as Vector2i).x, (cells[i] as Vector2i).y, 0.25 * float(i)])
	var party := Party.new()
	party.id = id
	party.quest_id = "q1"
	party.road_id = _road(sim)
	party.member_ids.assign(members)
	for member_id: String in members:
		party.fates[member_id] = Outcome.FATE_NONE
	party.trip = {"cells": walked, "turn": 2}
	party.layers.assign([{"layer": LayerFit.TRAVEL, "tier": {"id": "ambushed"}}, {"layer": LayerFit.MAIN, "tier": {"id": "triumph"}},
		{"layer": LayerFit.RETURN, "tier": {"id": "clean_success"}, "encounter": {"tag": "beasts", "from": ReturnTrouble.FROM_ROAD}}])
	return party


func _sightings(sim: Simulation) -> Array[Dictionary]:
	return sim.events.of_type(MapNotes.SIGHTING)


## The road marker of these words, as the map draws it, or {}.
func _heard(sim: Simulation, words: String) -> Dictionary:
	for mark: Dictionary in MapNotes.view(sim)["markers"]:
		if str(mark.get("kind", "")) == "road" and str(mark["texts"][0]).begins_with(words + ","):
			return mark
	return {}


## The marker of these words as it is kept, with its reports.
func _kept(sim: Simulation, words: String) -> Dictionary:
	for marker: Dictionary in sim.map_notes.get(MapNotes.MARKERS, []):
		if str(marker["words"]) == words:
			return marker
	return {}


## The clerk asks them about the road; returns what they said.
func _ask(sim: Simulation, adventurer_id: String, topic: String) -> Dictionary:
	var key := "adventurer:" + adventurer_id
	if not sim.conversations.has(key) or not (sim.conversations[key] as Conversation).is_open():
		sim.talk(adventurer_id)
	var result := sim.ask(key, topic, "warm")
	assert_true(bool(result.get("ok", false)), "asked: %s" % result.get("reason", ""))
	# The conversation's own transcript keeps which line was said.
	var transcript: Array = (sim.conversations[key] as Conversation).transcript
	return transcript[transcript.size() - 1]


func test_a_debrief_leaves_the_party_remembering_each_stretch_it_walked() -> void:
	var sim := _sim()
	var party := _back(sim, 4, ["a1", "a2"] as Array[String])
	RoadNotes.after_debrief(sim, party, sim.quests["q1"])
	var seen := _sightings(sim)
	assert_eq(seen.size(), 2, "the road out and the road home")
	var out: Dictionary = seen[0]["facts"]
	var home: Dictionary = seen[1]["facts"]
	assert_eq([str(out["words"]), str(out["stretch"]), bool(out["moves"])], [OUT_WORDS, "out", false])
	assert_eq([str(home["words"]), str(home["stretch"]), bool(home["moves"])], [HOME_WORDS, "home", true])
	assert_eq(str(out["origin"]), "party:4", "the party is the origin (SRC-2)")
	assert_eq(str(out["road"]), _road(sim))
	assert_eq(Vector2i(int(out["x"]), int(out["y"])), MapNotes.stretch_cell(party, sim.data, LayerFit.TRAVEL),
		"where the road out went worst")
	assert_eq(Vector2i(int(home["x"]), int(home["y"])), MapNotes.stretch_cell(party, sim.data, LayerFit.RETURN))
	for member_id: String in ["a1", "a2"]:
		var remembered := sim.find_adventurer(member_id).memories.filter(func(memory: Dictionary) -> bool:
			return [int(seen[0]["id"]), int(seen[1]["id"])].has(int(memory["event"])))
		assert_eq(remembered.size(), 2, "%s remembers both" % member_id)
	assert_eq(str(_heard(sim, HOME_WORDS).get("level", "")), "reported", "the debrief tells the last stretch")
	assert_true(_heard(sim, OUT_WORDS).is_empty(), "the road out reaches the desk only by talk")
	assert_true(sim.knowledge.told_by("a1").has(int(seen[1]["id"])), "what they said at the debrief counts as told")
	assert_false(sim.knowledge.told_by("a1").has(int(seen[0]["id"])))


func test_with_the_map_off_nobody_remembers_the_road_and_there_are_no_road_topics() -> void:
	var sim := _sim({"map.enabled": false})
	RoadNotes.after_debrief(sim, _back(sim, 4, ["a1", "a2"] as Array[String]), sim.quests["q1"])
	assert_true(_sightings(sim).is_empty())
	sim.talk("a3")
	var talk := HallTalk.new(sim, sim.find_adventurer("a3"), sim.conversations["adventurer:a3"])
	assert_false(talk.topic_choices().any(func(topic: Dictionary) -> bool:
		return str(topic["id"]) == "roads" or str(topic["id"]).begins_with("road:")))
	assert_false(talk.offers("roads"))


func test_the_roads_are_topics_any_road_and_each_by_name() -> void:
	var sim := _sim()
	sim.talk("a3")
	var talk := HallTalk.new(sim, sim.find_adventurer("a3"), sim.conversations["adventurer:a3"])
	var topics := talk.topic_choices()
	var any: Array = topics.filter(func(topic: Dictionary) -> bool: return str(topic["id"]) == "roads")
	assert_eq(any.size(), 1)
	assert_false(bool(any[0]["more"]), "on the first page")
	var each: Array = topics.filter(func(topic: Dictionary) -> bool: return str(topic["id"]).begins_with("road:"))
	assert_eq(each.size(), sim.data.roads.size(), "one for each road")
	var name := str(sim.data.road_def(_road(sim))["name"])
	assert_true(each.any(func(topic: Dictionary) -> bool: return str(topic["text"]).contains(name)))
	assert_true(each.all(func(topic: Dictionary) -> bool: return bool(topic["more"])), "on the next page")
	assert_string_contains(talk.clerk_line("road:" + _road(sim), "warm"), name)


func test_asked_about_the_road_a_party_member_tells_what_the_debrief_did_not() -> void:
	var sim := _sim()
	var party := _back(sim, 4, ["a1", "a2"] as Array[String])
	RoadNotes.after_debrief(sim, party, sim.quests["q1"])
	var said := _ask(sim, "a1", "road:" + _road(sim))
	assert_string_contains(str(said["text"]).to_lower(), OUT_WORDS, "the road out, which the debrief left out")
	assert_string_starts_with(str(said.get("line_id", "")), "generic.rumour.road_seen.seen_out")
	var mark := _heard(sim, OUT_WORDS)
	assert_eq(str(mark["level"]), "hearsay", "said in the hall, not at a debrief (MRK-1)")
	assert_eq(Vector2i(int(mark["x"]), int(mark["y"])), MapNotes.stretch_cell(party, sim.data, LayerFit.TRAVEL),
		"where they saw it")
	assert_eq(int(mark["spread"]), 3, "drawn as a rough area (MRK-9)")
	assert_string_contains(str(mark["texts"][0]), sim.find_adventurer("a1").name, "from whom")
	var reports: Array = _kept(sim, OUT_WORDS)["reports"]
	assert_eq([str(reports[0]["source"]), str(reports[0]["origin"])], [RoadNotes.TALK, "party:4"])
	said = _ask(sim, "a1", "roads")
	assert_eq(str(said.get("line_id", "")).get_slice(".", 1), "roads", "nothing more to tell: %s" % said["text"])
	var markers := (sim.map_notes[MapNotes.MARKERS] as Array).size()
	said = _ask(sim, "a2", "roads")
	assert_string_contains(str(said["text"]).to_lower(), OUT_WORDS, "asked of any road, the other tells the same")
	assert_eq((sim.map_notes[MapNotes.MARKERS] as Array).size(), markers, "no new marker")
	assert_eq((_kept(sim, OUT_WORDS)["reports"] as Array).size(), 1, "one origin, however many tell it (SRC-1)")


func test_gossip_carries_the_origin_and_two_parties_make_it_likely() -> void:
	var sim := _sim({"gossip.base_percent": 100, "gossip.score.cap": 100, "gossip.score.discreet": 0})
	RoadNotes.after_debrief(sim, _back(sim, 4, ["a1", "a2"] as Array[String]), sim.quests["q1"])
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var today := Gossip.new_day({})
	for i: int in range(2):
		Gossip.tell_one(sim, sim.find_adventurer("a1"), sim.find_adventurer("a3"), rng, today)
	var heard := sim.find_adventurer("a3").memories.filter(func(memory: Dictionary) -> bool:
		return str(Gossip.event_of(sim, int(memory["event"]))["type"]) == MapNotes.SIGHTING)
	assert_eq(heard.size(), 2, "a3 was told of both stretches")
	assert_true(heard.all(func(memory: Dictionary) -> bool: return Gossip.is_heard(memory)))
	var said := _ask(sim, "a3", "road:" + _road(sim))
	assert_string_starts_with(str(said.get("line_id", "")), "generic.rumour.road_seen.heard")
	_ask(sim, "a3", "road:" + _road(sim))
	var mark := _heard(sim, OUT_WORDS)
	assert_eq(str(mark["level"]), "hearsay")
	var reports: Array = _kept(sim, OUT_WORDS)["reports"]
	assert_eq(str(reports[0]["origin"]), "party:4", "the origin copied as it passed (SRC-2)")
	assert_eq(str(reports[0]["from"]), sim.find_adventurer("a3").name)
	assert_eq(str(_heard(sim, HOME_WORDS)["level"]), "reported", "told again, the debrief still counts")
	# Another party, another origin.
	RoadNotes.after_debrief(sim, _back(sim, 5, ["a4"] as Array[String]), sim.quests["q1"])
	_ask(sim, "a4", "road:" + _road(sim))
	assert_eq(str(_heard(sim, OUT_WORDS)["level"]), "likely", "hearsay from two origins (MRK-1)")
	assert_eq(str(_heard(sim, HOME_WORDS)["level"]), "confirmed", "and two debriefs")


func test_overheard_in_the_hall_it_goes_on_the_map_too() -> void:
	var sim := _sim()
	RoadNotes.after_debrief(sim, _back(sim, 4, ["a1", "a2"] as Array[String]), sim.quests["q1"])
	var out: Dictionary = _sightings(sim)[0]
	Gossip.overheard(sim, {"rumour": {"teller": "a2", "event": int(out["id"]), "changes": {}}}, "hall")
	assert_eq(str(_heard(sim, OUT_WORDS)["level"]), "hearsay")
	assert_eq(str((_kept(sim, OUT_WORDS)["reports"] as Array)[0]["from"]), sim.find_adventurer("a2").name)


func test_someone_who_knows_nothing_of_the_road_says_so_and_nothing_is_marked() -> void:
	var sim := _sim()
	var said := _ask(sim, "a4", "road:" + _road(sim))
	assert_eq(str(said.get("line_id", "")).get_slice(".", 1), "roads", "the nothing-heard line: %s" % said["text"])
	assert_false((sim.map_notes.get(MapNotes.MARKERS, []) as Array).any(func(marker: Dictionary) -> bool:
		return str(marker["about"]) == _road(sim)))
	RoadNotes.after_debrief(sim, _back(sim, 4, ["a1", "a2"] as Array[String]), sim.quests["q1"])
	var other := str(sim.data.roads[1]["id"])
	said = _ask(sim, "a1", "road:" + other)
	assert_eq(str(said.get("line_id", "")).get_slice(".", 1), "roads", "nothing of another road")


## The road questions on their sheet now.
func _road_topics(sim: Simulation, adventurer_id: String) -> Array[String]:
	var talk := HallTalk.new(sim, sim.find_adventurer(adventurer_id), sim.conversations["adventurer:" + adventurer_id])
	var ids: Array[String] = []
	for topic: Dictionary in talk.topic_choices():
		if str(topic["id"]).begins_with("road"):
			ids.append(str(topic["id"]))
	return ids


func test_with_long_gaps_nothing_on_a_road_takes_the_roads_off_until_there_is_a_sighting_to_tell() -> void:
	var sim := _sim({"dialog.long_gaps": true})
	var road := "road:" + _road(sim)
	var other := "road:" + str(sim.data.roads[1]["id"])
	var said := _ask(sim, "a1", other)
	assert_eq(str(said.get("line_id", "")).get_slice(".", 1), "roads", "nothing on it: %s" % said["text"])
	assert_eq(_road_topics(sim, "a1"), [] as Array[String], "every road is off the sheet")
	RoadNotes.after_debrief(sim, _back(sim, 4, ["a1", "a2"] as Array[String]), sim.quests["q1"])
	assert_eq(_road_topics(sim, "a1"), ["roads", road] as Array[String],
		"the road with something to tell comes back, and any road")
	said = _ask(sim, "a1", road)
	assert_string_contains(str(said["text"]).to_lower(), OUT_WORDS)
	assert_eq(_road_topics(sim, "a1"), [] as Array[String], "told, it goes again")


func test_hearsay_first_then_a_debrief_from_the_same_origin_is_the_report() -> void:
	var sim := _sim()
	var road := _road(sim)
	RoadNotes.hear(sim, road, "armed men on it", RoadNotes.TALK, "Hob", "party:7")
	assert_eq(str(_heard(sim, "armed men on it")["level"]), "hearsay")
	RoadNotes.hear(sim, road, "armed men on it", RoadNotes.DEBRIEF, "the party", "party:7")
	assert_eq(str(_heard(sim, "armed men on it")["level"]), "reported", "the party's own report counts (MRK-1)")
	var reports: Array = _kept(sim, "armed men on it")["reports"]
	assert_eq(reports.size(), 1, "still one origin")
	RoadNotes.hear(sim, road, "armed men on it", RoadNotes.TALK, "Wren", "party:7")
	assert_eq(str((_kept(sim, "armed men on it")["reports"] as Array)[0]["source"]), RoadNotes.DEBRIEF,
		"hearsay of it later takes nothing away")


func test_a_sighting_heard_late_places_by_when_it_was_seen() -> void:
	var sim := _sim()
	var road := _road(sim)
	var cells := _road_cells(sim)
	var first_day := sim.calendar.day
	H.end_days_until(sim, first_day + 3)
	RoadNotes.hear(sim, road, HOME_WORDS, RoadNotes.DEBRIEF, "the party", "party:4", cells[4], true)
	RoadNotes.hear(sim, road, HOME_WORDS, RoadNotes.TALK, "Hob", "party:3", cells[0], true, first_day)
	var mark := _heard(sim, HOME_WORDS)
	assert_eq(Vector2i(int(mark["x"]), int(mark["y"])), cells[4] as Vector2i, "an older sighting moves nothing")
	assert_eq(int(mark["seen_day"]), first_day + 3)
	assert_true((mark["was"] as Array).is_empty())
	RoadNotes.hear(sim, road, "snares laid across it", RoadNotes.TALK, "Hob", "party:3", cells[2], false, first_day)
	var snares := _heard(sim, "snares laid across it")
	assert_eq(Vector2i(int(snares["x"]), int(snares["y"])), cells[2] as Vector2i, "where it was seen")
	assert_eq(int(snares["seen_day"]), first_day, "and when, not when it was heard")
	assert_eq(int(snares["heard_day"]), first_day + 3)
