class_name StaffReactions
extends RefCounted
## How the staff take what happens (R8), as data. Code says what happened, an
## event from EVENTS with its details; each staff record lists what it reacts
## to, and how:
##
##   "reactions": [
##     {"on": "refiled", "when": {"who": "hal_dray", "class": "Fighter"},
##      "move": "hal_filed_fighter"},
##     {"on": "bout_called_by_clerk", "when": {"would_have_called": false},
##      "move": "called_bout_he_would_not", "count": "bouts_called_by_clerk"}]
##
## A reaction fits when its "on" is the event and each "when" key equals the
## detail of that name. Every reaction that fits fires, in the order listed:
## its "move" (one of the record's moves) changes their spirits, and its
## "count" adds one to a tally their story beats may read. Code never names
## who minds: it tells the member a part of the game already looks to (the
## infirmary's keeper, a bout's opponent, an exam's signer) or everyone.

## Every event, and the details it comes with.
const EVENTS := {
	"cleared_then_died": [],
	"room_fitted": [],
	"died_in_bed": [],
	"treatment_ordered": ["treatment", "condition", "found_where"],
	"mind_eased": ["in_bed"],
	"mind_named": [],
	"clearing_date_kept": [],
	"signed_fit_over_advice": ["went_well"],
	"exam_ordered_before_rating": [],
	"bout_called_by_clerk": ["would_have_called", "proved_right"],
	"passed_exam": ["who", "rank"],
	"died_in_bout": [],
	"brave_fighter_let_finish": ["lost_or_hurt"],
	"beaten_in_bout": [],
	"caster_body_held": [],
	"examiner_visit_began": [],
	"nominated_with_reports": [],
	"result_argued": [],
	"nominee_sat": ["band"],
	"visit_ended": ["any_died", "any_argued"],
	"died_at_certified_rank": [],
	"died_after_failing_exam": [],
	"died_on_work_at_passed_rank": ["rank"],
	"certified_failed_in_field": [],
	"charmer_proved_sound": [],
	"warlock_sent_to_train": [],
	"trainee_improved": [],
	"magic_room_accident": [],
	"desk_paid_wards": [],
	"wards_lapsed": [],
	"refiled": ["who", "class"],
}


## Tells one member of staff what happened. Returns true if any of their
## reactions fired. Nobody to tell, nothing happens.
static func tell(member: Staff, event: String, details: Dictionary = {}) -> bool:
	if member == null:
		return false
	var fired := false
	var reactions: Variant = member.def.get("reactions", [])
	if not reactions is Array:
		return false
	for reaction: Variant in reactions:
		if not reaction is Dictionary or str((reaction as Dictionary).get("on", "")) != event:
			continue
		if not fits((reaction as Dictionary).get("when", {}), details):
			continue
		if (reaction as Dictionary).has("move"):
			member.move(str(reaction["move"]))
		if (reaction as Dictionary).has("count"):
			member.add_count(str(reaction["count"]))
		fired = true
	return fired


## Tells everyone on the staff who has not left, in staff order.
static func tell_all(staff: Dictionary, event: String, details: Dictionary = {}) -> bool:
	var fired := false
	for member: Staff in staff.values():
		if not member.gone and tell(member, event, details):
			fired = true
	return fired


## Whether every "when" key equals the detail of that name.
static func fits(when: Variant, details: Dictionary) -> bool:
	if not when is Dictionary:
		return false
	for key: Variant in when:
		if not details.has(key) or details[key] != (when as Dictionary)[key]:
			return false
	return true


## Every problem with the reactions on the staff records.
static func validate(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	for record: Dictionary in data.staff_defs:
		var label := str(record.get("id", "?"))
		var reactions: Variant = record.get("reactions", [])
		if not reactions is Array:
			problems.append("Staff %s: reactions must be a list." % label)
			continue
		var moves: Dictionary = record.get("moves", {}) if record.get("moves", {}) is Dictionary else {}
		for reaction: Variant in reactions:
			if not reaction is Dictionary:
				problems.append("Staff %s has a reaction that is not an object." % label)
				continue
			var on := str((reaction as Dictionary).get("on", ""))
			var where := "Staff %s's reaction to %s" % [label, on if not on.is_empty() else "nothing"]
			if not EVENTS.has(on):
				problems.append("%s: %s is not an event the game tells staff of." % [where, on])
				continue
			var when: Variant = (reaction as Dictionary).get("when", {})
			if not when is Dictionary:
				problems.append("%s: when must be an object of detail -> value." % where)
			else:
				for key: Variant in when:
					if not (EVENTS[on] as Array).has(str(key)):
						problems.append("%s asks about %s, which %s does not come with." % [where, key, on])
			if not (reaction as Dictionary).has("move") and not (reaction as Dictionary).has("count"):
				problems.append("%s has neither a move nor a count." % where)
			if (reaction as Dictionary).has("move") and not moves.has(str(reaction["move"])):
				problems.append("%s fires a move the record lacks, %s." % [where, reaction["move"]])
			if (reaction as Dictionary).has("count") and str(reaction["count"]).is_empty():
				problems.append("%s counts nothing." % where)
	return problems
