class_name HallLife
extends RefCounted
## The day in the hall, decided each morning for everyone in town who is
## free to sit: who sits with whom, what passes between each pair at a table,
## and the sides people take in a feud. It is all decided at once, with a
## generator of its own, so the hall the clerk sees and the effects already
## applied are the same thing. Most of it leaves only its effects on how
## people feel; a notable exchange is remembered as a hall_exchange event.
##
## What makes each exchange likely is here; its weight and what it does are
## in data/relations/interactions.json. In an exchange, "a" is the one who
## acts (the teaser, the comforter, the mentor) and "b" the other.

const INTERACTIONS: Array[String] = ["banter", "shop_talk", "teasing", "argument", "comfort", "mentoring", "rivalry", "courting", "quiet",
	"gossip"]
## The parts a and b play in each, as the event log records them.
const PARTS := {
	"banter": ["banterer", "banterer"], "shop_talk": ["talker", "talker"], "teasing": ["teaser", "teased"],
	"argument": ["arguer", "arguer"], "comfort": ["comforter", "comforted"], "mentoring": ["mentor", "pupil"],
	"rivalry": ["rival", "rival"], "courting": ["courter", "courter"], "quiet": ["sitter", "sitter"],
	"gossip": ["teller", "listener"],
}
## Exchanges remembered whenever they happen. Teasing is remembered only when it stung.
const ALWAYS_NOTABLE: Array[String] = ["argument", "comfort", "courting"]
const EFFECT_FIELDS: Array[String] = ["liking", "trust", "respect", "attraction", "morale"]
const DEF_KEYS: Array[String] = ["about", "weight", "effects", "takes_it_well_at", "undisciplined_weight"]
## Memories of these, unfaded, are a grievance between the two.
const GRIEVANCES: Array[String] = ["pressed_on", "broke_up", "jealous"]
const LOSSES: Array[String] = ["died", "marked_dead"]


## Decides the day: sides taken, seating, and an exchange for each pair at a
## table. On the campaign's first morning people only take their seats
## (exchanges false), so day 1 reads as the sheets wrote it. Returns
## {"tables": [[ids]], "standing": [ids], "exchanges": [...], "rng_state"}
## with each exchange as apply() returns it, plus "table", and "rumour" for
## one that was gossip (Gossip.at_table). rng_state is where the hall's own
## generator ended the day, for tests.
##
## With gossip.enabled, each pair first tells each other the news (Gossip),
## on a generator of its own. The pair then makes its draws as ever; a
## rumour of gossip.exchange_juice_at or more takes the drawn exchange's
## place unless one of them made an approach. So with gossip off the hall is
## exactly what it was. telling is the day's count of tells
## (Simulation.telling), so a limit set here holds for the rest of the day;
## left out, as tests do, it is a fresh one.
static func run(sim: Simulation, exchanges_today: bool = true, telling: Dictionary = {}) -> Dictionary:
	var tuning := sim.tuning
	var day := sim.calendar.day
	var rng := RandomNumberGenerator.new()
	rng.seed = ("%d|hall:%d" % [sim.rng_seed, day]).hash()
	var people: Array[Adventurer] = []
	# Only those spending the day in the hall sit there (R3): the tables and
	# the rooms never disagree.
	var daily := bool(tuning.value("rooms.daily_places"))
	for adventurer: Adventurer in sim.adventurers:
		if adventurer.can_sit() and (not daily or adventurer.room_today == "hall"):
			people.append(adventurer)
	sim.relations.set_cap("hall:%d" % day, {}, tuning.get_int("hall.daily_cap"))
	var avoid := take_sides(sim, people)
	var seating := seat(sim, people, avoid)
	var tables: Array = seating["tables"]
	var exchanges: Array[Dictionary] = []
	if telling.is_empty():
		telling = Gossip.new_day(sim._time_together())
	# Nothing in the hall changes quests or sparring, so this holds all day.
	var together: Dictionary = telling["together"]
	# Who is courting, a couple or married, kept up to date below: in the
	# hall only an approach starts a romance, between two who had none.
	var partners := sim.relations.romance_partners()
	var gossip := bool(tuning.value("gossip.enabled"))
	var gossip_rng := RandomNumberGenerator.new()
	gossip_rng.seed = ("%d|gossip:%d" % [sim.rng_seed, day]).hash()
	for t: int in range(tables.size()):
		var ids: Array = tables[t]
		for i: int in range(ids.size()):
			for j: int in range(i + 1, ids.size()):
				var a := sim.find_adventurer(str(ids[i]))
				var b := sim.find_adventurer(str(ids[j]))
				sim.relations.sat_together[Chemistry.pair_key(a.id, b.id)] = true
				if not exchanges_today:
					continue
				var kind_before := sim.relations.kind_of(a.id, b.id)
				var told := Gossip.at_table(sim, a, b, gossip_rng, telling) if gossip else {}
				# An approach, when both are drawn and fond enough (Romance), is
				# the day's exchange; otherwise one is drawn by weight, and a
				# juicy rumour takes its place.
				var approach := Romance.approach(sim, a, b, rng, partners)
				var picked := pick(sim, a, b, rng) if approach.is_empty() \
					else _option(sim.data.interactions, "courting", approach["approacher"], approach["approached"])
				if approach.is_empty() and not told.is_empty():
					picked = _option(sim.data.interactions, Gossip.EXCHANGE, sim.find_adventurer(str(told["teller"])),
						sim.find_adventurer(str(told["listener"])))
				var outcome := apply(sim, picked)
				if picked["name"] == Gossip.EXCHANGE:
					outcome["rumour"] = told
				if not approach.is_empty():
					Romance.begin_courting(sim, approach["approacher"], approach["approached"])
					partners[a.id] = b.id
					partners[b.id] = a.id
				_draw(sim, a, b, partners)
				sim._update_kind(a, b, together)
				if sim.relations.kind_of(a.id, b.id) != kind_before:
					outcome["notable"] = true
				outcome["table"] = t
				_remember(sim, outcome, ids)
				exchanges.append(outcome)
	sim.relations.clear_cap()
	return {"tables": tables, "standing": seating["standing"], "exchanges": exchanges, "rng_state": rng.state}


## Which of the day's exchanges the clerk could overhear: those in first
## (with dialog.glimpses, a pair whose written scene fits and is not spent:
## Glimpses), then notable ones, then pairs with an exchange written for
## them, then the rest, each group in roster order; up to limit. Returns
## their indexes.
static func audible(exchanges: Array[Dictionary], bank: ExchangeBank, roster: Array, limit: int,
		first: Dictionary = {}) -> Array[int]:
	var ranked: Array[int] = []
	var place := func(id: Variant) -> int:
		var at := roster.find(str(id))
		return at if at >= 0 else roster.size()
	for tier: int in range(4):
		var group: Array[int] = []
		for i: int in range(exchanges.size()):
			var exchange := exchanges[i]
			var own := 0 if first.has(i) else (1 if bool(exchange["notable"]) \
				else (2 if bank.has_written(str(exchange["a"]), str(exchange["b"])) else 3))
			if own == tier:
				group.append(i)
		group.sort_custom(func(x: int, y: int) -> bool:
			var ax: int = place.call(exchanges[x]["a"])
			var ay: int = place.call(exchanges[y]["a"])
			if ax != ay:
				return ax < ay
			return place.call(exchanges[x]["b"]) < place.call(exchanges[y]["b"]))
		ranked.append_array(group)
	return ranked.slice(0, limit)


## Who sits where. People choose in order of sociability, highest first,
## each taking the table whose sitters they like best on average, if that is
## at least hall.join_at and nobody there is someone they hold a grudge
## against, have a feud with, or have taken sides against. A couple sit
## together. Someone with sociability under hall.alone_below, or nowhere they
## want to sit, stands. Returns {"tables": [[ids]], "standing": [ids]}.
static func seat(sim: Simulation, people: Array[Adventurer], avoid: Dictionary = {}) -> Dictionary:
	var tuning := sim.tuning
	var count := tuning.get_int("hall.tables")
	var size := tuning.get_int("hall.table_size")
	var join_at := float(tuning.get_int("hall.join_at"))
	var alone_below := tuning.get_int("hall.alone_below")
	var grudge_at := tuning.get_int("relations.grudge_at")
	var place := {}
	for i: int in range(people.size()):
		if not place.has(people[i]):
			place[people[i]] = i
	var order := people.duplicate()
	order.sort_custom(func(x: Adventurer, y: Adventurer) -> bool:
		var sx := x.temperament("sociability", tuning)
		var sy := y.temperament("sociability", tuning)
		if sx != sy:
			return sx > sy
		return int(place[x]) < int(place[y]))
	# Nobody's romance changes while they are seated.
	var partners := sim.relations.romance_partners()
	var tables: Array = []
	for i: int in range(count):
		tables.append([])
	var standing: Array = []
	for person: Adventurer in order:
		var partner := str(partners.get(person.id, ""))
		var chosen := -1
		var best := -1.0e9
		for t: int in range(count):
			var sitters: Array = tables[t]
			if sitters.size() >= size:
				continue
			var barred := false
			var patched := false
			var total := 0.0
			for sitter_id: Variant in sitters:
				var kind := sim.relations.kind_of(person.id, str(sitter_id))
				if kind == "grudge" or kind == "feud" or _liking(person, str(sitter_id)) <= grudge_at \
						or (avoid.get(person.id, []) as Array).has(sitter_id) or (avoid.get(sitter_id, []) as Array).has(person.id):
					barred = true
				# The clerk patched things up between them: they sit together today.
				if reconciled(sim, person.id, str(sitter_id)):
					patched = true
				total += float(_liking(person, str(sitter_id)))
			if barred and not patched:
				continue
			# An empty table is the last resort: any company they would join
			# (hall.join_at or better) comes first.
			var score := total / float(sitters.size()) if not sitters.is_empty() else join_at - 1.0
			if (not partner.is_empty() and sitters.has(partner)) or patched:
				score = 1.0e6
			if not sitters.is_empty() and score < join_at:
				continue
			if score > best:
				best = score
				chosen = t
		if chosen < 0 or (person.temperament("sociability", tuning) < alone_below and best < 1.0e5):
			standing.append(person.id)
		else:
			(tables[chosen] as Array).append(person.id)
	return {"tables": tables, "standing": standing}


## Whether a pair the clerk has been patching up will share a table today:
## this one has agreed to, and so has the other, unless the other holds
## nothing against them (a grudge is the holder's to let go). What each
## agreed to is on the pair as "patched": {id: last day it holds}.
static func reconciled(sim: Simulation, person_id: String, other_id: String) -> bool:
	var pair := sim.relations.pair_of(person_id, other_id)
	var patched: Dictionary = pair.get("patched", {})
	if int(patched.get(person_id, 0)) < sim.calendar.day:
		return false
	var kind := str(pair.get("kind", "none"))
	var other_holds := kind == "feud" or (kind == "grudge" and str(pair.get("who", "")) == other_id)
	return not other_holds or int(patched.get(other_id, 0)) >= sim.calendar.day


## While a pair are in a feud, everyone in town who likes one side
## (feud.side_at or more) and not the other takes that side: their liking for
## the other side falls by feud.side_liking_per_day, and they sit away from
## them. Returns id -> ids they will not sit with today.
static func take_sides(sim: Simulation, people: Array[Adventurer]) -> Dictionary:
	var tuning := sim.tuning
	var side_at := tuning.get_int("feud.side_at")
	var step := tuning.get_int("feud.side_liking_per_day")
	var avoid := {}
	# Only pairs in a feud, taken in roster order (first by the earlier of the
	# two, then the later), as a walk through every pair would meet them.
	var place := {}
	for i: int in range(sim.adventurers.size()):
		if not place.has(sim.adventurers[i].id):
			place[sim.adventurers[i].id] = i
	var feuds: Array[Vector2i] = []
	for key: Variant in sim.relations.pairs:
		if str((sim.relations.pairs[key] as Dictionary).get("kind", "none")) != "feud":
			continue
		var ids := str(key).split("|")
		if ids.size() == 2 and place.has(ids[0]) and place.has(ids[1]):
			feuds.append(Vector2i(mini(place[ids[0]], place[ids[1]]), maxi(place[ids[0]], place[ids[1]])))
	feuds.sort()
	for feud: Vector2i in feuds:
		var a := sim.adventurers[feud.x]
		var b := sim.adventurers[feud.y]
		for c: Adventurer in people:
			if c == a or c == b:
				continue
			var for_a := _liking(c, a.id) >= side_at
			var for_b := _liking(c, b.id) >= side_at
			if for_a and not for_b:
				sim.relations.change(c, b, {"liking": -step}, tuning)
				_avoid(avoid, c.id, b.id)
			elif for_b and not for_a:
				sim.relations.change(c, a, {"liking": -step}, tuning)
				_avoid(avoid, c.id, a.id)
	return avoid


## The exchanges that could pass between a and b today, each
## {"name", "weight", "a", "b"} with a as the one who acts.
static func options(sim: Simulation, a: Adventurer, b: Adventurer) -> Array[Dictionary]:
	var tuning := sim.tuning
	var defs: Dictionary = sim.data.interactions
	var out: Array[Dictionary] = []
	var liking_ab := _liking(a, b.id)
	var liking_ba := _liking(b, a.id)
	var soc_a := a.temperament("sociability", tuning)
	var soc_b := b.temperament("sociability", tuning)
	var pair := sim.relations.pair_of(a.id, b.id)
	var kind := str(pair.get("kind", "none"))
	if not str(pair.get("romance", "")).is_empty():
		out.append(_option(defs, "courting", a, b))
	if kind == "mentor":
		var mentor := a if str(pair.get("who", "")) == a.id else b
		out.append(_option(defs, "mentoring", mentor, b if mentor == a else a))
	if kind == "rivals":
		out.append(_option(defs, "rivalry", a, b))
	if soc_a >= 50 and soc_b >= 50 and liking_ab >= 0 and liking_ba >= 0:
		out.append(_option(defs, "banter", a, b))
	if shares_work(a, b):
		out.append(_option(defs, "shop_talk", a, b))
	var a_teases := soc_a >= 70 and a.temperament("empathy", tuning) < 50
	var b_teases := soc_b >= 70 and b.temperament("empathy", tuning) < 50
	if a_teases and (not b_teases or soc_a >= soc_b):
		out.append(_option(defs, "teasing", a, b))
	elif b_teases:
		out.append(_option(defs, "teasing", b, a))
	if liking_ab < 0 or liking_ba < 0 or has_grievance(sim, a, b) or has_grievance(sim, b, a):
		var argument := _option(defs, "argument", a, b)
		var undisciplined := tuning.get_int("temperament.undisciplined_at")
		if a.temperament("discipline", tuning) < undisciplined or b.temperament("discipline", tuning) < undisciplined:
			argument["weight"] = int((defs.get("argument", {}) as Dictionary).get("undisciplined_weight", argument["weight"]))
		out.append(argument)
	for sides: Array in [[a, b], [b, a]]:
		var comforter: Adventurer = sides[0]
		var comforted: Adventurer = sides[1]
		if needs_comfort(sim, comforted) and comforter.temperament("empathy", tuning) >= 60 \
				and _liking(comforter, comforted.id) >= 20:
			out.append(_option(defs, "comfort", comforter, comforted))
	if out.is_empty():
		out.append(_option(defs, "quiet", a, b))
	return out


## One exchange for the pair, drawn by weight. Rivalry turns into an
## argument on a roll of hall.rivalry_argument_percent.
static func pick(sim: Simulation, a: Adventurer, b: Adventurer, rng: RandomNumberGenerator) -> Dictionary:
	var choices := options(sim, a, b)
	var total := 0
	for option: Dictionary in choices:
		total += maxi(0, int(option["weight"]))
	var picked: Dictionary = choices[0]
	if total > 0:
		var roll := rng.randi_range(1, total)
		for option: Dictionary in choices:
			roll -= maxi(0, int(option["weight"]))
			if roll <= 0:
				picked = option
				break
	if picked["name"] == "rivalry" and rng.randi_range(1, 100) <= sim.tuning.get_int("hall.rivalry_argument_percent"):
		picked = _option(sim.data.interactions, "argument", picked["a"], picked["b"])
	return picked


## Applies an exchange's effects, from interactions.json, through the day's
## cap. Returns {"interaction", "a", "b", "parts", "changes": {"a", "b"},
## "notable", "event": 0}.
static func apply(sim: Simulation, option: Dictionary) -> Dictionary:
	var name := str(option["name"])
	var a: Adventurer = option["a"]
	var b: Adventurer = option["b"]
	var def: Dictionary = sim.data.interactions.get(name, {})
	var effects: Dictionary = def.get("effects", {})
	var changes := {"a": {}, "b": {}}
	var stung := false
	for role: String in ["a", "b"]:
		var who := a if role == "a" else b
		var other := b if role == "a" else a
		var deltas: Dictionary = (effects.get(role, {}) as Dictionary).duplicate()
		if name == "teasing" and role == "b" and who.temperament("sociability", sim.tuning) >= int(def.get("takes_it_well_at", 60)):
			deltas = (effects.get("b_takes_it_well", {}) as Dictionary).duplicate()
		var morale := int(deltas.get("morale", 0))
		deltas.erase("morale")
		var applied := sim.relations.change(who, other, deltas, sim.tuning)
		if morale != 0:
			who.morale = clampi(who.morale + morale, 0, 100)
			applied["morale"] = morale
		changes[role] = applied
		if name == "teasing" and role == "b" and int(applied.get("liking", 0)) < 0:
			stung = true
	return {"interaction": name, "a": a.id, "b": b.id, "parts": (PARTS[name] as Array).duplicate(),
		"changes": changes, "notable": ALWAYS_NOTABLE.has(name) or stung, "event": 0}


## Same class, a skill both rate 2 or more, or a tag both seek.
static func shares_work(a: Adventurer, b: Adventurer) -> bool:
	if a.adventurer_class == b.adventurer_class:
		return true
	for tag: Variant in a.skills:
		if a.skill(str(tag)) >= 2 and b.skill(str(tag)) >= 2:
			return true
	for tag: String in a.seeks:
		if b.seeks.has(tag):
			return true
	return false


## a holds an unfaded memory against b: b pressed on and it went badly, or
## they broke up. News a was only told of is never a grievance.
static func has_grievance(sim: Simulation, a: Adventurer, b: Adventurer) -> bool:
	for memory: Dictionary in a.memories:
		if Gossip.is_heard(memory) or Memory.is_faded(memory, sim.calendar.day, sim.tuning):
			continue
		var event := sim.events.find(int(memory["event"]))
		var type := str(event.get("type", ""))
		if not GRIEVANCES.has(type) or not (event["people"] as Dictionary).has(b.id):
			continue
		if type == "pressed_on" and (event["people"][b.id] != "pressed_on" or not bool((event["facts"] as Dictionary).get("went_badly", false))):
			continue
		# Jealousy is the jealous one's, held against the one who won them.
		if type == "jealous" and (str((event["people"] as Dictionary).get(a.id, "")) != "jealous" \
				or str((event["people"] as Dictionary).get(b.id, "")) != "with"):
			continue
		return true
	return false


## Grieving, low spirits, or an unfaded loss, even one they were only told of.
static func needs_comfort(sim: Simulation, who: Adventurer) -> bool:
	if Grief.is_grieving(who, sim.calendar.day) or Reactions.morale_band(who.morale, sim.tuning) == "low":
		return true
	for memory: Dictionary in who.memories:
		if int(memory["valence"]) < 0 and not Memory.is_faded(memory, sim.calendar.day, sim.tuning) \
				and LOSSES.has(str(Gossip.event_of(sim, int(memory["event"])).get("type", ""))):
			return true
	return false


## Checks data/relations/interactions.json.
static func validate(interactions: Variant) -> Array[String]:
	var problems: Array[String] = []
	if not interactions is Dictionary:
		return ["data/relations/interactions.json has no interactions."]
	for name: String in INTERACTIONS:
		if not (interactions as Dictionary).has(name):
			problems.append("interactions.json has no entry for %s." % name)
	for name: Variant in interactions:
		var where := "interaction %s" % name
		var def: Variant = interactions[name]
		if not INTERACTIONS.has(str(name)):
			problems.append("%s is not one the hall knows." % where)
			continue
		if not def is Dictionary:
			problems.append("%s is not an object." % where)
			continue
		for key: Variant in def:
			if not DEF_KEYS.has(str(key)):
				problems.append("%s has unknown key %s." % [where, key])
		if int((def as Dictionary).get("weight", -1)) < 0:
			problems.append("%s needs a weight of 0 or more." % where)
		var effects: Variant = (def as Dictionary).get("effects", {})
		if not effects is Dictionary:
			problems.append("%s has effects that are not an object." % where)
			continue
		for role: Variant in effects:
			if not ["a", "b", "b_takes_it_well"].has(str(role)):
				problems.append("%s has effects for unknown part %s." % [where, role])
				continue
			for field: Variant in effects[role]:
				if not EFFECT_FIELDS.has(str(field)):
					problems.append("%s moves unknown feeling %s." % [where, field])
	return problems


static func _option(defs: Dictionary, name: String, a: Adventurer, b: Adventurer) -> Dictionary:
	return {"name": name, "weight": int((defs.get(name, {}) as Dictionary).get("weight", 1)), "a": a, "b": b}


## Two people at a table who could be a couple grow a little drawn to each
## other, faster the better suited they are. partners is as for
## Relations.can_be_drawn().
static func _draw(sim: Simulation, a: Adventurer, b: Adventurer, partners: Variant = null) -> void:
	if not Relations.can_be_drawn(a, b, sim.relations, sim.tuning, partners):
		return
	var compatibility := int(sim.relations.pair_of(a.id, b.id).get("compatibility", 50))
	var gain := roundi(sim.tuning.get_float("romance.attraction_per_day") * float(compatibility) / 50.0)
	if gain <= 0:
		return
	sim.relations.change(a, b, {"attraction": gain}, sim.tuning)
	sim.relations.change(b, a, {"attraction": gain}, sim.tuning)


## A notable exchange is remembered by both, and by the others at the table.
static func _remember(sim: Simulation, outcome: Dictionary, table_ids: Array) -> void:
	if not bool(outcome["notable"]):
		return
	var parts: Array = outcome["parts"]
	var people := {outcome["a"]: parts[0], outcome["b"]: parts[1]}
	var witnesses: Array = table_ids.filter(func(id: Variant) -> bool: return id != outcome["a"] and id != outcome["b"])
	var name := str(outcome["interaction"])
	outcome["event"] = sim._write_event("hall_exchange", 2 if name == "argument" else 1, people,
		{"interaction": name}, witnesses, "", false)


static func _liking(a: Adventurer, other_id: String) -> int:
	return int((a.relations.get(other_id, {}) as Dictionary).get("liking", 0))


static func _avoid(avoid: Dictionary, who: String, whom: String) -> void:
	if not avoid.has(who):
		avoid[who] = []
	(avoid[who] as Array).append(whom)
