class_name Grief
extends RefCounted
## Grief (REL-7). When someone dies, or is marked dead, everyone who liked
## them grief.friend_at or more grieves for grief.days days, doubled for a
## close friend, kin, like kin, a partner or a spouse. Someone grieving
## refuses quests in their own words, is comforted first in the hall, and,
## if they lost a spouse, partner, kin or like kin, may leave the guild at
## the week's end (grief.leave_percent). Their memory of the death already
## has a floor and pulls where their morale settles.


## Called when deaths are known: at a debrief that reports them, when a
## party is marked dead, or when someone dies in town. Also ends their
## romances (Romance.widowed) and promises about them. Returns how many
## people took it hard enough to grieve.
static func on_deaths(sim: Simulation, dead_ids: Array) -> int:
	var mourners := 0
	var tuning := sim.tuning
	var day := sim.calendar.day
	var friend_at := tuning.get_int("grief.friend_at")
	var days := tuning.get_int("grief.days")
	for dead_id: Variant in dead_ids:
		var dead := sim.find_adventurer(str(dead_id))
		if dead == null:
			continue
		for mourner: Adventurer in sim.adventurers:
			if mourner == dead or not mourner.alive or not (mourner.on_roster or mourner.retired):
				continue
			if Romance.feeling(mourner, dead.id, "liking") < friend_at:
				continue
			var close := is_close(sim, mourner, dead)
			mourners += 1
			var until := day + (days * 2 if close else days)
			if until > mourner.grieving_until:
				mourner.grieving_until = until
				mourner.grieving_for = dead.id
				mourner.grieving_bereaved = is_bereaved(sim, mourner, dead)
		Romance.widowed(sim, dead, not dead.alive)
		sim._end_promises_about(dead.id)
	return mourners


## A close friend, kin, like kin, a partner or a spouse.
static func is_close(sim: Simulation, mourner: Adventurer, dead: Adventurer) -> bool:
	var kind := sim.relations.kind_of(mourner.id, dead.id)
	return kind == "close_friends" or is_bereaved(sim, mourner, dead)


## Kin, like kin, a partner (a couple) or a spouse: the ones who may leave.
static func is_bereaved(sim: Simulation, mourner: Adventurer, dead: Adventurer) -> bool:
	var kind := sim.relations.kind_of(mourner.id, dead.id)
	if kind == "kin" or kind == "like_kin":
		return true
	return Romance.COUPLED.has(str(sim.relations.pair_of(mourner.id, dead.id).get("romance", "")))


static func is_grieving(adventurer: Adventurer, day: int) -> bool:
	return adventurer.alive and adventurer.grieving_until > day


## Days of grief left, for the F3 overlay.
static func days_left(adventurer: Adventurer, day: int) -> int:
	return maxi(0, adventurer.grieving_until - day)


## Someone marked dead walked back in: nobody grieves for them any more.
static func ended_for(sim: Simulation, returned_ids: Array) -> void:
	for mourner: Adventurer in sim.adventurers:
		if returned_ids.has(mourner.grieving_for) and mourner.grieving_until > sim.calendar.day:
			mourner.grieving_until = sim.calendar.day
			mourner.grieving_bereaved = false
