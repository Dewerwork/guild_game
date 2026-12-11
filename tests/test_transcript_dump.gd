extends GutTest
## The dialog work's measuring stick (dialog direction, stage 0): the
## curious player, which talks to everyone in the hall and asks after
## everything, and the transcript tool, which hears every line said.

const H := preload("res://tests/helpers.gd")
const CuriousPlayer := preload("res://tools/curious_player.gd")
const TranscriptDump := preload("res://tools/transcript_dump.gd")


func after_each() -> void:
	Conversation.listener = Callable()


func _sim() -> Simulation:
	return Simulation.new(H.content_data({"gossip.enabled": true}), 3)


func test_the_curious_player_talks_to_everyone_in_the_hall_every_day() -> void:
	var sim := _sim()
	var said: Array[String] = []
	Conversation.listener = func(key: String, _entry: Dictionary) -> void:
		if key.begins_with("adventurer:") and not said.has(key):
			said.append(key)
	var player := CuriousPlayer.new(3)
	var in_hall: Array[String] = []
	player.on_day_end = func(world: Simulation) -> void:
		for row: Dictionary in world.view()["hall"]:
			in_hall.append(Simulation.chat_key(str(row["id"])))
	player.play_day(sim)
	assert_false(in_hall.is_empty(), "someone is in the hall on the first day")
	for key: String in in_hall:
		assert_true(said.has(key), "%s was talked to" % key)


func test_it_asks_after_many_things_and_never_passes_on_gossip_or_promises() -> void:
	var sim := _sim()
	var asked: Array[String] = []
	Conversation.listener = func(_key: String, entry: Dictionary) -> void:
		if str(entry["speaker"]) == "clerk":
			asked.append(str(entry["text"]))
	var player := CuriousPlayer.new(3)
	for day: int in range(3):
		player.play_day(sim)
	assert_gt(asked.size(), 20, "a curious clerk asks a great deal in three days")
	for action: Dictionary in sim.action_log:
		if str(action.get("action", "")) != "ask":
			continue
		var topic := str((action["args"] as Array)[1])
		assert_false(CuriousPlayer.LEAVES.has(topic.get_slice(":", 0)), "never asks %s" % topic)


func test_it_asks_first_what_it_has_asked_them_about_longest_ago() -> void:
	var player := CuriousPlayer.new(1)
	var choices := [
		{"id": "keeping", "topic": true}, {"id": "work", "topic": true}, {"id": "quest:q1", "topic": true},
		{"id": "promise:x:y", "topic": true}, {"id": "goodbye", "text": "That's all."},
	]
	var none: Array[String] = []
	assert_eq(player._next_topic(null, "a1", choices, none), "keeping", "never asked, in the order offered")
	player._asked["a1|keeping"] = 5
	player._asked["a1|work"] = 3
	assert_eq(player._next_topic(null, "a1", choices, none), "quest:q1", "never asked comes before asked")
	player._asked["a1|quest:q1"] = 4
	assert_eq(player._next_topic(null, "a1", choices, none), "work", "then the one asked longest ago")
	var asked_now: Array[String] = ["work", "quest:q1", "keeping"]
	assert_eq(player._next_topic(null, "a1", choices, asked_now), "", "a promise is never made")


func test_a_reply_to_what_they_raised_is_said_before_any_topic() -> void:
	var player := CuriousPlayer.new(1)
	assert_eq(player._reply([{"id": "keeping", "topic": true}, {"id": "see_to_kit", "heading": "Business", "text": "x"},
		{"id": "goodbye", "text": "That's all."}]), "", "business and the goodbye are not replies")
	assert_eq(player._reply([{"id": "keeping", "topic": true}, {"id": "what_happened", "text": "What happened?"},
		{"id": "goodbye", "text": "That's all."}]), "what_happened")


func test_the_listener_hears_every_line_and_changes_nothing() -> void:
	var heard: Array[Dictionary] = []
	var plain := _sim()
	var listened := _sim()
	Conversation.listener = func(key: String, entry: Dictionary) -> void:
		heard.append({"key": key, "text": str(entry["text"])})
	var player := CuriousPlayer.new(3)
	player.play_day(listened)
	Conversation.listener = Callable()
	CuriousPlayer.new(3).play_day(plain)
	assert_false(heard.is_empty())
	assert_eq(JSON.stringify(listened.view()), JSON.stringify(plain.view()), "listening moves nothing")
	var chat_lines := 0
	for entry: Dictionary in heard:
		if str(entry["key"]).begins_with("adventurer:"):
			chat_lines += 1
	var in_transcripts := 0
	for key: Variant in listened.conversations:
		if str(key).begins_with("adventurer:"):
			in_transcripts += (listened.conversations[key] as Conversation).transcript.size()
	assert_eq(chat_lines, in_transcripts, "every line of every chat")


func test_lines_are_sorted_into_the_audits_categories() -> void:
	assert_eq(TranscriptDump.category_of_line("opener", ""), "Openers (what's on their mind)")
	assert_eq(TranscriptDump.category_of_line("greeting", ""), "Greetings, goodbyes & excuses")
	assert_eq(TranscriptDump.category_of_line("answer", "person.shared"), "Answers: people & relationships")
	assert_eq(TranscriptDump.category_of_line("answer", "work.with"), "Answers: people & relationships")
	assert_eq(TranscriptDump.category_of_line("answer", "work.seek"), "Work, requests & refusals")
	assert_eq(TranscriptDump.category_of_line("answer", "quest.incident"), "Answers: quests")
	assert_eq(TranscriptDump.category_of_line("answer", "yourself.reminder"), "Answers: about themselves")
	assert_eq(TranscriptDump.category_of_line("answer", "pass.new"), "Gossip, rumours & honesty")
	assert_eq(TranscriptDump.category_of_line("rumour", ""), "Gossip, rumours & honesty")
	assert_eq(TranscriptDump.category_of_line("answer", "promise"), "Promises")
	for kind: String in LineBank.KINDS:
		assert_true(TranscriptDump.CATEGORIES.has(TranscriptDump.category_of_line(kind, "")), kind)
	for topic: String in LineBank.TOPICS:
		assert_true(TranscriptDump.CATEGORIES.has(TranscriptDump.category_of_line("answer", topic)), topic)
