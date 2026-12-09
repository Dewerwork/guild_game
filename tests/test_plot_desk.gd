extends GutTest
## A plot's slips at the desk (plot P3 brief, 7.7): the sample's posted
## beat walks in on its morning, before the ordinary clients and beside the
## day's count; its clients as the slips name them, with their patience in
## words and the going rate; a plot quest saved and loaded; an observed beat
## once a fact is known; the plot's pool days and withdrawn quests; a slip
## nobody sent resolving as ignored when its window closes, and the line the
## clerk hears of it; and a job that falls through (QST-1, QST-4, QST-6,
## INT-8, RUN-9a, RUN-13, RES-5).

const H := preload("res://tests/helpers.gd")
const PlotHelpers := preload("res://tests/plot_helpers.gd")

const PLOT := "barrow_rising"
const GRAVES := "plot:barrow_rising:hollin_graves:graves"
const BELLS := "plot:barrow_rising:hollin_graves:bells"


## A campaign on the sample changed by change, six months long.
func _sim_with(change: Callable = func(_content: Dictionary) -> void: pass, seed: int = 1,
		overrides: Dictionary = {}) -> Simulation:
	var settings := {"calendar.months_in_campaign": 6}
	settings.merge(overrides, true)
	return Simulation.new(PlotHelpers.plot_content_with(change, PlotHelpers.plot_data(settings)), seed)


func _slip(content: Dictionary, beat: String, slip: String) -> Dictionary:
	return PlotHelpers.slip_in(content, PLOT, beat, slip)


func _beat_state(sim: Simulation, beat: String) -> Dictionary:
	return PlotHelpers.running(sim)["beats"][beat]


## Plays to the morning the Hollin graves walk in; fails if they never do.
func _to_graves(sim: Simulation) -> void:
	assert_true(PlotHelpers.play_until(sim, func(s: Simulation) -> bool: return s.intake.has(GRAVES), 40),
		"the Hollin sexton came in")


## Posts a quest at the desk as the shortest way through it does.
func _post(sim: Simulation, quest_id: String) -> void:
	assert_true(H.post(sim, quest_id, "D", 1)["ok"], "posted %s" % quest_id)


## Sends the first adventurer free who will go, alone. The party's id.
func _send_anyone(sim: Simulation, quest_id: String) -> int:
	for adventurer: Adventurer in sim.adventurers:
		if not adventurer.is_offered(sim.knowledge):
			continue
		var sent := H.send(sim, quest_id, [adventurer.id])
		if sent["ok"]:
			return int(sent["party_id"])
	fail_test("nobody would go on %s" % quest_id)
	return 0


func _no_ordinary_pool_days(content: Dictionary) -> void:
	PlotHelpers.plot_in(content, PLOT)["pool"] = []


# --- Plot clients at the desk (7.1, 7.2) ---------------------------------------


func test_a_posted_beats_slips_walk_in_on_its_morning_before_the_ordinary_clients() -> void:
	# QST-4, PB50: every day a pool day, and one ordinary slip a day.
	var sim := _sim_with(_no_ordinary_pool_days, 1, {"intake.min_slips_per_day": 1, "intake.max_slips_per_day": 1})
	var before: Array[String] = []
	PlotHelpers.play_until(sim, func(s: Simulation) -> bool:
		if not s.intake.has(GRAVES):
			before.assign(s.intake)
		return s.intake.has(GRAVES), 40)
	assert_eq(int(_beat_state(sim, "hollin_graves")["appeared"]), sim.calendar.day, "on the beat's morning")
	var today: Array[String] = []
	for quest_id: String in sim.intake:
		if (sim.quests[quest_id] as Quest).arrived_day == sim.calendar.day:
			today.append(quest_id)
	assert_eq(today.size(), 3, "two plot clients and the day's one ordinary slip: %s" % [today])
	assert_eq(today.slice(0, 2), [GRAVES, BELLS] as Array[String], "the plot's come first")
	assert_false(Quest.is_plot_def(today[2]))
	assert_eq(PlotHelpers.plot_events(sim, "plot_quest_posted").map(func(e: Dictionary) -> Dictionary: return e["facts"]),
		[{"plot": PLOT, "beat": "hollin_graves", "slip": "graves"}, {"plot": PLOT, "beat": "hollin_graves", "slip": "bells"}])


func test_a_plot_quest_is_its_slip() -> void:
	# 7.1: the slip's words, its truth hidden, the going rate (PB48).
	var sim := PlotHelpers.plot_sim(1)
	_to_graves(sim)
	var graves: Quest = sim.quests[GRAVES]
	assert_eq([graves.def_id, graves.id], [GRAVES, GRAVES])
	assert_eq(graves.title, "Disturbed Graves at Hollin")
	assert_eq([sim.data.rank_letter(graves.claimed_rank), sim.data.rank_letter(graves.true_rank)], ["E", "D"])
	assert_eq(graves.visible_tags, ["heavy_combat"] as Array[String], "the true tags that are not hazards")
	assert_eq(graves.hidden_hazards, ["undead"] as Array[String])
	assert_eq([graves.party_size, graves.distance_days, graves.work_days, graves.road], [2, 1, 1, "fenn_road"])
	assert_eq([graves.reward, graves.deadline_days], [200, 8], "the going rate for an E")
	assert_eq((sim.quests[BELLS] as Quest).reward, 100, "the going rate for an F")
	assert_eq(graves.rumour_lines.keys(), ["undead"])


func test_the_client_is_whoever_the_slip_names() -> void:
	# QST-1, PB62: someone seen only once, and a member of staff with their post.
	var sim := PlotHelpers.plot_sim(1)
	_to_graves(sim)
	var graves: Quest = sim.quests[GRAVES]
	var bells: Quest = sim.quests[BELLS]
	assert_eq([graves.client_id, graves.client_name, graves.client_about], ["", "Osric Pye", "the sexton at Hollin"])
	var jory := sim.data.staff_def("jory_brask")
	assert_eq([bells.client_id, bells.client_name, bells.client_about], ["", str(jory["name"]), str(jory["post"])])


func test_a_townsperson_client_is_known_as_one() -> void:
	var sim := _sim_with(func(content: Dictionary) -> void: _slip(content, "hollin_graves", "graves")["client"] = "abbot_simeon")
	_to_graves(sim)
	var graves: Quest = sim.quests[GRAVES]
	assert_eq(graves.client_id, "abbot_simeon")
	assert_eq([graves.client_name, graves.client_about], [str(Quest.client_block(sim.data, "abbot_simeon")["name"]),
		str(Quest.client_block(sim.data, "abbot_simeon")["about"])])


func test_patience_is_the_slips_in_words() -> void:
	# INT-8, PB47: desperate 10, ordinary 6.
	var sim := _sim_with(func(content: Dictionary) -> void:
		_slip(content, "hollin_graves", "graves")["interview"]["patience"] = "desperate")
	_to_graves(sim)
	assert_eq((sim.quests[GRAVES] as Quest).client_patience, 10)
	assert_eq((sim.quests[BELLS] as Quest).client_patience, 6)
	assert_eq((sim.conversations[Simulation.intake_key(GRAVES)] as Conversation).patience, 10)


func test_a_client_line_says_its_variant() -> void:
	# VAR-1: a variant on client_text, its flag set before the client comes.
	var sim := _sim_with(func(content: Dictionary) -> void:
		_slip(content, "hollin_graves", "graves")["client_text"] = {"text": "As written.",
			"variants": [{"requires": ["early_flag"], "excludes": [], "text": "Back again."}]})
	(sim.plot_world as PlotWorld).flags["early_flag"] = 1
	_to_graves(sim)
	assert_eq((sim.quests[GRAVES] as Quest).client_text, "Back again.")


# --- Saving (7.1) ----------------------------------------------------------------


func _through_a_save(sim: Simulation) -> Simulation:
	var back := SaveFile.unpack(SaveFile.pack(sim.snapshot(), {}, "x"), "x")
	assert_true(back["ok"], str(back.get("error", "")))
	return Simulation.from_save(sim.data, back["game"])


func _digest(sim: Simulation) -> String:
	return JSON.stringify(sim.snapshot(), "", true).sha256_text()


func test_a_plot_quest_is_saved_at_the_desk_on_the_board_and_away() -> void:
	# PB49: nothing new on the quest; rebuilt from its def_id.
	var sim := PlotHelpers.plot_sim(1)
	_to_graves(sim)
	sim.see_client(GRAVES)
	var points: Array[Simulation] = [sim]
	for i: int in range(2):
		var loaded := _through_a_save(points.back())
		assert_eq(_digest(loaded), _digest(points.back()), "loaded as saved (point %d)" % i)
		var quest: Quest = loaded.quests[GRAVES]
		assert_eq([quest.title, quest.reward, quest.client_name, quest.hidden_hazards],
			["Disturbed Graves at Hollin", 200, "Osric Pye", ["undead"] as Array[String]])
		if i == 0:
			_post(loaded, GRAVES)
			assert_true(loaded.desk_slips.has(GRAVES))
			_send_anyone(loaded, GRAVES)
			points.append(loaded)
	var away: Simulation = points.back()
	assert_eq((away.quests[GRAVES] as Quest).status, Quest.Status.AWAY)
	var loaded := _through_a_save(away)
	for i: int in range(4):
		away.end_day()
		loaded.end_day()
		assert_eq(_digest(loaded), _digest(away), "played on alike, day %d" % away.calendar.day)


func test_a_plot_quest_whose_plot_is_gone_is_dropped_on_load() -> void:
	var sim := PlotHelpers.plot_sim(1)
	_to_graves(sim)
	var quest := PlotDesk.loaded_quest(sim, "plot:no_such_plot:hollin_graves:graves", sim.calendar.day)
	assert_null(quest)
	assert_true(sim.day_log.any(func(line: String) -> bool: return line.contains("plot:no_such_plot")))


# --- An observed beat (7.2; PB51) ---------------------------------------------


func test_an_observed_beats_slips_come_the_morning_after_a_fact_is_learned() -> void:
	var sim := _sim_with(func(content: Dictionary) -> void:
		PlotHelpers.beat_in(content, PLOT, "hollin_graves")["entry"] = "observed")
	assert_true(PlotHelpers.play_until(sim, func(s: Simulation) -> bool:
		return int(_beat_state(s, "hollin_graves")["appeared"]) != Plots.NO_DAY, 40))
	assert_false(sim.intake.has(GRAVES), "nothing at the desk while the clerk knows nothing")
	sim.end_day()
	assert_false(sim.intake.has(GRAVES))
	(sim.plot_world as PlotWorld).known[PlotDesk.fact_key(PLOT, "from_below")] = {"how": "reported", "from": "",
		"day": sim.calendar.day, "confidence": "reported", "sources": [], "stale": false}
	PlotDesk.receive(sim)
	assert_false(sim.intake.has(GRAVES), "not the morning it is learned")
	sim.end_day()
	assert_true(sim.intake.has(GRAVES), "the morning after")
	assert_true(sim.intake.has(BELLS))
	sim.end_day()
	assert_eq(sim.intake.count(GRAVES), 1, "once")


# --- The ordinary pool during a plot (7.3; RUN-13) ----------------------------


func test_the_ordinary_intake_keeps_to_the_plots_pool_days() -> void:
	# The sample's pool: plot days 1 to 5 and 20 to 40.
	var sim := PlotHelpers.plot_sim(1, {"intake.min_slips_per_day": 1, "intake.max_slips_per_day": 1})
	var ordinary_days: Array[int] = []
	for i: int in range(44):
		for quest: Quest in sim.quests.values():
			if quest.arrived_day == sim.calendar.day and not Quest.is_plot_def(quest.def_id) \
					and not ordinary_days.has(sim.calendar.day):
				ordinary_days.append(sim.calendar.day)
		sim.end_day()
	for day: int in ordinary_days:
		assert_true(day <= 5 or (day >= 20 and day <= 40), "an ordinary slip on day %d" % day)
	assert_true(ordinary_days.has(3) and ordinary_days.has(30), "the pool days still bring slips: %s" % [ordinary_days])


func test_withdrawn_quests_are_held_back_while_the_plot_runs_and_come_back_after() -> void:
	# PB63: q029, withdrawn by the sample.
	var sim := PlotHelpers.plot_sim(1)
	assert_eq((sim.plot_world as PlotWorld).withdrawn, ["q029"])
	assert_false(sim.quest_pool.has("q029"), "out of the pool from the plot's first morning")
	PlotHelpers.play_to(sim, 29)
	assert_eq(sim.calendar.day_of_month(), 1)
	assert_false(sim.quest_pool.has("q029"), "not back at a refill while the plot runs")
	assert_false(sim.quests.has("q029"))
	PlotHelpers.play_to(sim, 58)
	assert_true(PlotHelpers.running(sim).is_empty(), "the plot is over")
	assert_eq((sim.plot_world as PlotWorld).withdrawn, [])
	PlotHelpers.play_to(sim, 57 + 28)
	assert_eq(sim.calendar.day_of_month(), 1)
	assert_true(sim.quest_pool.has("q029") or sim.quests.has("q029"), "back at the next month's refill")


# --- Leaving unsent, and the ignored line (7.4, 7.5) ----------------------------


func test_a_turned_away_slip_waits_for_its_window_then_resolves_as_ignored() -> void:
	# PB52: the sample's window is 12 days.
	var sim := PlotHelpers.plot_sim(1)
	_to_graves(sim)
	var appeared := int(_beat_state(sim, "hollin_graves")["appeared"])
	assert_true(sim.reject_quest(GRAVES)["ok"])
	PlotHelpers.play_to(sim, appeared + 11)
	assert_false((_beat_state(sim, "hollin_graves")["slips"] as Dictionary).has("graves"), "not before the window closes")
	sim.end_day()
	assert_eq(_beat_state(sim, "hollin_graves")["slips"]["graves"], {"band": Plots.IGNORED, "day": appeared + 12})


func test_a_slip_still_waiting_when_its_window_closes_leaves_unsent() -> void:
	var sim := _sim_with(func(content: Dictionary) -> void:
		_slip(content, "hollin_graves", "graves")["deadline_days"] = 0
		_slip(content, "hollin_graves", "graves")["interview"]["patience"] = "desperate")
	_to_graves(sim)
	_post(sim, GRAVES)
	assert_true(sim.desk_slips.has(GRAVES))
	var appeared := int(_beat_state(sim, "hollin_graves")["appeared"])
	PlotHelpers.play_to(sim, appeared + 12)
	assert_false(sim.desk_slips.has(GRAVES) or sim.board.has(GRAVES))
	assert_eq((sim.quests[GRAVES] as Quest).status, Quest.Status.EXPIRED)
	assert_eq(str(_beat_state(sim, "hollin_graves")["slips"]["graves"]["band"]), Plots.IGNORED)


func test_a_slip_sent_once_never_resolves_as_ignored() -> void:
	var sim := PlotHelpers.plot_sim(1)
	_to_graves(sim)
	var appeared := int(_beat_state(sim, "hollin_graves")["appeared"])
	_post(sim, GRAVES)
	_send_anyone(sim, GRAVES)
	PlotHelpers.play_to(sim, appeared + 13)
	assert_false((_beat_state(sim, "hollin_graves")["slips"] as Dictionary).has("graves"))
	assert_true((_beat_state(sim, "hollin_graves")["slips"] as Dictionary).has("bells"), "the one nobody sent did")


func test_the_ignored_line_is_a_morning_notice_or_passing_talk() -> void:
	# RUN-9a, PB60: graves' in the notices, bells' in the hall for three days.
	var sim := PlotHelpers.plot_sim(1)
	_to_graves(sim)
	var appeared := int(_beat_state(sim, "hollin_graves")["appeared"])
	PlotHelpers.play_to(sim, appeared + 11)
	sim.take_notices()
	sim.end_day()
	var words := sim.take_notices().filter(func(notice: Dictionary) -> bool: return notice["type"] == PlotDesk.NOTICE)
	assert_eq(words, [{"type": PlotDesk.NOTICE, "title": "Disturbed Graves at Hollin",
		"text": "Word from Hollin: three more graves stood open by the week's end, and the sexton has left the village."}])
	var day := sim.calendar.day
	assert_eq((sim.plot_world as PlotWorld).passing, [{"from_day": day + 1, "until_day": day + 3,
		"who": "A woman from Temple Row, at the counter",
		"text": "The bells at St Bride's rang all week, and nobody went up. Brother Anselm has stopped sleeping.",
		"heard": false}])


# --- Falling through (7.6; RES-5, PB54) -------------------------------------------


func _bells_always_fall_through(content: Dictionary) -> void:
	_slip(content, "hollin_graves", "bells")["fell_through"]["chance"] = 100


func test_a_job_that_falls_through_costs_the_party_the_walk_and_nothing_else() -> void:
	var sim := _sim_with(func(content: Dictionary) -> void:
		var graves := _slip(content, "hollin_graves", "graves")
		graves["fell_through"]["chance"] = 100
		graves["debrief"]["endings"]["fell_through"] = "We got to Hollin and the sexton had sent us off. The bishop's men had the churchyard."
		graves["client"] = "abbot_simeon", 1, {"clients.enabled": true})
	_to_graves(sim)
	_post(sim, GRAVES)
	var party_id := _send_anyone(sim, GRAVES)
	var party := sim.find_party(party_id)
	assert_eq(PlotHelpers.plot_events(sim, "plot_fell_through").size(), 1)
	assert_true(PlotDesk.fell_through(party))
	var sent_day := sim.calendar.day
	assert_eq(party.return_day, sent_day + 2, "twice its distance of one day")
	var member := sim.find_adventurer(party.member_ids[0])
	var coin := member.coin
	var budget := sim.money.desk_budget
	PlotHelpers.play_to(sim, sent_day + 2)
	assert_eq(party.state, Party.State.WAITING_DEBRIEF)
	assert_eq(party.fates, {member.id: Outcome.FATE_NONE}, "home unhurt")
	var expired_before := sim._current_week().expired
	var result := sim.debrief(party_id)
	assert_true(result["ok"])
	assert_eq(str(result["report"]["result"]), PlotDesk.FELL_THROUGH)
	assert_true(str(result["report"]["text"]).contains("We got to Hollin and the sexton had sent us off."),
		"the debrief opens with the fell_through ending: %s" % result["report"]["text"])
	assert_eq((sim.quests[GRAVES] as Quest).status, Quest.Status.EXPIRED)
	assert_eq(sim._current_week().expired, expired_before + 1)
	assert_false(sim.board.has(GRAVES) or sim.desk_slips.has(GRAVES))
	assert_eq([member.coin, party.loot], [coin, [] as Array[String]], "no pay, no loot")
	assert_true(sim.money.desk_budget <= budget, "nothing earned")
	assert_false((sim.quests[GRAVES] as Quest).debriefed, "they never saw the job")
	var returned: Array = sim.events.events.filter(func(event: Dictionary) -> bool:
		return event["type"] == "quest_returned" and event["quest"] == GRAVES)
	assert_eq(returned.size(), 1)
	assert_false((returned[0]["people"] as Dictionary).has("abbot_simeon"), "the client is not told")
	var told := {}
	Clients.join(sim, told, GRAVES)
	assert_eq(told, {"abbot_simeon": Clients.PART}, "as they would be of a job that went ahead")


func test_a_job_falls_through_on_its_chance_drawn_per_attempt() -> void:
	var sim := _sim_with(_bells_always_fall_through)
	_to_graves(sim)
	assert_true(PlotDesk.falls_through(sim, sim.quests[BELLS]))
	var never := _sim_with(func(content: Dictionary) -> void:
		_slip(content, "hollin_graves", "bells")["fell_through"]["chance"] = 0)
	_to_graves(never)
	assert_false(PlotDesk.falls_through(never, never.quests[BELLS]))
	assert_false(PlotDesk.falls_through(never, never.quests[GRAVES]), "graves has no chance and no flags")


func test_a_job_falls_through_on_its_flags() -> void:
	# The sample's mill_lights slip, on hollin_graves_salted.
	var sim := _sim_with(func(content: Dictionary) -> void:
		var graves := _slip(content, "hollin_graves", "graves")
		graves["fell_through"]["requires"] = ["hollin_graves_salted"]
		graves["debrief"]["endings"]["fell_through"] = "Somebody had salted the graves before we got there.")
	_to_graves(sim)
	assert_false(PlotDesk.falls_through(sim, sim.quests[GRAVES]), "not while the flag is unset")
	(sim.plot_world as PlotWorld).flags["hollin_graves_salted"] = sim.calendar.day
	assert_true(PlotDesk.falls_through(sim, sim.quests[GRAVES]))


func test_a_fell_through_band_is_applied_at_the_debrief() -> void:
	# PB44: the optional ninth band.
	var sim := _sim_with(func(content: Dictionary) -> void:
		var bells := _slip(content, "hollin_graves", "bells")
		bells["fell_through"]["chance"] = 100
		var band: Dictionary = (bells["bands"]["ignored"] as Dictionary).duplicate(true)
		band["flags"] = ["bells_taken_by_temple"]
		band["tracks"] = {}
		band["awareness"] = 0
		bells["bands"]["fell_through"] = band)
	_to_graves(sim)
	_post(sim, BELLS)
	var party_id := _send_anyone(sim, BELLS)
	assert_eq(sim.find_party(party_id).return_day, sim.calendar.day + 1, "a job in town takes the day")
	sim.end_day()
	assert_false((sim.plot_world as PlotWorld).has_flag("bells_taken_by_temple"))
	assert_true(sim.debrief(party_id)["ok"])
	assert_true((sim.plot_world as PlotWorld).has_flag("bells_taken_by_temple"))
	assert_eq(str(_beat_state(sim, "hollin_graves")["slips"]["bells"]["band"]), PlotDesk.FELL_THROUGH)
