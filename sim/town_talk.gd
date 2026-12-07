class_name TownTalk
extends RefCounted
## Gossip beyond the hall's tables (town-build-brief 10, town design 4).
##
## With town.gossip, townspeople are somewhere all day (Townsperson.where):
## at work by day, and of an evening at home or out at a place open of an
## evening. The evening step (Downtime.evening) moves them and has the
## people at each place fall into talk: by day the townspeople at work, in
## twos and threes; of an evening everyone at a place, adventurers and
## townspeople, in groups of the place's meets, as the hall seats tables.
##
## With gossip.staff, each morning a member of staff keeping a room talks
## with everyone spending the day in it.
##
## Every pair talks by Gossip.meet, both ways, with the day's count of tells
## (Simulation.telling), so gossip.tells_per_day holds across the hall, the
## posts and the town. No exchange is drawn: in town a pair only gossips.
## The town's draws are on the evening's generator, the posts' on their own,
## "%d|posts:%d" (day).
##
## On the night a week ends the town talks less (_quiet): the week's end is
## the heaviest night already, with the weekly drift of every pair's
## feelings and kind.

## The rooms a member of staff keeps, and so talks in (Simulation._keeper_of).
const POSTS: Array[String] = ["infirmary", "yard", "magic", "testing"]
## A kind of place nobody goes out to of an evening just to talk.
const WILD := "wild"


## Gossip in town: needs gossip and downtime on.
static func on(tuning: Tuning) -> bool:
	return bool(tuning.value("gossip.enabled")) and bool(tuning.value("town.downtime")) \
		and bool(tuning.value("town.gossip"))


## Staff gossip at their posts: needs gossip on. Apart from town.gossip, so
## either can be measured or turned off alone.
static func staff_on(tuning: Tuning) -> bool:
	return bool(tuning.value("gossip.enabled")) and bool(tuning.value("gossip.staff"))


## The townspeople who are part of the day: alive and in town, by id. A
## client in the country never is, and has no where.
static func townsfolk(sim: Simulation) -> Array[Townsperson]:
	var out: Array[Townsperson] = []
	for person: Townsperson in sim.town.values():
		if person.alive and person.reach == "town":
			out.append(person)
	out.sort_custom(func(a: Townsperson, b: Townsperson) -> bool: return a.id < b.id)
	return out


## The day's telling (Simulation.telling): made before the hall each
## morning, or here on a day with no hall, such as a game's first.
static func telling(sim: Simulation) -> Dictionary:
	if sim.telling.is_empty():
		sim.telling = Gossip.new_day(sim._time_together())
	return sim.telling


## What a save keeps of the day's telling, with town.gossip: how many each
## has told today and which pairs have had the lift of sharing, which the
## evening reads, so a game loaded during the day talks on as it would have.
## Under its own name in the save (Simulation.save_extra), and nothing
## without the town's talk, so a save without it is as it was.
static func saved(sim: Simulation) -> Dictionary:
	if not on(sim.tuning) or sim.telling.is_empty():
		return {}
	return {"telling": {"day": sim.calendar.day, "tells": (sim.telling["tells"] as Dictionary).duplicate(),
		"shared": (sim.telling["shared"] as Dictionary).duplicate()}}


## After a load: the day's telling as saved, if it is today's.
static func loaded(sim: Simulation, save: Dictionary) -> void:
	var kept: Variant = save.get("telling")
	if not kept is Dictionary or int((kept as Dictionary).get("day", -1)) != sim.calendar.day:
		return
	sim.telling = Gossip.new_day(sim._time_together())
	(sim.telling["tells"] as Dictionary).merge(kept["tells"])
	(sim.telling["shared"] as Dictionary).merge(kept["shared"])


# --- Where townspeople are (town-build-brief 10.1) -----------------------------------------


## By day: at work, or at home for someone with no work. Returns place id ->
## [Townsperson] there, by id.
static func by_day(sim: Simulation) -> Dictionary:
	var at := {}
	for person: Townsperson in townsfolk(sim):
		person.where = person.works_at if not person.works_at.is_empty() else person.lives_at
		_put(at, person.where, person)
	return at


## Of an evening: each goes out with town.townsfolk_out_percent in 100,
## more for the sociable as an adventurer is (town.evening_sociable), to a
## place open of an evening, drawn evenly; else they are at home. On the
## evening's generator, by id. Returns place id -> [Townsperson] there.
static func of_an_evening(sim: Simulation, roll: RandomNumberGenerator) -> Dictionary:
	var tuning := sim.tuning
	var open := open_of_an_evening(sim.data)
	var at := {}
	for person: Townsperson in townsfolk(sim):
		person.where = person.lives_at
		var chance := tuning.get_int("town.townsfolk_out_percent") \
			+ roundi(float(person.temperament("sociability", tuning) - 50) * tuning.get_float("town.evening_sociable") / 50.0)
		if roll.randi_range(1, 100) <= chance and not open.is_empty():
			person.where = open[roll.randi_range(0, open.size() - 1)]
		_put(at, person.where, person)
	return at


## The places open of an evening, in the places' order: those offering
## something chosen of an evening (Activities.is_for), but not the wild.
static func open_of_an_evening(data: GameData) -> Array[String]:
	var out: Array[String] = []
	for place: Dictionary in data.places:
		if str(place.get("kind", "")) == WILD:
			continue
		for offer: Variant in place.get("offers", []):
			if Activities.is_for(Activities.def(data, str(offer)), "evening"):
				out.append(str(place["id"]))
				break
	return out


static func _put(at: Dictionary, place: String, person: Person) -> void:
	if place.is_empty():
		return
	if not at.has(place):
		at[place] = [] as Array[Person]
	(at[place] as Array).append(person)


# --- Meeting (town-build-brief 10.2) -------------------------------------------------------


## By day, the townspeople at each place meet in twos and threes. at is
## by_day's. Places in the content's order.
static func meet_by_day(sim: Simulation, at: Dictionary, roll: RandomNumberGenerator) -> void:
	var quiet := _quiet(sim, "day")
	for place: Dictionary in sim.data.places:
		var there: Array = at.get(str(place["id"]), [])
		for group: Array in twos_and_threes(_shuffled(there, roll)):
			if _talks(sim, quiet):
				_talk(sim, group, roll)


## Of an evening, everyone at each place, the adventurers there (evening_at)
## and the townspeople (at, of_an_evening's), in id order and then shuffled,
## falls into groups of the place's meets. Places in the content's order.
static func meet_of_an_evening(sim: Simulation, at: Dictionary, adventurers: Array[Adventurer],
		roll: RandomNumberGenerator) -> void:
	var quiet := _quiet(sim, "evening")
	for place: Dictionary in sim.data.places:
		var id := str(place["id"])
		var there: Array[Person] = []
		for adventurer: Adventurer in adventurers:
			if adventurer.evening_at == id:
				there.append(adventurer)
		there.append_array(at.get(id, []))
		there.sort_custom(func(a: Person, b: Person) -> bool: return a.id < b.id)
		var size := maxi(2, int(place.get("meets", 2)))
		var shuffled := _shuffled(there, roll)
		for start: int in range(0, shuffled.size(), size):
			if _talks(sim, quiet):
				_talk(sim, shuffled.slice(start, start + size), roll)


## On the night a week ends (Calendar.is_week_end, the night the weekly
## drift runs), each group, by day and of an evening, falls into talk only
## town.week_end_talk_percent in 100 times. The draw is on a generator of
## its own, "%d|week_end:%d:%s" (day, "day" or "evening"); this is it, or
## null on any other night, or when every group talks (100).
static func _quiet(sim: Simulation, part: String) -> RandomNumberGenerator:
	if not sim.calendar.is_week_end() or sim.tuning.get_int("town.week_end_talk_percent") >= 100:
		return null
	var quiet := RandomNumberGenerator.new()
	quiet.seed = ("%d|week_end:%d:%s" % [sim.rng_seed, sim.calendar.day, part]).hash()
	return quiet


## Whether the next group falls into talk (_quiet).
static func _talks(sim: Simulation, quiet: RandomNumberGenerator) -> bool:
	return quiet == null or quiet.randi_range(1, 100) <= sim.tuning.get_int("town.week_end_talk_percent")


## Splits people into groups of three, and of two where three will not go:
## one left over makes the last two groups twos. Nobody is left alone but
## someone who is alone.
static func twos_and_threes(people: Array) -> Array[Array]:
	var out: Array[Array] = []
	var count := people.size()
	if count < 2:
		return out
	var threes := count / 3
	var twos := 0
	match count % 3:
		1:
			threes -= 1
			twos = 2
		2:
			twos = 1
	var at := 0
	for i: int in threes:
		out.append(people.slice(at, at + 3))
		at += 3
	for i: int in twos:
		out.append(people.slice(at, at + 2))
		at += 2
	return out


## A copy, shuffled on the roll (Fisher and Yates), as Array.shuffle draws
## on the global generator.
static func _shuffled(people: Array, roll: RandomNumberGenerator) -> Array:
	var out := people.duplicate()
	for i: int in range(out.size() - 1, 0, -1):
		var j := roll.randi_range(0, i)
		var held: Variant = out[i]
		out[i] = out[j]
		out[j] = held
	return out


## Each pair in the group talks, in order (Gossip.meet, both ways).
static func _talk(sim: Simulation, group: Array, roll: RandomNumberGenerator) -> void:
	var today := telling(sim)
	for i: int in range(group.size()):
		for j: int in range(i + 1, group.size()):
			Gossip.meet(sim, group[i], group[j], roll, today)


# --- Staff at their posts (town-build-brief 10.6) -------------------------------------------


## Each morning, after the hall: each member of staff keeping a room talks
## with everyone spending the day in it, by id. Someone who has left the
## staff keeps no room, so meets nobody.
static func at_posts(sim: Simulation) -> void:
	if not staff_on(sim.tuning):
		return
	var roll := RandomNumberGenerator.new()
	roll.seed = ("%d|posts:%d" % [sim.rng_seed, sim.calendar.day]).hash()
	var today := telling(sim)
	for room: String in POSTS:
		var member: Staff = sim.staff.get(str(sim._keeper_of(room).get("id", "")))
		if member == null or member.gone or not member.alive:
			continue
		for adventurer: Adventurer in in_room(sim, room):
			Gossip.meet(sim, member, adventurer, roll, today)


## Everyone on the roster spending the day in this room, by id.
static func in_room(sim: Simulation, room: String) -> Array[Adventurer]:
	var out: Array[Adventurer] = []
	for adventurer: Adventurer in sim.adventurers:
		if adventurer.on_roster and adventurer.alive and adventurer.is_in_town() \
				and adventurer.place == Adventurer.Place.IN_TOWN and sim.room_of(adventurer) == room:
			out.append(adventurer)
	out.sort_custom(func(a: Adventurer, b: Adventurer) -> bool: return a.id < b.id)
	return out
