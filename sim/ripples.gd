class_name Ripples
extends RefCounted
## Ripples (plot P5 brief): the small signs of the villain's work that turn
## up in the ordinary job.
##
## At each week's end the running plot places as many of its active ripples
## as the stage's ripple_cap allows, chosen by weight on the plot stream
## (RIP-1, RIP-2; PB89). How many are active against the cap sets how clear
## they come: faint, clear or plain (RIP-3; PB91). A ripple's track nudge is
## applied when it is placed (RIP-7; PB90). A hall ripple is a stranger's
## line at the counter end from tomorrow; a morning ripple a notice in
## tomorrow's morning; a quest ripple waits for the next ordinary job to come
## to the intake that matches it, and surfaces on that job (RIP-4; PB92,
## PB93): a question on its client's sheet (PlotInterview), a line at its
## debrief and a find in its loot (PlotResults). Each teaches the ripple's
## fact at the clarity's confidence (RIP-6; PB95).
##
## Static functions taking the simulation, called from Plots, DeskVisits,
## PlotInterview and PlotResults, so no declaration loop reaches Simulation.
## Everything is in PlotWorld's ripples, ripples_waiting and ripples_on
## (PB100). With no plot running, nothing here does anything.

## Where a ripple attaches (RIP-4).
const QUEST := "quest"
const HALL := "hall"
const MORNING := "morning"
## A ripple's morning notice, its own paper (PB103).
const NOTICE := "plot_notice"
## The kind of shared line that says who is talking, for gossip that names
## nobody (PB99).
const OVERHEARD := "overheard"
## Said instead when there is no such line.
const SOMEONE := "Talk at the counter end"
## The start of a ripple question's id, and of a gossip line's or a notice's
## source: "ripple:<plot>:<ripple>" (PB97).
const PREFIX := "ripple:"
## A day not known.
const NO_DAY := -1


## A ripple's key in PlotWorld.ripples.
static func key(plot_id: String, ripple_id: String) -> String:
	return "%s:%s" % [plot_id, ripple_id]


## How sure a clarity makes the clerk (RIP-6).
static func confidence(clarity: String) -> String:
	return str(PlotContent.CLARITY_CONFIDENCE.get(clarity, "hearsay"))


## The clarity for a week's pressure, active ÷ cap (RIP-3; PB91): up to 1
## faint, up to 2 clear, over 2 plain.
static func clarity_for(active: int, cap: int) -> String:
	if active <= cap:
		return PlotContent.CLARITIES[0]
	if active <= 2 * cap:
		return PlotContent.CLARITIES[1]
	return PlotContent.CLARITIES[2]


# ---------------------------------------------------------------------------
# Placing (6.1)


## At each week's end, after the routes grow (Plots.week): the stage's cap of
## active ripples placed, chosen by weight, all at the week's clarity.
static func place(sim: Simulation, plot: Dictionary) -> void:
	var world: PlotWorld = sim.plot_world
	var running := world.running
	var cap := int(stage(plot, str(running["stage"])).get("ripple_cap", 0))
	if cap <= 0:
		return
	var pool := active(sim, plot)
	if pool.is_empty():
		return
	var clarity := clarity_for(pool.size(), cap)
	var rng := RandomNumberGenerator.new()
	rng.seed = ("%d|plot:%s:%d:%s" % [sim.rng_seed, plot["id"], running["start_day"],
		"ripple:%d" % sim.calendar.day]).hash()
	for i: int in range(mini(cap, pool.size())):
		var chosen := _by_weight(pool, rng)
		var ripple: Dictionary = pool[chosen]
		pool.remove_at(chosen)
		_placed(sim, plot, ripple, clarity, rng)


## The ripples active now, in the plot's order (RIP-1; PB89): on their
## track's route in use, within their progress, their flags holding, not used
## up, not cooling down, and not placed and waiting already.
static func active(sim: Simulation, plot: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var progress := Plots.progress(plot, (sim.plot_world as PlotWorld).running)
	for ripple: Dictionary in plot.get("ripples", []):
		if is_active(sim, plot, ripple, progress):
			out.append(ripple)
	return out


static func is_active(sim: Simulation, plot: Dictionary, ripple: Dictionary, progress: int) -> bool:
	var world: PlotWorld = sim.plot_world
	var route := str(ripple["route"])
	var track_id := PlotContent.track_of_route(plot, route)
	var tracks: Dictionary = world.running["tracks"]
	if track_id.is_empty() or not tracks.has(track_id) or str(tracks[track_id]["route"]) != route:
		return false
	var span: Array = ripple["progress"]
	if span.size() == 2 and (progress < int(span[0]) or progress > int(span[1])):
		return false
	if not Plots._flags_hold(world, ripple["requires"], ripple["excludes"]):
		return false
	var used: Dictionary = world.ripples.get(key(str(plot["id"]), str(ripple["id"])), {})
	if int(ripple["max_times"]) > 0 and int(used.get("times", 0)) >= int(ripple["max_times"]):
		return false
	if not used.is_empty() and sim.calendar.day - int(used["last_day"]) < int(ripple["cooldown_days"]):
		return false
	return not world.ripples_waiting.any(func(waiting: Dictionary) -> bool:
		return str(waiting["plot"]) == str(plot["id"]) and str(waiting["ripple"]) == str(ripple["id"]))


## A stage of the plot by id, or {}.
static func stage(plot: Dictionary, stage_id: String) -> Dictionary:
	for each: Dictionary in plot["stages"]:
		if str(each["id"]) == stage_id:
			return each
	return {}


## One ripple placed: its nudge, its event, then by where it attaches.
static func _placed(sim: Simulation, plot: Dictionary, ripple: Dictionary, clarity: String,
		rng: RandomNumberGenerator) -> void:
	var world: PlotWorld = sim.plot_world
	var plot_id := str(plot["id"])
	var ripple_id := str(ripple["id"])
	var to := str(ripple["attach"]["to"])
	_nudge(sim, plot, ripple)
	Plots._event(sim, "ripple_placed", {"plot": plot_id, "ripple": ripple_id, "clarity": clarity, "attach": to})
	var waiting := {"plot": plot_id, "ripple": ripple_id, "clarity": clarity, "day": sim.calendar.day, "attach": to}
	match to:
		HALL:
			_surfaced(sim, plot_id, ripple_id)
			var gossip := PlotContent.ripple_surface(ripple, "gossip", clarity)
			if gossip.is_empty():
				return
			var who := str(gossip.get("who", "")).strip_edges()
			if who.is_empty():
				who = _someone(sim, rng)
			PlotResults.add_passing(sim, who, str(gossip["text"]), {"fact": fact_key(sim, plot_id, ripple),
				"confidence": confidence(clarity), "source": source(plot_id, ripple_id)})
		MORNING:
			_surfaced(sim, plot_id, ripple_id)
			world.ripples_waiting.append(waiting)
		_:
			world.ripples_waiting.append(waiting)


## The nudge (RIP-7; PB90): on the ripple's route when it is the track's,
## else on the track's route in use; never a clock's (PB67).
static func _nudge(sim: Simulation, plot: Dictionary, ripple: Dictionary) -> void:
	var running: Dictionary = (sim.plot_world as PlotWorld).running
	for track_id: Variant in ripple["track_nudge"]:
		if not (running["tracks"] as Dictionary).has(track_id) or PlotContent.is_clock(PlotContent.track(plot, str(track_id))):
			continue
		var state: Dictionary = running["tracks"][track_id]
		var route := str(ripple["route"])
		if PlotContent.track_of_route(plot, route) != str(track_id):
			route = str(state["route"])
		Plots._add_to_track(state, route, int(ripple["track_nudge"][track_id]))


## A ripple surfaced today: once more, and cooling down from today.
static func _surfaced(sim: Simulation, plot_id: String, ripple_id: String) -> void:
	var world: PlotWorld = sim.plot_world
	var used: Dictionary = world.ripples.get(key(plot_id, ripple_id), {"times": 0, "last_day": NO_DAY})
	used["times"] = int(used["times"]) + 1
	used["last_day"] = sim.calendar.day
	world.ripples[key(plot_id, ripple_id)] = used


## The index of one ripple drawn by weight.
static func _by_weight(pool: Array[Dictionary], rng: RandomNumberGenerator) -> int:
	var total := 0
	for ripple: Dictionary in pool:
		total += maxi(1, int(ripple["weight"]))
	var roll := rng.randi_range(1, total)
	for i: int in range(pool.size()):
		roll -= maxi(1, int(pool[i]["weight"]))
		if roll <= 0:
			return i
	return pool.size() - 1


## Who says a gossip line that names nobody: one of the shared overheard
## lines (PB99).
static func _someone(sim: Simulation, rng: RandomNumberGenerator) -> String:
	var texts: Array = []
	for line: Variant in sim.data.lines_generic.get("lines", []):
		if line is Dictionary and str((line as Dictionary).get("kind", "")) == OVERHEARD:
			var text: Variant = (line as Dictionary).get("text", [])
			texts.append_array(text if text is Array else [text])
	if texts.is_empty():
		return SOMEONE
	return str(texts[rng.randi_range(0, texts.size() - 1)])


# ---------------------------------------------------------------------------
# Each morning, and the intake (6.2)


## Each morning, before the routes are chosen (Plots.morning): the notices
## placed last night are posted and learned (PB98), and the quest ripples
## whose days have run out lapse, counting nothing (RIP-4).
static func morning(sim: Simulation) -> void:
	var world: PlotWorld = sim.plot_world
	if world.ripples_waiting.is_empty():
		return
	var keep: Array = []
	for waiting: Dictionary in world.ripples_waiting:
		var ripple := PlotContent.ripple(sim.data, str(waiting["plot"]), str(waiting["ripple"]))
		if str(waiting["attach"]) == MORNING:
			_post(sim, waiting, ripple)
		elif not ripple.is_empty() and sim.calendar.day <= int(waiting["day"]) + sim.tuning.get_int("plots.ripple_days"):
			keep.append(waiting)
	world.ripples_waiting = keep


static func _post(sim: Simulation, waiting: Dictionary, ripple: Dictionary) -> void:
	var notice := PlotContent.ripple_surface(ripple, "notice", str(waiting["clarity"]))
	if notice.is_empty():
		return
	sim.notices.append({"type": NOTICE, "title": str(notice.get("title", "")), "text": str(notice["text"])})
	var plot_id := str(waiting["plot"])
	CaseNotes.learn(sim, fact_key(sim, plot_id, ripple), CaseNotes.READ, source(plot_id, str(ripple["id"])),
		confidence(str(waiting["clarity"])))


## An ordinary quest comes to the intake (DeskVisits.receive_slips): the
## first quest ripple waiting since before today that it matches attaches to
## it (PB92), and counts as surfaced.
static func attach(sim: Simulation, quest: Quest) -> void:
	var world: PlotWorld = sim.plot_world
	if world == null or not Plots.runs(sim) or world.ripples_waiting.is_empty() or Quest.is_plot_def(quest.def_id) \
			or world.ripples_on.has(quest.id):
		return
	for i: int in range(world.ripples_waiting.size()):
		var waiting: Dictionary = world.ripples_waiting[i]
		if str(waiting["attach"]) != QUEST or int(waiting["day"]) >= sim.calendar.day:
			continue
		var ripple := PlotContent.ripple(sim.data, str(waiting["plot"]), str(waiting["ripple"]))
		if ripple.is_empty() or not matches(sim, quest, ripple["attach"]):
			continue
		world.ripples_waiting.remove_at(i)
		world.ripples_on[quest.id] = {"plot": waiting["plot"], "ripple": waiting["ripple"],
			"clarity": waiting["clarity"], "settled": false}
		_surfaced(sim, str(waiting["plot"]), str(waiting["ripple"]))
		return


## Whether a quest matches a ripple's attach: every field given (RIP-4).
static func matches(sim: Simulation, quest: Quest, attach_to: Dictionary) -> bool:
	var tags: Array = attach_to.get("tags", [])
	if not tags.is_empty():
		var has: Array = []
		has.append_array(quest.visible_tags)
		has.append_array(quest.hidden_hazards)
		if not tags.any(func(tag: Variant) -> bool: return has.has(str(tag))):
			return false
	var place := str(attach_to.get("place", ""))
	if not place.is_empty() and str(sim.data.quest_def(quest.def_id).get("place", "")) != place:
		return false
	var road := str(attach_to.get("road", ""))
	if not road.is_empty() and quest.road != road:
		return false
	var client := str(attach_to.get("client", ""))
	return client.is_empty() or quest.client_id == client


# ---------------------------------------------------------------------------
# On the job (6.3)


## The ripple on a quest, {"plot", "ripple", "clarity", "settled"}, or {}.
static func on(sim: Simulation, quest: Quest) -> Dictionary:
	if sim.plot_world == null or quest == null:
		return {}
	return (sim.plot_world as PlotWorld).ripples_on.get(quest.id, {})


## The question a ripple on the quest puts on its client's sheet, shaped as a
## slip's question (PlotInterview), or {}: cost 1, never a lie, teaching the
## ripple's fact at its clarity's confidence, of the plot it names.
static func question(sim: Simulation, quest: Quest) -> Dictionary:
	var here := on(sim, quest)
	if here.is_empty():
		return {}
	var ripple := PlotContent.ripple(sim.data, str(here["plot"]), str(here["ripple"]))
	var asked := PlotContent.ripple_surface(ripple, "interview_question", str(here["clarity"]))
	if asked.is_empty():
		return {}
	return {"id": PREFIX + str(here["ripple"]), "topic": str(asked["topic"]), "prompt": str(asked["prompt"]),
		"answer": str(asked["answer"]), "cost": 1, "reveals": str(ripple["fact"]),
		"conf": confidence(str(here["clarity"])), "plot": str(here["plot"])}


## At the debrief of an ordinary job (PlotResults.settle): the ripple's line,
## volunteered by the lead, and its find, held for the desk, joined to what
## the debrief already has (PB93). Once, for the first party that reached
## the job; the find only if they kept their loot.
static func settle(sim: Simulation, party: Party, quest: Quest, parts: Dictionary) -> Dictionary:
	var here := on(sim, quest)
	if here.is_empty() or bool(here["settled"]) or not party.reached_work or PlotDesk.fell_through(party):
		return parts
	var plot_id := str(here["plot"])
	var clarity := str(here["clarity"])
	var ripple := PlotContent.ripple(sim.data, plot_id, str(here["ripple"]))
	if ripple.is_empty():
		return parts
	here["settled"] = true
	var out := parts.duplicate()
	var line := PlotContent.ripple_surface(ripple, "debrief_line", clarity)
	if not line.is_empty() and not party.lead_id.is_empty():
		var said: Array = out.get("plot_observations", [])
		said.append({"who": party.lead_id, "text": str(line["text"]), "fact": fact_key(sim, plot_id, ripple),
			"asked": false, "question": "", "told": false, "learned": false, "confidence": confidence(clarity)})
		out["plot_observations"] = said
	if not PlotContent.ripple_surface(ripple, "loot", clarity).is_empty() and not party.loot_lost:
		var held: Array = out.get("plot_held", [])
		held.append(PlotContent.ripple_find_id(plot_id, str(ripple["id"]), clarity))
		out["plot_held"] = held
	return out


## The key in the case notes of the fact a ripple carries.
static func fact_key(sim: Simulation, plot_id: String, ripple: Dictionary) -> String:
	return CaseNotes.key_for(sim.data, plot_id, str(ripple.get("fact", "")))


## Who a gossip line or a notice is from: the ripple itself (PB97).
static func source(plot_id: String, ripple_id: String) -> String:
	return PREFIX + key(plot_id, ripple_id)


# ---------------------------------------------------------------------------
# The plot's end, and the inspector


## The plot ended (Plots._end): what waits for it is dropped (PB102).
static func ended(sim: Simulation, plot_id: String) -> void:
	var world: PlotWorld = sim.plot_world
	world.ripples_waiting = world.ripples_waiting.filter(func(waiting: Dictionary) -> bool:
		return str(waiting["plot"]) != plot_id)


## For F3's plot page: each ripple, whether it is active, how often it has
## surfaced and when last, and what waits or is on a job.
static func debug(sim: Simulation, plot: Dictionary) -> Dictionary:
	var world: PlotWorld = sim.plot_world
	var progress := Plots.progress(plot, world.running)
	var rows: Array[Dictionary] = []
	for ripple: Dictionary in plot.get("ripples", []):
		var used: Dictionary = world.ripples.get(key(str(plot["id"]), str(ripple["id"])), {})
		rows.append({"id": ripple["id"], "attach": ripple["attach"]["to"], "active": is_active(sim, plot, ripple, progress),
			"times": int(used.get("times", 0)), "last_day": int(used.get("last_day", NO_DAY))})
	var cap := int(stage(plot, str(world.running["stage"])).get("ripple_cap", 0))
	return {"cap": cap, "ripples": rows, "waiting": world.ripples_waiting.duplicate(true),
		"on": world.ripples_on.duplicate(true)}
