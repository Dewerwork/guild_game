class_name JournalLookups
extends RefCounted
## Things the game once kept a second copy of and now looks up: the yard
## log from the Journal, test days from the runs, and what was overheard or
## mediated. Each reads the one place the fact is written.


## The yard log (TRN-4), from the Journal: a line for each week someone
## trained, oldest first: {"week", "day", "id", "name", "line", "room"}. For
## one person if given.
static func yard_lines(sim: Simulation, adventurer_id: String = "") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for event: Dictionary in sim.events.of_type("trained_week") if adventurer_id.is_empty() else sim.events.with(adventurer_id, "trained_week"):
		for id: Variant in event["people"]:
			if str(event["people"][id]) != "trained" or (not adventurer_id.is_empty() and str(id) != adventurer_id):
				continue
			var trainee := sim.find_adventurer(str(id))
			out.append({"week": sim.calendar.week_on(int(event["day"])), "day": int(event["day"]), "id": str(id),
				"name": trainee.name if trainee != null else str(id), "line": str(event["facts"].get("words", "")),
				"room": str(event["facts"].get("room", "yard"))})
	return out


## Someone's yard log for their file, newest first: {"week", "day", "line",
## "room"} for each week they trained, as yard_lines gives them reversed.
static func yard_log(sim: Simulation, adventurer_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var weeks := sim.events.with(adventurer_id, "trained_week")
	for i: int in range(weeks.size() - 1, -1, -1):
		var event := weeks[i]
		if str((event["people"] as Dictionary).get(adventurer_id, "")) != "trained":
			continue
		out.append({"week": sim.calendar.week_on(int(event["day"])), "day": int(event["day"]),
			"line": str(event["facts"].get("words", "")), "room": str(event["facts"].get("room", "yard"))})
	return out


## The event of a quest's party coming home, the latest if it went out more
## than once, or {}.
static func return_of(sim: Simulation, quest_id: String) -> Dictionary:
	var returns := sim.events.of_type("quest_returned")
	for i: int in range(returns.size() - 1, -1, -1):
		if str(returns[i]["quest"]) == quest_id:
			return returns[i]
	return {}


## The days someone was booked for an attribute test, from the runs.
static func test_days_of(sim: Simulation, adventurer_id: String) -> Array[int]:
	var out: Array[int] = []
	for run: TestRun in sim.runs:
		if run.kind == "test" and run.candidates.has(adventurer_id):
			out.append(run.day_booked)
	return out


## Exchange id -> the day the clerk last overheard it, from what was overheard.
static func heard_exchange_days(sim: Simulation) -> Dictionary:
	var out := {}
	for key: Variant in sim.overheard:
		var exchange_id := str((sim.overheard[key] as Dictionary).get("exchange_id", ""))
		if not exchange_id.is_empty():
			out[exchange_id] = maxi(int(out.get(exchange_id, 0)), int(sim.overheard[key]["day"]))
	return out


## How many times the clerk has overheard each exchange, by its id, for how
## long a written scene is spent (SpentLines, dialog D5).
static func heard_exchange_times(sim: Simulation) -> Dictionary:
	var out := {}
	for key: Variant in sim.overheard:
		var exchange_id := str((sim.overheard[key] as Dictionary).get("exchange_id", ""))
		if not exchange_id.is_empty():
			out[exchange_id] = int(out.get(exchange_id, 0)) + 1
	return out


## Whether the clerk asked this person today to make it up with the other.
static func mediated_today(sim: Simulation, adventurer_id: String, other_id: String) -> bool:
	for event: Dictionary in sim.events.with(adventurer_id, "mediated"):
		if int(event["day"]) == sim.calendar.day and str(event["people"].get(adventurer_id, "")) == "asked" \
				and str(event["people"].get(other_id, "")) == "about":
			return true
	return false
