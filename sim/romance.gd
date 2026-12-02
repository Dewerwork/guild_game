class_name Romance
extends RefCounted
## Courting, couples, weddings and the end of things, in the game's cozy
## register. Who can be drawn to whom is Relations.can_be_drawn(); attraction
## grows at a shared table (HallLife). Everything here writes events the
## memory system reads, and the player learns of it only by overhearing, by
## asking, or from the wedding notice (REL-4). Rolls use a generator of the
## day's own, never the main one.

const COUPLED: Array[String] = ["couple", "married"]


## Whether a and b, at a table together, make an approach today: both drawn
## to the other romance.approach_at or more, both fond romance.approach_liking_at
## or more, nobody taken, on a roll of romance.approach_percent. The one with
## more Courage makes it, or more Sociability on a tie. Rolls only when the
## pair qualify, so other pairs leave the hall's generator as it was.
## Returns {"approacher", "approached"} or {}. partners is as for
## Relations.can_be_drawn().
static func approach(sim: Simulation, a: Adventurer, b: Adventurer, rng: RandomNumberGenerator,
		partners: Variant = null) -> Dictionary:
	var tuning := sim.tuning
	var pair := sim.relations.pair_of(a.id, b.id)
	if not str(pair.get("romance", "")).is_empty() or not Relations.can_be_drawn(a, b, sim.relations, tuning, partners):
		return {}
	var at := tuning.get_int("romance.approach_at")
	var fond := tuning.get_int("romance.approach_liking_at")
	if feeling(a, b.id, "attraction") < at or feeling(b, a.id, "attraction") < at \
			or feeling(a, b.id, "liking") < fond or feeling(b, a.id, "liking") < fond:
		return {}
	if rng.randi_range(1, 100) > tuning.get_int("romance.approach_percent"):
		return {}
	var first := a if bolder(a, b, tuning) else b
	return {"approacher": first, "approached": b if first == a else a}


static func bolder(a: Adventurer, b: Adventurer, tuning: Tuning) -> bool:
	var courage_a := a.temperament("courage", tuning)
	var courage_b := b.temperament("courage", tuning)
	if courage_a != courage_b:
		return courage_a > courage_b
	return a.temperament("sociability", tuning) >= b.temperament("sociability", tuning)


## Courting begins. Both remember the approach (size 3). Anyone else drawn
## to either of them romance.approach_at or more is jealous: they remember
## it, like the new partner less by romance.jealousy_liking, and may argue
## with them in the hall (HallLife.has_grievance).
static func begin_courting(sim: Simulation, approacher: Adventurer, approached: Adventurer) -> void:
	var pair := sim.relations.pair_of(approacher.id, approached.id)
	pair["romance"] = "courting"
	pair["romance_since"] = sim.calendar.day
	pair["mode"] = ""
	sim._write_event("courting", 3, {approacher.id: "approached", approached.id: "approached_by"}, {}, [], "", false)
	var at := sim.tuning.get_int("romance.approach_at")
	var sting := sim.tuning.get_int("romance.jealousy_liking")
	for other: Adventurer in sim.adventurers:
		if other == approacher or other == approached or not other.alive or not other.on_roster:
			continue
		for sides: Array in [[approacher, approached], [approached, approacher]]:
			var wanted: Adventurer = sides[0]
			var rival: Adventurer = sides[1]
			if feeling(other, wanted.id, "attraction") >= at:
				move(sim, other, rival, "liking", sting)
				sim._write_event("jealous", 2, {other.id: "jealous", wanted.id: "of", rival.id: "with"}, {}, [], "", false)
				sim._update_kind(other, rival)
				break


## Each morning, after the hall: courting that has run romance.courting_days
## with both likings at romance.couple_liking_at or more becomes a couple;
## courting where either liking has fallen under romance.approach_liking_at
## ends quietly.
static func daily(sim: Simulation) -> void:
	var tuning := sim.tuning
	var day := sim.calendar.day
	var keys := sim.relations.pairs.keys()
	keys.sort()
	for key: Variant in keys:
		var pair: Dictionary = sim.relations.pairs[key]
		if str(pair.get("romance", "")) != "courting":
			continue
		var ids := str(key).split("|")
		var a := sim.find_adventurer(ids[0])
		var b := sim.find_adventurer(ids[1])
		if a == null or b == null or not a.alive or not b.alive:
			continue
		var line := tuning.get_int("romance.approach_liking_at")
		if feeling(a, b.id, "liking") < line or feeling(b, a.id, "liking") < line:
			var cooler := a if feeling(a, b.id, "liking") <= feeling(b, a.id, "liking") else b
			end_quietly(sim, cooler, b if cooler == a else a)
			continue
		var couple_at := tuning.get_int("romance.couple_liking_at")
		if day - int(pair.get("romance_since", day)) >= tuning.get_int("romance.courting_days") \
				and feeling(a, b.id, "liking") >= couple_at and feeling(b, a.id, "liking") >= couple_at:
			pair["romance"] = "couple"
			pair["romance_since"] = day
			sim._write_event("became_couple", 3, {a.id: "partner", b.id: "partner"}, {}, [], "", false)


## Courting that faded: a broke_up of size 2, nothing else.
static func end_quietly(sim: Simulation, cooler: Adventurer, other: Adventurer) -> void:
	var pair := sim.relations.pair_of(cooler.id, other.id)
	pair["romance"] = ""
	pair["romance_since"] = 0
	pair["mode"] = ""
	sim._write_event("broke_up", 2, {cooler.id: "left_them", other.id: "was_left"}, {"was": "courting"}, [], "", false)


## Each week, before departures: every couple and marriage rolls to break
## up, and every couple together long enough rolls for a proposal.
static func weekly(sim: Simulation) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = ("%d|romance:%d" % [sim.rng_seed, sim.calendar.day]).hash()
	var keys := sim.relations.pairs.keys()
	keys.sort()
	for key: Variant in keys:
		var pair: Dictionary = sim.relations.pairs[key]
		var romance := str(pair.get("romance", ""))
		if not COUPLED.has(romance):
			continue
		var ids := str(key).split("|")
		var a := sim.find_adventurer(ids[0])
		var b := sim.find_adventurer(ids[1])
		if a == null or b == null or not a.alive or not b.alive:
			continue
		if rng.randi_range(1, 100) <= breakup_percent(sim, a, b):
			break_up(sim, a, b)
			continue
		if romance == "couple" and sim.calendar.day - int(pair.get("romance_since", 0)) >= sim.tuning.get_int("romance.marriage_after_days"):
			var chance := sim.tuning.get_float("romance.proposal_percent") * float(pair.get("compatibility", 50)) / 100.0
			if rng.randi_range(1, 100) <= roundi(chance):
				marry(sim, a, b)


## The week's chance of a break-up: romance.breakup_percent times
## (100 - compatibility) / 50, plus romance.breakup_stress_percent for each
## strain this week (an argument between them, a bad pressing-on, more than
## romance.apart_days apart, a grudge or feud with a friend of the other).
## A marriage rolls at romance.married_breakup_percent percent of that.
static func breakup_percent(sim: Simulation, a: Adventurer, b: Adventurer) -> int:
	var tuning := sim.tuning
	var pair := sim.relations.pair_of(a.id, b.id)
	var chance := tuning.get_float("romance.breakup_percent") * float(100 - int(pair.get("compatibility", 50))) / 50.0
	chance += float(strains(sim, a, b).size()) * tuning.get_float("romance.breakup_stress_percent")
	if str(pair.get("romance", "")) == "married":
		chance = chance * tuning.get_float("romance.married_breakup_percent") / 100.0
	return roundi(chance)


## What strains a pair this week, as reasons: "argument", "pressed_on",
## "apart", "feud_with_friend".
static func strains(sim: Simulation, a: Adventurer, b: Adventurer) -> Array[String]:
	var out: Array[String] = []
	var since := sim.calendar.day - sim.calendar.days_per_week
	for event: Dictionary in sim.events.events:
		if int(event["day"]) <= since:
			continue
		var people: Dictionary = event["people"]
		if not people.has(a.id) or not people.has(b.id):
			continue
		var type := str(event["type"])
		var facts: Dictionary = event["facts"]
		if type == "hall_exchange" and str(facts.get("interaction", "")) == "argument" and not out.has("argument") \
				and people[a.id] == "arguer" and people[b.id] == "arguer":
			out.append("argument")
		if type == "pressed_on" and bool(facts.get("went_badly", false)) and not out.has("pressed_on"):
			out.append("pressed_on")
	var apart := sim.tuning.get_int("romance.apart_days")
	for who: Adventurer in [a, b]:
		if who.place == Adventurer.Place.AWAY and sim.calendar.day - who.away_since > apart:
			out.append("apart")
			break
	var friends_at := sim.tuning.get_int("relations.friends_at")
	for sides: Array in [[a, b], [b, a]]:
		var one: Adventurer = sides[0]
		var other: Adventurer = sides[1]
		for third: Adventurer in sim.adventurers:
			if third == one or third == other or not third.alive or not third.on_roster:
				continue
			var kind := sim.relations.kind_of(one.id, third.id)
			if (kind == "grudge" or kind == "feud") and feeling(other, third.id, "liking") >= friends_at:
				out.append("feud_with_friend")
				break
		if out.has("feud_with_friend"):
			break
	return out


## The end of a couple or a marriage: the one who liked the other less
## leaves them (broke_up, size 4, a memory with a floor); both likings fall
## by romance.breakup_liking; under romance.bitter_below compatibility, both
## fall at least relations.hysteresis under relations.grudge_at, so the
## pair becomes a feud, not merely cool.
static func break_up(sim: Simulation, a: Adventurer, b: Adventurer) -> void:
	var tuning := sim.tuning
	var pair := sim.relations.pair_of(a.id, b.id)
	var was := str(pair.get("romance", ""))
	var leaver := a if feeling(a, b.id, "liking") <= feeling(b, a.id, "liking") else b
	var left := b if leaver == a else a
	pair["romance"] = ""
	pair["romance_since"] = 0
	pair["mode"] = ""
	var loss := tuning.get_int("romance.breakup_liking")
	move(sim, a, b, "liking", -loss)
	move(sim, b, a, "liking", -loss)
	if int(pair.get("compatibility", 50)) < tuning.get_int("romance.bitter_below"):
		var bitter_at := tuning.get_int("relations.grudge_at") - tuning.get_int("relations.hysteresis")
		for sides: Array in [[a, b], [b, a]]:
			var one: Adventurer = sides[0]
			var other: Adventurer = sides[1]
			if feeling(one, other.id, "liking") > bitter_at:
				move(sim, one, other, "liking", bitter_at - feeling(one, other.id, "liking"))
	sim._write_event("broke_up", 4, {leaver.id: "left_them", left.id: "was_left"}, {"was": was}, [], "", false)
	sim._update_kind(a, b)


## A wedding. The couple settle how they will work, by their temperaments
## (mode_for); everyone in the hall who likes either of them is glad by
## romance.wedding_morale; the clerk knows, and a notice says so. In
## one_retires mode the less ambitious of the two leaves the roster (retire).
static func marry(sim: Simulation, a: Adventurer, b: Adventurer) -> void:
	var tuning := sim.tuning
	var pair := sim.relations.pair_of(a.id, b.id)
	var mode := mode_for(sim, a, b)
	pair["romance"] = "married"
	pair["romance_since"] = sim.calendar.day
	pair["mode"] = mode
	var people := {a.id: "spouse", b.id: "spouse"}
	var hall := sim._in_hall(people)
	for id: String in hall:
		people[id] = "in_hall"
	sim._write_event("married", 4, people, {"mode": mode}, hall)
	var glad := tuning.get_int("romance.wedding_morale")
	for id: String in hall:
		var guest := sim.find_adventurer(id)
		if feeling(guest, a.id, "liking") > 0 or feeling(guest, b.id, "liking") > 0:
			guest.morale = clampi(guest.morale + glad, 0, 100)
	var retiree: Adventurer = null
	if mode == "one_retires":
		retiree = less_ambitious(a, b, tuning)
	sim.notices.append({"type": "wedding", "names": [a.name, b.name], "ids": [a.id, b.id], "mode": mode,
		"retires": retiree.name if retiree != null else ""})
	sim._log("%s and %s were married today." % [a.name, b.name])
	if retiree != null:
		retire(sim, retiree, b if retiree == a else a)


## How a married couple will work: one_retires when the less ambitious of
## the two has Ambition under romance.retire_ambition_below and the other is
## ranked romance.retire_spouse_rank or above; never_split when either has
## Empathy of romance.never_split_empathy_at or more, or Discipline under
## romance.never_split_discipline_below; together otherwise.
static func mode_for(sim: Simulation, a: Adventurer, b: Adventurer) -> String:
	var tuning := sim.tuning
	var lower := less_ambitious(a, b, tuning)
	var higher := b if lower == a else a
	var rank_needed := sim.data.ranks.find(str(tuning.value("romance.retire_spouse_rank"))) + 1
	if lower.temperament("ambition", tuning) < tuning.get_int("romance.retire_ambition_below") \
			and rank_needed > 0 and higher.rank_on_file >= rank_needed:
		return "one_retires"
	var empathy_at := tuning.get_int("romance.never_split_empathy_at")
	var discipline_below := tuning.get_int("romance.never_split_discipline_below")
	for who: Adventurer in [a, b]:
		if who.temperament("empathy", tuning) >= empathy_at or who.temperament("discipline", tuning) < discipline_below:
			return "never_split"
	return "together"


static func less_ambitious(a: Adventurer, b: Adventurer, tuning: Tuning) -> Adventurer:
	var ambition_a := a.temperament("ambition", tuning)
	var ambition_b := b.temperament("ambition", tuning)
	if ambition_a != ambition_b:
		return a if ambition_a < ambition_b else b
	return a if a.rank_on_file <= b.rank_on_file else b


## Someone leaves the roster to keep house: a retired event the clerk knows,
## no loss of loyalty for anyone, and they are still about the hall. They
## come back to the roster if their spouse dies (rejoin).
static func retire(sim: Simulation, retiree: Adventurer, spouse: Adventurer) -> void:
	sim._write_event("retired", 4, {retiree.id: "retired", spouse.id: "spouse"}, {})
	retiree.on_roster = false
	retiree.retired = true
	sim.applicants.erase(retiree.id)
	sim.requests.erase(retiree.id)
	sim.stories.erase(retiree.id)
	sim._current_week().departures += 1
	sim._end_promises_about(retiree.id)
	sim._log("%s has retired from the roster, and keeps house with %s." % [retiree.name, spouse.name])
	sim.offer_farewell(retiree, "retired", spouse.name)


## A death ends a romance; a party only marked dead may yet walk in, so the
## pair is kept. Either way a retired spouse comes back to the roster.
static func widowed(sim: Simulation, dead: Adventurer, certain: bool) -> void:
	var partner_id := sim.relations.romance_partner(dead.id)
	if partner_id.is_empty():
		return
	var pair := sim.relations.pair_of(dead.id, partner_id)
	if certain:
		pair["romance"] = ""
		pair["romance_since"] = 0
		pair["mode"] = ""
	var partner := sim.find_adventurer(partner_id)
	if partner != null and partner.retired and partner.alive and partner.place == Adventurer.Place.IN_TOWN:
		partner.retired = false
		partner.on_roster = true
		sim._ensure_relations(partner)
		sim.notices.append({"type": "rejoined", "id": partner.id, "name": partner.name, "lost": dead.name})
		sim._log("%s has come back to the roster." % partner.name)


## A romance with someone who has left the guild ends, once the week's
## departures have had their say (Simulation._departures).
static func clear_gone(sim: Simulation) -> void:
	var keys := sim.relations.pairs.keys()
	keys.sort()
	for key: Variant in keys:
		var pair: Dictionary = sim.relations.pairs[key]
		if str(pair.get("romance", "")).is_empty():
			continue
		var ids := str(key).split("|")
		for id: String in ids:
			var who := sim.find_adventurer(id)
			if who != null and who.place == Adventurer.Place.LEFT:
				pair["romance"] = ""
				pair["romance_since"] = 0
				pair["mode"] = ""
				break


## Who a is married to, a couple with or courting, when that person is the
## kind asked for, or null. romance "" means any.
static func partner_of(sim: Simulation, a: Adventurer, romance: String = "") -> Adventurer:
	var partner_id := sim.relations.romance_partner(a.id)
	if partner_id.is_empty():
		return null
	if not romance.is_empty() and str(sim.relations.pair_of(a.id, partner_id).get("romance", "")) != romance:
		return null
	return sim.find_adventurer(partner_id)


static func mode_of(sim: Simulation, a: Adventurer) -> String:
	var partner_id := sim.relations.romance_partner(a.id)
	if partner_id.is_empty():
		return ""
	return str(sim.relations.pair_of(a.id, partner_id).get("mode", ""))


static func feeling(a: Adventurer, other_id: String, field: String) -> int:
	return int((a.relations.get(other_id, {}) as Dictionary).get(field, 0))


## Moves one feeling outside the daily and quest caps: jealousy and a
## break-up are felt in full.
static func move(sim: Simulation, a: Adventurer, b: Adventurer, field: String, delta: int) -> void:
	var feelings: Variant = a.relations.get(b.id)
	if not feelings is Dictionary or delta == 0:
		return
	feelings[field] = clampi(int(feelings[field]) + delta, -100 if field == "liking" else 0, 100)
	sim.relations.touched[Relations.direction_key(a.id, b.id)] = true
