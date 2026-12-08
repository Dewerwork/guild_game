extends GutTest
## The whole of the tutorial week (onboarding brief 5), played by a clerk who
## does as the guide says (tools/tutorial_clerk.gd) in mode "full": the jobs
## arrive on their days, every candle of days 2 to 7 has work, the guide's two
## parties come home as their records say, nobody dies, the quota is met, the
## guide leaves at the last candle of day 7, and on day 8 the game is the
## ordinary game.

const O := preload("res://tests/onboarding_helpers.gd")

## The week, played once and read by every test: what was seen each morning
## and each evening.
var _sim: Simulation
var _clerk: O.Clerk
var _mornings := {}
var _evenings := {}


func before_all() -> void:
	_sim = O.tutorial()
	_clerk = O.Clerk.new("full")
	var ob := O.ob(_sim)
	for day: int in range(1, 10):
		_mornings[day] = _look(day)
		if ob.active:
			_clerk.play_until_bell(_sim)
		_evenings[day] = _look(day)
		_sim.end_day()


func _look(day: int) -> Dictionary:
	var ob := O.ob(_sim)
	var a := ob.party_of("party_a")
	var b := ob.party_of("party_b")
	return {
		"slots_left": _sim.calendar.slots_left,
		"open_work": ob.open_work(),
		"intake": _sim.intake.duplicate(),
		"board": _sim.board.duplicate(),
		"applicants": _sim.applicants.duplicate(),
		"a_state": a.state, "b_state": b.state, "b_overdue": b.is_overdue(day),
		"guide_at": ob.guide_at,
		"active": ob.active,
		"guard": ob.guard_log.size(),
		"dead": O.dead(_sim),
		"offered": str(Lessons.offered(ob).get("id", "")),
	}


func _quest_blocks() -> Dictionary:
	var out := {}
	var quests: Dictionary = _sim.data.onboarding["quests"]
	for quest_id: String in quests:
		out[quest_id] = (quests[quest_id] as Dictionary).get("onboarding", {})
	return out


func test_each_days_jobs_arrive_on_their_day_and_nothing_else_does() -> void:
	var blocks := _quest_blocks()
	var counts := {}
	for quest_id: String in blocks:
		var block: Dictionary = blocks[quest_id]
		if bool(block.get("fallback", false)) or not block.has("arrives_day"):
			continue
		var day := int(block["arrives_day"])
		if day < 1:
			continue
		counts[day] = int(counts.get(day, 0)) + 1
		var morning: Dictionary = _mornings[day]
		var how := str(block.get("arrives", "client"))
		if how == "pinned":
			assert_has(morning["board"], quest_id, "%s is pinned on the morning of day %d" % [quest_id, day])
		else:
			assert_has(morning["intake"], quest_id, "%s's client is at the counter on day %d" % [quest_id, day])
		if day > 1:
			assert_does_not_have(_mornings[day - 1]["intake"] + _mornings[day - 1]["board"], quest_id, "and not before")
	# The schedule of 5.2: one client on day 1, three on day 2, four jobs on day 3 and so on.
	assert_eq(counts, {1: 1, 2: 3, 3: 4, 4: 1, 5: 1, 6: 3, 7: 2})
	# Through the week only the week's own jobs and the slip she left come in.
	var slip_w := str(O.ob(_sim).start()["slip_w"])
	for day: int in range(1, 8):
		for quest_id: String in _mornings[day]["intake"] + _mornings[day]["board"]:
			assert_true(blocks.has(quest_id) or quest_id == slip_w, "day %d: %s is one of the week's" % [day, quest_id])


func test_day_one_ends_early_with_candles_left() -> void:
	assert_gt(int(_evenings[1]["slots_left"]), 0)
	assert_eq(int(_evenings[1]["slots_left"]), 3, "three candles left (B8)")
	assert_eq(int(_evenings[1]["open_work"]), 0, "and nothing left worth one")
	assert_eq(int(_evenings[1]["guard"]), 0, "no fallback on day 1")
	assert_eq(Lessons.state_of(O.ob(_sim), "d1_end_early"), Lessons.DONE)


func test_every_candle_is_spent_on_days_two_to_seven() -> void:
	for day: int in range(2, 8):
		assert_gte(int(_mornings[day]["open_work"]), int(_mornings[day]["slots_left"]), "day %d opens with work for every candle" % day)
		assert_eq(int(_evenings[day]["slots_left"]), 0, "day %d: every candle spent" % day)


func test_the_guides_first_party_comes_home_clean_on_day_two() -> void:
	var a := O.ob(_sim).party_of("party_a")
	assert_eq(_mornings[1]["a_state"], Party.State.AWAY)
	assert_eq(_mornings[2]["a_state"], Party.State.WAITING_DEBRIEF)
	assert_eq(str(a.tier["id"]), "clean_success")
	for fate: String in a.fates.values():
		assert_eq(fate, Outcome.FATE_NONE)
	assert_eq(a.state, Party.State.DEBRIEFED, "and was heard out")


func test_the_second_is_overdue_on_day_four_and_home_hurt_on_day_five() -> void:
	var ob := O.ob(_sim)
	var b := ob.party_of("party_b")
	assert_false(_mornings[3]["b_overdue"], "expected on day 3, so not yet late")
	assert_true(_mornings[4]["b_overdue"])
	assert_eq(_mornings[4]["b_state"], Party.State.AWAY)
	assert_eq(_mornings[5]["b_state"], Party.State.WAITING_DEBRIEF)
	assert_eq(b.fates.values().count(Outcome.FATE_HURT), 1, "exactly one member hurt")
	assert_eq(b.fates.values().count(Outcome.FATE_NONE), b.member_ids.size() - 1)
	var hurt := ob.role("hurt_of_party_b")
	assert_not_null(hurt)
	assert_true(hurt.alive)
	# The hall heard they were late, the clerk sent a runner, and the hurt
	# one was seen to.
	assert_eq(_sim.events.events.filter(func(event: Dictionary) -> bool:
		return event["type"] == str(ob.start()["overdue_event"])).size(), 1)
	var runners := _sim.parties.filter(func(party: Party) -> bool: return party.is_search() and party.target_party_id == b.id)
	assert_eq(runners.size(), 1)
	assert_eq((runners[0] as Party).depart_day, 4)
	assert_eq((runners[0] as Party).return_day, 5, "the runner is home with them")
	assert_gt(ob.count_acts("assess", true, hurt.id), 0)
	assert_gt(ob.count_acts("treat", true, hurt.id), 0)
	# The first sign is in their debrief, filed as told.
	var words := str(ob.start()["party_b"]["first_sign"])
	assert_true(ob.first_sign_told)
	assert_string_contains(JSON.stringify(_sim.snapshot()["knowledge"]), words.left(40))


func test_nobody_dies_and_nobody_on_the_weeks_jobs_is_badly_hurt() -> void:
	for day: int in range(1, 9):
		assert_eq(int(_evenings[day]["dead"]), 0, "day %d" % day)
	var ob := O.ob(_sim)
	var sent := 0
	for party: Party in _sim.parties:
		if party.is_search() or party.depart_day < 1 or party.depart_day > 7 or not ob.is_curated(party.quest_id):
			continue
		sent += 1
		assert_true(party.returns)
		for fate: String in party.fates.values():
			assert_has([Outcome.FATE_NONE, Outcome.FATE_HURT], fate, "%s" % party.quest_id)
	assert_gte(sent, 12, "the week's jobs went out")


func test_someone_fit_was_at_home_for_every_planned_dispatch() -> void:
	# Every job that came in by day 5 was sent out within the week, and each
	# time by someone whose rank on file suited it.
	var ob := O.ob(_sim)
	var blocks := _quest_blocks()
	for quest_id: String in blocks:
		var block: Dictionary = blocks[quest_id]
		if bool(block.get("fallback", false)) or int(block.get("arrives_day", 0)) > 5 or block.has("tier"):
			continue
		assert_gt(ob.count_acts("dispatch", true, quest_id), 0, "%s was sent out" % quest_id)
	for party: Party in _sim.parties:
		if party.is_search() or party.depart_day < 1 or party.depart_day > 7:
			continue
		var quest: Quest = _sim.quests[party.quest_id]
		for member_id: String in party.member_ids:
			assert_gte(_sim.find_adventurer(member_id).rank_on_file, quest.player_rating - 1, "%s on %s" % [member_id, quest.id])


func test_the_quota_is_met_without_her_help() -> void:
	var week: Dictionary = Summary.month_figures(_sim, 1)["weeks"][0]
	assert_gte(int(week["completed"]), int(week["quota"]))
	assert_true(week["quota_met"])
	assert_eq(O.ob(_sim).covered_week, 0)
	assert_eq(Lessons.state_of(O.ob(_sim), "d7_cover"), Lessons.SKIPPED, "so she has nothing to cover")


func test_she_leaves_at_the_last_candle_of_day_seven() -> void:
	var ob := O.ob(_sim)
	for day: int in range(1, 7):
		assert_eq(str(_evenings[day]["guide_at"]), "desk", "day %d" % day)
	assert_eq(str(_mornings[7]["guide_at"]), "desk")
	assert_eq(str(_evenings[7]["guide_at"]), "door", "at the last candle she is at the door")
	assert_eq(str(_evenings[7]["offered"]), "d7_leave")
	assert_eq(str(_mornings[8]["guide_at"]), "gone")
	assert_true(ob.guide().gone)
	assert_null(StaffPosts.holder(_sim.staff, Onboarding.GUIDE_POST), "nobody holds her post")
	assert_eq(_sim.events.events.filter(func(event: Dictionary) -> bool:
		return event["type"] == str(ob.start()["left_event"])).size(), 1)
	assert_eq(Lessons.state_of(ob, "d7_leave"), Lessons.DONE)


func test_the_lessons_were_followed_and_each_wrote_its_page() -> void:
	var ob := O.ob(_sim)
	var done := 0
	var skipped: Array[String] = []
	for record: Dictionary in Lessons.records(_sim.data):
		var lesson_id := str(record["id"])
		var state := Lessons.state_of(ob, lesson_id)
		assert_has([Lessons.DONE, Lessons.SKIPPED], state, "%s is settled by the week's end" % lesson_id)
		if state == Lessons.DONE:
			done += 1
		else:
			skipped.append(lesson_id)
		var page: Dictionary = record.get("crib_page", {})
		if not str(page.get("title", "")).is_empty():
			assert_eq(ob.crib.filter(func(written: Dictionary) -> bool: return written["lesson"] == lesson_id).size(), 1,
				"%s wrote its page once" % lesson_id)
	assert_gte(done, 45, "nearly every lesson was done; skipped: %s" % ", ".join(skipped))
	# The essential ones, all of them.
	for record: Dictionary in Lessons.records(_sim.data):
		if bool(record.get("essential", false)):
			assert_eq(Lessons.state_of(ob, str(record["id"])), Lessons.DONE, "%s (essential)" % record["id"])
	assert_eq(ob.mode, "full")
	assert_gte(ob.crib.size(), 30, "about thirty pages")
	assert_eq(_sim.onboarding_view()["crib"].size(), ob.crib.size())


func test_on_day_eight_it_is_the_ordinary_game() -> void:
	var ob := O.ob(_sim)
	assert_true(_mornings[7]["active"])
	assert_false(_mornings[8]["active"])
	assert_eq(ob.ended_day, 8)
	assert_false(ob.guard_runs())
	assert_false(ob.runs_schedule())
	assert_false(ob.no_deaths())
	assert_eq(ob.guard_log.filter(func(entry: Dictionary) -> bool: return int(entry["day"]) >= 8).size(), 0)
	var view := _sim.onboarding_view()
	assert_false(view["active"])
	assert_eq(view["points_at"], [])
	# Slips arrive by the normal rules again: ordinary quests are at the counter.
	var blocks := _quest_blocks()
	var ordinary := 0
	for day: int in [8, 9]:
		for quest_id: String in _mornings[day]["intake"]:
			if not blocks.has(quest_id):
				ordinary += 1
	assert_gt(ordinary, 0)
	assert_eq(_sim.calendar.day, 10)
	assert_false(_sim.campaign_over)
