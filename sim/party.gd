class_name Party
extends RefCounted
## A group sent out on one quest. Its outcome is decided, in secret, the
## moment the dispatch form is stamped.

enum State { AWAY, WAITING_DEBRIEF, DEBRIEFED }

var id: int = 0
var quest_id: String = ""
var member_ids: Array[String] = []
var depart_day: int = 0
## The only return date the player sees.
var expected_return_day: int = 0
## The real return date. Meaningless when returns is false.
var return_day: int = 0
var returns: bool = true
## Work days after the tier's multiplier.
var work_days: int = 0
var fit: Dictionary = {}
var roll: int = 0
var margin: int = 0
var tier: Dictionary = {}
## Adventurer id -> one of the Outcome.FATE_* values.
var fates: Dictionary = {}
var state: State = State.AWAY
var marked_missing: bool = false
var marked_dead: bool = false
## True once the quest's outcome has been settled without a debrief (the
## party was marked dead). A later debrief then changes nothing about the quest.
var quest_settled: bool = false
var report: Dictionary = {}
## Everyone's talents, combined when the party set out. See Talents.combine().
var talents: Dictionary = {}
## The id of whoever would not let the party turn back from a Retreat, or "".
var pressed_on_by: String = ""


func survivor_ids() -> Array[String]:
	var out: Array[String] = []
	for member_id: String in member_ids:
		if fates.get(member_id, Outcome.FATE_NONE) != Outcome.FATE_DEAD:
			out.append(member_id)
	return out


## Listed in the tracking book: still out, and not yet marked dead.
func in_tracking_book() -> bool:
	return state == State.AWAY and not marked_dead


func is_overdue(day: int) -> bool:
	return state == State.AWAY and day > expected_return_day


func days_overdue(day: int) -> int:
	return maxi(0, day - expected_return_day)


func status_name(day: int) -> String:
	if marked_missing:
		return "Missing"
	if is_overdue(day):
		return "Overdue"
	return "Away"


func snapshot() -> Dictionary:
	return {
		"id": id,
		"quest_id": quest_id,
		"member_ids": member_ids.duplicate(),
		"depart_day": depart_day,
		"expected_return_day": expected_return_day,
		"return_day": return_day,
		"returns": returns,
		"work_days": work_days,
		"fit": fit.duplicate(true),
		"roll": roll,
		"margin": margin,
		"tier": str(tier.get("id", "")),
		"fates": fates.duplicate(true),
		"state": state,
		"marked_missing": marked_missing,
		"marked_dead": marked_dead,
		"quest_settled": quest_settled,
		"report": report.duplicate(true),
		"talents": talents.duplicate(true),
		"pressed_on_by": pressed_on_by,
	}
