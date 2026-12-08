class_name Hazards
extends RefCounted
## Hidden hazards a party may see coming, and whether it goes on when it does
## (quest resolution Q4: HAZ-1 to HAZ-3, SKL-9, TMP-1 to TMP-5). With hazards
## on, at the start of each layer every hidden hazard waiting in it is
## rolled for (HAZ-2): the chance comes from covering its tag and from the
## field skills that notice things. Each then costs the layer's fit a term by
## whether it was seen and whether the party can deal with it (HAZ-3). One it
## sees and cannot deal with, the party's temperament decides: it pushes on,
## at a smaller cost, or turns back, and the layer ends safely. A heroic
## member on a job where lives are at stake goes on whatever the rest decide,
## and the others follow or hold back each by their own lean.
##
## One hazard, as the layer keeps it ("hazards" on the layer, 5.2): {"tag",
## "strength" (how well the party covers the tag; 0 for not at all), "gear"
## (the item that counts as cover when no skill does, B32, or ""), "chance",
## "discovered", "covered", "choice" ("", PUSHED_ON or TURNED_BACK), "led"
## (who pressed to go on, or ""), "pushed_by" and "held_back" (ids), "term"
## (what it costs the layer's fit)}, and once met, "seen_by" (who saw it
## coming, DebriefLayers.seer, or "").

const PUSHED_ON := "pushed_on"
const TURNED_BACK := "turned_back"


## True when hidden hazards can be discovered: quest resolution Q4's switch,
## which needs pooling (Q3's) on as well.
static func on(tuning: Tuning) -> bool:
	return Pooling.on(tuning) and bool(tuning.value("resolution.hazards"))


## TMP-3: how far someone leans toward pushing on, 0 to 100: the average of
## Courage and Ambition, less temperament.discipline_weight of Discipline.
static func lean(adventurer: Adventurer, tuning: Tuning) -> int:
	var value := float(adventurer.temperament("courage", tuning) + adventurer.temperament("ambition", tuning)) / 2.0 \
		- float(adventurer.temperament("discipline", tuning)) * tuning.get_float("temperament.discipline_weight")
	return clampi(SimMath.round_half_up(value), 0, 100)


## TMP-4: heroic as the sheet says, where the writer set it; otherwise when
## Courage and Empathy are both high enough.
static func is_heroic(adventurer: Adventurer, tuning: Tuning) -> bool:
	if adventurer.sheet.has("heroic"):
		return bool(adventurer.sheet["heroic"])
	return adventurer.temperament("courage", tuning) >= tuning.get_int("temperament.heroic_courage") \
		and adventurer.temperament("empathy", tuning) >= tuning.get_int("temperament.heroic_empathy")


## The party's chance to push on, 0 to 100: its members' mean lean, plus
## temperament.heroic_bonus for each heroic member. 0 for nobody.
static func party_lean(members: Array[Adventurer], tuning: Tuning) -> int:
	if members.is_empty():
		return 0
	var total := 0
	var heroic := 0
	for adventurer: Adventurer in members:
		total += lean(adventurer, tuning)
		if is_heroic(adventurer, tuning):
			heroic += 1
	var mean := SimMath.round_half_up(float(total) / float(members.size()))
	return clampi(mean + heroic * tuning.get_int("temperament.heroic_bonus"), 0, 100)


## How well these members cover a tag in a layer: the best of them, plus what
## the pooled field skills add there (FIT-7), never below 1; 0 when nobody
## rates 1 or more, as Fit counts coverage.
static func strength(tag: String, layer: String, standing: Array[Adventurer], pools: Dictionary,
		data: GameData) -> int:
	var best := 0
	for adventurer: Adventurer in standing:
		best = maxi(best, adventurer.skill(tag))
	if best < 1:
		return 0
	return maxi(1, best + int(FieldSkills.cover_bonus(layer, [tag], pools, data).get(tag, 0)))


## The carried item that counts as cover for a tag (B32): the first, in the
## order of carried, whose helps names it, from a carrier still with the
## party who has not used it up. "" for none.
static func gear_for(tag: String, carried: Dictionary, fates: Dictionary, spent: Dictionary, data: GameData) -> String:
	for member_id: Variant in carried:
		if str(fates.get(member_id, Outcome.FATE_NONE)) == Outcome.FATE_DEAD or spent.has(member_id):
			continue
		var item_id := str(carried[member_id])
		if (data.item_def(item_id).get("helps", []) as Array).has(tag):
			return item_id
	return ""


## What the noticing skills add to the chance of discovering a tag's hazard
## (SKL-1): each skill whose discovers names the tag, or every tag, adds what
## its discover_points says for its pool. A pool below 0 takes off what one
## point would add, for each point (SKL-9).
static func skill_points(tag: String, pools: Dictionary, data: GameData) -> int:
	var total := 0
	for skill_name: String in FieldSkills.ALL:
		var def := FieldSkills.def_of(skill_name, data)
		var discovers: Array = def.get("discovers", [])
		if not def.has("discover_points") or not (discovers.has(tag) or discovers.has(FieldSkills.ANY)):
			continue
		var pool := int(pools.get(skill_name, 0))
		var value: Variant = data.tuning.value(str(def["discover_points"]))
		if value is Array:
			var steps: Array = value
			if pool > 0:
				total += int(steps[mini(pool, steps.size()) - 1])
			elif pool < 0:
				total += pool * int(steps[0])
		else:
			total += SimMath.round_half_up(float(pool) * float(value))
	return total


## HAZ-2: the chance, 0 to hazard.discover_max, of seeing a hazard coming:
## for covering its tag (by skill, not gear: a blade notices nothing),
## hazard.covered_discover and hazard.covered_discover_per_point for each
## point of strength above 1; what the noticing skills add; and a talent's
## relief for the tag, as points (B10).
static func discover_chance(tag: String, cover_strength: int, pools: Dictionary, talent_points: int,
		data: GameData) -> int:
	var tuning := data.tuning
	var chance := 0
	if cover_strength >= 1:
		chance += tuning.get_int("hazard.covered_discover") \
			+ (cover_strength - 1) * tuning.get_int("hazard.covered_discover_per_point")
	chance += skill_points(tag, pools, data) + talent_points
	return clampi(chance, 0, tuning.get_int("hazard.discover_max"))


## HAZ-3: what a hazard costs the layer's fit. Seen and covered: nothing. Seen,
## not covered and pushed on: hazard.pushed_on. Not seen and covered:
## hazard.undiscovered_covered by strength (gear's is 1). Not seen and not
## covered: hazard.undiscovered_uncovered. A party that turned back pays
## nothing: the layer ends.
static func term(entry: Dictionary, tuning: Tuning) -> float:
	var covered := bool(entry["covered"])
	if bool(entry["discovered"]):
		if covered or str(entry["choice"]) != PUSHED_ON:
			return 0.0
		return tuning.get_float("hazard.pushed_on")
	if covered:
		var steps := tuning.get_list("hazard.undiscovered_covered")
		var cover_strength := maxi(1, int(entry["strength"]))
		return float(steps[mini(cover_strength, steps.size()) - 1])
	return tuning.get_float("hazard.undiscovered_uncovered")


## Every hazard's term, added up: the layer's surprise.
static func surprise(entries: Array) -> float:
	var total := 0.0
	for entry: Dictionary in entries:
		total += float(entry["term"])
	return total


## One hazard as the party meets it, before any roll: how well it is covered,
## by skill or by gear, and the chance of seeing it.
static func entry(tag: String, layer: String, standing: Array[Adventurer], pools: Dictionary, carried: Dictionary,
		fates: Dictionary, spent: Dictionary, talent_points: int, data: GameData) -> Dictionary:
	var cover_strength := strength(tag, layer, standing, pools, data)
	var item := "" if cover_strength >= 1 else gear_for(tag, carried, fates, spent, data)
	var out := {
		"tag": tag,
		"strength": cover_strength if item.is_empty() else 1,
		"gear": item,
		"chance": discover_chance(tag, cover_strength, pools, talent_points, data),
		"discovered": false,
		"covered": cover_strength >= 1 or not item.is_empty(),
		"choice": "",
		"led": "",
		"pushed_by": [],
		"held_back": [],
		"term": 0.0,
	}
	out["term"] = term(out, data.tuning)
	return out


## The layer's hazards as the party would meet them unseen: what F3's preview,
## and any fit worked out before the layer is reached, counts. so_far: what
## earlier layers did (whatever followed the party home, LayerFit.hazards_of).
static func unseen(layer: String, ctx: Dictionary, standing: Array[Adventurer], pools: Dictionary,
		carried: Dictionary, fates: Dictionary, spent: Dictionary, so_far: Dictionary = {}) -> Array[Dictionary]:
	var data: GameData = ctx["data"]
	var out: Array[Dictionary] = []
	for tag: String in LayerFit.hazards_of(layer, ctx["quest"], so_far):
		out.append(entry(tag, layer, standing, pools, carried, fates, spent, 0, data))
	return out


## The start of a layer (HAZ-2): rolls for each of its hazards from the
## party's own generator (one draw each, made whether or not it can come up),
## then lets the party decide on each it sees and cannot deal with (TMP).
## Writes state["hazards"] (the layer's entries) and state["held_back"].
## Returns TURNED_BACK when the whole party turns back, the layer ending
## there, or "".
static func meet(layer: String, ctx: Dictionary, state: Dictionary) -> String:
	var data: GameData = ctx["data"]
	var entries: Array[Dictionary] = []
	state["hazards"] = entries
	var tags := LayerFit.hazards_of(layer, ctx["quest"], state)
	if tags.is_empty():
		return ""
	var standing := Resolver._with_a_say(ctx, state)
	var pools := FieldSkills.pools(standing, data)
	var relief: Dictionary = (ctx["talents"] as Dictionary).get("hazard_relief", {})
	var forced: Dictionary = (ctx.get("layer_rolls", {}) as Dictionary).get("discover", {})
	var rng := _generator(ctx, "discover", layer)
	for tag: String in tags:
		var one := entry(tag, layer, standing, pools, _with_the_party(state), state["fates"], state.get("spent", {}),
			int(relief.get(tag, 0)), data)
		var draw := rng.randi_range(1, 100)
		one["discovered"] = bool(forced[layer]) if forced.has(layer) else draw <= int(one["chance"])
		# Who saw it, for the debrief (Q9).
		one["seen_by"] = DebriefLayers.seer(tag, standing, data) if bool(one["discovered"]) else ""
		entries.append(one)
	var choice := ""
	var push_rng := _generator(ctx, "push", layer)
	for one: Dictionary in entries:
		if bool(one["discovered"]) and not bool(one["covered"]):
			choice = _decide(one, layer, ctx, state, push_rng)
			if choice == TURNED_BACK:
				break
	for one: Dictionary in entries:
		one["term"] = term(one, data.tuning)
	return TURNED_BACK if choice == TURNED_BACK else ""


## TMP-3 and TMP-4 for one hazard seen and not covered: the party pushes on
## at its lean, drawn from its own generator. If it would turn back and the
## job has lives at stake, each heroic member with a say goes on anyway, and
## each of the others follows at their own lean or holds back; whoever is
## carried goes back with those who hold back. Writes the entry's choice and
## who went which way, and state["held_back"]. rng: the layer's push
## generator, one draw for the party and one for each member who decides.
static func _decide(one: Dictionary, layer: String, ctx: Dictionary, state: Dictionary,
		rng: RandomNumberGenerator) -> String:
	var tuning := (ctx["data"] as GameData).tuning
	var quest: Quest = ctx["quest"]
	var say := Resolver._with_a_say(ctx, state)
	var forced: Dictionary = ctx.get("layer_rolls", {})
	var draw := rng.randi_range(1, 100)
	var push_forced: Dictionary = forced.get("push", {})
	var pushes := bool(push_forced[layer]) if push_forced.has(layer) else draw <= party_lean(say, tuning)
	var heroes: Array[Adventurer] = []
	if quest.at_risk:
		heroes.assign(say.filter(func(adventurer: Adventurer) -> bool: return is_heroic(adventurer, tuning)))
	if say.is_empty() or (not pushes and heroes.is_empty()):
		one["choice"] = TURNED_BACK
		return TURNED_BACK
	one["choice"] = PUSHED_ON
	if pushes:
		one["pushed_by"] = Resolver._ids(say)
		one["led"] = (heroes[0] if not heroes.is_empty() else _keenest(say, tuning)).id
		return PUSHED_ON
	var follow: Dictionary = forced.get("follow", {})
	var going: Array[String] = Resolver._ids(heroes)
	var held: Array[String] = []
	for adventurer: Adventurer in say:
		if heroes.has(adventurer):
			continue
		var follow_draw := rng.randi_range(1, 100)
		var follows := bool(follow[adventurer.id]) if follow.has(adventurer.id) \
			else follow_draw <= lean(adventurer, tuning)
		(going if follows else held).append(adventurer.id)
	if not held.is_empty():
		for adventurer: Adventurer in Resolver._members(ctx):
			if str(state["fates"][adventurer.id]) == Outcome.FATE_BADLY_HURT and not _is_held_back(state, adventurer.id):
				held.append(adventurer.id)
	var held_back: Dictionary = state.get("held_back", {})
	for member_id: String in held:
		held_back[member_id] = layer
	state["held_back"] = held_back
	one["pushed_by"] = going
	one["held_back"] = held
	one["led"] = heroes[0].id
	return PUSHED_ON


## The choice a trip's hazards brought, for the debrief and the memories
## (TMP-5), from its layers: the first split (some went on, some held back),
## else the turning back, else the first push on. {"choice": "split",
## TURNED_BACK or PUSHED_ON, "layer", "tag", "led", "pushed_by", "held_back"},
## or {} when the party never had to choose.
static func what_happened(layers: Array) -> Dictionary:
	var found := {}
	var rank := 0
	for layer: Dictionary in layers:
		for one: Dictionary in layer.get("hazards", []):
			var choice := str(one.get("choice", ""))
			if choice.is_empty():
				continue
			var kind := choice
			if choice == PUSHED_ON and not (one["held_back"] as Array).is_empty():
				kind = "split"
			var this_rank := 3 if kind == "split" else (2 if kind == TURNED_BACK else 1)
			if this_rank > rank:
				rank = this_rank
				found = {"choice": kind, "layer": str(layer["layer"]), "tag": str(one["tag"]), "led": str(one["led"]),
					"pushed_by": (one["pushed_by"] as Array).duplicate(), "held_back": (one["held_back"] as Array).duplicate()}
	return found


## Who carries what, less anyone who turned back.
static func _with_the_party(state: Dictionary) -> Dictionary:
	var out := {}
	var carried: Dictionary = state.get("carried", {})
	for member_id: Variant in carried:
		if not _is_held_back(state, str(member_id)):
			out[member_id] = carried[member_id]
	return out


static func _is_held_back(state: Dictionary, member_id: String) -> bool:
	return (state.get("held_back", {}) as Dictionary).has(member_id)


## Whoever leans furthest toward going on: the first of them, on a tie.
static func _keenest(members: Array[Adventurer], tuning: Tuning) -> Adventurer:
	var keenest := members[0]
	for adventurer: Adventurer in members:
		if lean(adventurer, tuning) > lean(keenest, tuning):
			keenest = adventurer
	return keenest


static func _generator(ctx: Dictionary, kind: String, layer: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = ("%d|%s:%d:%s" % [int(ctx["seed"]), kind, int(ctx["party_id"]), layer]).hash()
	return rng
