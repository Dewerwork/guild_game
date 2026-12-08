extends GutTest
## FinishedTalks: each new day, every client's interview that is over and
## whose client has left the desk, and every debrief that is over, is let go
## of. Nothing still under way goes, and no other kind of talk.

const H := preload("res://tests/helpers.gd")
const RandomPlayer := preload("res://tools/random_player.gd")


## Over a whole campaign, checked every morning.
func test_each_new_day_lets_go_of_interviews_and_debriefs_that_are_over() -> void:
	var sim := Simulation.new(H.content_data(), 5)
	var player := RandomPlayer.new(5)
	var interviews := {}
	var debriefs := {}
	while not sim.campaign_over:
		player.play_day(sim)
		if sim.campaign_over:
			break
		for quest_id: String in sim.intake:
			assert_true(sim.conversations.has(Simulation.intake_key(quest_id)),
				"%s is at the desk, so its interview is kept" % quest_id)
		for key: Variant in sim.conversations:
			var text := str(key)
			var conversation: Conversation = sim.conversations[key]
			if text.begins_with("intake:"):
				interviews[text] = true
				assert_false(conversation.ended and not sim.intake.has(text.trim_prefix("intake:")),
					"%s is over and its client has gone, so it was let go of" % text)
			elif text.begins_with("debrief:"):
				debriefs[text] = true
				assert_false(conversation.ended, "%s was over by the night, so it was let go of" % text)
	# A debrief is made and over within its day, so a morning never sees one.
	assert_true(debriefs.is_empty(), "no debrief outlived its day")
	var debriefed := sim.action_log.filter(func(action: Dictionary) -> bool: return action["action"] == "debrief")
	assert_gt(debriefed.size(), 10, "plenty of parties were debriefed")
	assert_gt(interviews.size(), 20, "plenty of clients came in")
	var kept := sim.conversations.keys().filter(func(key: Variant) -> bool: return str(key).begins_with("intake:"))
	assert_lt(kept.size(), sim.quests.size() / 2, "most of the clients' interviews were let go of")


## A talk of any other kind stays when it is over: the next one replaces it.
func test_other_talks_stay_when_they_are_over() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D")])
	assert_true(sim.talk("a1")["ok"])
	(sim.conversations["adventurer:a1"] as Conversation).finish("goodbye")
	sim.end_day()
	assert_true(sim.conversations.has("adventurer:a1"), "a chat in the hall is kept until the next one")
