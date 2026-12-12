class_name ClerkKnowledge
extends RefCounted
## Everything the clerk has seen, been told, or written down. What the player
## is offered (the topics in a chat, recall) is built only from this, the
## roster and the board, so nothing hidden can reach a choice.
##
## An entry is a plain Dictionary:
##   {"day": int, "how": "saw" | "report" | "heard" | "file",
##    "from": person id or "", "events": [event ids], "facts": [fact ids],
##    "about": [person ids], "conversation": key or "", "line": index or -1,
##    "words": what the clerk would write down}
## "saw": the clerk was there or did it. "report": it was in a debrief
## report. "heard": someone said it in a conversation. "file": it is on file.
## "rumour": someone passed on news of it, in a chat or overheard at a table;
## nothing marks a rumour true or false.

const HOWS: Array[String] = ["saw", "report", "heard", "file", "overheard", "watched", "rumour"]
## The blanks in the file's wording that are filled with the event's fact of
## the same name, as it stands; and every blank the wording may use.
const FACT_BLANKS: Array[String] = ["rank", "class", "field", "filed", "title", "words", "band", "result"]
const BLANKS: Array[String] = ["people", "other", "quest", "tier", "condition", "answer", "item", "tag", "rank", "class",
	"field", "filed", "title", "words", "band", "result"]

## What kind of thing each variable is (FieldKinds): the world now, what
## happened, the clerk's own record, content, work in progress, and so on.
const FIELD_KINDS := {
	"entries": "clerk", "_known_events": "derived", "conditions_on_file": "clerk", "conditions_unnamed": "clerk",
	"memories_told": "clerk", "_hall_index_kept": "derived", "asked": "clerk", "_by_person": "derived",
	"_new_kept": "derived", "_first_learned": "derived", "dry": "clerk",
}
## The variables a save leaves out, and why (SaveState).
const SAVE_SKIP := {"_known_events": SaveState.DERIVED, "_hall_index_kept": SaveState.DERIVED,
	"_by_person": SaveState.DERIVED, "_new_kept": SaveState.DERIVED, "_first_learned": SaveState.DERIVED}

## Read these through the questions below; add to them only through the
## add_ functions, one for each way the clerk can learn something.
var entries: Array[Dictionary] = []
## Event id -> whether the clerk knows it other than by rumour (true), or
## only by rumour (false), for every event an entry points at. Kept up as
## entries are added and built again after a load.
var _known_events: Dictionary = {}
## hall_index's last answer, with what it was worked out from: [entries, how
## many there were, the last of them, since, the answer]. Entries are only
## ever added, never changed, so while those hold the answer does too.
var _hall_index_kept: Array = []
## What the clerk last asked each person about, and when (Leads, dialog D3):
## person id -> {subject ("quest:<id>", "person:<id>", "keeping"...): how
## many entries the clerk held once their answer was heard}. An entry at or
## past that is new since the clerk asked.
var asked: Dictionary = {}
## The subjects someone told the clerk they had nothing new on, so they are
## off the sheet until something new comes in (SpentLines, dialog D5):
## person id -> {subject: how many entries the clerk held once it was heard}.
var dry: Dictionary = {}
## Person id -> the indices of the entries about them or from them, oldest
## first. Kept up as entries are added and built again after a load.
var _by_person: Dictionary = {}
## newest_subjects' last answer for each person: [how many entries there
## were, the answer]. Entries are only ever added, never changed.
var _new_kept: Dictionary = {}
## Event id -> the index of the first entry that told the clerk of it. Kept
## up as entries are added and built again after a load.
var _first_learned: Dictionary = {}


## The conditions on the clerk's file: holder id -> {condition uid: true}.
## A condition is the truth; whether the clerk knows of it is kept here.
var conditions_on_file: Dictionary = {}
## Those the file cannot name, such as something the infirmary found and
## could not put a name to: holder id -> {condition uid: true}.
var conditions_unnamed: Dictionary = {}


## Whether a condition is on the clerk's file. Something that is not one of
## anyone's conditions, such as the cause given for a death, is not.
func knows_condition(cond: Dictionary) -> bool:
	return cond.has("uid") and (conditions_on_file.get(cond.get("holder", ""), {}) as Dictionary).has(int(cond["uid"]))


## Whether the file can name it.
func condition_named(cond: Dictionary) -> bool:
	return not (cond.has("uid") and (conditions_unnamed.get(cond.get("holder", ""), {}) as Dictionary).has(int(cond["uid"])))


## Puts a condition on the clerk's file.
func file_condition(cond: Dictionary) -> void:
	if not cond.has("uid"):
		return
	var holder := str(cond.get("holder", ""))
	if not conditions_on_file.has(holder):
		conditions_on_file[holder] = {}
	conditions_on_file[holder][int(cond["uid"])] = true


## Takes it off the file.
func unfile_condition(cond: Dictionary) -> void:
	if cond.has("uid"):
		_drop(conditions_on_file, cond)


## A condition is gone, healed or cured: nothing is kept of it.
func forget_condition(cond: Dictionary) -> void:
	if cond.has("uid"):
		_drop(conditions_on_file, cond)
		_drop(conditions_unnamed, cond)


func _drop(from: Dictionary, cond: Dictionary) -> void:
	var holder := str(cond.get("holder", ""))
	if from.has(holder):
		(from[holder] as Dictionary).erase(int(cond["uid"]))
		if (from[holder] as Dictionary).is_empty():
			from.erase(holder)


func set_condition_filed(cond: Dictionary, on_file: bool) -> void:
	if on_file:
		file_condition(cond)
	else:
		unfile_condition(cond)


## Says whether the file can name a condition.
func name_condition(cond: Dictionary, named: bool) -> void:
	if not cond.has("uid"):
		return
	var holder := str(cond.get("holder", ""))
	if named:
		_drop(conditions_unnamed, cond)
	else:
		if not conditions_unnamed.has(holder):
			conditions_unnamed[holder] = {}
		conditions_unnamed[holder][int(cond["uid"])] = true


## Files what someone arrives with and does not hide.
func file_open_conditions(person: Person) -> void:
	for cond: Dictionary in person.conditions:
		if not bool(cond["hidden"]):
			file_condition(cond)


## The memories people have told the clerk of: person id -> {event id: true}.
## Someone does not bring up again what they have already told.
var memories_told: Dictionary = {}
const _NONE := {}
const _NO_ENTRIES := []


## The events this person has told the clerk their memory of: {event id:
## true}. Read it; never change it.
func told_by(person_id: String) -> Dictionary:
	return memories_told.get(person_id, _NONE)


func note_told(person_id: String, event_id: int) -> void:
	if not memories_told.has(person_id):
		memories_told[person_id] = {}
	memories_told[person_id][event_id] = true


func _add(entry: Dictionary) -> void:
	if not HOWS.has(str(entry["how"])):
		push_error("The clerk cannot learn something by \"%s\"; the ways are %s." % [entry["how"], ", ".join(PackedStringArray(HOWS))])
	entries.append(entry)
	_know(entry)


func _know(entry: Dictionary, index: int = -1) -> void:
	var at := entries.size() - 1 if index < 0 else index
	for event_id: Variant in entry["events"]:
		_known_events[int(event_id)] = bool(_known_events.get(int(event_id), false)) or entry["how"] != "rumour"
		if not _first_learned.has(int(event_id)):
			_first_learned[int(event_id)] = at
	var people: Array = (entry["about"] as Array).duplicate()
	if not str(entry.get("from", "")).is_empty() and not people.has(str(entry["from"])):
		people.append(str(entry["from"]))
	for id: Variant in people:
		if not _by_person.has(str(id)):
			_by_person[str(id)] = []
		(_by_person[str(id)] as Array).append(at)


func load_extra(_saved: Dictionary) -> void:
	_known_events.clear()
	_by_person.clear()
	_new_kept.clear()
	_first_learned.clear()
	for i: int in range(entries.size()):
		_know(entries[i], i)


## How many entries the clerk holds: what was learned from here on is new.
func count() -> int:
	return entries.size()


## The entries about this person or from them learned on or after a day,
## newest first, each as [its index, the entry] (Leads). Read them; never
## change them.
func of_person_since(person_id: String, since: int) -> Array:
	var out: Array = []
	var mine: Array = _by_person.get(person_id, _NO_ENTRIES)
	for j: int in range(mine.size() - 1, -1, -1):
		var entry: Dictionary = entries[int(mine[j])]
		if int(entry["day"]) < since:
			break
		out.append([int(mine[j]), entry])
	return out


## For each job and person the clerk has learned of along with this person,
## the newest entry to name it: {"quest:<id>" or "person:<id>": index}
## (Leads.new_since_asked). Kept while no entry is added.
func newest_subjects(person_id: String, journal: EventLog) -> Dictionary:
	var kept: Array = _new_kept.get(person_id, [])
	if not kept.is_empty() and int(kept[0]) == entries.size():
		return kept[1]
	var newest := {}
	for i: Variant in _by_person.get(person_id, _NO_ENTRIES):
		var entry: Dictionary = entries[int(i)]
		for event_id: Variant in entry["events"]:
			var event := journal.find(int(event_id))
			if not str(event.get("quest", "")).is_empty():
				newest["quest:" + str(event["quest"])] = int(i)
		for id: Variant in entry["about"]:
			if str(id) != person_id:
				newest["person:" + str(id)] = int(i)
		if str(entry.get("from", "")) != person_id and not str(entry.get("from", "")).is_empty():
			newest["person:" + str(entry["from"])] = int(i)
	_new_kept[person_id] = [entries.size(), newest]
	return newest


## Whether the clerk knows, other than by hearsay, of an event of one of these
## types on this job with this person in it, that they have not told the
## clerk of themselves (Leads: "Go on." after a job).
func knows_untold_on(person_id: String, quest_id: String, types: Array, journal: EventLog) -> bool:
	var told := told_by(person_id)
	for i: Variant in _by_person.get(person_id, _NO_ENTRIES):
		var entry: Dictionary = entries[int(i)]
		if entry["how"] == "heard" or entry["how"] == "rumour":
			continue
		for event_id: Variant in entry["events"]:
			if told.has(int(event_id)):
				continue
			var event := journal.find(int(event_id))
			if str(event.get("quest", "")) == quest_id and types.has(str(event.get("type", ""))) \
					and (event["people"] as Dictionary).has(person_id):
				return true
	return false


## Whether the clerk knows, other than by hearsay, of something these two
## were both in (Leads: "Go on." after a person).
func knows_both_in(person_id: String, other_id: String, journal: EventLog) -> bool:
	for i: Variant in _by_person.get(person_id, _NO_ENTRIES):
		var entry: Dictionary = entries[int(i)]
		if entry["how"] == "heard" or entry["how"] == "rumour":
			continue
		for event_id: Variant in entry["events"]:
			var people: Dictionary = journal.find(int(event_id)).get("people", {})
			if people.has(person_id) and people.has(other_id):
				return true
	return false


## Whether the clerk has seen or heard these two together other than on a
## job (events of the types in jobs): at a table, one naming the other, or
## something between them on file (Leads: "And the two of you?").
func knows_together(person_id: String, other_id: String, jobs: Array, journal: EventLog) -> bool:
	for i: Variant in _by_person.get(person_id, _NO_ENTRIES):
		var entry: Dictionary = entries[int(i)]
		if not (entry["about"] as Array).has(other_id) and str(entry.get("from", "")) != other_id:
			continue
		var events: Array = entry["events"]
		if events.is_empty() or entry["how"] == "heard" or entry["how"] == "overheard":
			return true
		for event_id: Variant in events:
			if not jobs.has(str(journal.find(int(event_id)).get("type", ""))):
				return true
	return false


## The clerk has asked this person about a subject, and heard the answer:
## what the clerk learns from here on is new on it.
func note_asked(person_id: String, subject: String) -> void:
	if subject.is_empty():
		return
	if not asked.has(person_id):
		asked[person_id] = {}
	asked[person_id][subject] = entries.size()


## Notes that they had nothing new on a subject (SpentLines): it is off
## their sheet until an entry at or past this one brings something new.
func note_dry(person_id: String, subject: String) -> void:
	if subject.is_empty():
		return
	if not dry.has(person_id):
		dry[person_id] = {}
	dry[person_id][subject] = entries.size()


## Where the clerk noted they had nothing new on a subject, or -1.
func dry_mark(person_id: String, subject: String) -> int:
	return int((dry.get(person_id, _NONE) as Dictionary).get(subject, -1))


## The entries about this person or from them at or past an index, newest
## first, each as [its index, the entry] (SpentLines). Read them; never change them.
func of_person_from(person_id: String, from_index: int) -> Array:
	var out: Array = []
	var mine: Array = _by_person.get(person_id, _NO_ENTRIES)
	for j: int in range(mine.size() - 1, -1, -1):
		if int(mine[j]) < from_index:
			break
		out.append([int(mine[j]), entries[int(mine[j])]])
	return out


## The first entry that is new on a subject since the clerk asked this
## person about it: 0 if never asked.
func asked_floor(person_id: String, subject: String) -> int:
	return int((asked.get(person_id, _NONE) as Dictionary).get(subject, 0))


## The clerk learns of an event as it is written: being there, or from the
## report of a quest.
func add_event(day: int, event: Dictionary, words: String) -> void:
	var about: Array[String] = []
	for id: Variant in event["people"]:
		if str(id) != EventLog.CLERK:
			about.append(str(id))
	var how := "report" if EventLog.is_reported(str(event["type"])) and not str(event["quest"]).is_empty() else "saw"
	_add({"day": day, "how": how, "from": "", "events": [int(event["id"])], "facts": [],
		"about": about, "conversation": "", "line": -1, "words": words})


## The clerk saw a group sitting together in the hall. An entry with no
## event and no conversation; about holds the group.
func add_seen(day: int, words: String, about: Array) -> void:
	var ids: Array = []
	for id: Variant in about:
		ids.append(str(id))
	_add({"day": day, "how": "saw", "from": "", "events": [], "facts": [], "about": ids,
		"conversation": "", "line": -1, "words": words})


## The clerk looked in on a room and saw someone at something (WAT-4). The
## words are the clerk's own, built from the truth; "from" is the room.
func add_watched(day: int, room: String, words: String, about: Array) -> void:
	var ids: Array = []
	for id: Variant in about:
		ids.append(str(id))
	_add({"day": day, "how": "watched", "from": room, "events": [], "facts": [], "about": ids,
		"conversation": "", "line": -1, "words": words})


## Someone said a line in a conversation. refs: {"events", "facts", "people"},
## and "rumour": true for a rumour they passed on, which is kept as one.
func add_heard(day: int, from_id: String, key: String, line_index: int, words: String, refs: Dictionary) -> void:
	if bool(refs.get("rumour", false)):
		add_rumour(day, from_id, key, line_index, words, refs)
		return
	var events: Array = []
	for id: Variant in refs.get("events", []):
		events.append(int(id))
	var facts: Array = []
	for id: Variant in refs.get("facts", []):
		facts.append(str(id))
	var about: Array = []
	for id: Variant in refs.get("people", []):
		about.append(str(id))
	var falling_out: Array = []
	for id: Variant in refs.get("falling_out", []):
		falling_out.append(str(id))
	_add({"day": day, "how": "heard", "from": from_id, "events": events, "facts": facts,
		"about": about, "conversation": key, "line": line_index, "words": words, "falling_out": falling_out})


## Someone passed on news of an event: in a chat (key and line_index name the
## line) or at a table the clerk overheard (line_index -1). from_id is whom
## the clerk had it from; words are as they said it.
func add_rumour(day: int, from_id: String, key: String, line_index: int, words: String, refs: Dictionary) -> void:
	var events: Array = []
	for id: Variant in refs.get("events", []):
		events.append(int(id))
	var about: Array = []
	for id: Variant in refs.get("people", []):
		about.append(str(id))
	_add({"day": day, "how": "rumour", "from": from_id, "events": events, "facts": [],
		"about": about, "conversation": key, "line": line_index, "words": words})


## The clerk overheard two people at a table. key is the overheard record's
## key; event_id is the exchange's event, or 0 for one that left no memory.
func add_overheard(day: int, key: String, about: Array, words: String, event_id: int) -> void:
	var ids: Array = []
	for id: Variant in about:
		ids.append(str(id))
	_add({"day": day, "how": "overheard", "from": "", "events": [event_id] if event_id > 0 else [], "facts": [],
		"about": ids, "conversation": key, "line": -1, "words": words})


## The index of the entry that first told the clerk of this event, or -1 if
## no entry has.
func first_learned(event_id: int) -> int:
	return int(_first_learned.get(event_id, -1))


## True if the clerk knows of this event.
func knows_event(event_id: int) -> bool:
	return _known_events.has(event_id)


## True if the clerk knows this event other than by rumour: saw it, has it on
## file, or was told it by someone who was there. The clerk's version of it
## is then the true one.
func knows_on_file(event_id: int) -> bool:
	return bool(_known_events.get(event_id, false))


## Entries that share any of these refs, newest first, leaving out the line
## itself (conversation key and index), if given.
func bearing_on(refs: Dictionary, key: String = "", line_index: int = -1) -> Array[Dictionary]:
	var events: Array = refs.get("events", [])
	var facts: Array = refs.get("facts", [])
	var people: Array = refs.get("people", [])
	var out: Array[Dictionary] = []
	for i: int in range(entries.size() - 1, -1, -1):
		var entry: Dictionary = entries[i]
		if entry["conversation"] == key and int(entry["line"]) == line_index and not key.is_empty():
			continue
		var shares := false
		for id: Variant in entry["events"]:
			if events.has(int(id)):
				shares = true
		for id: Variant in entry["facts"]:
			if facts.has(str(id)):
				shares = true
		for id: Variant in entry["about"]:
			if people.has(str(id)) and (entry["how"] == "heard" or entry["how"] == "overheard" or entry["how"] == "rumour" \
					or (entry["events"] as Array).is_empty()):
				shares = true
		if shares:
			out.append(entry)
	return out


# --- What the clerk knows, as questions -----------------------------------------
# Every reader asks one of these; none reads the entries itself. journal is
# the Journal, for the events an entry points at.


## How many times in the days after since the clerk refused this person's
## request for work.
func work_refusals(person_id: String, since: int, journal: EventLog) -> int:
	var count := 0
	for entry: Dictionary in entries:
		if int(entry["day"]) <= since:
			continue
		for event_id: Variant in entry["events"]:
			var event := journal.find(int(event_id))
			if event.get("type", "") == "asked_for_work" and (event["people"] as Dictionary).get(person_id, "") == "asked" \
					and str((event["facts"] as Dictionary).get("kind", "work")) == "work" \
					and str((event["facts"] as Dictionary).get("answer", "")).begins_with("refused"):
				count += 1
	return count


## Whether the clerk knows these two are together: one of them said so, or
## the clerk saw them married.
func knows_couple(a_id: String, b_id: String, journal: EventLog) -> bool:
	var key := Chemistry.pair_key(a_id, b_id)
	for entry: Dictionary in entries:
		if (entry["facts"] as Array).has("romance:" + key):
			return true
		for event_id: Variant in entry["events"]:
			var event := journal.find(int(event_id))
			if event.get("type", "") == "married" and (event["people"] as Dictionary).has(a_id) \
					and (event["people"] as Dictionary).has(b_id):
				return true
	return false


## The quests the clerk sent this person on, most recent first; a quest may
## be listed more than once.
func quests_sent_on(person_id: String, journal: EventLog) -> Array[String]:
	var out: Array[String] = []
	for i: int in range(entries.size() - 1, -1, -1):
		var entry: Dictionary = entries[i]
		if entry["how"] == "heard" or entry["how"] == "rumour":
			continue
		for event_id: Variant in entry["events"]:
			var event := journal.find(int(event_id))
			if event["type"] == "sent_out" and (event["people"] as Dictionary).get(person_id, "") == "member":
				out.append(str(event["quest"]))
	return out


## The quests the clerk sent each person on, in one pass: person id ->
## [quest ids], most recent first, each once.
func quests_sent_index(journal: EventLog) -> Dictionary:
	var out := {}
	for i: int in range(entries.size() - 1, -1, -1):
		var entry: Dictionary = entries[i]
		if entry["how"] == "heard" or entry["how"] == "rumour":
			continue
		for event_id: Variant in entry["events"]:
			var event := journal.find(int(event_id))
			if event.get("type", "") != "sent_out":
				continue
			for id: Variant in event["people"]:
				if event["people"][id] != "member":
					continue
				if not out.has(id):
					out[id] = []
				if not (out[id] as Array).has(event["quest"]):
					(out[id] as Array).append(event["quest"])
	return out


## Everyone the clerk has seen this person with, sent them out with, or
## heard them name, most recent first. It may list them, and others, more
## than once.
func people_linked_to(person_id: String, journal: EventLog) -> Array:
	var out: Array = []
	for i: int in range(entries.size() - 1, -1, -1):
		var entry: Dictionary = entries[i]
		var found: Array = []
		if (entry["how"] == "heard" or entry["how"] == "rumour") and entry["from"] == person_id:
			found = entry["about"]
		elif (entry["how"] == "overheard" or (entry["how"] == "saw" and (entry["events"] as Array).is_empty())) \
				and (entry["about"] as Array).has(person_id):
			found = entry["about"]
		elif entry["how"] != "heard" and entry["how"] != "rumour":
			for event_id: Variant in entry["events"]:
				var event := journal.find(int(event_id))
				var people: Dictionary = event["people"]
				if event["type"] == "sent_out" and people.get(person_id, "") == "member":
					found = people.keys()
		out.append_array(found)
	return out


## The news the clerk could pass on to this listener, newest learned first:
## the ids of tellable events the clerk knows, and of what the clerk made up
## (Inventions). Left out: news the clerk knows the listener was in (on file,
## or made up about them), news they told the clerk or the clerk told them,
## and the clerk's being caught out. At most `most` of them (all if -1).
func tellable_events(listener_id: String, beliefs: Beliefs, journal: EventLog, most: int = -1) -> Array[int]:
	var found: Array = []
	var skip := {}
	for i: int in range(entries.size() - 1, -1, -1):
		var entry: Dictionary = entries[i]
		var from_them: bool = (entry["how"] == "heard" or entry["how"] == "rumour") and entry["from"] == listener_id
		for event_id: Variant in entry["events"]:
			if from_them:
				skip[int(event_id)] = true
			else:
				found.append([int(entry["day"]), int(event_id)])
	for event: Dictionary in beliefs.unreal:
		if event.has("invention"):
			found.append([int(event["day"]), int(event["id"])])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for row: Dictionary in beliefs.of(listener_id):
		if row["from"] == EventLog.CLERK:
			skip[int(row["event"])] = true
	var out: Array[int] = []
	for pair: Array in found:
		if out.size() == most:
			break
		var event_id: int = pair[1]
		if skip.has(event_id):
			continue
		skip[event_id] = true
		var event := beliefs.unreal_event(event_id) if Beliefs.is_unreal(event_id) else journal.find(event_id)
		var type := str(event.get("type", ""))
		# Someone the clerk knows was there is told nothing; but what the
		# clerk has only by rumour may be told even to someone who was.
		var there := (event["people"] as Dictionary).has(listener_id) and (Beliefs.is_unreal(event_id) or knows_on_file(event_id))
		if EventLog.is_tellable(type) and type != "clerk_caught" and not there and not told_by(listener_id).has(event_id):
			out.append(event_id)
	return out


## The rumours the clerk knows this person holds, newest first: those they
## told the clerk, and those the clerk told them. Left out: what they were
## in, which they know rather than hold as a rumour, and their own account of
## it (own_account); and one the clerk has
## got them to disbelieve, or has set right from the file. At most `most`
## of them (all if -1).
func rumours_held_by(person_id: String, beliefs: Beliefs, journal: EventLog, most: int = -1) -> Array[int]:
	var out: Array[int] = []
	var rows: Array[Dictionary] = []
	for row: Dictionary in beliefs.of(EventLog.CLERK):
		if row["from"] == person_id and not own_account(person_id, int(row["event"]), beliefs):
			rows.append(row)
	for row: Dictionary in beliefs.of(person_id):
		if row["from"] == EventLog.CLERK:
			rows.append(row)
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["day"]) > int(b["day"]))
	for row: Dictionary in rows:
		if out.size() == most:
			break
		var event_id := int(row["event"])
		if out.has(event_id) or quashed_for_good(person_id, event_id, beliefs):
			continue
		if not Beliefs.is_unreal(event_id) and (journal.find(event_id).get("people", {}) as Dictionary).has(person_id):
			continue
		out.append(event_id)
	return out


## Whether this is their own account of something they were in, which the
## clerk holds from them: a story with them in it that never happened as told
## (a lie, Honesty). Not a rumour they hold, so not one to quash.
static func own_account(person_id: String, event_id: int, beliefs: Beliefs) -> bool:
	return Beliefs.is_unreal(event_id) and (beliefs.unreal_event(event_id).get("people", {}) as Dictionary).has(person_id)


## The lies the clerk could put to this person (Contradictions): their own
## accounts the clerk holds (Honesty.keep_lie) that someone else's account,
## or the file (record_against), says otherwise, oldest first. Each
## {"event": the lie, "source": whom the other account is from, or "",
## "file": whether the file says otherwise}. Read from the clerk's own rows
## and file only; a lie the clerk no longer believes is left out. find looks
## an adventurer up by id (Simulation.find_adventurer).
func contradictions_for(person_id: String, beliefs: Beliefs, journal: EventLog, find: Callable) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var seen := {}
	for row: Dictionary in beliefs.of(EventLog.CLERK):
		var lie := beliefs.unreal_event(int(row["event"]))
		if row["from"] != person_id or str(lie.get("lie_by", "")) != person_id or row.has("disbelieved") \
				or seen.has(int(lie["id"])):
			continue
		seen[int(lie["id"])] = true
		var source := other_account(lie, beliefs, journal)
		var by_file := record_against(lie, {}, journal, find)
		if not source.is_empty() or by_file:
			out.append({"event": int(lie["id"]), "source": source, "file": by_file})
	return out


## Whom the clerk last had another account of what this lie stands for from
## (the true event, or another story standing for it), one that differs from
## the lie: one has it happen and the other not, or a fact the lie speaks to
## is told otherwise. "" if nobody. Hall news, from nobody, names no one.
static func other_account(lie: Dictionary, beliefs: Beliefs, journal: EventLog) -> String:
	var true_id := int(lie["stands_for"])
	var accounts: Array[Dictionary] = [journal.find(true_id)]
	for event: Dictionary in beliefs.unreal:
		if int(event.get("stands_for", 0)) == true_id and event["id"] != lie["id"]:
			accounts.append(event)
	var found := ""
	var newest := -1
	for account: Dictionary in accounts:
		for row: Dictionary in beliefs.about(int(account.get("id", 0))):
			if row["knower"] != EventLog.CLERK or str(row["from"]).is_empty() or row["from"] == lie["lie_by"] \
					or row.has("disbelieved") or int(row["day"]) < newest:
				continue
			if _told_otherwise(lie, account, row["changes"]):
				found = str(row["from"])
				newest = int(row["day"])
	return found


## Whether an account (an event, as changed by what the teller had
## otherwise) differs from the lie, in what the lie speaks to.
static func _told_otherwise(lie: Dictionary, account: Dictionary, changes: Dictionary) -> bool:
	var denies := str(account["type"]) == Honesty.DENIAL
	if (str(lie["type"]) == Honesty.DENIAL) != denies:
		return true
	if denies:
		return false
	for fact: Variant in lie["said"]:
		var told: Variant = changes.get(fact, (account["facts"] as Dictionary).get(fact))
		if told != null and str(told) != str((lie["facts"] as Dictionary)[fact]):
			return true
	return false


## Whether the clerk has got this person to disbelieve it, or set them right
## from the file: marks the clerk put on their rows, so the clerk knows them.
static func quashed_for_good(person_id: String, event_id: int, beliefs: Beliefs) -> bool:
	return beliefs.ever_marked(person_id, event_id, "disbelieved") or beliefs.ever_marked(person_id, event_id, "corrected")


## The version of a rumour the clerk knows this person holds: what they told
## the clerk, or what the clerk told them, the newest. {} for the true one.
static func version_held(person_id: String, event_id: int, beliefs: Beliefs) -> Dictionary:
	var rows := beliefs.about(event_id)
	for i: int in range(rows.size() - 1, -1, -1):
		var row: Dictionary = rows[i]
		if (row["knower"] == person_id and row["from"] == EventLog.CLERK) \
				or (row["knower"] == EventLog.CLERK and row["from"] == person_id):
			return row["changes"]
	return {}


## Whether the clerk holds a file record that contradicts this version of
## an event (design 2.4): for a real event, any change from the truth, when
## the clerk has it on file. For a lie (Honesty.keep_lie), the true event on
## file: one that denies it, or a fact it speaks to that the file has
## otherwise. For anything else that never happened: an exam on file, a
## filing that has them still on the roster, a file that has the one hurt
## sound, or a debrief sheet for the job, none of which shows it. find
## looks an adventurer up by id (Simulation.find_adventurer).
func record_against(event: Dictionary, changes: Dictionary, journal: EventLog, find: Callable) -> bool:
	var event_id := int(event["id"])
	if event.has("lie_by"):
		var true_id := int(event.get("stands_for", 0))
		if true_id == 0 or not knows_on_file(true_id):
			return false
		var on_file: Dictionary = journal.find(true_id).get("facts", {})
		return str(event["type"]) == Honesty.DENIAL or (event["said"] as Array).any(func(fact: Variant) -> bool:
			return on_file.has(fact) and str(on_file[fact]) != str((event["facts"] as Dictionary)[fact]))
	if not Beliefs.is_unreal(event_id):
		return not changes.is_empty() and knows_on_file(event_id)
	var people: Dictionary = event["people"]
	for id: Variant in people:
		match [str(event["type"]), str(people[id])]:
			["sat_exam", "sat"]:
				return not _on_file_as(event, journal)
			["left_guild", "left"]:
				var person: Adventurer = find.call(str(id))
				return person != null and person.on_roster
			["hurt", "hurt"]:
				return (conditions_on_file.get(str(id), {}) as Dictionary).is_empty()
	var quest := str(event["quest"])
	if quest.is_empty():
		return false
	for entry: Dictionary in entries:
		if entry["how"] != "report":
			continue
		for known_id: Variant in entry["events"]:
			if str(journal.find(int(known_id)).get("quest", "")) == quest:
				return not _on_file_as(event, journal)
	return false


## Whether the clerk has on file a real event like this one: the same type
## and job, everyone in it in the same part, and the same facts.
func _on_file_as(event: Dictionary, journal: EventLog) -> bool:
	for known_id: Variant in _known_events:
		if not _known_events[known_id] or Beliefs.is_unreal(int(known_id)):
			continue
		var known := journal.find(int(known_id))
		if known.get("type", "") != event["type"] or known.get("quest", "") != event["quest"]:
			continue
		var people: Dictionary = event["people"]
		var facts: Dictionary = event["facts"]
		if people.keys().all(func(id: Variant) -> bool: return (known["people"] as Dictionary).get(id, "") == people[id]) \
				and facts.keys().all(func(fact: Variant) -> bool: return str((known["facts"] as Dictionary).get(fact, "")) == str(facts[fact])):
			return true
	return false


## What the clerk has seen of someone on looking in on a room, newest first:
## [{"day", "room", "words"}].
func watched_of(person_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i: int in range(entries.size() - 1, -1, -1):
		var entry: Dictionary = entries[i]
		if str(entry["how"]) == "watched" and (entry["about"] as Array).has(person_id):
			out.append({"day": int(entry["day"]), "room": str(entry["from"]), "words": str(entry["words"])})
	return out


## The fallings-out the clerk knows of for this person: {"with": ids, oldest
## first, from an argument overheard or a name they gave as not to go out
## with; "settled": {id: true} for those the clerk saw patched up}.
func fallings_out_of(person_id: String, journal: EventLog) -> Dictionary:
	var with: Array = []
	var settled := {}
	for entry: Dictionary in entries:
		var others: Array = []
		for event_id: Variant in entry["events"]:
			var event := journal.find(int(event_id))
			var facts: Dictionary = event.get("facts", {})
			if event.get("type", "") == "hall_exchange" and str(facts.get("interaction", "")) == "argument" \
					and entry["how"] == "overheard" and (entry["about"] as Array).has(person_id):
				others = entry["about"]
			if event.get("type", "") == "mediated" and bool(facts.get("worked", false)) \
					and (event["people"] as Dictionary).get(person_id, "") == "asked":
				settled[str(facts.get("with", ""))] = true
		if entry["how"] == "heard" and entry["from"] == person_id:
			others = entry.get("falling_out", [])
		with.append_array(others)
	return {"with": with, "settled": settled}


## Who this person was seen sitting with since a day, and how often:
## other id -> times.
func company_of(person_id: String, since: int) -> Dictionary:
	var counts := {}
	for entry: Dictionary in entries:
		if entry["how"] != "saw" or not (entry["events"] as Array).is_empty() or int(entry["day"]) < since:
			continue
		var about: Array = entry["about"]
		if not about.has(person_id):
			continue
		for other_id: Variant in about:
			if other_id != person_id:
				counts[other_id] = int(counts.get(other_id, 0)) + 1
	return counts


## For everyone at once, in one pass: {"company": id -> what company_of
## gives since that day, "seen": id -> what watched_of gives}. Someone named
## twice in one entry is counted once, as asking alone counts them. The
## answer is kept, and given again until an entry is added or since moves:
## read it, never change it.
func hall_index(since: int) -> Dictionary:
	# The view asks after every action, and most actions add nothing here.
	var last: Variant = entries.back() if not entries.is_empty() else null
	var kept := _hall_index_kept
	if not kept.is_empty() and is_same(kept[0], entries) and kept[1] == entries.size() and is_same(kept[2], last) \
			and kept[3] == since:
		return kept[4]
	var company := {}
	var seen := {}
	# Newest first, for the seen rows; the company counts do not mind the order.
	for i: int in range(entries.size() - 1, -1, -1):
		var entry: Dictionary = entries[i]
		var how := str(entry["how"])
		if how == "saw":
			if not (entry["events"] as Array).is_empty() or int(entry["day"]) < since:
				continue
			var about: Array = entry["about"]
			var counted := {}
			for id: Variant in about:
				if counted.has(str(id)):
					continue
				counted[str(id)] = true
				var counts: Dictionary = company.get(str(id), {})
				for other_id: Variant in about:
					if other_id != id:
						counts[other_id] = int(counts.get(other_id, 0)) + 1
				company[str(id)] = counts
		elif how == "watched":
			var counted := {}
			for id: Variant in entry["about"]:
				if counted.has(str(id)):
					continue
				counted[str(id)] = true
				var rows: Array = seen.get(str(id), [])
				rows.append({"day": int(entry["day"]), "room": str(entry["from"]), "words": str(entry["words"])})
				seen[str(id)] = rows
	var out := {"company": company, "seen": seen}
	_hall_index_kept = [entries, entries.size(), last, since, out]
	return out


## The clerk's file wording for an event, from its type's record
## (data/events/). An event with a "where" fact, such as a death in the
## infirmary, reads the wording for that place when the record has one (A5).
static func describe(event: Dictionary, wording: Dictionary, names: Dictionary, quest_titles: Dictionary,
		data: GameData) -> String:
	var type := str(event["type"])
	var facts: Dictionary = event["facts"]
	var file := EventLog.file_of(type)
	var template := str(file.get("wording", type))
	var by_place: Variant = file.get("wording_by_place", {})
	if facts.has("where") and by_place is Dictionary and (by_place as Dictionary).has(str(facts["where"])):
		template = str(by_place[str(facts["where"])])
	var values := {
		"people": _names_in(event, str(file.get("subject", "")), names),
		"other": _names_in(event, str(file.get("other", "")), names),
		"quest": str(quest_titles.get(str(event["quest"]), "a job")),
		"tier": str(facts.get("tier_name", "")).to_lower(),
		"condition": str(facts.get("condition", "")).to_lower(),
		"answer": str((wording.get("answers", {}) as Dictionary).get(str(facts.get("answer", "")), "")),
		"item": str(facts.get("item", "kit")),
		"tag": data.tag_label(str(facts.get("tag", ""))).to_lower() if facts.has("tag") and data.tags.has(str(facts["tag"])) else "",
	}
	for key: String in FACT_BLANKS:
		values[key] = str(facts.get(key, ""))
	var out := template
	for key: String in values:
		out = out.replace("{%s}" % key, str(values[key]))
	return out


## The names of everyone who played this part, joined into a phrase.
static func _names_in(event: Dictionary, part: String, names: Dictionary) -> String:
	var found: Array[String] = []
	for id: Variant in event["people"]:
		if str(event["people"][id]) == part:
			found.append(str(names.get(str(id), id)))
	if found.is_empty():
		return "someone"
	if found.size() == 1:
		return found[0]
	return "%s and %s" % [", ".join(PackedStringArray(found.slice(0, found.size() - 1))), found[found.size() - 1]]


func snapshot() -> Dictionary:
	return SaveState.write(self)
