class_name DebugView
extends RefCounted
## The hidden values, for the F3 overlay and tests: what each person, party,
## quest, tradesperson and member of staff truly is, and the workings the
## screen never shows. Only the F3 overlay and tests read it
## (Simulation.debug_view).


static func of(sim: Simulation) -> Dictionary:
	var adventurer_rows: Array[Dictionary] = []
	for adventurer: Adventurer in sim.adventurers:
		if adventurer.arrives_day > sim.calendar.day:
			continue
		adventurer_rows.append({
			"id": adventurer.id,
			"name": adventurer.name,
			"true_rank": sim.data.rank_letter(adventurer.true_rank),
			"claimed_rank": sim.data.rank_letter(adventurer.claimed_rank),
			"class": adventurer.adventurer_class,
			"class_best": adventurer.class_best,
			"skills": adventurer.skills.duplicate(),
			"loyalty": adventurer.loyalty,
			"morale": adventurer.morale,
			"earned": adventurer.earned,
			"funds": adventurer.funds.duplicate(),
			"xp": adventurer.xp,
			"potential": sim.data.rank_letter(adventurer.potential),
			# Where they stop while misfiled (quest resolution Q8).
			"ceiling": sim.data.rank_letter(Growth.ceiling(adventurer, sim.data)),
			"attributes": adventurer.attributes.duplicate(),
			"kit_fit": adventurer.kit_fit(),
			"alive": adventurer.alive,
			"on_roster": adventurer.on_roster,
			"condition": adventurer.condition_name(),
			"heal_days_left": adventurer.heal_days_left,
			"conditions": conditions(sim, adventurer),
			"fatigue": adventurer.fatigue,
			"coin": adventurer.coin,
			"held": adventurer.held,
			"clear_day": sim._clearance_estimate(adventurer),
			"signed_fit": adventurer.signed_fit,
			"in_bed": adventurer.in_bed,
			"place": ["in town", "away", "waiting for debrief", "applying", "left"][adventurer.place],
			"patience": (sim.conversations[sim.sign_up_key(adventurer.id)] as Conversation).patience
				if sim.applicants.has(adventurer.id) else -1,
			"trust": adventurer.trust,
			"liking": adventurer.liking,
			"clerk_view": Reputation.worked_out(adventurer, sim.calendar.day, sim.tuning.get_int("reputation.cap")),
			"resting_point": Memory.resting_point(adventurer, sim.calendar.day, sim.tuning),
			"memories": memory_rows(sim, adventurer),
			"patience_left": adventurer.patience_left,
			"patience_allowance": sim.patience_allowance(adventurer),
			"relations": adventurer.relations.duplicate(true),
			"grieving_days": Grief.days_left(adventurer, sim.calendar.day),
			"grieving_for": adventurer.grieving_for if Grief.is_grieving(adventurer, sim.calendar.day) else "",
			"retired": adventurer.retired,
		})
	var party_rows: Array[Dictionary] = []
	for party: Party in sim.parties:
		if party.state == Party.State.DEBRIEFED:
			continue
		party_rows.append({
			"id": party.id,
			"quest_title": sim._quest_title(party),
			"fit": party.fit.duplicate(true),
			"roll": party.roll,
			"margin": party.margin,
			"tier": party.outcome_name(),
			"layers": Journeys.layer_lines(party),
			"returns": party.returns,
			"return_day": party.return_day,
			"expected_return_day": party.expected_return_day,
			"waiting_debrief": party.state == Party.State.WAITING_DEBRIEF,
			"marked_dead": party.marked_dead,
			"fates": party.fates.duplicate(true),
			"kind": party.kind,
			"kit": party.kit.duplicate(),
			"finding": party.finding.duplicate(true),
			"rescued_ids": party.rescued_ids.duplicate(),
		})
	var quest_rows: Array[Dictionary] = []
	for quest_id: String in sim.intake + sim.board + sim.desk_slips:
		var quest: Quest = sim.quests[quest_id]
		var hazard_labels: Array[String] = []
		for hazard: String in quest.hidden_hazards:
			hazard_labels.append(sim.data.tag_label(hazard))
		quest_rows.append({
			"id": quest.id,
			"title": quest.title,
			"claimed_rank": sim.data.rank_letter(quest.claimed_rank),
			"true_rank": sim.data.rank_letter(quest.true_rank),
			"hidden_hazards": hazard_labels,
			"in_tray": sim.intake.has(quest_id),
			"party_size": quest.party_size,
			"client": sim._client_debug(quest),
		})
	var trader_rows: Array[Dictionary] = []
	for trader: Market.Trader in sim.traders:
		trader_rows.append({"name": trader.name, "standing": trader.standing, "visiting": trader.visiting})
	var staff_rows: Array[Dictionary] = []
	for member: Staff in sim.staff.values():
		var row := member.snapshot()
		row["name"] = member.name
		staff_rows.append(row)
	# Haggles under way, with what the screen never shows.
	var bargain_rows: Array[Dictionary] = []
	for party: Party in sim.parties:
		if party.bargain != null and party.bargain.is_open():
			bargain_rows.append(_bargain("Loot from \"%s\"" % sim._quest_title(party), party.bargain, party.loot_wear))
	for trader: Market.Trader in sim.traders:
		if trader.bargain != null and trader.bargain.is_open():
			bargain_rows.append(_bargain(trader.name, trader.bargain, []))
	return {"seed": sim.rng_seed, "adventurers": adventurer_rows, "parties": party_rows, "quests": quest_rows,
		"traders": trader_rows, "staff": staff_rows, "beds": sim.beds.duplicate(), "inquiry_record": sim.inquiry_record.duplicate(true),
		"hidden_at_debrief": sim.hidden_at_debrief, "deaths_in_town": sim.deaths_in_town, "grieved_in_town": sim.grieved_in_town,
		"bed_nights": sim.bed_nights,
		"runs": sim.runs.map(func(run: TestRun) -> Dictionary: return run.snapshot()), "visits": sim.visits.duplicate(true), "petitions": sim.petitions.duplicate(),
		"seniority": _seniority(sim), "talk_trace": sim.talk_traces.duplicate(true),
		"draft_lines": sim.line_bank.draft_count(), "bargains": bargain_rows,
		"pairs": sim.relations.pairs.duplicate(true), "hall_exchanges": sim.hall_exchanges.duplicate(true),
		"wards": {"state": sim.ward_state, "warden_purse": sim.warden_purse, "share": sim.ward_share, "accident_percent": sim._accident_percent(),
			"enabled": bool(sim.tuning.value("magic.enabled"))},
		"plot": Plots.debug(sim)}


static func _seniority(sim: Simulation) -> Dictionary:
	var out := {}
	for adventurer: Adventurer in sim.adventurers:
		if adventurer.on_roster and adventurer.alive:
			out[adventurer.id] = sim.seniority(adventurer)
	return out


## Every condition, known or not, for F3 and tests.
static func conditions(sim: Simulation, adventurer: Adventurer) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for cond: Dictionary in adventurer.conditions:
		out.append({
			"uid": cond["uid"], "id": cond["id"], "name": cond["name"], "place": cond["place"],
			"severity": cond["severity"], "heal_left": cond["heal_left"], "aware": cond["aware"],
			"hidden": cond["hidden"], "known": sim.knowledge.knows_condition(cond), "treated": (cond["treated"] as Array).duplicate(),
		})
	return out


static func _bargain(label: String, bargain: Bargain, wear: Array[String]) -> Dictionary:
	return {"label": label, "terms": bargain.terms, "limit": bargain.limit, "temper": bargain.temper,
		"temper_start": bargain.temper_start, "strength": bargain.strength, "wear": wear.duplicate()}


## Each of their memories as it sits with them today, newest first.
static func memory_rows(sim: Simulation, adventurer: Adventurer) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i: int in range(adventurer.memories.size() - 1, -1, -1):
		var memory: Dictionary = adventurer.memories[i]
		var event := Gossip.event_of(sim, int(memory["event"]))
		out.append({
			"event": int(memory["event"]),
			"type": str(event.get("type", "")),
			"day": int(event.get("day", 0)),
			"part": str(memory["part"]),
			"via": str(memory["via"]),
			"valence": int(memory["valence"]),
			"strength": int(memory["strength"]),
			"effective": snappedf(Memory.effective(memory, sim.calendar.day), 0.1),
			"faded": Memory.is_faded(memory, sim.calendar.day, sim.tuning),
			"floor": int(memory["floor"]),
			"half_life": int(memory["half_life"]),
			"told_clerk": sim.knowledge.told_by(adventurer.id).has(int(memory["event"])),
		})
	return out
