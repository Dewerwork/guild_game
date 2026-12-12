class_name Leads
extends RefCounted
## Leads, the second page and follow-ups (dialog D3; docs/design/dialog-direction-2026-12-04.md,
## 3.2 and 3.3). The question sheet's first page is a short list: how they
## are keeping, then a few leads, then business and "That's all". A lead is a
## question the clerk has earned by learning something that touches this
## person and has not asked them about since: a report, something the clerk
## saw, something someone said, two people seen or overheard at a table.
## Asking spends it. The subjects the clerk can always raise (themselves,
## work, the talk, the roads, their jobs and the people they go with) are on
## the second page, the index, each marked when there is something new on
## it since the clerk last asked.
##
## A lead is worded by the kind of thing the clerk learned, in data/leads/,
## one record per file: {"id", "knowledge": [kinds], "events": [event
## types], "parts": [their part in it], "other": [the part of the person it
## names], "caught": [what was caught of a fragment], "target", "aspect",
## "weight", "text": [wordings], "draft"}. The kinds of knowledge (kind_of):
## - "report": in a debrief report; "saw": the clerk saw it or did it;
##   "sat": the clerk saw them sitting at a table with others;
## - "heard": someone else spoke of them to the clerk; "mentioned": they
##   named someone to the clerk; "told": someone passed the clerk news of
##   them;
## - "overheard": the clerk listened in at their table; "fragment": the
##   clerk caught half of gossip at their table.
## The target is what the lead asks about, and so how it is answered: "quest"
## (the event's job), "person" (the one it names), "keeping", "work",
## "yourself" or "talk". {quest} is the job's name and {person} the short
## name of the one it names. Weight sorts the leads (default 1): the
## heaviest first, then the newest.

const DIR := "res://data/leads"
const FIELDS: Array[String] = ["id", "knowledge", "target", "text"]
const OPTIONAL: Array[String] = ["events", "parts", "other", "caught", "aspect", "weight", "draft", "about"]
const KINDS: Array[String] = ["report", "saw", "sat", "heard", "mentioned", "told", "overheard", "fragment"]
const TARGETS: Array[String] = ["quest", "person", "keeping", "work", "yourself", "talk"]
## The topics a follow-up comes after, and the follow-ups each offers, in
## order (dialog direction 3.3): "go_on" goes one level deeper, "two_of_you"
## asks what they are to each other, "rather_not" and "suits_you" the other
## side of what work they want.
const FOLLOW_UPS := {"quest": ["go_on"], "person": ["two_of_you", "go_on"], "work": ["rather_not", "suits_you"]}
## The topics that are follow-ups.
const FOLLOW_TOPICS: Array[String] = ["go_on", "two_of_you", "rather_not", "suits_you"]
## The piece of an answer a follow-up would say: once said, it is not offered.
const PIECE_OF := {"two_of_you": "relation", "rather_not": "avoid", "suits_you": "seek"}
## Being sent out on a job and back is not being seen together.
const JOB_EVENTS: Array[String] = ["sent_out", "quest_returned", "came_back", "party_overdue"]
## The conversation flags: the topic last answered ("last:<topic id>"), a
## piece of it already said ("said:<piece>"), and a subject asked in this
## call, to be marked asked once its lines are learned ("asking:<target>").
const LAST_FLAG := "last:"
const SAID_FLAG := "said:"
const ASKING_FLAG := "asking:"
## A subject they had nothing new on, to be noted once its lines are learned (SpentLines).
const DRY_FLAG := "dry:"
## The kinds of knowledge that count as something new having happened to
## someone, for a subject they had nothing new on (SpentLines): a report,
## something the clerk saw, someone's word or news of them. Not what the
## clerk sees or catches of them at a table, which is every day.
const NEW_OF_SELF: Array[String] = ["report", "saw", "heard", "told"]


static func on(tuning: Tuning) -> bool:
	return bool(tuning.value("dialog.leads"))


## Follow-ups hold back what one answer leaves out, so they need it on too.
static func follow_ups_on(tuning: Tuning) -> bool:
	return bool(tuning.value("dialog.follow_ups")) and bool(tuning.value("dialog.one_answer"))


## The subject a topic asks about, for "asked since": "quest:<id>",
## "person:<id>", or the topic itself ("keeping", "work"...). A lead asks
## about its target; a follow-up about nothing new.
static func target_of(topic_id: String) -> String:
	if topic_id.begins_with("lead:"):
		return topic_id.trim_prefix("lead:")
	var kind := topic_id.get_slice(":", 0)
	if ["quest", "person", "keeping", "yourself", "work", "talk"].has(kind):
		return topic_id
	return ""


## The kind of knowledge an entry is, for this person, or "" when it does not
## touch them or is no kind a lead is made from. Given the entry's index,
## word from others is a lead only for news the clerk first had from it.
static func kind_of(sim: Simulation, entry: Dictionary, person_id: String, index: int = -1) -> String:
	var how := str(entry["how"])
	var about: Array = entry["about"]
	var from := str(entry.get("from", ""))
	match how:
		"report", "saw":
			if not about.has(person_id):
				return ""
			if how == "saw" and (entry["events"] as Array).is_empty():
				return "sat"
			# What they have told the clerk of themselves is no lead.
			return how if _tells_news(sim, entry, person_id) else ""
		"heard":
			if from == person_id:
				return "mentioned"
			# Someone's word on them is a lead only when it brought the clerk
			# news they have not told the clerk themselves: an event the
			# clerk first learned of from it, or a falling-out; how they feel
			# about them is not, nor the same job told over again.
			if not about.has(person_id) or not _tells_news(sim, entry, person_id, index) \
					and (entry.get("falling_out", []) as Array).is_empty():
				return ""
			return "heard"
		"rumour":
			return "told" if from != person_id and about.has(person_id) \
					and _tells_news(sim, entry, person_id, index) else ""
		"overheard":
			if not about.has(person_id):
				return ""
			var record: Dictionary = sim.overheard.get(str(entry.get("conversation", "")), {})
			return "fragment" if record.has("fragment") else "overheard"
	return ""


## Whether an entry tells of an event this person has not told the clerk of;
## given the entry's index, only one the clerk first learned of from it.
static func _tells_news(sim: Simulation, entry: Dictionary, person_id: String, index: int = -1) -> bool:
	var told := sim.knowledge.told_by(person_id)
	for event_id: Variant in entry["events"]:
		if not told.has(int(event_id)) and (index < 0 or sim.knowledge.first_learned(int(event_id)) == index):
			return true
	return false


## The leads on this person's sheet now, heaviest then newest first, one for
## each subject, at most dialog.leads_shown: [{"id": "lead:<target>",
## "target", "text", "aspect", "entry": index}].
static func for_person(sim: Simulation, adventurer: Adventurer) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var since := sim.calendar.day - sim.tuning.get_int("dialog.lead_days")
	var seen := {}
	for pair: Array in sim.knowledge.of_person_since(adventurer.id, since):
		var i := int(pair[0])
		var entry: Dictionary = pair[1]
		var kind := kind_of(sim, entry, adventurer.id, i)
		if kind.is_empty():
			continue
		var best: Dictionary = {}
		var best_score := -1
		for record: Dictionary in sim.data.leads:
			var score := specificity(record)
			if score <= best_score:
				continue
			var lead := _lead(sim, adventurer, entry, kind, record, i)
			if not lead.is_empty():
				best = lead
				best_score = score
				best["weight"] = int(record.get("weight", 1))
				best["record"] = str(record["id"])
		if best.is_empty():
			continue
		# One lead a subject, and one of each wording: the newest.
		var target := str(best["target"])
		if seen.has(target) or seen.has(best["record"]) or i < sim.knowledge.asked_floor(adventurer.id, target):
			continue
		seen[target] = true
		seen[best["record"]] = true
		best["entry"] = i
		found.append(best)
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["weight"]) > int(b["weight"]) if int(a["weight"]) != int(b["weight"]) else int(a["entry"]) > int(b["entry"]))
	return found.slice(0, sim.tuning.get_int("dialog.leads_shown"))


## How closely a record picks its entries: one for each of events, parts,
## other and caught it names. The closest that fits words the lead.
static func specificity(record: Dictionary) -> int:
	var score := 0
	for field: String in ["events", "parts", "other", "caught"]:
		if record.has(field):
			score += 1
	return score


## The lead a record makes of an entry, or {} if it does not fit or has
## nothing to ask about.
static func _lead(sim: Simulation, adventurer: Adventurer, entry: Dictionary, kind: String, record: Dictionary,
		index: int) -> Dictionary:
	if not (record["knowledge"] as Array).has(kind):
		return {}
	var event: Dictionary = {}
	if record.has("events"):
		for event_id: Variant in entry["events"]:
			var found := sim.events.find(int(event_id))
			if not found.is_empty() and (record["events"] as Array).has(str(found["type"])):
				event = found
				break
		if event.is_empty():
			return {}
	elif not (entry["events"] as Array).is_empty():
		event = sim.events.find(int(entry["events"][0]))
	var people: Dictionary = event.get("people", {})
	if record.has("parts") and not (record["parts"] as Array).has(str(people.get(adventurer.id, ""))):
		return {}
	var caught := ""
	var other_id := ""
	match kind:
		"fragment":
			var fragment: Dictionary = (sim.overheard.get(str(entry["conversation"]), {}) as Dictionary).get("fragment", {})
			var about: Array = fragment.get("about", [])
			caught = _caught(sim, fragment)
			if caught == "name":
				other_id = str(about[0])
			else:
				other_id = _other_at_table(entry, adventurer.id)
		"sat", "overheard":
			other_id = _other_at_table(entry, adventurer.id)
		"heard", "told":
			other_id = str(entry["from"])
		"mentioned":
			other_id = _other_at_table(entry, adventurer.id)
		_:
			for id: Variant in people:
				if str(id) == adventurer.id or str(id) == EventLog.CLERK:
					continue
				if record.has("other") and not (record["other"] as Array).has(str(people[id])):
					continue
				other_id = str(id)
				break
	if record.has("caught") and not (record["caught"] as Array).has(caught):
		return {}
	var quest_id := str(event.get("quest", ""))
	if kind == "fragment" and caught == "job":
		var fragment: Dictionary = (sim.overheard.get(str(entry["conversation"]), {}) as Dictionary).get("fragment", {})
		quest_id = _caught_quest(sim, fragment)
	var target := str(record["target"])
	match target:
		"quest":
			if quest_id.is_empty() or not sim.quests.has(quest_id):
				return {}
			target = "quest:" + quest_id
		"person":
			var other := sim.find_adventurer(other_id)
			if other == null or not other.alive or not other.on_roster or other.id == adventurer.id:
				return {}
			target = "person:" + other_id
	var texts: Array = record["text"]
	var values := {"quest": sim.quest_title(quest_id) if not quest_id.is_empty() else "", "person": ""}
	if not other_id.is_empty():
		var named := People.find_rememberer(sim, other_id)
		values["person"] = HallTalk.short_name(named.name) if named != null else ""
	var text := str(texts[index % texts.size()])
	if text.contains("{person}") and str(values["person"]).is_empty() or text.contains("{quest}") and str(values["quest"]).is_empty():
		return {}
	return {"id": "lead:" + target, "target": target, "text": LineBank.fill(text, values),
		"aspect": str(record.get("aspect", ""))}


## What the clerk caught of a fragment (Fragments.CAUGHT): a name, the
## clerk themselves, a job, or nothing.
static func _caught(sim: Simulation, fragment: Dictionary) -> String:
	if not (fragment.get("about", []) as Array).is_empty():
		return "name"
	var event := Gossip.event_of(sim, int(fragment.get("event", 0)))
	if not event.is_empty() and EventLog.subjects_of(event).has(EventLog.CLERK):
		return "clerk"
	return "job" if not _caught_quest(sim, fragment).is_empty() else "nothing"


## The job a fragment's teller was heard naming, or "".
static func _caught_quest(sim: Simulation, fragment: Dictionary) -> String:
	var event := Gossip.event_of(sim, int(fragment.get("event", 0)))
	return str(event.get("quest", "")) if not event.is_empty() else ""


## The first other person an entry is about, or "".
static func _other_at_table(entry: Dictionary, person_id: String) -> String:
	for id: Variant in entry["about"]:
		if str(id) != person_id and str(id) != EventLog.CLERK:
			return str(id)
	return ""


## The subjects with something new on them since the clerk last asked this
## person about them: {"quest:<id>" or "person:<id>": true}. A job is new when
## something the clerk learned of them since points at it; a person when the
## clerk learned something of the two of them.
static func new_since_asked(sim: Simulation, adventurer: Adventurer) -> Dictionary:
	var newest := sim.knowledge.newest_subjects(adventurer.id, sim.events)
	var out := {}
	for target: Variant in newest:
		if int(newest[target]) >= sim.knowledge.asked_floor(adventurer.id, str(target)):
			out[target] = true
	return out


## Whether the clerk has learned, at or past an entry, of something that
## happened to this person: a report, something seen, someone's word or
## news of them (NEW_OF_SELF).
static func new_of_self(sim: Simulation, person_id: String, mark: int) -> bool:
	for pair: Array in sim.knowledge.of_person_from(person_id, mark):
		if NEW_OF_SELF.has(kind_of(sim, pair[1], person_id, int(pair[0]))):
			return true
	return false


## Marks as asked the subjects asked in a conversation since the last time,
## now that the clerk has learned what was said: the clerk's record of what
## was new runs from here.
static func settle(sim: Simulation, conversation: Conversation, person_id: String) -> void:
	var kept: Array[String] = []
	for flag: String in conversation.flags:
		if flag.begins_with(ASKING_FLAG):
			sim.knowledge.note_asked(person_id, flag.trim_prefix(ASKING_FLAG))
		elif flag.begins_with(DRY_FLAG):
			sim.knowledge.note_dry(person_id, flag.trim_prefix(DRY_FLAG))
		else:
			kept.append(flag)
	conversation.flags = kept


## The follow-ups on offer after the last answer: [topic ids]. None after
## anything but a job, a person or work, nor once the clerk has asked another
## thing; each once, and none for a piece already said. Offered from what
## the clerk knows, never from what is hidden: "Go on." after a job when the
## clerk knows something befell them on it they have not told, after a
## person when the clerk knows of something the two of them were in; "And
## the two of you?" when the clerk has seen or heard the two of them
## together, or they have just told of something they were in, and they
## have not said what they are or how they feel.
static func follow_ups(sim: Simulation, adventurer: Adventurer, conversation: Conversation) -> Array[String]:
	var last := ""
	var said: Array[String] = []
	for flag: String in conversation.flags:
		if flag.begins_with(LAST_FLAG):
			last = flag.trim_prefix(LAST_FLAG)
		elif flag.begins_with(SAID_FLAG):
			said.append(flag.trim_prefix(SAID_FLAG))
	var out: Array[String] = []
	var kind := last.get_slice(":", 0)
	var subject := HallTalk.subject_of(last)
	for follow: Variant in FOLLOW_UPS.get(kind, []):
		if said.has("follow:" + str(follow)) or said.has(str(PIECE_OF.get(str(follow), ""))):
			continue
		match str(follow):
			"go_on":
				if kind == "quest" and not knows_incident(sim, adventurer.id, subject):
					continue
				if kind == "person" and (said.has("shared") or not knows_shared(sim, adventurer.id, subject)):
					continue
			"two_of_you":
				# Not once they have said what they are, or how they feel.
				if said.has("feeling") or not knows_together(sim, adventurer.id, subject) and not said.has("shared"):
					continue
		out.append(str(follow))
	return out


## Whether the clerk knows of something that befell them on this job, and
## they have not told the clerk of it: an incident on it with them in it,
## reported or seen.
static func knows_incident(sim: Simulation, person_id: String, quest_id: String) -> bool:
	return sim.knowledge.knows_untold_on(person_id, quest_id, EventLog.INCIDENTS, sim.events)


## Whether the clerk knows of something these two were both in: a job, an
## incident, anything on file with both of them in it.
static func knows_shared(sim: Simulation, person_id: String, other_id: String) -> bool:
	return sim.knowledge.knows_both_in(person_id, other_id, sim.events)


## Whether the clerk has seen or heard these two together other than sent
## out on a job: at a table, one naming the other, or something between
## them on file.
static func knows_together(sim: Simulation, person_id: String, other_id: String) -> bool:
	return sim.knowledge.knows_together(person_id, other_id, JOB_EVENTS, sim.events)


## The topic a follow-up follows: the last one answered.
static func last_topic(conversation: Conversation) -> String:
	for flag: String in conversation.flags:
		if flag.begins_with(LAST_FLAG):
			return flag.trim_prefix(LAST_FLAG)
	return ""


## Whether a piece of the last answer has been said in this run of it.
static func was_said(conversation: Conversation, piece: String) -> bool:
	return conversation.flags.has(SAID_FLAG + piece)


## Starts a new run of answers: the topic just answered, with nothing said of it yet.
static func answered(conversation: Conversation, topic_id: String) -> void:
	var kept: Array[String] = []
	for flag: String in conversation.flags:
		if not flag.begins_with(LAST_FLAG) and not flag.begins_with(SAID_FLAG):
			kept.append(flag)
	kept.append(LAST_FLAG + topic_id)
	conversation.flags = kept


static func note_said(conversation: Conversation, piece: String) -> void:
	if not piece.is_empty() and not conversation.flags.has(SAID_FLAG + piece):
		conversation.flags.append(SAID_FLAG + piece)


## Problems with the lead records, in words.
static func validate(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	for record: Dictionary in data.leads:
		var where := "Lead %s" % str(record.get("id", "?"))
		for field: String in FIELDS:
			if not record.has(field):
				problems.append("%s needs %s." % [where, field])
		for field: Variant in record:
			if not FIELDS.has(str(field)) and not OPTIONAL.has(str(field)):
				problems.append("%s has unknown field %s." % [where, field])
		for list: String in ["knowledge", "events", "parts", "other", "caught", "text"]:
			if record.has(list) and (not record[list] is Array or (record[list] as Array).is_empty()):
				problems.append("%s: %s is a list, not empty." % [where, list])
		if problems.size() > 0 and problems[problems.size() - 1].begins_with(where + ":"):
			continue
		for kind: Variant in record.get("knowledge", []):
			if not KINDS.has(str(kind)):
				problems.append("%s is made from %s; the kinds are %s." % [where, kind, ", ".join(PackedStringArray(KINDS))])
		for event_type: Variant in record.get("events", []):
			if not EventLog.TYPES.has(str(event_type)):
				problems.append("%s names an unknown event type %s." % [where, event_type])
				continue
			var parts: Array = EventLog.record(str(event_type)).get("parts", [])
			for field: String in ["parts", "other"]:
				for part: Variant in record.get(field, []):
					if not parts.has(str(part)) and not (record["events"] as Array).any(func(other: Variant) -> bool:
							return (EventLog.record(str(other)).get("parts", []) as Array).has(str(part))):
						problems.append("%s: no event it names has the part %s." % [where, part])
		for caught: Variant in record.get("caught", []):
			if not Fragments.CAUGHT.has(str(caught)):
				problems.append("%s: caught is one of %s, not %s." % [where, ", ".join(PackedStringArray(Fragments.CAUGHT)), caught])
		if not TARGETS.has(str(record.get("target", ""))):
			problems.append("%s asks about %s; the targets are %s." % [where, record.get("target", ""), ", ".join(PackedStringArray(TARGETS))])
		if record.has("aspect") and not (HallTalk.ASPECTS.get(str(record.get("target", "")), []) as Array).has(str(record["aspect"])):
			problems.append("%s has aspect %s, which %s does not take." % [where, record["aspect"], record.get("target", "")])
		if record.has("weight") and (not (record["weight"] is float or record["weight"] is int) or int(record["weight"]) < 1):
			problems.append("%s: weight is a whole number, 1 or more." % where)
		for text: Variant in record.get("text", []):
			if str(text).strip_edges().is_empty():
				problems.append("%s has an empty wording." % where)
			if str(text).contains("{person}") and not ["person"].has(str(record.get("target", ""))) \
					and not (record.get("knowledge", []) as Array).any(func(kind: Variant) -> bool: return ["sat", "overheard", "fragment", "heard", "told", "mentioned"].has(str(kind))) \
					and not record.has("other"):
				problems.append("%s names {person}, but nothing says who." % where)
	return problems
