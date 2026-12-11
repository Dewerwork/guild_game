class_name Navigation
extends RefCounted
## Stage M3 of the regional map (brief section 8): the trip a party really
## walks, worked out at dispatch, before the layers (CHG-4), one cell at a
## time, on a generator of the party's own ("nav").
##
## Two minds (NAV-1). The Guide knows the true map and where the party really
## is, and offers the next cell: the next of the party's plan while it is on
## it, or, when it is lost, the first step of the shortest true way from where
## it really is. The Walker is the party: it takes the clue at its follow
## chance (NAV-3, halved while lost), or drifts to a cell ahead of it or to
## either side, toward where it believes the target is, never back (NAV-4).
## The party believes it is where its plan says (NAV-5, NAV-6); a known way or
## landmark sets it right (NAV-7); at each day's end a lost party may notice
## (DAY-2, DAY-3), and weighs its doubt (DAY-4, DBT). Reaching where it
## believes the site is, it finds it when it is near, or may realize it is
## the wrong place (ARR). Then home, from wherever it is.
##
## The trip (DAY-5), kept on the party and never shown (FIX-3):
##   "cells": [[x, y, day], ...] from the guild and home again, day the
##   fraction of days from setting out; "turn": the index of the cell where
##   the walk home starts; "out_days", "back_days"; "out_unhurried",
##   "back_unhurried" (the same without Athletics); "reached": "site",
##   "wrong_place" or "turned_back"; "wrong_cell": [x, y] or []; "lost_times";
##   "noticed_times"; "doubt" (the tally when the walk out ended);
##   "planned_out_days", "planned_back_days"; and with the world seeded,
##   "found": what the true map held at the wrong place (Seeding.found,
##   ARR-3), when it held anything.

const SITE := "site"
const WRONG_PLACE := "wrong_place"
const TURNED_BACK := "turned_back"
## The name of a wrong place that held something else (nav.tiers, ARR-3).
const FOUND_OTHER := "found_other"
## The most steps a walk takes either way, so no walk runs forever (MB33).
const MOST_STEPS := 2000
## The eight steps, clockwise from north, for turning a heading aside.
const COMPASS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 1),
	Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1)]


## True when trips are walked (nav.enabled): needs the routes on too.
static func on(tuning: Tuning) -> bool:
	return RoutePlans.on(tuning) and tuning.has("nav.enabled") and bool(tuning.value("nav.enabled"))


## What the walk reads of the desk at dispatch, for the resolver's context:
## {"out", "back" (the routes the party takes, cells), "planned_out_days",
## "planned_back_days" (the clerk's), "site", "known" (the clerk's map today),
## "notes" (what the clerk wrote of the job), "depart_day"}. {} with
## navigation off, no route taken, or a job of the tutorial week's own.
static func route_of(sim: Simulation, quest: Quest, party: Party) -> Dictionary:
	if not on(sim.tuning) or party.taken_out.is_empty() or party.taken_back.is_empty():
		return {}
	if sim.onboarding != null and sim.onboarding.no_deaths() and sim.onboarding.is_curated(quest.def_id):
		# The tutorial week's own jobs go as the week has them.
		return {}
	return {
		"out": RoutePlans.cells_of(party.taken_out),
		"back": RoutePlans.cells_of(party.taken_back),
		"planned_out_days": float(party.route_days.get(RoutePlans.OUT, 0.0)),
		"planned_back_days": float(party.route_days.get(RoutePlans.BACK, 0.0)),
		"site": RoutePlans.site(quest),
		"known": RoutePlans.known(sim),
		"notes": quest.notes.size(),
		"depart_day": sim.calendar.day,
	}


## A route with no desk behind it, for the balance tool: the shortest there
## and home on the survey as the file has it, as route_of gives it, for a
## quest at a place on the map; {} otherwise.
static func plain_route(quest: Quest, data: GameData) -> Dictionary:
	var site := RoutePlans.site(quest)
	var region := Region.map()
	if not region.in_bounds(site) or site == region.guild:
		return {}
	var known := region.survey_states()
	var costs := RoutePlans.costs(data.tuning, known)
	var out := Routes.shortest(region, region.guild, site, costs)
	var back := Routes.shortest(region, site, region.guild, costs)
	if out.is_empty() or back.is_empty():
		return {}
	return {"out": out["cells"], "back": back["cells"], "planned_out_days": float(out["days"]),
		"planned_back_days": float(back["days"]), "site": site, "known": known, "notes": 0, "depart_day": 1}


## What a party brings to finding its way (NAV-3, DBT-3, ARR-2):
## {"follow" (points on every follow chance), "survival", "perception",
## "lore", "speed" (Athletics, a fraction off every step), "off_way",
## "cautious" (RoutePlans.party_terms), "limit" (how much doubt it bears),
## "heroic" (true when a heroic member would go on whatever, lives at stake),
## "low_morale"}.
static func party_terms(members: Array[Adventurer], quest: Quest, data: GameData) -> Dictionary:
	var tuning := data.tuning
	var route := RoutePlans.party_terms(members, data)
	var pools := FieldSkills.pools(members, data)
	var wisdom := Pooling.attribute(members, func(_one: Adventurer) -> String: return "wisdom", tuning)
	var follow := tuning.get_float("nav.follow_per_survival") * float(pools.get("survival", 0)) \
		+ tuning.get_float("nav.follow_per_wilderness") * float(route["wilderness"]) \
		+ tuning.get_float("nav.follow_per_perception") * float(pools.get("perception", 0)) \
		+ tuning.get_float("nav.follow_per_wisdom") * float(wisdom)
	var middle := tuning.get_float("temperament.default")
	var limit := tuning.get_float("doubt.limit_base")
	var morale := 0.0
	var heroic := false
	for adventurer: Adventurer in members:
		limit += (tuning.get_float("doubt.limit_per_courage") * (adventurer.temperament("courage", tuning) - middle)
			+ tuning.get_float("doubt.limit_per_ambition") * (adventurer.temperament("ambition", tuning) - middle)
			+ tuning.get_float("doubt.limit_per_discipline") * (adventurer.temperament("discipline", tuning) - middle)) \
			/ float(members.size())
		morale += float(adventurer.morale) / float(members.size())
		heroic = heroic or (quest.at_risk and Hazards.is_heroic(adventurer, tuning))
	return {
		"follow": follow,
		"survival": int(pools.get("survival", 0)),
		"perception": int(pools.get("perception", 0)),
		"lore": int(pools.get("lore", 0)),
		"speed": FieldSkills.amount("speed", pools, data),
		"off_way": float(route["off_way"]),
		"cautious": bool(route["cautious"]),
		"route": route,
		"limit": limit,
		"heroic": heroic,
		"low_morale": not members.is_empty() and morale < tuning.get_float("morale.low_at"),
	}


## The chance in percent of taking the Guide's clue into a cell (NAV-3): its
## way's or terrain's, the season's change off the ways, the party's points,
## and the clerk's map for that cell, held between nav.follow_min and
## nav.follow_max. Before halving for a lost party.
static func follow_chance(region: Region, cell: Vector2i, known: PackedByteArray, season: String, follow: float,
		tuning: Tuning) -> int:
	var at := region.index(cell)
	var way := region.way(cell)
	var chance := 0.0
	if not way.is_empty():
		chance = tuning.get_float("nav.follow_by_way.%s" % way)
	else:
		var terrain := region.terrain(cell)
		chance = tuning.get_float("nav.follow_by_terrain.%s" % terrain)
		chance += float((Routes.season_rules(tuning, season)["follow"] as Dictionary).get(terrain, 0))
	chance += follow
	if at >= 0 and at < known.size():
		chance += tuning.get_float("nav.follow_by_chart.%s" % Region.SURVEY[known[at]])
	return clampi(SimMath.round_half_up(chance), tuning.get_int("nav.follow_min"), tuning.get_int("nav.follow_max"))


## The chance in percent that a party at the wrong place sees it is wrong
## (ARR-2): arrive.realize_base, plus points for pooled Perception, Survival
## and Lore and for each thing the clerk wrote of the job (MB31), held
## between arrive.realize_least and arrive.realize_most.
static func realize_chance(terms: Dictionary, notes: int, tuning: Tuning) -> int:
	var chance := tuning.get_float("arrive.realize_base") \
		+ tuning.get_float("arrive.realize_per_perception") * float(terms["perception"]) \
		+ tuning.get_float("arrive.realize_per_survival") * float(terms["survival"]) \
		+ tuning.get_float("arrive.realize_per_lore") * float(terms["lore"]) \
		+ tuning.get_float("arrive.realize_per_note") * float(mini(notes, tuning.get_int("arrive.realize_most_notes")))
	return clampi(SimMath.round_half_up(chance), tuning.get_int("arrive.realize_least"), tuning.get_int("arrive.realize_most"))


## The main tier a walk that never reached the work counts as (brief 8.6):
## a retreat, safe and with nothing to show, named for how it ended
## (nav.tiers: "Turned back", "Found nothing there", and at a wrong place
## that held something else, its "found_other", ARR-3) for the screen.
static func tier(reached: String, tuning: Tuning, found: bool = false) -> Dictionary:
	var counted := Outcome.tier_by_id(Resolver.RETREAT, tuning).duplicate()
	counted["loot"] = 0
	counted["harm"] = "none"
	counted["returns"] = true
	counted["road_tier"] = reached
	var names: Dictionary = tuning.value("nav.tiers")
	counted["road_tier_name"] = str(names.get(FOUND_OTHER if found and names.has(FOUND_OTHER) else reached, reached))
	counted["nav"] = reached
	return counted


## The season on a day of the campaign, from the tuning's month length.
static func season_on(day: int, tuning: Tuning) -> String:
	var days_in_month := maxi(1, tuning.get_int("calendar.days_in_month"))
	return Calendar.season_of_month(floori(float(day - 1) / float(days_in_month)) + 1)


## The walk, out and home (NAV-2): the trip as the class notes give it.
## ctx: the resolver's context with "route" (route_of).
static func walk(ctx: Dictionary) -> Dictionary:
	var data: GameData = ctx["data"]
	var quest: Quest = ctx["quest"]
	var route: Dictionary = ctx["route"]
	var members := Resolver._members(ctx)
	var depart := int(route.get("depart_day", ctx.get("day", 1)))
	var walker := _Walker.new(Region.map(), data.tuning, route, party_terms(members, quest, data),
		Resolver._generator(ctx, "nav"), depart)
	var trip := walker.trip()
	Seeding.found(trip, ctx.get("road_state"), quest.region_place, data, depart)
	return trip


## One trip being walked.
class _Walker:
	var region: Region
	var tuning: Tuning
	var route: Dictionary
	var terms: Dictionary
	var rng: RandomNumberGenerator
	var depart_day: int
	var known: PackedByteArray
	## Where the party is, and where it believes it is: plan[k].
	var at: Vector2i
	var plan: Array[Vector2i] = []
	var k := 0
	var lost := false
	## The days since setting out, with and without Athletics, and the days of
	## today.
	var days := 0.0
	var unhurried := 0.0
	var today := 0.0
	var worst_today := 100
	var doubt := 0.0
	var cells: Array = []
	var lost_times := 0
	var noticed_times := 0
	## Cells the party found it could not cross: kept out of its plans.
	var blocked := {}
	## Costs by season, for this party, and the Guide's fields by target and season.
	var _costs := {}
	var _fields := {}

	func _init(on_map: Region, with_tuning: Tuning, taken: Dictionary, party: Dictionary,
			generator: RandomNumberGenerator, set_out: int) -> void:
		region = on_map
		tuning = with_tuning
		route = taken
		terms = party
		rng = generator
		depart_day = set_out
		known = taken.get("known", PackedByteArray())
		if known.size() != region.size * region.size:
			known = region.survey_states()

	func trip() -> Dictionary:
		var site: Vector2i = route["site"]
		at = region.guild
		_mark()
		var reached := _out(site)
		var out_days := days
		var out_unhurried := unhurried
		var turn := cells.size() - 1
		var wrong: Array = [at.x, at.y] if reached == Navigation.WRONG_PLACE else []
		var out_doubt := doubt
		_home(reached)
		return {
			"cells": cells,
			"turn": turn,
			"out_days": snappedf(out_days, 0.01),
			"back_days": snappedf(days - out_days, 0.01),
			"out_unhurried": snappedf(out_unhurried, 0.01),
			"back_unhurried": snappedf(unhurried - out_unhurried, 0.01),
			"reached": reached,
			"wrong_cell": wrong,
			"lost_times": lost_times,
			"noticed_times": noticed_times,
			"doubt": snappedf(out_doubt, 0.01),
			"planned_out_days": float(route.get("planned_out_days", 0.0)),
			"planned_back_days": float(route.get("planned_back_days", 0.0)),
		}

	# --- Out -----------------------------------------------------------------

	## The walk out: the plan the party took, to the site or until it turns.
	func _out(site: Vector2i) -> String:
		plan.assign(route["out"])
		k = 0
		var planned := float(route.get("planned_out_days", 0.0))
		var steps := 0
		while steps < Navigation.MOST_STEPS:
			steps += 1
			if k >= plan.size() - 1:
				var arrived := _arrive(site)
				if not arrived.is_empty():
					return arrived
				continue
			if days > tuning.get_float("nav.most_days"):
				return Navigation.TURNED_BACK
			var before := _octile(at, site)
			if not _step(site, true):
				return Navigation.TURNED_BACK
			var after := _octile(at, site)
			if after > before:
				doubt += tuning.get_float("doubt.farther_per_cell") * (after - before)
			elif after < before:
				doubt -= tuning.get_float("doubt.closer_per_cell") * (before - after)
			if _blank(at):
				doubt += tuning.get_float("doubt.blank_cell")
			if bool(terms["low_morale"]):
				doubt += tuning.get_float("doubt.low_morale_step")
			doubt = maxf(0.0, doubt)
			if today >= 1.0:
				today -= 1.0
				_day_end(site)
				if days > planned and planned > 0.0:
					doubt += tuning.get_float("doubt.per_day_over")
				if doubt > float(terms["limit"]) and not bool(terms["heroic"]):
					return Navigation.TURNED_BACK
		return Navigation.TURNED_BACK

	## Where the party believes the site is (ARR-1): found when it is near
	## (ARR-2), or realized wrong (ARR-3) and walked on, or the wrong place.
	## "" while the walk goes on.
	func _arrive(site: Vector2i) -> String:
		if not lost and at == site:
			return Navigation.SITE
		var near := tuning.get_int("arrive.found_within_cells")
		if maxi(absi(at.x - site.x), absi(at.y - site.y)) <= near:
			# The Guide leads them the last of the way: they know it now.
			lost = false
			_led_to(site)
			return Navigation.SITE
		if rng.randi_range(1, 100) > Navigation.realize_chance(terms, int(route.get("notes", 0)), tuning):
			return Navigation.WRONG_PLACE
		_bearings()
		_replan(site)
		return ""

	## A lost party's day's end (DAY-2, DAY-3): it may notice, at its follow
	## chance for the worst ground of the day, and plan again from where it is.
	func _day_end(target: Vector2i) -> void:
		var worst := worst_today
		worst_today = 100
		if lost and rng.randi_range(1, 100) <= worst:
			_bearings()
			_replan(target)

	## Getting its bearings: a quarter of a day, the believed place set right,
	## and doubt jumps, more each time (DBT-2).
	func _bearings() -> void:
		noticed_times += 1
		lost = false
		_spend(tuning.get_float("nav.bearings_days"))
		doubt += tuning.get_float("doubt.realize_jump") * float(noticed_times)

	# --- Home ----------------------------------------------------------------

	## The walk home (8.4): on the route home from the site, or on the
	## shortest way the party knows from where it is. Home is found when it
	## really is at the guild; past nav.most_days it takes every clue.
	func _home(reached: String) -> void:
		var guild := region.guild
		if reached == Navigation.SITE and not (route["back"] as Array).is_empty():
			plan.assign(route["back"])
			k = 0
		else:
			_replan(guild)
		var set_off := days
		var steps := 0
		while at != guild and steps < Navigation.MOST_STEPS:
			steps += 1
			if k >= plan.size() - 1:
				# They know the town when they come to it, or see they have not.
				_bearings()
				_replan(guild)
				continue
			if not _step(guild, days - set_off <= tuning.get_float("nav.most_days")):
				_led_to(guild)
				break
			if today >= 1.0:
				today -= 1.0
				_day_end(guild)

	# --- A step --------------------------------------------------------------

	## One step toward the target: the clue taken or missed. may_miss false
	## takes every clue. False when there is no way on at all.
	func _step(target: Vector2i, may_miss: bool) -> bool:
		var clue := _clue(target)
		if clue == RoutePlans.NO_CELL:
			return false
		var chance := Navigation.follow_chance(region, clue, known, _season(), float(terms["follow"]), tuning)
		worst_today = mini(worst_today, chance)
		if lost:
			chance = SimMath.round_half_up(float(chance) * tuning.get_float("nav.lost_follow_factor"))
		var next := clue
		if may_miss and rng.randi_range(1, 100) > chance:
			var drift := _drift(target, clue)
			if drift != clue:
				next = drift
		var was_on_plan := not lost
		_walk_to(next, target)
		k = mini(k + 1, plan.size() - 1)
		if was_on_plan and next != plan[k]:
			lost = true
			lost_times += 1
		elif lost and at == plan[k]:
			lost = false
		if lost and _known_here():
			# A known way or landmark sets them right at once (NAV-7).
			lost = false
			_replan(target)
		return true

	## The Guide's clue: the plan's next cell while the party is on it and it
	## can be crossed; otherwise the first step of the shortest true way.
	func _clue(target: Vector2i) -> Vector2i:
		if not lost and k < plan.size() - 1:
			var next: Vector2i = plan[k + 1]
			if _days_into(at, next, target) > 0.0:
				return next
			# The plan runs where nobody can go: they find a way round.
			blocked[region.index(next)] = true
			_replan(target)
			if k < plan.size() - 1 and _days_into(at, plan[k + 1], target) > 0.0:
				return plan[k + 1]
		return _guide_step(target)

	## The neighbour on the shortest true way to the target, in today's season.
	func _guide_step(target: Vector2i) -> Vector2i:
		var field := _field(target)
		var best := RoutePlans.NO_CELL
		var least: float = field[region.index(at)]
		for step: Vector2i in Routes.STEPS:
			var next := at + step
			var next_at := region.index(next)
			if next_at < 0 or field[next_at] >= least or _days_into(at, next, target) <= 0.0:
				continue
			least = field[next_at]
			best = next
		return best

	## A missed clue (NAV-4): ahead toward where the party believes the
	## target is, or a step to either side, the sides weighted more for less
	## Survival; never back, never the clue, never where nobody can cross.
	func _drift(target: Vector2i, clue: Vector2i) -> Vector2i:
		var believed: Vector2i = plan[k]
		var heading := Vector2i(signi(target.x - believed.x), signi(target.y - believed.y))
		if heading == Vector2i.ZERO:
			heading = Vector2i(signi(clue.x - at.x), signi(clue.y - at.y))
		var ahead := COMPASS.find(heading)
		if ahead < 0:
			return clue
		var side := maxf(tuning.get_float("nav.drift_side_least"), tuning.get_float("nav.drift_side_weight")
			- tuning.get_float("nav.drift_side_per_survival") * float(terms["survival"]))
		var options: Array[Vector2i] = []
		var weights: Array[float] = []
		for turn: int in [0, -1, 1]:
			var next := at + COMPASS[posmod(ahead + turn, COMPASS.size())]
			if next == clue or _days_into(at, next, target) <= 0.0:
				continue
			options.append(next)
			weights.append(1.0 if turn == 0 else side)
		if options.is_empty():
			return clue
		var total := 0.0
		for weight: float in weights:
			total += weight
		var pick := rng.randf() * total
		for i: int in options.size():
			pick -= weights[i]
			if pick < 0.0:
				return options[i]
		return options[options.size() - 1]

	## Walks the last of the way to a target on the true map, taking every clue.
	func _led_to(target: Vector2i) -> void:
		var steps := 0
		while at != target and steps < Navigation.MOST_STEPS:
			steps += 1
			var next := _guide_step(target)
			if next == RoutePlans.NO_CELL:
				return
			_walk_to(next, target)
		plan.assign([at])
		k = 0

	## Moves the party a cell, for the days it takes today, Athletics off
	## each step (NAV-2, CHG-3).
	func _walk_to(next: Vector2i, target: Vector2i) -> void:
		var base := _days_into(at, next, target)
		var spent := base * maxf(0.0, 1.0 - float(terms["speed"]))
		unhurried += base
		at = next
		_spend(spent)
		_mark()

	func _spend(spent: float) -> void:
		days += spent
		today += spent

	func _mark() -> void:
		cells.append([at.x, at.y, snappedf(days, 0.01)])

	## A new plan on what the party knows (the clerk's map, its own costs),
	## from where it really is, keeping out of cells found closed.
	func _replan(target: Vector2i) -> void:
		var costs := RoutePlans.costs(tuning, known, terms["route"])
		var closed: Dictionary = (costs["closed"] as Dictionary).duplicate()
		closed.merge(blocked, true)
		costs["closed"] = closed
		var found := Routes.shortest(region, at, target, costs)
		plan.clear()
		if found.is_empty():
			plan.append(at)
		else:
			plan.assign(found["cells"])
		k = 0
		lost = false

	# --- What the ground costs -----------------------------------------------

	func _season() -> String:
		return Navigation.season_on(depart_day + floori(days), tuning)

	func _costs_now() -> Dictionary:
		var season := _season()
		if not _costs.has(season):
			_costs[season] = Routes.table(region, tuning, season, {"off_way": float(terms["off_way"])})
		return _costs[season]

	func _days_into(from: Vector2i, to: Vector2i, target: Vector2i) -> float:
		if blocked.has(region.index(to)) and to != target:
			return 0.0
		return Routes.step_days(region, from, to, _costs_now(), target)

	func _field(target: Vector2i) -> PackedFloat64Array:
		var key := "%d,%d|%s" % [target.x, target.y, _season()]
		if not _fields.has(key):
			_fields[key] = Routes.all_from(region, target, _costs_now())
		return _fields[key]

	func _blank(cell: Vector2i) -> bool:
		var cell_at := region.index(cell)
		return cell_at >= 0 and cell_at < known.size() and known[cell_at] == Region.BLANK

	func _known_here() -> bool:
		return not _blank(at) and region.is_landmark(at)

	static func _octile(from: Vector2i, to: Vector2i) -> float:
		var dx := absi(to.x - from.x)
		var dy := absi(to.y - from.y)
		return float(maxi(dx, dy) - mini(dx, dy)) + Routes.DIAGONAL * float(mini(dx, dy))
