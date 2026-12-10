class_name Plots
extends RefCounted
## The plot runner (plot build brief, section 12): the villain's plot moving
## underneath the ordinary job, unseen. Each morning it starts a plot when one
## is due, closes the windows of beats nobody answered, chooses each track's
## route, turns the stage, sets the finale and lets beats appear (a visit
## beat brings its visitor to the desk: PlotVisits); each week
## the routes in use grow their tracks and the plot places its ripples
## (Ripples); on the finale's night the night is played at the desk
## (PlotFinale), and at the day's end what is left of it is played out and the
## next plot is chosen.
##
## Static functions taking the simulation, called only from Simulation's
## step bodies, so no declaration loop reaches Simulation. Every table is in
## PlotWorld (Simulation.plot_world); the fallen places are the town's
## (Places.fall). Each step returns at once with plots.enabled off or no
## plots in the data, so a game without them plays exactly as before.

## A day not known yet.
const NO_DAY := -1
## The band a slip nobody took resolves as.
const IGNORED := "ignored"
## Why a track's route changed.
const BLOCKED := "blocked"
const DEADLINE := "deadline"


## Whether the runner runs at all.
static func runs(sim: Simulation) -> bool:
	return bool(sim.tuning.value("plots.enabled")) and not sim.data.plots.is_empty()


# ---------------------------------------------------------------------------
# The clock


## Each morning, before the desk opens (12.2, 12.3).
static func morning(sim: Simulation) -> void:
	if not runs(sim):
		return
	if sim.plot_world == null:
		var first := PlotContent.first_plot(sim.data)
		if first.is_empty():
			return
		sim.plot_world = PlotWorld.made_for(PlotContent.villain(sim.data))
		_start(sim, first, 0)
	var world: PlotWorld = sim.plot_world
	VillainArc.morning(sim)
	if world.running.is_empty() and not world.next.is_empty() and sim.calendar.day >= int(world.next["day"]):
		var next := world.next
		world.next = {}
		_start(sim, str(next["plot"]), int(next["worse_percent"]))
		if next.has(VillainArc.AFTER_HUNT):
			world.running[VillainArc.AFTER_HUNT] = next[VillainArc.AFTER_HUNT]
	PlotVisits.morning(sim)
	WorldEffects.morning(sim)
	if world.running.is_empty():
		Causes.morning(sim)
		return
	var plot := PlotContent.plot(sim.data, str(world.running["plot"]))
	Ripples.morning(sim)
	_close_windows(sim, plot)
	_choose_routes(sim, plot)
	_tick_clocks(sim, plot)
	_turn_stage(sim, plot)
	if (world.running["finale"] as Dictionary).is_empty():
		_maybe_set_finale(sim, plot)
	if (world.running["finale"] as Dictionary).is_empty():
		_anchor_and_draw(sim, plot)
		_appear(sim, plot)
	PlotFinale.morning(sim, plot)
	PlotResults.morning(sim)
	Causes.morning(sim)


## Each morning, a clock (DES-4a; PB67) adds its growth, so that it fills on
## the morning of its day: a clock of threshold 164 and growth 1 on a plot
## started on day 1 fills on day 164, whatever the clerk does. A week's growth
## would fill it only on a week's end.
static func _tick_clocks(sim: Simulation, plot: Dictionary) -> void:
	var running: Dictionary = (sim.plot_world as PlotWorld).running
	for track: Dictionary in plot["tracks"]:
		if PlotContent.is_clock(track):
			var state: Dictionary = running["tracks"][track["id"]]
			_add_to_track(state, str(state["route"]), int(track["routes"][0].get("growth", 0)))


## At each week's end (12.4): each track's route in use but a clock's adds its
## growth, then the stage's ripples are placed (plot P5 brief, 6.1).
static func week(sim: Simulation) -> void:
	if not runs(sim) or sim.plot_world == null:
		return
	var running: Dictionary = (sim.plot_world as PlotWorld).running
	if running.is_empty() or not (running["finale"] as Dictionary).is_empty():
		return
	var plot := PlotContent.plot(sim.data, str(running["plot"]))
	for track: Dictionary in plot["tracks"]:
		if PlotContent.is_clock(track):
			continue
		var state: Dictionary = running["tracks"][track["id"]]
		var growth := int(_route(track, str(state["route"])).get("growth", 0))
		if growth > 0:
			_add_to_track(state, str(state["route"]), growth)
	Ripples.place(sim, plot)


## Each night, last (12.6, 12.7): on the finale's night, what is left of the
## night is played out (PlotFinale.settle), then the plot ends and the next is
## chosen.
static func night(sim: Simulation) -> void:
	if not runs(sim) or sim.plot_world == null:
		return
	var running: Dictionary = (sim.plot_world as PlotWorld).running
	if running.is_empty() or (running["finale"] as Dictionary).is_empty():
		return
	if int(running["finale"]["night"]) != sim.calendar.day:
		return
	var plot := PlotContent.plot(sim.data, str(running["plot"]))
	_end(sim, plot, PlotFinale.settle(sim, plot))


# ---------------------------------------------------------------------------
# Starting and ending


## Starts a plot this morning (12.2): its tracks filled to the worse share on
## their first routes.
static func _start(sim: Simulation, plot_id: String, worse_percent: int) -> void:
	var world: PlotWorld = sim.plot_world
	var plot := PlotContent.plot(sim.data, plot_id)
	var day := sim.calendar.day
	var tracks := {}
	for track: Dictionary in plot["tracks"]:
		var first_route := str(track["routes"][0]["id"])
		var value := int(track["threshold"]) * worse_percent / 100
		tracks[track["id"]] = {"value": value, "by_route": {first_route: value} if value > 0 else {}, "route": "",
			"route_day": day}
	var beats := {}
	for beat: Dictionary in plot["beats"]:
		beats[beat["id"]] = {"anchor_day": NO_DAY, "day": NO_DAY, "appeared": NO_DAY, "slips": {}}
	world.running = {"plot": plot_id, "start_day": day, "worse_percent": worse_percent, "tracks": tracks,
		"progress": 0, "best_progress": 0, "stage": str(plot["stages"][0]["id"]), "stage_day": day, "beats": beats,
		"groups": {}, "flags_set": [], "finale": {}}
	var routes := {}
	for track: Dictionary in plot["tracks"]:
		var state: Dictionary = tracks[track["id"]]
		state["route"] = _active_route(sim, plot, track)
		routes[track["id"]] = state["route"]
	PlotDesk.withdraw(sim, plot)
	_event(sim, "plot_started", {"plot": plot_id, "worse_percent": worse_percent, "routes": routes})
	WorldEffects.stage_changed(sim, plot, "", str(world.running["stage"]))


## The plot ends (12.7): open slips nobody sent resolve as ignored without
## their track changes, the villain learns its lessons and agents who don't
## return are gone (VillainArc), the history is written, what the plot
## withdrew from the intake is given back, and the next plot is chosen: the
## hunt, when it is open.
static func _end(sim: Simulation, plot: Dictionary, outcome: Dictionary) -> void:
	var world: PlotWorld = sim.plot_world
	var running := world.running
	var day := sim.calendar.day
	for beat: Dictionary in plot["beats"]:
		if int(running["beats"][beat["id"]]["appeared"]) == NO_DAY:
			continue
		for slip: Dictionary in beat["slips"]:
			if not (running["beats"][beat["id"]]["slips"] as Dictionary).has(slip["id"]) \
					and not PlotDesk.sent(sim, plot, beat, slip):
				_resolve_ignored(sim, plot, beat, slip, false)
	var lessons := VillainArc.learn(sim, str(plot["id"]), str(outcome["result"]))
	VillainArc.agents_after(sim)
	world.history.append({"plot": plot["id"], "start_day": running["start_day"], "end_day": day,
		"result": outcome["result"], "places_lost": outcome["places_lost"], "flags": running["flags_set"].duplicate(),
		"lessons": lessons, "people": outcome.get("people", {})})
	world.next = VillainArc.next_after(sim, plot, str(outcome["result"]), _next(sim, plot, str(outcome["result"])))
	world.running = {}
	Ripples.ended(sim, str(plot["id"]))
	WorldEffects.ended(sim, str(plot["id"]))
	PlotVisits.ended(sim, str(plot["id"]))
	PlotDesk.give_back(sim)
	_event(sim, "plot_ended", {"plot": plot["id"], "result": outcome["result"], "places_lost": outcome["places_lost"]})


## The plot after this one, its day and how much worse it starts, or {}
## (12.7, PB19 to PB21).
static func _next(sim: Simulation, ended: Dictionary, result: String) -> Dictionary:
	var world: PlotWorld = sim.plot_world
	for plot: Dictionary in sim.data.plots:
		var start: Dictionary = plot["start"]
		if str(start["after"]) != str(ended["id"]) or not _flags_hold(world, start["requires"], start["excludes"]):
			continue
		var days := int(start["gap_days"])
		var worse := 0
		for modifier: Dictionary in start["modifiers"]:
			if _modifier_holds(world, modifier, result):
				days += int(modifier["days"])
				worse += int(modifier["worse_percent"])
		var first_day := sim.calendar.day + 1
		return {"plot": plot["id"], "day": maxi(first_day, first_day + days),
			"worse_percent": mini(worse, sim.tuning.get_int("plots.most_worse_percent"))}
	return {}


static func _modifier_holds(world: PlotWorld, modifier: Dictionary, result: String) -> bool:
	if not str(modifier["result"]).is_empty() and str(modifier["result"]) != result:
		return false
	if world.awareness < int(modifier["awareness_at_least"]):
		return false
	return _flags_hold(world, modifier["flags"], [])


# ---------------------------------------------------------------------------
# Each morning, in order (12.3)


## 1. Windows close: each slip nobody sent resolves as ignored (PB52).
static func _close_windows(sim: Simulation, plot: Dictionary) -> void:
	var running: Dictionary = (sim.plot_world as PlotWorld).running
	for beat: Dictionary in plot["beats"]:
		var state: Dictionary = running["beats"][beat["id"]]
		var appeared := int(state["appeared"])
		if appeared == NO_DAY or (beat["slips"] as Array).is_empty():
			continue
		if sim.calendar.day < appeared + int(beat["window_days"]):
			continue
		for slip: Dictionary in beat["slips"]:
			if not (state["slips"] as Dictionary).has(slip["id"]) and not PlotDesk.sent(sim, plot, beat, slip):
				_resolve_ignored(sim, plot, beat, slip, true)


## 2. Each track's route: the first no flag blocks, or the fallback once the
## deadline has passed.
static func _choose_routes(sim: Simulation, plot: Dictionary) -> void:
	var running: Dictionary = (sim.plot_world as PlotWorld).running
	for track: Dictionary in plot["tracks"]:
		var state: Dictionary = running["tracks"][track["id"]]
		var route := _active_route(sim, plot, track)
		if route == str(state["route"]):
			continue
		var why := DEADLINE if route != _unblocked_route(sim, track) else BLOCKED
		_event(sim, "route_changed", {"plot": plot["id"], "track": track["id"], "from": state["route"], "to": route,
			"why": why})
		state["route"] = route
		state["route_day"] = sim.calendar.day


static func _active_route(sim: Simulation, plot: Dictionary, track: Dictionary) -> String:
	var running: Dictionary = (sim.plot_world as PlotWorld).running
	var deadline := int(plot["deadline_day"])
	if deadline > 0 and plot_day(sim.calendar.day, int(running["start_day"])) > deadline:
		return str(track["routes"].back()["id"])
	return _unblocked_route(sim, track)


## The first route no set flag blocks (the fallback is never blocked).
static func _unblocked_route(sim: Simulation, track: Dictionary) -> String:
	var world: PlotWorld = sim.plot_world
	for route: Dictionary in track["routes"]:
		if not (route["blocked_by"] as Array).any(func(flag: Variant) -> bool: return world.has_flag(str(flag))):
			return str(route["id"])
	return str(track["routes"].back()["id"])


## 3. Progress, and the stage of the highest progress reached.
static func _turn_stage(sim: Simulation, plot: Dictionary) -> void:
	var running: Dictionary = (sim.plot_world as PlotWorld).running
	running["progress"] = progress(plot, running)
	running["best_progress"] = maxi(int(running["best_progress"]), int(running["progress"]))
	var stage := str(running["stage"])
	for each: Dictionary in plot["stages"]:
		if int(each["from_pct"]) <= int(running["best_progress"]):
			stage = str(each["id"])
	if stage == str(running["stage"]):
		return
	var before := str(running["stage"])
	running["stage"] = stage
	running["stage_day"] = sim.calendar.day
	_event(sim, "stage_changed", {"plot": plot["id"], "stage": stage, "progress": running["progress"]})
	WorldEffects.stage_changed(sim, plot, before, stage)


## How far along a plot is: the average over its tracks of each one's share
## of its threshold (no more than all of it), as a whole percent rounded
## down. Worked in whole numbers, so the same everywhere.
static func progress(plot: Dictionary, running: Dictionary) -> int:
	var tracks: Array = plot["tracks"]
	if tracks.is_empty():
		return 0
	var whole := 1
	for track: Dictionary in tracks:
		whole *= int(track["threshold"])
	var sum := 0
	for track: Dictionary in tracks:
		var threshold := int(track["threshold"])
		sum += mini(int(running["tracks"][track["id"]]["value"]), threshold) * (whole / threshold)
	return 100 * sum / (tracks.size() * whole)


## 4. The finale is set the morning every track is full (12.6). The night is
## tonight, or as many days later as the warning facts the clerk knows give,
## and a warning fact known brings a notice (FIN-1, FIN-2).
static func _maybe_set_finale(sim: Simulation, plot: Dictionary) -> void:
	var running: Dictionary = (sim.plot_world as PlotWorld).running
	for track: Dictionary in plot["tracks"]:
		if int(running["tracks"][track["id"]]["value"]) < int(track["threshold"]):
			return
	var night := PlotResults.finale_night(sim, plot)
	running["finale"] = {"set_day": sim.calendar.day, "night": night}
	PlotFinale.compose(sim, plot)
	PlotResults.warn(sim, plot)
	_event(sim, "finale_set", {"plot": plot["id"], "night": night})


## 5. Each beat's day, once its anchor is known: drawn once from its range,
## slid past the tutorial week (PB9, PB10, PB14).
static func _anchor_and_draw(sim: Simulation, plot: Dictionary) -> void:
	var world: PlotWorld = sim.plot_world
	var running := world.running
	for beat: Dictionary in plot["beats"]:
		var state: Dictionary = running["beats"][beat["id"]]
		if int(state["day"]) != NO_DAY:
			continue
		var appear: Dictionary = beat["appear"]
		var flag := str(appear["after_flag"])
		var at_progress := int(appear["at_progress_pct"])
		if not flag.is_empty():
			if not world.has_flag(flag):
				continue
			state["anchor_day"] = int(world.flags[flag])
		elif at_progress > 0:
			if int(running["best_progress"]) < at_progress:
				continue
			state["anchor_day"] = sim.calendar.day
		var range := beat_days(appear["days"], int(running["start_day"]), int(state["anchor_day"]),
			sim.tuning.get_int("onboarding.days") + 1)
		var rng := RandomNumberGenerator.new()
		rng.seed = ("%d|plot:%s:%d:%s" % [sim.rng_seed, plot["id"], running["start_day"], "beat:%s:day" % beat["id"]]).hash()
		state["day"] = rng.randi_range(range[0], range[1])


## A beat's appear.days as game days: plot day d is start_day + d - 1, and
## from an anchor, anchor_day + d. A range beginning before first_day slides
## to begin there, keeping its width.
static func beat_days(days: Array, start_day: int, anchor_day: int, first_day: int) -> Array[int]:
	var low := int(days[0])
	var high := int(days[1])
	var from := start_day + low - 1 if anchor_day == NO_DAY else anchor_day + low
	var to := from + high - low
	if from < first_day:
		to += first_day - from
		from = first_day
	return [from, to]


## 6. Beats appear: their day come, their flags holding, their route in use,
## and no other of their group out; in a group, the lowest priority first.
static func _appear(sim: Simulation, plot: Dictionary) -> void:
	var world: PlotWorld = sim.plot_world
	var running := world.running
	var ready: Array[Dictionary] = []
	for beat: Dictionary in plot["beats"]:
		var state: Dictionary = running["beats"][beat["id"]]
		if int(state["appeared"]) != NO_DAY or int(state["day"]) == NO_DAY or int(state["day"]) > sim.calendar.day:
			continue
		if str(beat["kind"]) == "visit" and not PlotVisits.may_come(sim, beat):
			continue
		if not _flags_hold(world, beat["requires"], beat["excludes"]):
			continue
		var route := str(beat["route"])
		if not route.is_empty():
			var track := PlotContent.track_of_route(plot, route)
			if str(running["tracks"][track]["route"]) != route:
				continue
		ready.append(beat)
	ready.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["priority"]) < int(b["priority"]))
	for beat: Dictionary in ready:
		var group := str(beat["variant_group"])
		if not group.is_empty():
			if (running["groups"] as Dictionary).has(group):
				continue
			running["groups"][group] = beat["id"]
		running["beats"][beat["id"]]["appeared"] = sim.calendar.day
		_event(sim, "beat_appeared", {"plot": plot["id"], "beat": beat["id"], "entry": beat["entry"]})
		if str(beat["kind"]) == "visit":
			PlotVisits.arrive(sim, plot, beat)


# ---------------------------------------------------------------------------
# Bands, flags, tracks and awareness


## A slip nobody took resolves as ignored (12.5): its band, with its track
## changes unless the plot is over, and the line the clerk hears of it
## (PlotDesk.ignored).
static func _resolve_ignored(sim: Simulation, plot: Dictionary, beat: Dictionary, slip: Dictionary,
		with_tracks: bool) -> void:
	PlotResults.apply_band(sim, plot, beat, slip, IGNORED, with_tracks)
	PlotDesk.ignored(sim, plot, beat, slip)


## Adds to a track and to the route's own amount; neither falls below 0.
static func _add_to_track(state: Dictionary, route: String, by: int) -> void:
	state["value"] = maxi(0, int(state["value"]) + by)
	state["by_route"][route] = maxi(0, int((state["by_route"] as Dictionary).get(route, 0)) + by)


## Sets a world flag with its day, once.
static func _set_flag(world: PlotWorld, flag: String, day: int) -> void:
	if world.flags.has(flag):
		return
	world.flags[flag] = day
	if not world.running.is_empty():
		(world.running["flags_set"] as Array).append(flag)


## Adds to the villain's awareness, held between 0 and 100, and fires each
## reaction whose level it reaches for the first time (RUN-12; PB18), the
## villain's and its agents' (VillainArc.react).
static func _add_awareness(sim: Simulation, by: int) -> void:
	var world: PlotWorld = sim.plot_world
	world.awareness = clampi(world.awareness + by, 0, 100)
	for reaction: Dictionary in PlotContent.villain(sim.data).get("awareness", {}).get("reactions", []):
		var level := int(reaction["level"])
		if level <= world.awareness and not world.reactions_fired.has(level):
			world.reactions_fired.append(level)
	VillainArc.react(sim)


static func _flags_hold(world: PlotWorld, requires: Array, excludes: Array) -> bool:
	return requires.all(func(flag: Variant) -> bool: return world.has_flag(str(flag))) \
		and not excludes.any(func(flag: Variant) -> bool: return world.has_flag(str(flag)))


static func _route(track: Dictionary, route_id: String) -> Dictionary:
	for route: Dictionary in track["routes"]:
		if str(route["id"]) == route_id:
			return route
	return {}


## The plot's own day: its start day is plot day 1.
static func plot_day(day: int, start_day: int) -> int:
	return day - start_day + 1


## Writes one of the runner's events: about no one, so nobody remembers it
## and the hall hears nothing, and never told to the clerk (13.3).
static func _event(sim: Simulation, type: String, facts: Dictionary) -> void:
	sim._write_event(type, 1, {}, facts, [], "", false)


# ---------------------------------------------------------------------------
# Saving


## What a save holds of the plots: nothing until a plot has started or a
## place has fallen, so a game without plots saves as before (LOD-4).
static func saved(sim: Simulation) -> Dictionary:
	var out := {}
	if sim.plot_world != null:
		out["plot_world"] = SaveState.write(sim.plot_world)
	if not sim.fallen_places.is_empty():
		out["fallen_places"] = sim.fallen_places.duplicate(true)
	return out


static func loaded(sim: Simulation, saved_game: Dictionary) -> void:
	sim.plot_world = null
	if saved_game.get("plot_world") is Dictionary:
		var world := PlotWorld.new()
		SaveState.read(world, saved_game["plot_world"])
		sim.plot_world = world
		PlotDesk.after_load(sim)
	Causes.after_load(sim)
	sim.fallen_places = (saved_game.get("fallen_places", {}) as Dictionary).duplicate(true)


# ---------------------------------------------------------------------------
# The inspector (13.4)


## The plot page of the F3 inspector, as plain data; {} when the data has no
## plots. Only DebugView reads it.
static func debug(sim: Simulation) -> Dictionary:
	if sim.data.plots.is_empty():
		return {}
	var world: PlotWorld = sim.plot_world
	var the_villain := PlotContent.villain(sim.data)
	var out := {"enabled": bool(sim.tuning.value("plots.enabled")), "day": sim.calendar.day,
		"villain": str(the_villain.get("name", "")), "awareness": 0, "reactions": [], "agents": {}, "hunt": "",
		"plot": {}, "flags": {}, "next": {}, "history": [], "fallen_places": sim.fallen_places.duplicate(true),
		"clerk_knows": [], "effects": WorldEffects.debug(sim)}
	var fired: Array = world.reactions_fired if world != null else []
	for reaction: Dictionary in the_villain.get("awareness", {}).get("reactions", []):
		out["reactions"].append({"level": int(reaction["level"]), "text": str(reaction["text"]),
			"fired": fired.has(int(reaction["level"]))})
	for agent: Dictionary in the_villain.get("agents", []):
		for reaction: Dictionary in agent.get("reactions", []):
			out["reactions"].append({"level": int(reaction["level"]), "text": "%s: %s" % [agent["id"], reaction["text"]],
				"fired": fired.has("%s:%d" % [agent["id"], int(reaction["level"])])})
	if world == null:
		return out
	out.merge({"awareness": world.awareness, "agents": world.agents.duplicate(), "hunt": world.hunt,
		"flags": world.flags.duplicate(), "next": world.next.duplicate(), "history": world.history.duplicate(true)}, true)
	if not world.running.is_empty():
		out["plot"] = _debug_plot(sim, PlotContent.plot(sim.data, str(world.running["plot"])))
	return out


static func _debug_plot(sim: Simulation, plot: Dictionary) -> Dictionary:
	var world: PlotWorld = sim.plot_world
	var running := world.running
	var stage := {}
	for each: Dictionary in plot["stages"]:
		if str(each["id"]) == str(running["stage"]):
			stage = each
	var tracks: Array[Dictionary] = []
	for track: Dictionary in plot["tracks"]:
		var state: Dictionary = running["tracks"][track["id"]]
		var amounts: Array = []
		for route: Dictionary in track["routes"]:
			amounts.append([str(route["id"]), int((state["by_route"] as Dictionary).get(route["id"], 0))])
		amounts.sort_custom(func(a: Array, b: Array) -> bool: return int(a[1]) > int(b[1]))
		tracks.append({"id": track["id"], "name": track["name"], "value": state["value"], "threshold": track["threshold"],
			"route": state["route"], "route_day": state["route_day"], "by_route": amounts})
	var beats: Array[Dictionary] = []
	for beat: Dictionary in plot["beats"]:
		beats.append(_debug_beat(sim, plot, beat))
	return {"id": plot["id"], "name": plot["name"], "start_day": running["start_day"],
		"plot_day": plot_day(sim.calendar.day, int(running["start_day"])), "worse_percent": running["worse_percent"],
		"deadline_day": plot["deadline_day"], "progress": running["progress"], "best_progress": running["best_progress"],
		"stage": running["stage"], "stage_name": str(stage.get("name", "")), "stage_day": running["stage_day"],
		"stage_world": str(stage.get("world", "")), "tells": (plot["tells"] as Array).duplicate(), "tracks": tracks,
		"beats": beats, "groups": (running["groups"] as Dictionary).duplicate(), "finale": (running["finale"] as Dictionary).duplicate(),
		"ripples": Ripples.debug(sim, plot), "visits": PlotVisits.debug(sim),
		"night": (running.get("night", {}) as Dictionary).duplicate(true)}


## One beat for the inspector: its days, whether it is out, and if not, why.
static func _debug_beat(sim: Simulation, plot: Dictionary, beat: Dictionary) -> Dictionary:
	var world: PlotWorld = sim.plot_world
	var running := world.running
	var state: Dictionary = running["beats"][beat["id"]]
	var out := {"id": beat["id"], "kind": beat["kind"], "entry": beat["entry"], "day": state["day"],
		"appeared": state["appeared"], "range": [], "window_closes": NO_DAY, "waiting": "", "slips": []}
	if int(state["day"]) != NO_DAY:
		out["range"] = beat_days(beat["appear"]["days"], int(running["start_day"]), int(state["anchor_day"]),
			sim.tuning.get_int("onboarding.days") + 1)
	if int(state["appeared"]) != NO_DAY:
		if not (beat["slips"] as Array).is_empty():
			out["window_closes"] = int(state["appeared"]) + int(beat["window_days"])
		for slip: Dictionary in beat["slips"]:
			var resolved: Dictionary = (state["slips"] as Dictionary).get(slip["id"], {})
			var band: Dictionary = slip["bands"].get(str(resolved.get("band", "")), {})
			out["slips"].append({"id": slip["id"], "band": str(resolved.get("band", "")),
				"day": int(resolved.get("day", NO_DAY)), "aftermath": str(band.get("aftermath", "")),
				"world": str(band.get("world", ""))})
		return out
	out["waiting"] = _waiting(sim, plot, beat, state)
	return out


## Why a beat has not appeared, in a few words.
static func _waiting(sim: Simulation, plot: Dictionary, beat: Dictionary, state: Dictionary) -> String:
	var world: PlotWorld = sim.plot_world
	var running := world.running
	if not (running["finale"] as Dictionary).is_empty():
		return "the finale is set"
	var group := str(beat["variant_group"])
	if not group.is_empty() and (running["groups"] as Dictionary).has(group):
		return "its group %s went to %s" % [group, running["groups"][group]]
	if int(state["day"]) == NO_DAY:
		var appear: Dictionary = beat["appear"]
		if not str(appear["after_flag"]).is_empty():
			return "waits for the flag %s" % appear["after_flag"]
		return "waits for progress %d%%" % int(appear["at_progress_pct"])
	if int(state["day"]) > sim.calendar.day:
		return "its day is %d" % int(state["day"])
	for flag: Variant in beat["requires"]:
		if not world.has_flag(str(flag)):
			return "needs the flag %s" % flag
	for flag: Variant in beat["excludes"]:
		if world.has_flag(str(flag)):
			return "the flag %s keeps it out" % flag
	var route := str(beat["route"])
	if not route.is_empty() and str(running["tracks"][PlotContent.track_of_route(plot, route)]["route"]) != route:
		return "its route %s is not in use" % route
	return PlotVisits.why_waiting(sim, beat) if str(beat["kind"]) == "visit" else ""
