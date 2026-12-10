class_name VillainArc
extends RefCounted
## The villain across plots (plot P8 brief): the lessons learned at a plot's
## end (VIL-2), agents who don't come back (VIL-3), the hunt that opens once
## the clerk knows enough and the endings that close it (VIL-4, VIL-5), and
## agents' awareness reactions (VIL-6). Static functions taking the
## simulation, called from Plots. No PlotWorld variable of its own: the plot
## the hunt displaces rides in next, then in running.

## The hunt's states (PlotWorld.hunt).
const CLOSED := "closed"
const OPEN := "open"
const CAUGHT := "caught"
const KILLED := "killed"
const ESCAPED := "escaped"
## The endings a hunt result may give (PB138).
const ENDINGS: Array[String] = ["caught", "killed", "escaped"]
## Agent statuses that keep an agent from the desk and from reacting.
const OUT_OF_PLAY: Array[String] = ["caught", "dead", "gone"]
## The plot the hunt displaced, in next and then in running (PB139).
const AFTER_HUNT := "after_hunt"


# ---------------------------------------------------------------------------
# Lessons (VIL-2; PB134, PB135)


## At a plot's end, after the night: each lesson not learned yet that follows
## the result and whose flags hold is learned. Returns their ids.
static func learn(sim: Simulation, plot_id: String, result: String) -> Array[String]:
	var world: PlotWorld = sim.plot_world
	var learned: Array[String] = []
	for lesson: Dictionary in PlotContent.villain(sim.data).get("villain_lessons", []):
		var id := str(lesson["id"])
		if world.lessons.has(id):
			continue
		var after: Array = lesson.get("after_results", [])
		if not after.is_empty() and not after.has(result):
			continue
		if not Plots._flags_hold(world, lesson.get("requires", []), lesson.get("excludes", [])):
			continue
		for flag: Variant in lesson.get("sets", []):
			Plots._set_flag(world, str(flag), sim.calendar.day)
		world.lessons.append(id)
		learned.append(id)
		Plots._event(sim, "lesson_learned", {"plot": plot_id, "lesson": id})
	return learned


# ---------------------------------------------------------------------------
# Agents (VIL-3; PB136, PB137)


static func _agent(sim: Simulation, id: String) -> Dictionary:
	for agent: Dictionary in PlotContent.villain(sim.data).get("agents", []):
		if str(agent["id"]) == id:
			return agent
	return {}


## At a plot's end: an agent still active who doesn't return is gone.
static func agents_after(sim: Simulation) -> void:
	var world: PlotWorld = sim.plot_world
	for agent: Dictionary in PlotContent.villain(sim.data).get("agents", []):
		var id := str(agent["id"])
		if str(world.agents.get(id, "")) == "active" and not bool(agent.get("returns", true)):
			world.agents[id] = "gone"


## Why an agent can't come to the desk, or "": caught, dead or gone.
static func out_of_play(sim: Simulation, agent_id: String) -> String:
	var status := str((sim.plot_world as PlotWorld).agents.get(agent_id, ""))
	return status if OUT_OF_PLAY.has(status) else ""


# ---------------------------------------------------------------------------
# The hunt (VIL-4, VIL-5; PB138 to PB140)


## The key of a fact the hunt needs: a plot's when one has it, else the
## villain's or an agent's.
static func need_key(data: GameData, fact_id: String) -> String:
	for plot: Dictionary in data.plots:
		var key := PlotContent.fact_key(data, str(plot["id"]), fact_id)
		if not key.begins_with("villain/"):
			return key
	return "villain/%s" % fact_id


## Each morning, before a plot starts: while the hunt is closed, it opens
## when the clerk knows every fact it needs; open between plots, it takes
## the place of the plot waiting to start.
static func morning(sim: Simulation) -> void:
	var world: PlotWorld = sim.plot_world
	var hunt := PlotContent.hunt_plot(sim.data)
	if hunt.is_empty():
		return
	if world.hunt == CLOSED:
		var needs: Array = PlotContent.villain(sim.data).get("hunt", {}).get("needs", [])
		if needs.is_empty():
			return
		for fact: Variant in needs:
			if not CaseNotes.knows(sim, need_key(sim.data, str(fact))):
				return
		world.hunt = OPEN
		Plots._event(sim, "hunt_opened", {"plot": hunt})
	if world.hunt == OPEN and world.running.is_empty() and str(world.next.get("plot", "")) != hunt \
			and not _hunted(world, hunt):
		world.next = _hunt_next(sim, hunt, world.next)


## Whether the hunt has run already.
static func _hunted(world: PlotWorld, hunt: String) -> bool:
	return world.history.any(func(ended: Dictionary) -> bool: return str(ended["plot"]) == hunt) \
		or str(world.running.get("plot", "")) == hunt


static func _hunt_next(sim: Simulation, hunt: String, waiting: Dictionary) -> Dictionary:
	var next := {"plot": hunt, "day": sim.calendar.day + 1, "worse_percent": 0}
	if not waiting.is_empty():
		next[AFTER_HUNT] = waiting.duplicate(true)
	return next


## The plot after one that ended, given the one that follows it as written
## (Plots._next): the hunt, when it is open and has not run, with the
## written one waiting; after the hunt, nothing when the villain is caught or
## killed, else the plot written to follow the hunt or the one that waited.
static func next_after(sim: Simulation, ended: Dictionary, result: String, written: Dictionary) -> Dictionary:
	var world: PlotWorld = sim.plot_world
	var hunt := PlotContent.hunt_plot(sim.data)
	if hunt.is_empty():
		return written
	if str(ended["id"]) == hunt:
		world.hunt = ending_of(ended, result)
		if world.hunt != ESCAPED:
			return {}
		if not written.is_empty():
			return written
		var waited: Dictionary = world.running.get(AFTER_HUNT, {})
		if waited.is_empty():
			return {}
		var next := waited.duplicate(true)
		next["day"] = maxi(int(next["day"]), sim.calendar.day + 1)
		return next
	if world.hunt == OPEN and not _hunted(world, hunt):
		return _hunt_next(sim, hunt, written)
	return written


## A hunt result's ending: caught, killed or escaped (when not written).
static func ending_of(plot: Dictionary, result: String) -> String:
	for each: Dictionary in plot.get("finale", {}).get("results", []):
		if str(each["id"]) == result:
			var ending := str(each.get("ending", ""))
			return ending if ENDINGS.has(ending) else ESCAPED
	return ESCAPED


# ---------------------------------------------------------------------------
# Agent reactions (VIL-6; PB141)


## When the villain's awareness moves: each agent reaction at or under it
## fires once, while its agent is free; the hall hears its hall talk, and its
## effects are applied (WorldEffects; P10).
static func react(sim: Simulation) -> void:
	var world: PlotWorld = sim.plot_world
	for agent: Dictionary in PlotContent.villain(sim.data).get("agents", []):
		var id := str(agent["id"])
		if not out_of_play(sim, id).is_empty():
			continue
		for reaction: Variant in agent.get("reactions", []):
			var level := int((reaction as Dictionary).get("level", 0))
			var key := "%s:%d" % [id, level]
			if level > world.awareness or world.reactions_fired.has(key):
				continue
			world.reactions_fired.append(key)
			for talk: Dictionary in (reaction as Dictionary).get("hall_talk", []):
				PlotResults.add_passing(sim, str(talk["who"]), PlotLines.say(talk["text"], world))
			WorldEffects.apply(sim, (reaction as Dictionary).get("effects", []), str(world.running.get("plot", "")))
			Plots._event(sim, "agent_reacted", {"agent": id, "level": level})
