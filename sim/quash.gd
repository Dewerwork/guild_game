class_name Quash
extends RefCounted
## The clerk tries to stop a rumour someone holds (design 2.4), in a chat in
## the hall: deny it, correct it from the file, or ask them to drop it. Each
## works on the one person, or fails, by its own rule, and returns
## {"worked": bool, "line": what they say to it}.
##
## A quashed belief is never deleted: the person's rows about it are marked
## (Beliefs.MARKS). "dropped" stops them passing it on; "disbelieved" stops
## that and its pull on them too. The telling step leaves out anything
## marked either way (Beliefs.is_quashed).
##
## Offered only for rumours the clerk knows they hold
## (ClerkKnowledge.rumours_held_by), and correct only where the clerk's file
## says otherwise (ClerkKnowledge.record_against).


## Deny it: works when their trust in the clerk is at least
## gossip.deny_trust_at, less gossip.deny_per_source for each other person
## they heard it from. If it fails nothing changes, but every failure after
## the first costs gossip.deny_failed_trust.
static func deny(talk: HallTalk, event_id: int, approach: String) -> Dictionary:
	var sim := talk.sim
	var person := talk.adventurer
	var sources := {}
	for row: Dictionary in sim.beliefs.about(event_id):
		if row["knower"] == person.id and row["from"] != EventLog.CLERK:
			sources[str(row["from"])] = true
	var needed := sim.tuning.get_int("gossip.deny_trust_at") + sim.tuning.get_int("gossip.deny_per_source") * maxi(0, sources.size() - 1)
	var worked := person.trust >= needed
	if worked:
		disbelieve(sim, person, event_id)
	else:
		var failed := int(sim.beliefs.latest(person.id, event_id).get("denied_failed", 0)) + 1
		sim.beliefs.mark(person.id, event_id, "denied_failed", failed)
		if failed > 1:
			person.shift({"trust": -sim.tuning.get_int("gossip.deny_failed_trust")})
	return {"worked": worked, "line": talk.gossip_line("quash.deny", approach, event_id, {"worked": worked})}


## Correct it from the file: offered only where the clerk's file says
## otherwise, and then it works. Their belief is replaced by the file's
## version, from the clerk, which they pass on in its place; something that
## never happened, they stop believing.
static func correct(talk: HallTalk, event_id: int, approach: String) -> Dictionary:
	var sim := talk.sim
	var person := talk.adventurer
	if Beliefs.is_unreal(event_id):
		disbelieve(sim, person, event_id)
	else:
		var event := sim.events.find(event_id)
		_let_go(person, event_id)
		sim.beliefs.correct(person.id, event, sim.calendar.day, {}, {})
		Memory.form(person, Gossip.believed(sim, person.id, event), EventLog.HEARD_PART, sim.calendar.day,
			sim.data.appraisal, sim.tuning, Gossip.closeness(sim, person, event))
	return {"worked": true, "line": talk.gossip_line("quash.correct", approach, event_id, {"worked": true})}


## Ask them to drop it: works when their liking of the clerk is at least
## gossip.drop_liking_at and they are not undisciplined. They keep believing
## it and stop passing it on. If it fails, they pass it on once more, saying
## the clerk did not want it said (Gossip).
static func drop(talk: HallTalk, event_id: int, approach: String) -> Dictionary:
	var sim := talk.sim
	var person := talk.adventurer
	var worked := person.liking >= sim.tuning.get_int("gossip.drop_liking_at") \
		and person.temperament("discipline", sim.tuning) >= sim.tuning.get_int("temperament.undisciplined_at")
	sim.beliefs.mark(person.id, event_id, "dropped" if worked else "urged", sim.calendar.day)
	return {"worked": worked, "line": talk.gossip_line("quash.drop", approach, event_id, {"worked": worked})}


## They no longer believe it: their rows are marked, and their heard memory
## of it no longer pulls on them or holds (its strength and floor go to 0).
static func disbelieve(sim: Simulation, person: Adventurer, event_id: int) -> void:
	sim.beliefs.mark(person.id, event_id, "disbelieved", sim.calendar.day)
	_let_go(person, event_id)


static func _let_go(person: Adventurer, event_id: int) -> void:
	for memory: Dictionary in person.memories:
		if int(memory["event"]) == event_id and Gossip.is_heard(memory):
			memory["strength"] = 0
			memory["floor"] = 0
