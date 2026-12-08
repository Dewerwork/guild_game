class_name Reputation
extends RefCounted
## The clerk's reputation (design 3, build brief section 8): each person's
## view of the clerk, a total over what they know the clerk has done. It
## rides on gossip.enabled and has no switch of its own.
##
## Each event type the clerk has a part in may have a "reputation" entry on
## its record: how it counts for whoever it happened to ("own") and for
## anyone else who knows of it ("others"), by its facts
## (EventLog.reputation_of). A person's view sums the entries over the
## events they remember, each scaled by how strongly the memory sits with
## them now over how strongly it did when formed, so it fades with the
## memory; and news of someone they hardly know by the share closeness left
## of it (Memory, "counts_percent"), so a stranger's news counts half. A heard memory was formed from the event as they believed it, so
## a false story counts as it is believed until it is disbelieved, when its
## memory lets go (Quash). The total is capped at reputation.cap either way.
##
## The view is never a number on the screen (Visibility.HIDDEN): the clerk
## hears it in greetings, asides and the talk topic (HallTalk).
##
## Staff form no memories, so a member of staff's view is how far their
## trust in the clerk has moved from where their record starts it: their
## reactions to the staff events, and learning the clerk was caught out.


## Notes a memory just formed (Memory.form). One of something the clerk did
## joins their clerk_memories. Someone who learns of it, rather than having it
## happen to them, also moves in trust by its "others" value and in loyalty
## by reputation.loyalty_percent of that, once per event, with gossip on;
## what moved is kept on the memory ("moved") so it can be undone exactly.
static func on_formed(person: Person, memory: Dictionary, event: Dictionary, tuning: Tuning) -> void:
	var type := str(event.get("type", ""))
	var entry := EventLog.reputation_of(type, event.get("facts", {}))
	if entry.is_empty():
		return
	var own := owns(str(memory["part"]))
	var amount := int(entry.get("own" if own else "others", 0))
	if amount == 0:
		return
	person.clerk_memories.append({"at": person.memories.size() - 1, "amount": amount})
	person.clerk_view_day = -1
	if own or not EventLog.reputation_moves(type) or not bool(tuning.value("gossip.enabled")) \
			or has_moved(person, int(event["id"])):
		return
	var loyalty := roundi(float(amount) * tuning.get_float("reputation.loyalty_percent") / 100.0)
	var shifted := person.shift({"trust": amount, "loyalty": loyalty})
	var moved := {}
	for spirit: String in ["trust", "loyalty"]:
		if int(shifted[spirit]) != 0:
			moved[spirit] = int(shifted[spirit])
	if not moved.is_empty():
		memory["moved"] = moved


## Whether this part is the one it happened to, rather than someone who saw
## it, was in the hall for it, or was told of it. A client learns how their
## job went; it did not happen to them.
static func owns(part: String) -> bool:
	return not EventLog.SEEN_PARTS.has(part) and part != Clients.PART


## Whether learning of this event has already moved them (a memory of it
## still carries "moved").
static func has_moved(person: Person, event_id: int) -> bool:
	for memory: Dictionary in person.memories:
		if int(memory["event"]) == event_id and memory.has("moved"):
			return true
	return false


## Takes back what learning of it moved, once they no longer believe it or
## are set right (Quash).
static func undo(person: Person, memory: Dictionary) -> void:
	var moved: Variant = memory.get("moved")
	if not moved is Dictionary:
		return
	var back := {}
	for spirit: Variant in moved:
		back[spirit] = -int(moved[spirit])
	person.shift(back)
	memory.erase("moved")


## Their view of the clerk today, -reputation.cap to +reputation.cap.
static func of(sim: Simulation, person: Person) -> int:
	var cap := sim.tuning.get_int("reputation.cap")
	if person is Staff:
		var start: Variant = (person as Staff).def.get("start", {})
		var from := int((start as Dictionary).get("trust", 50)) if start is Dictionary else 50
		return clampi(person.trust - from, -cap, cap)
	var day := sim.calendar.day
	if person.clerk_view_day != day:
		person.clerk_view = worked_out(person, day, cap)
		person.clerk_view_day = day
	return person.clerk_view


## The view from their memories on this day. Each event counts once, by
## whichever of their memories of it counts most: hearing it twice is not two
## broken promises.
static func worked_out(person: Person, day: int, cap: int) -> int:
	var by_event := {}
	for entry: Dictionary in person.clerk_memories:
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


## How they hold the clerk, as a word for the lines: "warm" from
## reputation.warm_from, "cold" below reputation.cold_below, "wary" between.
static func band(sim: Simulation, person: Person) -> String:
	var view := of(sim, person)
	if view >= sim.tuning.get_int("reputation.warm_from"):
		return "warm"
	if view < sim.tuning.get_int("reputation.cold_below"):
		return "cold"
	return "wary"


## The average view across the roster and the staff, for the review.
static func average(sim: Simulation) -> float:
	var total := 0
	var count := 0
	for person: Person in People.guild(sim):
		if person is Adventurer and (not (person as Adventurer).on_roster or not person.alive):
			continue
		if person is Staff and (person as Staff).gone:
			continue
		total += of(sim, person)
		count += 1
	return float(total) / float(count) if count > 0 else 0.0


## Their clerk_memories worked out from the Journal and the beliefs: what
## on_formed keeps as memories form, and rebuild() after a load.
static func clerk_memories_of(sim: Simulation, person: Person) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i: int in range(person.memories.size()):
		var memory: Dictionary = person.memories[i]
		var event := Gossip.event_of(sim, int(memory["event"]))
		if event.is_empty():
			continue
		var entry := EventLog.reputation_of(str(event["type"]), event.get("facts", {}))
		var amount := int(entry.get("own" if owns(str(memory["part"])) else "others", 0))
		if amount != 0:
			out.append({"at": i, "amount": amount})
	return out


## After a load: everyone's clerk_memories, worked out again.
static func rebuild(sim: Simulation) -> void:
	for person: Person in People.everyone(sim):
		person.clerk_memories = clerk_memories_of(sim, person)
		person.clerk_view_day = -1


## The clerk sits with them (Simulation.sit_with). In an infirmary bed, with
## gossip on, that is a sat_with, seen by whoever else is in a bed.
static func sat_with(sim: Simulation, adventurer: Adventurer) -> void:
	adventurer.sat_with_day = sim.calendar.day
	if not adventurer.in_bed or not bool(sim.tuning.value("gossip.enabled")):
		return
	var others: Array[String] = []
	for id: String in sim.beds:
		if id != adventurer.id:
			others.append(id)
	sim._write_event("sat_with", 1, {adventurer.id: "kept_company", EventLog.CLERK: "sat_with_them"}, {}, others)
