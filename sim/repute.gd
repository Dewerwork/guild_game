class_name Repute
extends RefCounted
## The guild's repute (town design 8, town-build-brief 13.1): each
## townsperson's view of the guild, a total over what they remember that the
## guild had a hand in, built as a person's view of the clerk is
## (Reputation). Begun with the clients (pull request 3); the town's figure
## and what it does come with pull request 8.
##
## An event type may have a "repute" entry on its record: the part it
## happened to ("part"), and how it counts for them ("own") and for anyone
## else who knows of it ("others"), by its facts (EventLog.repute_of). A
## townsperson's view sums the entries over the events they remember, each
## scaled by how strongly the memory sits with them now over how strongly it
## did when formed, so it fades with the memory, and news of someone they
## hardly know by the share closeness left of it, as Reputation does. Each
## event counts once, by the memory of it that counts most. The total is capped at repute.cap
## either way.
##
## In code it is the guild's repute, neither standing (a tradesperson's, in
## Market) nor regard (an adventurer's, for a member of staff). The view is
## never a number on the screen (Visibility.HIDDEN): the clerk hears it in
## how a client greets them at the desk (Clients).


## Notes a memory just formed (Memory.form): one of something the guild had
## a hand in joins a townsperson's guild_memories.
static func on_formed(person: Person, memory: Dictionary, event: Dictionary) -> void:
	if not person is Townsperson:
		return
	var amount := amount_for(str(event.get("type", "")), event.get("facts", {}), str(memory["part"]))
	if amount == 0:
		return
	var townsperson := person as Townsperson
	townsperson.guild_memories.append({"at": person.memories.size() - 1, "amount": amount})
	townsperson.guild_view_day = -1


## How a memory of this event counts toward the guild's repute, for the part
## they played in it: "own" for the part it happened to, "others" for anyone
## else who knows of it. 0 when the type has no repute entry.
static func amount_for(type: String, facts: Dictionary, part: String) -> int:
	var entry := EventLog.repute_of(type, facts)
	if entry.is_empty():
		return 0
	return int(entry.get("own" if part == EventLog.repute_part(type) else "others", 0))


## Their view of the guild today, -repute.cap to +repute.cap. 0 for anyone
## but a townsperson.
static func of(sim: Simulation, person: Person) -> int:
	if not person is Townsperson:
		return 0
	var townsperson := person as Townsperson
	var day := sim.calendar.day
	if townsperson.guild_view_day != day:
		townsperson.guild_view = worked_out(townsperson, day, sim.tuning.get_int("repute.cap"))
		townsperson.guild_view_day = day
	return townsperson.guild_view


## Whether anything they remember counts toward their view: someone with no
## history with the guild has none.
static func has_history(person: Person) -> bool:
	return person is Townsperson and not (person as Townsperson).guild_memories.is_empty()


## The view from their memories on this day. Each event counts once, by
## whichever of their memories of it counts most.
static func worked_out(person: Townsperson, day: int, cap: int) -> int:
	var by_event := {}
	for entry: Dictionary in person.guild_memories:
		var memory: Dictionary = person.memories[int(entry["at"])]
		var strength := int(memory["strength"])
		if strength <= 0:
			continue
		var counts := float(entry["amount"]) * Memory.effective(memory, day) / float(strength)
		if memory.has("counts_percent"):
			counts *= float(memory["counts_percent"]) / 100.0
		var event_id := int(memory["event"])
		if absf(counts) > absf(float(by_event.get(event_id, 0.0))):
			by_event[event_id] = counts
	var total := 0.0
	for event_id: Variant in by_event:
		total += float(by_event[event_id])
	return clampi(roundi(total), -cap, cap)


## Their guild_memories worked out from the Journal and the beliefs: what
## on_formed keeps as memories form, and rebuild() after a load.
static func guild_memories_of(sim: Simulation, person: Townsperson) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i: int in range(person.memories.size()):
		var memory: Dictionary = person.memories[i]
		var event := Gossip.event_of(sim, int(memory["event"]))
		if event.is_empty():
			continue
		var amount := amount_for(str(event["type"]), event.get("facts", {}), str(memory["part"]))
		if amount != 0:
			out.append({"at": i, "amount": amount})
	return out


## After a load: every townsperson's guild_memories, worked out again.
static func rebuild(sim: Simulation) -> void:
	for person: Townsperson in sim.town.values():
		person.guild_memories = guild_memories_of(sim, person)
		person.guild_view_day = -1
