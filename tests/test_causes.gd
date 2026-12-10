extends GutTest
## Causes and the first custom quest (plot P3 brief, section 10; CAU-1 to
## CAU-5): a hollow result leaves the slip's cause open, a disrupted one does
## not; a request of the guild's own to its place goes and looks (the
## cause's facts, reported) or deals with it (the cause's band, and the cause
## closed); a cause closed by its flag is gone; a place with no cause has
## nothing for them; the form only once the case notes have a line; its cost
## from the desk budget at dispatch, and the quota.

const H := preload("res://tests/helpers.gd")
const PlotHelpers := preload("res://tests/plot_helpers.gd")

const PLOT := "barrow_rising"
const STONES := "plot:barrow_rising:standing_stones:stones"
const CAUSE := "barrow_rising:standing_stones:stones"
const BARROW := "barrow_on_gallows_hill"
const BINDING := "barrow_rising/binding_stone"


func _sim() -> Simulation:
	return PlotHelpers.plot_sim(1)


func _world(sim: Simulation) -> PlotWorld:
	return sim.plot_world


## Plays until the shepherd comes in about the stones.
func _to_stones(sim: Simulation) -> void:
	assert_true(PlotHelpers.play_until(sim, func(s: Simulation) -> bool: return s.intake.has(STONES), 60),
		"the shepherd came in")


## The free adventurers who will go on a quest, at most size, picked by pick.
func _willing(sim: Simulation, quest_id: String, size: int, pick: Callable) -> Array:
	var chosen: Array = []
	for adventurer: Adventurer in sim.adventurers:
		if chosen.size() >= size or not adventurer.is_offered(sim.knowledge) or not pick.call(adventurer):
			continue
		var offered := sim.offer(quest_id, [adventurer.id])
		if bool(offered.get("all_agree", false)):
			chosen.append(adventurer.id)
	return chosen


## Sends a party on a quest on the desk or the board. The party.
func _send(sim: Simulation, quest_id: String, size: int = 1,
		pick: Callable = func(_a: Adventurer) -> bool: return true) -> Party:
	var sent := H.send(sim, quest_id, _willing(sim, quest_id, size, pick))
	assert_true(sent["ok"], "sent: %s" % [sent])
	return sim.find_party(int(sent.get("party_id", 0)))


## Makes the party's trip come out at a main tier, home tomorrow, unhurt.
func _force(sim: Simulation, party: Party, tier_id: String, reached: bool = true) -> void:
	for tier: Dictionary in sim.tuning.get_list("tiers"):
		if str(tier["id"]) == tier_id:
			party.tier = tier.duplicate(true)
	party.reached_work = reached
	party.returns = true
	party.word_day = 0
	party.return_day = sim.calendar.day + 1
	for member_id: String in party.member_ids:
		party.fates[member_id] = Outcome.FATE_NONE
		sim.find_adventurer(member_id).alive = true


func _debrief(sim: Simulation, party: Party) -> Dictionary:
	PlotHelpers.play_to(sim, party.return_day)
	assert_eq(party.state, Party.State.WAITING_DEBRIEF)
	var result := sim.debrief(party.id)
	assert_true(result["ok"], "debriefed: %s" % [result])
	return result


## The stones slip sent and come back at a tier, the binding stone unknown
## (so a success comes back hollow) or known when they went.
func _stones_back(sim: Simulation, tier_id: String, knowing: bool = false) -> void:
	_to_stones(sim)
	if knowing:
		CaseNotes.learn(sim, BINDING, CaseNotes.NOTICED, "someone", "reported")
	assert_true(H.post(sim, STONES, "D", 2)["ok"], "posted")
	var party := _send(sim, STONES, 2, func(a: Adventurer) -> bool: return a.skill("undead") >= 1)
	_force(sim, party, tier_id)
	_debrief(sim, party)


## The cause opened by hand, as a hollow result opens it, once the
## shepherd's slip has named the barrow.
func _open_cause(sim: Simulation) -> void:
	_to_stones(sim)
	var plot := PlotContent.plot(sim.data, PLOT)
	var beat := PlotContent.beat(plot, "standing_stones")
	Causes.after_band(sim, plot, beat, beat["slips"][0], "hollow")
	assert_true(Causes.is_open(sim, CAUSE))


## A request written at a place, of a kind. Its quest id.
func _write(sim: Simulation, place: String, kind: String) -> String:
	var written := sim.write_request(place, kind)
	assert_true(written["ok"], "written: %s" % [written])
	return str(written.get("quest_id", ""))


# --- A cause (10.1) -----------------------------------------------------------------


func test_a_hollow_result_opens_the_cause_and_a_disrupted_one_does_not() -> void:
	# CAU-1.
	var hollow := _sim()
	_stones_back(hollow, "clean_success")
	assert_eq(PlotHelpers.plot_events(hollow, "beat_resolved").back()["facts"]["band"], "hollow")
	assert_true(Causes.is_open(hollow, CAUSE), "hollow leaves it open")
	assert_eq(int(_world(hollow).causes[CAUSE]["opened"]), hollow.calendar.day)
	assert_eq(PlotHelpers.plot_events(hollow, "cause_opened").size(), 1)
	var disrupted := _sim()
	_stones_back(disrupted, "clean_success", true)
	assert_eq(PlotHelpers.plot_events(disrupted, "beat_resolved").back()["facts"]["band"], "disrupted")
	assert_false(_world(disrupted).causes.has(CAUSE), "disrupted undid it at the job")
	assert_eq(PlotHelpers.plot_events(disrupted, "cause_opened").size(), 0)


func test_a_cause_closes_when_its_flag_is_set() -> void:
	# CAU-3: the window is real without a timer.
	var sim := _sim()
	_open_cause(sim)
	assert_eq(Causes.open_at(sim, BARROW), CAUSE)
	Plots._set_flag(_world(sim), "stones_all_taken", sim.calendar.day)
	assert_false(Causes.is_open(sim, CAUSE), "closed as soon as the flag is set")
	sim.end_day()
	assert_eq(str(_world(sim).causes[CAUSE]["closed"]), Causes.GONE)
	var closed := PlotHelpers.plot_events(sim, "cause_closed")
	assert_eq(closed.size(), 1)
	assert_eq(closed[0]["facts"]["how"], Causes.GONE)
	assert_eq(Causes.open_at(sim, BARROW), "")


# --- The form (10.2) ----------------------------------------------------------------


func test_the_form_is_offered_only_once_the_case_notes_have_a_line() -> void:
	# PB61, CAU-4: its places are those on the case notes and the slips seen.
	var sim := _sim()
	_to_stones(sim)
	assert_eq(sim.view()["custom"], {}, "nothing written down yet")
	assert_false(sim.write_request(BARROW, Causes.LOOK)["ok"])
	CaseNotes.learn(sim, BINDING, CaseNotes.NOTICED, "someone", "reported")
	var form: Dictionary = sim.view()["custom"]
	var places: Array = form["places"].map(func(row: Dictionary) -> String: return str(row["place"]))
	assert_has(places, BARROW, "the shepherd's slip named the barrow")
	assert_has(places, "country_round", "the binding stone is noted in the country round")
	assert_eq(int(form["fee_per_day"]), 20)
	assert_eq(form["kinds"].map(func(row: Dictionary) -> String: return str(row["kind"])), [Causes.LOOK, Causes.DEAL])
	assert_false(sim.write_request("anvil_row", Causes.LOOK)["ok"], "a place nothing has named")
	assert_false(sim.write_request(BARROW, "burn_it")["ok"], "a kind the form has no box for")


func test_a_request_with_a_cause_is_the_causes_job_and_without_one_an_f_rank_job() -> void:
	# 10.2: nothing on the slip says which.
	var sim := _sim()
	_open_cause(sim)
	CaseNotes.learn(sim, BINDING, CaseNotes.NOTICED, "someone", "reported")
	var at_cause: Quest = sim.quests[_write(sim, BARROW, Causes.DEAL)]
	assert_eq(at_cause.true_rank, sim.data.rank_value("C"))
	assert_eq(at_cause.hidden_hazards, ["undead"] as Array[String])
	assert_eq([at_cause.distance_days, at_cause.road], [2, "barrow_road"])
	assert_eq(at_cause.claimed_rank, sim.data.rank_value("F"), "the slip shows no more than an F job")
	assert_true(sim.desk_slips.has(at_cause.id), "it lies on the desk")
	var plain: Quest = sim.quests[_write(sim, "country_round", Causes.LOOK)]
	assert_eq([plain.true_rank, plain.hidden_hazards.size(), plain.reward], [sim.data.rank_value("F"), 0, 0])
	assert_eq(sim.view()["desk_slips"].map(func(row: Dictionary) -> String: return str(row["id"])).filter(
		func(id: String) -> bool: return Causes.is_request(id)).size(), 2)
	sim.end_day()
	assert_false(sim.desk_slips.has(at_cause.id), "a request nobody went on is torn up the next morning")
	assert_eq(at_cause.status, Quest.Status.EXPIRED)


func test_sending_a_party_costs_the_fee_a_day_from_the_budget() -> void:
	# David, 9 December: 20 copper a day for the whole party.
	var sim := _sim()
	_open_cause(sim)
	CaseNotes.learn(sim, BINDING, CaseNotes.NOTICED, "someone", "reported")
	var quest_id := _write(sim, BARROW, Causes.LOOK)
	var before := sim.money.desk_budget
	var days := Outcome.expected_return_day(0, 2, 1)
	_send(sim, quest_id, 2)
	assert_eq(before - sim.money.desk_budget, 20 * days, "for the days out, not for each member")
	var broke := _sim()
	_open_cause(broke)
	CaseNotes.learn(broke, BINDING, CaseNotes.NOTICED, "someone", "reported")
	var other := _write(broke, BARROW, Causes.LOOK)
	broke.money.desk_budget = 20 * days - 1
	var members := _willing(broke, other, 1, func(_a: Adventurer) -> bool: return true)
	var sent := broke.dispatch(other, members)
	assert_false(sent["ok"], "the budget cannot cover it")
	assert_eq(broke.money.desk_budget, 20 * days - 1)


# --- Its result (10.3) --------------------------------------------------------------


func test_go_and_look_brings_back_the_causes_facts() -> void:
	# CAU-2: reported, from the lead, and the cause's done ending.
	var sim := _sim()
	_open_cause(sim)
	CaseNotes.learn(sim, "barrow_rising/from_below", CaseNotes.NOTICED, "someone", "reported")
	var quest_id := _write(sim, BARROW, Causes.LOOK)
	var party := _send(sim, quest_id, 1)
	_force(sim, party, "clean_success")
	var completed := sim._current_week().completed
	var result := _debrief(sim, party)
	assert_true(CaseNotes.knows(sim, BINDING), "the binding stone is in the case notes")
	var entry: Dictionary = _world(sim).known[BINDING]
	assert_eq([entry["confidence"], entry["from"]], ["reported", party.lead_id])
	assert_string_starts_with(str(result["report"]["plot_opening"]), "We're back from the barrow on the hill.")
	assert_eq(result["report"]["result"], Causes.RESULT)
	assert_eq(int(result["report"]["payment"]), 0, "nobody pays")
	assert_true(Causes.is_open(sim, CAUSE), "looking leaves it as it is")
	assert_eq(sim._current_week().completed, completed + 1, "it counts toward the quota")
	assert_eq(sim.quests[quest_id].status, Quest.Status.COMPLETED)
	assert_false(sim.board.has(quest_id))


func test_deal_with_it_closes_the_cause_and_applies_its_band() -> void:
	# CAU-2: the cause's condition (the fact known when they went, undead
	# covered) and a success.
	var sim := _sim()
	_open_cause(sim)
	CaseNotes.learn(sim, BINDING, CaseNotes.NOTICED, "someone", "reported")
	var quest_id := _write(sim, BARROW, Causes.DEAL)
	var party := _send(sim, quest_id, 2, func(a: Adventurer) -> bool: return a.skill("undead") >= 1)
	_force(sim, party, "clean_success")
	var completed := sim._current_week().completed
	var result := _debrief(sim, party)
	assert_true(_world(sim).has_flag("standing_stones_guarded"), "the done band's flag")
	assert_eq(str(_world(sim).causes[CAUSE]["closed"]), Causes.DEALT)
	assert_eq(PlotHelpers.plot_events(sim, "cause_closed")[0]["facts"]["how"], Causes.DEALT)
	var opening := str(result["report"]["plot_opening"])
	assert_string_contains(opening, "we've pulled them down")
	assert_string_contains(opening, "The barrow is quiet.")
	assert_eq(sim._current_week().completed, completed + 1)
	# Debriefed again by nobody: the band is applied once.
	assert_eq(Causes.result(sim, party, sim.quests[quest_id]), "done")


func test_deal_with_it_without_the_condition_fails_and_leaves_the_cause_open() -> void:
	var sim := _sim()
	_open_cause(sim)
	CaseNotes.learn(sim, "barrow_rising/from_below", CaseNotes.NOTICED, "someone", "reported")
	var quest_id := _write(sim, BARROW, Causes.DEAL)
	var party := _send(sim, quest_id, 1)
	_force(sim, party, "clean_success")
	var failed := sim._current_week().failed
	var result := _debrief(sim, party)
	assert_false(_world(sim).has_flag("standing_stones_guarded"))
	assert_true(Causes.is_open(sim, CAUSE))
	var opening := str(result["report"]["plot_opening"])
	assert_string_contains(opening, "drove us off the mound")
	assert_string_contains(opening, "Somebody stronger has to go up to that barrow")
	assert_eq(sim._current_week().failed, failed + 1)
	assert_eq(sim.quests[quest_id].status, Quest.Status.FAILED)
	assert_false(sim.board.has(quest_id), "a request never goes back on the board")


func test_a_cause_gone_before_they_get_there_is_like_no_cause() -> void:
	var sim := _sim()
	_open_cause(sim)
	CaseNotes.learn(sim, BINDING, CaseNotes.NOTICED, "someone", "reported")
	var quest_id := _write(sim, BARROW, Causes.DEAL)
	var party := _send(sim, quest_id, 2, func(a: Adventurer) -> bool: return a.skill("undead") >= 1)
	_force(sim, party, "clean_success")
	Plots._set_flag(_world(sim), "stones_all_taken", sim.calendar.day)
	var result := _debrief(sim, party)
	assert_eq(str(result["report"]["plot_opening"]), Causes.NOTHING_LEFT)
	assert_false(_world(sim).has_flag("standing_stones_guarded"))


func test_a_place_with_no_cause_has_nothing_for_them() -> void:
	var sim := _sim()
	_open_cause(sim)
	CaseNotes.learn(sim, BINDING, CaseNotes.NOTICED, "someone", "reported")
	var look := _send(sim, _write(sim, "country_round", Causes.LOOK), 1)
	var deal := _send(sim, _write(sim, "country_round", Causes.DEAL), 1)
	_force(sim, look, "clean_success")
	_force(sim, deal, "clean_success")
	assert_eq(str(_debrief(sim, look)["report"]["plot_opening"]), Causes.NOTHING_SEEN)
	assert_eq(str(_debrief(sim, deal)["report"]["plot_opening"]), Causes.NOTHING_TO_DEAL)
	assert_true(Causes.is_open(sim, CAUSE), "the cause at the barrow is not theirs")


func test_a_party_marked_dead_dealing_with_it_settles_as_failed() -> void:
	var sim := _sim()
	_open_cause(sim)
	CaseNotes.learn(sim, BINDING, CaseNotes.NOTICED, "someone", "reported")
	var quest_id := _write(sim, BARROW, Causes.DEAL)
	var party := _send(sim, quest_id, 1)
	party.returns = false
	party.word_day = 0
	party.marked_missing = true
	party.confirmed_lost = true
	assert_true(sim.mark_dead(party.id)["ok"])
	assert_eq(str(_world(sim).custom[quest_id]["band"]), "failed")
	assert_eq(sim.quests[quest_id].status, Quest.Status.FAILED)
	assert_false(sim.board.has(quest_id), "not back on the board")
	assert_true(Causes.is_open(sim, CAUSE))
