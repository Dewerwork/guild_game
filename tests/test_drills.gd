extends GutTest
## Party drills (R6; PTY-1 to PTY-5, PTY-7): each drill reads what it
## should from the people in it, nothing scripted; twists from the clerk and
## from Jory; the report is words only under its headings; feelings move;
## the Wrong Map's fit on long jobs for 28 days; harm but never a death;
## supper, free; and a replay.

const H := preload("res://tests/helpers.gd")

## Drills on, everyone follows, and no harm unless a test asks for it.
const ON := {"drills.enabled": true, "requests.follow_base": 100, "drills.harm_percent": 0, "drills.rush_harm_percent": 0,
	"calendar.months_in_campaign": 3}
const HEADINGS: Array[String] = ["Who leads", "Who they listen to", "Where it rubs", "What is missing", "Pace", "Verdict"]


func _sim(sheets: Array, overrides: Dictionary = {}, classes: Array = []) -> Simulation:
	var all := ON.duplicate()
	all.merge(overrides, true)
	var list: Array = []
	for i: int in range(sheets.size()):
		var full := {"attributes": {"strength": 12, "dexterity": 12, "constitution": 12, "intelligence": 12, "wisdom": 12,
			"charisma": 10}}
		for key: String in sheets[i]:
			if key == "attributes":
				(full["attributes"] as Dictionary).merge(sheets[i]["attributes"], true)
			else:
				full[key] = sheets[i][key]
		list.append(H.adventurer("a%d" % (i + 1), classes[i] if i < classes.size() else "Fighter", "D", full))
	return H.quiet_sim({}, list, all)


func _cast_sim(ids: Array, overrides: Dictionary = {}) -> Simulation:
	var cast: Array = []
	for sheet: Dictionary in GameData.read_cast("res://data/cast"):
		if ids.has(str(sheet["id"])):
			var copy := sheet.duplicate(true)
			copy["arrives_day"] = 0
			cast.append(copy)
	var all := ON.duplicate()
	all.merge(overrides, true)
	return H.quiet_sim({}, cast, all)


## Orders a drill and plays every beat with Next. Returns the run.
func _drill(sim: Simulation, drill_id: String, ids: Array) -> TestRun:
	var out := sim.order_drill(drill_id, ids)
	assert_true(out["ok"], str(out))
	var run := sim.find_run(int(out["run"]["id"]))
	var guard := 0
	while run.is_open() and guard < 10:
		sim.test_move(run.id, "hold")
		guard += 1
	return run


func _kinds(run: TestRun) -> Array:
	return (run.drill["incidents"] as Array).map(func(incident: Dictionary) -> String: return "%s:%s" % [incident["kind"], incident["a"]])


func test_the_wrong_map_with_linna_ivo_and_dunmore() -> void:
	var sim := _cast_sim(["linna_kesh", "ivo_kesh", "dunmore_pike"])
	var run := _drill(sim, "wrong_map", ["linna_kesh", "ivo_kesh", "dunmore_pike"])
	var kinds := _kinds(run)
	assert_true(kinds.has("notices:linna_kesh"), "Linna finds the error: %s" % str(kinds))
	assert_true(kinds.has("follows:dunmore_pike"), "Dunmore follows the old plan")
	assert_true(kinds.has("opens_chest:ivo_kesh"), "Ivo opens the chest")
	var lines: Array = run.report["lines"]
	assert_true(lines.any(func(line: String) -> bool: return line.contains("Ivo opened the chest")), "in the report: %s" % str(lines))


func test_the_carry_reads_who_carries_complains_and_sets_the_pace() -> void:
	var sim := _sim([{"attributes": {"strength": 17}, "field_skills": {"athletics": 3}},
		{"attributes": {"strength": 15}},
		{"attributes": {"constitution": 7}, "temperament": {"discipline": 10, "courage": 10}}])
	var run := _drill(sim, "carry", ["a1", "a2", "a3"])
	var kinds := _kinds(run)
	assert_true(kinds.has("carries:a1"), str(kinds))
	assert_eq(str((run.drill["incidents"] as Array).filter(func(i: Dictionary) -> bool: return i["kind"] == "carries")[0]["b"]), "a2")
	assert_true(kinds.has("complains:a3"))
	assert_eq(str(run.result["headings"]["Pace"]), "Adventurer sets the pace; the rest wait.")


func test_the_long_watch_reads_who_sleeps_and_who_startles() -> void:
	var sim := _sim([{"temperament": {"discipline": 90}}, {"temperament": {"discipline": 10, "courage": 20}}, {}])
	var run := _drill(sim, "long_watch", ["a1", "a2", "a3"])
	var kinds := _kinds(run)
	assert_true(kinds.has("sleeps:a2"), str(kinds))
	assert_eq(sim.room_of(sim.find_adventurer("a1")), "cellar", "in the Cellar, overnight")


func test_the_shared_purse_splits_thirty_copper() -> void:
	var even := _sim([{"temperament": {"honesty": 95, "ambition": 10}}, {"temperament": {"honesty": 95, "ambition": 10}}])
	for id: String in ["a1", "a2"]:
		even.find_adventurer(id).coin = 50
	var budget := even.money.desk_budget
	var run := _drill(even, "shared_purse", ["a1", "a2"])
	assert_eq(budget - even.money.desk_budget, 30, "the purse is the cost")
	assert_eq(even.find_adventurer("a1").coin + even.find_adventurer("a2").coin, 130, "all thirty given out")
	assert_true(_kinds(run).has("splits_even:"))
	var greedy := _sim([{"temperament": {"honesty": 10, "ambition": 95}}, {"temperament": {"honesty": 95, "ambition": 10}}])
	for id: String in ["a1", "a2"]:
		greedy.find_adventurer(id).coin = 50
	var taken := _drill(greedy, "shared_purse", ["a1", "a2"])
	assert_true(_kinds(taken).has("splits_greedy:a1"))
	assert_gt(greedy.find_adventurer("a1").coin, greedy.find_adventurer("a2").coin)


func test_twists_from_the_clerk_and_from_jory() -> void:
	var sim := _sim([{"attributes": {"charisma": 18}, "field_skills": {"persuasion": 3}}, {}, {}])
	var out := sim.order_drill("wrong_map", ["a1", "a2", "a3"])
	var run_id := int(out["run"]["id"])
	assert_false(sim.test_move(run_id, "twist", "lose_leader")["ok"], "begin first")
	sim.test_move(run_id, "hold")
	assert_true(sim.test_move(run_id, "twist", "lose_leader")["ok"])
	var run := sim.find_run(run_id)
	assert_false((run.drill["present"] as Array).has("a1"), "the leader is pulled out")
	assert_eq(str(run.drill["pulled"]["leader"]), "a1")
	assert_false(sim.test_move(run_id, "twist", "lose_leader")["ok"], "once each")
	assert_false(sim.test_move(run_id, "twist", "dance")["ok"])
	while run.is_open():
		sim.test_move(run_id, "hold")
	assert_eq(run.drill["twists"], ["lose_leader"], "Jory sets none of his own once the clerk has")
	# Left alone, Jory sets off his own at his beat.
	var left := _sim([{}, {}, {}])
	var carry := _drill(left, "carry", ["a1", "a2", "a3"])
	assert_eq(carry.drill["twists"], ["rush_it"], "Jory rushes the Carry")
	assert_true(bool(carry.drill["rushed"]))


func test_the_report_is_words_only_under_its_headings() -> void:
	var sim := _sim([{}, {}, {}])
	var run := _drill(sim, "carry", ["a1", "a2", "a3"])
	assert_eq((run.result["headings"] as Dictionary).keys(), Array(HEADINGS))
	var digits := RegEx.create_from_string("[0-9]")
	for heading: String in HEADINGS:
		var words := str(run.result["headings"][heading])
		assert_false(words.is_empty(), heading)
		assert_null(digits.search(words), "%s holds no numbers: %s" % [heading, words])
	for heading: String in HEADINGS:
		assert_true((run.report["lines"] as Array).any(func(line: String) -> bool: return line.begins_with(heading + ":")))
	var events := sim.events.events.filter(func(event: Dictionary) -> bool: return event["type"] == "drill_run")
	assert_eq(events.size(), 1)
	assert_eq(events[0]["people"], {"a1": "drilled", "a2": "drilled", "a3": "drilled"})
	assert_true(sim.knowledge.knows_event(int(events[0]["id"])))
	sim.end_day()
	assert_true(sim.take_notices().any(func(notice: Dictionary) -> bool: return notice["type"] == "test_report"),
		"the paper on the desk the next morning")


func test_drills_move_feelings_and_can_start_a_grudge() -> void:
	var sim := _sim([{"attributes": {"strength": 17}}, {"attributes": {"strength": 16}},
		{"temperament": {"discipline": 5, "courage": 5}}])
	var a1 := sim.find_adventurer("a1")
	var a2 := sim.find_adventurer("a2")
	sim._ensure_relations(a1)
	sim._ensure_relations(sim.find_adventurer("a3"))
	var warm := int(a1.relations["a2"]["liking"])
	a1.relations["a3"]["liking"] = -56
	_drill(sim, "carry", ["a1", "a2", "a3"])
	assert_gt(int(a1.relations["a2"]["liking"]), warm, "carrying together warms them (PTY-5)")
	assert_gt(int(a2.relations["a1"]["respect"]), 50)
	assert_lt(int(a1.relations["a3"]["liking"]), -56, "friction cools them toward the complainer")
	assert_eq(sim.relations.kind_of("a1", "a3"), "grudge", "and can start a grudge")


func test_the_wrong_map_helps_on_long_jobs_for_28_days() -> void:
	var sim := _sim([{}, {}], {}, ["Fighter", "Fighter"])
	H.post(sim, "q1", "D")
	(sim.quests["q1"] as Quest).work_days = 6
	var before := float(sim.debug_fit_preview("q1", ["a1", "a2"])["bonus"])
	_drill(sim, "wrong_map", ["a1", "a2"])
	var after := float(sim.debug_fit_preview("q1", ["a1", "a2"])["bonus"])
	assert_eq(after - before, 4.0, "fit.per_drilled_member for each")
	(sim.quests["q1"] as Quest).work_days = 4
	assert_eq(float(sim.debug_fit_preview("q1", ["a1", "a2"])["bonus"]), before, "a long job only (R6-3)")
	(sim.quests["q1"] as Quest).work_days = 6
	sim.find_adventurer("a1").map_drilled_day -= 29
	sim.find_adventurer("a2").map_drilled_day -= 29
	assert_eq(float(sim.debug_fit_preview("q1", ["a1", "a2"])["bonus"]), before, "and for 28 days")


func test_drills_can_hurt_but_never_kill() -> void:
	var sim := _sim([{"attributes": {"constitution": 6}}, {}], {"drills.harm_percent": 100, "drills.rush_harm_percent": 100})
	var run := _drill(sim, "carry", ["a1", "a2"])
	var hurt := sim.find_adventurer("a1")
	assert_eq(run.harm_uids.size(), 1, "the weakest takes it")
	assert_true(hurt.alive)
	assert_true(sim.knowledge.knows_condition(hurt.find_condition(run.harm_uids[0])))
	assert_true((run.report["lines"] as Array).any(func(line: String) -> bool: return line.contains("Sent to Sister Thole")))
	assert_false(run.report["lines"].any(func(line: String) -> bool: return line.contains("died")))


func test_jory_leans_a_rank_for_a_fighter_at_the_front() -> void:
	var lead := {"attributes": {"charisma": 18}, "field_skills": {"persuasion": 3}}
	var fighter := _drill(_sim([lead, {}], {}, ["Fighter", "Wizard"]), "carry", ["a1", "a2"])
	var wizard := _drill(_sim([lead, {}], {}, ["Wizard", "Wizard"]), "carry", ["a1", "a2"])
	assert_string_contains(str(fighter.result["headings"]["Verdict"]), "A fighter at the front")
	assert_eq(int(fighter.result["verdict_rank"]), int(wizard.result["verdict_rank"]) + 1, "fighter_led")
	assert_false(str(wizard.result["headings"]["Verdict"]).contains("fighter"))


func test_ordering_a_drill() -> void:
	var off := _sim([{}, {}], {"drills.enabled": false})
	assert_false(off.order_drill("carry", ["a1", "a2"])["ok"], "behind drills.enabled (G5)")
	var sim := _sim([{}, {}, {}])
	assert_false(sim.order_drill("carry", ["a1"])["ok"], "two or more")
	assert_false(sim.order_drill("supper", ["a1", "a2"])["ok"], "supper is watched, not ordered")
	assert_false(sim.order_drill("juggling", ["a1", "a2"])["ok"])
	var budget := sim.money.desk_budget
	var slots := sim.calendar.slots_left
	var out := sim.order_drill("carry", ["a1", "a2"])
	assert_true(out["ok"])
	assert_eq(budget - sim.money.desk_budget, 15)
	assert_eq(sim.calendar.slots_left, slots - 1, "stamped")
	assert_true(sim.find_adventurer("a1").is_busy())
	assert_eq(sim.room_of(sim.find_adventurer("a1")), "yard")
	assert_eq(str(sim.rooms_view()["yard"]["door"]["text"]), "Drill in progress")
	assert_false(sim.order_drill("wrong_map", ["a1", "a3"])["ok"], "a1 is drilling already")
	assert_true(Simulation.ACTIONS.has("order_drill"))


func test_a_drill_left_open_is_played_out_by_jory() -> void:
	var sim := _sim([{}, {}])
	var out := sim.order_drill("wrong_map", ["a1", "a2"])
	sim.test_move(int(out["run"]["id"]), "hold")
	sim.end_day()
	var run := sim.find_run(int(out["run"]["id"]))
	assert_false(run.is_open())
	assert_eq(run.called_by, "jory_brask")
	assert_eq(run.drill["twists"], ["lose_leader"], "with his twist")


func test_supper_is_free_and_reads_who_sits_and_talks_with_whom() -> void:
	var sim := _sim([{"temperament": {"sociability": 95}}, {"temperament": {"sociability": 5}}, {}])
	sim._ensure_relations(sim.find_adventurer("a1"))
	sim.find_adventurer("a1").relations["a2"]["liking"] = 60
	sim.find_adventurer("a2").relations["a1"]["liking"] = 60
	var slots := sim.calendar.slots_left
	var budget := sim.money.desk_budget
	var out := sim.watch_supper(["a1", "a2"])
	assert_true(out["ok"], str(out))
	assert_eq(sim.calendar.slots_left, slots, "not stamped (WAT-1)")
	assert_eq(sim.money.desk_budget, budget, "and free")
	assert_eq(str(out["report"]["headings"]["Who sits with whom"]), "Adventurer and Adventurer sat together.")
	assert_string_contains(str(out["report"]["headings"]["Who talks to whom"]), "did the talking")
	assert_false((out["lines"] as Array).is_empty(), "something said, for bubbles")
	assert_false(sim.watch_supper(["a1"])["ok"])
	sim.find_adventurer("a3").room_today = "yard"
	assert_false(sim.watch_supper(["a1", "a3"])["ok"], "only those at supper in the hall")


func test_a_month_of_drills_replays_exactly() -> void:
	var sheets := [{}, {"temperament": {"honesty": 20, "ambition": 90}}, {}, {}]
	var sim := _sim(sheets)
	_drill(sim, "carry", ["a1", "a2"])
	var out := sim.order_drill("shared_purse", ["a3", "a4"])
	sim.test_move(int(out["run"]["id"]), "hold")
	sim.test_move(int(out["run"]["id"]), "twist", "add_stranger")
	sim.watch_supper(["a1", "a2"])
	H.end_days(sim, 3)
	sim.order_party_exam(["a1", "a2", "a3"])
	H.end_days(sim, 4)
	var replay := _sim(sheets)
	for action: Dictionary in sim.action_log:
		replay.apply_action(action)
	assert_eq(JSON.stringify(replay.snapshot()), JSON.stringify(sim.snapshot()))
