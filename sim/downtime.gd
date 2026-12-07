class_name Downtime
extends RefCounted
## Downtime (town design 3, town-build-brief section 9): with town.downtime,
## someone in town may go out into Thornwick for the day, and every evening
## those here stay in or go out. What they do there (Activities) has small
## effects as state, and now and then an outcome worth telling.
##
## "Out", never "town": is_in_town() already means here rather than away.
## Every draw is on a generator of its own, keyed so it moves nothing else:
## "%d|out:%s:%d" (person, day) for going out by day, "%d|evening:%d" (day)
## for the evening.

## The room of someone out in Thornwick for the day.
const OUT := "out"


static func on(tuning: Tuning) -> bool:
	return bool(tuning.value("town.downtime"))


## Where someone spends the day, given the room Rooms.choose gave them: that
## room, or out in Thornwick. Going out is a second roll, so with downtime off
## nobody's room moves, and with it on everyone who stays in has the room the
## first roll gave them (town design 3.1).
static func room(sim: Simulation, adventurer: Adventurer, chosen: String) -> String:
	return OUT if goes_out(sim, adventurer) else chosen


## Whether they go out for the day, on their own generator: town.out_percent
## in 100, more with a full purse or low morale. Never anyone who cannot sit
## in the hall (badly hurt, or resting on orders), nor anyone in the tutorial
## week, whose lessons name the people to find there.
static func goes_out(sim: Simulation, adventurer: Adventurer) -> bool:
	if not on(sim.tuning) or not adventurer.can_sit() or Onboarding.keeps_in(sim.onboarding):
		return false
	var tuning := sim.tuning
	var chance := tuning.get_int("town.out_percent")
	if adventurer.coin >= tuning.get_int("town.full_purse"):
		chance += tuning.get_int("town.out_full_purse")
	if adventurer.morale < tuning.get_int("morale.low_at"):
		chance += tuning.get_int("town.out_low_morale")
	var roll := RandomNumberGenerator.new()
	roll.seed = ("%d|out:%s:%d" % [sim.rng_seed, adventurer.id, sim.calendar.day]).hash()
	return roll.randi_range(1, 100) <= chance


## Whether they are out in Thornwick now, and so cannot be talked to until an
## order or a visit to the desk brings them back.
static func is_out(adventurer: Adventurer) -> bool:
	return adventurer.room_today == OUT


## Why talk() refuses someone: out for the day, or not in town at all.
static func cannot_talk(adventurer: Adventurer) -> String:
	if adventurer != null and is_out(adventurer):
		return "%s has gone out for the day." % adventurer.name
	return "Only someone in the hall can talk."


## The fit tended kit adds to a job (town-build-brief 9.4): for each member
## who mended their gear within town.tended_days of the job's start,
## fit.per_tended_member, half what a drill is worth. As Drills.map_fit,
## which reads map_drilled_day the same way.
static func tended_fit(members: Array[Adventurer], day: int, tuning: Tuning) -> float:
	var tended := 0
	for adventurer: Adventurer in members:
		if adventurer.kit_tended_day > 0 and day - adventurer.kit_tended_day <= tuning.get_int("town.tended_days"):
			tended += 1
	return float(tended) * tuning.get_float("fit.per_tended_member")


# --- The evening ---------------------------------------------------------------------

## Kinds of pair whose choice pulls a friend after them (town.friend_pull).
const PULLS: Array[String] = ["friends", "close_friends", "like_kin", "kin"]
## Ties to a townsperson that are kin in town.
const KIN: Array[String] = ["kin", "spouse"]
## The events a loss is mourned for (_mourns): the one it happened to has the
## part of the type's name.
const MOURNED: Array[String] = ["died", "marked_dead"]


## One evening's draws, and what it looks up once: who is tied to whom in
## town, who works where, who is courting whom.
class Tonight:
	var sim: Simulation
	var roll := RandomNumberGenerator.new()
	## Adventurer id -> [{"person": Townsperson, "kind": tie kind}]: living
	## townspeople in town tied to them.
	var ties := {}
	## Place id -> [Townsperson] who work there, alive and in town.
	var workers := {}
	## Adventurer id -> their romance partner's id, both here. A partner who
	## is not here cannot be going out with them.
	var partners := {}
	## Adventurer id -> {id: true} for each friend (PULLS) here. Only those
	## here choose, so only they can pull a friend after them.
	var friends := {}
	## Adventurer id -> the activity they chose, this pass.
	var picked := {}
	## Activity id -> the places that offer it.
	var places := {}
	## Adventurer id -> what is true of them now (Downtime._state_of).
	var states := {}
	## Ids of everyone going out this evening.
	var going := {}
	## With town.gossip (TownTalk.on): place id -> [Townsperson] there now,
	## by day and then of an evening.
	var talk := false
	var at := {}


## The evening (town-build-brief 9.2), the last of the night's steps, on
## the evening's own generator, for everyone here in id order. Anyone still
## out has the day's activity first. Then each stays in or goes out, and
## those out draw what they do and where; each then has its effects, and
## after them its outcomes. evening_at holds where they spent it. With
## town.gossip (TownTalk), townspeople are at work for the day and meet
## there, then go home or out, and everyone at a place falls into talk.
##
## Returns what each did, by day and then of an evening: {"who", "activity",
## "place", "with", "time", "coin", "morale"}, the last two what it moved,
## with "events", the outcome events they had a part in, where there were any.
static func evening(sim: Simulation) -> Array[Dictionary]:
	var done: Array[Dictionary] = []
	if not on(sim.tuning):
		return done
	var here: Array[Adventurer] = []
	for adventurer: Adventurer in sim.adventurers:
		if adventurer.on_roster and adventurer.can_sit() and not adventurer.in_bed:
			here.append(adventurer)
	here.sort_custom(func(a: Adventurer, b: Adventurer) -> bool: return a.id < b.id)
	var night := _tonight(sim, here)
	if night.talk:
		night.at = TownTalk.by_day(sim)
	var days: Array[Dictionary] = []
	for adventurer: Adventurer in here:
		if is_out(adventurer):
			_choose(night, days, adventurer, "day")
	_spend(night, days)
	if night.talk:
		TownTalk.meet_by_day(sim, night.at, night.roll)
		night.at = TownTalk.of_an_evening(sim, night.roll)
	night.states.clear()
	night.picked.clear()
	for adventurer: Adventurer in here:
		if _goes_out_tonight(night, adventurer):
			night.going[adventurer.id] = true
	var evenings: Array[Dictionary] = []
	var staying := Activities.stay_in(sim.data)
	for adventurer: Adventurer in here:
		var choice := _choose(night, evenings, adventurer, "evening") if night.going.has(adventurer.id) else {}
		if choice.is_empty() and not staying.is_empty():
			choice = {"who": adventurer, "activity": staying, "place": str((staying["at"] as Array)[0]), "with": null,
				"time": "evening"}
			evenings.append(choice)
		adventurer.evening_at = str(choice.get("place", ""))
	_spend(night, evenings)
	if night.talk:
		TownTalk.meet_of_an_evening(sim, night.at, here, night.roll)
	Advice.lapse(sim)
	done.append_array(days)
	done.append_array(evenings)
	return done


## What the evening looks up once. Friends and partners come from the pairs
## of those here, not every pair in the guild, which at scale is several
## times as many.
static func _tonight(sim: Simulation, here: Array[Adventurer]) -> Tonight:
	var night := Tonight.new()
	night.sim = sim
	night.roll.seed = ("%d|evening:%d" % [sim.rng_seed, sim.calendar.day]).hash()
	night.talk = TownTalk.on(sim.tuning)
	for person: Townsperson in sim.town.values():
		if not person.alive or person.reach != "town":
			continue
		if not person.works_at.is_empty():
			if not night.workers.has(person.works_at):
				night.workers[person.works_at] = [] as Array[Townsperson]
			(night.workers[person.works_at] as Array).append(person)
		for tie: Dictionary in person.ties:
			var to := str(tie.get("to", ""))
			if sim.find_adventurer(to) != null:
				if not night.ties.has(to):
					night.ties[to] = [] as Array[Dictionary]
				(night.ties[to] as Array).append({"person": person, "kind": str(tie.get("kind", ""))})
	# here is in id order, so each pair's key (Chemistry.pair_key) is a|b.
	var pairs := sim.relations.pairs
	for i: int in here.size():
		for j: int in range(i + 1, here.size()):
			var a := here[i].id
			var b := here[j].id
			var found: Variant = pairs.get(a + "|" + b)
			if not found is Dictionary or (found as Dictionary).is_empty():
				continue
			var pair: Dictionary = found
			if not str(pair.get("romance", "")).is_empty():
				night.partners[a] = b
				night.partners[b] = a
			if PULLS.has(str(pair.get("kind", ""))):
				for ids: Array in [[a, b], [b, a]]:
					if not night.friends.has(ids[0]):
						night.friends[ids[0]] = {}
					night.friends[ids[0]][ids[1]] = true
	for record: Dictionary in Activities.all(sim.data):
		night.places[str(record["id"])] = Activities.places_for(sim.data, record)
	return night


## Whether they go out this evening: town.evening_out_percent, with the
## purse and morale terms of going out by day, more for the sociable, less
## for the worn out and the hurt.
static func _goes_out_tonight(night: Tonight, adventurer: Adventurer) -> bool:
	var tuning := night.sim.tuning
	var state := _state_of(night, adventurer)
	var chance := tuning.get_int("town.evening_out_percent")
	chance += tuning.get_int("town.out_full_purse") if state["full_purse"] else 0
	chance += tuning.get_int("town.out_low_morale") if state["low_morale"] else 0
	chance += roundi(float(adventurer.temperament("sociability", tuning) - 50) * tuning.get_float("town.evening_sociable") / 50.0)
	chance -= tuning.get_int("town.evening_tired") if adventurer.fatigue_band(tuning) >= 2 else 0
	chance -= tuning.get_int("town.evening_hurt") if state["hurt"] else 0
	return night.roll.randi_range(1, 100) <= chance


## Draws what they do at that time of day, and where, from the activities
## whose needs they meet, and adds it to chosen. {} when nothing is open to
## them.
static func _choose(night: Tonight, chosen: Array[Dictionary], adventurer: Adventurer, time: String) -> Dictionary:
	var options: Array[Dictionary] = []
	var weights: Array[int] = []
	# What their friends have already chosen.
	var pulled := {}
	for friend: Variant in night.friends.get(adventurer.id, {}):
		if night.picked.has(friend):
			pulled[night.picked[friend]] = true
	for record: Dictionary in Activities.all(night.sim.data):
		if Activities.is_for(record, time) and not (night.places[str(record["id"])] as Array).is_empty() \
				and _meets(night, adventurer, record):
			options.append(record)
			weights.append(_weight(night, adventurer, record, pulled))
	if options.is_empty():
		return {}
	var record := options[_pick(night.roll, weights)]
	var places: Array = night.places[str(record["id"])]
	var place := str(places[night.roll.randi_range(0, places.size() - 1)])
	var choice := {"who": adventurer, "activity": record, "place": place, "with": _with(night, adventurer, record, place),
		"time": time}
	chosen.append(choice)
	night.picked[adventurer.id] = str(record["id"])
	return choice


## Its weight for them (Activities.weight), with their tastes
## (town.taste_lean either way), town.friend_pull if a friend has already
## chosen it (pulled: activity id -> true), and the clerk's advice (Advice).
static func _weight(night: Tonight, adventurer: Adventurer, record: Dictionary, pulled: Dictionary) -> int:
	var tuning := night.sim.tuning
	var id := str(record["id"])
	var total := Activities.weight(adventurer, record, tuning, _state_of(night, adventurer))
	if (adventurer.downtime_tastes.get("likes", []) as Array).has(id):
		total += tuning.get_int("town.taste_lean")
	if (adventurer.downtime_tastes.get("avoids", []) as Array).has(id):
		total -= tuning.get_int("town.taste_lean")
	if pulled.has(id):
		total += tuning.get_int("town.friend_pull")
	return Advice.weigh(night.sim, adventurer, id, maxi(1, total))


static func _pick(roll: RandomNumberGenerator, weights: Array[int]) -> int:
	var total := 0
	for weight: int in weights:
		total += weight
	var at := roll.randi_range(1, total)
	for i: int in range(weights.size()):
		at -= weights[i]
		if at <= 0:
			return i
	return weights.size() - 1


## Whether they meet the activity's needs (Activities.NEEDS).
static func _meets(night: Tonight, adventurer: Adventurer, record: Dictionary) -> bool:
	var needs: Dictionary = record.get("needs", {})
	var state := _state_of(night, adventurer)
	if needs.has("coin") and adventurer.coin < int(needs["coin"]):
		return false
	if (needs.has("well") and not state["well"]) or (needs.has("loss") and not state["loss"]):
		return false
	if needs.has("kin_in_town") and _tied(night, adventurer, KIN).is_empty():
		return false
	return not needs.has("sweetheart") or not _sweethearts(night, adventurer).is_empty()


## What is true of them now, for needs and weights, kept for the pass.
static func _state_of(night: Tonight, adventurer: Adventurer) -> Dictionary:
	if night.states.has(adventurer.id):
		return night.states[adventurer.id]
	var tuning := night.sim.tuning
	var hurt := adventurer.condition != Adventurer.Condition.HEALTHY
	var state := {
		"low_morale": adventurer.morale < tuning.get_int("morale.low_at"),
		"thin_purse": adventurer.coin < tuning.get_int("town.thin_purse"),
		"full_purse": adventurer.coin >= tuning.get_int("town.full_purse"),
		"loss": _mourns(night.sim, adventurer),
		"flawed_kit": adventurer.kit_fit() < 0,
		"debt": not adventurer.debts.is_empty(),
		"hurt": hurt,
		"well": not hurt and adventurer.fatigue_band(tuning) < 2,
	}
	night.states[adventurer.id] = state
	return state


## A loss: a memory, from the last town.mourning_days, of the death of
## someone they liked, or of their being marked dead. Memories are kept in
## the order they were learned, so the newest are read first.
static func _mourns(sim: Simulation, adventurer: Adventurer) -> bool:
	var since := sim.calendar.day - sim.tuning.get_int("town.mourning_days")
	for i: int in range(adventurer.memories.size() - 1, -1, -1):
		var memory: Dictionary = adventurer.memories[i]
		if int(memory.get("learned", 0)) < since:
			return false
		var event := sim.events.find(int(memory["event"]))
		if event.is_empty() or not MOURNED.has(str(event["type"])):
			continue
		var type := str(event["type"])
		# Only the one it happened to is looked up, not everyone there.
		for id: Variant in event["people"]:
			if str(event["people"][id]) != type:
				continue
			var lost := People.find(sim, str(id))
			if lost != null and lost != adventurer and sim.feeling_toward(adventurer, lost) > 0.0:
				return true
	return false


## The townspeople in town tied to them by one of these kinds.
static func _tied(night: Tonight, adventurer: Adventurer, kinds: Array[String]) -> Array[Person]:
	var out: Array[Person] = []
	for tie: Dictionary in night.ties.get(adventurer.id, []):
		if kinds.has(str(tie["kind"])):
			out.append(tie["person"])
	return out


## A sweetheart in town, or a romance partner going out this evening.
static func _sweethearts(night: Tonight, adventurer: Adventurer) -> Array[Person]:
	var out := _tied(night, adventurer, ["sweetheart"] as Array[String])
	var partner := night.sim.find_adventurer(str(night.partners.get(adventurer.id, "")))
	if partner != null and night.going.has(partner.id):
		out.append(partner)
	return out


## Whom they do it with (the record's "with"), drawn, or null.
static func _with(night: Tonight, adventurer: Adventurer, record: Dictionary, place: String) -> Person:
	var people: Array[Person] = []
	match str(record.get("with", "")):
		"kin":
			people = _tied(night, adventurer, KIN)
		"sweetheart":
			people = _sweethearts(night, adventurer)
		"worker":
			people.assign(night.workers.get(place, []))
	return people[night.roll.randi_range(0, people.size() - 1)] if not people.is_empty() else null


## Everyone's effects, in order, then everyone's outcomes, then any advice
## they had on it is judged (Advice). Each choice keeps the coin and morale
## they moved, and the outcome events they had a part in ("events").
static func _spend(night: Tonight, choices: Array[Dictionary]) -> void:
	for choice: Dictionary in choices:
		choice["coin"] = choice["who"].coin
		choice["morale"] = choice["who"].morale
	for choice: Dictionary in choices:
		_effects(night, choice, choices)
	for choice: Dictionary in choices:
		_outcomes(night, choice, choices)
	for choice: Dictionary in choices:
		choice["coin"] = choice["who"].coin - int(choice["coin"])
		choice["morale"] = choice["who"].morale - int(choice["morale"])
	Advice.judge(night.sim, choices)


## What it does every time (town-build-brief 9.4), small and as state.
static func _effects(night: Tonight, choice: Dictionary, choices: Array[Dictionary]) -> void:
	var sim := night.sim
	var tuning := sim.tuning
	var adventurer: Adventurer = choice["who"]
	var effects: Dictionary = choice["activity"].get("effects", {})
	adventurer.coin = maxi(0, adventurer.coin + int(effects.get("coin", 0)))
	var morale := int(effects.get("morale", 0))
	if effects.has("loss_morale") and _state_of(night, adventurer)["loss"]:
		morale = int(effects["loss_morale"])
	adventurer.shift({"morale": morale})
	var fatigue: Variant = effects.get("fatigue", 0)
	match str(fatigue):
		"work":
			fatigue = tuning.get_int("town.work_fatigue")
		"rest":
			fatigue = -tuning.get_int("town.rest_fatigue")
	adventurer.fatigue = clampi(adventurer.fatigue + int(fatigue), 0, 100)
	if effects.has("train"):
		_train(sim, adventurer, str(effects["train"]), str(choice["time"]))
	if bool(effects.get("rest", false)):
		_rest(sim, adventurer)
	if bool(effects.get("tend_kit", false)):
		adventurer.kit_tended_day = sim.calendar.day
	if bool(effects.get("company", false)):
		_company(night, choice, choices)


## Training or study toward the room they train in, with training on: by
## day it is a day there; of an evening a third of one.
static func _train(sim: Simulation, adventurer: Adventurer, room: String, time: String) -> void:
	if not bool(sim.tuning.value("training.enabled")) or sim._training_room(adventurer) != room:
		return
	if time == "day" or _third(adventurer, "train"):
		adventurer.yard_days += 1


## An evening's rest, for someone with something healing: each third one is
## another day's healing, as the morning gives (Simulation._heal_injuries).
static func _rest(sim: Simulation, adventurer: Adventurer) -> void:
	if not adventurer.conditions.any(func(cond: Dictionary) -> bool: return Conditions.heals(cond)) \
			or not _third(adventurer, "rest"):
		return
	var was := adventurer.known_condition(sim.knowledge)
	for healed: Dictionary in adventurer.heal_one_day():
		sim.knowledge.forget_condition(healed)
	if was != Adventurer.Condition.HEALTHY and adventurer.known_condition(sim.knowledge) == Adventurer.Condition.HEALTHY:
		sim._log("%s has recovered." % adventurer.name)


## Adds a third toward a whole (town_thirds); true when that makes three.
static func _third(adventurer: Adventurer, key: String) -> bool:
	var thirds := int(adventurer.town_thirds.get(key, 0)) + 1
	adventurer.town_thirds[key] = thirds % 3
	return thirds >= 3


## town.company_liking toward whoever they spent it with: others there
## doing the same, and whom they did it with. A townsperson's side is kept
## too, in their own relations, where they have feelings.
static func _company(night: Tonight, choice: Dictionary, choices: Array[Dictionary]) -> void:
	var sim := night.sim
	var adventurer: Adventurer = choice["who"]
	var lift := {"liking": sim.tuning.get_int("town.company_liking")}
	var with: Person = choice["with"]
	for other: Dictionary in choices:
		if other["who"] != adventurer and other["who"] != with and other["place"] == choice["place"] \
				and other["activity"]["id"] == choice["activity"]["id"]:
			sim.relations.change(adventurer, other["who"], lift, sim.tuning)
	if with != null:
		sim.relations.change(adventurer, with, lift, sim.tuning)
		if with is Townsperson:
			sim.relations.change(with, adventurer, lift, sim.tuning)


## Each of its outcomes rolls town.outcome_percent times its chance, on the
## evening's generator. Each event written is noted on the choice.
static func _outcomes(night: Tonight, choice: Dictionary, choices: Array[Dictionary]) -> void:
	for outcome: Dictionary in choice["activity"].get("outcomes", []):
		if night.roll.randf() * 100.0 >= night.sim.tuning.get_float("town.outcome_percent") * float(outcome["chance"]):
			continue
		var event_id := 0
		match str(outcome["event"]):
			"town_brawl":
				event_id = _brawl(night, choice, choices, str(outcome.get("condition", "")))
			"dice_turn":
				event_id = _dice(night, choice)
			"heard_in_town":
				event_id = _heard(night, choice)
			"family_visit":
				event_id = _family_visit(night, choice)
			"good_catch":
				event_id = _good_catch(night, choice)
			"new_taste":
				event_id = _new_taste(night, choice)
			"helped_out":
				event_id = _helped_out(night, choice)
		_noted(choice, event_id)


## Notes an outcome event on the choice of someone who had a part in it.
static func _noted(choice: Dictionary, event_id: int) -> void:
	if event_id > 0:
		if not choice.has("events"):
			choice["events"] = []
		(choice["events"] as Array).append(event_id)


# --- Outcomes (town-build-brief 9.5) --------------------------------------------------
# Each is an event the clerk does not know of, with the place as the fact
# "where", and returns its id, or 0 when nothing came of it. Only a brawl has
# witnesses: everyone else there. Something heard in town comes only with
# town.gossip (TownTalk).


## A fight: another there was hit, an adventurer or someone who works
## there. An adventurer hit takes the outcome's light hurt; feelings both
## ways fall by town.brawl_liking, where they are kept. It is noted on the
## choice of an adventurer hit, too.
static func _brawl(night: Tonight, choice: Dictionary, choices: Array[Dictionary], hurt: String) -> int:
	var sim := night.sim
	var adventurer: Adventurer = choice["who"]
	var there := _there(night, choice, choices)
	if there.is_empty():
		return 0
	var hit: Person = there[night.roll.randi_range(0, there.size() - 1)]
	var saw: Array = []
	for person: Person in there:
		if person != hit:
			saw.append(person.id)
	var event_id := sim._write_event("town_brawl", 2, {adventurer.id: "started", hit.id: "hit"}, {"where": choice["place"]},
		saw, "", false)
	var def := sim.data.condition_def(hurt) if not hurt.is_empty() else {}
	if hit is Adventurer and not def.is_empty():
		hit.add_condition(def, Conditions.place_for(def, night.roll), sim.calendar.day, "brawl:%d" % event_id)
	var fall := {"liking": sim.tuning.get_int("town.brawl_liking")}
	sim.relations.change(adventurer, hit, fall, sim.tuning)
	sim.relations.change(hit, adventurer, fall, sim.tuning)
	for other: Dictionary in choices:
		if other["who"] == hit:
			_noted(other, event_id)
	return event_id


## Everyone else at the place: adventurers there at the same time, in id
## order, then the townspeople there, by id: with town.gossip, whoever is
## there now (Townsperson.where); without it, those who work there.
static func _there(night: Tonight, choice: Dictionary, choices: Array[Dictionary]) -> Array[Person]:
	var out: Array[Person] = []
	for other: Dictionary in choices:
		if other["who"] != choice["who"] and other["place"] == choice["place"]:
			out.append(other["who"])
	out.append_array((night.at if night.talk else night.workers).get(str(choice["place"]), []))
	return out


## Someone who works where it is done, drawn, or null.
static func _worker(night: Tonight, place: String) -> Townsperson:
	var workers: Array = night.workers.get(place, [])
	return workers[night.roll.randi_range(0, workers.size() - 1)] if not workers.is_empty() else null


## Something heard in town (town-build-brief 10.5), with town.gossip: a
## townsperson there with a tell left today, and something to tell them,
## drawn, tells them the best of it, past the score (Gossip.tell_one).
static func _heard(night: Tonight, choice: Dictionary) -> int:
	if not night.talk:
		return 0
	var sim := night.sim
	var adventurer: Adventurer = choice["who"]
	var today := TownTalk.telling(sim)
	var tellers: Array[Person] = []
	for person: Person in night.at.get(str(choice["place"]), []):
		if Gossip.tells_left(sim, person, today) > 0 and Gossip.has_news_for(sim, person, adventurer):
			tellers.append(person)
	if tellers.is_empty():
		return 0
	var teller := tellers[night.roll.randi_range(0, tellers.size() - 1)]
	if Gossip.tell_one(sim, teller, adventurer, night.roll, today).is_empty():
		return 0
	return sim._write_event("heard_in_town", 1, {adventurer.id: "listened", teller.id: "told"}, {"where": choice["place"]},
		[], "", false)


## A big turn at dice against someone who works there: town.dice_stake won
## or lost at even odds. What a loss leaves unpaid is a debt to them.
static func _dice(night: Tonight, choice: Dictionary) -> int:
	var sim := night.sim
	var adventurer: Adventurer = choice["who"]
	var against := _worker(night, str(choice["place"]))
	if against == null:
		return 0
	var won := night.roll.randi_range(0, 1) == 1
	var stake := sim.tuning.get_int("town.dice_stake")
	var paid := mini(adventurer.coin, stake)
	adventurer.coin += stake if won else -paid
	if not won and paid < stake:
		adventurer.debts.append({"to": against.id, "amount": stake - paid, "since": sim.calendar.day})
	return sim._write_event("dice_turn", 1, {adventurer.id: "gambler", against.id: "against"},
		{"where": choice["place"], "result": "won" if won else "lost"}, [], "", false)


## A visit that went one way or the other: made up, with a chance in 100 of
## the visitor's liking for them, else a falling out. Feelings both ways
## move by town.family_feeling, and morale by town.family_morale.
static func _family_visit(night: Tonight, choice: Dictionary) -> int:
	var sim := night.sim
	var tuning := sim.tuning
	var adventurer: Adventurer = choice["who"]
	var visited: Person = choice["with"]
	if visited == null:
		return 0
	var liking := roundi(sim.feeling_toward(adventurer, visited) * tuning.get_float("relations.liking_per_chemistry"))
	var way := 1 if night.roll.randi_range(1, 100) <= liking else -1
	var feeling := {"liking": way * tuning.get_int("town.family_feeling")}
	sim.relations.change(adventurer, visited, feeling, tuning)
	sim.relations.change(visited, adventurer, feeling, tuning)
	for person: Person in [adventurer, visited]:
		person.shift({"morale": way * tuning.get_int("town.family_morale")})
	return sim._write_event("family_visit", 1, {adventurer.id: "visitor", visited.id: "visited"},
		{"where": choice["place"], "went": "made_up" if way > 0 else "fell_out"}, [], "", false)


## Something to sell: town.catch_coin.
static func _good_catch(night: Tonight, choice: Dictionary) -> int:
	var adventurer: Adventurer = choice["who"]
	adventurer.coin += night.sim.tuning.get_int("town.catch_coin")
	return night.sim._write_event("good_catch", 1, {adventurer.id: "landed"}, {"where": choice["place"]}, [], "", false)


## Coming to like the activity, or to avoid it, at even odds: never one
## they already like or avoid.
static func _new_taste(night: Tonight, choice: Dictionary) -> int:
	var adventurer: Adventurer = choice["who"]
	var id := str(choice["activity"]["id"])
	for key: String in ["likes", "avoids"]:
		if (adventurer.downtime_tastes.get(key, []) as Array).has(id):
			return 0
	var result := "likes" if night.roll.randi_range(0, 1) == 0 else "avoids"
	if not adventurer.downtime_tastes.has(result):
		adventurer.downtime_tastes[result] = []
	(adventurer.downtime_tastes[result] as Array).append(id)
	return night.sim._write_event("new_taste", 1, {adventurer.id: "took_to"}, {"where": choice["place"], "taste": id, "result": result},
		[], "", false)


## A hand given to whom they worked with, or to someone who works there.
static func _helped_out(night: Tonight, choice: Dictionary) -> int:
	var adventurer: Adventurer = choice["who"]
	var helped: Person = choice["with"] if choice["with"] is Townsperson else _worker(night, str(choice["place"]))
	if helped == null:
		return 0
	return night.sim._write_event("helped_out", 1, {adventurer.id: "helped", helped.id: "was_helped"}, {"where": choice["place"]},
		[], "", false)


# --- Debts (town-build-brief 9.6) -----------------------------------------------------


## At the week's end: debts are paid from coin, oldest first. While one
## stands, morale moves by town.debt_morale; one unpaid for town.debt_days
## writes debt_unpaid, once.
static func debts_week(sim: Simulation) -> void:
	if not on(sim.tuning):
		return
	for adventurer: Adventurer in sim.adventurers:
		if not adventurer.alive or adventurer.debts.is_empty():
			continue
		while not adventurer.debts.is_empty() and adventurer.coin > 0:
			var debt: Dictionary = adventurer.debts[0]
			var paid := mini(adventurer.coin, int(debt["amount"]))
			adventurer.coin -= paid
			debt["amount"] = int(debt["amount"]) - paid
			if int(debt["amount"]) <= 0:
				adventurer.debts.remove_at(0)
		if adventurer.debts.is_empty():
			continue
		adventurer.shift({"morale": sim.tuning.get_int("town.debt_morale")})
		for debt: Dictionary in adventurer.debts:
			if not bool(debt.get("written", false)) and sim.calendar.day - int(debt["since"]) >= sim.tuning.get_int("town.debt_days"):
				debt["written"] = true
				sim._write_event("debt_unpaid", 1, {adventurer.id: "debtor", str(debt["to"]): "creditor"}, {}, [], "", false)
