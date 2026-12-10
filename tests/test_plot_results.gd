extends GutTest
## A plot quest's result (plot P3 brief, 8.1 to 8.3, 8.6): the band from the
## main tier and the disruption condition, each part of the condition on its
## own; the band applied once, whichever way word of the trip comes; a slip
## back on the board after repelled and turned back and settled again, and
## closed after any other band; word from the client and a party marked
## dead; the band's loot, its evidence confirmed on appraisal; and a tie's
## morale after a bad band (RES-1 to RES-4, RUN-11, DEB-5, PB53, PB55, PB56,
## PB68).

const H := preload("res://tests/helpers.gd")
const PlotHelpers := preload("res://tests/plot_helpers.gd")

const PLOT := "barrow_rising"
const GRAVES := "plot:barrow_rising:hollin_graves:graves"
const FROM_BELOW := "barrow_rising/from_below"


func _sim_with(change: Callable = func(_content: Dictionary) -> void: pass, overrides: Dictionary = {}) -> Simulation:
	var settings := {"calendar.months_in_campaign": 6}
	settings.merge(overrides, true)
	return Simulation.new(PlotHelpers.plot_content_with(change, PlotHelpers.plot_data(settings)), 1)


static func _graves(content: Dictionary) -> Dictionary:
	return PlotHelpers.slip_in(content, PLOT, "hollin_graves", "graves")


## The graves' disruption condition as given, the rest of it empty.
static func _condition(facts: Array, tags: Array, item: String) -> Callable:
	return func(content: Dictionary) -> void:
		_graves(content)["disruption"] = {"facts": facts, "tags": tags, "item": item}


func _to_graves(sim: Simulation) -> void:
	assert_true(PlotHelpers.play_until(sim, func(s: Simulation) -> bool: return s.intake.has(GRAVES), 40),
		"the Hollin sexton came in")


## Posts the graves and sends whoever will go, or the adventurers chosen by
## pick (Adventurer -> bool), at most size of them. The party.
func _send(sim: Simulation, size: int = 1, pick: Callable = func(_a: Adventurer) -> bool: return true) -> Party:
	if not sim.board.has(GRAVES) and not sim.desk_slips.has(GRAVES):
		assert_true(H.post(sim, GRAVES, "D", size)["ok"], "posted")
	var chosen: Array = []
	for adventurer: Adventurer in sim.adventurers:
		if chosen.size() >= size or not adventurer.is_offered(sim.knowledge) or not pick.call(adventurer):
			continue
		if bool(sim.offer(GRAVES, [adventurer.id])["all_agree"]):
			chosen.append(adventurer.id)
	var sent := H.send(sim, GRAVES, chosen)
	assert_true(sent["ok"], "sent: %s" % [sent])
	return sim.find_party(int(sent.get("party_id", 0)))


## Makes the party's trip come out at a main tier, home tomorrow, unhurt.
func _force(sim: Simulation, party: Party, tier_id: String, reached: bool = true) -> void:
	for tier: Dictionary in sim.tuning.get_list("tiers"):
		if str(tier["id"]) == tier_id:
			party.tier = tier.duplicate(true)
	assert_eq(str(party.tier["id"]), tier_id)
	party.reached_work = reached
	party.returns = true
	party.word_day = 0
	party.return_day = sim.calendar.day + 1
	for member_id: String in party.member_ids:
		party.fates[member_id] = Outcome.FATE_NONE
		sim.find_adventurer(member_id).alive = true


## Brings the party home and debriefs it. The debrief's result.
func _debrief(sim: Simulation, party: Party) -> Dictionary:
	PlotHelpers.play_to(sim, party.return_day)
	assert_eq(party.state, Party.State.WAITING_DEBRIEF)
	var result := sim.debrief(party.id)
	assert_true(result["ok"], "debriefed: %s" % [result])
	return result


func _resolved(sim: Simulation) -> Array[Dictionary]:
	return PlotHelpers.plot_events(sim, "beat_resolved").filter(func(event: Dictionary) -> bool:
		return event["facts"]["slip"] == "graves")


# --- The band (8.2) ------------------------------------------------------------------


func test_every_tier_has_its_band_with_the_condition_met_and_not() -> void:
	# RES-1, RES-2: the table of 8.2, on a condition of one fact.
	var rows := {"triumph": ["disrupted", "hollow"], "clean_success": ["disrupted", "hollow"],
		"costly_success": ["costly_disrupted", "costly_hollow"], "retreat": ["repelled", "repelled"],
		"bad_failure": ["repelled", "repelled"], "disaster": ["loud_failure", "loud_failure"]}
	var sim := _sim_with(_condition(["from_below"], [], ""))
	_to_graves(sim)
	var party := _send(sim)
	for tier_id: String in rows:
		for met: bool in [true, false]:
			(sim.plot_world as PlotWorld).quests[GRAVES]["facts_at_dispatch"][str(party.id)] = [FROM_BELOW] if met else []
			_force(sim, party, tier_id)
			assert_eq(PlotResults.band_for(sim, party, sim.quests[GRAVES]), str(rows[tier_id][0 if met else 1]),
				"%s, condition %s" % [tier_id, "met" if met else "not met"])
	_force(sim, party, "clean_success", false)
	assert_eq(PlotResults.band_for(sim, party, sim.quests[GRAVES]), "turned_back", "turned back on the road")


func test_a_fact_counts_only_when_known_at_dispatch() -> void:
	# RES-3, 8.1: the clerk briefs the party with what is known when they go.
	var sim := _sim_with(_condition(["from_below"], [], ""))
	_to_graves(sim)
	var party := _send(sim)
	_force(sim, party, "clean_success")
	CaseNotes.learn(sim, FROM_BELOW, CaseNotes.NOTICED, "someone", "reported")
	assert_eq(PlotResults.band_for(sim, party, sim.quests[GRAVES]), "hollow", "learned after they left")
	var known := _sim_with(_condition(["from_below"], [], ""))
	_to_graves(known)
	CaseNotes.learn(known, FROM_BELOW, CaseNotes.NOTICED, "someone", "reported")
	var briefed := _send(known)
	assert_eq((known.plot_world as PlotWorld).quests[GRAVES]["facts_at_dispatch"][str(briefed.id)], [FROM_BELOW])
	assert_eq(int((known.plot_world as PlotWorld).quests[GRAVES]["attempts"]), 1)
	_force(known, briefed, "clean_success")
	assert_eq(PlotResults.band_for(known, briefed, known.quests[GRAVES]), "disrupted")


func test_a_tag_counts_when_the_party_covers_it_on_the_main_layer() -> void:
	# PB55: Hazards.strength of 1 or more.
	var covered := _sim_with(_condition([], ["undead"], ""))
	_to_graves(covered)
	var party := _send(covered, 1, func(a: Adventurer) -> bool: return a.skill("undead") >= 1)
	_force(covered, party, "clean_success")
	assert_eq(PlotResults.band_for(covered, party, covered.quests[GRAVES]), "disrupted")
	var bare := _sim_with(_condition([], ["undead"], ""))
	_to_graves(bare)
	var unready := _send(bare, 1, func(a: Adventurer) -> bool: return a.skill("undead") == 0)
	_force(bare, unready, "clean_success")
	assert_eq(PlotResults.band_for(bare, unready, bare.quests[GRAVES]), "hollow")


func test_an_item_counts_when_a_retrieval_brought_it_home() -> void:
	# LAY-8: the way home done.
	var sim := _sim_with(_condition([], [], "the_stone"))
	_to_graves(sim)
	var party := _send(sim)
	var quest: Quest = sim.quests[GRAVES]
	_force(sim, party, "clean_success")
	assert_eq(PlotResults.band_for(sim, party, quest), "hollow", "not a retrieval")
	quest.retrieve = true
	assert_eq(PlotResults.band_for(sim, party, quest), "disrupted")
	party.loot_lost = true
	assert_eq(PlotResults.band_for(sim, party, quest), "hollow", "lost on the way home")


func test_an_empty_condition_means_every_success_disrupts() -> void:
	# RES-4.
	var sim := _sim_with(_condition([], [], ""))
	_to_graves(sim)
	var party := _send(sim)
	_force(sim, party, "triumph")
	assert_eq(PlotResults.band_for(sim, party, sim.quests[GRAVES]), "disrupted")
	_force(sim, party, "costly_success")
	assert_eq(PlotResults.band_for(sim, party, sim.quests[GRAVES]), "costly_disrupted")


# --- Applying it (8.3) ---------------------------------------------------------------


func test_a_bands_flags_tracks_awareness_agents_and_talk_are_applied_once() -> void:
	# RUN-11.
	var sim := _sim_with(func(content: Dictionary) -> void:
		_condition([], [], "").call(content)
		var band: Dictionary = _graves(content)["bands"]["disrupted"]
		band["tracks"] = {"risen_dead": -1}
		band["awareness"] = 4
		band["agent_status"] = {PlotHelpers.villain_in(content)["agents"][0]["id"]: "gone"}
		band["hall_talk"] = [{"who": "A carter at the counter", "text": "They say Hollin's quiet again."}])
	_to_graves(sim)
	var party := _send(sim)
	var world: PlotWorld = sim.plot_world
	var awareness := world.awareness
	var agent := str(world.agents.keys()[0])
	_force(sim, party, "clean_success")
	PlotResults.settle_by_word(sim, party, sim.quests[GRAVES])
	_debrief(sim, party)
	assert_eq(_resolved(sim).size(), 1, "once, though word came before they did")
	assert_true(world.has_flag("hollin_graves_salted"))
	assert_eq(world.awareness, awareness + 4)
	assert_eq(str(world.agents[agent]), "gone")
	assert_eq(str(world.running["beats"]["hollin_graves"]["slips"]["graves"]["band"]), "disrupted")
	assert_eq(world.passing.map(func(line: Dictionary) -> String: return line["who"]), ["A carter at the counter"])
	assert_eq(str(world.quests[GRAVES]["bands"][str(party.id)]), "disrupted")


func test_repelled_goes_back_on_the_board_and_a_later_party_settles_it_again() -> void:
	# PB53.
	var sim := _sim_with(_condition([], [], ""))
	_to_graves(sim)
	var first := _send(sim)
	_force(sim, first, "retreat")
	var result := _debrief(sim, first)
	assert_eq(str(result["report"]["result"]), "back_on_board")
	assert_true(sim.board.has(GRAVES))
	var second := _send(sim)
	_force(sim, second, "clean_success")
	_debrief(sim, second)
	assert_eq(_resolved(sim).map(func(event: Dictionary) -> String: return event["facts"]["band"]),
		["repelled", "disrupted"])
	assert_eq((sim.quests[GRAVES] as Quest).status, Quest.Status.COMPLETED)


func test_any_other_band_closes_the_slip() -> void:
	# PB53: a disaster closes it, where an ordinary quest would go back up.
	var sim := _sim_with(_condition([], [], ""))
	_to_graves(sim)
	var party := _send(sim)
	_force(sim, party, "disaster")
	var result := _debrief(sim, party)
	assert_eq(str(result["report"]["result"]), PlotResults.CLOSED)
	assert_false(sim.board.has(GRAVES))
	assert_eq((sim.quests[GRAVES] as Quest).status, Quest.Status.FAILED)
	assert_true(str(result["report"]["text"]).contains("the client won't be asking us again"),
		"said so: %s" % result["report"]["text"])


func test_word_from_the_client_applies_the_band() -> void:
	var sim := _sim_with(_condition([], [], ""))
	_to_graves(sim)
	var party := _send(sim)
	_force(sim, party, "clean_success")
	party.returns = false
	party.word_day = sim.calendar.day + 1
	sim.end_day()
	assert_true(party.word_paid)
	assert_eq(_resolved(sim).map(func(event: Dictionary) -> String: return event["facts"]["band"]), ["disrupted"])


func test_a_party_marked_dead_settles_as_loud_failure() -> void:
	# PB56.
	var sim := _sim_with(_condition([], [], ""))
	_to_graves(sim)
	var party := _send(sim)
	_force(sim, party, "wipe_out")
	party.returns = false
	party.marked_missing = true
	assert_true(sim.mark_dead(party.id)["ok"])
	assert_eq(_resolved(sim).map(func(event: Dictionary) -> String: return event["facts"]["band"]), ["loud_failure"])
	assert_false(sim.board.has(GRAVES), "the slip is closed")
	assert_eq((sim.quests[GRAVES] as Quest).status, Quest.Status.FAILED)


func test_a_bands_loot_comes_home_and_its_evidence_is_confirmed_on_appraisal() -> void:
	# DEB-5: the sample's disrupted band brings back a ring stone, evidence of
	# binding_stone; a normal piece joins what the party sells.
	var sim := _sim_with(func(content: Dictionary) -> void:
		_condition([], [], "").call(content)
		(_graves(content)["bands"]["disrupted"]["loot"] as Array).append(
			{"id": "grave_rings", "name": "Grave rings", "kind": "normal", "fact": "", "value": 30}),
		{"magic.enabled": true})
	_to_graves(sim)
	var party := _send(sim)
	_force(sim, party, "clean_success")
	_debrief(sim, party)
	assert_has(party.loot, PlotContent.loot_item_id("grave_rings"), "for sale")
	assert_does_not_have(party.loot, PlotContent.loot_item_id("ring_stone"), "held back from sale")
	var stone: Dictionary = {}
	for entry: Dictionary in sim.armoury:
		if str(entry["item"]) == PlotContent.loot_item_id("ring_stone"):
			stone = entry
	assert_false(stone.is_empty(), "the stone is in the stores")
	assert_eq(str(sim.data.item_def(str(stone["item"]))["name"]), "A carved ring stone")
	assert_true(sim.move_item(int(stone["uid"]), "magic_room")["ok"])
	assert_false(CaseNotes.knows(sim, "barrow_rising/binding_stone"))
	assert_true(sim.appraise(int(stone["uid"]))["ok"])
	assert_eq(str((sim.plot_world as PlotWorld).known["barrow_rising/binding_stone"]["confidence"]), "confirmed")


func test_a_tied_adventurer_asks_for_the_job_and_takes_a_bad_band_to_heart() -> void:
	# 8.6, PB68.
	var sim := _sim_with(func(content: Dictionary) -> void:
		_condition([], [], "").call(content)
		_graves(content)["client"] = "abbot_simeon")
	_to_graves(sim)
	var tied: Adventurer = sim.adventurers[0]
	(sim.town["abbot_simeon"] as Townsperson).ties.append({"to": tied.id, "kind": "kin", "words": "", "called": ""})
	assert_true(H.post_and_pin(sim, GRAVES, "D", 1)["ok"])
	assert_eq(DeskVisits.wanted_quest(sim, tied), GRAVES)
	var party := _send(sim, 1, func(a: Adventurer) -> bool: return a != tied)
	_force(sim, party, "disaster")
	var morale := tied.morale
	_debrief(sim, party)
	assert_eq(tied.morale, clampi(morale + sim.tuning.get_int("plots.tie_morale"), 0, 100))


func test_a_good_band_leaves_a_ties_morale_alone() -> void:
	var sim := _sim_with(func(content: Dictionary) -> void:
		_condition([], [], "").call(content)
		_graves(content)["client"] = "abbot_simeon")
	_to_graves(sim)
	var tied: Adventurer = sim.adventurers[0]
	(sim.town["abbot_simeon"] as Townsperson).ties.append({"to": tied.id, "kind": "kin", "words": "", "called": ""})
	var party := _send(sim, 1, func(a: Adventurer) -> bool: return a != tied)
	_force(sim, party, "clean_success")
	PlotHelpers.play_to(sim, party.return_day)
	var morale := tied.morale
	assert_true(sim.debrief(party.id)["ok"])
	assert_eq(tied.morale, morale)


func test_a_plot_quest_waiting_for_its_debrief_is_saved_and_loaded() -> void:
	# TST-4: a plot quest back and waiting for its debrief.
	var sim := _sim_with(_condition(["from_below"], [], ""))
	_to_graves(sim)
	CaseNotes.learn(sim, FROM_BELOW, CaseNotes.NOTICED, "someone", "reported")
	var party := _send(sim)
	_force(sim, party, "clean_success")
	PlotHelpers.play_to(sim, party.return_day)
	var loaded := Simulation.from_save(sim.data, sim.snapshot())
	var back := loaded.find_party(party.id)
	assert_eq(back.state, Party.State.WAITING_DEBRIEF)
	assert_eq((loaded.plot_world as PlotWorld).quests, (sim.plot_world as PlotWorld).quests)
	assert_true(loaded.debrief(party.id)["ok"])
	assert_eq(str((loaded.plot_world as PlotWorld).quests[GRAVES]["bands"][str(party.id)]), "disrupted")
