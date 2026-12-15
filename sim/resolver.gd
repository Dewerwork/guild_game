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
## With layers on it may also hold "carried": {member id: item id} (who
## carries what, B46; without it the kit goes out in member order), "road"
## (Roads.for_quest; worked out if missing) and "layer_rolls": {"travel": n,
## "return": n} (rolls a test fixes; the rest are drawn; "trip", a walk a
## test fixes). With navigation on, "route" (Navigation.route_of) and
## "road_state" (RoadNotes.state); the walk writes "trip" on it. With
## enchantments on (K2), "enchants": the kit as the armoury has it
## (Enchant.kit_of_uids; without it, as the items' records have it). With
## the rooms automatic (K8), "hurt" and "hurt_known": the members sent out
## hurt, by the truth and by what is on file (Infirmary.hurt_ids), who count
## a level lower on the puzzle's lines.
##
## The result:
##   "fit": Dictionary (Fit.breakdown), "roll": int, "margin": int,
##   "tier": Dictionary, "fates": {id: Outcome.FATE_*}, "work_days": int,
##   "returns": bool, "return_day": int, "expected_return_day": int,
##   "spared": Array[Dictionary], "soaked": int, "pressed_on_by": String.
## With layers on also: "layers" (one entry per layer reached, 5.2),
## "reached_work": bool, "loot_lost": bool, "harm_tags": {id: the tags of the
## layer where their worst harm happened}, "fatigue": {id: fatigue gained on
## the road}, "road_id": String. The fit, roll and margin are the main
## layer's, or the road's for a party that never reached the work. With
## hazards on also "held_back": {id: the layer where they turned back while
## the rest went on} (Hazards). With return trouble on, the road home's layer
## also holds "encounter" (what followed the party home, or {}),
## "encounter_chance" and "encounter_carrying" (ReturnTrouble). With medicine
## on also "medicine" (Medicine.result: what was treated and used, who was
## dressed, herbs carried home and what waits for arrival), and each layer's
## "treated" and "found" are filled.


## True when a quest with a distance resolves in three layers (Q2's switch).
static func layers_on(tuning: Tuning) -> bool:
	return bool(tuning.value("resolution.layers"))


## The main tier a party falls back to: on a retrieval job lost on the way
## home, and the tier pressing on can lift.
const RETREAT := "retreat"


static func resolve(ctx: Dictionary) -> Dictionary:
	var tuning := (ctx["data"] as GameData).tuning
	if Puzzle.on(tuning):
		return _puzzle(ctx)
	if layers_on(tuning):
		return _layered(ctx)
	return _single(ctx)


## One roll for the whole trip: the rules before layers.
static func _single(ctx: Dictionary) -> Dictionary:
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
	var tier := Outcome.tier_after_roll(tuning.tiers(), int(out["margin"]), int(out["roll"]), tuning)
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


## Three layers, with layers on (quest resolution 7.2): the road out, the
## work, and the road home, each with its own fit, roll, tier and harm. A
## quest with no distance has only the work. The main roll is the caller's
## draw; every other draw comes from a generator of the party's own, so the
## main generator moves by one draw per dispatch whatever the road does.
static func _layered(ctx: Dictionary) -> Dictionary:
	var data: GameData = ctx["data"]
	var tuning := data.tuning
	var quest: Quest = ctx["quest"]
	var members := _members(ctx)
	var day := int(ctx["day"])
	var road: Dictionary = ctx["road"] if ctx.has("road") else Roads.for_quest(quest, data)
	var on_road := quest.distance_days > 0 and not road.is_empty()
	# With navigation the trip is walked first, and the road is the cells it
	# crossed (CHG-2, CHG-4).
	var trip := {}
	if on_road and Navigation.on(tuning) and not (ctx.get("route", {}) as Dictionary).is_empty():
		var forced: Dictionary = ctx.get("layer_rolls", {})
		trip = forced["trip"] if forced.has("trip") else Navigation.walk(ctx)
		ctx["trip"] = trip
		road = Roads.from_trip(trip, quest, data, ctx.get("road_state"), day)
	var state := _trip_state(ctx, members)
	var fates: Dictionary = state["fates"]
	var spared: Array[Dictionary] = []
	var layers: Array[Dictionary] = []
	var out := {
		"spared": spared,
		"pressed_on_by": "",
		"layers": layers,
		"road_id": str(road.get("id", "")),
		"reached_work": true,
		"loot_lost": false,
		"work_days": 0,
		"trip": trip,
	}
	var days := 0

	# The road out.
	var travel := {}
	if on_road:
		var rng := _generator(ctx, "travel")
		travel = _road_layer(LayerFit.TRAVEL, ctx, road, state, rng, tuning.get_list("tiers_travel"))
		layers.append(travel)
		var travel_tier: Dictionary = travel["tier"]
		if bool(travel_tier.get("hard_going", false)):
			_tire_one(state, members, rng, tuning)
		state["main_bonus"] = int(travel_tier.get("main_bonus", 0))
		if not bool(travel_tier.get("reaches_work", true)):
			out["reached_work"] = false
			# Home the way they came, from wherever they turned (B39).
			travel["days"] = maxi(1, layer_days(quest, travel, data, trip, false)) + int(travel_tier["late_days"])
			days += int(travel["days"])
			out["fit"] = travel["fit"]
			out["roll"] = travel["roll"]
			out["margin"] = travel["margin"]
			out["tier"] = _counted_as(travel_tier, tuning)
			return _finish(out, ctx, state, members, day + days,
				bool(travel_tier["returns"]) or not _held(state).is_empty())
		if not trip.is_empty() and str(trip["reached"]) != Navigation.SITE:
			# Lost heart, or found nothing where they thought the site was:
			# home again, never reaching the work (ARR-3, DBT-4).
			out["reached_work"] = false
			travel["nav"] = str(trip["reached"])
			travel["days"] = maxi(1, SimMath.round_half_up(float(trip["out_days"]) + float(trip["back_days"]))) \
				+ int(travel_tier["late_days"])
			days += int(travel["days"])
			out["fit"] = travel["fit"]
			out["roll"] = travel["roll"]
			out["margin"] = travel["margin"]
			out["tier"] = Navigation.tier(str(trip["reached"]), tuning, trip.has("found"))
			return _finish(out, ctx, state, members, day + days, true)
		travel["days"] = layer_days(quest, travel, data, trip, false) + int(travel_tier["late_days"])
		days += int(travel["days"])
		_lore(travel, _with_a_say(ctx, state), data)

	# The work.
	var main := _main_layer(ctx, road, state, out)
	layers.append(main)
	var main_tier: Dictionary = main["tier"]
	out["tier"] = main_tier
	days += int(out["work_days"]) + int(main_tier["late_days"])
	main["days"] = int(out["work_days"]) + int(main_tier["late_days"])
	var returns := bool(main_tier["returns"])

	# The road home.
	if on_road and returns and _anyone_going(state):
		var held_before := _held(state).size()
		var followed := {}
		if ReturnTrouble.on(tuning):
			# Whatever follows the party home is one more hazard of the road home (RET).
			followed = ReturnTrouble.follow(ctx, Roads.home_of(road), state, main_tier)
		var home := _road_layer(LayerFit.RETURN, ctx, Roads.home_of(road), state, _generator(ctx, "return"), tuning.tiers())
		if not followed.is_empty():
			home["encounter"] = followed["encounter"]
			home["encounter_chance"] = followed["chance"]
			home["encounter_carrying"] = followed["carrying"]
		layers.append(home)
		var home_tier: Dictionary = home["tier"]
		home["days"] = layer_days(quest, home, data, trip, true) + int(home_tier["late_days"])
		if bool(home_tier["completed"]):
			_lore(home, _with_a_say(ctx, state), data)
		if str(home_tier["id"]) == RETREAT or _held(state).size() > held_before:
			# The long way round, for everyone or for those who would not go on.
			home["days"] = int(home["days"]) + tuning.get_int("travel.return_retreat_days")
		days += int(home["days"])
		returns = bool(home_tier["returns"])
		out["loot_lost"] = _worse_than_retreat(str(home_tier["id"]), tuning)
		if quest.retrieve and not bool(home_tier["completed"]) and bool(main_tier["completed"]) \
				and not bool(home_tier.get("hazard_turned_back", false)):
			# The thing was got and lost again: the job is not done (LAY-8).
			var failed := Outcome.tier_by_id(RETREAT, tuning).duplicate()
			failed["lost_on_return"] = true
			out["tier"] = failed
	elif on_road:
		days += quest.distance_days if trip.is_empty() else SimMath.round_half_up(float(trip["back_days"]))

	# Whoever turned back comes home with the party, safe (TMP).
	returns = returns or not _held(state).is_empty()
	var knees := apply_trip_penalties(fates, members, quest)
	var return_day := day + days + knees
	if _anyone_hurt(state, members):
		return_day += tuning.get_int("duration.injury_extra_days")
	var sooner := int((ctx["talents"] as Dictionary)["days_away_less"])
	if sooner > 0:
		var soonest := day + 2 * quest.distance_days + tuning.get_int("duration.min_work_days")
		return_day = maxi(soonest, return_day - sooner)
	return _finish(out, ctx, state, members, return_day, returns)


## The dispatch puzzle (K1; brief 6.2 and 6.3; redesign 3), with
## resolution.puzzle on: no fit and no roll. The slip's lines (Puzzle.of)
## are covered from the truth, so a claim the party leaned on counts at its
## real level, and each short line rolls on its own (Shortfall); a failed
## one costs its stake. The trip meets its lines a layer at a time: the road
## out (the slip's travel lines, then those the road draws,
## Puzzle.route_lines), the work, and the road home; a quest with no road
## meets every line at the work. Each layer's harm lands as it is met.
## Hazard discovery, pressing on, pooling, return trouble, road lore and
## herbs by the road are off (K-6); navigation still walks the route, and
## talents, armour, medicine and the week-one rails work as they do with
## layers. The result also holds "puzzle": what the clerk saw at dispatch
## ("seen", Cover.of from what the clerk knows, of the lines as the slip
## asks them or as a debrief found them, Beats.as_known, and its "gauge") and every line as the truth covered and
## rolled it ("rolled"). The main roll is drawn all the same, so the main
## generator moves as it always has.
static func _puzzle(ctx: Dictionary) -> Dictionary:
	var data: GameData = ctx["data"]
	var tuning := data.tuning
	var quest: Quest = ctx["quest"]
	var members := _members(ctx)
	var day := int(ctx["day"])
	var lines: Array = Puzzle.of(quest, data)["tags"]
	var road: Dictionary = ctx["road"] if ctx.has("road") else Roads.for_quest(quest, data)
	var on_road := quest.distance_days > 0 and not road.is_empty()
	var trip := {}
	if on_road and Navigation.on(tuning) and not (ctx.get("route", {}) as Dictionary).is_empty():
		var forced: Dictionary = ctx.get("layer_rolls", {})
		trip = forced["trip"] if forced.has("trip") else Navigation.walk(ctx)
		ctx["trip"] = trip
		road = Roads.from_trip(trip, quest, data, ctx.get("road_state"), day)
	var state := _trip_state(ctx, members)
	# The party's items, used as best helps each line (K2), and their curses.
	var kit := Enchant.of_context(ctx)
	state["kit"] = kit
	ctx["unlucky"] = Enchant.curse_level(kit, Enchant.UNLUCKY)
	var dawdle := Enchant.dawdle_days(kit, tuning) if on_road else 0
	ctx["dawdle_days"] = 2 * dawdle
	var seen := Cover.of(Beats.as_known(quest, lines, data), members, data, true, [], Enchant.known_only(kit),
		ctx.get("hurt_known", []))
	var spared: Array[Dictionary] = []
	var layers: Array[Dictionary] = []
	var out := {
		"fit": {},
		"roll": 0,
		"margin": 0,
		"spared": spared,
		"pressed_on_by": "",
		"layers": layers,
		"road_id": str(road.get("id", "")),
		"reached_work": true,
		"loot_lost": false,
		"work_days": 0,
		"trip": trip,
		"puzzle": {"seen": seen, "gauge": Cover.gauge(seen), "rolled": []},
	}
	var days := 0

	# The road out.
	if on_road:
		var travel := _puzzle_layer(LayerFit.TRAVEL, Puzzle.in_layer(lines, LayerFit.TRAVEL)
			+ Puzzle.route_lines(LayerFit.TRAVEL, road, data), ctx, state, out)
		layers.append(travel)
		var extra := int(travel["cost"]["days"]) + dawdle
		if bool(travel["cost"]["job"]):
			# Turned back: home the way they came, from wherever they turned (B39).
			out["reached_work"] = false
			travel["days"] = maxi(1, layer_days(quest, travel, data, trip, false)) + extra + dawdle
			out["tier"] = _counted_as(travel["tier"], tuning)
			return _finish(out, ctx, state, members, day + int(travel["days"]), true)
		if not trip.is_empty() and str(trip["reached"]) != Navigation.SITE:
			# Lost heart, or found nothing where they thought the site was (ARR-3, DBT-4).
			out["reached_work"] = false
			travel["nav"] = str(trip["reached"])
			travel["days"] = maxi(1, SimMath.round_half_up(float(trip["out_days"]) + float(trip["back_days"]))) + extra + dawdle
			out["tier"] = Navigation.tier(str(trip["reached"]), tuning, trip.has("found"))
			return _finish(out, ctx, state, members, day + int(travel["days"]), true)
		travel["days"] = layer_days(quest, travel, data, trip, false) + extra
		days += int(travel["days"])

	# The work.
	var main := _puzzle_layer(LayerFit.MAIN, Puzzle.in_layer(lines, LayerFit.MAIN) if on_road else lines, ctx, state, out)
	layers.append(main)
	var work_tier: Dictionary = main["tier"]
	var cap := float((ctx["talents"] as Dictionary)["work_multiplier_cap"])
	if cap >= 0.0 and float(work_tier["work_multiplier"]) > cap:
		work_tier = work_tier.duplicate()
		work_tier["work_multiplier"] = cap
	out["work_days"] = Outcome.work_days(quest.work_days, work_tier, tuning)
	main["days"] = int(out["work_days"]) + int(main["cost"]["days"])
	days += int(main["days"])

	# The road home.
	if on_road and _anyone_going(state):
		var home_road := Roads.home_of(road)
		var home := _puzzle_layer(LayerFit.RETURN, Puzzle.in_layer(lines, LayerFit.RETURN)
			+ Puzzle.route_lines(LayerFit.RETURN, home_road, data), ctx, state, out)
		layers.append(home)
		home["days"] = layer_days(quest, home, data, trip, true) + int(home["cost"]["days"]) + dawdle
		days += int(home["days"])
	elif on_road:
		days += quest.distance_days if trip.is_empty() else SimMath.round_half_up(float(trip["back_days"]))

	out["tier"] = _puzzle_tier(layers, ctx, state, out)
	if int(ctx["unlucky"]) > 0:
		out["tier"]["loot_factor"] = tuning.get_float("items.unlucky_loot_factor")
	var knees := apply_trip_penalties(state["fates"], members, quest)
	var return_day := day + days + knees
	if _anyone_hurt(state, members):
		return_day += tuning.get_int("duration.injury_extra_days")
	var sooner := int((ctx["talents"] as Dictionary)["days_away_less"])
	if sooner > 0:
		var soonest := day + 2 * quest.distance_days + tuning.get_int("duration.min_work_days")
		return_day = maxi(soonest, return_day - sooner)
	return _finish(out, ctx, state, members, return_day, bool(out["tier"]["returns"]) or not _held(state).is_empty())


## One layer of the puzzle: the lines met there covered from the truth by
## whoever is still in the trip (a member badly hurt on the way counts 0),
## each rolled, the stakes of those that failed added up (the layer's
## "cost", Shortfall.costs), the Blood stakes' harm landed as any layer's
## is, and the layer's tier from what happened (_puzzle_layer_tier). Writes
## the lines on the layer ("rolled") and on the result's "puzzle".
static func _puzzle_layer(layer_name: String, lines: Array, ctx: Dictionary, state: Dictionary,
		out: Dictionary) -> Dictionary:
	var tuning := (ctx["data"] as GameData).tuning
	var living := _living(ctx, state)
	var down: Array[String] = []
	for adventurer: Adventurer in living:
		if str(state["fates"][adventurer.id]) == Outcome.FATE_BADLY_HURT:
			down.append(adventurer.id)
	var kit: Array[Dictionary] = state["kit"]
	var covered := Cover.of(lines, living, ctx["data"], false, down, kit, ctx.get("hurt", []))
	var rolled: Array[Dictionary] = []
	for i: int in covered.size():
		rolled.append(Shortfall.roll(covered[i], ctx, i))
	var cost := Shortfall.costs(rolled, tuning)
	var harm := Shortfall.blood_harm(cost["blood"], _ids(living), harm_weights(living, tuning),
		_generator(ctx, "puzzle_" + layer_name), tuning)
	var layer := _layer_entry(layer_name, {}, 0, 0, _puzzle_layer_tier(layer_name, cost, harm, false, tuning))
	layer["rolled"] = rolled
	layer["cost"] = cost
	var dead_before := _count_dead(state)
	var met: Array[String] = []
	for each: Dictionary in rolled:
		met.append(str(each["tag"]))
	_land_harm(layer, ctx, state, harm, living, met)
	if _count_dead(state) > dead_before:
		layer["tier"] = _puzzle_layer_tier(layer_name, cost, harm, true, tuning)
	(out["puzzle"]["rolled"] as Array).append_array(rolled)
	return layer


## A puzzle layer's tier, from its stakes (brief 6.3): on the road, the
## puzzle.tier_road_* of tiers_travel (the job failed: turned back, or the
## road's disaster if someone died; another stake failed: hard going; all
## covered: smooth); at the work and home, the puzzle.tier_* of the main
## table (a death: disaster; the job failed: retreat; another stake failed:
## costly; all covered: clean). Its harm is the nearest of Outcome.HARMS to
## what the Blood stakes did, for the talents that read it; the days its
## stakes add are counted apart, so it adds none of its own.
static func _puzzle_layer_tier(layer_name: String, cost: Dictionary, harm: Dictionary, died: bool,
		tuning: Tuning) -> Dictionary:
	var job := bool(cost["job"])
	var failed := Shortfall.failed(cost)
	var tier := {}
	if layer_name == LayerFit.TRAVEL:
		var key := ("tier_road_death" if died else "tier_road_job") if job \
			else ("tier_road_costly" if failed else "tier_road_clear")
		for each: Dictionary in tuning.get_list("tiers_travel"):
			if str(each["id"]) == str(tuning.value("puzzle." + key)):
				tier = each.duplicate()
	else:
		var key := "tier_death" if died else ("tier_job" if job else ("tier_costly" if failed else "tier_covered"))
		tier = _puzzle_tier_of(str(tuning.value("puzzle." + key)), int(cost["rewards"]), tuning)
	tier["harm"] = _harm_kind(harm)
	tier["late_days"] = 0
	tier["returns"] = true
	tier["puzzle"] = true
	return tier


## The trip's tier, from every layer's stakes (brief 6.3; a trip turned back
## on the road counts as its road tier does, _counted_as): anyone dead, the
## puzzle.tier_death; the job failed at the work, or on the way home with
## the thing it was to bring, puzzle.tier_job; any other stake failed,
## puzzle.tier_costly; all covered, puzzle.tier_covered. A job failed on the
## way home with nothing to bring back still stands, but the loot is lost.
## Then the week-one rails, which treat a fully covered slip as a fair match.
static func _puzzle_tier(layers: Array[Dictionary], ctx: Dictionary, state: Dictionary, out: Dictionary) -> Dictionary:
	var tuning := (ctx["data"] as GameData).tuning
	var quest: Quest = ctx["quest"]
	var rewards := 0
	var failed := false
	var job := ""
	for layer: Dictionary in layers:
		var cost: Dictionary = layer["cost"]
		rewards += int(cost["rewards"])
		failed = failed or Shortfall.failed(cost)
		if bool(cost["job"]) and job.is_empty():
			job = str(layer["layer"])
	var key := "tier_covered"
	if _count_dead(state) > 0:
		key = "tier_death"
	elif job == LayerFit.MAIN or (job == LayerFit.RETURN and quest.retrieve):
		key = "tier_job"
	elif failed:
		key = "tier_costly"
	var tier := _puzzle_tier_of(str(tuning.value("puzzle." + key)), rewards, tuning)
	if job == LayerFit.RETURN:
		if quest.retrieve:
			# The thing was got and lost again: the job is not done (LAY-8).
			tier["lost_on_return"] = true
		else:
			out["loot_lost"] = true
	var onboarding: Variant = ctx.get("onboarding")
	if onboarding != null:
		var covered := (out["puzzle"]["rolled"] as Array).all(func(each: Dictionary) -> bool: return int(each["short"]) == 0)
		tier = Onboarding.tier_of(onboarding, quest, tier, tuning.get_int("onboarding.curated_safe_fit") if covered else 0)
	return tier


## A main tier as the puzzle pays it: no harm and no late days of its own
## (the stakes give both); when the job was done, the work, pay and loot of
## puzzle.tier_covered, the pay and loot times stake.reward_factor for each
## Reward stake failed (loot rounded down), so a costly success costs only
## what its stakes say.
static func _puzzle_tier_of(tier_id: String, rewards: int, tuning: Tuning) -> Dictionary:
	var tier := Outcome.tier_by_id(tier_id, tuning).duplicate()
	tier["harm"] = "none"
	tier["late_days"] = 0
	tier["puzzle"] = true
	if bool(tier["completed"]):
		var covered := Outcome.tier_by_id(str(tuning.value("puzzle.tier_covered")), tuning)
		var factor := pow(tuning.get_float("stake.reward_factor"), float(rewards))
		tier["work_multiplier"] = covered["work_multiplier"]
		tier["pay_multiplier"] = float(covered["pay_multiplier"]) * factor
		tier["loot"] = floori(float(covered["loot"]) * factor)
	return tier


## The nearest of Outcome.HARMS to a layer's drawn harm: none, one hurt, one
## badly hurt (or dead), or, for more than one, one badly hurt and the rest hurt.
static func _harm_kind(harm: Dictionary) -> String:
	var struck: Array = harm.values().filter(func(fate: Variant) -> bool: return str(fate) != Outcome.FATE_NONE)
	if struck.is_empty():
		return "none"
	if struck.size() > 1:
		return "one_badly_hurt_rest_hurt"
	return "one_hurt" if str(struck[0]) == Outcome.FATE_HURT else "one_badly_hurt"


static func _count_dead(state: Dictionary) -> int:
	return (state["fates"] as Dictionary).values().count(Outcome.FATE_DEAD)


## What a trip carries from layer to layer: each member's fate so far, who
## carries what, the soak worn and carried, and the rest the layers write.
static func _trip_state(ctx: Dictionary, members: Array[Adventurer]) -> Dictionary:
	var data: GameData = ctx["data"]
	var carried := Gear.pairing(_ids(members), ctx.get("kit", []), ctx.get("carried", {}))
	var fates := {}
	for adventurer: Adventurer in members:
		fates[adventurer.id] = Outcome.FATE_NONE
	return {
		"fates": fates,
		"fatigue": {},
		"carried": carried,
		"spent": {},
		"main_bonus": 0,
		"soak": Gear.wearer_soak(members, carried, data),
		# Healing leaves soak with medicine on (B16).
		"party_soak": {} if Medicine.on(data.tuning) else _party_soak_by_carrier(carried, data),
		"soaked": 0,
		"harm_layer": {},
		"stack": _generator(ctx, "stack"),
		"held_back": {},
		"dressed": {},
		"herbs": 0,
		"used": [],
	}


## The work, as the single roll was, with what the road out did counted: the
## main roll, today's tiers, pressing on, the work-day cap and harm.
static func _main_layer(ctx: Dictionary, road: Dictionary, state: Dictionary, out: Dictionary) -> Dictionary:
	var data: GameData = ctx["data"]
	var tuning := data.tuning
	var quest: Quest = ctx["quest"]
	var talents: Dictionary = ctx["talents"]
	var onboarding: Variant = ctx.get("onboarding")
	var turned_back := _meet_hazards(LayerFit.MAIN, ctx, state)
	var fit_terms := LayerFit.breakdown(LayerFit.MAIN, ctx, road, state)
	var roll := int(ctx["main_roll"])
	var margin := Outcome.margin(int(fit_terms["fit"]), roll)
	var tier := Outcome.tier_after_roll(tuning.tiers(), margin, roll, tuning)
	var result := {"tier": Onboarding.tier_of(onboarding, quest, tier, int(fit_terms["fit"])), "pressed_on_by": ""}
	if turned_back:
		# A safe Retreat: nobody hurt, the quest back on the board (HAZ-3).
		result["tier"] = _turned_back(Outcome.tier_by_id(RETREAT, tuning))
	elif not Onboarding.gentle(onboarding, quest):
		_press_on(result, _with_a_say(ctx, state), ctx)
	var cap := float(talents["work_multiplier_cap"])
	if cap >= 0.0 and float(result["tier"]["work_multiplier"]) > cap:
		result["tier"] = (result["tier"] as Dictionary).duplicate()
		result["tier"]["work_multiplier"] = cap
	out["fit"] = fit_terms
	out["roll"] = roll
	out["margin"] = margin
	out["pressed_on_by"] = result["pressed_on_by"]
	out["work_days"] = Outcome.work_days(quest.work_days, result["tier"], tuning)
	var layer := _layer_entry(LayerFit.MAIN, fit_terms, roll, margin, result["tier"])
	layer["hazards"] = state.get("hazards", [])
	_harm(layer, ctx, state, _generator(ctx, "main_harm"), LayerFit.tags_of(LayerFit.MAIN, quest, road)
		+ LayerFit.hazards_of(LayerFit.MAIN, quest))
	DebriefLayers.record(layer, ctx, tuning.tiers())
	return layer


## A road layer, out or home: its fit, its roll from the layer's own
## generator, its tier from the table given, then its harm from the same
## generator. The week-one rail brings every party home.
static func _road_layer(layer_name: String, ctx: Dictionary, road: Dictionary, state: Dictionary,
		rng: RandomNumberGenerator, tiers: Array) -> Dictionary:
	var tuning := (ctx["data"] as GameData).tuning
	var quest: Quest = ctx["quest"]
	var turned_back := _meet_hazards(layer_name, ctx, state)
	var fit_terms := LayerFit.breakdown(layer_name, ctx, road, state)
	var forced: Dictionary = ctx.get("layer_rolls", {})
	var roll := int(forced[layer_name]) if forced.has(layer_name) \
		else rng.randi_range(tuning.get_int("roll.min"), tuning.get_int("roll.max"))
	var margin := Outcome.margin(int(fit_terms["fit"]), roll)
	var tier := Outcome.tier_after_roll(tiers, margin, roll, tuning)
	if turned_back:
		# Out: the first tier that never reaches the work. Home: the long
		# way round. Either way, nobody hurt (HAZ-3).
		tier = _turned_back(Outcome.tier_by_id(RETREAT, tuning))
		if layer_name == LayerFit.TRAVEL:
			for each: Dictionary in tiers:
				if not bool(each.get("reaches_work", true)):
					tier = _turned_back(each)
					break
	if Onboarding.no_deaths_now(ctx.get("onboarding")) and not bool(tier["returns"]):
		tier = tier.duplicate()
		tier["returns"] = true
	var layer := _layer_entry(layer_name, fit_terms, roll, margin, tier)
	layer["hazards"] = state.get("hazards", [])
	if Medicine.on(tuning):
		# Herbs by the road, to use at the end of the layer or carry home (MED-5).
		Medicine.gather(layer, LayerFit.tags_of(layer_name, quest, road), ctx["data"], state)
	_harm(layer, ctx, state, rng, LayerFit.tags_of(layer_name, quest, road) + LayerFit.hazards_of(layer_name, quest, state))
	DebriefLayers.record(layer, ctx, tiers)
	return layer


static func _layer_entry(layer_name: String, fit_terms: Dictionary, roll: int, margin: int, tier: Dictionary) -> Dictionary:
	var gear_used: Array[Dictionary] = []
	gear_used.assign(fit_terms.get("gear_used", []))
	return {
		"layer": layer_name,
		"fit": fit_terms,
		"roll": roll,
		"margin": margin,
		"tier": tier,
		"hazards": [],
		"encounter": {},
		"harm": {},
		"treated": [],
		"gear_used": gear_used,
		"found": [],
		"days": 0,
		"skill_notes": (fit_terms.get("skill_notes", []) as Array).duplicate(true),
	}


## One layer's harm (5.5): drawn from its tier, softened by the week-one rail,
## then talents, then each member's armour and shield, then the party's own
## kit; then added to what each member already carries. With medicine on, the
## party then treats its own (Medicine.treat). Writes the layer's "harm",
## "spared" and "treated", and updates state.
static func _harm(layer: Dictionary, ctx: Dictionary, state: Dictionary, rng: RandomNumberGenerator, met: Array) -> void:
	var living := _living(ctx, state)
	var harm := Outcome.roll_harm(_ids(living), layer["tier"], rng, harm_weights(living, (ctx["data"] as GameData).tuning))
	_land_harm(layer, ctx, state, harm, living, met)


## A layer's harm once drawn (harm: {member id: fate} for the living): the
## week-one rail, talents, armour and shields, the party's own kit, then what
## each member already carries and, with medicine on, the party's treatment.
## met: the tags of the layer, for the talents that guard against them.
static func _land_harm(layer: Dictionary, ctx: Dictionary, state: Dictionary, harm: Dictionary,
		living: Array[Adventurer], met: Array) -> void:
	var data: GameData = ctx["data"]
	var quest: Quest = ctx["quest"]
	var living_ids := _ids(living)
	var tier: Dictionary = layer["tier"]
	Onboarding.tell(ctx.get("onboarding"), &"soften", [harm, quest])
	var spared: Array[Dictionary] = []
	apply_harm_talents(harm, spared, living_ids, ctx["talents"], tier, quest, met)
	var steps := Gear.soak_harm(harm, state["soak"])
	for step: Dictionary in steps:
		(layer["gear_used"] as Array).append({"item": "armour", "tag": "", "did": "soak", "spent": true, "id": step["id"]})
	var points := _party_soak_left(state)
	var used := Loot.apply_soak(harm, living_ids, points)
	_spend_party_soak(state, used)
	state["soaked"] = int(state["soaked"]) + steps.size() + used
	layer["harm"] = harm.duplicate()
	layer["spared"] = spared
	_stack(state, harm, ctx, layer, met)
	if Medicine.on(data.tuning):
		Medicine.treat(layer, ctx, state)


## Adds a layer's harm to what each member already carries (B8): hurt again
## is badly hurt; badly hurt again may be death (harm.stacked_death_percent,
## from the party's own generator); dead is out of later layers. With medicine
## on, in a layer whose tier brings the party home, a death may be saved
## (Medicine.save), and new harm undoes a dressing. The week-one rail turns
## any death into badly hurt.
static func _stack(state: Dictionary, harm: Dictionary, ctx: Dictionary, layer: Dictionary, met: Array) -> void:
	var tuning := (ctx["data"] as GameData).tuning
	var fates: Dictionary = state["fates"]
	var stack_rng: RandomNumberGenerator = state["stack"]
	var layer_name := str(layer["layer"])
	var medicine := Medicine.on(tuning) and bool((layer["tier"] as Dictionary).get("returns", false))
	var rating := Medicine.level(ctx, state) if medicine else 0
	for member_id: Variant in harm:
		var new_fate := str(harm[member_id])
		if new_fate == Outcome.FATE_NONE:
			continue
		var old_fate := str(fates[member_id])
		var result := new_fate
		if new_fate == Outcome.FATE_DEAD:
			result = Outcome.FATE_DEAD
		elif old_fate == Outcome.FATE_HURT:
			result = Outcome.FATE_BADLY_HURT
		elif old_fate == Outcome.FATE_BADLY_HURT:
			var dies := stack_rng.randi_range(1, 100) <= tuning.get_int("harm.stacked_death_percent")
			result = Outcome.FATE_DEAD if dies else Outcome.FATE_BADLY_HURT
		if result == Outcome.FATE_DEAD and medicine:
			var saved := Medicine.save(ctx, state, str(member_id), rating, layer_name)
			if not saved.is_empty():
				result = Outcome.FATE_BADLY_HURT
				(layer["treated"] as Array).append(saved)
		if result != old_fate:
			fates[member_id] = result
			(state["harm_layer"] as Dictionary)[member_id] = met.duplicate()
			(state["dressed"] as Dictionary).erase(member_id)
	if Onboarding.no_deaths_now(ctx.get("onboarding")):
		Onboarding.tell(ctx.get("onboarding"), &"soften", [fates])


## Copies the state onto the result: final fates, whether they come home,
## when, and what each member's harm and road did.
static func _finish(out: Dictionary, ctx: Dictionary, state: Dictionary, members: Array[Adventurer], return_day: int,
		returns: bool) -> Dictionary:
	var quest: Quest = ctx["quest"]
	out["fates"] = state["fates"]
	out["soaked"] = int(state["soaked"])
	out["returns"] = returns and _anyone_alive(state)
	out["return_day"] = return_day
	# Dawdle's days, there and back, are on the card (K2).
	out["expected_return_day"] = Outcome.expected_return_day(int(ctx["day"]), quest.distance_days, quest.work_days) \
		+ int(ctx.get("dawdle_days", 0))
	out["harm_tags"] = state["harm_layer"]
	out["fatigue"] = state["fatigue"]
	out["held_back"] = _held(state)
	if Medicine.on((ctx["data"] as GameData).tuning):
		out["medicine"] = Medicine.result(ctx, state, out["layers"])
	var spared: Array[Dictionary] = out["spared"]
	for layer: Dictionary in out["layers"]:
		spared.append_array(layer.get("spared", []))
	if not out.has("tier"):
		out["tier"] = {}
	return out


## The main tier a trip that ended on the road counts as (B45), for the
## memories, relations and lines that know only the main tiers, carrying the
## road tier's id and name for the screen (B47). It brings no loot.
static func _counted_as(travel_tier: Dictionary, tuning: Tuning) -> Dictionary:
	var counted := Outcome.tier_by_id(str(travel_tier["counts_as"]), tuning).duplicate()
	counted["loot"] = 0
	counted["returns"] = bool(travel_tier["returns"])
	counted["road_tier"] = str(travel_tier["id"])
	counted["road_tier_name"] = str(travel_tier["name"])
	return counted


## Hard going wears one member out (fatigue.hard_going), drawn from the road's
## generator. With pooling on, weighted as harm is, so a low Constitution
## tires first (ATR-6).
static func _tire_one(state: Dictionary, members: Array[Adventurer], rng: RandomNumberGenerator, tuning: Tuning) -> void:
	var living: Array[String] = []
	var living_members: Array[Adventurer] = []
	for adventurer: Adventurer in members:
		if state["fates"][adventurer.id] != Outcome.FATE_DEAD and not _held(state).has(adventurer.id):
			living.append(adventurer.id)
			living_members.append(adventurer)
	if living.is_empty():
		return
	var tired := living[rng.randi_range(0, living.size() - 1)] if not Pooling.on(tuning) \
		else Outcome.pick_one(living, rng, harm_weights(living_members, tuning))
	var fatigue: Dictionary = state["fatigue"]
	fatigue[tired] = int(fatigue.get(tired, 0)) + tuning.get_int("fatigue.hard_going")


## Days to walk a road one way (TIM-1, 5.6): the slip's distance, less
## road.speed_per_athletics of it for each point of the layer's pooled
## Athletics (more for a pool below 0), rounded, at least 1. With pooling
## off, the distance.
static func road_days(distance: int, layer: Dictionary, data: GameData) -> int:
	return _distance_days(distance, layer, data)


## A road layer's days before its tier's: with a trip, the days walked that
## way, at least 1 (Athletics is in every step, CHG-3); otherwise road_days.
static func layer_days(quest: Quest, layer: Dictionary, data: GameData, trip: Dictionary, home: bool) -> int:
	if trip.is_empty():
		return road_days(quest.distance_days, layer, data)
	return maxi(1, SimMath.round_half_up(float(trip["back_days" if home else "out_days"])))


static func _distance_days(distance: int, layer: Dictionary, data: GameData) -> int:
	var pools: Dictionary = (layer.get("fit", {}) as Dictionary).get("pools", {})
	if pools.is_empty():
		return distance
	var faster := FieldSkills.amount("speed", pools, data)
	return maxi(1, SimMath.round_half_up(float(distance) * (1.0 - faster)))


## A road layer done (the road out reaching the work, the road home a
## success): each member gains morale for the layer's pooled Lore (SKL-7),
## applied at arrival. Writes "lore_morale" on the layer, and a note.
static func _lore(layer: Dictionary, members: Array[Adventurer], data: GameData) -> void:
	var pools: Dictionary = (layer["fit"] as Dictionary).get("pools", {})
	var morale := SimMath.round_half_up(FieldSkills.amount("morale_per_road_layer", pools, data))
	if morale == 0:
		return
	layer["lore_morale"] = morale
	var by_id := {}
	for adventurer: Adventurer in members:
		by_id[adventurer.id] = adventurer
	for skill_name: String in FieldSkills.ALL:
		if FieldSkills.def_of(skill_name, data).has("morale_per_road_layer") and int(pools.get(skill_name, 0)) != 0:
			var who := FieldSkills.who(members, skill_name, int(pools[skill_name]), data)
			# For the debrief (Q9): spirits kept up are told; spirits dragged down are not.
			(layer["skill_notes"] as Array).append({"skill": skill_name, "did": "morale", "tag": "", "who": who,
				"lead": DebriefLayers.top(who, skill_name, int(pools[skill_name]), by_id, data),
				"decided": int(pools[skill_name]) > 0})


## The members who have a say in pressing on: alive, on their feet (B48) and
## still with the party.
static func _with_a_say(ctx: Dictionary, state: Dictionary) -> Array[Adventurer]:
	var out: Array[Adventurer] = []
	var held_back := _held(state)
	for adventurer: Adventurer in _members(ctx):
		var fate := str(state["fates"][adventurer.id])
		if fate != Outcome.FATE_DEAD and fate != Outcome.FATE_BADLY_HURT and not held_back.has(adventurer.id):
			out.append(adventurer)
	return out


## The members still in the trip: alive and with the party.
static func _living(ctx: Dictionary, state: Dictionary) -> Array[Adventurer]:
	var out: Array[Adventurer] = []
	for adventurer: Adventurer in _members(ctx):
		if state["fates"][adventurer.id] != Outcome.FATE_DEAD and not _held(state).has(adventurer.id):
			out.append(adventurer)
	return out


## With hazards on, the hazards waiting at the start of a layer (Hazards.meet).
## True when the whole party turns back from one.
static func _meet_hazards(layer_name: String, ctx: Dictionary, state: Dictionary) -> bool:
	if not Hazards.on((ctx["data"] as GameData).tuning):
		return false
	return Hazards.meet(layer_name, ctx, state) == Hazards.TURNED_BACK


## A tier the party took by turning back from a hazard: as given, with
## nobody hurt.
static func _turned_back(tier: Dictionary) -> Dictionary:
	var out := tier.duplicate()
	out["harm"] = "none"
	out["hazard_turned_back"] = true
	return out


## Who turned back while the rest went on: {id: layer}.
static func _held(state: Dictionary) -> Dictionary:
	return state.get("held_back", {})


## Anyone still alive and with the party, to walk the road home.
static func _anyone_going(state: Dictionary) -> bool:
	var held_back := _held(state)
	for member_id: Variant in state["fates"]:
		if state["fates"][member_id] != Outcome.FATE_DEAD and not held_back.has(member_id):
			return true
	return false


## A tier below Retreat in the main table: on the way home, the loot is lost.
static func _worse_than_retreat(tier_id: String, tuning: Tuning) -> bool:
	var tiers := tuning.tiers()
	var retreat := tiers.find(Outcome.tier_by_id(RETREAT, tuning))
	for i: int in range(tiers.size()):
		if str(tiers[i]["id"]) == tier_id:
			return i > retreat
	return false


static func _anyone_alive(state: Dictionary) -> bool:
	for fate: Variant in (state["fates"] as Dictionary).values():
		if fate != Outcome.FATE_DEAD:
			return true
	return false


## Anyone who comes home hurt, newly or from before, slows the return.
static func _anyone_hurt(state: Dictionary, members: Array[Adventurer]) -> bool:
	for adventurer: Adventurer in members:
		var fate := str(state["fates"][adventurer.id])
		if fate == Outcome.FATE_DEAD:
			continue
		if fate != Outcome.FATE_NONE or adventurer.condition != Adventurer.Condition.HEALTHY:
			return true
	return false


## The party's own soak (the surgeon's kit and the like), by who carries it.
static func _party_soak_by_carrier(carried: Dictionary, data: GameData) -> Dictionary:
	var out := {}
	for member_id: Variant in carried:
		var points := Loot.soak([carried[member_id]], data)
		if points > 0:
			out[member_id] = points
	return out


## What is left of the party's soak, from carriers still alive.
static func _party_soak_left(state: Dictionary) -> int:
	var total := 0
	var pool: Dictionary = state["party_soak"]
	for member_id: Variant in pool:
		if state["fates"][member_id] != Outcome.FATE_DEAD and not _held(state).has(member_id):
			total += int(pool[member_id])
	return total


static func _spend_party_soak(state: Dictionary, used: int) -> void:
	var pool: Dictionary = state["party_soak"]
	for member_id: Variant in pool.keys():
		if used <= 0:
			return
		if state["fates"][member_id] == Outcome.FATE_DEAD or _held(state).has(member_id):
			continue
		var take := mini(used, int(pool[member_id]))
		pool[member_id] = int(pool[member_id]) - take
		used -= take


## A generator of the party's own for one kind of draw, seeded from the
## simulation's seed and the party, so it never moves another's.
static func _generator(ctx: Dictionary, kind: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = ("%d|%s:%d" % [int(ctx["seed"]), kind, int(ctx["party_id"])]).hash()
	return rng


## The fit score and every adjustment that went into it, with the kit lent
## counted. The same path for dispatch and for F3's preview: with layers on,
## the main layer's, as the party sets out.
static func fit(ctx: Dictionary) -> Dictionary:
	var data: GameData = ctx["data"]
	if layers_on(data.tuning):
		var carried := Gear.pairing(_ids(_members(ctx)), ctx.get("kit", []), ctx.get("carried", {}))
		return LayerFit.breakdown(LayerFit.MAIN, ctx, {}, {"carried": carried, "spent": {}})
	var extras: Dictionary = (ctx.get("extras", {}) as Dictionary).duplicate()
	extras["armoury"] = ctx.get("kit", [])
	return Fit.breakdown(fit_members(_members(ctx), data.tuning), fit_quest(ctx["quest"]), data, extras)


## What the party brings as a whole that the people themselves decide:
## chemistry, talents for this quest, attributes, flawed kit, and how ready it
## is for hidden hazards (the best of a talent or an expert's field skill for
## each tag, plus Wisdom; none with hazards on, B10). What the campaign
## decides, drills and rivals, is
## the caller's to add as "bonus" (Simulation._fit_extras). With pooling on,
## the attributes are the work's (ATR-4; LayerFit works out each layer's
## again from who is still on their feet), Persuasion eases the friction
## (SKL-5) and no expert relieves a hazard (B12).
static func party_extras(members: Array[Adventurer], quest: Quest, combined: Dictionary, data: GameData) -> Dictionary:
	var tuning := data.tuning
	var attribute_fit := Attributes.fit_bonus(members, quest.visible_tags + quest.hidden_hazards, tuning)
	var friction_cut := 0.0
	if Pooling.on(tuning):
		attribute_fit = Attributes.layer_fit(LayerFit.MAIN, members, quest.visible_tags, data)
		friction_cut = FieldSkills.amount("friction", FieldSkills.pools(members, data), data)
	var relief := {}
	if not Hazards.on(tuning):
		# With hazards on, discovery takes relief's place (B10).
		var talent_relief: Dictionary = combined["hazard_relief"]
		var field_relief := FieldSkills.relief(members, tuning)
		var wisdom := Attributes.wisdom_relief(members, tuning)
		for tag: String in data.tags:
			var percent := maxi(int(talent_relief.get(tag, 0)), int(field_relief.get(tag, 0))) + wisdom
			if percent > 0:
				relief[tag] = mini(100, percent)
	var kit := 0
	for adventurer: Adventurer in members:
		kit += adventurer.kit_fit()
	return {
		"bonus": 0.0,
		"cohesion": Chemistry.party_cohesion(members, combined, tuning, friction_cut),
		"talent_fit": Talents.fit_bonus(combined, quest.visible_tags, quest.work_days),
		"attribute_fit": attribute_fit,
		"kit": float(kit),
		"hazard_relief": relief,
	}


## Each member as Fit.breakdown reads them.
static func fit_members(members: Array[Adventurer], tuning: Tuning) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for adventurer: Adventurer in members:
		out.append(fit_member(adventurer, tuning))
	return out


## One member as Fit.breakdown reads them, with any fatigue gained on the road.
static func fit_member(adventurer: Adventurer, tuning: Tuning, extra_fatigue: int = 0) -> Dictionary:
	return {
		"skills": adventurer.effective_skills(),
		"rank": adventurer.true_rank,
		"condition_fit": adventurer.condition_fit(tuning, extra_fatigue),
		"misfiled": adventurer.is_misfiled(),
		"morale": adventurer.morale,
		"discipline": adventurer.temperament("discipline", tuning),
	}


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
## worn-out member weighs more, and with pooling on a low Constitution too
## (ATR-6): harm.weight_per_con_point less for each point of its modifier.
static func harm_weights(members: Array[Adventurer], tuning: Tuning) -> Dictionary:
	var out := {}
	var extra := tuning.get_int("fatigue.worn_out_harm_percent")
	var per_con := tuning.get_int("harm.weight_per_con_point") if Pooling.on(tuning) else 0
	for adventurer: Adventurer in members:
		var con := Attributes.modifier(adventurer.attribute("constitution", tuning))
		out[adventurer.id] = maxi(1, 100 + (extra if adventurer.fatigue_band(tuning) >= 2 else 0) - per_con * con)
	return out


## Talents that change who comes home hurt, after the harm is drawn: Shield
## wall takes the one injury, Hold the line saves one life (if the party comes
## home at all), Shoulder to the Door and the like spare one ally an injury.
## Changes fates and adds to spared in place. With layers on they work once in
## each layer (B37), the guards against that layer's tags (layer_tags; the
## quest's own, visible and hidden, when null), and only for a holder still
## in the party.
static func apply_harm_talents(fates: Dictionary, spared: Array[Dictionary], member_ids: Array[String],
		talents: Dictionary, tier: Dictionary, quest: Quest, layer_tags: Variant = null) -> void:
	var hurt_fates := [Outcome.FATE_HURT, Outcome.FATE_BADLY_HURT]
	var shield := str(talents["takes_one_hurt"])
	var harm := str(tier["harm"])
	if member_ids.has(shield) and (harm == "one_hurt" or harm == "one_badly_hurt"):
		for member_id: String in member_ids:
			if member_id != shield and hurt_fates.has(fates[member_id]):
				fates[shield] = fates[member_id]
				fates[member_id] = Outcome.FATE_NONE
				spared.append({"holder": shield, "spared": member_id, "life": false})
				break
	var saver := str(talents["prevents_one_death"])
	if member_ids.has(saver) and bool(tier["returns"]):
		for member_id: String in member_ids:
			if fates[member_id] == Outcome.FATE_DEAD:
				fates[member_id] = Outcome.FATE_BADLY_HURT
				if member_id != saver:
					spared.append({"holder": saver, "spared": member_id, "life": true})
				break
	var met: Array = quest.visible_tags + quest.hidden_hazards if layer_tags == null else layer_tags
	for guard: Dictionary in talents["injury_guards"]:
		var tags: Array = guard["tags"]
		if not member_ids.has(str(guard["id"])):
			continue
		if not tags.is_empty() and not tags.any(func(tag: Variant) -> bool: return met.has(str(tag))):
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
## drawn with a generator of the party's own; pressing on gets someone badly
## hurt. With hazards on, a heroic member on a job with lives at stake
## always presses on (B13).
static func _press_on(out: Dictionary, members: Array[Adventurer], ctx: Dictionary) -> void:
	if str(out["tier"]["id"]) != RETREAT or members.is_empty():
		return
	var tuning: Tuning = (ctx["data"] as GameData).tuning
	if Hazards.on(tuning) and (ctx["quest"] as Quest).at_risk:
		for adventurer: Adventurer in members:
			if Hazards.is_heroic(adventurer, tuning):
				var held := Outcome.tier_by_id("costly_success", tuning).duplicate()
				held["harm"] = "one_badly_hurt"
				out["tier"] = held
				out["pressed_on_by"] = adventurer.id
				return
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
