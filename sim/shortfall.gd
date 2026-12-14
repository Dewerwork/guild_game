class_name Shortfall
extends RefCounted
## A short line's risk and what it costs (dispatch puzzle K1; brief 6.2 and
## 6.3; redesign 3). A covered line passes. Each line short rolls on its
## own: shortfall.percent_per_level for each level short, capped at
## shortfall.cap_percent, and a gap at the cap. A failed roll costs the
## line's stake:
##
##   time     stake.time_days more on the layer
##   reward   pay and loot times stake.reward_factor, for each such failure
##   blood    one member hurt, by the layer's harm weights; on a gap badly
##            hurt, with stake.gap_death_percent of a death
##   job      the job fails from that layer: on the way out they turn back,
##            at the work they retreat, on the way home the job stands but
##            the loot is lost (a job to bring something back fails)
##
## Rolls come from a generator of the party's own for each line, so one
## line never moves another's. The clerk never sees a chance or a roll.


## The chance, in percent, that a line covered as given fails. unlucky: the
## highest Unlucky level in the party's kit (K2), which adds its percent per
## level short and per gap, under the cap.
static func chance(covered: Dictionary, tuning: Tuning, unlucky: int = 0) -> float:
	var short := int(covered["short"])
	if short <= 0:
		return 0.0
	var cap := tuning.get_float("shortfall.cap_percent")
	var extra := Enchant.unlucky_percent(unlucky, covered, tuning)
	if bool(covered["gap"]):
		return minf(cap, cap + extra)
	return minf(cap, tuning.get_float("shortfall.percent_per_level") * float(short) + extra)


## Rolls one line, covered as given: the line with "chance", "roll" (0 to
## 100, or -1 for a line not rolled) and "failed" added. index: the line's
## place in its layer, so a tag met twice on one road rolls twice.
static func roll(covered: Dictionary, ctx: Dictionary, index: int = 0) -> Dictionary:
	var out := covered.duplicate()
	var percent := chance(covered, (ctx["data"] as GameData).tuning, int(ctx.get("unlucky", 0)))
	out["chance"] = percent
	out["roll"] = -1.0
	out["failed"] = false
	if percent <= 0.0:
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = ("%d|tag:%d:%s:%d:%s" % [int(ctx["seed"]), int(ctx["party_id"]), covered["layer"], index,
		covered["tag"]]).hash()
	var drawn := rng.randf_range(0.0, 100.0)
	out["roll"] = drawn
	out["failed"] = drawn < percent
	return out


## What one layer's failed lines cost, added up: {"failed": lines failed,
## "days": extra days, "rewards": reward failures, "blood": [{"gap", "tag"},
## ...], "job": true when the job failed here}.
static func costs(rolled: Array[Dictionary], tuning: Tuning) -> Dictionary:
	var out := {"failed": 0, "days": 0, "rewards": 0, "blood": [], "job": false}
	for each: Dictionary in rolled:
		if not bool(each["failed"]):
			continue
		out["failed"] = int(out["failed"]) + 1
		match str(each["stake"]):
			"time":
				out["days"] = int(out["days"]) + tuning.get_int("stake.time_days")
			"reward":
				out["rewards"] = int(out["rewards"]) + 1
			"blood":
				(out["blood"] as Array).append({"gap": bool(each["gap"]), "tag": str(each["tag"])})
			"job":
				out["job"] = true
	return out


## True when any line of a layer failed, whatever its stake.
static func failed(cost: Dictionary) -> bool:
	return int(cost["failed"]) > 0


## The harm a layer's Blood failures do, before talents, armour and the
## rest: {member id: fate}, each failure falling on one member by weight,
## badly hurt on a gap with stake.gap_death_percent of a death. A member hit
## twice keeps the worse. Draws from rng in order.
static func blood_harm(blood: Array, member_ids: Array[String], weights: Dictionary, rng: RandomNumberGenerator,
		tuning: Tuning) -> Dictionary:
	var harm := {}
	for member_id: String in member_ids:
		harm[member_id] = Outcome.FATE_NONE
	if member_ids.is_empty():
		return harm
	var order := [Outcome.FATE_NONE, Outcome.FATE_HURT, Outcome.FATE_BADLY_HURT, Outcome.FATE_DEAD]
	for failure: Dictionary in blood:
		var who := Outcome.pick_one(member_ids, rng, weights)
		var fate := Outcome.FATE_HURT
		if bool(failure["gap"]):
			fate = Outcome.FATE_BADLY_HURT
			if rng.randi_range(1, 100) <= tuning.get_int("stake.gap_death_percent"):
				fate = Outcome.FATE_DEAD
		if order.find(fate) > order.find(str(harm[who])):
			harm[who] = fate
	return harm
