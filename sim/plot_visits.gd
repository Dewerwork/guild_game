class_name PlotVisits
extends RefCounted
## The villain at the door (plot P6 brief): a visit beat brings the villain
## or one of their agents to the desk, and a caught agent is brought by the
## watch to be questioned once. Modelled on the kin visit (KinVisits): they
## wait at the counter, the clerk hears them out in the talk view (VisitTalk),
## and one nobody hears leaves at the day's end.
##
## Each scene is a part of one dialog graph, "plot_visits", made from the
## content (ready(); PB107): a line says its text as its speaker, a choice
## teaches its fact and sets its flags, and the scene ends at the exit, where
## the clerk lets them go or sends someone in the hall after them (VIS-5).
## The chase (VIS-6) is a sum of ratings less levels, with luck from the plot
## stream; its first result reached says what happens.
##
## Static functions taking the simulation, as Plots' are. The visitors at the
## desk are PlotWorld.visits, the agents caught PlotWorld.held. Nothing here
## runs without a plot: with no PlotWorld nobody comes, and ready() adds no
## graph for content with no visits.

## A visit's conversation key: "visit:" and the visit's id.
const KEY := "visit:"
## The graph every scene is part of.
const GRAPH := "plot_visits"
## A held agent's visit id: "held_" and the agent's id.
const HELD := "held_"
## How the clerk sees a visitor who came of their own accord (PB105).
const STRANGER := "A stranger"
## The graph's speakers for a scene line's (VIS-3): narration is the talk
## view's narrator.
const SPEAKERS := {"visitor": "visitor", "clerk": "clerk", "narration": "narrator"}
const NARRATOR := "narrator"
## How a visit can end (plot_visit's answer).
const LET_GO := "let_go"
const CHASED := "chased"
const QUESTIONED := "questioned"
const UNHEARD := "unheard"
## A chase result's harm that kills (PB109): the pursuer is badly hurt and
## dies of it in town. The other harms are the general conditions by name.
const DEAD := "dead"
const BADLY_HURT := "badly_hurt"
## The game's own lines around a written scene (plot P6 brief, 11). Drafts
## for David. The clerk's actions are bracketed, as the talk shows a glance
## at the door.
const LINES := {
	"send": "(Send someone after them.)",
	"let_go": "(Let them go.)",
	"send_one": "(Send %s.)",
	"brought": "The watch bring {visitor} to the desk in irons, to be asked what they know.",
	"done": "Take them back to the cells.",
	"unheard": "A stranger waited at the desk all day, and left.",
}


# ---------------------------------------------------------------------------
# The graph (PB107)


## Puts the plot_visits graph among the dialogs, made from the content: every
## plot's visit scenes and every agent's questioning. Made again each time,
## so it is always the content's. With plots off, or no visits and no
## questioning written, nothing is added, and a game without plots has the
## dialogs it had.
static func ready(data: GameData) -> void:
	if data.tuning == null or not bool(data.tuning.value("plots.enabled")):
		return
	PlotFinale.ready(data)
	var nodes := graph_nodes(data)
	if nodes.is_empty():
		return
	if data.dialogs.is_read_only():
		data.dialogs = data.dialogs.duplicate()
	data.dialogs[GRAPH] = DialogScript.from_dict({"start": "rest", "hub": "rest", "player": "clerk", "nodes": nodes},
		GRAPH)


## The graph's nodes: "<plot>/<beat>/..." for a visit, "held/<agent>/..."
## for a questioning, and "rest", which nothing reaches. {} for none.
static func graph_nodes(data: GameData) -> Dictionary:
	var nodes := {}
	for plot: Dictionary in data.plots:
		for beat: Variant in plot.get("beats", []):
			if beat is Dictionary and str((beat as Dictionary).get("kind", "")) == "visit" \
					and (beat as Dictionary).get("visit") is Dictionary:
				_visit_nodes(nodes, "%s/%s" % [plot.get("id", ""), beat["id"]], beat["visit"])
	for agent: Variant in PlotContent.villain(data).get("agents", []):
		if agent is Dictionary and not _caught_scene(agent).is_empty():
			_held_nodes(nodes, "held/%s" % agent["id"], _caught_scene(agent))
	if not nodes.is_empty():
		nodes["rest"] = {"next": "end:gone"}
	return nodes


## A visit's scene, then its exit: let them go, or send someone after them.
static func _visit_nodes(nodes: Dictionary, prefix: String, visit: Dictionary) -> void:
	var exit_node := prefix + "/exit"
	_scene_nodes(nodes, prefix, _list(visit.get("scene")), exit_node)
	var exit: Dictionary = visit.get("exit", {}) if visit.get("exit") is Dictionary else {}
	var let_go: Dictionary = exit.get("let_go", {}) if exit.get("let_go") is Dictionary else {}
	nodes[exit_node] = {"say": _said(NARRATOR, exit.get("text", "")), "choices": [
		{"id": prefix + "/chase", "text": LINES["send"], "requires": [{"can_chase": true}], "next": prefix + "/send"},
		{"id": prefix + "/let_go", "text": LINES["let_go"], "effects": [{"let_go": true}], "next": prefix + "/gone"}]}
	nodes[prefix + "/send"] = {"choices": [
		{"id": prefix + "/let_go_after_all", "text": LINES["let_go"], "effects": [{"let_go": true}],
			"next": prefix + "/gone"}]}
	nodes[prefix + "/gone"] = {"say": _said(NARRATOR, let_go.get("text", "")), "next": "end:" + LET_GO}
	nodes[prefix + "/chased"] = {"say": [{"speaker": NARRATOR, "text": "{chase_text}"}], "next": "end:" + CHASED}


## A held agent's questioning: brought in, the scene, then taken back.
static func _held_nodes(nodes: Dictionary, prefix: String, scene: Array) -> void:
	var done := prefix + "/done"
	var first := _scene_nodes(nodes, prefix, scene, done)
	nodes[prefix + "/in"] = {"say": [{"speaker": NARRATOR, "text": LINES["brought"]}], "next": first}
	nodes[done] = {"choices": [{"id": done, "text": LINES["done"], "effects": [{"questioned": true}],
		"next": "end:" + QUESTIONED}]}


## A scene's lines as nodes: each says its text as its speaker; a line with
## choices offers them, each teaching its fact and setting its flags; a line
## or choice with no next goes on to after. The first line's node, or after.
static func _scene_nodes(nodes: Dictionary, prefix: String, scene: Array, after: String) -> String:
	var first := after
	for line: Variant in scene:
		if not line is Dictionary:
			continue
		var id := "%s/line/%s" % [prefix, line.get("id", "")]
		if first == after:
			first = id
		var node := {"say": _said(str(SPEAKERS.get(str(line.get("speaker", "")), NARRATOR)), line.get("text", ""))}
		var choices := _list(line.get("choices"))
		if choices.is_empty():
			node["next"] = _to(prefix, line.get("next", ""), after)
		else:
			var out: Array = []
			for i: int in choices.size():
				var choice: Dictionary = choices[i] if choices[i] is Dictionary else {}
				var effects: Array = []
				if not str(choice.get("reveals", "")).is_empty():
					effects.append({"reveal": str(choice["reveals"])})
				var flags := _list(choice.get("flags"))
				if not flags.is_empty():
					effects.append({"set_flags": flags.map(func(flag: Variant) -> String: return str(flag))})
				out.append({"id": "%s/%d" % [id, i + 1], "text": str(choice.get("text", "")), "effects": effects,
					"next": _to(prefix, choice.get("next", ""), after)})
			node["choices"] = out
		nodes[id] = node
	return first


static func _said(speaker: String, text: Variant) -> Array:
	return [{"speaker": speaker, "text": str(text)}] if not str(text).strip_edges().is_empty() else []


static func _to(prefix: String, next: Variant, after: String) -> String:
	return "%s/line/%s" % [prefix, next] if not str(next).is_empty() else after


static func _list(value: Variant) -> Array:
	return value if value is Array else []


## An agent's written questioning, or [].
static func _caught_scene(agent: Dictionary) -> Array:
	var caught: Variant = agent.get("if_caught")
	return _list((caught as Dictionary).get("scene")) if caught is Dictionary else []


# ---------------------------------------------------------------------------
# Coming to the desk (6.1, 6.4)


## Whether a visit beat's visitor will come today (PB104): its when holds,
## the villain's awareness at least its awareness_at_least and every flag
## of its set. The day, the route, requires and excludes are Plots' checks.
static func may_come(sim: Simulation, beat: Dictionary) -> bool:
	return why_waiting(sim, beat).is_empty()


## Why a visit beat's visitor has not come, for the inspector, or "".
static func why_waiting(sim: Simulation, beat: Dictionary) -> String:
	var world: PlotWorld = sim.plot_world
	if not VillainArc.out_of_play(sim, str((beat.get("visit", {}) as Dictionary).get("visitor", ""))).is_empty():
		return "the visitor is gone"
	var when: Dictionary = (beat.get("visit", {}) as Dictionary).get("when", {})
	var at_least := int(when.get("awareness_at_least", 0))
	if world.awareness < at_least:
		return "the visit waits for awareness %d%%" % at_least
	for flag: Variant in _list(when.get("flags")):
		if not world.has_flag(str(flag)):
			return "the visit waits for the flag %s" % flag
	return ""


## A visit beat has appeared: its visitor comes to the desk and waits at the
## counter, their opening lines already said (as a kin visit's). An agent
## seen for the first time becomes active.
static func arrive(sim: Simulation, plot: Dictionary, beat: Dictionary) -> void:
	var world: PlotWorld = sim.plot_world
	var visitor := str((beat["visit"] as Dictionary).get("visitor", ""))
	var id := str(beat["id"])
	world.visits[id] = {"plot": str(plot["id"]), "beat": id, "agent": "", "visitor": visitor, "day": sim.calendar.day}
	if str(world.agents.get(visitor, "")) == "unseen":
		world.agents[visitor] = "active"
	var scene := _list((beat["visit"] as Dictionary).get("scene"))
	var prefix := "%s/%s" % [plot["id"], id]
	var first := "%s/line/%s" % [prefix, (scene[0] as Dictionary).get("id", "")] if not scene.is_empty() else prefix + "/exit"
	_open(sim, id, first)


## An agent is caught, by a chase or a band (VIS-7, RUN-11): the watch holds
## them, to be questioned from tomorrow. Once.
static func caught(sim: Simulation, agent_id: String) -> void:
	var world: PlotWorld = sim.plot_world
	if world == null or world.held.has(agent_id):
		return
	world.held[agent_id] = {"day": sim.calendar.day, "questioned": false,
		"plot": str(world.running.get("plot", ""))}


## Each morning: an agent caught before today is brought to the desk by the
## watch when their questioning is written, or gives their if_caught facts
## at once when it is not (VIS-8; PB111, PB112).
static func morning(sim: Simulation) -> void:
	var world: PlotWorld = sim.plot_world
	var ids := world.held.keys()
	ids.sort()
	for agent_id: Variant in ids:
		var held: Dictionary = world.held[agent_id]
		if bool(held.get("questioned", false)) or int(held.get("day", 0)) >= sim.calendar.day \
				or world.visits.has(HELD + str(agent_id)):
			continue
		var record := PlotContent.agent(sim.data, str(agent_id))
		if _caught_scene(record).is_empty():
			_give_facts(sim, str(agent_id))
			continue
		world.visits[HELD + str(agent_id)] = {"plot": str(held.get("plot", "")), "beat": "", "agent": str(agent_id),
			"visitor": str(agent_id), "day": sim.calendar.day}
		_open(sim, HELD + str(agent_id), "held/%s/in" % agent_id)


## The conversation for a visit, started at its first node.
static func _open(sim: Simulation, id: String, first: String) -> void:
	ready(sim.data)
	var key := KEY + id
	var talk := Conversation.new(sim.data.dialogs[GRAPH], key, "%d|%s|%d" % [sim.rng_seed, key, sim.calendar.day])
	sim.conversations[key] = talk
	talk.start(sim._context_for(key), first)


## The context for a visitor at the desk, or null once they have gone.
static func context(sim: Simulation, key: String, conversation: Conversation) -> Object:
	if key.begins_with(PlotFinale.KEY):
		return PlotFinale.context(sim, key, conversation)
	var world: PlotWorld = sim.plot_world
	if world == null or not world.visits.has(key.trim_prefix(KEY)):
		return null
	return VisitTalk.new(sim, key.trim_prefix(KEY), conversation)


# ---------------------------------------------------------------------------
# What the clerk does (6.2, 6.3)


## How the clerk sees the visitor: a caught agent by name, anyone else as a
## stranger (PB105).
static func shown_name(sim: Simulation, id: String) -> String:
	var visit: Dictionary = (sim.plot_world as PlotWorld).visits.get(id, {})
	var agent_id := str(visit.get("agent", ""))
	if agent_id.is_empty():
		return STRANGER
	return str(PlotContent.agent(sim.data, agent_id).get("name", STRANGER))


## A scene's choice teaches its fact (VIS-3; PB108): at reported, seen at the
## desk, from the visit; a questioning's, questioned, from the agent held.
static func reveal(sim: Simulation, id: String, fact_id: String) -> void:
	var visit: Dictionary = (sim.plot_world as PlotWorld).visits.get(id, {})
	if visit.is_empty():
		return
	var key := PlotContent.fact_key(sim.data, str(visit["plot"]), fact_id)
	if str(visit["agent"]).is_empty():
		CaseNotes.learn(sim, key, CaseNotes.SAW, "visit:%s:%s" % [visit["plot"], visit["beat"]], "reported")
	else:
		CaseNotes.learn(sim, key, CaseNotes.QUESTIONED, "held:%s" % visit["agent"], "reported")


## A scene's choice sets its flags.
static func set_flags(sim: Simulation, flags: Variant) -> void:
	for flag: Variant in _list(flags):
		Plots._set_flag(sim.plot_world, str(flag), sim.calendar.day)


## The clerk lets them go: the let-go flags, and they leave.
static func let_go(sim: Simulation, id: String) -> void:
	var exit := _exit(sim, id)
	set_flags(sim, (exit.get("let_go", {}) as Dictionary).get("flags", []) if exit.get("let_go") is Dictionary else [])
	_leave(sim, id, LET_GO)


## Whether someone can be sent after the visitor: a chase is written, a
## candle is left for it, and someone is in the hall.
static func can_chase(sim: Simulation, id: String) -> bool:
	var visit: Dictionary = (sim.plot_world as PlotWorld).visits.get(id, {})
	if visit.is_empty() or not str(visit["agent"]).is_empty() or _list(_chase(sim, id).get("results")).is_empty():
		return false
	return sim.calendar.slots_left >= sim.tuning.get_int("slot_costs.chase") and not in_hall(sim).is_empty()


## Who could be sent (PB114): on the roster, free to sit in the hall (in
## town, debriefed, not badly hurt or resting), and in the hall room, not a
## bed or an exam. In roster order.
static func in_hall(sim: Simulation) -> Array[Adventurer]:
	var out: Array[Adventurer] = []
	for adventurer: Adventurer in sim.adventurers:
		if adventurer.on_roster and adventurer.can_sit() and not adventurer.in_bed and sim.room_of(adventurer) == "hall":
			out.append(adventurer)
	return out


## The choices at the send step: one per adventurer in the hall.
static func send_choices(sim: Simulation, id: String) -> Array:
	var visit: Dictionary = (sim.plot_world as PlotWorld).visits.get(id, {})
	var out: Array = []
	if visit.is_empty() or not can_chase(sim, id):
		return out
	var prefix := "%s/%s" % [visit["plot"], visit["beat"]]
	for adventurer: Adventurer in in_hall(sim):
		out.append({"id": "send:%s" % adventurer.id, "text": LINES["send_one"] % adventurer.name,
			"effects": [{"chase": adventurer.id}], "next": prefix + "/chased"})
	return out


## The chase (VIS-6; plot P6 brief, 6.3): stamped, then the margin, the
## result reached, and what it does. Returns the result's text, or "" when
## the chase could not be run.
static func chase(sim: Simulation, id: String, pursuer_id: String) -> String:
	var world: PlotWorld = sim.plot_world
	var visit: Dictionary = world.visits.get(id, {})
	var pursuer := sim.find_adventurer(pursuer_id)
	if visit.is_empty() or pursuer == null or not in_hall(sim).has(pursuer) or not can_chase(sim, id):
		return ""
	if not sim._stamp("chase"):
		return ""
	var plot := PlotContent.plot(sim.data, str(visit["plot"]))
	var beat := PlotContent.beat(plot, str(visit["beat"]))
	var the_chase := _chase(sim, id)
	var rng := RandomNumberGenerator.new()
	rng.seed = ("%d|plot:%s:%d:%s" % [sim.rng_seed, plot["id"], int(world.running.get("start_day", 0)),
		"chase:%s" % beat["id"]]).hash()
	var margin := margin_of(sim.data, pursuer, _list(the_chase.get("tests"))) + rng.randi_range(-2, 2)
	var results := _list(the_chase.get("results"))
	var index := result_for(results, margin)
	var result: Dictionary = results[index]
	harm(sim, pursuer, str(result.get("harm", "")), rng, "chase:%s" % beat["id"])
	var fact_id := str(result.get("fact", ""))
	if not fact_id.is_empty():
		CaseNotes.learn(sim, PlotContent.fact_key(sim.data, str(plot["id"]), fact_id), CaseNotes.SAW, pursuer.id,
			"reported")
	if not str(result.get("item", "")).strip_edges().is_empty():
		sim._store(PlotContent.chase_find_id(str(plot["id"]), str(beat["id"]), index), "sound", "desk")
	var flags: Array = _list(result.get("flags")) + _list(the_chase.get("flags"))
	var visitor := str(visit["visitor"])
	var status := str(result.get("agent_status", ""))
	var band := {"flags": flags, "tracks": result.get("tracks", {}), "awareness": 0, "agent_status": {},
		"hall_talk": []}
	if not status.is_empty() and visitor != str(PlotContent.villain(sim.data).get("id", "")):
		band["agent_status"] = {visitor: status}
	PlotResults.apply_effects(sim, plot, beat, band)
	Plots._event(sim, "plot_chase", {"plot": plot["id"], "beat": beat["id"], "pursuer": pursuer.id, "margin": margin,
		"result": index})
	sim._log("Sent %s after the stranger." % pursuer.name)
	_leave(sim, id, CHASED)
	return str(result.get("text", ""))


## The chase's margin before luck: over its tests, the pursuer's rating less
## the level (VIS-6).
static func margin_of(data: GameData, pursuer: Adventurer, tests: Array) -> int:
	var margin := 0
	for test: Variant in tests:
		if test is Dictionary:
			margin += PlotResults.rating_in(data, pursuer, str(test.get("skill", ""))) - int(test.get("level", 0))
	return margin


## The index of the result a margin reaches: the first, best first, whose
## min_margin it reaches; the last when it reaches none.
static func result_for(results: Array, margin: int) -> int:
	for i: int in results.size():
		if margin >= int((results[i] as Dictionary).get("min_margin", 0)):
			return i
	return results.size() - 1


## Harm in town for the plot (PB109): the general hurt or badly hurt, added
## as a brawl's is; dead, badly hurt and a death in town. A chase's pursuer,
## or someone sent out on the finale's night (PlotFinale). cause is where it
## happened, as the condition records it.
static func harm(sim: Simulation, adventurer: Adventurer, fate: String, rng: RandomNumberGenerator,
		cause: String) -> void:
	if fate.is_empty() or fate == Outcome.FATE_NONE:
		return
	var def := sim.data.condition_def(BADLY_HURT if fate == DEAD else fate)
	if def.is_empty():
		return
	var cond := adventurer.add_condition(def, Conditions.place_for(def, rng), sim.calendar.day, cause)
	if fate == DEAD:
		sim._die_in_town(adventurer, cond)


## The questioning ends: their if_caught facts are given, and they are taken
## back to the cells.
static func questioned(sim: Simulation, id: String) -> void:
	var visit: Dictionary = (sim.plot_world as PlotWorld).visits.get(id, {})
	if visit.is_empty():
		return
	_give_facts(sim, str(visit["agent"]))
	_leave(sim, id, QUESTIONED)


## A held agent's if_caught facts, learned at reported, questioned; once.
static func _give_facts(sim: Simulation, agent_id: String) -> void:
	var world: PlotWorld = sim.plot_world
	var held: Dictionary = world.held.get(agent_id, {})
	if held.is_empty() or bool(held.get("questioned", false)):
		return
	held["questioned"] = true
	var caught: Variant = PlotContent.agent(sim.data, agent_id).get("if_caught")
	var facts := _list((caught as Dictionary).get("facts")) if caught is Dictionary else []
	for fact: Variant in facts:
		CaseNotes.learn(sim, PlotContent.fact_key(sim.data, str(held.get("plot", "")), str(fact)), CaseNotes.QUESTIONED,
			"held:%s" % agent_id, "reported")


## The visitor leaves: off the desk, written as plot_visit.
static func _leave(sim: Simulation, id: String, answer: String) -> void:
	var world: PlotWorld = sim.plot_world
	var visit: Dictionary = world.visits.get(id, {})
	if visit.is_empty():
		return
	world.visits.erase(id)
	Plots._event(sim, "plot_visit", {"plot": visit["plot"], "beat": visit["beat"], "visitor": visit["visitor"],
		"answer": answer})


static func _exit(sim: Simulation, id: String) -> Dictionary:
	var visit: Dictionary = (sim.plot_world as PlotWorld).visits.get(id, {})
	var beat := PlotContent.beat(PlotContent.plot(sim.data, str(visit.get("plot", ""))), str(visit.get("beat", "")))
	var exit: Variant = (beat.get("visit", {}) as Dictionary).get("exit")
	return exit if exit is Dictionary else {}


static func _chase(sim: Simulation, id: String) -> Dictionary:
	var found: Variant = _exit(sim, id).get("chase")
	return found if found is Dictionary else {}


# ---------------------------------------------------------------------------
# The day's end and the plot's (6.5)


## At the day's end (DeskVisits.close_desk), a visitor nobody heard walks out
## as if let go (PB113). A held agent stays: the watch brings them back.
static func close_desk(sim: Simulation) -> void:
	var world: PlotWorld = sim.plot_world
	if world == null:
		return
	var ids := world.visits.keys()
	ids.sort()
	for id: Variant in ids:
		if not str((world.visits[id] as Dictionary)["agent"]).is_empty():
			continue
		var talk: Conversation = sim.conversations.get(KEY + str(id))
		if talk != null and not talk.ended:
			talk.finish(UNHEARD)
		var exit := _exit(sim, str(id))
		set_flags(sim, (exit.get("let_go", {}) as Dictionary).get("flags", []) if exit.get("let_go") is Dictionary else [])
		_leave(sim, str(id), UNHEARD)
		sim._carried_log.append(LINES["unheard"])


## A plot has ended: any of its visitors still at the desk are gone.
static func ended(sim: Simulation, plot_id: String) -> void:
	var world: PlotWorld = sim.plot_world
	for id: Variant in world.visits.keys():
		var visit: Dictionary = world.visits[id]
		if str(visit["plot"]) == plot_id and str(visit["agent"]).is_empty():
			var talk: Conversation = sim.conversations.get(KEY + str(id))
			if talk != null and not talk.ended:
				talk.finish("gone")
			_leave(sim, str(id), UNHEARD)


# ---------------------------------------------------------------------------
# The screen and the inspector


## The visitors at the desk, for the screen: {"id", "key", "name": as the
## clerk sees them, "figure": the record's figure}.
static func rows(sim: Simulation) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var world: PlotWorld = sim.plot_world
	if world == null:
		return out
	var ids := world.visits.keys()
	ids.sort()
	for id: Variant in ids:
		var visit: Dictionary = world.visits[id]
		var talk: Conversation = sim.conversations.get(KEY + str(id))
		if talk == null or talk.ended:
			continue
		out.append({"id": str(id), "key": KEY + str(id), "name": shown_name(sim, str(id)),
			"figure": str(PlotContent.visitor(sim.data, str(visit["visitor"])).get("figure", ""))})
	out.append_array(PlotFinale.rows(sim))
	return out


## For F3's plot page: the visitors at the desk and the agents held.
static func debug(sim: Simulation) -> Dictionary:
	var world: PlotWorld = sim.plot_world
	return {"at_desk": world.visits.duplicate(true), "held": world.held.duplicate(true)}
