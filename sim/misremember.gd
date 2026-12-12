class_name Misremember
extends RefCounted
## People misremember (conversation requirements MEM-7, MEM-8, MEM-12,
## MEM-13 and HON-7). As time goes on, someone's memory of what they lived
## through or saw drifts by their personality: they tell it bigger or play
## it down, shift the blame off themselves, or recast their own part. They
## believe their version. It is what they say of it, what they pass on, and
## what the clerk is told (a belief row from them, beside the truth), and it
## is never marked as a lie, at any clerk rank (HON-7): only a lie gets the
## aside or the italics (HallTalk, Honesty).
##
## Only soft facts drift (EventLog.is_soft, MEM-13). That it happened, who
## was there, deaths, standing, paperwork, kinship and the terms of a
## promise never do (MEM-8, MEM-12), and nothing before day 1, which is
## their own backstory. Blame moves only between people who were there.
##
## A way of misremembering is a record in data/misremembering/: {"id",
## "about", "when": [conditions on their temperament, as a stance's:
## trait_at_least, trait_at_most], "parts": [their part in the event, if
## only some], "change": one of CHANGES, "set": {soft fact: value} for
## "set", "percent": how often it takes hold, "draft"}. "up" and "down" move
## each fact on a scale a step (Hurt, Badly hurt) and the event's size by
## one; "blame_away" moves blame that is theirs to someone else who was
## there; "set" sets facts. Records are tried in id order, and a fact one
## record has changed no later one changes.
##
## Whether a record takes hold for a person and an event is fixed (a hash
## of the two and the record), so once it has drifted they keep the same
## version. It takes hold once they have had the memory
## memory.misremember_after_days. Nothing is stored: their version is worked
## out when it is asked for. Behind memory.misremember.

const DIR := "res://data/misremembering"
const FIELDS: Array[String] = ["id", "when", "change"]
const OPTIONAL: Array[String] = ["about", "parts", "set", "percent", "draft"]
const CHANGES: Array[String] = ["up", "down", "blame_away", "set"]
## The conditions a record may ask of their temperament.
const CONDITIONS: Array[String] = ["trait_at_least", "trait_at_most"]
## Parts that were not there for it: in the hall when the news came, at the
## desk for the report, the client.
const NOT_THERE: Array[String] = ["in_hall", "debriefed", "client"]


static func on(tuning: Tuning) -> bool:
	return bool(tuning.value("memory.misremember"))


## The soft facts of the event as this person now remembers it, {fact:
## value}; {} when they remember it as it was, or were not there.
static func changes(sim: Simulation, person: Person, event: Dictionary) -> Dictionary:
	if person == null or event.is_empty() or not on(sim.tuning):
		return {}
	var event_id := int(event["id"])
	var people: Dictionary = event["people"]
	if event_id <= 0 or Beliefs.is_unreal(event_id) or not people.has(person.id):
		return {}
	var part := str(people[person.id])
	if NOT_THERE.has(part):
		return {}
	var memory := _memory_of(person, event_id)
	if memory.is_empty() or sim.calendar.day - int(memory["learned"]) < sim.tuning.get_int("memory.misremember_after_days"):
		return {}
	var type := str(event["type"])
	var facts: Dictionary = event["facts"]
	var at := {"speaker": person, "tuning": sim.tuning}
	var out := {}
	for record: Dictionary in sim.data.misremembering:
		var parts: Array = record.get("parts", [])
		if not parts.is_empty() and not parts.has(part):
			continue
		if not Stances._all_hold(record["when"], at):
			continue
		if not takes_hold(person.id, event_id, str(record["id"]), int(record.get("percent", 100))):
			continue
		match str(record["change"]):
			"up", "down":
				_step(event, str(record["change"]) == "up", out)
			"blame_away":
				var blamed := str(facts.get("blame", ""))
				if blamed == person.id and not out.has("blame"):
					var others := present(event, person.id)
					if not others.is_empty():
						out["blame"] = others[absi(("%d|%s" % [event_id, person.id]).hash()) % others.size()]
			"set":
				var wanted: Dictionary = record.get("set", {})
				for fact: Variant in wanted:
					if not out.has(fact) and facts.has(fact) and str(facts[fact]) != str(wanted[fact]):
						out[str(fact)] = wanted[fact]
	for fact: Variant in out.keys():
		if not EventLog.is_soft(type, str(fact)):
			out.erase(fact)
	return out


## The event as this person remembers it: Gossip.as_told with their
## changes, or the event itself.
static func version(sim: Simulation, person: Person, event: Dictionary) -> Dictionary:
	var drifted := changes(sim, person, event)
	return event if drifted.is_empty() else Gossip.as_told(event, drifted)


## Whether a record takes hold for this person and event: fixed for the three.
static func takes_hold(person_id: String, event_id: int, record_id: String, percent: int) -> bool:
	return absi(("%s|%d|%s" % [person_id, event_id, record_id]).hash()) % 100 < percent


## Who else was there for it, in the order they played their parts: never
## the clerk, nor anyone only in the hall.
static func present(event: Dictionary, but: String) -> Array[String]:
	var out: Array[String] = []
	var people: Dictionary = event["people"]
	for id: Variant in people:
		if str(id) != but and str(id) != EventLog.CLERK and not NOT_THERE.has(str(people[id])):
			out.append(str(id))
	return out


## The clerk is told of these events by someone who was there: the clerk
## holds each in their version, beside what is on file (Gossip.clerk_believes),
## unmarked. Called as the clerk learns from what was said.
static func told_clerk(sim: Simulation, speaker: Person, event_ids: Array) -> void:
	if not on(sim.tuning):
		return
	for id: Variant in event_ids:
		var event := sim.events.find(int(id))
		var drifted := changes(sim, speaker, event)
		if not drifted.is_empty():
			Gossip.clerk_believes(sim, speaker.id, event, drifted)


static func _step(event: Dictionary, up: bool, out: Dictionary) -> void:
	var type := str(event["type"])
	var facts: Dictionary = event["facts"]
	var scales: Variant = EventLog.record(type).get("scales", {})
	if scales is Dictionary:
		for fact: Variant in scales:
			if out.has(fact):
				continue
			var steps := EventLog.scale_of(type, str(fact))
			var at := steps.find(str(facts.get(str(fact), "")))
			if at < 0:
				continue
			var to := at + (1 if up else -1)
			if to >= 0 and to < steps.size():
				out[str(fact)] = steps[to]
	if not out.has("size"):
		var size := clampi(int(event["size"]) + (1 if up else -1), 1, 5)
		if size != int(event["size"]):
			out["size"] = size


static func _memory_of(person: Person, event_id: int) -> Dictionary:
	for memory: Dictionary in person.memories:
		if int(memory["event"]) == event_id and not Gossip.is_heard(memory):
			return memory
	return {}


# --- Checks -----------------------------------------------------------------------------


static func validate(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	var traits: Array = GameData.TEMPERAMENT
	for record: Dictionary in data.misremembering:
		var where := "Misremembering %s" % record.get("id", "?")
		for field: String in FIELDS:
			if not record.has(field):
				problems.append("%s is missing %s." % [where, field])
		for key: Variant in record:
			if not FIELDS.has(str(key)) and not OPTIONAL.has(str(key)):
				problems.append("%s has an unknown field %s." % [where, key])
		var change := str(record.get("change", ""))
		if not CHANGES.has(change):
			problems.append("%s changes by %s; it may be %s." % [where, change, ", ".join(PackedStringArray(CHANGES))])
		if change == "set" and not record.get("set") is Dictionary:
			problems.append("%s sets facts, and has no set." % where)
		for fact: Variant in record.get("set", {}) if record.get("set") is Dictionary else {}:
			if not _soft_anywhere(str(fact)):
				problems.append("%s sets %s, which is soft for no event type (see soft_facts in data/events/)." % [where, fact])
		for part: Variant in record.get("parts", []):
			if not Stances._any_event_has_part(str(part)):
				problems.append("%s asks for the part %s, which no event type has." % [where, part])
		var percent := int(record.get("percent", 100))
		if percent < 0 or percent > 100:
			problems.append("%s takes hold %d%% of the time; it must be 0 to 100." % [where, percent])
		for condition: Variant in record.get("when", []):
			if not condition is Dictionary or (condition as Dictionary).size() != 1:
				problems.append("%s has a condition that is not a one-key object." % where)
				continue
			var name := str((condition as Dictionary).keys()[0])
			if not CONDITIONS.has(name):
				problems.append("%s uses unknown condition %s; it may use %s." % [where, name, ", ".join(PackedStringArray(CONDITIONS))])
				continue
			var arg: Variant = condition[name]
			for trait_name: Variant in arg if arg is Dictionary else {}:
				if not traits.has(str(trait_name)):
					problems.append("%s names trait %s, which is not one of %s." % [where, trait_name, ", ".join(PackedStringArray(traits))])
	return problems


static func _soft_anywhere(fact: String) -> bool:
	for type: Variant in EventLog.TYPES:
		if EventLog.is_soft(str(type), fact):
			return true
	return false
