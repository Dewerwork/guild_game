class_name Gossip
extends RefCounted
## News passing from person to person at the hall's tables (design 1).
##
## A rumour is a belief about an event, held by someone who was not there: a
## row in Beliefs with how "gossip" and from whoever told them. Someone told
## of it also forms a heard memory (via "heard", part heard_of), and every
## reader of that memory reads the event as they believe it (believed()),
## never the true one. Second-hand is never read as first-hand.
##
## Once a day, for each pair at a table, each tells the other what they
## remember and the other does not know, the juiciest first, up to
## gossip.tells_per_day a person. A retelling may drift in its soft facts.
## It draws on a generator of its own, so with gossip off the hall is
## exactly what it was.

## The interaction a rumour becomes when it is the pair's exchange for the day.
const EXCHANGE := "gossip"
## Kinds of pair that count as friends: bad news about someone may still be
## said to their face by a friend.
const FRIENDS: Array[String] = ["friends", "close_friends"]
## Kinds of pair that make news about someone close to home for the listener.
const CLOSE: Array[String] = ["friends", "close_friends", "rivals", "mentor", "kin", "like_kin"]


# --- The event as someone believes it --------------------------------------------


## A copy of the event as this person believes it: their newest belief's
## changes laid over its facts, and its size from them if set. For someone
## with no belief about it, the event itself. "drifted" is true when their
## version has changes, whatever the truth is now.
static func believed(sim: Simulation, person_id: String, event: Dictionary) -> Dictionary:
	var row := sim.beliefs.latest(person_id, int(event["id"]))
	return as_told(event, row.get("changes", {}))


## A copy of the event with these changes laid over it.
static func as_told(event: Dictionary, changes: Dictionary) -> Dictionary:
	var out := event.duplicate(true)
	for fact: Variant in changes:
		if str(fact) == "size":
			out["size"] = int(changes[fact])
		else:
			(out["facts"] as Dictionary)[str(fact)] = changes[fact]
	out["drifted"] = not changes.is_empty()
	return out


## How much this person likes whoever the news is about (the most, if
## several), or null if it is about nobody else. A heard memory is measured
## by the type's witness_subject (EventLog.subjects_of), since someone not in
## the event plays no part to measure from.
static func closeness(sim: Simulation, person: Adventurer, event: Dictionary) -> Variant:
	if str(event["type"]) == "relation_changed":
		return null
	var best: Variant = null
	for other_id: String in EventLog.subjects_of(event):
		var other := sim.find_adventurer(other_id) if other_id != person.id else null
		if other == null:
			continue
		var feeling := sim.feeling_toward(person, other)
		if best == null or feeling > float(best):
			best = feeling
	return best


## Forms this person's heard memory of the event, from the type's heard_of
## appraisal over the event as they believe it. Returns the memory.
static func form_heard(sim: Simulation, person: Adventurer, event: Dictionary) -> Dictionary:
	var as_believed := believed(sim, person.id, event)
	return Memory.form(person, as_believed, EventLog.HEARD_PART, sim.calendar.day, sim.data.appraisal, sim.tuning,
		closeness(sim, person, as_believed))


static func is_heard(memory: Dictionary) -> bool:
	return str(memory.get("via", "")) == "heard"


# --- The telling step -------------------------------------------------------------


## A fresh record of the day's telling, kept by HallLife.run and passed to
## each pair: "tells": id -> rumours passed on today; "shared": pair key ->
## true once a pair has had the lift of sharing; "together" for
## Simulation._update_kind.
static func new_day(together: Dictionary) -> Dictionary:
	return {"tells": {}, "shared": {}, "together": together}


## What passes between a and b at a table, each telling the other, a first.
## Returns the rumour that would make the pair's exchange: the juiciest one
## passed, of juice gossip.exchange_juice_at or more, as
## {"event", "teller", "listener", "changes", "first_hand", "source", "valence", "juice"}; or {}.
static func at_table(sim: Simulation, a: Adventurer, b: Adventurer, rng: RandomNumberGenerator, today: Dictionary) -> Dictionary:
	var best: Dictionary = {}
	for sides: Array in [[a, b], [b, a]]:
		for told: Dictionary in _tell(sim, sides[0], sides[1], rng, today):
			if int(told["juice"]) >= sim.tuning.get_int("gossip.exchange_juice_at") \
					and (best.is_empty() or int(told["juice"]) > int(best["juice"])):
				best = told
	return best


## The teller passes on what they would to the listener, and returns what passed.
static func _tell(sim: Simulation, teller: Adventurer, listener: Adventurer, rng: RandomNumberGenerator,
		today: Dictionary) -> Array[Dictionary]:
	var passed: Array[Dictionary] = []
	var tells: Dictionary = today["tells"]
	var left := sim.tuning.get_int("gossip.tells_per_day") - int(tells.get(teller.id, 0))
	if left <= 0:
		return passed
	var ranked := tellable(sim, teller, listener, float(_liking(teller, listener.id)))
	for i: int in range(mini(left, ranked.size())):
		var memory: Dictionary = ranked[i]["memory"]
		if rng.randi_range(1, 100) > int(ranked[i]["score"]):
			continue
		var event := sim.events.find(int(memory["event"]))
		var changes := drift(sim, teller, memory, event, rng)
		if not sim.beliefs.tell(teller.id, listener.id, event, sim.calendar.day, changes, truth_of(event, changes)):
			continue
		tells[teller.id] = int(tells.get(teller.id, 0)) + 1
		hear(sim, teller, listener, event, today)
		passed.append({"event": int(event["id"]), "teller": teller.id, "listener": listener.id, "changes": changes,
			"first_hand": not is_heard(memory), "source": str(sim.beliefs.latest(teller.id, int(event["id"])).get("from", "")) if is_heard(memory) else "",
			"valence": int(memory["valence"]), "juice": EventLog.juice(str(event["type"]))})
	return passed


## What this teller could tell this listener, best first: their unfaded
## memories of tellable events the listener does not know, each as
## {"memory", "score"}. listener null is the clerk, who knows only what the
## teller has told them before. bond is how close the teller is to them.
static func tellable(sim: Simulation, teller: Adventurer, listener: Adventurer, bond: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var day := sim.calendar.day
	var told_clerk := sim.knowledge.told_by(teller.id) if listener == null else {}
	for i: int in range(teller.memories.size()):
		var memory: Dictionary = teller.memories[i]
		var event := sim.events.find(int(memory["event"]))
		var type := str(event.get("type", ""))
		if event.is_empty() or not EventLog.is_tellable(type) or Memory.is_faded(memory, day, sim.tuning):
			continue
		var event_id := int(event["id"])
		if listener != null and (sim.beliefs.knows(listener.id, event_id) or (event["people"] as Dictionary).has(listener.id)):
			continue
		if listener == null and (told_clerk.has(event_id) or _clerk_heard_from(sim, teller.id, event_id)):
			continue
		var score := score_of(sim, teller, memory, event, bond, listener)
		if score > 0:
			out.append({"memory": memory, "score": score, "at": i})
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		if int(x["score"]) != int(y["score"]):
			return int(x["score"]) > int(y["score"])
		return int(x["at"]) < int(y["at"]))
	return out


## Whether the clerk already has this rumour from this teller.
static func _clerk_heard_from(sim: Simulation, teller_id: String, event_id: int) -> bool:
	for row: Dictionary in sim.beliefs.about(event_id):
		if row["knower"] == EventLog.CLERK and row["from"] == teller_id:
			return true
	return false


## The chance in 100 this teller passes this on to this listener (design
## 1.4): a base, raised by their bond, the teller's sociability, the news's
## juice and size as they believe it, how fresh it is, and its being close to
## the listener's home; lowered by the teller's discipline. Bad news is never
## said to the face of the one it is about, unless they are friends.
static func score_of(sim: Simulation, teller: Adventurer, memory: Dictionary, event: Dictionary, bond: float,
		listener: Adventurer) -> int:
	var tuning := sim.tuning
	var type := str(event["type"])
	var changes: Dictionary = sim.beliefs.latest(teller.id, int(event["id"])).get("changes", {}) if is_heard(memory) else {}
	var size := int(changes.get("size", event["size"]))
	var subjects := EventLog.subjects_of(event)
	if listener != null and subjects.has(listener.id) and int(memory["valence"]) < 0 \
			and not FRIENDS.has(sim.relations.kind_of(teller.id, listener.id)):
		return 0
	var points := tuning.get_float("gossip.base_percent")
	points += clampf(bond, 0.0, 100.0) / 100.0 * tuning.get_float("gossip.score.bond")
	points += float(teller.temperament("sociability", tuning)) / 100.0 * tuning.get_float("gossip.score.sociable")
	points -= float(teller.temperament("discipline", tuning)) / 100.0 * tuning.get_float("gossip.score.discreet")
	points += float(EventLog.juice(type)) * tuning.get_float("gossip.score.juice_per_point")
	points += float(size) * tuning.get_float("gossip.score.size_per_point")
	if int(memory["strength"]) > 0:
		points += clampf(Memory.effective(memory, sim.calendar.day) / float(memory["strength"]), 0.0, 1.0) \
			* tuning.get_float("gossip.score.fresh")
	if listener != null and _close_to_home(sim, teller, listener, subjects):
		points += tuning.get_float("gossip.score.close_to_home")
	return clampi(roundi(points), 0, tuning.get_int("gossip.score.cap"))


## It is about someone both know, or about the listener's friend, rival,
## mentor, kin or partner.
static func _close_to_home(sim: Simulation, teller: Adventurer, listener: Adventurer, subjects: Array[String]) -> bool:
	for subject: String in subjects:
		if subject == teller.id or subject == listener.id:
			continue
		if _knows(sim, teller.id, subject) and _knows(sim, listener.id, subject):
			return true
		var pair := sim.relations.pair_of(listener.id, subject)
		if CLOSE.has(str(pair.get("kind", "none"))) or not str(pair.get("romance", "")).is_empty():
			return true
	return false


## Someone knows another when they have been on a job together or are
## anything to each other. Everyone on the roster has feelings toward
## everyone else, so that alone is not knowing them.
static func _knows(sim: Simulation, id: String, other_id: String) -> bool:
	if int(sim.quests_together.get(Chemistry.pair_key(id, other_id), 0)) > 0:
		return true
	var pair := sim.relations.pair_of(id, other_id)
	return str(pair.get("kind", "none")) != "none" or not str(pair.get("romance", "")).is_empty()


# --- How it changes in the telling ---------------------------------------------------


## The changes the listener receives (design 1.5). Someone who was there
## tells it as it was, so passes none. A retelling passes the teller's own
## version, and may drift: each kind is rolled once. Only soft facts move.
static func drift(sim: Simulation, teller: Adventurer, memory: Dictionary, event: Dictionary,
		rng: RandomNumberGenerator) -> Dictionary:
	if not is_heard(memory):
		return {}
	var tuning := sim.tuning
	var type := str(event["type"])
	var changes: Dictionary = (sim.beliefs.latest(teller.id, int(event["id"])).get("changes", {}) as Dictionary).duplicate(true)
	var told := as_told(event, changes)
	var facts: Dictionary = told["facts"]
	var undisciplined := teller.temperament("discipline", tuning) < tuning.get_int("temperament.undisciplined_at")
	# Exaggeration: the size up by one, and one fact on a scale a step up it.
	var exaggerate := tuning.get_int("gossip.exaggerate_percent")
	if undisciplined:
		exaggerate += tuning.get_int("gossip.exaggerate_undisciplined_percent")
	if rng.randi_range(1, 100) <= exaggerate:
		changes["size"] = mini(5, int(told["size"]) + 1)
		var can_rise: Array[String] = []
		var scales: Variant = EventLog.record(type).get("scales", {})
		if scales is Dictionary:
			for fact: Variant in scales:
				var steps := EventLog.scale_of(type, str(fact))
				var at := steps.find(str(facts.get(str(fact), "")))
				if at >= 0 and at < steps.size() - 1:
					can_rise.append(str(fact))
		if not can_rise.is_empty():
			var fact := can_rise[rng.randi_range(0, can_rise.size() - 1)]
			var steps := EventLog.scale_of(type, fact)
			changes[fact] = steps[steps.find(str(facts[fact])) + 1]
	# The wrong reason: another from the type's list.
	var reasons := EventLog.reasons_of(type)
	if not reasons.is_empty() and facts.has("reason") \
			and rng.randi_range(1, 100) <= tuning.get_int("gossip.wrong_reason_percent"):
		var others := reasons.filter(func(reason: Variant) -> bool: return str(reason) != str(facts["reason"]))
		if not others.is_empty():
			changes["reason"] = str(others[rng.randi_range(0, others.size() - 1)])
	# The wrong person: blame for a hurt or death on a job moves to another of
	# the party who came back. Never to someone who was not on the job.
	if (type == "hurt" or type == "died") and not str(event["quest"]).is_empty():
		var party: Array[String] = []
		for id: Variant in event["people"]:
			if str(event["people"][id]) == "saw" and str(id) != str(facts.get("blame", "")):
				party.append(str(id))
		if not party.is_empty():
			var target := party[rng.randi_range(0, party.size() - 1)]
			var percent := tuning.get_int("gossip.wrong_person_percent")
			var pair := sim.relations.pair_of(teller.id, target)
			if str(pair.get("kind", "")) == "grudge" and str(pair.get("who", "")) == teller.id:
				percent += tuning.get_int("gossip.wrong_person_grudge_percent")
			if rng.randi_range(1, 100) <= percent:
				changes["blame"] = target
	for fact: Variant in changes.keys():
		if not EventLog.is_soft(type, str(fact)):
			changes.erase(fact)
	return changes


# --- Hearing it -------------------------------------------------------------------


## The listener has just been told (design 1.6): the pair's lift for sharing,
## once a day; the heard memory; and how they feel about the people in it,
## by the rules written for onlookers only.
static func hear(sim: Simulation, teller: Adventurer, listener: Adventurer, event: Dictionary, today: Dictionary) -> void:
	var tuning := sim.tuning
	var shared: Dictionary = today["shared"]
	var key := Chemistry.pair_key(teller.id, listener.id)
	if not shared.has(key):
		shared[key] = true
		for sides: Array in [[teller, listener], [listener, teller]]:
			(sides[0] as Adventurer).shift({"morale": tuning.get_int("gossip.share_morale")})
			sim.relations.change(sides[0], sides[1], {"liking": tuning.get_int("gossip.share_liking")}, tuning)
	var as_believed := believed(sim, listener.id, event)
	Memory.form(listener, as_believed, EventLog.HEARD_PART, sim.calendar.day, sim.data.appraisal, tuning,
		closeness(sim, listener, as_believed))
	_feel(sim, listener, as_believed, today)


## The type's rules for onlookers (from saw or in_hall), with the listener as
## the onlooker, at gossip.feelings_percent, by the facts as they believe
## them. Rules for those who took part do not apply, nor rules for the whole
## hall, which moved everyone in town when it happened.
static func _feel(sim: Simulation, listener: Adventurer, event: Dictionary, today: Dictionary) -> void:
	var type := str(event["type"])
	var facts: Dictionary = event["facts"]
	var percent := sim.tuning.get_float("gossip.feelings_percent")
	var moved := {}
	for rule: Dictionary in sim.data.relations_rules:
		if str(rule.get("event", "")) != type or not EventLog.SEEN_PARTS.has(str(rule.get("from", ""))) \
				or str(rule.get("to", "")) == "hall":
			continue
		if rule.has("tier") and not (rule["tier"] as Array).has(str(facts.get("tier", ""))):
			continue
		var wanted: Variant = rule.get("fact", {})
		if wanted is Dictionary and (wanted as Dictionary).keys().any(func(key: Variant) -> bool:
				return facts.get(str(key)) != wanted[key]):
			continue
		var deltas := {}
		for field: String in ["liking", "trust", "respect"]:
			if rule.has(field):
				deltas[field] = roundi(float(rule[field]) * percent / 100.0)
		for id: Variant in event["people"]:
			var to := sim.find_adventurer(str(id))
			if str(event["people"][id]) != str(rule["to"]) or to == null or not to.alive or to == listener \
					or not listener.relations.has(to.id) or not sim._rule_fits(rule, listener, to):
				continue
			if not sim.relations.change(listener, to, deltas, sim.tuning).is_empty():
				moved[to.id] = to
	for id: Variant in moved:
		sim._update_kind(listener, moved[id], today.get("together"))


# --- Words and the clerk ----------------------------------------------------------


## The words a gossip exchange fills in: {rumour} as the teller says it, the
## version the listener was given, and {source}, whom the teller had it from.
## The rumour's words are kept on the exchange too ("rumour_words"), for the
## clerk's knowledge should they overhear it. {} for any other exchange.
static func exchange_values(sim: Simulation, exchange: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var rumour: Dictionary = exchange.get("rumour", {})
	if rumour.is_empty():
		return {}
	var teller := sim.find_adventurer(str(rumour["teller"]))
	var event := sim.events.find(int(rumour["event"]))
	if teller == null or event.is_empty():
		return {}
	var said := RumourWords.say(sim, teller, as_told(event, rumour["changes"]), int(rumour["valence"]),
		str(rumour["source"]), bool(rumour["first_hand"]), rng)
	var source := sim.find_adventurer(str(rumour["source"]))
	exchange["rumour_words"] = str(said.get("text", ""))
	return {"rumour": exchange["rumour_words"], "source": HallTalk.short_name(source.name) if source != null else ""}


## The clerk overheard a gossip exchange: they hold the rumour as the
## listener was given it, from the teller.
static func overheard(sim: Simulation, exchange: Dictionary, key: String) -> void:
	var rumour: Dictionary = exchange.get("rumour", {})
	if rumour.is_empty():
		return
	var event := sim.events.find(int(rumour["event"]))
	if event.is_empty():
		return
	clerk_believes(sim, str(rumour["teller"]), event, rumour["changes"])
	var words := str(exchange.get("rumour_words", ""))
	if not words.is_empty():
		sim.knowledge.add_rumour(sim.calendar.day, str(rumour["teller"]), key, -1, words,
			{"events": [int(event["id"])], "people": EventLog.subjects_of(event)})


## The clerk holds a rumour from this teller, in the version told: a belief
## row beside whatever is on file. Hearing it again from them adds nothing.
static func clerk_believes(sim: Simulation, teller_id: String, event: Dictionary, changes: Dictionary) -> void:
	sim.beliefs.add_once(EventLog.CLERK, event, "gossip", teller_id, sim.calendar.day, changes, truth_of(event, changes))


## The true values of the facts these changes name.
static func truth_of(event: Dictionary, changes: Dictionary) -> Dictionary:
	var truth := {}
	for fact: Variant in changes:
		truth[fact] = int(event["size"]) if str(fact) == "size" else (event["facts"] as Dictionary).get(str(fact), "")
	return truth


static func _liking(a: Adventurer, other_id: String) -> int:
	return int((a.relations.get(other_id, {}) as Dictionary).get("liking", 0))
