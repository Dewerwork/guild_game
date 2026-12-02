class_name EventLog
extends RefCounted
## Everything that has happened in the campaign, written once as it really
## happened and never changed or removed afterwards. Hard facts (who was
## there, deaths, what is on the guild's paperwork) live here, so nothing can
## drift them. Each person keeps their own memory of an event (see Memory).
##
## An event is a plain Dictionary:
##   {"id": int, "day": int, "type": String, "size": 1 to 5,
##    "people": {person id: their part, ...},   "clerk" is the clerk's id
##    "quest": quest id or "", "facts": {...},
##    "witnesses": [person ids who were there],
##    "clerk_knows": bool}
## Everyone in people and witnesses forms a memory of it. A witness who is
## not in people takes the part "saw".

const CLERK := "clerk"

## Every event type, with the parts people can play in it. The clerk's parts
## are listed in CLERK_PARTS; everyone else's need an appraisal.
const TYPES := {
	"signed_on": ["signed", "signed_them"],
	"turned_away": ["turned_away", "walked_out", "turned_them_away"],
	"filed": ["filed", "filed_them"],
	"sent_out": ["member", "sent_them"],
	"pressed_on": ["pressed_on", "member"],
	"took_the_blow": ["shielded", "spared"],
	"hurt": ["hurt", "saw"],
	"died": ["died", "saw", "in_hall"],
	"found_dread": ["faced"],
	"rose_a_rank": ["grew"],
	"quest_returned": ["member", "debriefed"],
	"rescued": ["rescued", "rescuer", "debriefed"],
	"marked_missing": ["missing", "marked_them"],
	"marked_dead": ["marked_dead", "marked_them", "in_hall"],
	"came_back": ["came_back", "took_them_back", "in_hall"],
	"asked_for_work": ["asked", "answered"],
	"kit_seen_to": ["kit_owner", "saw_to_it"],
	"pay_carried_home": ["sender", "carried_it"],
	"sat_exam": ["sat", "ordered_exam"],
	"left_guild": ["left", "in_hall"],
	"story_scene": ["told", "with", "heard"],
	"confided": ["confided", "heard"],
	"pressed_hard": ["pressed", "pressed_them"],
	"relation_changed": ["party"],
	"hall_exchange": ["banterer", "talker", "teaser", "teased", "arguer", "comforter", "comforted", "mentor", "pupil",
		"rival", "courter", "sitter", "saw"],
	"mediated": ["asked", "about", "mediated"],
	"courting": ["approached", "approached_by"],
	"became_couple": ["partner"],
	"married": ["spouse", "in_hall"],
	"broke_up": ["left_them", "was_left"],
	"jealous": ["jealous", "of", "with"],
	"retired": ["retired", "spouse"],
	"promise_made": ["promised", "promised_them"],
	"promise_kept": ["promised", "promised_them"],
	"promise_broken": ["promised", "promised_them"],
	"farewell": ["leaving", "heard"],
	# The Infirmary (step A brief, section 5). Staff are named in facts ("by"),
	# not as people, until staff join the social simulation (A9).
	"condition_found": ["found", "had_them_seen"],
	"treated": ["treated", "had_them_treated"],
	"overruled_infirmary": ["signed_fit", "signed_them_fit"],
	"sent_to_room": ["sent", "sent_them"],
	"refused_room": ["refused", "was_refused"],
	"condition_worsened": ["worsened"],
	# Attribute tests (R4). The proctor is named in facts, not as people (G2).
	"attribute_tested": ["tested", "ordered_test"],
	# Training (R5): the trainee, and a sparring partner. The instructor is
	# named in facts (G2).
	"trained_week": ["trained", "sparred"],
	# Party drills and charters (R6). Jory is named in facts (G2).
	"drill_run": ["drilled"],
	"chartered": ["chartered"],
	# The Magic Room (R7). Hester is named in facts (G2).
	"reading_taken": ["read", "ordered_reading"],
}
## Parts only the clerk plays. The clerk forms no memories.
const CLERK_PARTS: Array[String] = [
	"signed_them", "turned_them_away", "filed_them", "sent_them", "debriefed", "marked_them",
	"took_them_back", "answered", "saw_to_it", "carried_it", "ordered_exam", "heard", "pressed_them", "mediated",
	"promised_them", "had_them_seen", "had_them_treated", "signed_them_fit", "was_refused",
	"ordered_test", "ordered_reading",
]
## What happened on the road, told when someone is asked about a quest.
const INCIDENTS: Array[String] = ["pressed_on", "took_the_blow", "hurt", "died", "found_dread", "rescued"]
## Parts nobody lives to remember.
const UNREMEMBERED_PARTS: Array[String] = ["died"]
## Parts for someone who saw it happen to someone else, rather than lived it.
const SEEN_PARTS: Array[String] = ["saw", "in_hall"]
## For events that happen to one person and are seen by others: the part of
## the one it happened to. A witness's feeling about it follows how much they
## like that person.
const MAIN_PART := {
	"hurt": "hurt", "died": "died", "marked_dead": "marked_dead", "came_back": "came_back",
	"left_guild": "left", "story_scene": "told", "married": "spouse",
}
## For events between two people: from each side, the part of the other.
const OTHER_PART := {
	"took_the_blow": {"shielded": "spared", "spared": "shielded"},
	"rescued": {"rescued": "rescuer", "rescuer": "rescued"},
	"relation_changed": {"party": "party"},
	"hall_exchange": {"banterer": "banterer", "talker": "talker", "teaser": "teased", "teased": "teaser", "arguer": "arguer",
		"comforter": "comforted", "comforted": "comforter", "mentor": "pupil", "pupil": "mentor", "rival": "rival",
		"courter": "courter", "sitter": "sitter"},
	"mediated": {"asked": "about", "about": "asked"},
	"courting": {"approached": "approached_by", "approached_by": "approached"},
	"became_couple": {"partner": "partner"},
	"married": {"spouse": "spouse"},
	"broke_up": {"left_them": "was_left", "was_left": "left_them"},
	"jealous": {"jealous": "of", "of": "jealous", "with": "jealous"},
	"retired": {"retired": "spouse", "spouse": "retired"},
}

## What kind of thing each variable is (FieldKinds): the world now, what
## happened, the clerk's own record, content, work in progress, and so on.
const FIELD_KINDS := {
	"events": "then", "_by_type": "derived", "_by_person": "derived",
}
## The variables a save leaves out, and why (SaveState).
const SAVE_SKIP := {"_by_type": SaveState.DERIVED, "_by_person": SaveState.DERIVED}

var events: Array[Dictionary] = []
## Type -> the ids of its events, and person id -> the ids of the events they
## had a part in, each in the order they happened. Kept up as events are
## written and built again after a load.
var _by_type: Dictionary = {}
var _by_person: Dictionary = {}


## Writes an event and returns its id. people is {id: part} in the order the
## parts were played; witnesses are ids in order. Both are copied.
func write(day: int, type: String, size: int, people: Dictionary, facts: Dictionary = {},
		witnesses: Array = [], quest_id: String = "", clerk_knows: bool = true) -> int:
	if not TYPES.has(type):
		push_error("Unknown event type %s." % type)
	var listed: Array[String] = []
	for id: Variant in witnesses:
		if not listed.has(str(id)):
			listed.append(str(id))
	var event := {
		"id": events.size() + 1,
		"day": day,
		"type": type,
		"size": clampi(size, 1, 5),
		"people": people.duplicate(),
		"quest": quest_id,
		"facts": facts.duplicate(true),
		"witnesses": listed,
		"clerk_knows": clerk_knows,
	}
	events.append(event)
	_index(event)
	return int(event["id"])


func _index(event: Dictionary) -> void:
	var type := str(event["type"])
	if not _by_type.has(type):
		_by_type[type] = [] as Array[int]
	(_by_type[type] as Array).append(int(event["id"]))
	for id: Variant in event["people"]:
		if not _by_person.has(id):
			_by_person[id] = [] as Array[int]
		(_by_person[id] as Array).append(int(event["id"]))


## After a load: the indexes are built again from the events.
func load_extra(_saved: Dictionary) -> void:
	_by_type.clear()
	_by_person.clear()
	for event: Dictionary in events:
		_index(event)


## Every event of a type, in the order they happened.
func of_type(type: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: int in _by_type.get(type, []):
		out.append(events[id - 1])
	return out


## Every event someone had a part in (not as a witness), in order; of one
## type, if given.
func with(person_id: String, type: String = "") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: int in _by_person.get(person_id, []):
		if type.is_empty() or str(events[id - 1]["type"]) == type:
			out.append(events[id - 1])
	return out


## Every event after a day, in order. Events are written in day order, so
## this reads back from the end and no further.
func after(day: int) -> Array[Dictionary]:
	var start := events.size()
	while start > 0 and int(events[start - 1]["day"]) > day:
		start -= 1
	return events.slice(start)


## The event with this id, or {}. Read it; never change it.
func find(event_id: int) -> Dictionary:
	if event_id < 1 or event_id > events.size():
		return {}
	return events[event_id - 1]


## The part this person played, or "saw" for a witness, or "" if neither.
static func part_of(event: Dictionary, person_id: String) -> String:
	var people: Dictionary = event["people"]
	if people.has(person_id):
		return str(people[person_id])
	if (event["witnesses"] as Array).has(person_id):
		return "saw"
	return ""


## Everyone who forms a memory of it, in order: people (but not the clerk), then witnesses.
static func rememberers(event: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for id: Variant in event["people"]:
		if str(id) != CLERK and not CLERK_PARTS.has(str(event["people"][id])):
			out.append(str(id))
	for id: Variant in event["witnesses"]:
		if not out.has(str(id)) and str(id) != CLERK:
			out.append(str(id))
	return out


## "lived" for someone it happened to, "saw" for a witness.
static func via_for(part: String) -> String:
	return "saw" if SEEN_PARTS.has(part) else "lived"


## Who this person would think of when they think of the event: the one it
## happened to, for a witness; the other side, for an event between two people.
static func subjects_for(event: Dictionary, person_id: String) -> Array[String]:
	var part := part_of(event, person_id)
	var type := str(event["type"])
	var wanted := ""
	if SEEN_PARTS.has(part) or (type == "story_scene" and part == "with"):
		wanted = str(MAIN_PART.get(type, ""))
	elif OTHER_PART.has(type):
		wanted = str((OTHER_PART[type] as Dictionary).get(part, ""))
	var out: Array[String] = []
	if wanted.is_empty():
		return out
	for id: Variant in event["people"]:
		if str(event["people"][id]) == wanted and str(id) != person_id:
			out.append(str(id))
	return out


func snapshot() -> Dictionary:
	return SaveState.write(self)
