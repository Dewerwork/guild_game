class_name Repute
extends RefCounted
## The guild's repute (town design 8, town-build-brief 13.1): each
## townsperson's view of the guild, a total over what they remember that the
## guild had a hand in, built as a person's view of the clerk is
## (Reputation). Begun with the clients (pull request 3); the town's figure,
## and what it does to the work, the slips, tradespeople and the month's
## summary, came with pull request 8.
##
## An event type may have a "repute" entry on its record: the part it
## happened to ("part"), and how it counts for them ("own") and for anyone
## else who knows of it ("others"), by its facts (EventLog.repute_of). A
## townsperson's view sums the entries over the events they remember, each
## scaled by how strongly the memory sits with them now over how strongly it
## did when formed, so it fades with the memory, and news of someone they
## hardly know by the share closeness left of it, as Reputation does. Each
## event counts once, by the memory of it that counts most. The total is capped at repute.cap
## either way.
##
## In code it is the guild's repute, neither standing (a tradesperson's, in
## Market) nor regard (an adventurer's, for a member of staff). The view is
## never a number on the screen (Visibility.HIDDEN): the clerk hears it in
## how a client greets them at the desk (Clients).
##
## With repute.enabled (town-build-brief 13) every type's entry counts. With
## it off only ALWAYS do, as before it.

## The types whose entries count with repute off: a client's job
## (quest_returned, marked_dead; pull request 3) and the family at the desk
## (kin_visit; pull request 7).
const ALWAYS: Array[String] = ["quest_returned", "marked_dead", "kin_visit"]


static func on(tuning: Tuning) -> bool:
	return bool(tuning.value("repute.enabled"))


## Whether a memory of this type counts toward a view (ALWAYS, or any with
## repute on).
static func counts(type: String, tuning: Tuning) -> bool:
	return ALWAYS.has(type) or on(tuning)


## Notes a memory just formed (Memory.form): one of something the guild had
## a hand in joins a townsperson's guild_memories.
static func on_formed(person: Person, memory: Dictionary, event: Dictionary, tuning: Tuning) -> void:
	if not person is Townsperson or not counts(str(event.get("type", "")), tuning):
		return
	var amount := amount_for(str(event.get("type", "")), event.get("facts", {}), str(memory["part"]))
	if amount == 0:
		return
	var townsperson := person as Townsperson
	townsperson.guild_memories.append({"at": person.memories.size() - 1, "amount": amount})
	townsperson.guild_view_day = -1


## How a memory of this event counts toward the guild's repute, for the part
## they played in it: "own" for the part it happened to, "others" for anyone
## else who knows of it. 0 when the type has no repute entry. Whether it
## counts at all is counts().
static func amount_for(type: String, facts: Dictionary, part: String) -> int:
	var entry := EventLog.repute_of(type, facts)
	if entry.is_empty():
		return 0
	return int(entry.get("own" if part == EventLog.repute_part(type) else "others", 0))


## Their view of the guild today, -repute.cap to +repute.cap. 0 for anyone
## but a townsperson.
static func of(sim: Simulation, person: Person) -> int:
	if not person is Townsperson:
		return 0
	var townsperson := person as Townsperson
	var day := sim.calendar.day
	if townsperson.guild_view_day != day:
		townsperson.guild_view = worked_out(townsperson, day, sim.tuning.get_int("repute.cap"))
		townsperson.guild_view_day = day
	return townsperson.guild_view


## Whether anything they remember counts toward their view: someone with no
## history with the guild has none.
static func has_history(person: Person) -> bool:
	return person is Townsperson and not (person as Townsperson).guild_memories.is_empty()


## The view from their memories on this day. Each event counts once, by
## whichever of their memories of it counts most.
static func worked_out(person: Townsperson, day: int, cap: int) -> int:
	var by_event := {}
	for entry: Dictionary in person.guild_memories:
		var memory: Dictionary = person.memories[int(entry["at"])]
		var strength := int(memory["strength"])
		if strength <= 0:
			continue
		var counts := float(entry["amount"]) * Memory.effective(memory, day) / float(strength)
		if memory.has("counts_percent"):
			counts *= float(memory["counts_percent"]) / 100.0
		var event_id := int(memory["event"])
		if absf(counts) > absf(float(by_event.get(event_id, 0.0))):
			by_event[event_id] = counts
	var total := 0.0
	for event_id: Variant in by_event:
		total += float(by_event[event_id])
	return clampi(roundi(total), -cap, cap)


## Their guild_memories worked out from the Journal and the beliefs: what
## on_formed keeps as memories form, and rebuild() after a load.
static func guild_memories_of(sim: Simulation, person: Townsperson) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i: int in range(person.memories.size()):
		var memory: Dictionary = person.memories[i]
		var event := Gossip.event_of(sim, int(memory["event"]))
		if event.is_empty() or not counts(str(event["type"]), sim.tuning):
			continue
		var amount := amount_for(str(event["type"]), event.get("facts", {}), str(memory["part"]))
		if amount != 0:
			out.append({"at": i, "amount": amount})
	return out


## After a load: every townsperson's guild_memories, worked out again.
static func rebuild(sim: Simulation) -> void:
	for person: Townsperson in sim.town.values():
		person.guild_memories = guild_memories_of(sim, person)
		person.guild_view_day = -1


# --- The town's figure and what it does (town-build-brief 13.3 to 13.5) --------

## The bands the month's summary words the town's figure in, highest first,
## each from its tuning key; below the last is "low".
const BANDS: Array[String] = ["high", "good", "fair", "poor", "low"]
const BAND_FROM := {"high": "repute.high_from", "good": "repute.good_from", "fair": "repute.fair_from",
	"poor": "repute.poor_from"}
## The roles that count repute.client_weight in the town's figure.
const WEIGHTED_ROLES: Array[String] = ["client", "tradesperson"]
## The role of the clerk's landlady.
const LANDLORD := "landlord"


## The town's figure: the average of guild_view over the living townspeople
## of reach town, town clients and tradespeople counting
## repute.client_weight, everyone else 1. Country clients, and anyone else
## beyond the town, are left out. 0 with nobody.
static func town(sim: Simulation) -> int:
	var weight := sim.tuning.get_int("repute.client_weight")
	var total := 0
	var count := 0
	for person: Townsperson in sim.town.values():
		if not person.alive or person.reach != "town":
			continue
		var counts := weight if WEIGHTED_ROLES.any(func(role: String) -> bool: return person.roles.has(role)) else 1
		total += of(sim, person) * counts
		count += counts
	return roundi(float(total) / float(count)) if count > 0 else 0


## The chance in 100 a quest goes back into the pool at the month's refill,
## by its client's view: 100 at repute.refill_full_at or above, then down in
## a straight line to repute.refill_least at -repute.cap.
static func refill_percent(view: int, tuning: Tuning) -> float:
	var full := tuning.get_int("repute.refill_full_at")
	var lowest := -tuning.get_int("repute.cap")
	if view >= full:
		return 100.0
	var least := tuning.get_float("repute.refill_least")
	return least + (100.0 - least) * float(maxi(view, lowest) - lowest) / float(full - lowest)


## Whether a quest not in play goes back into the pool this month
## (Simulation._refill_quest_pool). Always with repute off, for a client
## passing through, and while its client's view is repute.refill_full_at or
## more; otherwise on a roll of its own ("%d|refill:%d:%s", the month and the
## quest's id), so a client who has had enough takes the work elsewhere.
static func goes_back(sim: Simulation, def: Dictionary) -> bool:
	if not on(sim.tuning):
		return true
	var client: Townsperson = sim.town.get(str(def.get("client", "")))
	if client == null:
		return true
	var chance := refill_percent(of(sim, client), sim.tuning)
	if chance >= 100.0:
		return true
	var roll := RandomNumberGenerator.new()
	roll.seed = ("%d|refill:%d:%s" % [sim.rng_seed, sim.calendar.month(), str(def["id"])]).hash()
	return roll.randf() * 100.0 < chance


## The day's slips (DeskVisits.receive_slips): with repute on and the town's
## figure kept at the last month's end below repute.slips_below, one fewer,
## never under one. The month's summary words that figure, so the slips
## follow the town's regard as the clerk last heard it; and the figure is not
## worked out afresh each morning.
static func slips(sim: Simulation, count: int) -> int:
	if count > 1 and on(sim.tuning) and last_figure(sim) < sim.tuning.get_int("repute.slips_below"):
		return count - 1
	return count


## The town's figure kept at the last month's end (month_end), or 0 before
## the first.
static func last_figure(sim: Simulation) -> int:
	return int((sim.town_figures.back() as Dictionary)["figure"]) if not sim.town_figures.is_empty() else 0


## At each month's end, with repute on: the town's figure is kept for the
## month's summary (Simulation.town_figures), and each tradesperson's standing
## settles repute.trader_step toward repute.trader_home plus the figure,
## within 0 to 100.
static func month_end(sim: Simulation) -> void:
	if not on(sim.tuning):
		return
	var figure := town(sim)
	sim.town_figures.append({"month": sim.calendar.month(), "figure": figure})
	var target := clampi(sim.tuning.get_int("repute.trader_home") + figure, 0, 100)
	var step := sim.tuning.get_int("repute.trader_step")
	for trader: Market.Trader in sim.traders:
		trader.standing = clampi(trader.standing + clampi(target - trader.standing, -step, step), 0, 100)


## The band a town's figure falls in (BANDS).
static func band(figure: int, tuning: Tuning) -> String:
	for each: String in BANDS:
		if not BAND_FROM.has(each) or figure >= tuning.get_int(str(BAND_FROM[each])):
			return each
	return BANDS[BANDS.size() - 1]


## The town's figure at this month's end as the month's summary words it
## (Summary.month_figures): {"name", "band", "words"} from
## data/reports/repute.json, read as Career.shown reads review.json. Never
## the number. {} for a month with none kept.
static func shown(sim: Simulation, month: int) -> Dictionary:
	for kept: Dictionary in sim.town_figures:
		if int(kept["month"]) != month:
			continue
		var words: Dictionary = sim.data.reports.get("repute", {})
		var in_band := band(int(kept["figure"]), sim.tuning)
		return {"name": str(words.get("name", "")), "band": in_band,
			"words": str((words.get("bands", {}) as Dictionary).get(in_band, ""))}
	return {}


## At a week's end the clerk is still in arrears for room and board
## (Simulation._living_week): with repute on, the landlady is owed, and
## remembers it (rent_owed, each such week).
static func rent_week(sim: Simulation) -> void:
	if not on(sim.tuning) or sim.arrears <= 0:
		return
	var owed := landlady(sim)
	if owed != null:
		sim._write_event("rent_owed", 2, {owed.id: "owed", EventLog.CLERK: "owes"}, {"arrears": sim.arrears})


## The clerk's landlady: the living townsperson with the role LANDLORD, the
## first by id, or null.
static func landlady(sim: Simulation) -> Townsperson:
	var ids := sim.town.keys()
	ids.sort()
	for id: Variant in ids:
		var person: Townsperson = sim.town[id]
		if person.alive and person.roles.has(LANDLORD):
			return person
	return null


## Problems with data/reports/repute.json: a name for the summary's line and
## words for every band.
static func validate(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	var words: Dictionary = data.reports.get("repute", {})
	if str(words.get("name", "")).is_empty():
		problems.append("reports/repute.json needs a name for the summary's line.")
	var bands: Variant = words.get("bands", {})
	for each: String in BANDS:
		if not bands is Dictionary or str((bands as Dictionary).get(each, "")).is_empty():
			problems.append("reports/repute.json needs words for the %s band." % each)
	return problems
