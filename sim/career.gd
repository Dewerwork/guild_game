class_name Career
extends RefCounted
## The clerk's career (design 5, build brief section 10): a rank, and a review
## at each month's end that can promote the clerk, warn them, or dismiss them.
##
## Each rank (career.ranks) has a title, the highest exam rank the clerk may
## sign (authority), a quota of quests completed a week, and commission
## points added to every commission paid into the purse. Everything that
## reads the quota, the commission or the authority reads it by rank here.
## The read score by rank is beside it, in clerk.read_scores (Honesty).
##
## The review (career.enabled) marks four parts good, fair or poor: the
## quota, deaths, profit and the clerk's reputation. A mark against (being
## caught out with a rumour, Gossip.check_caught) lowers one part a step,
## and is then cleared. Good reviews since the last change of rank count
## toward a promotion (career.goods_to_rise); a poor review is a warning,
## and enough warnings standing (career.warnings_to_dismiss) is dismissal,
## which ends the campaign. A good review strikes off one warning. A rank is
## never lost. Promotions and warnings are events (clerk_promoted,
## clerk_warned) that people in the hall see and pass on.
##
## Lies, the review and the ranks use no dice.

## The four parts of a review, in the order they are shown and lowered.
const PARTS: Array[String] = ["quota", "deaths", "profit", "reputation"]
## The marks, from worst to best.
const MARKS: Array[String] = ["poor", "fair", "good"]
const PROMOTED := "clerk_promoted"
const WARNED := "clerk_warned"
## The kinds of entry in the inquiry record that are a death under the
## clerk's signature: someone who died at the rank the clerk certified, or in
## an exam far above their rank.
const INQUIRY_DEATHS: Array[String] = ["certified_death", "exam_far_above"]
## What review.json must say for each part, and for what follows.
const FOLLOWS: Array[String] = ["promoted", "warned", "notice", "dismissed", "cleared", "marked", "rank"]


## The record of a rank in career.ranks; the clerk's own if rank is -1.
static func rank_def(sim: Simulation, rank: int = -1) -> Dictionary:
	var ranks: Array = sim.tuning.value("career.ranks")
	if ranks.is_empty():
		return {}
	return ranks[clampi(sim.clerk_rank if rank < 0 else rank, 0, ranks.size() - 1)]


## The highest rank: the last in career.ranks.
static func top_rank(sim: Simulation) -> int:
	return (sim.tuning.value("career.ranks") as Array).size() - 1


## A rank's title; the clerk's own if rank is -1.
static func title(sim: Simulation, rank: int = -1) -> String:
	return str(rank_def(sim, rank).get("title", ""))


## The highest exam rank the clerk may sign at the clerk's rank.
static func authority(sim: Simulation) -> String:
	return str(rank_def(sim).get("authority", "F"))


## The week's quota of quests completed, at the rank the clerk held in that
## month (0 for this month).
static func quota(sim: Simulation, month: int = 0) -> int:
	return int(rank_def(sim, rank_in_month(sim, month)).get("quota", 0))


## A commission paid into the purse: the base amount, and the rank's points.
static func commission(sim: Simulation, base: int) -> int:
	return base + int(rank_def(sim).get("commission_points", 0))


## The rank the clerk held through a month (0 for this month): the rank
## before that month's review, or now if it has had none yet.
static func rank_in_month(sim: Simulation, month: int = 0) -> int:
	if month <= 0:
		month = sim.calendar.month()
	for each: Dictionary in sim.reviews:
		if int(each["month"]) >= month:
			return int(each["rank_before"])
	return sim.clerk_rank


## Whether the clerk has been dismissed: warnings standing reached
## career.warnings_to_dismiss.
static func dismissed(sim: Simulation) -> bool:
	return sim.warnings > 0 and sim.warnings >= sim.tuning.get_int("career.warnings_to_dismiss")


## At the end of a month, with career.enabled: the month's review.
static func month_end(sim: Simulation) -> void:
	if bool(sim.tuning.value("career.enabled")):
		review(sim, sim.calendar.month())


## Reviews a month: marks each part, the result, and what follows from it,
## which it does. The review is kept (Simulation.reviews) and returned.
static func review(sim: Simulation, month: int) -> Dictionary:
	var tuning := sim.tuning
	var parts := marks(sim, month)
	var marked := ""
	if sim.marks_against > 0:
		marked = lowered(parts)
		sim.marks_against = 0
	var result := result_of(parts, tuning)
	var out := {"month": month, "parts": parts, "marked": marked, "result": result, "rank_before": sim.clerk_rank,
		"promoted": false, "warned": false, "cleared": false, "dismissed": false}
	if result == "good":
		out["cleared"] = sim.warnings > 0
		sim.warnings = maxi(0, sim.warnings - 1)
		sim.good_reviews += 1
		if sim.good_reviews >= tuning.get_int("career.goods_to_rise") and sim.clerk_rank < top_rank(sim):
			sim.clerk_rank += 1
			sim.good_reviews = 0
			out["promoted"] = true
			sim._write_event(PROMOTED, 3, _with_hall(sim, "promoted"), {"title": title(sim)})
			sim._log("Your review is good. You are made %s." % title(sim))
	elif result == "poor":
		sim.warnings += 1
		out["warned"] = true
		out["dismissed"] = dismissed(sim)
		sim._write_event(WARNED, 3, _with_hall(sim, "warned"), {"warnings": sim.warnings, "dismissed": out["dismissed"]})
		sim._log("Your review is poor, and you are dismissed." if out["dismissed"] else "Your review is poor: a warning.")
	out["rank"] = sim.clerk_rank
	out["warnings"] = sim.warnings
	sim.reviews.append(out)
	return out


## Each part's mark for a month: {part: "good", "fair" or "poor"}.
static func marks(sim: Simulation, month: int) -> Dictionary:
	var tuning := sim.tuning
	var summary := Summary.month_figures(sim, month)
	var weeks := int(summary["weeks_quota_met"])
	var deaths := deaths_in(sim, month)
	var totals: Dictionary = summary["totals"]
	var view := Reputation.average(sim)
	return {
		"quota": _mark(weeks >= tuning.get_int("career.review.quota_good_weeks"),
			weeks <= tuning.get_int("career.review.quota_poor_weeks")),
		"deaths": _mark(deaths["underrated"] == 0 and deaths["all"] <= tuning.get_int("career.review.deaths_good_most"),
			deaths["underrated"] >= tuning.get_int("career.review.deaths_poor_underrated")
				or deaths["all"] >= tuning.get_int("career.review.deaths_poor_all")),
		"profit": _mark(int(totals["desk_earnings"]) > int(totals["desk_spending"]), sim.money.desk_budget < 0),
		"reputation": _mark(view >= tuning.get_float("career.review.reputation_good_from"),
			view <= tuning.get_float("career.review.reputation_poor_at")),
	}


## The deaths in the Journal in a month: {"all", "underrated"}. Underrated
## are those under the clerk's signature on work rated too low: a job the
## clerk rated below its true rank, and the deaths the inquiry record keeps
## (INQUIRY_DEATHS), each person once.
static func deaths_in(sim: Simulation, month: int) -> Dictionary:
	var all := 0
	var underrated := {}
	for event: Dictionary in sim.events.of_type("died"):
		if Summary.month_of_day(sim, int(event["day"])) != month or _ordered(sim, event):
			continue
		all += 1
		var quest: Quest = sim.quests.get(str(event["quest"]))
		if quest != null and quest.player_rating > 0 and quest.player_rating < quest.true_rank:
			for id: Variant in event["people"]:
				if event["people"][id] == "died":
					underrated[str(id)] = true
	for entry: Dictionary in sim.inquiry_record:
		if INQUIRY_DEATHS.has(str(entry["kind"])) and Summary.month_of_day(sim, int(entry["day"])) == month:
			for id: Variant in entry["who"]:
				underrated[str(id)] = true
	return {"all": all, "underrated": underrated.size()}


## Whether a death was on a finale's night, sent out on the guild master's
## order (FIN-19; plot P7 brief, PB130): not the clerk's to answer for.
static func _ordered(sim: Simulation, event: Dictionary) -> bool:
	for entry: Dictionary in sim.inquiry_record:
		if str(entry["kind"]) != PlotFinale.ORDER or int(entry["day"]) != int(event["day"]):
			continue
		for id: Variant in event.get("people", {}):
			if str(event["people"][id]) == "died" and (entry["who"] as Array).has(str(id)):
				return true
	return false


## A mark against lowers one part a step: the first fair to poor, else the
## first good to fair. Returns the part lowered, or "" if every part is poor.
static func lowered(parts: Dictionary) -> String:
	for from: String in ["fair", "good"]:
		for part: String in PARTS:
			if parts[part] == from:
				parts[part] = MARKS[MARKS.find(from) - 1]
				return part
	return ""


## The review's result: good with no poors and enough goods
## (career.review.good_goods), poor with enough poors
## (career.review.poor_poors), else fair.
static func result_of(parts: Dictionary, tuning: Tuning) -> String:
	var goods := parts.values().count("good")
	var poors := parts.values().count("poor")
	if poors >= tuning.get_int("career.review.poor_poors"):
		return "poor"
	if poors == 0 and goods >= tuning.get_int("career.review.good_goods"):
		return "good"
	return "fair"


## The review of a month, in words for the month's summary, or {} if it had
## none: {"parts": [{"part", "name", "mark", "words"}], "result",
## "result_words", "follows": [lines]}. It shows marks, never the figures
## behind the reputation.
static func shown(sim: Simulation, month: int) -> Dictionary:
	var found := {}
	for each: Dictionary in sim.reviews:
		if int(each["month"]) == month:
			found = each
	if found.is_empty():
		return {}
	var words: Dictionary = sim.data.reports.get("review", {})
	var part_words: Dictionary = words.get("parts", {})
	var follow_words: Dictionary = words.get("follows", {})
	var parts: Array[Dictionary] = []
	for part: String in PARTS:
		var mark := str(found["parts"][part])
		var these: Dictionary = part_words.get(part, {})
		parts.append({"part": part, "name": str(these.get("name", part)), "mark": mark, "words": str(these.get(mark, ""))})
	var follows: Array[String] = []
	if not str(found["marked"]).is_empty():
		follows.append(str(follow_words.get("marked", "")))
	var said := {"title": title(sim, int(found["rank"]))}
	for key: String in ["promoted", "cleared", "warned"]:
		if bool(found[key]):
			follows.append(str(follow_words.get(key, "")).format(said))
	if bool(found["dismissed"]):
		follows.append(str(follow_words.get("dismissed", "")))
	elif bool(found["warned"]) and int(found["warnings"]) == sim.tuning.get_int("career.warnings_to_dismiss") - 1:
		follows.append(str(follow_words.get("notice", "")))
	follows.append(str(follow_words.get("rank", "")).format(said))
	return {"parts": parts, "result": str(found["result"]),
		"result_words": str((words.get("results", {}) as Dictionary).get(str(found["result"]), "")), "follows": follows}


## Problems with the ranks in tuning and the words in data/reports/review.json.
static func validate(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	var ranks: Variant = data.tuning.value("career.ranks")
	if not ranks is Array or (ranks as Array).is_empty():
		return ["tuning.json: career.ranks must list the clerk's ranks."]
	for i: int in range((ranks as Array).size()):
		var def: Variant = ranks[i]
		if not def is Dictionary or str((def as Dictionary).get("title", "")).is_empty():
			problems.append("tuning.json: career rank %d needs a title." % i)
			continue
		if not data.ranks.has(str((def as Dictionary).get("authority", ""))):
			problems.append("tuning.json: career rank %d's authority must be a rank letter." % i)
		for key: String in ["quota", "commission_points"]:
			if not ((def as Dictionary).get(key) is int or (def as Dictionary).get(key) is float):
				problems.append("tuning.json: career rank %d needs a number for %s." % [i, key])
	var words: Dictionary = data.reports.get("review", {})
	for part: String in PARTS:
		for key: String in ["name"] + Array(MARKS):
			if str(((words.get("parts", {}) as Dictionary).get(part, {}) as Dictionary).get(key, "")).is_empty():
				problems.append("reports/review.json: the %s part needs words for %s." % [part, key])
	for result: String in MARKS:
		if str((words.get("results", {}) as Dictionary).get(result, "")).is_empty():
			problems.append("reports/review.json needs words for a %s result." % result)
	for key: String in FOLLOWS:
		if str((words.get("follows", {}) as Dictionary).get(key, "")).is_empty():
			problems.append("reports/review.json needs words for %s." % key)
	return problems


## Good if good, poor if poor, else fair.
static func _mark(good: bool, poor: bool) -> String:
	return "poor" if poor else ("good" if good else "fair")


## The clerk in this part, and everyone in town as in the hall.
static func _with_hall(sim: Simulation, part: String) -> Dictionary:
	var people := {EventLog.CLERK: part}
	for id: String in sim._in_hall(people):
		people[id] = "in_hall"
	return people
