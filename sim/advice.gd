class_name Advice
extends RefCounted
## Advice (town design 5, town-build-brief section 11): with advice.enabled,
## the clerk may advise someone in the hall how to spend their free time, to
## do more of an activity or less of it. For advice.days their own choice
## (Downtime) leans that way, by how far they trust the clerk. The first time
## they do it within those days, or do it anyway, and something comes of it,
## how it turned out is remembered (took_advice) and moves their trust.
##
## Advice is {"activity", "against", "until", "made", "approach", "done"} on
## the one advised (Adventurer.advice): the activity's id, true for advice
## to do less of it, the last day it holds, the day it was given, how the
## clerk put it, and whether it has been judged. One at a time: new advice
## replaces old. Modelled on promises (Promises), which also hold for some
## days and are judged.
##
## Advice needs town.downtime: without an evening there is nothing to choose,
## and the clerk is offered none.

## How an outcome went for the one whose day or evening it was, by its event
## type: "well", "badly", or by one of its facts ({"by": fact, value: how}).
## Anything else, or a value not named, is neither. Only outcomes count, not
## the morale and coin an activity moves nearly every time (town-build-brief
## 11.3 and 18.12).
const WENT := {
	"town_brawl": "badly",
	"dice_turn": {"by": "result", "won": "well", "lost": "badly"},
	"family_visit": {"by": "went", "made_up": "well", "fell_out": "badly"},
	"good_catch": "well",
	"helped_out": "well",
	"new_taste": {"by": "result", "likes": "well"},
}


static func on(tuning: Tuning) -> bool:
	return bool(tuning.value("advice.enabled")) and Downtime.on(tuning)


## Checks the advice topic in data/talk/topics.json: words for each choice,
## naming the activity, and something for the clerk to say to warn against
## one in each approach.
static func validate(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	var def: Dictionary = (data.talk_topics.get("topics", {}) as Dictionary).get("advice", {})
	if def.is_empty():
		return ["data/talk/topics.json has no topic advice."]
	for side: String in ["for", "against"]:
		if not str((def.get("choices", {}) as Dictionary).get(side, "")).contains("{activity}"):
			problems.append("The advice topic's choices need words for %s, naming the {activity}." % side)
	for approach: Variant in (data.talk_approaches.get("approaches", {}) as Dictionary):
		if not (def.get("ask_against", {}) as Dictionary).get(approach) is Array:
			problems.append("The advice topic has nothing for the clerk to say %s to warn against something." % approach)
	return problems


## The choices the clerk is offered: {"activity", "against"} for each
## activity whose record may be advised that way (its "advice" block), in
## the records' order, those to do more of first. The same for everyone:
## what the clerk is offered depends only on what the clerk knows.
static func choices(data: GameData) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for against: bool in [false, true]:
		for record: Dictionary in Activities.all(data):
			if can_advise(record, against):
				out.append({"activity": str(record["id"]), "against": against})
	return out


## Whether an activity's record may be advised this way.
static func can_advise(record: Dictionary, against: bool) -> bool:
	return bool((record.get("advice", {}) as Dictionary).get("against" if against else "for", false))


## The chat's topic id for a choice: "advice:<activity>:for" or
## "advice:<activity>:against".
static func topic_id(activity: String, against: bool) -> String:
	return "advice:%s:%s" % [activity, "against" if against else "for"]


## The clerk gives advice, replacing any they hold. Pressing costs
## advice.pressed_liking. Returns the advice, or {} when advice is off or the
## activity cannot be advised that way.
static func give(sim: Simulation, adventurer: Adventurer, activity: String, against: bool, approach: String) -> Dictionary:
	var record := Activities.def(sim.data, activity)
	if not on(sim.tuning) or record.is_empty() or not can_advise(record, against):
		return {}
	var day := sim.calendar.day
	adventurer.advice = {"activity": activity, "against": against, "until": day + sim.tuning.get_int("advice.days") - 1,
		"made": day, "approach": approach, "done": false}
	if approach == "pressing":
		adventurer.liking = clampi(adventurer.liking + sim.tuning.get_int("advice.pressed_liking"), 0, 100)
	sim._log("Advised %s to spend %s time %s." % [adventurer.name, "less" if against else "more", record["name"]])
	return adventurer.advice


## How far their advice moves them, 1 for not at all (town-build-brief
## 11.2). Trust gives the part above 1: (trust - advice.trust_floor) over
## the rest of the way to 100, so nothing at the floor and double at 100.
## Discipline scales it, by discipline / 50 for advice the record marks hard
## and by (100 - discipline) / 50 for an easy one. Advice against something
## they like, or for something they avoid, halves it, and so does pressing.
static func factor(sim: Simulation, adventurer: Adventurer) -> float:
	var advice := adventurer.advice
	if advice.is_empty():
		return 1.0
	var tuning := sim.tuning
	var floor_at := tuning.get_int("advice.trust_floor")
	var part := maxf(0.0, float(adventurer.trust - floor_at) / float(100 - floor_at))
	var id := str(advice["activity"])
	var hard := bool((Activities.def(sim.data, id).get("advice", {}) as Dictionary).get("hard", false))
	var discipline := float(adventurer.temperament("discipline", tuning))
	part *= (discipline if hard else 100.0 - discipline) / 50.0
	var against := bool(advice["against"])
	if (adventurer.downtime_tastes.get("likes" if against else "avoids", []) as Array).has(id):
		part /= 2.0
	if str(advice["approach"]) == "pressing":
		part /= 2.0
	return 1.0 + part


## An activity's weight for them (Downtime), with their advice: multiplied
## by the factor for advice to do it, divided for advice against, and never
## under 1. Any other activity, or advice run out, keeps its weight.
static func weigh(sim: Simulation, adventurer: Adventurer, activity: String, weight: int) -> int:
	var advice := adventurer.advice
	if advice.is_empty() or str(advice["activity"]) != activity or sim.calendar.day > int(advice["until"]):
		return weight
	var by := factor(sim, adventurer)
	if by <= 1.0:
		return weight
	return maxi(1, roundi(float(weight) / by)) if bool(advice["against"]) else roundi(float(weight) * by)


## After a day's or an evening's outcomes (Downtime): the first time
## someone advised does the activity within its days, the advice is judged
## by what came of it (went_of), once. Well or badly, it is remembered as
## took_advice, which the clerk does not know of until they say, and trust
## moves: advice.went_well_trust or advice.went_badly_trust for advice to do
## it; advice.warned_trust for advice against it, done anyway, that went
## badly. Advice against it, done anyway, that went well moves no trust.
## Neither, and nothing is written: the advice lapses quietly.
## choices: Downtime's, each with the outcome events it gave ("events").
static func judge(sim: Simulation, choices: Array[Dictionary]) -> void:
	if not on(sim.tuning):
		return
	for choice: Dictionary in choices:
		var adventurer: Adventurer = choice["who"]
		var advice := adventurer.advice
		if advice.is_empty() or bool(advice["done"]) or str(choice["activity"]["id"]) != str(advice["activity"]) \
				or sim.calendar.day > int(advice["until"]):
			continue
		advice["done"] = true
		var went := went_of(sim, choice.get("events", []))
		if went.is_empty():
			continue
		var against := bool(advice["against"])
		var trust := 0
		if not against:
			trust = sim.tuning.get_int("advice.went_well_trust" if went == "well" else "advice.went_badly_trust")
		elif went == "badly":
			trust = sim.tuning.get_int("advice.warned_trust")
		adventurer.trust = clampi(adventurer.trust + trust, 0, 100)
		sim._write_event("took_advice", 1, {adventurer.id: "advised", EventLog.CLERK: "advised_them"},
			{"activity": advice["activity"], "against": against, "went": went,
				"proved": "right" if (went == "well") != against else "wrong", "where": choice["place"]},
			[], "", false)


## How these outcome events went (WENT): "badly" if any went badly, else
## "well" if any went well, else "".
static func went_of(sim: Simulation, event_ids: Array) -> String:
	var went := ""
	for event_id: Variant in event_ids:
		var event := sim.events.find(int(event_id))
		var rule: Variant = WENT.get(str(event.get("type", "")), "")
		var how := str(rule)
		if rule is Dictionary:
			how = str((rule as Dictionary).get(str((event["facts"] as Dictionary).get(str(rule["by"]), "")), ""))
		if how == "badly":
			return how
		if how == "well":
			went = how
	return went


## At the evening's end: advice whose last day it was is let go.
static func lapse(sim: Simulation) -> void:
	for adventurer: Adventurer in sim.adventurers:
		if not adventurer.advice.is_empty() and sim.calendar.day >= int(adventurer.advice["until"]):
			adventurer.advice = {}
