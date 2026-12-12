class_name Gossip
extends RefCounted
## News passing from person to person at the hall's tables (design 1), and
## from the town's pull request 5 wherever people meet. Everything a pair
## would reach takes a Person; what only an adventurer has is asked only of
## one.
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
## The event written when the clerk is caught out (check_caught).
const CAUGHT := "clerk_caught"
## Kinds of pair that count as friends: bad news about someone may still be
## said to their face by a friend.
const FRIENDS: Array[String] = ["friends", "close_friends"]
## Kinds of pair that make news about someone close to home for the listener.
const CLOSE: Array[String] = ["friends", "close_friends", "rivals", "mentor", "kin", "like_kin"]
## Kinds of tie to a townsperson that do the same (Townsfolk.TIE_KINDS).
const CLOSE_TIES: Array[String] = ["kin", "spouse", "sweetheart", "friend", "rival"]


# --- The event as someone believes it --------------------------------------------


## The event with this id: from the Journal, or an unreal one (something told
## that never happened, such as the clerk's invention). {} if there is none.
## Everything that reads a memory or a belief looks its event up here, since
## a heard memory may be of something that never happened.
static func event_of(sim: Simulation, event_id: int) -> Dictionary:
	return sim.beliefs.unreal_event(event_id) if Beliefs.is_unreal(event_id) else sim.events.find(event_id)


## A copy of the event as this person believes it: their newest belief's
## changes laid over its facts, and its size from them if set. For someone
## with no belief about it, the event itself, or, for someone who was there,
## the event as they now remember it (Misremember). "drifted" is true when
## their version has changes, whatever the truth is now.
static func believed(sim: Simulation, person_id: String, event: Dictionary) -> Dictionary:
	var row := sim.beliefs.latest(person_id, int(event["id"]))
	if row.is_empty() and Misremember.on(sim.tuning):
		return as_told(event, Misremember.changes(sim, People.find_rememberer(sim, person_id), event))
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
static func closeness(sim: Simulation, person: Person, event: Dictionary) -> Variant:
	if str(event["type"]) == "relation_changed":
		return null
	var best: Variant = null
	var staff_too := TownTalk.staff_on(sim.tuning)
	for other_id: String in EventLog.subjects_of(event):
		# People.find_rememberer, asking whether staff gossip once.
		var other := People.find(sim, other_id) if other_id != person.id else null
		if other == null or (other is Staff and not staff_too):
			continue
		var feeling := sim.feeling_toward(person, other)
		if best == null or feeling > float(best):
			best = feeling
	return best


## Forms this person's heard memory of the event, from the type's heard_of
## appraisal over the event as they believe it. Returns the memory.
static func form_heard(sim: Simulation, person: Person, event: Dictionary) -> Dictionary:
	var as_believed := believed(sim, person.id, event)
	return Memory.form(person, as_believed, EventLog.HEARD_PART, sim.calendar.day, sim.data.appraisal, sim.tuning,
		closeness(sim, person, as_believed))


static func is_heard(memory: Dictionary) -> bool:
	return str(memory.get("via", "")) == "heard"


# --- The telling step -------------------------------------------------------------


## A fresh record of the day's telling, made each morning before the hall
## (Simulation.telling) and passed to each pair: "tells": id -> rumours
## passed on today; "shared": pair key -> true once a pair has had the lift
## of sharing; "together" for Simulation._update_kind.
static func new_day(together: Dictionary) -> Dictionary:
	return {"tells": {}, "shared": {}, "together": together}


## What passes between a and b at a table in the hall (meet).
static func at_table(sim: Simulation, a: Adventurer, b: Adventurer, rng: RandomNumberGenerator, today: Dictionary) -> Dictionary:
	return meet(sim, a, b, rng, today)


## What passes between a and b when they meet, each telling the other, a
## first. Returns the rumour that would make the pair's exchange: the
## juiciest one passed, of juice gossip.exchange_juice_at or more, as
## {"event", "teller", "listener", "changes", "first_hand", "source", "valence", "juice"}; or {}.
static func meet(sim: Simulation, a: Person, b: Person, rng: RandomNumberGenerator, today: Dictionary) -> Dictionary:
	var best: Dictionary = {}
	for sides: Array in [[a, b], [b, a]]:
		for told: Dictionary in _tell(sim, sides[0], sides[1], rng, today):
			if int(told["juice"]) >= sim.tuning.get_int("gossip.exchange_juice_at") \
					and (best.is_empty() or int(told["juice"]) > int(best["juice"])):
				best = told
	return best


## The teller passes on what they would to the listener, and returns what passed.
static func _tell(sim: Simulation, teller: Person, listener: Person, rng: RandomNumberGenerator,
		today: Dictionary) -> Array[Dictionary]:
	var passed: Array[Dictionary] = []
	var left := tells_left(sim, teller, today)
	if left <= 0:
		return passed
	var ranked := _ranked(sim, teller, listener, null)
	for i: int in range(mini(left, ranked.size())):
		if rng.randi_range(1, 100) > int(ranked[i]["score"]):
			continue
		var told := _pass_on(sim, teller, listener, ranked[i]["memory"], rng, today)
		if not told.is_empty():
			passed.append(told)
	return passed


## The teller passes on the best they have for the listener, past the
## score, if they have a tell left today: something heard in town
## (town-build-brief 10.5). Returns what passed, as _tell does, or {}.
static func tell_one(sim: Simulation, teller: Person, listener: Person, rng: RandomNumberGenerator,
		today: Dictionary) -> Dictionary:
	if tells_left(sim, teller, today) <= 0:
		return {}
	var ranked := _ranked(sim, teller, listener, null)
	return _pass_on(sim, teller, listener, ranked[0]["memory"], rng, today) if not ranked.is_empty() else {}


## How many more rumours they may pass on today (gossip.tells_per_day).
static func tells_left(sim: Simulation, teller: Person, today: Dictionary) -> int:
	return sim.tuning.get_int("gossip.tells_per_day") - int((today["tells"] as Dictionary).get(teller.id, 0))


## One memory passed on: the teller's version, drifted; the listener's
## belief and what hearing it does; the day's count. Returns what passed,
## or {} if the listener would not take it.
static func _pass_on(sim: Simulation, teller: Person, listener: Person, memory: Dictionary, rng: RandomNumberGenerator,
		today: Dictionary) -> Dictionary:
	var tells: Dictionary = today["tells"]
	var event := event_of(sim, int(memory["event"]))
	var changes := drift(sim, teller, memory, event, rng)
	var lie := sim.beliefs.lied_to(listener.id, int(event["id"]))
	if not sim.beliefs.tell(teller.id, listener.id, event, sim.calendar.day, changes, truth_of(event, changes)):
		return {}
	tells[teller.id] = int(tells.get(teller.id, 0)) + 1
	var own := sim.beliefs.latest(teller.id, int(event["id"])) if is_heard(memory) else {}
	# Asked by the clerk to drop it, they pass it on once more, and say so.
	var urged := own.has("urged") and not own.has("urged_told")
	if urged:
		sim.beliefs.mark(teller.id, int(event["id"]), "urged_told", sim.calendar.day)
	hear(sim, teller, listener, event, today, rng)
	if not lie.is_empty():
		lie_undone(sim, listener, event, lie["changes"], changes, rng)
	return {"event": int(event["id"]), "teller": teller.id, "listener": listener.id, "changes": changes,
		"first_hand": not is_heard(memory), "source": str(own.get("from", "")), "urged": urged,
		"valence": int(memory["valence"]), "juice": EventLog.juice(str(event["type"]))}


## How close the teller is to the listener: their liking, where they have
## feelings for them; otherwise a stranger's (town-build-brief 10.3), as
## their feelings would start (Chemistry.starting_feeling). On the roster
## everyone has feelings for everyone, so in the hall it is always liking.
static func bond(sim: Simulation, teller: Person, listener: Person) -> float:
	if teller.relations.has(listener.id):
		return float(_liking(teller, listener.id))
	return float(roundi(Chemistry.starting_feeling(teller, listener, sim.tuning)
		* sim.tuning.get_float("relations.liking_per_chemistry")))


## What this teller could tell this listener, best first: their news
## (news_of) that the listener does not know, each as
## {"memory", "score"}. listener null is the clerk, who knows only what the
## teller has told them before. bond is how close the teller is to them.
## Someone in a true event knows it; someone named in one that never
## happened does not, until it is said to them. Nothing the clerk has
## quashed (Quash) is passed on, and nothing the clerk asked them to drop is
## told back to the clerk. News of something the clerk did is said to the
## clerk's face only by someone who trusts the clerk at least
## reputation.say_trust_at, or who is undisciplined.
static func tellable(sim: Simulation, teller: Person, listener: Person, bond: float) -> Array[Dictionary]:
	return _ranked(sim, teller, listener, bond)


## Whether the teller has anything they would tell the listener, past the
## score or not (tellable).
static func has_news_for(sim: Simulation, teller: Person, listener: Person) -> bool:
	return not _ranked(sim, teller, listener, null).is_empty()


## tellable, with the bond (null: bond()) and the teller's part of the score
## worked out only once something is left to weigh: most meetings are of
## people who know all the other has to say.
static func _ranked(sim: Simulation, teller: Person, listener: Person, bond_with: Variant) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var all_news := news_of(sim, teller)
	if all_news.is_empty():
		return out
	var told_clerk := sim.knowledge.told_by(teller.id) if listener == null else {}
	var to_the_face := listener == null and (teller.trust >= sim.tuning.get_int("reputation.say_trust_at")
		or teller.temperament("discipline", sim.tuning) < sim.tuning.get_int("temperament.undisciplined_at"))
	var known := sim.beliefs.known_by(listener.id) if listener != null else Beliefs.NOTHING
	var listener_id := listener.id if listener != null else ""
	var terms: Dictionary = {}
	for news: Dictionary in all_news:
		var event_id: int = news["id"]
		# Nobody is told what they already believe: most of it, at a meeting.
		# Only a lie the clerk told them (false) is told again, by someone
		# who was there (KinVisits).
		var held: Variant = known.get(event_id)
		if held != null and (held or is_heard(news["memory"])):
			continue
		var memory: Dictionary = news["memory"]
		var event: Dictionary = news["event"]
		# Nor what they were in or saw.
		if listener != null and ((not Beliefs.is_unreal(event_id) \
				and ((event["people"] as Dictionary).has(listener_id) or (event["witnesses"] as Array).has(listener_id)))):
			continue
		if listener == null and (told_clerk.has(event_id) or clerk_heard_from(sim, teller.id, event_id)
				or (not to_the_face and (event["people"] as Dictionary).has(EventLog.CLERK))):
			continue
		if is_heard(memory) and (sim.beliefs.is_quashed(teller.id, event_id)
				or (listener == null and sim.beliefs.latest(teller.id, event_id).has("urged"))):
			continue
		if terms.is_empty():
			terms = _teller_terms(sim, teller, float(bond_with) if bond_with != null else bond(sim, teller, listener))
		var score := _score(sim, teller, news, terms, listener)
		if score > 0:
			out.append({"memory": memory, "score": score, "at": int(news["at"])})
	if out.size() > 1:
		out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
			if int(x["score"]) != int(y["score"]):
				return int(x["score"]) > int(y["score"])
			return int(x["at"]) < int(y["at"]))
	return out


## What the teller has to pass on today: their memories still strong
## enough to tell (told_below), of events there to tell that are told
## (EventLog.is_tellable), oldest first, each as {"at": its place among
## their memories, "id": the event's, "memory", "event", "fades": the first
## day it is too weak to tell, or Memory.NEVER}; _score adds the parts of the score
## that are the news's alone as it first asks them. Every meeting asks this of everyone in it,
## so it is kept on them (Person.unfaded) from day to day: a memory fades
## steadily, and nothing makes one stronger again, so each is looked at
## once, and dropped on the day it is too weak to tell.
static func news_of(sim: Simulation, teller: Person) -> Array[Dictionary]:
	var day := sim.calendar.day
	var count := teller.memories.size()
	if teller.unfaded_day == day and teller.unfaded_seen == count:
		return teller.unfaded
	if day < teller.unfaded_day or teller.unfaded_seen > count:
		forget_news(teller)
	if teller.unfaded_day != day:
		var still: Array[Dictionary] = []
		for news: Dictionary in teller.unfaded:
			if int(news["fades"]) > day:
				still.append(news)
		teller.unfaded = still
	for i: int in range(teller.unfaded_seen, count):
		var memory: Dictionary = teller.memories[i]
		if Memory.is_faded(memory, day, sim.tuning):
			continue
		var event := event_of(sim, int(memory["event"]))
		if event.is_empty() or not EventLog.is_tellable(str(event["type"])):
			continue
		var below := told_below(sim.tuning, memory, event)
		if Memory.effective(memory, day) >= below:
			teller.unfaded.append({"at": i, "id": int(event["id"]), "memory": memory, "event": event,
				"fades": Memory.fades_on(memory, day, below)})
	teller.unfaded_seen = count
	teller.unfaded_day = day
	return teller.unfaded


## Their news is looked at afresh when next asked (news_of): a memory of
## theirs has changed where it stands (Quash lets one go).
static func forget_news(teller: Person) -> void:
	teller.unfaded = []
	teller.unfaded_seen = 0
	teller.unfaded_day = -1


## How strongly a memory must sit with someone for them to pass it on:
## memory.faded_below, or for small news, of an event of juice under
## gossip.small_news.juice_below, gossip.small_news.told_at, and
## gossip.small_news.bad_told_at if they took it badly, if those are more.
## Small news is passed on while it is fresh, small misfortunes only while
## very fresh, and big news while it is remembered at all.
static func told_below(tuning: Tuning, memory: Dictionary, event: Dictionary) -> float:
	var below := tuning.get_float("memory.faded_below")
	if EventLog.juice(str(event["type"])) < tuning.get_int("gossip.small_news.juice_below"):
		below = maxf(below, tuning.get_float("gossip.small_news.bad_told_at" if int(memory["valence"]) < 0
			else "gossip.small_news.told_at"))
	return below


## Whether the clerk already has this rumour from this teller.
static func clerk_heard_from(sim: Simulation, teller_id: String, event_id: int) -> bool:
	for row: Dictionary in sim.beliefs.about(event_id):
		if row["knower"] == EventLog.CLERK and row["from"] == teller_id:
			return true
	return false


## The chance in 100 this teller passes this on to this listener (design
## 1.4): a base, raised by their bond, the teller's sociability, the news's
## juice and size as they believe it, how fresh it is, and its being close to
## the listener's home; lowered by the teller's discipline. Bad news is never
## said to the face of the one it is about, unless they are friends. Asked by
## the clerk to drop it, they are all the keener to say it, once.
static func score_of(sim: Simulation, teller: Person, memory: Dictionary, event: Dictionary, bond: float,
		listener: Person) -> int:
	return _score(sim, teller, {"memory": memory, "event": event}, _teller_terms(sim, teller, bond), listener)


## The parts of the score that are the teller's and the bond's, the same for
## everything they might say to this listener; and, filled in as asked,
## whether each subject is close to the listener's home.
static func _teller_terms(sim: Simulation, teller: Person, bond: float) -> Dictionary:
	var tuning := sim.tuning
	return {
		"bond": clampf(bond, 0.0, 100.0) / 100.0 * tuning.get_float("gossip.score.bond"),
		"sociable": float(teller.temperament("sociability", tuning)) / 100.0 * tuning.get_float("gossip.score.sociable"),
		"discreet": float(teller.temperament("discipline", tuning)) / 100.0 * tuning.get_float("gossip.score.discreet"),
		"close": {},
	}


## score_of for one piece of news (news_of), with the teller's terms. The
## points are added in the order score_of has always added them. The parts
## that are the news's alone are kept on it for the next listener.
static func _score(sim: Simulation, teller: Person, news: Dictionary, terms: Dictionary, listener: Person) -> int:
	var tuning := sim.tuning
	var memory: Dictionary = news["memory"]
	var event: Dictionary = news["event"]
	_news_terms(sim, news)
	var own: Dictionary = sim.beliefs.latest(teller.id, int(event["id"])) if is_heard(memory) else {}
	var changes: Dictionary = own.get("changes", {})
	var size := int(changes.get("size", event["size"]))
	var subjects: Array[String] = news["subjects"]
	if listener != null and subjects.has(listener.id) and int(memory["valence"]) < 0 \
			and not FRIENDS.has(sim.relations.kind_of(teller.id, listener.id)):
		return 0
	if own.has("urged") and not own.has("urged_told"):
		return tuning.get_int("gossip.score.cap")
	var points := tuning.get_float("gossip.base_percent")
	points += float(terms["bond"])
	points += float(terms["sociable"])
	points -= float(terms["discreet"])
	points += float(news["juice"])
	points += float(size) * tuning.get_float("gossip.score.size_per_point")
	points += float(news["fresh"])
	var cap := tuning.get_int("gossip.score.cap")
	var close := tuning.get_float("gossip.score.close_to_home")
	# Already at the cap, being close to home can raise it no further.
	if listener != null and not (close >= 0.0 and roundi(points) >= cap) \
			and _close_to_home(sim, teller, listener, subjects, terms["close"]):
		points += close
	return clampi(roundi(points), 0, cap)


## The news's own parts of the score, put on it as first asked: whom it is
## about (EventLog.subjects_of) and its juice, and how fresh the memory is,
## for the day it was asked.
static func _news_terms(sim: Simulation, news: Dictionary) -> void:
	var tuning := sim.tuning
	var memory: Dictionary = news["memory"]
	if not news.has("subjects"):
		var event: Dictionary = news["event"]
		news["subjects"] = EventLog.subjects_of(event)
		news["juice"] = float(EventLog.juice(str(event["type"]))) * tuning.get_float("gossip.score.juice_per_point")
	if int(news.get("fresh_on", -1)) == sim.calendar.day:
		return
	var fresh := 0.0
	if int(memory["strength"]) > 0:
		fresh = clampf(Memory.effective(memory, sim.calendar.day) / float(memory["strength"]), 0.0, 1.0) \
			* tuning.get_float("gossip.score.fresh")
	news["fresh"] = fresh
	news["fresh_on"] = sim.calendar.day


## It is about someone both know, or about the listener's friend, rival,
## mentor, kin or partner: by their pair, or by a tie of those kinds
## (CLOSE_TIES) with a townsperson.
## known, if given, keeps each subject's answer for this teller and listener.
static func _close_to_home(sim: Simulation, teller: Person, listener: Person, subjects: Array[String],
		known: Variant = null) -> bool:
	var asked: Dictionary = known if known is Dictionary else {}
	for subject: String in subjects:
		if not asked.has(subject):
			asked[subject] = _close_subject(sim, teller, listener, subject)
		if asked[subject]:
			return true
	return false


## One subject, for _close_to_home. The listener's pair and tie with them
## are looked up once, and serve both their closeness and whether the
## listener knows them (_knows); the teller is asked only if they do.
static func _close_subject(sim: Simulation, teller: Person, listener: Person, subject: String) -> bool:
	if subject == teller.id or subject == listener.id:
		return false
	var pair := sim.relations.pair_of(listener.id, subject)
	var kind := str(pair.get("kind", "none"))
	var romance := not str(pair.get("romance", "")).is_empty()
	if CLOSE.has(kind) or romance:
		return true
	var tie := tie_kind(sim, listener.id, subject)
	if CLOSE_TIES.has(tie):
		return true
	var listener_knows := kind != "none" or int(sim.quests_together.get(Chemistry.pair_key(listener.id, subject), 0)) > 0 \
		or ((sim.town.has(listener.id) or sim.town.has(subject)) and (not tie.is_empty() or _kin(sim, listener.id, subject)))
	return listener_knows and _knows(sim, teller.id, subject)


## Someone knows another when they have been on a job together or are
## anything to each other. Everyone on the roster has feelings toward
## everyone else, so that alone is not knowing them. A townsperson knows
## those they are tied to, either way, and their kin (town-build-brief 10.3).
static func _knows(sim: Simulation, id: String, other_id: String) -> bool:
	if int(sim.quests_together.get(Chemistry.pair_key(id, other_id), 0)) > 0:
		return true
	var pair := sim.relations.pair_of(id, other_id)
	if str(pair.get("kind", "none")) != "none" or not str(pair.get("romance", "")).is_empty():
		return true
	if not sim.town.has(id) and not sim.town.has(other_id):
		return false
	return not tie_kind(sim, id, other_id).is_empty() or _kin(sim, id, other_id)


static func _kin(sim: Simulation, id: String, other_id: String) -> bool:
	var a := People.find(sim, id)
	var b := People.find(sim, other_id)
	return a != null and b != null and Relations.is_kin(a, b)


## The kind of tie between two people, either way (Townsfolk.TIE_KINDS), or
## "" for none. Ties are a townsperson's, so at least one must be.
static func tie_kind(sim: Simulation, id: String, other_id: String) -> String:
	for ends: Array in [[id, other_id], [other_id, id]]:
		var person: Townsperson = sim.town.get(ends[0])
		if person == null:
			continue
		for tie: Dictionary in person.ties:
			if str(tie.get("to", "")) == ends[1]:
				return str(tie.get("kind", ""))
	return ""


# --- How it changes in the telling ---------------------------------------------------


## The changes the listener receives (design 1.5). Someone who was there
## tells it as they remember it (Misremember: as it was, unless it has
## drifted with them), and passes that. A retelling passes the teller's own
## version, and may drift: each kind is rolled once. Only soft facts move.
static func drift(sim: Simulation, teller: Person, memory: Dictionary, event: Dictionary,
		rng: RandomNumberGenerator) -> Dictionary:
	if not is_heard(memory):
		return Misremember.changes(sim, teller, event)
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
## by the rules written for onlookers only. Then whether they catch the
## clerk out (check_caught), and, if it is news of that, what it costs.
static func hear(sim: Simulation, teller: Person, listener: Person, event: Dictionary, today: Dictionary,
		rng: RandomNumberGenerator = null) -> void:
	var tuning := sim.tuning
	var shared: Dictionary = today["shared"]
	var key := Chemistry.pair_key(teller.id, listener.id)
	if not shared.has(key):
		shared[key] = true
		for sides: Array in [[teller, listener], [listener, teller]]:
			(sides[0] as Person).shift({"morale": tuning.get_int("gossip.share_morale")})
			sim.relations.change(sides[0], sides[1], {"liking": tuning.get_int("gossip.share_liking")}, tuning)
	_take_in(sim, listener, event, today)
	var row := sim.beliefs.latest(listener.id, int(event["id"]))
	check_caught(sim, listener, event, row.get("changes", {}),
		sim.beliefs.chain(listener.id, int(event["id"]), sim.tuning.get_int("gossip.trace_links")), rng)
	if str(event["type"]) == CAUGHT:
		caught_costs(sim, listener, event, rng)


## The heard memory, and how they feel about the people in it.
static func _take_in(sim: Simulation, listener: Person, event: Dictionary, today: Dictionary) -> void:
	var as_believed := believed(sim, listener.id, event)
	var memory := Memory.form(listener, as_believed, EventLog.HEARD_PART, sim.calendar.day, sim.data.appraisal, sim.tuning,
		closeness(sim, listener, as_believed))
	feel(sim, listener, as_believed, today, memory)


## The type's rules for onlookers (from saw or in_hall), with the listener as
## the onlooker, at gossip.feelings_percent, by the facts as they believe
## them. Rules for those who took part do not apply, nor rules for the whole
## hall, which moved everyone in town when it happened. What moved is kept on
## their heard memory ("felt"), so disbelieving it undoes it (unfeel). What
## a pair are to each other is worked out again only between adventurers
## (Relations.update_kind).
static func feel(sim: Simulation, listener: Person, event: Dictionary, today: Dictionary, memory: Dictionary) -> void:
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
			if str(event["people"][id]) != str(rule["to"]):
				continue
			var to := People.find_rememberer(sim, str(id))
			if to == null or not to.alive or to == listener \
					or not listener.relations.has(to.id) or not sim._rule_fits(rule, listener, to):
				continue
			var applied := sim.relations.change(listener, to, deltas, sim.tuning)
			if applied.is_empty():
				continue
			moved[to.id] = to
			var felt: Dictionary = memory.get("felt", {})
			var sums: Dictionary = felt.get(to.id, {})
			for field: String in applied:
				sums[field] = int(sums.get(field, 0)) + int(applied[field])
			felt[to.id] = sums
			memory["felt"] = felt
	if not listener is Adventurer:
		return
	for id: Variant in moved:
		if moved[id] is Adventurer:
			sim._update_kind(listener as Adventurer, moved[id] as Adventurer, today.get("together"))


## Takes back what news moved in how they feel about its people (feel), once
## they no longer believe it.
static func unfeel(sim: Simulation, listener: Person, memory: Dictionary) -> void:
	var felt: Variant = memory.get("felt")
	if not felt is Dictionary:
		return
	for id: Variant in felt:
		var to := People.find_rememberer(sim, str(id))
		if to == null or not listener.relations.has(to.id):
			continue
		var back := {}
		for field: Variant in felt[id]:
			back[field] = -int(felt[id][field])
		sim.relations.change(listener, to, back, sim.tuning)
		if listener is Adventurer and to is Adventurer:
			sim._update_kind(listener as Adventurer, to as Adventurer)
	memory.erase("felt")


# --- Words and the clerk ----------------------------------------------------------


## The words a gossip exchange fills in: {rumour} as the teller says it, the
## version the listener was given, and {source}, whom the teller had it from.
## The rumour's words are kept on the exchange too ("rumour_words"), for the
## clerk's knowledge should they overhear it. {} for any other exchange.
static func exchange_values(sim: Simulation, exchange: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var rumour: Dictionary = exchange.get("rumour", {})
	if rumour.is_empty():
		return {}
	var teller := People.find_rememberer(sim, str(rumour["teller"]))
	var event := event_of(sim, int(rumour["event"]))
	if teller == null or event.is_empty():
		return {}
	var said := RumourWords.say(sim, teller, as_told(event, rumour["changes"]), int(rumour["valence"]),
		str(rumour["source"]), bool(rumour["first_hand"]), rng, bool(rumour.get("urged", false)))
	exchange["rumour_words"] = str(said.get("text", ""))
	return {"rumour": exchange["rumour_words"], "source": RumourWords.source_name(sim, str(rumour["source"]), teller)}


## The clerk overheard a gossip exchange: they hold the rumour as the
## listener was given it, from the teller.
static func overheard(sim: Simulation, exchange: Dictionary, key: String) -> void:
	var rumour: Dictionary = exchange.get("rumour", {})
	if rumour.is_empty():
		return
	var event := event_of(sim, int(rumour["event"]))
	if event.is_empty():
		return
	clerk_believes(sim, str(rumour["teller"]), event, rumour["changes"])
	var words := str(exchange.get("rumour_words", ""))
	if not words.is_empty():
		sim.knowledge.add_rumour(sim.calendar.day, str(rumour["teller"]), key, -1, words,
			{"events": [int(event["id"])], "people": EventLog.subjects_of(event)})


## The clerk holds a rumour from this teller, in the version told: a belief
## row beside whatever is on file. Hearing it again from them adds nothing.
## A sighting on the road goes on the clerk's map (MapNotes.heard_in_talk).
static func clerk_believes(sim: Simulation, teller_id: String, event: Dictionary, changes: Dictionary) -> void:
	sim.beliefs.add_once(EventLog.CLERK, event, "gossip", teller_id, sim.calendar.day, changes, truth_of(event, changes))
	MapNotes.heard_in_talk(sim, teller_id, event)


## The true values of the facts these changes name.
static func truth_of(event: Dictionary, changes: Dictionary) -> Dictionary:
	var truth := {}
	for fact: Variant in changes:
		truth[fact] = int(event["size"]) if str(fact) == "size" else (event["facts"] as Dictionary).get(str(fact), "")
	return truth


static func _liking(a: Person, other_id: String) -> int:
	return int((a.relations.get(other_id, {}) as Dictionary).get("liking", 0))


# --- The clerk's part (design 2) ---------------------------------------------------


## The changes in the clerk's version of an event: none when the clerk has
## it on file or made it up; otherwise the version the clerk was told, the
## newest.
static func clerk_changes(sim: Simulation, event: Dictionary) -> Dictionary:
	var event_id := int(event["id"])
	if Beliefs.is_unreal(event_id) or sim.knowledge.knows_on_file(event_id):
		return {}
	return (sim.beliefs.latest(EventLog.CLERK, event_id).get("changes", {}) as Dictionary).duplicate(true)


## The clerk tells the listener of an event in the clerk's version: their
## belief, from the clerk, their heard memory, and how they feel about the
## people in it. Someone who was there is told nothing new, and catches the
## clerk out if the clerk's version is not what happened. Returns the
## clerk_caught event's id if they caught the clerk out, or 0.
static func told_by_clerk(sim: Simulation, listener: Person, event: Dictionary, rng: RandomNumberGenerator) -> int:
	var changes := clerk_changes(sim, event)
	var chain: Array[String] = [EventLog.CLERK]
	if not Beliefs.is_unreal(int(event["id"])) and (event["people"] as Dictionary).has(listener.id):
		return check_caught(sim, listener, event, changes, chain, rng)
	sim.beliefs.tell(EventLog.CLERK, listener.id, event, sim.calendar.day, changes, truth_of(event, changes))
	_take_in(sim, listener, event, {})
	return check_caught(sim, listener, event, changes, chain, rng)


## The clerk tells the listener of an event face to face, in a version of
## the clerk's choosing (KinVisits): their belief, from the clerk, come by
## how ("told", or "lie" for a version the clerk knew to be otherwise), and
## their heard memory. Someone who was there is told nothing new. Returns
## whether they were told.
static func told_at_desk(sim: Simulation, listener: Person, event: Dictionary, changes: Dictionary, how: String) -> bool:
	if (event["people"] as Dictionary).has(listener.id):
		return false
	sim.beliefs.add(listener.id, event, how, EventLog.CLERK, sim.calendar.day, changes, truth_of(event, changes))
	_take_in(sim, listener, event, {})
	return true


## Someone the clerk lied to (Beliefs.lied_to) who hears it as it was, in a
## fact the lie changed, catches the clerk out (write_caught): told it in
## town by someone who was there (_pass_on), or holding it already when the
## lie was told (KinVisits). lie and heard are the changes in each version.
## Returns the clerk_caught event's id, or 0.
static func lie_undone(sim: Simulation, listener: Person, event: Dictionary, lie: Dictionary, heard: Dictionary,
		rng: RandomNumberGenerator) -> int:
	var truth := truth_of(event, lie)
	for fact: Variant in lie:
		if lie[fact] != truth[fact] and heard.get(fact, truth[fact]) == truth[fact]:
			return write_caught(sim, listener, event, rng)
	return 0


## Whether news reaching the listener catches the clerk out (design 2.5):
## the chain of tellers (Beliefs.chain) leads back to the clerk within
## gossip.trace_links, everyone before the clerk in it still on the roster,
## on the staff or alive in town (a chain may pass through townspeople,
## town-build-brief 10.3); and the listener knows better (knows_better).
## Then write_caught. Returns the clerk_caught event's id, or 0.
static func check_caught(sim: Simulation, listener: Person, event: Dictionary, changes: Dictionary,
		chain: Array[String], rng: RandomNumberGenerator) -> int:
	var at := chain.find(EventLog.CLERK)
	if at < 0 or at + 1 > sim.tuning.get_int("gossip.trace_links"):
		return 0
	for i: int in range(at):
		var teller := People.find(sim, chain[i])
		if teller == null or (teller is Adventurer and not (teller as Adventurer).on_roster) \
				or (teller is Townsperson and not teller.alive):
			return 0
	if not knows_better(sim, listener.id, event, changes):
		return 0
	return write_caught(sim, listener, event, rng)


## The listener has caught the clerk out over this news: once per rumour and
## catcher, writes clerk_caught, counts a mark against the clerk, and charges
## its costs to the catcher and to whom it was about. Returns the
## clerk_caught event's id, or 0.
static func write_caught(sim: Simulation, listener: Person, event: Dictionary, rng: RandomNumberGenerator) -> int:
	var event_id := int(event["id"])
	for caught: Dictionary in sim.events.with(listener.id, CAUGHT):
		if int((caught["facts"] as Dictionary).get("rumour", 0)) == event_id:
			return 0
	var about := about_of(event)
	var people := {listener.id: "caught_them", EventLog.CLERK: "caught"}
	if not about.is_empty() and People.find_rememberer(sim, about) != null:
		people[about] = "about"
	var kind := kind_of(sim, event)
	var caught_id := sim._write_event(CAUGHT, 3, people, {"kind": kind, "rumour": event_id, "about": about})
	sim.marks_against += 1
	var caught := sim.events.find(caught_id)
	for id: Variant in people:
		var person := People.find_rememberer(sim, str(id))
		if person != null and person.alive:
			caught_costs(sim, person, caught, rng)
	return caught_id


## Whether this person knows better than this version of the event: they
## were at the true event, and this is neither how it went nor how they
## remember it (Misremember); or it never
## happened, and it names them, or stands in for something they were at, or
## is about a job they were on.
static func knows_better(sim: Simulation, person_id: String, event: Dictionary, changes: Dictionary) -> bool:
	var people: Dictionary = event["people"]
	if not Beliefs.is_unreal(int(event["id"])):
		return people.has(person_id) and not changes.is_empty() \
			and changes != Misremember.changes(sim, People.find_rememberer(sim, person_id), event)
	if people.has(person_id):
		return true
	var truth := sim.events.find(int(event.get("stands_for", 0)))
	if not truth.is_empty() and (truth["people"] as Dictionary).has(person_id):
		return true
	var quest := str(event["quest"])
	return not quest.is_empty() and sim.events.with(person_id, "sent_out").any(func(sent: Dictionary) -> bool:
		return str(sent["quest"]) == quest)


## Whom the news is about: for something the clerk made up, whom it was
## made up about; otherwise the first it is about (EventLog.subjects_of), or "".
static func about_of(event: Dictionary) -> String:
	if event.has("invention"):
		return str(event["about"])
	var subjects := EventLog.subjects_of(event)
	return subjects[0] if not subjects.is_empty() else ""


## "favourable" or "unkind", as the news is to whom it is about: an
## invention's own kind, or how its part feels to them before any temper.
static func kind_of(sim: Simulation, event: Dictionary) -> String:
	if event.has("invention"):
		return str(Inventions.find(sim.data, str(event["invention"])).get("kind", "unkind"))
	var about := about_of(event)
	if about.is_empty():
		return "unkind"
	var part := str((event["people"] as Dictionary).get(about, ""))
	return "favourable" if Memory.base_valence(sim.data.appraisal, event, part) > 0 else "unkind"


## What learning the clerk was caught costs this person (design 2.5), from
## gossip.caught: for whom it was about, trust, liking and loyalty if it was
## unkind, or morale up if it favoured them; for anyone else, trust, and if
## it was favourable, a chance of morale up. Trust and liking come back a
## point a week (Person.owed_back).
static func caught_costs(sim: Simulation, person: Person, caught: Dictionary, rng: RandomNumberGenerator) -> void:
	var tuning := sim.tuning
	var favourable := str((caught["facts"] as Dictionary).get("kind", "")) == "favourable"
	var changes := {}
	if str((caught["people"] as Dictionary).get(person.id, "")) == "about":
		if favourable:
			changes["morale"] = tuning.get_int("gossip.caught.subject_favour_morale")
		else:
			changes = {"trust": tuning.get_int("gossip.caught.subject_trust"),
				"liking": tuning.get_int("gossip.caught.subject_liking"),
				"loyalty": tuning.get_int("gossip.caught.subject_loyalty")}
	else:
		changes["trust"] = tuning.get_int("gossip.caught.others_trust")
		if favourable and rng != null and rng.randi_range(1, 100) <= tuning.get_int("gossip.caught.others_favour_percent"):
			changes["morale"] = tuning.get_int("gossip.caught.others_favour_morale")
	var moved := person.shift(changes)
	for spirit: String in ["trust", "liking"]:
		if int(moved[spirit]) < 0:
			person.owed_back[spirit] = int(person.owed_back.get(spirit, 0)) - int(moved[spirit])


## Once a week: a point of each fading loss comes back (gossip.caught.return_per_week).
static func repay_week(sim: Simulation) -> void:
	var step := sim.tuning.get_int("gossip.caught.return_per_week")
	for person: Person in People.everyone(sim):
		for spirit: Variant in person.owed_back.keys():
			var back := mini(step, int(person.owed_back[spirit]))
			person.shift({str(spirit): back})
			person.owed_back[spirit] = int(person.owed_back[spirit]) - back
			if int(person.owed_back[spirit]) <= 0:
				person.owed_back.erase(spirit)
