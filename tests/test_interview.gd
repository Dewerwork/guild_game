extends GutTest
## Seeing clients at the front desk: their pitch, questions and patience,
## what they believe, the rank and the price, haggling, and posting the form.

const H := preload("res://tests/helpers.gd")
const RandomPlayer := preload("res://tools/random_player.gd")
const KEY := "intake:q1"

## Pins the client's patience and purse so tests know what to expect.
const STEADY := {
	"interview.patience_min": 10, "interview.patience_max": 10,
	"haggle.ceiling_percent_min": 20, "haggle.ceiling_percent_max": 20,
}


func _sim(quest_fields: Dictionary = {}, overrides: Dictionary = {}) -> Simulation:
	var all := STEADY.duplicate()
	all.merge(overrides, true)
	return H.single_quest_sim(quest_fields, [H.adventurer("a1", "Cleric", "D")], all)


func _talk(sim: Simulation) -> Conversation:
	return sim.conversations[KEY]


func _last(sim: Simulation) -> String:
	var transcript: Array = sim.conversation_view(KEY)["transcript"]
	return str(transcript[transcript.size() - 1]["text"])


func _choice_ids(sim: Simulation) -> PackedStringArray:
	var out := PackedStringArray()
	for choice: Dictionary in sim.conversation_view(KEY)["choices"]:
		out.append(str(choice["id"]))
	return out


func _form(sim: Simulation) -> Dictionary:
	return sim.conversation_view(KEY)["form"]


func test_seeing_a_client_puts_the_basics_on_the_form() -> void:
	var sim := _sim({"distance_days": 2, "work_days": 1, "deadline_days": 9, "claimed_rank": "E"})
	var waiting: Dictionary = sim.view()["desk"][0]
	assert_false(waiting["seen"])
	assert_false(waiting.has("title"), "the job is not known before they are seen")
	assert_false(_form(sim)["open"])
	assert_false(_form(sim).has("distance_days"))

	assert_true(sim.see_client("q1")["ok"])
	var transcript: Array = sim.conversation_view(KEY)["transcript"]
	assert_eq(transcript.size(), 3, "the clerk's opener, the pitch, and the logistics")
	assert_eq(transcript[0]["speaker"], "clerk")
	assert_eq(transcript[1]["text"], "A quest made for a test.", "the pitch is the client's own words")
	assert_string_contains(transcript[2]["text"], "two days' walk")
	assert_string_contains(transcript[2]["text"], "nine days")
	var form := _form(sim)
	assert_true(form["open"])
	assert_eq(form["distance_days"], 2)
	assert_eq(form["deadline_day"], 10)
	assert_eq(form["claimed_rank"], "E")
	assert_eq(PackedStringArray(form["visible_tags"]), PackedStringArray(["Undead"]))
	waiting = sim.view()["desk"][0]
	assert_true(waiting["seen"])
	assert_eq(waiting["mood"], "Patient")
	assert_eq(sim.calendar.slots_left, 8, "talking is free")
	assert_eq(_choice_ids(sim), PackedStringArray(["ask_hands", "ask_tried", "ask_else", "talk_fee", "turn_away"]))


func test_seeing_a_client_again_picks_up_where_you_left_off() -> void:
	var sim := _sim()
	sim.see_client("q1")
	sim.choose(KEY, "ask_hands")
	var said: int = sim.conversation_view(KEY)["transcript"].size()
	sim.see_client("q1")
	assert_eq(sim.conversation_view(KEY)["transcript"].size(), said, "no second greeting")
	assert_false(_choice_ids(sim).has("ask_hands"), "a question is asked once")


func test_questions_spend_patience_and_running_out_walks_the_client_out() -> void:
	var sim := _sim({}, {"interview.patience_min": 2, "interview.patience_max": 2})
	sim.see_client("q1")
	sim.choose(KEY, "ask_hands")
	assert_eq(_talk(sim).patience, 1)
	assert_eq(sim.view()["desk"][0]["mood"], "Restless")
	sim.choose(KEY, "ask_tried")
	assert_true(sim.conversation_view(KEY)["ended"])
	assert_eq(sim.conversation_view(KEY)["end_reason"], "walked_out")
	assert_eq(_last(sim), "A client walks out.", "the narrator says so")
	assert_eq((sim.quests["q1"] as Quest).status, Quest.Status.WALKED_OUT)
	assert_eq(sim.view()["desk"].size(), 0, "gone from the desk")
	assert_eq(sim.week_summary(1)["walked_out"], 1)
	assert_false(sim.post_quest("q1")["ok"])


func test_a_client_left_waiting_loses_patience_overnight() -> void:
	var sim := _sim({}, {"interview.patience_min": 2, "interview.patience_max": 2})
	sim.end_day()
	assert_eq(sim.view()["desk"].size(), 1, "still waiting after one night")
	sim.end_day()
	assert_eq(sim.view()["desk"].size(), 0, "gone after two")
	assert_eq((sim.quests["q1"] as Quest).status, Quest.Status.WALKED_OUT)
	assert_eq(sim.week_summary(1)["walked_out"], 1)


## INT-8 (PB83): with interview.named_patience, a client's patience is their
## quest's word, ordinary when it gives none; the draw is made all the same.
func test_a_client_names_their_patience_by_need() -> void:
	var words: Dictionary = GameData.load_default().tuning.value("interview.patience_words")
	for word: String in words:
		var sim := _sim({"patience": word}, {"interview.named_patience": true})
		assert_eq((sim.quests["q1"] as Quest).client_patience, int(words[word]), "%s is %d" % [word, words[word]])
		assert_eq(_talk(sim).patience, int(words[word]), "and the talk has it")
	var plain := _sim({}, {"interview.named_patience": true})
	assert_eq((plain.quests["q1"] as Quest).client_patience, int(words["ordinary"]), "a quest with no word is ordinary")


func test_with_named_patience_off_patience_is_drawn_as_before() -> void:
	var sim := _sim({"patience": "brisk"})
	assert_eq((sim.quests["q1"] as Quest).client_patience, 10, "the steady draw, not brisk's four")


func test_naming_patience_leaves_the_rest_of_the_client_as_drawn() -> void:
	var fields := {"patience": "desperate", "hidden_hazards": ["undead"], "true_rank": "C"}
	var off: Quest = _sim(fields, {"interview.patience_min": 5, "interview.patience_max": 8}).quests["q1"]
	var on: Quest = _sim(fields, {"interview.patience_min": 5, "interview.patience_max": 8,
		"interview.named_patience": true}).quests["q1"]
	assert_eq([on.ceiling_percent, on.belief_rumour_tag, on.belief_rumour, on.belief_difficulty, on.belief_party],
		[off.ceiling_percent, off.belief_rumour_tag, off.belief_rumour, off.belief_difficulty, off.belief_party],
		"only patience changes")
	assert_eq(on.client_patience, 10, "desperate")


func test_a_client_passes_on_a_rumour_only_if_they_heard_one() -> void:
	var hazard := {"visible_tags": ["undead"], "hidden_hazards": ["beasts"]}
	var knows := _sim(hazard, {"interview.rumour_true_percent": 100})
	knows.see_client("q1")
	knows.choose(KEY, "ask_else")
	assert_true((knows.data.rumour_lines["beasts"] as Array).has(_last(knows)), "a rumour about beasts: %s" % _last(knows))
	assert_eq(PackedStringArray(_form(knows)["notes"]), PackedStringArray([_last(knows)]), "written on the form in their words")

	var own := _sim(hazard.merged({"rumours": {"beasts": "Big tracks by the stile."}}), {"interview.rumour_true_percent": 100})
	own.see_client("q1")
	own.choose(KEY, "ask_else")
	assert_eq(_last(own), "Big tracks by the stile.", "the quest's own rumour comes first")

	var unaware := _sim(hazard, {"interview.rumour_true_percent": 0, "interview.false_rumour_percent": 0})
	unaware.see_client("q1")
	unaware.choose(KEY, "ask_else")
	assert_eq(_form(unaware)["notes"].size(), 0, "nothing to write down")

	var mistaken := _sim({"visible_tags": ["undead"]}, {"interview.false_rumour_percent": 100})
	mistaken.see_client("q1")
	mistaken.choose(KEY, "ask_else")
	assert_eq(_form(mistaken)["notes"].size(), 1, "a client can be wrong about trouble that is not there")
	assert_ne((mistaken.quests["q1"] as Quest).belief_rumour_tag, "undead", "never about a tag the slip shows")


func test_a_client_hints_at_a_harder_job_only_when_they_know() -> void:
	var harder := {"claimed_rank": "E", "true_rank": "D"}
	var informed := _sim(harder, {"interview.difficulty_true_percent": 100})
	informed.see_client("q1")
	informed.choose(KEY, "ask_tried")
	assert_eq((informed.quests["q1"] as Quest).belief_difficulty, "harder")
	assert_eq(_form(informed)["notes"].size(), 1, "the warning is written down")

	var unaware := _sim(harder, {"interview.difficulty_true_percent": 0})
	unaware.see_client("q1")
	unaware.choose(KEY, "ask_tried")
	assert_eq(_form(unaware)["notes"].size(), 0, "a client who does not know sounds like one who has nothing to say")


func test_the_hidden_truth_never_changes_what_you_are_offered() -> void:
	var plain := _sim({"claimed_rank": "D", "true_rank": "D", "hidden_hazards": [], "party_size": 1})
	var nasty := _sim({"claimed_rank": "D", "true_rank": "C", "hidden_hazards": ["beasts"], "party_size": 3})
	var steps: Array[Callable] = [
		func(sim: Simulation) -> void: sim.see_client("q1"),
		func(sim: Simulation) -> void: sim.choose(KEY, "ask_hands"),
		func(sim: Simulation) -> void: sim.choose(KEY, "ask_tried"),
		func(sim: Simulation) -> void: sim.choose(KEY, "ask_else"),
		func(sim: Simulation) -> void: sim.set_form("q1", "rating", "C"),
		func(sim: Simulation) -> void: sim.set_form("q1", "party_size", 2),
		func(sim: Simulation) -> void: sim.choose(KEY, "talk_fee"),
		func(sim: Simulation) -> void: sim.choose(KEY, "haggle_small"),
		func(sim: Simulation) -> void: sim.choose(KEY, "accept_fee"),
		func(sim: Simulation) -> void: sim.post_quest("q1"),
	]
	for i: int in range(steps.size()):
		steps[i].call(plain)
		steps[i].call(nasty)
		var a := plain.conversation_view(KEY)
		var b := nasty.conversation_view(KEY)
		assert_eq(JSON.stringify(a["choices"]), JSON.stringify(b["choices"]), "step %d: the same choices" % i)
		assert_eq(a["mood"], b["mood"], "step %d: the same mood" % i)
		assert_eq(_talk(plain).patience, _talk(nasty).patience, "step %d: the same patience spent" % i)
		var form_a: Dictionary = a["form"].duplicate()
		var form_b: Dictionary = b["form"].duplicate()
		form_a.erase("notes")
		form_b.erase("notes")
		assert_eq(JSON.stringify(form_a), JSON.stringify(form_b), "step %d: the same form, apart from what they said" % i)
	assert_eq(plain.view()["desk_slips"].size(), 1)
	assert_eq(nasty.view()["desk_slips"].size(), 1)


func test_rating_above_the_clients_estimate_raises_the_price_and_tries_their_patience() -> void:
	var sim := _sim({"claimed_rank": "D", "reward": 400})
	sim.see_client("q1")
	sim.choose(KEY, "talk_fee")
	assert_eq(_form(sim)["offer"], 400, "they open at the quest's reward")
	assert_string_contains(_last(sim), "400")
	sim.set_form("q1", "rating", "C")
	assert_eq(_form(sim)["offer"], 560, "one rank up: 40% more")
	assert_eq(_talk(sim).patience, 9, "arguing one rank up")
	assert_string_contains(_last(sim), "560", "the client says the new figure")
	sim.set_form("q1", "rating", "B")
	assert_eq(_form(sim)["offer"], 785, "two ranks up, to the nearest 5 copper")
	assert_eq(_talk(sim).patience, 8)
	sim.set_form("q1", "rating", "A")
	assert_eq(_form(sim)["offer"], 785, "the price stops rising two ranks above their estimate")
	assert_eq(_talk(sim).patience, 7, "but arguing still costs")
	sim.set_form("q1", "rating", "C")
	sim.set_form("q1", "rating", "B")
	assert_eq(_talk(sim).patience, 7, "a rank already argued costs nothing again")
	sim.set_form("q1", "rating", "E")
	assert_eq(_form(sim)["offer"], 285, "one rank below: less")
	assert_eq(_talk(sim).patience, 7, "rating it lower costs nothing")
	assert_eq(sim.calendar.slots_left, 8)


func test_haggling_meets_you_partway_up_to_a_hidden_ceiling() -> void:
	var sim := _sim({"claimed_rank": "D", "reward": 400})
	sim.see_client("q1")
	sim.choose(KEY, "talk_fee")
	assert_eq(sim.conversation_view(KEY)["choices"][3]["text"], "Could you go a little higher? Say 440 copper.")
	sim.choose(KEY, "haggle_small")
	assert_eq(_form(sim)["offer"], 420, "asked 440, they meet halfway")
	assert_eq(_talk(sim).patience, 9)
	sim.choose(KEY, "haggle_big")
	assert_eq((sim.quests["q1"] as Quest).haggle_result, "refused", "520 is past their 120% ceiling")
	assert_eq(_form(sim)["offer"], 440, "but they edge a little way toward it")
	assert_eq(_talk(sim).patience, 6, "a big push, and more for going past their limit")
	assert_string_contains(_last(sim), "520")
	(sim.quests["q1"] as Quest).offer_percent = 120
	sim.choose(KEY, "haggle_small")
	assert_eq((sim.quests["q1"] as Quest).haggle_result, "final")
	assert_eq(_form(sim)["offer"], 480, "nothing more to be had")
	assert_true(_choice_ids(sim).has("haggle_small"), "the haggling choices stay, so they never give the ceiling away")
	sim.choose(KEY, "accept_fee")
	assert_eq(_form(sim)["agreed_reward"], 480)
	assert_false(_choice_ids(sim).has("haggle_small"), "nothing to haggle once agreed")
	assert_false(_choice_ids(sim).has("accept_fee"))
	assert_true(_form(sim)["rating_locked"])
	sim.see_client("q1")
	assert_false(sim.set_form("q1", "rating", "C")["ok"], "the rank is settled with the fee")


func test_a_small_push_on_a_small_job_closes_the_deal() -> void:
	var sim := _sim({"claimed_rank": "F", "true_rank": "F", "reward": 100})
	sim.see_client("q1")
	sim.choose(KEY, "talk_fee")
	sim.choose(KEY, "haggle_small")
	assert_eq((sim.quests["q1"] as Quest).haggle_result, "deal", "105 against 110 is not worth arguing over")
	assert_eq(_form(sim)["agreed_reward"], 110)
	assert_string_contains(_last(sim), "110")


func test_the_form_needs_a_rank_a_party_size_and_a_fee_before_it_posts() -> void:
	var sim := _sim()
	assert_false(sim.set_form("q1", "rating", "D")["ok"], "not before the client is seen")
	sim.see_client("q1")
	var refused := sim.post_quest("q1")
	assert_false(refused["ok"])
	assert_eq(refused["error"], "The form still needs a rank, a party size and an agreed fee.")
	assert_false(sim.set_form("q1", "party_size", 0)["ok"])
	assert_false(sim.set_form("q1", "party_size", 5)["ok"])
	assert_false(sim.set_form("q1", "colour", "red")["ok"])
	sim.set_form("q1", "rating", "D")
	sim.set_form("q1", "party_size", 2)
	sim.choose(KEY, "ask_else")
	sim.choose(KEY, "talk_fee")
	sim.choose(KEY, "accept_fee")
	assert_true(_form(sim)["complete"])
	assert_eq(sim.calendar.slots_left, 8, "everything so far was free")
	assert_true(sim.post_quest("q1")["ok"])
	assert_eq(sim.calendar.slots_left, 7, "posting is stamped")
	assert_eq(sim.conversation_view(KEY)["end_reason"], "posted")
	assert_eq(sim.view()["desk"].size(), 0)
	assert_true(sim.view()["board"].is_empty(), "the slip lies on the desk until it is pinned")
	var slip: Dictionary = sim.view()["desk_slips"][0]
	assert_eq(slip["rating"], "D")
	assert_eq(slip["recommended_party_size"], 2)
	assert_eq(slip["reward"], 400)
	assert_false(slip.has("party_size"), "the true party size stays hidden")


func test_the_client_pays_the_agreed_fee_and_the_debrief_tells_the_true_party_size() -> void:
	var sim := _sim({"claimed_rank": "F", "true_rank": "F", "reward": 100, "party_size": 2})
	sim.see_client("q1")
	sim.set_form("q1", "rating", "F")
	sim.set_form("q1", "party_size", 1)
	sim.choose(KEY, "talk_fee")
	sim.choose(KEY, "haggle_small")
	sim.post_quest("q1")
	H.force_margin(sim, "q1", ["a1"], 20)
	var party_id := int(H.send(sim, "q1", ["a1"])["party_id"])
	H.end_days_until(sim, sim.find_party(party_id).return_day)
	var report: Dictionary = sim.debrief(party_id)["report"]
	assert_eq(report["payment"], 110, "the haggled fee, not the opening offer")
	H.ask(sim, party_id, ["ask_hands"])
	assert_eq(sim.conversation_view(Simulation.debrief_key(party_id))["sheet"]["true_party_size"], 2)
	assert_string_contains(H.said(sim, party_id), "a job for 2 of us. You had it down for 1")


func test_turning_a_client_away_is_free() -> void:
	var sim := _sim()
	sim.see_client("q1")
	sim.choose(KEY, "turn_away")
	assert_eq(sim.conversation_view(KEY)["end_reason"], "turned_away")
	assert_eq((sim.quests["q1"] as Quest).status, Quest.Status.REJECTED)
	assert_eq(sim.view()["desk"].size(), 0)
	assert_eq(sim.calendar.slots_left, 8)

	var unseen := _sim()
	assert_true(unseen.reject_quest("q1")["ok"], "they can be sent away without being heard")
	assert_eq((unseen.quests["q1"] as Quest).status, Quest.Status.REJECTED)


func test_talking_at_the_desk_never_moves_the_main_rolls() -> void:
	var sim := _sim()
	var before := sim.rng.state
	H.post(sim, "q1", "D")
	sim.choose(KEY, "ask_hands")
	assert_eq(sim.rng.state, before)


func test_random_months_use_every_action_and_replay_exactly() -> void:
	var used := {}
	# Attribute tests, training, drills, the Magic Room and your room are on,
	# as in the game (off in the fixture).
	var on := {"tests.enabled": true, "training.enabled": true, "drills.enabled": true, "magic.enabled": true,
		"living.enabled": true}
	# Seed 1 brings an appraisal: bed rest for drill and reading injuries, and
	# billing a bed by the injury just taken, moved the other months past one.
	for month_seed: int in [3, 5, 8, 13, 2, 1]:
		var sim := Simulation.new(H.content_data(on), month_seed)
		RandomPlayer.new(month_seed).play_campaign(sim)
		for action: Dictionary in sim.action_log:
			used[str(action["action"])] = true
		var replay := Simulation.new(H.content_data(on), month_seed)
		for action: Dictionary in sim.action_log:
			replay.apply_action(action)
		assert_eq(JSON.stringify(replay.snapshot()), JSON.stringify(sim.snapshot()), "month %d replays" % month_seed)
	for action_name: String in Simulation.ACTIONS:
		# A stranger's line in the hall and a request of the guild's own come
		# only with a plot, and these months have none (plot P3 brief, PB61;
		# tests/test_plot_played.gd plays them). Routes are planned only with
		# the regional map on (M2): the golden campaigns play them, and so the
		# clerk's notes and marks on the map, which need the map growing (M4, M5).
		# The temple lifts a curse only with enchantments on (dispatch puzzle
		# K2), which these months leave off, and at a price the random
		# player's desk seldom holds: tests/test_enchant.gd and
		# tests/test_ui_party_kit.gd lift them. Reading at the desk needs them
		# on too (K3): the golden campaigns read, and tests/test_reading.gd.
		# The clerk writes on a slip's empty line only with the facts on
		# (K5), off in these months: tests/test_missing_lines.gd writes them.
		# A stone reads someone again only with the clerk's knowledge on (K6),
		# off in these months too: tests/test_knowledge.gd and
		# tests/test_ui_knowledge.gd read them. A copied page of the two books
		# is bought only with the books learning (K5a), off in the tests'
		# fixture: tests/test_books.gd buys them. The temple at the counter and
		# training a skill come only with the rooms running themselves (K8),
		# off in the tests' fixture: tests/test_automatic_rooms.gd sends for
		# them, and tests/test_resolution_hidden.gd plays a month with them.
		# The alchemy bench needs items.alchemy (K10), off in the tests'
		# fixture: tests/test_alchemy.gd works it, and the golden campaigns.
		if action_name in ["set_notes", "hear_passing", "write_request", "plan_route", "note_on_map", "mark_on_map",
				"lift_curse", "read_item", "write_line", "read_stone", "buy_page", "temple_heal", "train", "use_bench"]:
			continue
		assert_true(used.has(action_name), "%s was used" % action_name)


func test_an_old_record_with_the_wrong_arguments_is_refused() -> void:
	var sim := _sim()
	var result := sim.apply_action({"action": "post_quest", "args": ["q1", "D"]})
	assert_false(result["ok"])
	assert_string_contains(str(result["error"]), "takes 1 arguments")
