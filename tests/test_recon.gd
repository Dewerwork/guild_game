extends GutTest
## Recon (plot P9 brief; REC-1 to REC-6): a request of the guild's own
## aimed at a plot job on the board. The form offers the jobs and the five
## kinds; a recon goes the job's distance on its road as an F-rank job; a
## party that gets there learns the facts of the slip's checks of that kind
## their pooled skill reaches, from the one best at it, and may be seen,
## which sets the slip's exposed flags and raises the villain's awareness.
## The sample's stones slip has one check: watch, perception 2, the binding
## stone.

const H := preload("res://tests/helpers.gd")
const P := preload("res://tests/plot_helpers.gd")

const SEED := 1
const STONES := "plot:barrow_rising:standing_stones:stones"
const BARROW := "barrow_on_gallows_hill"
const BINDING := "barrow_rising/binding_stone"
const BINDING_TEXT := "A carved stone from the Hollin ring lies in the churchyard, wet with grave earth."
const NOTED := "barrow_rising/from_below"
const WATCH := "watch"
const SEEN_FLAG := "stones_watchers_seen"


func _sim(change: Callable = Callable(), overrides: Dictionary = {}) -> Simulation:
	var settings := {"calendar.months_in_campaign": 6}
	settings.merge(overrides, true)
	var data := P.plot_data(settings)
	if change.is_valid():
		data = P.plot_content_with(change, data)
	return Simulation.new(data, SEED)


func _world(sim: Simulation) -> PlotWorld:
	return sim.plot_world


func _stones(content: Dictionary) -> Dictionary:
	return P.slip_in(content, "barrow_rising", "standing_stones", "stones")


## The stones job on the board, and a line in the case notes so the form is
## offered (PB61).
func _posted(sim: Simulation) -> void:
	assert_true(P.play_until(sim, func(s: Simulation) -> bool: return s.intake.has(STONES), 60), "the shepherd came in")
	assert_true(H.post(sim, STONES, "D", 2)["ok"], "posted")
	CaseNotes.learn(sim, NOTED, CaseNotes.NOTICED, "someone", "reported")


func _write(sim: Simulation, type: String = WATCH) -> String:
	var written := sim.write_request(STONES, type)
	assert_true(written["ok"], "written: %s" % [written])
	return str(written.get("quest_id", ""))


func _perception(sim: Simulation, adventurer: Adventurer) -> int:
	return FieldSkills.for_quest(adventurer, "perception", sim.data)


## Sends one willing adventurer picked by pick on a quest. The party.
func _send(sim: Simulation, quest_id: String, pick: Callable) -> Party:
	for adventurer: Adventurer in sim.adventurers:
		if not adventurer.is_offered(sim.knowledge) or not pick.call(adventurer):
			continue
		if bool(sim.offer(quest_id, [adventurer.id]).get("all_agree", false)):
			var sent := H.send(sim, quest_id, [adventurer.id])
			assert_true(sent["ok"], "sent: %s" % [sent])
			return sim.find_party(int(sent.get("party_id", 0)))
	fail_test("nobody fit to send")
	return null


## Makes the party's trip come out at a main tier, home tomorrow, unhurt.
func _force(sim: Simulation, party: Party, tier_id: String = "clean_success", reached: bool = true) -> void:
	for tier: Dictionary in sim.tuning.get_list("tiers"):
		if str(tier["id"]) == tier_id:
			party.tier = tier.duplicate(true)
	party.reached_work = reached
	party.returns = true
	party.word_day = 0
	party.return_day = sim.calendar.day + 1
	for member_id: String in party.member_ids:
		party.fates[member_id] = Outcome.FATE_NONE


func _debrief(sim: Simulation, party: Party) -> Dictionary:
	P.play_to(sim, party.return_day)
	var result := sim.debrief(party.id)
	assert_true(result["ok"], "debriefed: %s" % [result])
	return result["report"]


## A recon of the stones by a sharp-eyed adventurer, forced and debriefed:
## its report.
func _watched(sim: Simulation, sharp: bool = true, tier_id: String = "clean_success", reached: bool = true) -> Dictionary:
	_posted(sim)
	var quest_id := _write(sim)
	var pick := func(a: Adventurer) -> bool: return (_perception(sim, a) >= 2) == sharp
	var party := _send(sim, quest_id, pick)
	_force(sim, party, tier_id, reached)
	return _debrief(sim, party)


func _no_exposure(content: Dictionary) -> void:
	_stones(content)["recon"]["exposure"] = 0


func _always_seen(content: Dictionary) -> void:
	_stones(content)["recon"]["exposure"] = 100
	_stones(content)["recon"]["exposed_flags"] = [SEEN_FLAG]


# --- The form (6.1) --------------------------------------------------------------


func test_the_form_offers_the_jobs_on_the_board_with_each_kind_of_recon() -> void:
	var sim := _sim()
	_posted(sim)
	var jobs: Array = sim.view()["custom"]["jobs"]
	var row: Dictionary = jobs.filter(func(job: Dictionary) -> bool: return str(job["quest_id"]) == STONES)[0]
	assert_eq(row["title"], (sim.quests[STONES] as Quest).title)
	assert_eq(row["place"], Causes.place_name(sim.data, BARROW))
	assert_eq((row["types"] as Array).map(func(each: Dictionary) -> String: return str(each["type"])),
		["scout", "watch", "ask_around", "sample", "follow"])
	assert_eq((row["types"] as Array).map(func(each: Dictionary) -> int: return int(each["days"])), [1, 1, 1, 1, 2],
		"a day at least (PB146)")
	assert_eq(row["types"][1]["name"], "Watch")


func test_a_job_not_on_the_board_is_not_offered() -> void:
	var sim := _sim()
	assert_true(P.play_until(sim, func(s: Simulation) -> bool: return s.intake.has(STONES), 60))
	CaseNotes.learn(sim, NOTED, CaseNotes.NOTICED, "someone", "reported")
	assert_false((sim.view()["custom"]["jobs"] as Array).any(func(job: Dictionary) -> bool: return job["quest_id"] == STONES),
		"still at the desk with its client")
	assert_false(sim.write_request(STONES, WATCH)["ok"])


func test_writing_a_recon_puts_an_f_rank_slip_on_the_desk() -> void:
	var sim := _sim()
	_posted(sim)
	var quest: Quest = sim.quests[_write(sim, "follow")]
	assert_eq(quest.title, "Follow: The Missing Stones")
	assert_eq([quest.claimed_rank, quest.true_rank], [sim.data.rank_value("F"), sim.data.rank_value("F")])
	assert_eq([quest.hidden_hazards.size(), quest.visible_tags.size(), quest.reward], [0, 0, 0])
	assert_eq([quest.distance_days, quest.road, quest.work_days], [2, "barrow_road", 2], "the job's distance and road")
	assert_true(sim.desk_slips.has(quest.id))
	var entry: Dictionary = _world(sim).custom[quest.id]
	assert_eq([entry["kind"], entry["type"], entry["slip"], entry["place"]], [Recon.KIND, "follow", STONES, BARROW])


func test_a_recon_of_a_kind_the_form_does_not_have_is_refused() -> void:
	var sim := _sim()
	_posted(sim)
	assert_false(sim.write_request(STONES, "burn_it")["ok"])
	assert_false(sim.write_request(STONES, Causes.LOOK)["ok"], "a job is not a place")


# --- Its result (6.3) -------------------------------------------------------------


func test_a_party_that_gets_there_learns_what_their_skill_reaches() -> void:
	var sim := _sim(_no_exposure)
	var report := _watched(sim)
	assert_true(CaseNotes.knows(sim, BINDING), "the binding stone is in the case notes")
	var entry: Dictionary = _world(sim).known[BINDING]
	assert_eq([entry["how"], entry["confidence"]], [CaseNotes.NOTICED, "reported"])
	assert_eq(entry["where"], Causes.place_name(sim.data, BARROW))
	var opening := str(report["plot_opening"])
	assert_string_starts_with(opening, "We watched %s as you asked." % Causes.place_name(sim.data, BARROW))
	assert_string_contains(opening, BINDING_TEXT)
	assert_false(opening.contains(Recon.SEEN))
	assert_eq(P.plot_events(sim, "plot_recon").map(func(event: Dictionary) -> Dictionary: return event["facts"]),
		[{"plot": "barrow_rising", "slip": STONES, "type": WATCH, "facts": ["binding_stone"], "spotted": false}])
	assert_eq(report["result"], Causes.RESULT)


func test_a_party_whose_skill_falls_short_learns_nothing() -> void:
	var sim := _sim(_no_exposure)
	var report := _watched(sim, false)
	assert_false(CaseNotes.knows(sim, BINDING))
	assert_string_contains(str(report["plot_opening"]), Recon.NOTHING_MORE)


func _level_0(content: Dictionary) -> void:
	_no_exposure(content)
	_stones(content)["recon"]["checks"][0]["level"] = 0


func test_a_check_at_level_0_always_gives_its_fact() -> void:
	var sim := _sim(_level_0)
	_watched(sim, false)
	assert_true(CaseNotes.knows(sim, BINDING))


func test_only_the_checks_of_the_kind_sent_count() -> void:
	var sim := _sim(_no_exposure)
	_posted(sim)
	var party := _send(sim, _write(sim, "scout"), func(a: Adventurer) -> bool: return _perception(sim, a) >= 2)
	_force(sim, party)
	_debrief(sim, party)
	assert_false(CaseNotes.knows(sim, BINDING), "the check is the watch's")


func test_the_fact_is_noticed_by_the_member_best_at_it() -> void:
	var sim := _sim()
	var members: Array[Adventurer] = []
	for adventurer: Adventurer in sim.adventurers:
		if members.size() < 3 and adventurer.alive:
			members.append(adventurer)
	var slip := {"recon": {"checks": [{"type": WATCH, "fact": "binding_stone", "skill": "perception", "level": 0}]}}
	var found := Recon.found(sim, slip, WATCH, members, members[0].id)
	var best := members[0]
	for member: Adventurer in members:
		if _perception(sim, member) > _perception(sim, best):
			best = member
	assert_eq(found, [{"fact": "binding_stone", "by": best.id}] as Array[Dictionary])
	assert_eq(Recon.found(sim, slip, WATCH, [] as Array[Adventurer], ""), [] as Array[Dictionary], "nobody back")


func test_a_party_seen_sets_the_exposed_flags_and_raises_awareness() -> void:
	var sim := _sim(_always_seen, {"plots.recon_stealth_percent": 0})
	_posted(sim)
	var before := _world(sim).awareness
	var party := _send(sim, _write(sim), func(_a: Adventurer) -> bool: return true)
	_force(sim, party)
	var report := _debrief(sim, party)
	assert_true(_world(sim).has_flag(SEEN_FLAG))
	assert_eq(_world(sim).awareness, before + 1)
	assert_string_ends_with(str(report["plot_opening"]), Recon.SEEN)
	assert_true(bool(P.plot_events(sim, "plot_recon")[0]["facts"]["spotted"]))


func test_stealth_lowers_the_chance_of_being_seen() -> void:
	var sim := _sim()
	var sneak: Adventurer = null
	for adventurer: Adventurer in sim.adventurers:
		if FieldSkills.for_quest(adventurer, "stealth", sim.data) >= 1:
			sneak = adventurer
			break
	assert_not_null(sneak, "someone with some stealth")
	var pooled := Recon.pooled(sim, [sneak] as Array[Adventurer], "stealth")
	assert_eq(Recon.seen_chance(sim, {"recon": {"exposure": 50}}, [sneak] as Array[Adventurer]), 50 - 10 * pooled)
	assert_eq(Recon.seen_chance(sim, {"recon": {"exposure": 0}}, [sneak] as Array[Adventurer]), 0, "never below 0")
	assert_eq(Recon.seen_chance(sim, {"recon": {"exposure": 50}}, [] as Array[Adventurer]), 50)
	var quest := Quest.new()
	quest.id = "custom:1"
	assert_false(Recon.seen(sim, quest, 0))
	assert_true(Recon.seen(sim, quest, 100))


func test_a_party_turned_back_learns_nothing_and_is_not_seen() -> void:
	var sim := _sim(_always_seen, {"plots.recon_stealth_percent": 0})
	var report := _watched(sim, true, "clean_success", false)
	assert_false(CaseNotes.knows(sim, BINDING))
	assert_false(_world(sim).has_flag(SEEN_FLAG))
	assert_eq(P.plot_events(sim, "plot_recon"), [] as Array[Dictionary])
	assert_eq(str(report.get("plot_opening", "")), "")


func test_a_recon_that_got_there_counts_toward_the_quota_once() -> void:
	var sim := _sim(_no_exposure)
	_posted(sim)
	var quest_id := _write(sim)
	var party := _send(sim, quest_id, func(_a: Adventurer) -> bool: return true)
	_force(sim, party)
	var completed := sim._current_week().completed
	_debrief(sim, party)
	assert_eq(sim._current_week().completed, completed + 1)
	assert_eq(sim.quests[quest_id].status, Quest.Status.COMPLETED)
	assert_eq(Causes.result(sim, party, sim.quests[quest_id]), Recon.SPIED, "settled once")
	assert_eq(P.plot_events(sim, "plot_recon").size(), 1)


func test_a_recon_on_a_bad_tier_still_looks_but_does_not_count() -> void:
	var sim := _sim(_no_exposure)
	_posted(sim)
	var quest_id := _write(sim)
	var party := _send(sim, quest_id, func(a: Adventurer) -> bool: return _perception(sim, a) >= 2)
	_force(sim, party, "retreat")
	var failed := sim._current_week().failed
	_debrief(sim, party)
	assert_true(CaseNotes.knows(sim, BINDING), "they got there")
	assert_eq(sim._current_week().failed, failed + 1)


# --- Saving ------------------------------------------------------------------------


func test_a_recon_on_the_desk_is_the_same_after_a_save() -> void:
	var sim := _sim()
	_posted(sim)
	var quest_id := _write(sim, "sample")
	var back := SaveFile.unpack(SaveFile.pack(sim.snapshot(), {}, "x"), "x")
	assert_true(back["ok"])
	var loaded := Simulation.from_save(sim.data, back["game"])
	var quest: Quest = loaded.quests[quest_id]
	assert_eq([quest.title, quest.distance_days, quest.work_days, quest.road],
		["Bring back a sample: The Missing Stones", 2, 1, "barrow_road"])
	assert_eq((loaded.plot_world as PlotWorld).custom[quest_id]["type"], "sample")


# --- Without plots ------------------------------------------------------------------


func test_without_plots_there_is_no_form_and_no_recon() -> void:
	var sim := Simulation.new(H.content_data({}), SEED)
	assert_false(sim.view().has("custom"))
	assert_false(sim.write_request(STONES, WATCH)["ok"])
