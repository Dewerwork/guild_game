class_name Fit
extends RefCounted
## The fit score: how well a party suits a quest. The player never sees it.


## Works out the fit score and every adjustment that went into it.
##
## members: one Dictionary per member: {"skills": {tag: rating}, "rank": int,
## "hurt": bool, "misfiled": bool, "morale": int}. A member given a "class" and
## no "skills" rates 1 in each tag the class covers. "misfiled" and "morale"
## may be left out.
## Members may also give "discipline": int, and "condition_fit": float, what
## their named conditions and fatigue take off (see Adventurer.condition_fit).
## "hurt" is the old shape, from before conditions had names: it counts
## fit.per_hurt_member, and the simulation no longer passes it.
## quest: {"true_rank": int, "party_size": int, "visible_tags": list, "hidden_hazards": list},
## and "work_days": int if the discipline term should count.
## extras: what the party brings as a whole, all optional: {"cohesion": float
## (Chemistry.party_cohesion), "talent_fit": float (Talents.fit_bonus),
## "attribute_fit": float (Attributes.fit_bonus), "kit": float (what members'
## flawed kit costs), "hazard_relief": {tag: percent}, "armoury": Array (item
## ids lent from the guild's armoury), "bonus": float (a flat adjustment, such
## as a rescue party's for only having to get people out)}. With pooling on
## (quest resolution Q3) LayerFit adds "field_bonus": {tag: int} (FIT-7, what
## the party's field skills add to a covered tag's strength, which never
## falls below 1), "softened": {tag: percent} (FIT-8, off an uncovered tag's
## cost) and "low_morale_scale": float (Persuasion's, on the low-morale cost).
## With hazards on (Q4) it adds "surprise": float, what the hidden hazards
## cost all told (Hazards.surprise), in place of fit.per_hidden_hazard less
## relief, and, with gear.covers_visible_tags, "gear_cover": [tag], the
## visible tags nobody covers that a carried item stands in for at strength 1.
## Returns {"fit": int, "raw": float, "rank_gap": float, "coverage": float,
## "size": float, "condition": float, "surprise": float, "misfiled": float,
## "morale": float, "cohesion": float, "talents": float, "discipline": float,
## "attributes": float, "kit": float, "armoury": float, "bonus": float}.
static func breakdown(members: Array[Dictionary], quest: Dictionary, data: GameData, extras: Dictionary = {}) -> Dictionary:
	var tuning := data.tuning
	var count := members.size()

	var rank_sum := 0
	var hurt_count := 0
	var condition_fit := 0.0
	var misfiled_count := 0
	var undisciplined := 0
	var morale := 0.0
	for member: Dictionary in members:
		if member.has("discipline") and int(member["discipline"]) <= tuning.get_int("temperament.undisciplined_at"):
			undisciplined += 1
		rank_sum += int(member["rank"])
		if member.get("hurt", false):
			hurt_count += 1
		condition_fit += float(member.get("condition_fit", 0.0))
		if member.get("misfiled", false):
			misfiled_count += 1
		if member.has("morale"):
			match Reactions.morale_band(int(member["morale"]), tuning):
				"high":
					morale += tuning.get_float("fit.per_high_morale_member")
				"low":
					morale += tuning.get_float("fit.per_low_morale_member") * float(extras.get("low_morale_scale", 1.0))

	# The gap is per rank of difference between the party's mean rank and the
	# quest's true rank. Kept as one division so halves stay exact.
	var rank_gap := 0.0
	if count > 0:
		var difference := rank_sum - count * int(quest["true_rank"])
		rank_gap = tuning.get_float("fit.per_rank_gap") * float(difference) / float(count)

	# A tag is covered if anyone in the party rates at least 1 in it. Each
	# point the best of them rates above 1 adds a little more, and so do the
	# party's field skills, with pooling on.
	var coverage := 0.0
	var field_bonus: Dictionary = extras.get("field_bonus", {})
	var softened: Dictionary = extras.get("softened", {})
	var gear_cover: Array = extras.get("gear_cover", [])
	for tag: String in quest["visible_tags"]:
		var best := 0
		for member: Dictionary in members:
			best = maxi(best, skill_of(member, tag, data))
		if best < 1 and gear_cover.has(tag):
			coverage += tuning.get_float("fit.per_covered_tag")
		elif best >= 1:
			var strength := maxi(1, best + int(field_bonus.get(tag, 0)))
			coverage += tuning.get_float("fit.per_covered_tag") + float(strength - 1) * tuning.get_float("fit.per_extra_skill_point")
		else:
			coverage += tuning.get_float("fit.per_uncovered_tag") * (1.0 - float(softened.get(tag, 0)) / 100.0)

	var suggested := int(quest["party_size"])
	var size := float(maxi(0, suggested - count)) * tuning.get_float("fit.per_member_short") \
		+ float(maxi(0, count - suggested)) * tuning.get_float("fit.per_member_over")

	var condition := float(hurt_count) * tuning.get_float("fit.per_hurt_member") + condition_fit
	# A hidden hazard costs less when someone's talent prepares the party for it.
	var relief: Dictionary = extras.get("hazard_relief", {})
	var surprise := 0.0
	for hazard: Variant in quest["hidden_hazards"]:
		surprise += tuning.get_float("fit.per_hidden_hazard") * (1.0 - float(relief.get(str(hazard), 0)) / 100.0)
	if extras.has("surprise"):
		surprise = float(extras["surprise"])
	var misfiled := float(misfiled_count) * tuning.get_float("fit.per_misfiled_member")
	if Growth.misfiling_slows(tuning):
		# Misfiling costs growth instead of fit (quest resolution Q8, FIT-5).
		misfiled = 0.0

	var limit := tuning.get_float("fit.cohesion_limit")
	var cohesion := clampf(float(extras.get("cohesion", 0.0)) * tuning.get_float("fit.per_cohesion_point"), -limit, limit)
	var talents := float(extras.get("talent_fit", 0.0))
	var attributes := float(extras.get("attribute_fit", 0.0))
	var kit := float(extras.get("kit", 0.0))
	var discipline := 0.0
	if int(quest.get("work_days", 0)) >= tuning.get_int("temperament.long_job_days"):
		discipline = float(undisciplined) * tuning.get_float("fit.per_undisciplined_member_long_job")
	var demands: Array = (quest["visible_tags"] as Array) + (quest["hidden_hazards"] as Array)
	var armoury := float(Loot.kit_bonus(extras.get("armoury", []), demands, data))
	var bonus := float(extras.get("bonus", 0.0))

	var raw := tuning.get_float("fit.base") + rank_gap + coverage + size + condition + surprise + misfiled + morale \
		+ cohesion + talents + discipline + attributes + kit + armoury + bonus
	var fit := clampi(SimMath.round_half_up(raw), tuning.get_int("fit.min"), tuning.get_int("fit.max"))
	return {
		"fit": fit,
		"raw": raw,
		"rank_gap": rank_gap,
		"coverage": coverage,
		"size": size,
		"condition": condition,
		"surprise": surprise,
		"misfiled": misfiled,
		"morale": morale,
		"cohesion": cohesion,
		"talents": talents,
		"discipline": discipline,
		"attributes": attributes,
		"kit": kit,
		"armoury": armoury,
		"bonus": bonus,
	}


## How a member rates in a tag: from their skills, or 1 for each tag their class covers.
static func skill_of(member: Dictionary, tag: String, data: GameData) -> int:
	if member.has("skills"):
		return int((member["skills"] as Dictionary).get(tag, 0))
	return 1 if data.class_covers(str(member.get("class", "")), tag) else 0
