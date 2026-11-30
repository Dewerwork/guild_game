class_name Summary
extends RefCounted
## Plain-text versions of the weekly and monthly summaries.

const TOTAL_KEYS: Array[String] = [
	"completed", "failed", "expired", "walked_out", "injuries", "deaths", "complaints", "desk_earnings", "desk_spending",
	"departures", "rescued", "sales", "purchases",
]


static func week_lines(week: Dictionary) -> Array[String]:
	var lines: Array[String] = []
	lines.append("Week %d" % week["week"])
	lines.append("Completed: %d of %d (%s)" % [
		week["completed"], week["quota"], "quota met" if week["quota_met"] else "quota missed"])
	lines.append("Failed: %d   Expired: %d   Walked out: %d" % [week["failed"], week["expired"], week["walked_out"]])
	lines.append("Injuries: %d   Deaths: %d   Complaints: %d" % [week["injuries"], week["deaths"], week["complaints"]])
	lines.append("Desk earnings: %d copper   Desk spending: %d copper" % [week["desk_earnings"], week["desk_spending"]])
	lines.append("Trade: %d copper in, %d copper out   Quit or left: %d   Rescued: %d" % [
		week["sales"], week["purchases"], week["departures"], week["rescued"]])
	return lines


static func month_lines(month: Dictionary) -> Array[String]:
	var totals: Dictionary = month["totals"]
	var accuracy: Dictionary = month["rating_accuracy"]
	var lines: Array[String] = []
	lines.append("Month summary")
	lines.append("Weeks the quota was met: %d of %d" % [month["weeks_quota_met"], month["weeks"].size()])
	lines.append("Completed: %d   Failed: %d   Expired: %d   Walked out: %d" % [
		totals["completed"], totals["failed"], totals["expired"], totals["walked_out"]])
	lines.append("Injuries: %d   Deaths: %d   Complaints: %d" % [totals["injuries"], totals["deaths"], totals["complaints"]])
	lines.append("Desk earnings: %d copper   Desk spending: %d copper" % [totals["desk_earnings"], totals["desk_spending"]])
	lines.append("Trade: %d copper in, %d copper out   Quit or left: %d   Rescued: %d" % [
		totals["sales"], totals["purchases"], totals["departures"], totals["rescued"]])
	lines.append("Desk budget: %d copper   Purse: %d copper" % [month["desk_budget"], month["purse"]])
	if int(accuracy["rated"]) == 0:
		lines.append("Rating accuracy: no quests debriefed")
	else:
		lines.append("Rating accuracy: %d of %d exact (%d%%), %d within one rank" % [
			accuracy["exact"], accuracy["rated"], accuracy["percent_exact"], accuracy["within_one"]])
	return lines
