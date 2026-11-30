class_name Fit
extends RefCounted
## The fit score: how well a party suits a quest. The player never sees it.


## Works out the fit score and every adjustment that went into it.
##
## members: one Dictionary per member: {"class": String, "rank": int, "hurt": bool},
## and optionally "morale": int (50 if left out).
## quest: {"true_rank": int, "party_size": int, "visible_tags": list, "hidden_hazards": list}.
## kit: the item ids the party carries. extra: a flat adjustment, such as the
## bonus a rescue party gets for only having to get people out.
## Returns {"fit": int, "raw": float, "rank_gap": float, "coverage": float,
## "size": float, "condition": float, "surprise": float, "kit": float,
## "spirits": float, "extra": float}.
static func breakdown(members: Array[Dictionary], quest: Dictionary, data: GameData, kit: Array = [],
		extra: float = 0.0) -> Dictionary:
	var tuning := data.tuning
	var count := members.size()

	var rank_sum := 0
	var hurt_count := 0
	for member: Dictionary in members:
		rank_sum += int(member["rank"])
		if member.get("hurt", false):
			hurt_count += 1

	# The gap is per rank of difference between the party's mean rank and the
	# quest's true rank. Kept as one division so halves stay exact.
	var rank_gap := 0.0
	if count > 0:
		var difference := rank_sum - count * int(quest["true_rank"])
		rank_gap = tuning.get_float("fit.per_rank_gap") * float(difference) / float(count)

	var coverage := 0.0
	for tag: String in quest["visible_tags"]:
		var covered := false
		for member: Dictionary in members:
			if data.class_covers(str(member["class"]), tag):
				covered = true
				break
		coverage += tuning.get_float("fit.per_covered_tag") if covered else tuning.get_float("fit.per_uncovered_tag")

	var suggested := int(quest["party_size"])
	var size := float(maxi(0, suggested - count)) * tuning.get_float("fit.per_member_short") \
		+ float(maxi(0, count - suggested)) * tuning.get_float("fit.per_member_over")

	var condition := float(hurt_count) * tuning.get_float("fit.per_hurt_member")
	var surprise := float((quest["hidden_hazards"] as Array).size()) * tuning.get_float("fit.per_hidden_hazard")

	var demands: Array = (quest["visible_tags"] as Array) + (quest["hidden_hazards"] as Array)
	var kit_points := float(Loot.kit_bonus(kit, demands, data))

	# Spirits: the mean of each member's adjustment for low or high morale.
	var spirits := 0.0
	if count > 0:
		var spirit_sum := 0.0
		for member: Dictionary in members:
			var morale := int(member.get("morale", 50))
			if morale < tuning.get_int("fit.low_morale_below"):
				spirit_sum += tuning.get_float("fit.low_morale")
			elif morale >= tuning.get_int("fit.high_morale_from"):
				spirit_sum += tuning.get_float("fit.high_morale")
		spirits = spirit_sum / float(count)

	var raw := tuning.get_float("fit.base") + rank_gap + coverage + size + condition + surprise + kit_points + spirits + extra
	var fit := clampi(SimMath.round_half_up(raw), tuning.get_int("fit.min"), tuning.get_int("fit.max"))
	return {
		"fit": fit,
		"raw": raw,
		"rank_gap": rank_gap,
		"coverage": coverage,
		"size": size,
		"condition": condition,
		"surprise": surprise,
		"kit": kit_points,
		"spirits": spirits,
		"extra": extra,
	}
