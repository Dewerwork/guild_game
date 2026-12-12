class_name SpentLines
extends RefCounted
## Good lines are spent for a long gap (dialog D5; docs/design/dialog-direction-2026-12-04.md,
## 3.4 and 3.5, David's decision 1). With dialog.long_gaps on, a line of
## someone's own (from their sheet or their voice), and a stance or link
## line in anyone's mouth, once heard from them is spent for
## talk.spent_days; each time it is heard again the gap doubles, up to
## talk.spent_max_days. Shared lines keep the short talk.repeat_days, and so
## do the kinds that are said over and over by nature (REPEATABLE_KINDS) and
## any line marked "repeatable": true. A wording never heard always beats one
## of theirs that has come back.
##
## The same rule holds for the pair scenes written for two people in the
## hall: a scene once overheard is spent for the same doubling gap.
##
## When someone is asked again about a job, a person or what work they want,
## and the clerk has learned nothing new of it since last asking, they say
## something short and plain (kind "plain", its topic the subject) and the
## question drops off the sheet until something new comes in. So does one
## that has nothing to tell ("talk.nothing", "roads.nothing",
## "yourself.nothing"). The clerk's note of it is ClerkKnowledge.dry.

## Kinds said over and over by nature: never spent for more than talk.repeat_days.
const REPEATABLE_KINDS: Array[String] = ["greeting", "goodbye", "excuse", "not_today", "plain", "fact"]
## Shared kinds that are spent like someone's own: how they take news (Stances).
const LONG_SHARED_KINDS: Array[String] = ["stance", "link"]
## The subjects that drop off the sheet when there is nothing new, and the
## nothing topics that drop them too.
const DRY_SUBJECTS: Array[String] = ["quest", "person", "work", "yourself", "talk", "roads", "road"]
const NOTHING_TOPICS := {"talk.nothing": "talk", "roads.nothing": "roads", "yourself.nothing": "yourself"}
## The subjects asked again with nothing new since that get a plain line.
const PLAIN_SUBJECTS: Array[String] = ["quest", "person", "work"]


static func on(tuning: Tuning) -> bool:
	return bool(tuning.value("dialog.long_gaps"))


## What LineBank.choose needs to spend lines for long: {} when the switch is
## off, else {"times": their heard_times, "start", "most"}.
static func terms(tuning: Tuning, adventurer: Adventurer) -> Dictionary:
	if not on(tuning):
		return {}
	return {"times": adventurer.heard_times, "start": tuning.get_int("talk.spent_days"),
		"most": tuning.get_int("talk.spent_max_days")}


## The same for the pair scenes the clerk has overheard: their times.
static func scene_terms(tuning: Tuning, times: Dictionary) -> Dictionary:
	if not on(tuning):
		return {}
	return {"times": times, "start": tuning.get_int("talk.spent_days"), "most": tuning.get_int("talk.spent_max_days")}


## How long a wording heard this many times is spent: start, doubling with
## each hearing after the first, to most.
static func gap(start: int, most: int, times: int) -> int:
	if times <= 1:
		return mini(start, most)
	return mini(most, start << mini(times - 1, 16))


## Whether a line is spent for long rather than talk.repeat_days.
static func long_gap(line: Dictionary) -> bool:
	if bool(line.get("repeatable", false)) or REPEATABLE_KINDS.has(str(line["kind"])):
		return false
	return not str(line.get("speaker", "")).is_empty() or LONG_SHARED_KINDS.has(str(line["kind"]))


## Whether a wording last heard on `last` (-100000: never) may be said on `day`.
## spent: terms(), or {} for the short rule.
static func is_fresh(key: String, last: int, day: int, repeat_days: int, spent: Dictionary, long: bool) -> bool:
	if not long or spent.is_empty():
		return day - last >= repeat_days
	var times := int((spent["times"] as Dictionary).get(key, 1 if last > -100000 else 0))
	return times == 0 or day - last >= gap(int(spent["start"]), int(spent["most"]), times)


## Notes that the clerk heard a wording from someone today, and, with long
## gaps on, how many times.
static func note(tuning: Tuning, adventurer: Adventurer, key: String, day: int) -> void:
	adventurer.heard_lines[key] = day
	if on(tuning):
		adventurer.heard_times[key] = int(adventurer.heard_times.get(key, 0)) + 1


## The subject a topic drops off the sheet as: "quest:<id>", "person:<id>",
## "work", "yourself", "talk", "roads" or "road:<id>", or "" for one that
## never drops (keeping, follow-ups, business).
static func subject_of(topic_id: String) -> String:
	var kind := topic_id.get_slice(":", 0)
	return topic_id if DRY_SUBJECTS.has(kind) else ""


## Whether the clerk has learned something new of a subject since this
## person said there was nothing: of a job or person, anything that names it
## (ClerkKnowledge.newest_subjects); of anything else, something that
## happened to them (Leads.new_of_self).
static func new_since(sim: Simulation, person_id: String, subject: String, mark: int) -> bool:
	var kind := subject.get_slice(":", 0)
	if kind == "quest" or kind == "person":
		return int(sim.knowledge.newest_subjects(person_id, sim.events).get(subject, -1)) >= mark
	return Leads.new_of_self(sim, person_id, mark)


## Whether a subject is off this person's sheet: they said there was nothing
## new on it, and nothing new has come in since. Nothing on one road takes
## every road off with it, and a road stays off whatever else happens to
## them: it comes back when they have a sighting on it to tell, which the
## talk sheet checks (HallTalk.topic_choices).
static func is_dry(sim: Simulation, person_id: String, subject: String) -> bool:
	if not on(sim.tuning) or subject.is_empty():
		return false
	if subject == "roads" or subject.begins_with("road:"):
		return sim.knowledge.dry_mark(person_id, "roads") >= 0
	var mark := sim.knowledge.dry_mark(person_id, subject)
	return mark >= 0 and not new_since(sim, person_id, subject, mark)


## Whether, asked about this subject again, they have nothing new to say: the
## clerk asked before, and has learned nothing new of it since.
static func nothing_new(sim: Simulation, person_id: String, subject: String) -> bool:
	if not on(sim.tuning) or not PLAIN_SUBJECTS.has(subject.get_slice(":", 0)):
		return false
	var asked: Dictionary = sim.knowledge.asked.get(person_id, {})
	return asked.has(subject) and not new_since(sim, person_id, subject, int(asked[subject]))
