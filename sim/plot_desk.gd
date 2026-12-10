class_name PlotDesk
extends RefCounted
## A plot's slips at the desk (plot P3 brief, section 7): the clients of a
## posted beat walking in on its morning, and of an observed beat once the
## clerk knows one of its facts; the ordinary intake kept to the plot's pool
## days, without the quests it withdraws; a slip nobody sent resolving as
## ignored when its window closes, and the line the clerk hears of it; and a
## job that falls through, found out when the party gets there.
##
## Static functions taking the simulation, called from Plots, DeskVisits and
## Simulation, so no declaration loop reaches Simulation (CON-7). A plot
## quest keeps nothing of its own on the Quest: its plot, beat and slip are
## in its def_id (Quest.from_slip; PB49). Every call returns at once without
## a running plot, so a game without plots plays exactly as before.

## The tier of a party whose job fell through (RES-5), and the band and
## ending that go with it.
const FELL_THROUGH := "fell_through"
## A morning notice of a plot's: an ignored slip's line (PB60).
const NOTICE := "plot_word"
## Where an ignored line is said (RUN-9a).
const IN_HALL := "hall"


# ---------------------------------------------------------------------------
# Plot clients at the desk (7.2)


## Each morning, before the ordinary slips (PB50): the slips of a posted beat
## on the morning it appears, and of an observed beat on the first morning
## after the clerk learns one of its facts (PB51), come to the desk. A slip
## already resolved, or already at the desk once, does not come again.
static func receive(sim: Simulation) -> void:
	var plot := _running_plot(sim)
	if plot.is_empty():
		return
	var running: Dictionary = (sim.plot_world as PlotWorld).running
	for beat: Dictionary in plot["beats"]:
		if str(beat["kind"]) != "quest":
			continue
		var state: Dictionary = running["beats"][beat["id"]]
		if int(state["appeared"]) == Plots.NO_DAY or not _due(sim, plot, beat, state):
			continue
		for slip: Dictionary in beat["slips"]:
			var quest_id := Quest.slip_def_id(str(plot["id"]), str(beat["id"]), str(slip["id"]))
			if (state["slips"] as Dictionary).has(slip["id"]) or sim.quests.has(quest_id):
				continue
			_post(sim, plot, beat, slip)


## Whether a beat's slips come to the desk this morning.
static func _due(sim: Simulation, plot: Dictionary, beat: Dictionary, state: Dictionary) -> bool:
	match str(beat["entry"]):
		"posted":
			return int(state["appeared"]) == sim.calendar.day
		"observed":
			var known: Dictionary = (sim.plot_world as PlotWorld).known
			for fact: Dictionary in beat["facts"]:
				var entry: Dictionary = known.get(fact_key(str(plot["id"]), str(fact["id"])), {})
				if not entry.is_empty() and int(entry["day"]) < sim.calendar.day:
					return true
	return false


## One slip walks in: its client drawn with the slip's patience (PB47), and
## greeting the clerk as any client does.
static func _post(sim: Simulation, plot: Dictionary, beat: Dictionary, slip: Dictionary) -> void:
	var quest := Quest.from_slip(str(plot["id"]), str(beat["id"]), slip, sim.data, sim.calendar.day, sim.plot_world)
	var key := Simulation.intake_key(quest.id)
	Interview.draw_client(quest, sim.data, "%d|quest:%s" % [sim.rng_seed, quest.id],
		str(slip["interview"]["patience"]))
	Clients.at_intake(sim, quest)
	sim.quests[quest.id] = quest
	sim.conversations[key] = Conversation.new(sim.data.dialogs["quest_intake"], key, "%d|%s" % [sim.rng_seed, key],
		quest.client_patience)
	sim.intake.append(quest.id)
	Plots._event(sim, "plot_quest_posted", {"plot": plot["id"], "beat": beat["id"], "slip": slip["id"]})
	sim._log("%s, %s, came in and is waiting at the desk." % [quest.client_name, quest.client_about])


## A plot quest rebuilt from its def_id on load, as it was made (7.1), or
## null when its plot, beat or slip is no longer in the data.
static func loaded_quest(sim: Simulation, def_id: String, arrived_day: int) -> Quest:
	var slip := slip_for(sim.data, def_id)
	if slip.is_empty():
		sim._log("A plot job, %s, is no longer in the game's content and was dropped." % def_id)
		return null
	var names := Quest.slip_of(def_id)
	return Quest.from_slip(names[0], names[1], slip, sim.data, arrived_day, _world_on(sim, arrived_day))


## After a save is read: each plot quest's words said again with the plots
## as they were saved, which are read after the quests.
static func after_load(sim: Simulation) -> void:
	if sim.plot_world == null:
		return
	for quest: Quest in sim.quests.values():
		var slip := slip_for(sim.data, quest.def_id)
		if not slip.is_empty():
			quest.client_text = PlotLines.say(slip["client_text"], _world_on(sim, quest.arrived_day))


## The world as it stood on a day: only the flags set by then, so a line
## said again on load says what it said when the quest was made.
static func _world_on(sim: Simulation, day: int) -> PlotWorld:
	if sim.plot_world == null:
		return null
	var then := PlotWorld.new()
	var flags: Dictionary = (sim.plot_world as PlotWorld).flags
	for flag: Variant in flags:
		if int(flags[flag]) <= day:
			then.flags[flag] = flags[flag]
	return then


## The slip a plot quest's def_id names, or {}.
static func slip_for(data: GameData, def_id: String) -> Dictionary:
	var names := Quest.slip_of(def_id)
	if names.is_empty():
		return {}
	var beat := PlotContent.beat(PlotContent.plot(data, names[0]), names[1])
	for slip: Dictionary in beat.get("slips", []):
		if str(slip["id"]) == names[2]:
			return slip
	return {}


## A plot fact's key in the clerk's case notes (9.1): "plot/fact".
static func fact_key(scope: String, fact_id: String) -> String:
	return "%s/%s" % [scope, fact_id]


# ---------------------------------------------------------------------------
# The ordinary intake during a plot (7.3)


## Whether the ordinary intake runs today: always, but while a plot with
## pool days runs, only on one of them (RUN-13; PB64).
static func pool_day(sim: Simulation) -> bool:
	var plot := _running_plot(sim)
	if plot.is_empty() or (plot["pool"] as Array).is_empty():
		return true
	var day := Plots.plot_day(sim.calendar.day, int((sim.plot_world as PlotWorld).running["start_day"]))
	for range: Array in plot["pool"]:
		if int(range[0]) <= day and day <= int(range[1]):
			return true
	return false


## The quests held back from the intake now (PB63).
static func withdrawn(sim: Simulation) -> Array:
	return (sim.plot_world as PlotWorld).withdrawn if sim.plot_world != null else []


## A plot starts: the quests it withdraws leave the pool until it ends.
static func withdraw(sim: Simulation, plot: Dictionary) -> void:
	var world: PlotWorld = sim.plot_world
	world.withdrawn = (plot["withdraws"] as Array).duplicate()
	for def_id: Variant in world.withdrawn:
		sim.quest_pool.erase(str(def_id))


## A plot ends: what it withdrew comes back at the next month's refill.
static func give_back(sim: Simulation) -> void:
	(sim.plot_world as PlotWorld).withdrawn = []


# ---------------------------------------------------------------------------
# A slip nobody sent (7.4, 7.5)


## Whether a slip's quest has been sent at least once: such a slip never
## resolves as ignored (PB52).
static func sent(sim: Simulation, plot: Dictionary, beat: Dictionary, slip: Dictionary) -> bool:
	var quest: Quest = sim.quests.get(Quest.slip_def_id(str(plot["id"]), str(beat["id"]), str(slip["id"])))
	return quest != null and quest.attempts > 0


## A slip resolves as ignored: its quest, if still at the desk or on the
## board, leaves unsent, and the clerk hears its ignored line, as a notice
## this morning or as passing talk from tomorrow (RUN-9a; PB60).
static func ignored(sim: Simulation, plot: Dictionary, beat: Dictionary, slip: Dictionary) -> void:
	var quest_id := Quest.slip_def_id(str(plot["id"]), str(beat["id"]), str(slip["id"]))
	var quest: Quest = sim.quests.get(quest_id)
	if quest != null:
		_close_unsent(sim, quest)
	var line: Dictionary = slip["debrief"]["ignored"]
	var world: PlotWorld = sim.plot_world
	var text := PlotLines.say(line["text"], world)
	if text.strip_edges().is_empty():
		return
	if str(line["where"]) == IN_HALL:
		var day := sim.calendar.day
		world.passing.append({"from_day": day + 1, "until_day": day + sim.tuning.get_int("plots.passing_days"),
			"who": str(line["who"]), "text": text, "heard": false})
		return
	# The slip's title only if it ever came to the desk: the clerk never saw
	# an observed beat's slips until one of its facts was known.
	sim.notices.append({"type": NOTICE, "title": quest.title if quest != null else "", "text": text})


## A plot quest still waiting when its window closes leaves unsent: off the
## desk and the board, as a slip that lapsed.
static func _close_unsent(sim: Simulation, quest: Quest) -> void:
	if not [Quest.Status.IN_TRAY, Quest.Status.POSTED].has(quest.status):
		return
	if sim.intake.has(quest.id):
		(sim.conversations[Simulation.intake_key(quest.id)] as Conversation).finish("expired")
	sim.intake.erase(quest.id)
	sim.board.erase(quest.id)
	sim.desk_slips.erase(quest.id)
	quest.status = Quest.Status.EXPIRED
	sim._current_week().expired += 1
	sim._log("\"%s\" is no longer wanted." % quest.title)


# ---------------------------------------------------------------------------
# Falling through (7.6)


## At dispatch, before the trip is resolved: whether a plot quest falls
## through, on its flags (all set, and at least one) or on its chance, drawn
## on the plot stream for this attempt (RES-5; PB54). Written as
## plot_fell_through when it does.
static func falls_through(sim: Simulation, quest: Quest) -> bool:
	var slip := slip_for(sim.data, quest.def_id)
	if slip.is_empty() or sim.plot_world == null:
		return false
	var rule: Dictionary = slip["fell_through"]
	var world: PlotWorld = sim.plot_world
	var requires: Array = rule["requires"]
	var falls := not requires.is_empty() and requires.all(func(flag: Variant) -> bool: return world.has_flag(str(flag)))
	if not falls and int(rule["chance"]) > 0:
		var rng := RandomNumberGenerator.new()
		rng.seed = ("%d|plot:%s:fell:%s:%d" % [sim.rng_seed, Quest.slip_of(quest.def_id)[0], quest.id,
			quest.attempts + 1]).hash()
		falls = rng.randi_range(1, 100) <= int(rule["chance"])
	if falls:
		var names := Quest.slip_of(quest.def_id)
		Plots._event(sim, "plot_fell_through", {"plot": names[0], "beat": names[1], "slip": names[2]})
	return falls


## The party sent to a job that fell through: they walk there and back in
## its distance each way, at least a day, and come home as they left, with
## nothing done, nothing found and nothing paid (PB54). They never saw the
## work, so the debrief tells nothing of the job.
static func walk_for_nothing(sim: Simulation, quest: Quest, members: Array[Adventurer], kit: Array[String],
		carried: Dictionary) -> Party:
	var party := Party.new()
	party.id = sim._next_party_id
	sim._next_party_id += 1
	party.quest_id = quest.id
	for adventurer: Adventurer in members:
		party.member_ids.append(adventurer.id)
		party.fates[adventurer.id] = Outcome.FATE_NONE
	party.kit = kit.duplicate()
	party.carried = carried
	party.depart_day = sim.calendar.day
	party.talents = Talents.combine(members, sim.data)
	party.tier = {"id": FELL_THROUGH, "name": "Fell through", "completed": false, "returns": true, "late_days": 0,
		"harm": "none", "pay_multiplier": 0.0, "loot": 0}
	party.returns = true
	party.work_days = 0
	party.reached_work = false
	party.return_day = sim.calendar.day + maxi(1, 2 * quest.distance_days)
	party.expected_return_day = Outcome.expected_return_day(sim.calendar.day, quest.distance_days, quest.work_days)
	return party


## Whether a party's job fell through.
static func fell_through(party: Party) -> bool:
	return str(party.tier.get("id", "")) == FELL_THROUGH


## At the debrief of a party whose job fell through: the slip's fell_through
## band, if written, is applied (PB44), and the debrief opens with its
## fell_through ending, in the party's words. {"plot_opening": words}, or {}.
static func debriefed(sim: Simulation, party: Party, quest: Quest) -> Dictionary:
	if not fell_through(party):
		return {}
	var slip := slip_for(sim.data, quest.def_id)
	if slip.is_empty():
		return {}
	var names := Quest.slip_of(quest.def_id)
	var plot := PlotContent.plot(sim.data, names[0])
	if (slip["bands"] as Dictionary).has(FELL_THROUGH) and sim.plot_world != null:
		Plots.apply_band(sim, plot, PlotContent.beat(plot, names[1]), slip, FELL_THROUGH)
	return {"plot_opening": PlotLines.say(slip["debrief"]["endings"][FELL_THROUGH], sim.plot_world)}


# ---------------------------------------------------------------------------


## The running plot's content, or {} when no plot runs.
static func _running_plot(sim: Simulation) -> Dictionary:
	if not Plots.runs(sim) or sim.plot_world == null:
		return {}
	var running: Dictionary = (sim.plot_world as PlotWorld).running
	if running.is_empty():
		return {}
	return PlotContent.plot(sim.data, str(running["plot"]))
