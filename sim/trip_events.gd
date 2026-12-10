class_name TripEvents
extends RefCounted
## What happened on the road, and the return, written to the Journal for a
## party being debriefed: who would not turn back, who went on into a hazard
## they had seen and who held back, whom a talent spared, who was hurt, who
## died, who met a hidden hazard they dread, and the return itself. Built
## only from what the simulation already decided.


## Writes the trip's events. returned holds the facts of the return.
static func write(sim: Simulation, party: Party, quest: Quest, returned: Dictionary) -> void:
	var survivors := party.survivor_ids()
	# One quest can only move a pair's feelings so far (relations.quest_cap).
	sim.relations.set_cap("party:%d" % party.id, party.talents.get("warm_up", {}))
	var went_badly := not bool(returned.get("completed", false)) \
		or party.member_ids.any(func(id: String) -> bool: return party.fates[id] != Outcome.FATE_NONE)
	# Whom the party blames for its hurts and deaths: whoever would not turn
	# back, when it went badly. A soft fact, so gossip can move it.
	var blame := {}
	if not party.pressed_on_by.is_empty():
		var pressing := {party.pressed_on_by: "pressed_on"}
		for member_id: String in party.member_ids:
			if member_id != party.pressed_on_by:
				pressing[member_id] = "member"
		sim._write_event("pressed_on", 3, pressing, {"went_badly": went_badly}, survivors, quest.id)
		if went_badly:
			blame = {"blame": party.pressed_on_by}
	blame = _pushed_on(sim, party, quest, survivors, returned, blame)
	for save: Dictionary in party.spared:
		sim._write_event("took_the_blow", 4 if bool(save["life"]) else 3,
			{str(save["holder"]): "shielded", str(save["spared"]): "spared"}, {"life": bool(save["life"])},
			survivors, quest.id, false)
	for member_id: String in party.member_ids:
		var fate: String = party.fates[member_id]
		if fate != Outcome.FATE_HURT and fate != Outcome.FATE_BADLY_HURT:
			continue
		var badly := fate == Outcome.FATE_BADLY_HURT
		var hurt_people := {member_id: "hurt"}
		for other_id: String in survivors:
			if other_id != member_id:
				hurt_people[other_id] = "saw"
		var hurt_facts := {"condition": Adventurer.CONDITION_NAMES[Adventurer.Condition.BADLY_HURT if badly else Adventurer.Condition.HURT]}
		hurt_facts.merge(blame)
		sim._write_event("hurt", 3 if badly else 2, hurt_people, hurt_facts, survivors, quest.id)
	for member_id: String in party.member_ids:
		if party.fates[member_id] != Outcome.FATE_DEAD:
			continue
		var died_people := {member_id: "died"}
		for other_id: String in survivors:
			died_people[other_id] = "saw"
		var hall := sim._in_hall(died_people)
		for adventurer_id: String in hall:
			died_people[adventurer_id] = "in_hall"
		sim._write_event("died", 5, died_people, blame.duplicate(), survivors + hall, quest.id)
	Grief.on_deaths(sim, party.member_ids.filter(func(id: String) -> bool: return party.fates[id] == Outcome.FATE_DEAD))
	for member_id: String in survivors:
		var adventurer := sim.find_adventurer(member_id)
		for tag: String in adventurer.dreads:
			if quest.hidden_hazards.has(tag):
				sim._write_event("found_dread", 3, {member_id: "faced"}, {"tag": tag}, survivors, quest.id, false)
				break
	var people := {}
	for member_id: String in survivors:
		people[member_id] = "member"
	people[EventLog.CLERK] = "debriefed"
	# A job that fell through leaves the client's view of the guild as it was
	# (plot P3 brief, 7.6).
	if not PlotDesk.fell_through(party):
		Clients.join(sim, people, quest.id)
	var tier_id := str(party.tier.get("id", ""))
	var size_path := "memory.quest_size_by_tier." + tier_id
	var facts := returned.duplicate(true)
	facts.merge({
		"tier": tier_id,
		"tier_name": party.outcome_name(),
		"posted_rank": sim.data.rank_letter(quest.player_rating) if quest.player_rating > 0 else "",
		"true_rank": sim.data.rank_letter(quest.true_rank),
		"tags": quest.visible_tags.duplicate(),
		"hidden": quest.hidden_hazards.duplicate(),
	}, true)
	if bool(sim.tuning.value("gossip.enabled")):
		facts.merge({"losses": _losses(party, quest)})
	sim._write_event("quest_returned", sim.tuning.get_int(size_path) if sim.tuning.has(size_path) else 2, people, facts,
		survivors, quest.id)
	sim.relations.clear_cap()


## Who went on into a hazard they had seen and could not cover, who followed
## and who held back (TMP-5), when anyone went on. It went badly when the job
## was not done or someone who went on came home hurt, or did not come home.
## Returns the blame for the trip's hurts and deaths: the one who led, when it
## went badly and nobody pressed on at the work.
static func _pushed_on(sim: Simulation, party: Party, quest: Quest, survivors: Array[String], returned: Dictionary,
		blame: Dictionary) -> Dictionary:
	var happened := Hazards.what_happened(party.layers)
	if happened.is_empty() or str(happened["choice"]) == Hazards.TURNED_BACK:
		return blame
	var led := str(happened["led"])
	var people := {led: "led"}
	var went_badly := not bool(returned.get("completed", false))
	for member_id: Variant in happened["pushed_by"]:
		if str(member_id) != led:
			people[str(member_id)] = "followed"
		went_badly = went_badly or party.fates.get(str(member_id), Outcome.FATE_NONE) != Outcome.FATE_NONE
	for member_id: Variant in happened["held_back"]:
		people[str(member_id)] = "held_back"
	sim._write_event("pushed_on", 3, people, {"went_badly": went_badly}, survivors, quest.id)
	if went_badly and blame.is_empty():
		return {"blame": led}
	return blame


## Whether the job cost a life, for the clerk's name (Reputation): "none",
## "deaths", or "deaths_underrated" when the clerk had posted it below its
## true rank. Hidden: the clerk is not told the true rank with it. Written
## with gossip on, which reputation rides on.
static func _losses(party: Party, quest: Quest) -> String:
	if not party.member_ids.any(func(id: String) -> bool: return party.fates[id] == Outcome.FATE_DEAD):
		return "none"
	return "deaths_underrated" if quest.player_rating > 0 and quest.player_rating < quest.true_rank else "deaths"
