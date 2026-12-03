extends GutTest
## Recall: what the clerk knows that bears on something said. Never hidden truth.

const H := preload("res://tests/helpers.gd")
const RandomPlayer := preload("res://tools/random_player.gd")


func test_recall_on_a_line_about_a_quest_lists_the_debrief_and_what_was_said_before() -> void:
	var sim := H.quiet_sim({"visible_tags": ["heavy_combat"]}, [H.adventurer("a1", "Fighter", "D", {"dreads": ["heavy_combat"]})])
	var party_id := H.post_and_dispatch(sim, ["a1"], 20)
	H.end_days_until(sim, sim.find_party(party_id).return_day)
	sim.debrief(party_id)
	var opening: Dictionary = sim.talk("a1")["conversation"]["transcript"][0]
	assert_true(opening.get("can_recall", false), "they opened with the quest: %s" % opening)
	sim.end_day()
	sim.talk("a1")
	var view: Dictionary = sim.ask("adventurer:a1", "quest:q1", "warm")["conversation"]
	var line_index := int((view["transcript"] as Array)[-1]["index"])
	var recalled: Dictionary = sim.recall("adventurer:a1", line_index)
	assert_true(recalled["ok"])
	var hows: Array = (recalled["entries"] as Array).map(func(e: Dictionary) -> String: return e["how"])
	assert_has(hows, "report", "the debrief")
	assert_has(hows, "heard", "what they said yesterday")
	var heard: Array = (recalled["entries"] as Array).filter(func(e: Dictionary) -> bool: return e["how"] == "heard")
	assert_eq(heard[0]["words"], opening["text"])
	assert_eq(heard[0]["from"], "Adventurer a1")
	assert_lt(int(heard[0]["day"]), sim.calendar.day)


func test_recall_changes_nothing_and_is_not_recorded() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D")])
	sim.talk("a1")
	sim.ask("adventurer:a1", "yourself", "warm")
	var before := JSON.stringify(sim.snapshot())
	var actions := sim.action_log.size()
	sim.recall("adventurer:a1", 2)
	sim.recall("adventurer:a1", 0)
	assert_false(sim.recall("adventurer:a1", 99)["ok"])
	assert_eq(JSON.stringify(sim.snapshot()), before)
	assert_eq(sim.action_log.size(), actions)


func test_recall_never_returns_anything_the_clerk_does_not_hold() -> void:
	var sim := Simulation.new(H.content_data({"work_requests.chance_percent": 30}), 21)
	var player := RandomPlayer.new(21)
	var checked := 0
	while not sim.campaign_over:
		player.play_day(sim)
		for key: Variant in sim.conversations:
			if not str(key).begins_with("adventurer:"):
				continue
			var transcript: Array = (sim.conversations[key] as Conversation).transcript
			for i: int in range(transcript.size()):
				for entry: Dictionary in sim.recall(str(key), i).get("entries", []):
					checked += 1
					assert_true(_held(sim, entry), "%s line %d: %s" % [key, i, entry])
	assert_gt(checked, 10, "recall was tried on plenty of lines")


## True if the clerk's knowledge has an entry with these words, on that day, known that way.
func _held(sim: Simulation, entry: Dictionary) -> bool:
	for held: Dictionary in sim.knowledge.entries:
		if held["words"] == entry["words"] and int(held["day"]) == int(entry["day"]) and held["how"] == entry["how"]:
			return true
	return false


func test_the_clerks_knowledge_holds_only_events_the_clerk_was_told_of() -> void:
	var sim := Simulation.new(H.content_data(), 4)
	RandomPlayer.new(4).play_campaign(sim)
	for entry: Dictionary in sim.knowledge.entries:
		# What was heard or overheard links an event written before the clerk
		# listened; events never change, so the knowledge is the entry itself.
		if entry["how"] == "heard" or entry["how"] == "overheard":
			continue
		for event_id: Variant in entry["events"]:
			var event := sim.events.find(int(event_id))
			assert_true(EventLog.file_of(str(event["type"])).has("wording"), "a %s can be told to the clerk: %s" % [event["type"], entry])
			assert_true(sim.knowledge.knows_event(int(event_id)))


## Nothing but ClerkKnowledge reads its entries: every reader asks it a
## question, so what the clerk knows has one home.
func test_only_the_clerks_knowledge_reads_its_own_entries() -> void:
	var found: Array[String] = []
	for dir: String in ["res://sim", "res://ui", "res://ui/views", "res://ui/views/rooms", "res://ui/desk", "res://ui/paper", "res://ui/talk"]:
		for file_name: String in DirAccess.get_files_at(dir):
			if file_name.ends_with(".gd") and FileAccess.get_file_as_string(dir.path_join(file_name)).contains("knowledge.entries"):
				found.append(dir.path_join(file_name))
	assert_eq(found, [] as Array[String], "ask ClerkKnowledge a question; add one there if it is missing")


func test_the_clerk_knows_of_an_event_after_a_load_as_before() -> void:
	var sim := Simulation.new(H.content_data(), 4)
	RandomPlayer.new(4).play_campaign(sim)
	var loaded := Simulation.from_save(H.content_data(), sim.snapshot())
	var known := 0
	for event: Dictionary in sim.events.events:
		assert_false(event.has("clerk_knows"), "whether the clerk knows is not part of what happened")
		assert_eq(loaded.knowledge.knows_event(int(event["id"])), sim.knowledge.knows_event(int(event["id"])))
		known += 1 if sim.knowledge.knows_event(int(event["id"])) else 0
	assert_gt(known, 0)
