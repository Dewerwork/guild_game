class_name Beliefs
extends RefCounted
## What people believe about events they were not part of, or were told
## differently (architecture 2.4). Every belief is about an event:
##
##   {"knower": person id, or "clerk",
##    "event": the id of the event it is about,
##    "how": one of HOWS, "from": who they had it from, or "",
##    "day": the day they learned it,
##    "changes": {soft fact: as this knower has it},
##    "truth": {the same facts: as they really are}}
##
## and, once the clerk has tried to quash it (Quash), on every row of that
## knower's about that event: "disbelieved": day (they no longer believe
## it, and pass it on no more), "dropped": day (they still believe it, and
## pass it on no more), "urged": day (asked to drop it, they will pass it on
## once more; "urged_told" once they have), "denied_failed": how many
## denials have failed. A correction from the clerk is a new row with
## "corrected": true.
##
## Being there means knowing: nobody has a row for an event they played a
## part in or saw. Rows are for hearsay, and for what someone was told.
##
## Hard facts never drift (MEM-8). A belief may differ from the truth only
## in facts its event's type marks soft (EventLog.is_soft); add() refuses
## anything else. The truth is always kept beside what was told (HON-4).
##
## Something told that never happened at all is an unreal event: kept here
## in the shape of an event, never in the Journal, with the id of the true
## event it stands in for, if there is one.

## The ways a belief is come by: news the whole hall had, something the
## clerk was told, a rumour passed from one person to another (Gossip), and
## a lie: the liar's own row for a lie they tell (Honesty.keep_lie), or,
## from the clerk, a version the clerk told knowing better (KinVisits).
const HOWS: Array[String] = ["hearsay", "told", "gossip", "lie"]
## Unreal events take ids from here up, which the Journal never reaches.
const UNREAL_FROM := 1000000000
## The marks Quash puts on a knower's rows (mark()).
const MARKS: Array[String] = ["disbelieved", "dropped", "urged", "urged_told", "denied_failed", "corrected"]

## What kind of thing each variable is (FieldKinds).
const FIELD_KINDS := {
	"rows": "then", "unreal": "then", "_by_knower": "derived", "_by_event": "derived", "_newest": "derived", "_known": "derived",
}
## The variables a save leaves out, and why (SaveState).
const SAVE_SKIP := {"_by_knower": SaveState.DERIVED, "_by_event": SaveState.DERIVED, "_newest": SaveState.DERIVED, "_known": SaveState.DERIVED}
## What known_by gives for someone who knows nothing.
const NOTHING := {}

## Every belief, in the order it was come by. Read these through the
## questions below; add to them only through add().
var rows: Array[Dictionary] = []
## The unreal events, oldest first, in the shape of an event: {"id", "day",
## "type", "size", "people", "facts", "quest", "witnesses", "stands_for": the
## true event's id, or 0}, and for one the clerk made up (Inventions),
## "invention": its template's id, "about": whom it is about, "with": the
## person or quest it names, or "". A lie (Honesty.keep_lie) has "lie_by":
## the liar, "said": the facts it speaks to, and "said_parts": for a fact
## that is a table, which entries it speaks to.
var unreal: Array[Dictionary] = []
## Knower -> indexes into rows, and event id -> indexes into rows. Kept up
## as rows are added and built again after a load.
var _by_knower: Dictionary = {}
var _by_event: Dictionary = {}
## Event id -> {knower: the index of their newest row about it}, so whether
## someone knows something, and what they believe now, is one look-up: the
## town's talk asks it of every memory at every meeting.
var _newest: Dictionary = {}
## Knower -> {event id: true} for everything they hold a belief about, so a
## meeting can pass over what the listener knows with one look-up an item.
var _known: Dictionary = {}


## Adds a belief about an event (the Journal's, or an unreal one) and
## returns true. changes is how the knower has its soft facts, and truth how
## those facts really are. A change to a hard fact is refused, with an error.
func add(knower: String, event: Dictionary, how: String, from: String, day: int, changes: Dictionary = {},
		truth: Dictionary = {}) -> bool:
	if not HOWS.has(how):
		push_error("Nobody comes to believe something by \"%s\"; the ways are %s." % [how, ", ".join(PackedStringArray(HOWS))])
		return false
	var type := str(event.get("type", ""))
	for fact: Variant in changes:
		if not EventLog.is_soft(type, str(fact)):
			push_error("%s is a hard fact of a %s: nobody can come to believe it otherwise." % [fact, type])
			return false
	rows.append({"knower": knower, "event": int(event["id"]), "how": how, "from": from, "day": day,
		"changes": changes.duplicate(true), "truth": truth.duplicate(true)})
	_index(rows.size() - 1)
	return true


## As add(), unless this knower already has this very belief from this
## teller: asking twice is not being told twice.
func add_once(knower: String, event: Dictionary, how: String, from: String, day: int, changes: Dictionary = {},
		truth: Dictionary = {}) -> bool:
	for at: int in _by_event.get(int(event["id"]), []):
		var row: Dictionary = rows[at]
		if row["knower"] == knower and row["how"] == how and row["from"] == from and row["changes"] == changes:
			return false
	return add(knower, event, how, from, day, changes, truth)


## A rumour passing from teller to listener: the one way gossip adds a row.
## changes is the listener's version of the soft facts, truth their true values.
func tell(teller: String, listener: String, event: Dictionary, day: int, changes: Dictionary = {},
		truth: Dictionary = {}) -> bool:
	return add(listener, event, "gossip", teller, day, changes, truth)


## The clerk sets someone right from the file: a new row in the file's
## version, from the clerk, which they pass on in place of what they had.
func correct(knower: String, event: Dictionary, day: int, changes: Dictionary, truth: Dictionary) -> bool:
	if not add(knower, event, "gossip", EventLog.CLERK, day, changes, truth):
		return false
	rows[rows.size() - 1]["corrected"] = true
	return true


## News the whole hall has of an event: everyone in it as "in_hall" was not
## there, and knows of it by hearsay.
func note_hall_news(event: Dictionary, day: int) -> void:
	for id: Variant in event["people"]:
		if str(event["people"][id]) == "in_hall":
			add(str(id), event, "hearsay", "", day)


## Keeps an unreal event and returns it: something said to have happened
## that did not. stands_for is the id of the true event it replaces, or 0
## for something made up whole.
## extra is kept on the event too (an invention's template, about and with).
func add_unreal(day: int, type: String, people: Dictionary, facts: Dictionary, stands_for: int = 0,
		size: int = 2, quest: String = "", extra: Dictionary = {}) -> Dictionary:
	if not EventLog.TYPES.has(type):
		push_error("Unknown event type %s." % type)
	var event := {"id": UNREAL_FROM + unreal.size(), "day": day, "type": type, "size": size, "people": people.duplicate(),
		"facts": facts.duplicate(true), "quest": quest, "witnesses": [], "stands_for": stands_for}
	event.merge(extra.duplicate(true))
	unreal.append(event)
	return event


static func is_unreal(event_id: int) -> bool:
	return event_id >= UNREAL_FROM


## The unreal event with this id, or {}.
func unreal_event(event_id: int) -> Dictionary:
	var at := event_id - UNREAL_FROM
	return unreal[at] if at >= 0 and at < unreal.size() else {}


## The id of the true event an unreal one stands in for, or 0.
func truth_of(event_id: int) -> int:
	return int(unreal_event(event_id).get("stands_for", 0))


## Everything this knower believes, oldest first.
func of(knower: String) -> Array[Dictionary]:
	return _rows_at(_by_knower.get(knower, []))


## Every belief about this event, oldest first.
func about(event_id: int) -> Array[Dictionary]:
	return _rows_at(_by_event.get(event_id, []))


## This knower's newest belief about this event, or {}.
func latest(knower: String, event_id: int) -> Dictionary:
	var by_knower: Variant = _newest.get(event_id)
	var at: Variant = (by_knower as Dictionary).get(knower) if by_knower != null else null
	return rows[at] if at != null else {}


## Who this knower had it from, and who they had it from, back to someone
## who had it from nobody: someone who was there, hall news, the clerk, or
## the maker of an unreal event. Each teller's own belief is the newest
## they held when they told it: come by before the row they told, so news
## that came back to them later, even the same day, is not where they had
## it. A correction (correct) was the clerk's from the file, so the chain
## ends at the clerk. Stops at a teller seen before, or after most tellers,
## if given.
func chain(knower: String, event_id: int, most: int = -1) -> Array[String]:
	var out: Array[String] = []
	var at := int((_newest.get(event_id, NOTHING) as Dictionary).get(knower, -1))
	var seen := {knower: true}
	while at >= 0 and not str(rows[at]["from"]).is_empty() and out.size() != most:
		var row: Dictionary = rows[at]
		var teller := str(row["from"])
		out.append(teller)
		if seen.has(teller) or bool(row.get("corrected", false)):
			break
		seen[teller] = true
		at = _held_before(teller, event_id, at)
	return out


## Marks every row this knower has about this event (one of MARKS).
func mark(knower: String, event_id: int, field: String, value: Variant) -> void:
	if not MARKS.has(field):
		push_error("A belief cannot be marked %s; the marks are %s." % [field, ", ".join(PackedStringArray(MARKS))])
		return
	for at: int in _by_event.get(event_id, []):
		if rows[at]["knower"] == knower:
			rows[at][field] = value


## Whether any of this knower's rows about this event has this mark: one
## the clerk put there, so something the clerk knows.
func ever_marked(knower: String, event_id: int, field: String) -> bool:
	for at: int in _by_event.get(event_id, []):
		if rows[at]["knower"] == knower and rows[at].has(field):
			return true
	return false


## Whether this knower has stopped passing this on: they no longer believe it,
## have agreed to drop it, or were asked to and have had their last say. A
## correction since then, or hearing it again, is passed on.
func is_quashed(knower: String, event_id: int) -> bool:
	var row := latest(knower, event_id)
	return row.has("disbelieved") or row.has("dropped") or row.has("urged_told")


## Whether this knower has a belief about this event. Someone who was there
## knows it without one: ask the Journal for that.
func knows(knower: String, event_id: int) -> bool:
	var by_knower: Variant = _newest.get(event_id)
	return by_knower != null and (by_knower as Dictionary).has(knower)


## Every event this knower holds a belief about, as {event id: true}, or
## false where their newest is a lie told them (lied_to). Read it, never
## change it.
func known_by(knower: String) -> Dictionary:
	var found: Variant = _known.get(knower)
	return found if found != null else NOTHING


## This knower's newest belief about this event if it is a lie someone told
## them ("lie", from someone), or {}.
func lied_to(knower: String, event_id: int) -> Dictionary:
	var held: Variant = known_by(knower).get(event_id)
	return latest(knower, event_id) if held is bool and not held else {}


## Where in rows this knower's newest belief about the event is, of those
## come by before the row at before, or -1 for none. Most often that is
## their newest of all.
func _held_before(knower: String, event_id: int, before: int) -> int:
	var newest := int((_newest.get(event_id, NOTHING) as Dictionary).get(knower, -1))
	if newest < before:
		return newest
	var indexes: Array = _by_event.get(event_id, [])
	for i: int in range(indexes.size() - 1, -1, -1):
		var at := int(indexes[i])
		if at < before and rows[at]["knower"] == knower:
			return at
	return -1


func _rows_at(indexes: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for at: int in indexes:
		out.append(rows[at])
	return out


func _index(at: int) -> void:
	var row: Dictionary = rows[at]
	for pair: Array in [[_by_knower, str(row["knower"])], [_by_event, int(row["event"])]]:
		if not (pair[0] as Dictionary).has(pair[1]):
			(pair[0] as Dictionary)[pair[1]] = []
		((pair[0] as Dictionary)[pair[1]] as Array).append(at)
	if not _newest.has(int(row["event"])):
		_newest[int(row["event"])] = {}
	(_newest[int(row["event"])] as Dictionary)[str(row["knower"])] = at
	if not _known.has(str(row["knower"])):
		_known[str(row["knower"])] = {}
	(_known[str(row["knower"])] as Dictionary)[int(row["event"])] = row["how"] != "lie" or str(row["from"]).is_empty()


func load_extra(_saved: Dictionary) -> void:
	_by_knower.clear()
	_by_event.clear()
	_newest.clear()
	_known.clear()
	for at: int in range(rows.size()):
		_index(at)


func snapshot() -> Dictionary:
	return SaveState.write(self)
