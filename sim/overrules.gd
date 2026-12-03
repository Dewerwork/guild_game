class_name Overrules
extends RefCounted
## Signing someone fit over the infirmary's advice, as it plays out on a job
## (INF-19): who set out under the clerk's signature, and what came of it at
## the debrief.


## Who set out under the clerk's signature, and who Sister Thole had cleared:
## kept on the party for the debrief. A signature ends when they leave town.
static func note_clearances(_sim: Simulation, party: Party, members: Array[Adventurer]) -> void:
	for adventurer: Adventurer in members:
		if adventurer.held and adventurer.signed_fit:
			party.overruled_ids.append(adventurer.id)
			var taken := 0.0
			for cond: Dictionary in adventurer.conditions:
				taken += Conditions.fit_of(cond)
			party.overrule_fit[adventurer.id] = taken
		if adventurer.cleared_by_staff:
			party.cleared_ids.append(adventurer.id)
		adventurer.signed_fit = false
		adventurer.cleared_by_staff = false


## After a quest someone went on under the clerk's signature (INF-19): if it
## failed, they take it hard, so do the rest if what they carried cost the
## party 5 or more, their condition gets worse, and Sister Thole loses faith.
## If it went well, the ambitious take it as trust. With gossip on, a failure
## is written as overrule_went_badly for each of them, alive or dead, seen by
## the rest of the party, for the clerk's name (Reputation).
static func settle(sim: Simulation, party: Party, outcome: Dictionary) -> void:
	if party.overruled_ids.is_empty():
		return
	var nurse := sim._infirmary_keeper()
	if outcome["result"] == "completed":
		sim._tell(nurse, "signed_fit_over_advice", {"went_well": true})
		for member_id: String in party.overruled_ids:
			var adventurer := sim.find_adventurer(member_id)
			if adventurer.alive and adventurer.temperament("ambition", sim.tuning) >= 60:
				sim._react(adventurer, "overrule_trusted")
		return
	var costly := false
	for member_id: String in party.overruled_ids:
		if float(party.overrule_fit.get(member_id, 0.0)) <= -5.0:
			costly = true
	for member_id: String in party.survivor_ids():
		var adventurer := sim.find_adventurer(member_id)
		if party.overruled_ids.has(member_id):
			sim._react(adventurer, "overrule_failed")
			worsen_one(sim, adventurer)
		elif costly:
			sim._react(adventurer, "overrule_failed_party")
	sim._tell(nurse, "signed_fit_over_advice", {"went_well": false})
	if not bool(sim.tuning.value("gossip.enabled")):
		return
	var survivors := party.survivor_ids()
	for member_id: String in party.overruled_ids:
		sim._write_event("overrule_went_badly", 3, {member_id: "signed_fit", EventLog.CLERK: "signed_them_fit"}, {},
			survivors.filter(func(id: String) -> bool: return id != member_id), party.quest_id)


## The worst known condition that heals gets worse by a step: into what it
## becomes untreated, or reopened if it has nothing worse to become.
static func worsen_one(sim: Simulation, adventurer: Adventurer) -> void:
	var worst: Dictionary = {}
	for cond: Dictionary in adventurer.conditions:
		if sim.knowledge.knows_condition(cond) and Conditions.heals(cond) and (worst.is_empty() or int(cond["severity"]) > int(worst["severity"])):
			worst = cond
	if worst.is_empty():
		return
	var was := Conditions.label(worst).to_lower()
	var was_words := sim._condition_words(worst)
	var untreated: Variant = sim.data.condition_def(str(worst["id"])).get("untreated")
	var reopened := false
	if untreated is Dictionary and str(untreated["becomes"]) != str(worst["id"]):
		Conditions.become(worst, sim.data.condition_def(str(untreated["becomes"])), sim.calendar.day)
		sim.knowledge.name_condition(worst, true)
	else:
		var def := sim.data.condition_def(str(worst["id"]))
		var days: Variant = def.get("heal_days")
		worst["heal_left"] = int(worst["heal_left"]) + (int(days) if days != null else 3)
		reopened = true
	Conditions.reveal(worst, sim.knowledge)
	sim._write_worsened(adventurer, worst, was_words, "trip", reopened)
	sim._log("%s's %s is worse for the trip: %s." % [adventurer.name, was, Conditions.label(worst).to_lower()])
