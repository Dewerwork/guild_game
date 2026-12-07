class_name Summary
extends RefCounted
## The weekly, monthly and campaign summaries: their figures, worked out from
## the simulation's week sheets, quests and money, and plain-text versions.

const TOTAL_KEYS: Array[String] = [
	"completed", "failed", "expired", "walked_out", "signed", "applicants_lost", "departures",
	"injuries", "deaths", "complaints", "desk_earnings", "desk_spending",
	"rescued", "sales", "purchases",
]


## One week's figures, by its number from 1.
static func week_figures(sim: Simulation, week_number: int) -> Dictionary:
	var week_stats := sim.weeks[clampi(week_number, 1, sim.weeks.size()) - 1]
	var figures := week_stats.to_dict(Career.quota(sim, week_stats.month))
	if sim.onboarding != null:
		sim.onboarding.covered(figures)
	return figures


## One month's figures: its weeks, their totals, how well the quests
## debriefed that month were rated, "review", its review in words, if it
## has had one (Career.shown), and "repute", the town's regard at its end in
## words, if kept (Repute.shown). month 0 means the current month. Each week's quota is
## the one at the rank the clerk held that month.
static func month_figures(sim: Simulation, month_number: int = 0) -> Dictionary:
	if month_number <= 0:
		month_number = sim.calendar.month()
	var quota := Career.quota(sim, month_number)
	var week_dicts: Array[Dictionary] = []
	var weeks_met := 0
	var totals := _zero_totals()
	for week_stats: WeekStats in sim.weeks:
		if week_stats.month != month_number:
			continue
		var summary := week_stats.to_dict(quota)
		if sim.onboarding != null:
			sim.onboarding.covered(summary)
		week_dicts.append(summary)
		if summary["quota_met"]:
			weeks_met += 1
		_add_totals(totals, summary)
	var rated := 0
	var exact := 0
	var within_one := 0
	for quest: Quest in sim.quests.values():
		if not quest.debriefed or quest.player_rating == 0:
			continue
		if month_of_day(sim, quest.debriefed_day) != month_number:
			continue
		rated += 1
		var difference := absi(quest.player_rating - quest.true_rank)
		if difference == 0:
			exact += 1
		if difference <= 1:
			within_one += 1
	var out := {
		"month": month_number,
		"weeks": week_dicts,
		"weeks_quota_met": weeks_met,
		"totals": totals,
		"desk_budget": sim.money.desk_budget,
		"purse": sim.money.purse,
		"rating_accuracy": {
			"rated": rated,
			"exact": exact,
			"within_one": within_one,
			"percent_exact": SimMath.round_half_up(100.0 * exact / rated) if rated > 0 else 0,
		},
	}
	var review := Career.shown(sim, month_number)
	if not review.is_empty():
		out["review"] = review
	var town := Repute.shown(sim, month_number)
	if not town.is_empty():
		out["repute"] = town
	return out


## Every month so far, with the campaign's totals.
static func campaign_figures(sim: Simulation) -> Dictionary:
	var months: Array[Dictionary] = []
	var totals := _zero_totals()
	var weeks_met := 0
	var week_count := 0
	for month_number: int in range(1, sim.calendar.month() + 1):
		var summary := month_figures(sim, month_number)
		months.append(summary)
		weeks_met += int(summary["weeks_quota_met"])
		week_count += (summary["weeks"] as Array).size()
		_add_totals(totals, summary["totals"])
	return {
		"months": months,
		"weeks_quota_met": weeks_met,
		"weeks": week_count,
		"totals": totals,
		"desk_budget": sim.money.desk_budget,
		"purse": sim.money.purse,
	}


## The month a day falls in, from 1.
static func month_of_day(sim: Simulation, day: int) -> int:
	return floori(float(day - 1) / float(sim.calendar.days_in_month)) + 1


static func _zero_totals() -> Dictionary:
	var totals := {}
	for key: String in TOTAL_KEYS:
		totals[key] = 0
	return totals


static func _add_totals(totals: Dictionary, figures: Dictionary) -> void:
	for key: String in TOTAL_KEYS:
		totals[key] += int(figures[key])


static func week_lines(week: Dictionary) -> Array[String]:
	var lines: Array[String] = []
	lines.append("Month %d, week %d" % [week["month"], week["week_of_month"]])
	lines.append("Completed: %d of %d (%s)" % [
		week["completed"], week["quota"], "quota met" if week["quota_met"] else "quota missed"])
	lines.append("Failed: %d   Expired: %d   Walked out: %d" % [week["failed"], week["expired"], week["walked_out"]])
	lines.append("Signed up: %d   Applicants lost: %d   Left the guild: %d" % [week["signed"], week["applicants_lost"], week["departures"]])
	lines.append("Injuries: %d   Deaths: %d   Complaints: %d" % [week["injuries"], week["deaths"], week["complaints"]])
	lines.append("Desk earnings: %d copper   Desk spending: %d copper" % [week["desk_earnings"], week["desk_spending"]])
	lines.append("Trade: %d copper in, %d copper out   Rescued: %d" % [
		week["sales"], week["purchases"], week["rescued"]])
	return lines


static func month_lines(month: Dictionary) -> Array[String]:
	var totals: Dictionary = month["totals"]
	var accuracy: Dictionary = month["rating_accuracy"]
	var lines: Array[String] = []
	lines.append("Month %d summary" % month["month"])
	lines.append("Weeks the quota was met: %d of %d" % [month["weeks_quota_met"], month["weeks"].size()])
	lines.append("Completed: %d   Failed: %d   Expired: %d   Walked out: %d" % [
		totals["completed"], totals["failed"], totals["expired"], totals["walked_out"]])
	lines.append("Signed up: %d   Applicants lost: %d   Left the guild: %d" % [totals["signed"], totals["applicants_lost"], totals["departures"]])
	lines.append("Injuries: %d   Deaths: %d   Complaints: %d" % [totals["injuries"], totals["deaths"], totals["complaints"]])
	lines.append("Desk earnings: %d copper   Desk spending: %d copper" % [totals["desk_earnings"], totals["desk_spending"]])
	lines.append("Trade: %d copper in, %d copper out   Rescued: %d" % [
		totals["sales"], totals["purchases"], totals["rescued"]])
	lines.append("Desk budget: %d copper   Purse: %d copper" % [month["desk_budget"], month["purse"]])
	if int(accuracy["rated"]) == 0:
		lines.append("Rating accuracy: no quests debriefed")
	else:
		lines.append("Rating accuracy: %d of %d exact (%d%%), %d within one rank" % [
			accuracy["exact"], accuracy["rated"], accuracy["percent_exact"], accuracy["within_one"]])
	var town: Dictionary = month.get("repute", {})
	if not town.is_empty():
		lines.append("%s: %s" % [town["name"], town["words"]])
	var review: Dictionary = month.get("review", {})
	if not review.is_empty():
		lines.append("Review: %s" % review["result_words"])
		for part: Dictionary in review["parts"]:
			lines.append("  %s: %s" % [part["name"], part["words"]])
		for line: String in review["follows"]:
			lines.append("  " + line)
	return lines


static func campaign_lines(campaign: Dictionary) -> Array[String]:
	var totals: Dictionary = campaign["totals"]
	var lines: Array[String] = []
	lines.append("Campaign summary")
	lines.append("Weeks the quota was met: %d of %d" % [campaign["weeks_quota_met"], campaign["weeks"]])
	for month: Dictionary in campaign["months"]:
		var month_totals: Dictionary = month["totals"]
		lines.append("Month %d: %d completed, %d failed, %d signed up, %d deaths" % [
			month["month"], month_totals["completed"], month_totals["failed"], month_totals["signed"], month_totals["deaths"]])
	lines.append("Completed: %d   Failed: %d   Expired: %d   Walked out: %d" % [
		totals["completed"], totals["failed"], totals["expired"], totals["walked_out"]])
	lines.append("Signed up: %d   Applicants lost: %d   Left the guild: %d" % [totals["signed"], totals["applicants_lost"], totals["departures"]])
	lines.append("Injuries: %d   Deaths: %d   Complaints: %d" % [totals["injuries"], totals["deaths"], totals["complaints"]])
	lines.append("Trade: %d copper in, %d copper out   Rescued: %d" % [
		totals["sales"], totals["purchases"], totals["rescued"]])
	lines.append("Desk budget: %d copper   Purse: %d copper" % [campaign["desk_budget"], campaign["purse"]])
	return lines
