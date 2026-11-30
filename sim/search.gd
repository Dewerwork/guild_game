class_name Search
extends RefCounted
## Sending someone after a party in the tracking book: a news run or a rescue.
##
## Like a quest, a search's result is decided the moment it is sent and stays
## hidden until its debrief. It reaches the quest site after the quest's
## distance, and what it finds depends on where the party it went after is on
## that day:
##   gone_home   the party had already left the site for home
##   at_work     the party is still at the work (going well, or badly)
##   after_work  the work is over and the survivors are on the road home
##   all_dead    the work is over and nobody survived
## A rescue that reaches a party in trouble in time, and gets through itself,
## saves everyone who would have died.

const SEEN_GONE_HOME := "gone_home"
const SEEN_AT_WORK := "at_work"
const SEEN_AFTER_WORK := "after_work"
const SEEN_ALL_DEAD := "all_dead"


## Where `target` is on `arrive_day`, the day the search reaches the site.
static func assess(target: Party, distance_days: int, arrive_day: int) -> Dictionary:
	var dead_ids: Array[String] = []
	for member_id: String in target.member_ids:
		if target.fates.get(member_id, Outcome.FATE_NONE) == Outcome.FATE_DEAD:
			dead_ids.append(member_id)
	var site_end := target.depart_day + distance_days + target.work_days
	var seen := SEEN_AFTER_WORK
	if target.returns and target.return_day <= arrive_day:
		seen = SEEN_GONE_HOME
	elif arrive_day < site_end:
		seen = SEEN_AT_WORK
	elif not target.returns:
		seen = SEEN_ALL_DEAD
	return {
		"seen": seen,
		"arrive_day": arrive_day,
		"going": "well" if bool(target.tier.get("completed", false)) and dead_ids.is_empty() else "badly",
		"dead_ids": dead_ids,
		"home_day": target.return_day if target.returns else 0,
		"rescue": "",
		"saved_ids": [] as Array[String],
	}


## True if a rescue reaching the site on `arrive_day` is in time to save anyone.
static func in_time(target: Party, finding: Dictionary, window_days: int) -> bool:
	if (finding["dead_ids"] as Array).is_empty() or finding["seen"] == SEEN_GONE_HOME:
		return false
	return int(finding["arrive_day"]) <= target.expected_return_day + window_days


## What the tracking book says about the target once the search has reported,
## and which deaths it confirms. Returns {"news": String, "known_dead": Array,
## "known_return_day": int, "lost": bool}.
static func knowledge(finding: Dictionary, names: Dictionary) -> Dictionary:
	var day := int(finding["arrive_day"])
	var home := int(finding["home_day"])
	var dead: Array = finding["dead_ids"]
	var out := {"news": "", "known_dead": [], "known_return_day": 0, "lost": false}
	match str(finding["rescue"]):
		"saved":
			out["news"] = "Rescued on day %d. Coming home with the rescue." % day
			out["known_return_day"] = home
			return out
		"too_late":
			out["known_dead"] = dead.duplicate()
	match str(finding["seen"]):
		SEEN_GONE_HOME:
			out["news"] = "Gone from the site by day %d. On their way home." % day
		SEEN_AT_WORK:
			if finding["going"] == "well":
				out["news"] = "Seen at work on day %d, going well. Back about day %d." % [day, home]
				out["known_return_day"] = home
			else:
				out["news"] = "Seen on day %d, in trouble." % day
		SEEN_AFTER_WORK:
			if dead.is_empty():
				out["news"] = "Seen on the road home on day %d. Back about day %d." % [day, home]
			else:
				out["known_dead"] = dead.duplicate()
				out["news"] = "Seen on day %d. %s dead. The rest back about day %d." % [day, _join(dead, names), home]
			out["known_return_day"] = home
		SEEN_ALL_DEAD:
			out["known_dead"] = dead.duplicate()
			out["lost"] = true
			out["news"] = "Found on day %d. None of them alive." % day
	if finding["rescue"] == "too_late" and finding["seen"] == SEEN_AT_WORK:
		out["news"] = "Reached on day %d, too late for %s." % [day, _join(dead, names)]
	return out


static func _join(ids: Array, names: Dictionary) -> String:
	var parts: Array[String] = []
	for member_id: Variant in ids:
		parts.append(str(names.get(member_id, member_id)))
	if parts.size() == 1:
		return parts[0]
	return "%s and %s" % [", ".join(PackedStringArray(parts.slice(0, parts.size() - 1))), parts[parts.size() - 1]]
