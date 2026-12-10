class_name LayerFit
extends RefCounted
## Each layer's fit with layers on (quest resolution 5.4): the road out, the
## work, and the road home. Fit.breakdown works out the terms every layer
## shares, against the layer's own tags and hazards; this file swaps in the
## layer's own base and rank term, adds what the party carries with no cap,
## charges the harm taken so far, and adds it all up with a floor of fit.min
## and no ceiling (FIT-4). With pooling on (Q3) it pools the field skills and
## attributes of the members still on their feet: what the field skills add
## to covered tags and take off gaps, the layer's attributes, Persuasion's
## steadying, and Survival on the road. With hazards on (Q4) each hidden
## hazard costs what Hazards says for whether it was seen and covered, and
## anyone who turned back is no longer in the party.

const TRAVEL := "travel"
const MAIN := "main"
const RETURN := "return"


## The fit of one layer and every term in it.
## ctx: Resolver's context. road: Roads.for_quest ({} for a quest with no
## distance). so_far: what earlier layers did, all optional: {"fates": {id:
## fate}, "fatigue": {id: fatigue gained}, "carried": {id: item id},
## "spent": {id: true} (consumables used up: read and written), "main_bonus":
## what the road out's tier adds at the work (Swift's), "held_back": {id:
## layer} (who turned back while the rest went on), "hazards": the layer's
## hazards as met (Hazards.meet; without it, as if unseen), "encounter": what
## followed the party home (ReturnTrouble), one more hazard of the road home}.
## Returns Fit.breakdown's keys, with "armoury" the gear's bonus, plus "layer",
## "base", "gear", "carried", "swift", "gear_used", "field" (Survival's fit on
## the road), "pools" ({field skill: pooled rating}, {} with pooling off),
## "field_bonus" and "softened" (FieldSkills.cover_bonus and softened, as
## Fit read them) and "skill_notes" (FieldSkills.notes).
static func breakdown(layer: String, ctx: Dictionary, road: Dictionary, so_far: Dictionary = {}) -> Dictionary:
	var data: GameData = ctx["data"]
	var tuning := data.tuning
	var quest: Quest = ctx["quest"]
	var fates: Dictionary = so_far.get("fates", {})
	var fatigue: Dictionary = so_far.get("fatigue", {})
	var held_back: Dictionary = so_far.get("held_back", {})
	var members: Array[Dictionary] = []
	var standing: Array[Adventurer] = []
	var ranks: Array[int] = []
	var carried_harm := 0.0
	for adventurer: Adventurer in ctx.get("members", []):
		var fate := str(fates.get(adventurer.id, Outcome.FATE_NONE))
		if fate == Outcome.FATE_DEAD or held_back.has(adventurer.id):
			continue
		ranks.append(adventurer.true_rank)
		var member := Resolver.fit_member(adventurer, tuning, int(fatigue.get(adventurer.id, 0)))
		if fate == Outcome.FATE_BADLY_HURT:
			# Carried, not fighting: they count in the mean rank, not in what
			# the party can do (B38, B48).
			member["skills"] = {}
			carried_harm += tuning.get_float("harm.carried_badly_hurt")
		else:
			standing.append(adventurer)
			if fate == Outcome.FATE_HURT:
				carried_harm += tuning.get_float("harm.carried_hurt")
		members.append(member)

	var tags := tags_of(layer, quest, road)
	var hazards := hazards_of(layer, quest, so_far)
	var extras: Dictionary = (ctx.get("extras", {}) as Dictionary).duplicate()
	extras["armoury"] = []
	if layer != MAIN:
		extras["talent_fit"] = Talents.fit_bonus(ctx["talents"], tags, quest.work_days)
		# Before pooling, attributes count nothing on the road.
		extras["attribute_fit"] = 0.0
	var pools := {}
	var field := 0.0
	var notes: Array[Dictionary] = []
	if Pooling.on(tuning):
		pools = FieldSkills.pools(standing, data)
		extras["field_bonus"] = FieldSkills.cover_bonus(layer, tags, pools, data)
		extras["softened"] = FieldSkills.softened(tags, pools, data)
		extras["attribute_fit"] = Attributes.layer_fit(layer, standing, tags, data)
		if FieldSkills.best_with("friction", pools, data) >= tuning.get_int("persuasion.steadies_morale_at"):
			extras["low_morale_scale"] = 0.5
		if layer != MAIN:
			field = FieldSkills.amount("road_fit_per_point", pools, data)
		var covered: Array[String] = []
		for tag: String in tags:
			if standing.any(func(adventurer: Adventurer) -> bool: return adventurer.skill(tag) >= 1):
				covered.append(tag)
		notes = FieldSkills.notes(layer, standing, tags, covered, pools, data)
	var carried := {}
	for member_id: Variant in so_far.get("carried", {}):
		if not held_back.has(member_id):
			carried[member_id] = so_far["carried"][member_id]
	var spent: Dictionary = so_far.get("spent", {})
	if Hazards.on(tuning):
		var met: Array = so_far["hazards"] if so_far.has("hazards") \
			else Hazards.unseen(layer, ctx, standing, pools, carried, fates, spent, so_far)
		extras["surprise"] = Hazards.surprise(met)
		if bool(tuning.value("gear.covers_visible_tags")):
			var gear_cover: Array[String] = []
			for tag: String in tags:
				if not Hazards.gear_for(tag, carried, fates, spent, data).is_empty():
					gear_cover.append(tag)
			extras["gear_cover"] = gear_cover
	var terms := Fit.breakdown(members, {
		"true_rank": quest.true_rank,
		"party_size": quest.party_size,
		"visible_tags": tags,
		"hidden_hazards": hazards,
		"work_days": quest.work_days,
	}, data, extras)

	var gear := Gear.layer_bonus(carried, fates, tags, hazards, spent, data)
	var base := tuning.get_float("fit.base")
	var rank := float(terms["rank_gap"])
	var misfiled := float(terms["misfiled"])
	var swift := 0.0
	if layer == MAIN:
		swift = float(so_far.get("main_bonus", 0))
	else:
		# The slip's distance sets the road's base, not the days walked (B49);
		# with navigation, the days walked that way (CHG-3).
		var walked := float(quest.distance_days)
		var trip: Dictionary = ctx.get("trip", {})
		if not trip.is_empty():
			walked = float(SimMath.round_half_up(float(trip["back_days" if layer == RETURN else "out_days"])))
		base = tuning.get_float("road.base") - tuning.get_float("road.per_day") * walked
		rank = Roads.rank_term(int(road.get("danger_rank", 1)), ranks, tuning)
		misfiled = 0.0
	if Pooling.on(tuning):
		# What pooling adds to an average party, every layer's base gives back
		# (Q3's balance): field skills and attributes decide who is better or
		# worse than that.
		base += tuning.get_float("pool.base_shift")
	if Hazards.on(tuning):
		# A party that turns back from a hazard it has seen completes
		# nothing, safe as it comes home; every layer's base gives this back
		# so that a strong party still completes as often as before hidden
		# hazards (Q4's balance, 6.4).
		base += tuning.get_float("hazard.base_shift")

	var out := terms.duplicate()
	out["layer"] = layer
	out["base"] = base
	out["rank_gap"] = rank
	out["misfiled"] = misfiled
	out["gear"] = float(gear["bonus"])
	out["armoury"] = float(gear["bonus"])
	out["gear_used"] = gear["used"]
	out["carried"] = carried_harm
	out["swift"] = swift
	out["field"] = field
	out["pools"] = pools
	out["field_bonus"] = extras.get("field_bonus", {})
	out["softened"] = extras.get("softened", {})
	out["skill_notes"] = notes
	var raw := base + rank + float(terms["coverage"]) + float(terms["size"]) + float(terms["condition"]) \
		+ float(terms["surprise"]) + misfiled + float(terms["morale"]) + float(terms["cohesion"]) \
		+ float(terms["talents"]) + float(terms["discipline"]) + float(terms["attributes"]) + float(terms["kit"]) \
		+ float(gear["bonus"]) + float(terms["bonus"]) + carried_harm + swift + field
	out["raw"] = raw
	out["fit"] = maxi(tuning.get_int("fit.min"), SimMath.round_half_up(raw))
	return out


## The tags a layer asks the party to be ready for: the road's each way
## (or the quest's own road_tags and return_tags), or the slip's at the work.
static func tags_of(layer: String, quest: Quest, road: Dictionary) -> Array[String]:
	var out: Array[String] = []
	match layer:
		TRAVEL:
			out.assign(road.get("tags_out", []))
		RETURN:
			out.assign(road.get("tags_back", []))
		_:
			out.assign(quest.visible_tags)
	return out


## The hidden hazards waiting in a layer: the road's own on the way out or
## home, the quest's hidden hazards at the work (B9), and on the way home
## whatever followed the party (so_far's "encounter", ReturnTrouble), last,
## even when the road already has a hazard with its tag.
static func hazards_of(layer: String, quest: Quest, so_far: Dictionary = {}) -> Array[String]:
	var out: Array[String] = []
	if layer == MAIN:
		out.assign(quest.hidden_hazards)
		return out
	for entry: Dictionary in quest.road_hazards:
		if str(entry["layer"]) == layer and not out.has(str(entry["tag"])):
			out.append(str(entry["tag"]))
	var encounter: Dictionary = so_far.get("encounter", {})
	if layer == RETURN and not encounter.is_empty():
		out.append(str(encounter["tag"]))
	return out
