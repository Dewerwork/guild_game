class_name Fit
extends RefCounted
## The fit score: how well a party suits a quest. The player never sees it.


## Works out the fit score and every adjustment that went into it.
##
## members: one Dictionary per member: {"skills": {tag: rating}, "rank": int,
## "hurt": bool, "misfiled": bool, "morale": int}. A member given a "class" and
## no "skills" rates 1 in each tag the class covers. "misfiled" and "morale"
## may be left out.
## quest: {"true_rank": int, "party_size": int, "visible_tags": list, "hidden_hazards": list}.
## kit: the item ids the party carries. extra: a flat adjustment, such as the
## bonus a rescue party gets for only having to get people out.
## Returns {"fit": int, "raw": float, "rank_gap": float, "coverage": float,
## "size": float, "condition": float, "surprise": float, "misfiled": float,
## "morale": float, "kit": float, "extra": float}.
static func breakdown(members: Array[Dictionary], quest: Dictionary, data: GameData, kit: Array = [],
		extra: float = 0.0) -> Dictionary:
	var tuning := data.tuning
	var count := members.size()

	var rank_sum := 0
	var hurt_count := 0
	var misfiled_count := 0
	var morale := 0.0
	for member: Dictionary in members:
		rank_sum += int(member["rank"])
		if member.get("hurt", false):
			hurt_count += 1
		if member.get("misfiled", false):
			misfiled_count += 1
		if member.has("morale"):
			match Reactions.morale_band(int(member["morale"]), tuning):
				"high":
					morale += tuning.get_float("fit.per_high_morale_member")
				"low":
					morale += tuning.get_float("fit.per_low_morale_member")

	# The gap is per rank of difference between the party's mean rank and the
	# quest's true rank. Kept as one division so halves stay exact.
	var rank_gap := 0.0
	if count > 0:
		var difference := rank_sum - count * int(quest["true_rank"])
		rank_gap = tuning.get_float("fit.per_rank_gap") * float(difference) / float(count)

	# A tag is covered if anyone in the party rates at least 1 in it. Each
	# point the best of them rates above 1 adds a little more.
	var coverage := 0.0
	for tag: String in quest["visible_tags"]:
		var best := 0
		for member: Dictionary in members:
			best = maxi(best, skill_of(member, tag, data))
		if best >= 1:
			coverage += tuning.get_float("fit.per_covered_tag") + float(best - 1) * tuning.get_float("fit.per_extra_skill_point")
		else:
			coverage += tuning.get_float("fit.per_uncovered_tag")

	var suggested := int(quest["party_size"])
	var size := float(maxi(0, suggested - count)) * tuning.get_float("fit.per_member_short") \
		+ float(maxi(0, count - suggested)) * tuning.get_float("fit.per_member_over")

	var condition := float(hurt_count) * tuning.get_float("fit.per_hurt_member")
	var surprise := float((quest["hidden_hazards"] as Array).size()) * tuning.get_float("fit.per_hidden_hazard")
	var misfiled := float(misfiled_count) * tuning.get_float("fit.per_misfiled_member")

	var demands: Array = (quest["visible_tags"] as Array) + (quest["hidden_hazards"] as Array)
	var kit_points := float(Loot.kit_bonus(kit, demands, data))

	var raw := tuning.get_float("fit.base") + rank_gap + coverage + size + condition + surprise + misfiled + morale \
		+ kit_points + extra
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
		"kit": kit_points,
		"extra": extra,
	}


## How a member rates in a tag: from their skills, or 1 for each tag their class covers.
static func skill_of(member: Dictionary, tag: String, data: GameData) -> int:
	if member.has("skills"):
		return int((member["skills"] as Dictionary).get(tag, 0))
	return 1 if data.class_covers(str(member.get("class", "")), tag) else 0
