class_name KinVisits
extends RefCounted
## The family at the desk after a death (town-build-brief section 12). With
## town.kin_visits, when the clerk learns of a death (deaths_seen: at the
## debrief, on marking a party dead, when a search confirms the lost, or a
## death in town), a living townsperson in town tied to the dead as kin or
## spouse, or failing that as a friend, comes to the desk the next morning.
## With none, nobody comes.
##
## At the desk (KinTalk, data/dialog/kin.json) the clerk tells it plainly,
## softens it, or tells it plainly and pays town.kin_payment for the burying
## (offered only while the desk can afford it). Left unanswered all day,
## they go home, and that is an answer too ("ignored"). Each writes
## kin_visit. Except when ignored, that is how they learn of the death:
## a belief from the clerk and a heard memory, in the clerk's version, so
## what the clerk says is what they first believe. Softened, the version
## leaves out the blame; where the clerk's version named someone, that is a
## lie ("lie"), with the truth beside it, and hearing it as it was (from
## someone who was there, or already) catches the clerk out
## (Gossip.lie_undone).
##
## Simulation.kin_visits: dead id -> {"visitor": the townsperson's id,
## "seen": the day the clerk learned of the death, "at_desk": whether they
## have come, "answer": "" until answered}. A visit ends when answered or
## sent home.

## How the clerk can answer, and the answer when nobody does.
const ANSWERS: Array[String] = ["plain", "soften", "pay", "ignored"]
## The ties that bring someone, in order: kin or a spouse first, else a friend.
const TIES: Array[Array] = [["kin", "spouse"], ["friend"]]
## The death's soft fact that softening leaves out.
const BLAME := "blame"
## How they speak of the dead when their tie has no words.
const TIE_WORDS := {"kin": "my kin", "spouse": "my spouse", "friend": "my friend"}


static func on(tuning: Tuning) -> bool:
	return bool(tuning.value("town.kin_visits"))


## The clerk has learned of a death: noted in deaths_seen, and with visits
## on, whoever will come about it the next morning is found (visitor_for).
static func death_seen(sim: Simulation, dead: Adventurer) -> void:
	sim.deaths_seen.append({"day": sim.calendar.day, "id": dead.id})
	if not on(sim.tuning) or sim.kin_visits.has(dead.id):
		return
	var visitor := visitor_for(sim, dead.id)
	if visitor != null:
		sim.kin_visits[dead.id] = {"visitor": visitor.id, "seen": sim.calendar.day, "at_desk": false, "answer": ""}


## Who would come to the desk about this death: a living townsperson in town
## tied to them as kin or spouse, else as a friend, the first by id. null
## when nobody.
static func visitor_for(sim: Simulation, dead_id: String) -> Townsperson:
	var ids := sim.town.keys()
	ids.sort()
	for kinds: Array in TIES:
		for id: Variant in ids:
			var person: Townsperson = sim.town[id]
			if person.alive and person.reach == "town" and not tie_to(person, dead_id, kinds).is_empty():
				return person
	return null


## Their tie to this person, of one of these kinds, or {}.
static func tie_to(person: Townsperson, to: String, kinds: Array) -> Dictionary:
	for tie: Dictionary in person.ties:
		if str(tie.get("to", "")) == to and kinds.has(str(tie.get("kind", ""))):
			return tie
	return {}


## Each morning (DeskVisits.open_desk), anyone come about a death the clerk
## learned of before today walks in and waits at the desk. Someone who has
## died since does not come.
static func receive(sim: Simulation) -> void:
	var ids := sim.kin_visits.keys()
	ids.sort()
	for id: Variant in ids:
		var visit: Dictionary = sim.kin_visits[id]
		if bool(visit["at_desk"]) or int(visit["seen"]) >= sim.calendar.day:
			continue
		var visitor: Townsperson = sim.town.get(str(visit["visitor"]))
		var dead := sim.find_adventurer(str(id))
		if visitor == null or not visitor.alive or dead == null:
			sim.kin_visits.erase(id)
			continue
		visit["at_desk"] = true
		var key := Simulation.kin_key(str(id))
		var talk := Conversation.new(sim.data.dialogs["kin"], key, "%d|%s" % [sim.rng_seed, key])
		sim.conversations[key] = talk
		talk.start(sim._context_for(key))
		sim._log("%s came to the desk about %s." % [visitor.name, dead.name])


## The context for a visit at the desk, or null if it is over.
static func context(sim: Simulation, dead_id: String, conversation: Conversation) -> Object:
	var visit: Dictionary = sim.kin_visits.get(dead_id, {})
	if visit.is_empty() or not bool(visit["at_desk"]):
		return null
	var visitor: Townsperson = sim.town.get(str(visit["visitor"]))
	var dead := sim.find_adventurer(dead_id)
	if visitor == null or dead == null:
		return null
	var event := death_event(sim, dead_id)
	var version := clerk_version(sim, event)
	var blamed := str(version.get(BLAME, ""))
	var blamed_person := People.find(sim, blamed) if not blamed.is_empty() else null
	return KinTalk.new(visit, conversation, visitor.name, dead.name, tie_words(visitor, dead_id),
		telling(sim, dead, event, version), blamed_person.name if blamed_person != null and blamed != dead_id else "",
		sim.money.can_afford(sim.tuning.get_int("town.kin_payment")))


## How the visitor speaks of the dead: their tie's words, as their own
## ("his daughter" is "my daughter"), or the kind's (TIE_WORDS).
static func tie_words(visitor: Townsperson, dead_id: String) -> String:
	var tie := tie_to(visitor, dead_id, TIES[0] + TIES[1])
	var words := str(tie.get("words", ""))
	for owner: String in ["his ", "her ", "their "]:
		if words.begins_with(owner):
			return "my " + words.trim_prefix(owner)
	return words if not words.is_empty() else str(TIE_WORDS.get(str(tie.get("kind", "")), "my friend"))


## The event the clerk tells them of: the newest died or marked_dead that
## the dead played that part in, or {}.
static func death_event(sim: Simulation, dead_id: String) -> Dictionary:
	var found := {}
	for type: String in ["died", "marked_dead"]:
		for event: Dictionary in sim.events.with(dead_id, type):
			if str((event["people"] as Dictionary).get(dead_id, "")) == type and int(event["id"]) > int(found.get("id", 0)):
				found = event
	return found


## The facts of the event as the clerk has them (Gossip.clerk_changes on the truth).
static func clerk_version(sim: Simulation, event: Dictionary) -> Dictionary:
	if event.is_empty():
		return {}
	return (event["facts"] as Dictionary).merged(Gossip.clerk_changes(sim, event), true)


## What the clerk says, telling it plainly: how they died, and who would not
## turn back, if the clerk's version names anyone.
static func telling(sim: Simulation, dead: Adventurer, event: Dictionary, version: Dictionary) -> String:
	var quest: Quest = sim.quests.get(str(event.get("quest", "")))
	var title := quest.title if quest != null else "a job"
	var out := "%s is dead." % dead.name
	if str(event.get("type", "")) == "marked_dead":
		out = "%s's party never came back from \"%s\", and we have marked them dead." % [dead.name, title]
	elif not event.is_empty():
		match str(version.get("where", "")):
			"town":
				out = "%s died here in town." % dead.name
			"infirmary":
				out = "%s died in the infirmary." % dead.name
			"exam":
				out = "%s died sitting an exam." % dead.name
			_:
				out = "%s died on \"%s\"." % [dead.name, title]
	var blamed := People.find(sim, str(version.get(BLAME, "")))
	if blamed != null:
		out += " %s would not turn back." % blamed.name
	return out


## After anything said at the desk: once the talk is over, the visit is
## settled by the answer given.
static func settle(sim: Simulation, dead_id: String) -> void:
	var visit: Dictionary = sim.kin_visits.get(dead_id, {})
	var talk: Conversation = sim.conversations.get(Simulation.kin_key(dead_id))
	if visit.is_empty() or talk == null or not talk.ended:
		return
	finish(sim, dead_id, str(visit["answer"]))


## At the day's end (DeskVisits.close_desk), anyone still waiting goes home
## unanswered.
static func send_home(sim: Simulation) -> void:
	var ids := sim.kin_visits.keys()
	ids.sort()
	for id: Variant in ids:
		if not bool((sim.kin_visits[id] as Dictionary)["at_desk"]):
			continue
		var talk: Conversation = sim.conversations.get(Simulation.kin_key(str(id)))
		if talk != null and not talk.ended:
			talk.finish("ignored")
		finish(sim, str(id), "ignored")


## The visit ends with this answer: pay for the burying, write kin_visit,
## and, unless ignored, they learn of the death from the clerk (hear).
static func finish(sim: Simulation, dead_id: String, answer: String) -> void:
	var visit: Dictionary = sim.kin_visits[dead_id]
	sim.kin_visits.erase(dead_id)
	var visitor: Townsperson = sim.town.get(str(visit["visitor"]))
	var dead := sim.find_adventurer(dead_id)
	if visitor == null or dead == null or not ANSWERS.has(answer):
		return
	var cost := sim.tuning.get_int("town.kin_payment")
	if answer == "pay" and not sim.money.can_afford(cost):
		answer = "plain"
	sim._write_event("kin_visit", 3, {visitor.id: "kin", EventLog.CLERK: "received"}, {"dead": dead_id, "answer": answer})
	match answer:
		"ignored":
			sim._carried_log.append("%s waited all day to hear about %s, and went home without a word." % [visitor.name, dead.name])
			return
		"pay":
			sim.money.spend(cost)
			sim._current_week().spending += cost
			sim._log("Told %s plainly of %s's death, and the desk paid %d copper for the burying." % [visitor.name, dead.name, cost])
		"soften":
			sim._log("Told %s of %s's death, gently." % [visitor.name, dead.name])
		_:
			sim._log("Told %s plainly of %s's death." % [visitor.name, dead.name])
	var event := death_event(sim, dead_id)
	if not event.is_empty():
		hear(sim, visitor, event, answer == "soften", "%d|kin_caught:%s" % [sim.rng_seed, dead_id])


## They learn of the death from the clerk, in the clerk's version
## (Gossip.told_at_desk). Softened, the blame is left out: a lie where the
## clerk's version named someone, which they catch at once if what they
## already believed named whom the truth names (Gossip.lie_undone).
static func hear(sim: Simulation, visitor: Townsperson, event: Dictionary, soften: bool, seed_text: String) -> void:
	var changes := Gossip.clerk_changes(sim, event)
	var how := "told"
	var facts: Dictionary = event["facts"]
	if soften and not str(changes.get(BLAME, facts.get(BLAME, ""))).is_empty():
		how = "lie"
		changes[BLAME] = ""
		if str(facts.get(BLAME, "")).is_empty():
			changes.erase(BLAME)
	var before := sim.beliefs.latest(visitor.id, int(event["id"]))
	if not Gossip.told_at_desk(sim, visitor, event, changes, how) or how != "lie" or before.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_text.hash()
	Gossip.lie_undone(sim, visitor, event, changes, before["changes"], rng)


## With visits on, the view gains "kin": rows(). With them off it has no
## such list, so every view is as it was.
static func into_view(sim: Simulation, view: Dictionary) -> void:
	if on(sim.tuning):
		view["kin"] = rows(sim)


## The visits at the desk, for the screen: {"id": the dead's id, "visitor":
## the visitor's id, "name": theirs, "about": the dead's name, "tie": how the
## visitor speaks of them}.
static func rows(sim: Simulation) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var ids := sim.kin_visits.keys()
	ids.sort()
	for id: Variant in ids:
		var visit: Dictionary = sim.kin_visits[id]
		var visitor: Townsperson = sim.town.get(str(visit["visitor"]))
		var dead := sim.find_adventurer(str(id))
		if bool(visit["at_desk"]) and visitor != null and dead != null:
			out.append({"id": str(id), "visitor": visitor.id, "name": visitor.name, "about": dead.name,
				"tie": tie_words(visitor, str(id))})
	return out
