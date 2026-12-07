class_name Resolver
extends RefCounted
## Decides how a party's quest goes: at dispatch, in secret, from who went,
## what they carried and the roll. Pure functions over a context, so the
## balance tool (tools/balance.gd) can run them thousands of times with no
## Simulation. Simulation gathers the context (_resolve_context), draws the
## main roll, and copies the result onto the Party.
##
## The context:
##   "quest": Quest, "members": Array[Adventurer], "kit": Array[String] (item
##   ids lent from the armoury), "talents": Dictionary (Talents.combine),
##   "extras": Dictionary (Simulation._fit_extras: chemistry, talents,
##   attributes, flawed kit, hazard relief, drills and rivals),
##   "rival_pairs": int (pairs of rivals in the party, who push each other on),
##   "day": int (the day they set out), "seed": int (the simulation's seed),
##   "party_id": int, "main_roll": int (Simulation._next_roll),
##   "rng": RandomNumberGenerator (the main generator: today's harm draws from
##   it), "onboarding": Onboarding or null, "data": GameData.
##
## The result:
##   "fit": Dictionary (Fit.breakdown), "roll": int, "margin": int,
##   "tier": Dictionary, "fates": {id: Outcome.FATE_*}, "work_days": int,
##   "returns": bool, "return_day": int, "expected_return_day": int,
##   "spared": Array[Dictionary], "soaked": int, "pressed_on_by": String.


static func resolve(ctx: Dictionary) -> Dictionary:
	var data: GameData = ctx["data"]
	var tuning := data.tuning
	var quest: Quest = ctx["quest"]
	var members := _members(ctx)
	var member_ids := _ids(members)
	var kit: Array = ctx.get("kit", [])
	var talents: Dictionary = ctx["talents"]
	var onboarding: Variant = ctx.get("onboarding")
	var day := int(ctx["day"])

	var spared: Array[Dictionary] = []
	var out := {
		"fit": fit(ctx),
		"roll": int(ctx["main_roll"]),
		"spared": spared,
		"pressed_on_by": "",
	}
	out["margin"] = Outcome.margin(int(out["fit"]["fit"]), int(out["roll"]))
	var tier := Outcome.tier_for_margin(int(out["margin"]), tuning)
	out["tier"] = Onboarding.tier_of(onboarding, quest, tier, int(out["fit"]["fit"]))
	if not Onboarding.gentle(onboarding, quest):
		_press_on(out, members, ctx)
	var cap := float(talents["work_multiplier_cap"])
	if cap >= 0.0 and float(out["tier"]["work_multiplier"]) > cap:
		out["tier"] = (out["tier"] as Dictionary).duplicate()
		out["tier"]["work_multiplier"] = cap
	out["work_days"] = Outcome.work_days(quest.work_days, out["tier"], tuning)
	var fates := Outcome.roll_harm(member_ids, out["tier"], ctx["rng"], harm_weights(members, tuning))
	out["fates"] = fates
	Onboarding.tell(onboarding, &"soften", [fates, quest])
	apply_harm_talents(fates, spared, member_ids, talents, out["tier"], quest)
	out["soaked"] = Loot.apply_soak(fates, member_ids, Loot.soak(kit, data))
	var knees_days := apply_trip_penalties(fates, members, quest)

	# Anyone who comes home hurt, newly or from before, slows the return.
	var anyone_injured := false
	var anyone_alive := false
	for adventurer: Adventurer in members:
		var fate: String = fates[adventurer.id]
		if fate == Outcome.FATE_DEAD:
			continue
		anyone_alive = true
		if fate != Outcome.FATE_NONE or adventurer.condition != Adventurer.Condition.HEALTHY:
			anyone_injured = true
	out["returns"] = bool(out["tier"]["returns"]) and anyone_alive
	var return_day := day + Outcome.days_away(
		quest.distance_days, int(out["work_days"]), anyone_injured, out["tier"], tuning)
	return_day += knees_days
	var sooner := int(talents["days_away_less"])
	if sooner > 0:
		var soonest := day + 2 * quest.distance_days + tuning.get_int("duration.min_work_days")
		return_day = maxi(soonest, return_day - sooner)
	out["return_day"] = return_day
	out["expected_return_day"] = Outcome.expected_return_day(day, quest.distance_days, quest.work_days)
	return out


## The fit score and every adjustment that went into it, with the kit lent
## counted. The same path for dispatch and for F3's preview.
static func fit(ctx: Dictionary) -> Dictionary:
	var data: GameData = ctx["data"]
	var extras: Dictionary = (ctx.get("extras", {}) as Dictionary).duplicate()
	extras["armoury"] = ctx.get("kit", [])
	return Fit.breakdown(fit_members(_members(ctx), data.tuning), fit_quest(ctx["quest"]), data, extras)


## What the party brings as a whole that the people themselves decide:
## chemistry, talents for this quest, attributes, flawed kit, and how ready it
## is for hidden hazards (the best of a talent or an expert's field skill for
## each tag, plus Wisdom). What the campaign decides, drills and rivals, is
## the caller's to add as "bonus" (Simulation._fit_extras).
static func party_extras(members: Array[Adventurer], quest: Quest, combined: Dictionary, data: GameData) -> Dictionary:
	var tuning := data.tuning
	var talent_relief: Dictionary = combined["hazard_relief"]
	var field_relief := FieldSkills.relief(members, tuning)
	var wisdom := Attributes.wisdom_relief(members, tuning)
	var relief := {}
	for tag: String in data.tags:
		var percent := maxi(int(talent_relief.get(tag, 0)), int(field_relief.get(tag, 0))) + wisdom
		if percent > 0:
			relief[tag] = mini(100, percent)
	var kit := 0
	for adventurer: Adventurer in members:
		kit += adventurer.kit_fit()
	return {
		"bonus": 0.0,
		"cohesion": Chemistry.party_cohesion(members, combined, tuning),
		"talent_fit": Talents.fit_bonus(combined, quest.visible_tags, quest.work_days),
		"attribute_fit": Attributes.fit_bonus(members, quest.visible_tags + quest.hidden_hazards, tuning),
		"kit": float(kit),
		"hazard_relief": relief,
	}


## Each member as Fit.breakdown reads them.
static func fit_members(members: Array[Adventurer], tuning: Tuning) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for adventurer: Adventurer in members:
		out.append({
			"skills": adventurer.effective_skills(),
			"rank": adventurer.true_rank,
			"condition_fit": adventurer.condition_fit(tuning),
			"misfiled": adventurer.is_misfiled(),
			"morale": adventurer.morale,
			"discipline": adventurer.temperament("discipline", tuning),
		})
	return out


## The quest as Fit.breakdown reads it.
static func fit_quest(quest: Quest) -> Dictionary:
	return {
		"true_rank": quest.true_rank,
		"party_size": quest.party_size,
		"visible_tags": quest.visible_tags,
		"hidden_hazards": quest.hidden_hazards,
		"work_days": quest.work_days,
	}


## How likely each member is to be the one hurt when a tier hurts one: a
## worn-out member weighs more.
static func harm_weights(members: Array[Adventurer], tuning: Tuning) -> Dictionary:
	var out := {}
	var extra := tuning.get_int("fatigue.worn_out_harm_percent")
	for adventurer: Adventurer in members:
		out[adventurer.id] = 100 + (extra if adventurer.fatigue_band(tuning) >= 2 else 0)
	return out


## Talents that change who comes home hurt, after the harm is drawn: Shield
## wall takes the one injury, Hold the line saves one life (if the party comes
## home at all), Shoulder to the Door and the like spare one ally an injury.
## Changes fates and adds to spared in place.
static func apply_harm_talents(fates: Dictionary, spared: Array[Dictionary], member_ids: Array[String],
		talents: Dictionary, tier: Dictionary, quest: Quest) -> void:
	var hurt_fates := [Outcome.FATE_HURT, Outcome.FATE_BADLY_HURT]
	var shield := str(talents["takes_one_hurt"])
	var harm := str(tier["harm"])
	if not shield.is_empty() and (harm == "one_hurt" or harm == "one_badly_hurt"):
		for member_id: String in member_ids:
			if member_id != shield and hurt_fates.has(fates[member_id]):
				fates[shield] = fates[member_id]
				fates[member_id] = Outcome.FATE_NONE
				spared.append({"holder": shield, "spared": member_id, "life": false})
				break
	var saver := str(talents["prevents_one_death"])
	if not saver.is_empty() and bool(tier["returns"]):
		for member_id: String in member_ids:
			if fates[member_id] == Outcome.FATE_DEAD:
				fates[member_id] = Outcome.FATE_BADLY_HURT
				if member_id != saver:
					spared.append({"holder": saver, "spared": member_id, "life": true})
				break
	for guard: Dictionary in talents["injury_guards"]:
		var tags: Array = guard["tags"]
		if not tags.is_empty() and not tags.any(func(tag: Variant) -> bool:
				return quest.visible_tags.has(str(tag)) or quest.hidden_hazards.has(str(tag))):
			continue
		for member_id: String in member_ids:
			if member_id != str(guard["id"]) and hurt_fates.has(fates[member_id]):
				fates[member_id] = Outcome.FATE_NONE
				spared.append({"holder": str(guard["id"]), "spared": member_id, "life": false})
				break


## Long trips are hard on some: anyone whose sheet has a trip_penalty slows
## the party on a quest far enough out, and comes home hurt if nothing worse
## happened. Changes fates in place. Returns the extra days.
static func apply_trip_penalties(fates: Dictionary, members: Array[Adventurer], quest: Quest) -> int:
	var extra := 0
	for adventurer: Adventurer in members:
		var penalty: Variant = adventurer.sheet.get("trip_penalty", {})
		if not penalty is Dictionary or quest.distance_days < int((penalty as Dictionary).get("from_distance", 999)):
			continue
		extra = maxi(extra, int(penalty.get("extra_days", 0)))
		if str(penalty.get("comes_back", "")) == "hurt" and fates[adventurer.id] == Outcome.FATE_NONE:
			fates[adventurer.id] = Outcome.FATE_HURT
	return extra


## A Retreat may become a Costly success if someone brave enough will not let
## the party turn back. The chance comes from the bravest member's courage,
## drawn with a generator of the party's own; pressing on gets someone badly hurt.
static func _press_on(out: Dictionary, members: Array[Adventurer], ctx: Dictionary) -> void:
	if str(out["tier"]["id"]) != "retreat" or members.is_empty():
		return
	var tuning: Tuning = (ctx["data"] as GameData).tuning
	var bravest := members[0]
	for adventurer: Adventurer in members:
		if adventurer.temperament("courage", tuning) > bravest.temperament("courage", tuning):
			bravest = adventurer
	var chance := (bravest.temperament("courage", tuning) - 50) * tuning.get_int("temperament.press_on_percent_per_point")
	# Rivals push each other on.
	chance += int(ctx.get("rival_pairs", 0)) * tuning.get_int("rivals.press_on_percent")
	if chance <= 0:
		return
	var picker := RandomNumberGenerator.new()
	picker.seed = ("%d|press_on:%d" % [int(ctx["seed"]), int(ctx["party_id"])]).hash()
	if picker.randi_range(1, 100) > chance:
		return
	var pressed := Outcome.tier_by_id("costly_success", tuning).duplicate()
	pressed["harm"] = "one_badly_hurt"
	out["tier"] = pressed
	out["pressed_on_by"] = bravest.id


static func _members(ctx: Dictionary) -> Array[Adventurer]:
	var out: Array[Adventurer] = []
	out.assign(ctx.get("members", []))
	return out


static func _ids(members: Array[Adventurer]) -> Array[String]:
	var out: Array[String] = []
	for adventurer: Adventurer in members:
		out.append(adventurer.id)
	return out
