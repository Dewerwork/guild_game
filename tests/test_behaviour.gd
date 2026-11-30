extends GutTest
## The behaviour examples from the brief.

const H := preload("res://tests/helpers.gd")
const RandomPlayer := preload("res://tools/random_player.gd")

## Keys that must never appear in anything the screen reads, at any depth.
const NEVER_VISIBLE: Array[String] = [
	"true_rank_value", "fit", "raw", "roll", "margin", "tier", "fates", "return_day", "returns", "alive",
	"heal_days_left", "rank_gap", "coverage", "surprise",
	"patience", "patience_start", "client_patience", "ceiling_percent", "offer_percent", "haggle_result",
	"belief_rumour", "belief_rumour_tag", "belief_difficulty", "belief_party", "rumour_tag", "difficulty",
	"class_best", "skills", "loyalty", "morale", "morale_base", "funds", "fired_once", "applicant_patience",
	"temperament", "chemistry", "reactions", "dreads", "masks_morale",
	"trust", "liking", "memories", "pending_memories", "valence", "holds_on", "seeks", "avoids", "events",
	"refs", "line_id", "heard_lines", "patience_left", "knowledge",
	"relations", "pairs", "respect", "attraction", "compatibility", "liking_start",
	"heard_exchanges", "mediated_on", "patched", "exchange_id", "interaction",
	"grieving_until", "grieving_for", "grieving_bereaved", "away_since", "romance_since", "mode",
	"talents", "pressed_on_by", "quests_together", "request_answer", "courier_pending",
	"standing", "finding", "rescued_ids", "soaked", "soak", "helps", "dead_ids", "saved_ids",
	"limit", "temper", "temper_start", "strength", "shrink_percent", "seed_text", "loot_wear", "member_bands",
	"file_gaps", "soft_on", "hard_on", "limit_percent", "bargain_profile",
]


func _play_month(sim_seed: int, player_seed: int) -> Simulation:
	var sim := Simulation.new(H.content_data(), sim_seed)
	RandomPlayer.new(player_seed).play_campaign(sim)
	return sim


func test_same_seed_and_same_actions_give_an_identical_end_state() -> void:
	var first := _play_month(1234, 99)
	var second := _play_month(1234, 99)
	assert_true(first.campaign_over)
	assert_gt(first.action_log.size(), 40, "the month had plenty of actions")
	assert_eq(JSON.stringify(second.snapshot()), JSON.stringify(first.snapshot()), "two runs match")

	var replay := Simulation.new(H.content_data(), 1234)
	for action: Dictionary in first.action_log:
		replay.apply_action(action)
	assert_eq(JSON.stringify(replay.snapshot()), JSON.stringify(first.snapshot()), "replaying the action log matches")

	var other := _play_month(4321, 99)
	assert_ne(JSON.stringify(other.snapshot()), JSON.stringify(first.snapshot()), "a different seed gives a different month")


func test_a_ninth_stamped_action_in_one_day_is_refused() -> void:
	var quest_list: Array = []
	for i: int in range(10):
		quest_list.append(H.quest("q%d" % i))
	var data := H.custom_data(quest_list, [H.adventurer("a1", "Cleric", "D")],
		{"intake.min_slips_per_day": 10, "intake.max_slips_per_day": 10})
	var sim := Simulation.new(data, 1)
	for i: int in range(8):
		assert_true(H.post(sim, "q%d" % i, "D")["ok"], "stamp %d" % (i + 1))
	assert_eq(sim.calendar.slots_left, 0)
	var ninth := H.post(sim, "q8", "D")
	assert_false(ninth["ok"], "ninth stamp")
	assert_eq(ninth["error"], Simulation.NO_SLOTS)
	assert_false(sim.rank_test("a1")["ok"], "a rank test is refused too")
	assert_false(sim.dispatch("q0", ["a1"])["ok"], "a dispatch is refused too")
	assert_true(sim.reject_quest("q9")["ok"], "rejecting is free and still allowed")
	assert_true(sim.end_day()["ok"], "End Day is still allowed")
	assert_eq(sim.calendar.slots_left, 8)


func test_a_success_that_arrives_after_its_deadline_pays_nothing_and_counts_as_expired() -> void:
	var sim := H.single_quest_sim({"deadline_days": 2, "distance_days": 1, "work_days": 3},
		[H.adventurer("a1", "Cleric", "D")])
	var party_id := H.post_and_dispatch(sim, ["a1"], 20)
	var party := sim.find_party(party_id)
	assert_eq(party.tier["id"], "clean_success")
	assert_true(party.return_day > (sim.quests["q1"] as Quest).deadline_day(), "set up to arrive late")
	H.end_days_until(sim, party.return_day)
	var report: Dictionary = sim.debrief(party_id)["report"]
	assert_eq(report["result"], "late")
	assert_eq(report["payment"], 0)
	assert_eq(sim.money.desk_budget, 200, "no fee")
	assert_eq(sim.money.purse, 0, "no commission")
	assert_eq((sim.quests["q1"] as Quest).status, Quest.Status.EXPIRED)
	var week := sim.week_summary(sim.calendar.week())
	assert_eq(week["expired"], 1)
	assert_eq(week["completed"], 0)


func test_a_wiped_out_party_never_arrives_and_marking_it_dead_removes_its_members() -> void:
	var sim := H.single_quest_sim({}, [
		H.adventurer("a1", "Rogue", "F"), H.adventurer("a2", "Wizard", "F"), H.adventurer("a3", "Cleric", "D")])
	var party_id := H.post_and_dispatch(sim, ["a1", "a2"], -70)
	assert_eq(sim.find_party(party_id).tier["id"], "wipe_out")
	H.end_days_until(sim, 12)
	assert_eq(sim.view()["waiting_debrief"].size(), 0, "never arrives")
	assert_eq(sim.view()["tracking"].size(), 1, "still in the tracking book")
	assert_eq(sim.view()["tracking"][0]["status"], "Overdue")
	assert_true(sim.mark_missing(party_id)["ok"])
	assert_true(sim.mark_dead(party_id)["ok"])
	var hall_ids: Array[String] = []
	for adventurer: Dictionary in sim.view()["hall"]:
		hall_ids.append(str(adventurer["id"]))
	assert_eq(PackedStringArray(hall_ids), PackedStringArray(["a3"]), "only the adventurer who stayed home is left")
	assert_false(sim.find_adventurer("a1").on_roster)
	assert_false(sim.find_adventurer("a2").on_roster)
	assert_eq(sim.week_summary(sim.calendar.week())["deaths"], 2)
	H.end_days(sim, 30)
	assert_eq(sim.view()["waiting_debrief"].size(), 0, "still never arrives")


func test_a_party_marked_dead_that_returns_costs_the_desk_50_copper() -> void:
	var sim := H.single_quest_sim({"distance_days": 1, "work_days": 2}, [H.adventurer("a1", "Cleric", "D")])
	var party_id := H.post_and_dispatch(sim, ["a1"], 5)
	var party := sim.find_party(party_id)
	assert_eq(party.tier["id"], "costly_success")
	assert_eq(party.expected_return_day, 5)
	assert_eq(party.return_day, 7, "1 + 3 + 1 + 1 for coming back hurt")
	H.end_days_until(sim, 6)
	assert_true(sim.mark_missing(party_id)["ok"])
	assert_true(sim.mark_dead(party_id)["ok"])
	assert_eq(sim.view()["hall"].size(), 0)
	sim.take_notices()
	assert_eq(sim.money.desk_budget, 200)
	sim.end_day()
	assert_eq(sim.money.desk_budget, 150, "50 copper of back pay")
	var notices := sim.take_notices()
	assert_eq(notices.size(), 1)
	assert_eq(notices[0]["type"], "back_from_dead")
	assert_eq(PackedStringArray(notices[0]["names"]), PackedStringArray(["Adventurer a1"]))
	assert_eq(sim.view()["hall"].size(), 1, "back on the roster")
	assert_eq(sim.week_summary(1)["desk_spending"], 50)
	var report: Dictionary = sim.debrief(party_id)["report"]
	assert_eq(report["result"], "written_off", "the quest was settled when they were marked dead")
	assert_eq(sim.money.purse, 0)


func test_the_screen_data_holds_no_hidden_values() -> void:
	var sim := Simulation.new(H.content_data(), 77)
	var player := RandomPlayer.new(77)
	var checked_parties := 0
	while not sim.campaign_over:
		var screen := sim.view()
		_check_view(sim, screen)
		checked_parties += screen["tracking"].size()
		for notice: Dictionary in sim.notices:
			_check_no_hidden_keys(notice, "notice")
		player.play_day(sim)
	assert_gt(checked_parties, 10, "parties were out to check")


func _check_view(sim: Simulation, screen: Dictionary) -> void:
	_check_no_hidden_keys(screen, "view")
	for adventurer: Dictionary in screen["hall"]:
		assert_false(adventurer.has("true_rank"), "%s: no true rank in the hall" % adventurer["name"])
		var tested := sim.find_adventurer(str(adventurer["id"])).tested
		assert_eq(adventurer.has("tested_rank"), tested, "%s: rank shown only once tested" % adventurer["name"])
	for slip: Dictionary in screen["board"]:
		var told := (sim.quests[slip["id"]] as Quest).told
		assert_eq(slip.has("true_rank"), told.has("rank"), "%s: true rank only once a debrief told it" % slip["title"])
		assert_eq(slip.has("hidden_hazards"), told.has("hazards"), "%s: hazards only once asked" % slip["title"])
		assert_eq(slip.has("true_party_size"), told.has("size"), "%s: party size only once a debrief told it" % slip["title"])
	for party: Party in sim.parties:
		var talk := sim.conversation_view(Simulation.debrief_key(party.id))
		if talk.is_empty():
			continue
		_check_no_hidden_keys(talk, "debrief")
		var sheet: Dictionary = talk["sheet"]
		var quest: Quest = sim.quests[party.quest_id]
		assert_eq(sheet.has("true_rank"), quest.told.has("rank"), "%s: true rank on the sheet only once told" % quest.title)
	for client: Dictionary in screen["desk"]:
		assert_eq(PackedStringArray(client.keys()).has("title"), bool(client["seen"]), "the job shows once they are seen")
		var talk := sim.conversation_view(Simulation.intake_key(str(client["id"])))
		_check_no_hidden_keys(talk, "conversation")
		var form: Dictionary = talk["form"]
		for key: String in ["true_rank", "hidden_hazards", "true_party_size"]:
			assert_false(form.has(key), "%s: no %s on the form" % [client["client_name"], key])
	for adventurer: Dictionary in screen["hall"]:
		_check_no_hidden_keys(sim.conversation_view(Simulation.chat_key(str(adventurer["id"]))), "chat")
		assert_false(adventurer.has("class_best"), "%s: no best class in the hall" % adventurer["name"])
	for applicant: Dictionary in screen["applicants"]:
		var talk := sim.conversation_view(Simulation.sign_up_key(str(applicant["id"])))
		_check_no_hidden_keys(talk, "sign-up")
		var form: Dictionary = talk["form"]
		var truth := sim.find_adventurer(str(applicant["id"]))
		assert_eq(form.has("tested_rank"), truth.tested, "%s: rank shown only once tested" % applicant["name"])
	for party: Dictionary in screen["tracking"]:
		assert_eq(PackedStringArray(party.keys()), PackedStringArray(
			["id", "kind", "quest_id", "quest_title", "members", "left_day", "expected_return_day", "status",
			"news", "known_return_day", "searching", "can_mark_dead"]))
		var real := sim.find_party(int(party["id"]))
		if party["known_return_day"] > 0:
			assert_true(not real.news.is_empty(), "a return day is known only from a search's news")
	for trader: Dictionary in screen["traders"]:
		for key: String in ["standing", "buys_percent"]:
			assert_false(trader.has(key), "%s: no %s on screen" % [trader["name"], key])


func _check_no_hidden_keys(value: Variant, path: String) -> void:
	if value is Dictionary:
		for key: Variant in value:
			assert_false(NEVER_VISIBLE.has(str(key)), "%s.%s must not reach the screen" % [path, key])
			_check_no_hidden_keys(value[key], "%s.%s" % [path, key])
	elif value is Array:
		for item: Variant in value:
			_check_no_hidden_keys(item, path + "[]")
