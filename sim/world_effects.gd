class_name WorldEffects
extends RefCounted
## What a plot does to the town (plot P10 brief; EFF-1 to EFF-6): the
## structured effects a stage, a band or an agent's reaction carries, and a
## band's standing. Static functions taking the simulation, called from
## Plots, PlotResults, VillainArc and DeskVisits.
##
## An effect is {"kind", ...}: a road's danger ("road", "danger": ranks), the
## intake's mix ("mix", "tag" or "place", "weight": percent), a posting
## ("posting", "quest": an ordinary quest's id, "days" until it comes in), a
## morning notice ("notice", "text"), or a price ("price"), which waits for
## the market. A road or a mix lasts while its source does: a stage's while
## the stage lasts, a band's or a reaction's until the plot running ends (a
## reaction between plots, until the next one ends). The rest happen once.
## What lasts, and the postings to come, are in PlotWorld.effects.

const ROAD := PlotContent.EFFECT_ROAD
const PRICE := PlotContent.EFFECT_PRICE
const MIX := PlotContent.EFFECT_MIX
const POSTING := PlotContent.EFFECT_POSTING
const NOTICE := PlotContent.EFFECT_NOTICE
## The kinds that last while their source does.
const LASTING: Array[String] = [ROAD, MIX]
## A standing's group for everyone in town.
const TOWN := PlotContent.STANDING_TOWN
## The most a standing moves a view, either way.
const STANDING_MOST := PlotContent.STANDING_MOST
## Who a stage's hall mood is heard from.
const HALL_WHO := "Someone in the hall"


## The source a road's raise is written under.
static func _source(plot_id: String) -> String:
	return "plot:%s" % plot_id


# ---------------------------------------------------------------------------
# Applying


## Applies a list of effects from a source: a stage (stage_id), a band or a
## reaction (stage_id "").
static func apply(sim: Simulation, effects: Array, plot_id: String, stage_id: String = "") -> void:
	var world: PlotWorld = sim.plot_world
	if world == null:
		return
	var day := sim.calendar.day
	for each: Variant in effects:
		if not each is Dictionary:
			continue
		var effect: Dictionary = (each as Dictionary).duplicate(true)
		match str(effect.get("kind", "")):
			ROAD:
				RoadNotes.raise(sim, str(effect.get("road", "")), _source(plot_id), int(effect.get("danger", 0)))
			POSTING:
				world.effects.append({"effect": effect, "plot": plot_id, "stage": "", "day": day,
					"due": day + int(effect.get("days", 0))})
			NOTICE:
				sim.notices.append({"type": PlotDesk.NOTICE, "title": "", "text": PlotLines.say(effect.get("text", ""), world)})
		if LASTING.has(str(effect.get("kind", ""))):
			world.effects.append({"effect": effect, "plot": plot_id, "stage": stage_id, "day": day, "due": -1})


## A band applied (RUN-11): its effects, and its standing.
static func from_band(sim: Simulation, plot_id: String, band: Dictionary) -> void:
	apply(sim, band.get("effects", []), plot_id)
	for standing: Variant in band.get("standing", []):
		if standing is Dictionary:
			move_standing(sim, plot_id, str((standing as Dictionary).get("group", "")), int(standing.get("by", 0)))


## The running plot's stage changed: what the stage before held ends, and
## the new stage's effects and hall mood come.
static func stage_changed(sim: Simulation, plot: Dictionary, before: String, stage_id: String) -> void:
	if not before.is_empty():
		_end_where(sim, func(entry: Dictionary) -> bool: return str(entry["plot"]) == str(plot["id"]) and str(entry["stage"]) == before)
	for stage: Dictionary in plot["stages"]:
		if str(stage["id"]) != stage_id:
			continue
		apply(sim, stage.get("effects", []), str(plot["id"]), stage_id)
		for line: Variant in stage.get("hall_mood", []):
			PlotResults.add_passing(sim, HALL_WHO, str(line))


## A plot ended: everything it held ends, and what a reaction between plots
## held. Postings still to come stay.
static func ended(sim: Simulation, plot_id: String) -> void:
	_end_where(sim, func(entry: Dictionary) -> bool: return str(entry["plot"]) == plot_id or str(entry["plot"]).is_empty())


static func _end_where(sim: Simulation, ends: Callable) -> void:
	var world: PlotWorld = sim.plot_world
	var kept: Array = []
	for entry: Dictionary in world.effects:
		if int(entry["due"]) != -1 or not ends.call(entry):
			kept.append(entry)
			continue
		var effect: Dictionary = entry["effect"]
		if str(effect.get("kind", "")) == ROAD:
			RoadNotes.raise(sim, str(effect.get("road", "")), _source(str(entry["plot"])), -int(effect.get("danger", 0)))
	world.effects = kept


## For the inspector: each effect that lasts, and each posting to come, in
## a line.
static func debug(sim: Simulation) -> Array[String]:
	var out: Array[String] = []
	var world: PlotWorld = sim.plot_world
	if world == null:
		return out
	for entry: Dictionary in world.effects:
		var effect: Dictionary = entry["effect"]
		var what := str(effect.get("kind", ""))
		match what:
			ROAD:
				what = "road %s %+d" % [effect.get("road", ""), int(effect.get("danger", 0))]
			MIX:
				what = "mix %s %+d" % [str(effect.get("tag", "")) if not str(effect.get("tag", "")).is_empty() else str(effect.get("place", "")),
					int(effect.get("weight", 0))]
			POSTING:
				what = "posting %s on day %d" % [effect.get("quest", ""), int(entry["due"])]
		var source := str(entry["plot"]) if not str(entry["plot"]).is_empty() else "between plots"
		if not str(entry["stage"]).is_empty():
			source += ", stage %s" % entry["stage"]
		out.append("%s (%s, from day %d)" % [what, source, int(entry["day"])])
	return out


# ---------------------------------------------------------------------------
# Standing (EFF-4)


## The townsfolk a standing's group names: everyone for "town", those who
## live or work at a place, or one townsperson.
static func group(sim: Simulation, name: String) -> Array[String]:
	var out: Array[String] = []
	for person_id: Variant in sim.town:
		var person: Variant = sim.town[person_id]
		if not person is Townsperson:
			continue
		var townsperson := person as Townsperson
		if name == TOWN or townsperson.id == name or townsperson.lives_at == name or townsperson.works_at == name:
			out.append(townsperson.id)
	out.sort()
	return out


## Moves a group's view of the guild: one plot_standing event, remembered by
## each of them, counting as its by (held to STANDING_MOST either way).
static func move_standing(sim: Simulation, plot_id: String, name: String, by: int) -> void:
	var held := clampi(by, -STANDING_MOST, STANDING_MOST)
	var people := {}
	for person_id: String in group(sim, name):
		people[person_id] = "affected"
	if held == 0 or people.is_empty():
		return
	sim._write_event("plot_standing", 1, people, {"plot": plot_id, "group": name, "by": str(held)}, [], "", false)


# ---------------------------------------------------------------------------
# Each morning, and the intake


## Each morning: the postings due today come in, unless that quest is in
## play already or came in this month.
static func morning(sim: Simulation) -> void:
	var world: PlotWorld = sim.plot_world
	if world == null:
		return
	var kept: Array = []
	for entry: Dictionary in world.effects:
		if int(entry["due"]) < 0 or int(entry["due"]) > sim.calendar.day:
			kept.append(entry)
			continue
		var def_id := str((entry["effect"] as Dictionary).get("quest", ""))
		if not sim.data.quest_def(def_id).is_empty() and not _in_play(sim, def_id):
			sim.quest_pool.erase(def_id)
			DeskVisits.receive_slip(sim, def_id)
	world.effects = kept


static func _in_play(sim: Simulation, def_id: String) -> bool:
	if sim.quests.has(Quest.instance_id(def_id, sim.calendar.month())):
		return true
	for quest: Quest in sim.quests.values():
		if quest.def_id == def_id and [Quest.Status.IN_TRAY, Quest.Status.POSTED, Quest.Status.AWAY].has(quest.status):
			return true
	return false


## The mix in force: [{"tag", "place", "weight"}]. None while the plots
## are paused (plots.enabled off), as the plot waits where it is.
static func mix(sim: Simulation) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var world: PlotWorld = sim.plot_world
	if world == null or not Plots.runs(sim):
		return out
	for entry: Dictionary in world.effects:
		var effect: Dictionary = entry["effect"]
		if str(effect.get("kind", "")) == MIX and int(entry["due"]) == -1:
			out.append({"tag": str(effect.get("tag", "")), "place": str(effect.get("place", "")),
				"weight": int(effect.get("weight", 0))})
	return out


## The index of the next ordinary quest to come in from the pool: drawn
## evenly as ever, or, with a mix in force, each quest weighted 100 plus
## the weights of the mix it matches (EFF-3); with the world seeded, that
## weight is taken in Seeding.weight's percent (SEE-9). One roll either way.
static func pick(sim: Simulation) -> int:
	var size := sim.quest_pool.size()
	var in_force := mix(sim)
	var seeding := Seeding.on(sim.tuning)
	if in_force.is_empty() and not seeding:
		return sim.rng.randi_range(0, size - 1)
	var areas: Array[Vector2i] = []
	if seeding:
		areas = Seeding.plot_areas(sim)
	var weights: Array[int] = []
	var total := 0
	for def_id: String in sim.quest_pool:
		var weight := 100
		var def := sim.data.quest_def(def_id)
		var tags: Array = (def.get("visible_tags", []) as Array) + (def.get("hidden_hazards", []) as Array)
		for each: Dictionary in in_force:
			if (not str(each["tag"]).is_empty() and tags.has(each["tag"])) or \
					(not str(each["place"]).is_empty() and str(def.get("place", "")) == str(each["place"])):
				weight += int(each["weight"])
		if seeding:
			weight = weight * Seeding.weight(sim, def, areas) / 100
		weights.append(maxi(0, weight))
		total += maxi(0, weight)
	if total <= 0:
		return sim.rng.randi_range(0, size - 1)
	var roll := sim.rng.randi_range(0, total - 1)
	for i: int in weights.size():
		roll -= weights[i]
		if roll < 0:
			return i
	return size - 1
