class_name OnMind
extends RefCounted
## One thing on their mind (dialog D2; docs/design/dialog-direction-2026-12-04.md,
## 3.1). A person brings the clerk at most one thing a day: a story scene,
## a request at the desk, or the strongest memory they have not told the
## clerk, which opens a chat in the hall. That opener is a beat: the clerk
## answers it with one of two or three replies, or says nothing.
##
## The replies are written by kind of event, in data/replies/, one record per
## file: {"id", "events": [event types], "default": bool, "ask": [targets],
## "replies": [{"text", "approach", "then", "valence", "events", "aspect",
## "ask", "draft"}], "draft"}.
## - A reply that "asks" ("then": "ask") is "What happened?": they answer it
##   with the lines already written for the job, the person or how they are
##   (the first of the record's "ask" targets that fits: "quest", the job the
##   memory is of; "person", someone else in it, alive and in the guild's
##   books; "keeping", how they are).
## - A reply that "nods" ("then": "nod") is an acknowledgement: they say a
##   short reply line (LineBank kind "reply") and the approach lands as asked.
## - "valence" keeps a reply to a memory that is "good" (20 or more), "bad"
##   (-20 or less) or "even" for them; "events" keeps it to some of the
##   record's events; "aspect" is what an asking reply asks of a person
##   (HallTalk.ASPECTS); "ask" gives an asking reply targets of its own in
##   place of the record's ("Are you fit for work?" is how they are).
## The record with "default": true answers any event no other record names.

const DIR := "res://data/replies"
const FIELDS: Array[String] = ["id", "events", "replies"]
const OPTIONAL: Array[String] = ["default", "ask", "draft", "about", "news"]
const REPLY_FIELDS: Array[String] = ["text", "approach", "then", "valence", "events", "aspect", "ask", "draft"]
const THEN: Array[String] = ["ask", "nod"]
const TARGETS: Array[String] = ["quest", "person", "keeping"]
const VALENCES: Array[String] = ["good", "bad", "even"]
## The most replies the clerk is offered, before saying nothing.
const MOST := 3
## How far a memory's valence must be from 0 to be good or bad.
const BAND := 20
## The conversation flag that keeps the memory they opened with, and the
## reply the clerk picked.
const MIND_FLAG := "mind:"
const REPLY_FLAG := "reply:"


static func on(tuning: Tuning) -> bool:
	return bool(tuning.value("dialog.one_thing"))


## True if they have brought the clerk something today already: a story
## scene, a request, or a memory they opened a chat with.
static func spoken_today(sim: Simulation, adventurer: Adventurer) -> bool:
	return adventurer.mind_day == sim.calendar.day


## Marks today as the day they brought the clerk their one thing.
static func spend_day(sim: Simulation, adventurer: Adventurer) -> void:
	if on(sim.tuning):
		adventurer.mind_day = sim.calendar.day


## The record of replies for an event type: the one naming it, or the default.
static func record_for(data: GameData, event_type: String) -> Dictionary:
	var fallback: Dictionary = {}
	for record: Dictionary in data.replies:
		if (record.get("events", []) as Array).has(event_type):
			return record
		if bool(record.get("default", false)):
			fallback = record
	return fallback


## "good", "bad" or "even": how a memory sits with them.
static func valence_band(valence: int) -> String:
	if valence >= BAND:
		return "good"
	if valence <= -BAND:
		return "bad"
	return "even"


## The replies the clerk may make to a memory they opened with: those whose
## valence and events fit and, for one that asks, that have something to ask
## about. Asking ones first, at most MOST. Each is the reply's record with
## "topic" (the topic an asking reply is answered as, or "").
static func replies_for(sim: Simulation, adventurer: Adventurer, memory: Dictionary) -> Array[Dictionary]:
	var event := Gossip.event_of(sim, int(memory["event"]))
	if event.is_empty():
		return []
	var via := str(memory.get("via", "lived"))
	# News of someone else they did not live through (Stances, dialog D4)
	# has replies of its own, about the one it happened to.
	var record := news_record(sim.data) if Stances.on(sim.tuning) and via != "lived" else {}
	if record.is_empty():
		record = record_for(sim.data, str(event["type"]))
	var band := valence_band(int(memory["valence"]))
	var asking: Array[Dictionary] = []
	var nods: Array[Dictionary] = []
	for reply: Dictionary in record.get("replies", []):
		if reply.has("valence") and str(reply["valence"]) != band:
			continue
		if reply.has("events") and not (reply["events"] as Array).has(str(event["type"])):
			continue
		var shown := reply.duplicate()
		if str(reply["then"]) == "ask":
			var topic := ask_topic(sim, adventurer, event, reply.get("ask", record.get("ask", [])), via)
			if topic.is_empty():
				continue
			shown["topic"] = topic
			asking.append(shown)
		else:
			shown["topic"] = ""
			nods.append(shown)
	var out: Array[Dictionary] = []
	out.append_array(asking)
	out.append_array(nods)
	return out.slice(0, MOST)


## The replies to news of someone else (Stances): the record marked "news".
## {} if there is none.
static func news_record(data: GameData) -> Dictionary:
	for record: Dictionary in data.replies:
		if bool(record.get("news", false)):
			return record
	return {}


## The topic "What happened?" is answered as: the first of targets that fits,
## or "" if none does.
static func ask_topic(sim: Simulation, adventurer: Adventurer, event: Dictionary, targets: Array,
		via: String = "lived") -> String:
	for target: Variant in targets:
		match str(target):
			"quest":
				var quest_id := str(event.get("quest", ""))
				if not quest_id.is_empty() and sim.quests.has(quest_id):
					return "quest:" + quest_id
			"person":
				for person_id: String in Stances.subjects_of(event, adventurer.id, via):
					var other := sim.find_adventurer(person_id)
					if other != null and other.alive and person_id != adventurer.id:
						return "person:" + person_id
			"keeping":
				return "keeping"
	return ""


## The memory a conversation was opened with (its flag), or {}.
static func memory_of(adventurer: Adventurer, conversation: Conversation) -> Dictionary:
	var event_id := -1
	for flag: String in conversation.flags:
		if flag.begins_with(MIND_FLAG):
			event_id = int(flag.trim_prefix(MIND_FLAG))
	if event_id < 0:
		return {}
	for memory: Dictionary in adventurer.memories:
		if int(memory["event"]) == event_id:
			return memory
	return {}


## The topic the clerk's reply asked about, if the reply picked asks (the
## tutorial week counts it as asking about that), or "".
static func asked_topic(sim: Simulation, adventurer: Adventurer, conversation: Conversation) -> String:
	var memory := memory_of(adventurer, conversation)
	var index := picked(conversation)
	if memory.is_empty() or index < 0:
		return ""
	var replies := replies_for(sim, adventurer, memory)
	return str(replies[index]["topic"]) if index < replies.size() else ""


## The reply the clerk picked in a conversation (its flag), or -1.
static func picked(conversation: Conversation) -> int:
	for flag: String in conversation.flags:
		if flag.begins_with(REPLY_FLAG):
			return int(flag.trim_prefix(REPLY_FLAG))
	return -1


## Problems with the replies, in words.
static func validate(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	var named := {}
	var defaults := 0
	var approaches: Array = (data.talk_approaches.get("approaches", {}) as Dictionary).keys()
	for record: Dictionary in data.replies:
		var where := "Replies %s" % str(record.get("id", "?"))
		for field: String in FIELDS:
			if not record.has(field):
				problems.append("%s needs %s." % [where, field])
		for field: Variant in record:
			if not FIELDS.has(str(field)) and not OPTIONAL.has(str(field)):
				problems.append("%s has unknown field %s." % [where, field])
		if not record.get("events", []) is Array or not record.get("replies", []) is Array or not record.get("ask", []) is Array:
			problems.append("%s: events, ask and replies are lists." % where)
			continue
		if bool(record.get("default", false)):
			defaults += 1
		for event_type: Variant in record["events"]:
			if not EventLog.TYPES.has(str(event_type)):
				problems.append("%s names an unknown event type %s." % [where, event_type])
			elif named.has(str(event_type)):
				problems.append("%s and %s both answer %s." % [where, named[str(event_type)], event_type])
			else:
				named[str(event_type)] = str(record.get("id", "?"))
		for target: Variant in record.get("ask", []):
			if not TARGETS.has(str(target)):
				problems.append("%s asks about %s; the targets are %s." % [where, target, ", ".join(PackedStringArray(TARGETS))])
		if (record["replies"] as Array).is_empty():
			problems.append("%s has no replies." % where)
		for reply: Variant in record["replies"]:
			if not reply is Dictionary:
				problems.append("%s has a reply that is not a record." % where)
				continue
			var said := reply as Dictionary
			for field: Variant in said:
				if not REPLY_FIELDS.has(str(field)):
					problems.append("%s has a reply with unknown field %s." % [where, field])
			if str(said.get("text", "")).strip_edges().is_empty():
				problems.append("%s has a reply with no text." % where)
			if not approaches.has(str(said.get("approach", ""))):
				problems.append("%s: \"%s\" needs an approach (%s)." % [where, said.get("text", ""), ", ".join(PackedStringArray(approaches))])
			if not THEN.has(str(said.get("then", ""))):
				problems.append("%s: \"%s\" needs then: ask or nod." % [where, said.get("text", "")])
			if not said.get("ask", []) is Array:
				problems.append("%s: \"%s\" has ask that is not a list." % [where, said.get("text", "")])
				continue
			for target: Variant in said.get("ask", []):
				if not TARGETS.has(str(target)):
					problems.append("%s: \"%s\" asks about %s." % [where, said.get("text", ""), target])
			if str(said.get("then", "")) == "ask" and (said.get("ask", record.get("ask", [])) as Array).is_empty():
				problems.append("%s: \"%s\" asks, and the record has nothing to ask about." % [where, said.get("text", "")])
			if said.has("valence") and not VALENCES.has(str(said["valence"])):
				problems.append("%s: \"%s\" has valence %s; it is good, bad or even." % [where, said.get("text", ""), said["valence"]])
			for event_type: Variant in said.get("events", []):
				if not (record["events"] as Array).has(event_type):
					problems.append("%s: \"%s\" names %s, which the record does not answer." % [where, said.get("text", ""), event_type])
			if said.has("aspect") and not (HallTalk.ASPECTS["person"] as Array).has(str(said["aspect"])):
				problems.append("%s: \"%s\" has an unknown aspect %s." % [where, said.get("text", ""), said["aspect"]])
	if not data.replies.is_empty() and defaults != 1:
		problems.append("data/replies/ needs exactly one record with \"default\": true; it has %d." % defaults)
	return problems
