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

const HOWS: Array[String] = ["saw", "report", "heard", "file", "overheard"]
## Events the clerk learns from a debrief report rather than being there,
## when they happened on a quest. The same events in the guild, such as a
## death in a bed or a hurt in an exam, the clerk saw (A6).
const REPORTED: Array[String] = ["pressed_on", "took_the_blow", "hurt", "died", "found_dread", "quest_returned", "rescued"]
## For the file's wording: the part of whoever the event is mainly about,
## and of the other side, for {people} and {other}.
const MAIN_PART := {
	"signed_on": "signed", "turned_away": "turned_away", "filed": "filed", "sent_out": "member",
	"pressed_on": "pressed_on", "took_the_blow": "shielded", "hurt": "hurt", "died": "died",
	"found_dread": "faced", "rose_a_rank": "grew", "quest_returned": "member", "rescued": "rescued",
	"marked_missing": "missing", "marked_dead": "marked_dead", "came_back": "came_back", "asked_for_work": "asked",
	"kit_seen_to": "kit_owner", "pay_carried_home": "sender", "sat_exam": "sat", "left_guild": "left",
	"story_scene": "told", "confided": "confided", "pressed_hard": "pressed", "relation_changed": "party",
	"mediated": "asked", "married": "spouse", "retired": "retired",
	"promise_made": "promised", "promise_kept": "promised", "promise_broken": "promised", "farewell": "leaving",
	"condition_found": "found", "treated": "treated", "overruled_infirmary": "signed_fit", "condition_worsened": "worsened",
	"sent_to_room": "sent", "refused_room": "refused", "attribute_tested": "tested",
	"trained_week": "trained", "drill_run": "drilled", "chartered": "chartered",
	"reading_taken": "read",
}
const OTHER_PART := {"took_the_blow": "spared", "rescued": "rescuer", "relation_changed": "party", "mediated": "about",
	"retired": "spouse", "trained_week": "sparred"}

## What kind of thing each variable is (FieldKinds): the world now, what
## happened, the clerk's own record, content, work in progress, and so on.
const FIELD_KINDS := {
	"entries": "clerk",
}

var entries: Array[Dictionary] = []


## The clerk learns of an event as it is written: being there, or from the
## report of a quest.
func add_event(day: int, event: Dictionary, words: String) -> void:
	var about: Array[String] = []
	for id: Variant in event["people"]:
		if str(id) != EventLog.CLERK:
			about.append(str(id))
	var how := "report" if REPORTED.has(str(event["type"])) and not str(event["quest"]).is_empty() else "saw"
	entries.append({"day": day, "how": how, "from": "", "events": [int(event["id"])], "facts": [],
		"about": about, "conversation": "", "line": -1, "words": words})


## The clerk saw a group sitting together in the hall. An entry with no
## event and no conversation; about holds the group.
func add_seen(day: int, words: String, about: Array) -> void:
	var ids: Array = []
	for id: Variant in about:
		ids.append(str(id))
	entries.append({"day": day, "how": "saw", "from": "", "events": [], "facts": [], "about": ids,
		"conversation": "", "line": -1, "words": words})


## The clerk looked in on a room and saw someone at something (WAT-4). The
## words are the clerk's own, built from the truth; "from" is the room.
func add_watched(day: int, room: String, words: String, about: Array) -> void:
	var ids: Array = []
	for id: Variant in about:
		ids.append(str(id))
	entries.append({"day": day, "how": "watched", "from": room, "events": [], "facts": [], "about": ids,
		"conversation": "", "line": -1, "words": words})


## Someone said a line in a conversation. refs: {"events", "facts", "people"}.
func add_heard(day: int, from_id: String, key: String, line_index: int, words: String, refs: Dictionary) -> void:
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
	entries.append({"day": day, "how": "heard", "from": from_id, "events": events, "facts": facts,
		"about": about, "conversation": key, "line": line_index, "words": words, "falling_out": falling_out})


## The clerk overheard two people at a table. key is the overheard record's
## key; event_id is the exchange's event, or 0 for one that left no memory.
func add_overheard(day: int, key: String, about: Array, words: String, event_id: int) -> void:
	var ids: Array = []
	for id: Variant in about:
		ids.append(str(id))
	entries.append({"day": day, "how": "overheard", "from": "", "events": [event_id] if event_id > 0 else [], "facts": [],
		"about": ids, "conversation": key, "line": -1, "words": words})


## True if the clerk knows of this event.
func knows_event(event_id: int) -> bool:
	for entry: Dictionary in entries:
		if (entry["events"] as Array).has(event_id):
			return true
	return false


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
			if people.has(str(id)) and (entry["how"] == "heard" or entry["how"] == "overheard" or (entry["events"] as Array).is_empty()):
				shares = true
		if shares:
			out.append(entry)
	return out


## The clerk's file wording for an event, from generic.json's "file" templates.
## An event with a "where" fact, such as a death in the infirmary, reads the
## template "<type>_<where>" when there is one, and "<type>" when not (A5).
static func describe(event: Dictionary, wording: Dictionary, names: Dictionary, quest_titles: Dictionary,
		data: GameData) -> String:
	var type := str(event["type"])
	var facts: Dictionary = event["facts"]
	var templates: Dictionary = wording.get("file", {})
	var template := str(templates.get(type, type))
	if facts.has("where") and templates.has("%s_%s" % [type, facts["where"]]):
		template = str(templates["%s_%s" % [type, facts["where"]]])
	var values := {
		"people": _names_in(event, str(MAIN_PART.get(type, "")), names),
		"other": _names_in(event, str(OTHER_PART.get(type, "")), names),
		"quest": str(quest_titles.get(str(event["quest"]), "a job")),
		"tier": str(facts.get("tier_name", "")).to_lower(),
		"condition": str(facts.get("condition", "")).to_lower(),
		"rank": str(facts.get("rank", "")),
		"class": str(facts.get("class", "")),
		"field": str(facts.get("field", "")),
		"filed": str(facts.get("filed", "")),
		"answer": str((wording.get("answers", {}) as Dictionary).get(str(facts.get("answer", "")), "")),
		"item": str(facts.get("item", "kit")),
		"title": str(facts.get("title", "")),
		"tag": data.tag_label(str(facts.get("tag", ""))).to_lower() if facts.has("tag") and data.tags.has(str(facts["tag"])) else "",
		"words": str(facts.get("words", "")),
		"band": str(facts.get("band", "")),
	}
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
