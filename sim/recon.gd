class_name Recon
extends RefCounted
## Recon (plot P9 brief; REC-1 to REC-6): a request of the guild's own aimed
## at a plot job on the board. The clerk names the job and a kind of recon;
## the party goes the job's distance on its road, spends the recon's days
## at the place, and comes back with the facts the slip's checks of that
## kind give to the skill they pool, and perhaps having been seen.
##
## A recon is a PlotWorld.custom entry like any request (Causes), with kind
## "recon", its type and the job's quest id; Causes hands it here at each
## step. Static functions taking the simulation.

## A request's kind when it is a recon.
const KIND := "recon"
## What a party's trip on a recon comes to when they got there.
const SPIED := "spied"
## The kinds of recon, as the form and the slip say them (REC-2). Their ids
## are the keys of a slip's recon days.
const TYPE_WORDS := {"scout": "Scout", "watch": "Watch", "ask_around": "Ask around", "sample": "Bring back a sample",
	"follow": "Follow"}
## What the party says of where they went, by kind (drafts for David).
const WENT := {"scout": "We had a good look round %s.", "watch": "We watched %s as you asked.",
	"ask_around": "We asked around %s.", "sample": "We brought back what we could from %s.",
	"follow": "We kept after whoever came and went at %s."}
const NOTHING_MORE := "Nothing there the job didn't tell you already."
const SEEN := "We were seen, though. Someone had a long look at us on the way out."
## The field skill that keeps a party unseen (REC-4).
const UNSEEN_SKILL := "stealth"


## The kinds of recon, in the slip's order.
static func types() -> Array:
	return (PlotContent.SHAPES["recon_days"] as Dictionary).keys()


## Whether a request's entry is a recon.
static func is_recon(entry: Dictionary) -> bool:
	return str(entry.get("kind", "")) == KIND


# ---------------------------------------------------------------------------
# The form (6.1; PB143, PB144)


## The plot jobs on the board, to be scouted: [{"quest_id", "title",
## "place", "types": [{"type", "name", "days"}]}], in the order they came.
static func jobs(sim: Simulation) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var ids: Array = sim.quests.keys()
	ids.sort_custom(func(a: Variant, b: Variant) -> bool: return _came(sim, str(a)) < _came(sim, str(b)))
	for quest_id: Variant in ids:
		var quest: Quest = sim.quests[quest_id]
		if quest.status != Quest.Status.POSTED or not Quest.is_plot_def(quest.def_id):
			continue
		var slip := PlotDesk.slip_for(sim.data, quest.def_id)
		if slip.is_empty():
			continue
		var kinds: Array[Dictionary] = []
		for type: Variant in types():
			kinds.append({"type": str(type), "name": str(TYPE_WORDS.get(type, type)),
				"days": _days(slip, str(type))})
		out.append({"quest_id": quest.id, "title": quest.title,
			"place": Causes.place_name(sim.data, Causes.place_of(slip)), "types": kinds})
	return out


## The order a quest came in: its day, then its id.
static func _came(sim: Simulation, quest_id: String) -> String:
	return "%06d|%s" % [(sim.quests[quest_id] as Quest).arrived_day, quest_id]


static func _days(slip: Dictionary, type: String) -> int:
	return maxi(1, int(slip.get("recon", {}).get("days", {}).get(type, 0)))


## Writes a recon onto the desk, as Causes.write: done with {"quest_id"}, or
## refused.
static func write(sim: Simulation, job_id: String, type: String) -> Dictionary:
	if not jobs(sim).any(func(row: Dictionary) -> bool: return str(row["quest_id"]) == job_id):
		return sim._refuse("Ring a job on the board to find out more about.")
	var world: PlotWorld = sim.plot_world
	var job: Quest = sim.quests[job_id]
	var quest_id := "%s%d" % [Causes.PREFIX, world.custom.size() + 1]
	var entry := {"place": Causes.place_of(PlotDesk.slip_for(sim.data, job.def_id)), "kind": KIND, "type": type,
		"slip": job.def_id, "day": sim.calendar.day, "cause": "", "known": [], "band": ""}
	world.custom[quest_id] = entry
	var quest := quest_for(sim.data, quest_id, entry)
	quest.status = Quest.Status.POSTED
	sim.quests[quest_id] = quest
	sim.desk_slips.append(quest_id)
	sim._log("Wrote a request of the guild's own: \"%s\"." % quest.title)
	return sim._done({"quest_id": quest_id})


# ---------------------------------------------------------------------------
# The quest (6.2; PB145, PB146)


## A recon as a quest: F-rank with no tags, at the job's distance (the map's,
## with the map on: regional map MB6) and on its road, its kind's days at
## the place. Nobody pays.
static func quest_for(data: GameData, quest_id: String, entry: Dictionary) -> Quest:
	var quest := Quest.new()
	quest.def_id = quest_id
	quest.id = quest_id
	var slip := PlotDesk.slip_for(data, str(entry["slip"]))
	var type := str(entry["type"])
	var place := Causes.place_name(data, str(entry["place"]))
	quest.title = "%s: %s" % [TYPE_WORDS.get(type, type), str(slip.get("title", place))]
	quest.client_text = "A request of the guild's own, to find out more at %s before anyone takes the job on." % place
	quest.claimed_rank = data.rank_value(Causes.PLAIN_RANK)
	quest.true_rank = quest.claimed_rank
	quest.region_place = str(slip.get("region_place", ""))
	quest.distance_days = Routes.distance_days(data, quest.region_place, "", int(slip.get("distance_days", 1)))
	quest.road = str(slip.get("truth", {}).get("road", ""))
	quest.work_days = _days(slip, type)
	quest.party_size = 1
	quest.reward = 0
	quest.deadline_days = -1
	quest.arrived_day = int(entry["day"])
	quest.client_name = "The guild"
	quest.client_about = "a request of its own"
	return quest


# ---------------------------------------------------------------------------
# Its result (6.3; PB147 to PB150)


## What a party's trip on a recon comes to: spied, or turned back.
static func result(party: Party, entry: Dictionary) -> String:
	if not str(entry["band"]).is_empty():
		return str(entry["band"])
	return SPIED if party.reached_work else "turned_back"


## The survivors of a party.
static func survivors(sim: Simulation, party: Party) -> Array[Adventurer]:
	var out: Array[Adventurer] = []
	for member_id: String in party.member_ids:
		var adventurer := sim.find_adventurer(member_id)
		if adventurer != null and str(party.fates.get(member_id, "")) != Outcome.FATE_DEAD:
			out.append(adventurer)
	return out


## A party's pooled rating in a field skill or an attribute (POL-2).
static func pooled(sim: Simulation, members: Array[Adventurer], skill: String) -> int:
	if members.is_empty():
		return 0
	if sim.data.field_skills.has(skill):
		return Pooling.field(members, skill, sim.data)
	return Pooling.attribute(members, func(_member: Adventurer) -> String: return skill, sim.tuning)


## The facts a party's checks give: [{"fact", "by"}], each check of the
## recon's kind whose level their pooled skill reaches (level 0 always).
static func found(sim: Simulation, slip: Dictionary, type: String, members: Array[Adventurer],
		lead_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if members.is_empty():
		return out
	for check: Dictionary in slip.get("recon", {}).get("checks", []):
		if str(check["type"]) != type:
			continue
		var skill := str(check["skill"])
		if int(check["level"]) > 0 and pooled(sim, members, skill) < int(check["level"]):
			continue
		var best := PlotResults.noticer(sim, {"skill": skill, "level": -1000}, members, lead_id)
		out.append({"fact": str(check["fact"]), "by": best.id if best != null else lead_id})
	return out


## The chance a party is seen: the slip's exposure, less the stealth share
## for each point of their pooled Stealth, from 0 to 100.
static func seen_chance(sim: Simulation, slip: Dictionary, members: Array[Adventurer]) -> int:
	var stealth := pooled(sim, members, UNSEEN_SKILL) if not members.is_empty() else 0
	return clampi(int(slip.get("recon", {}).get("exposure", 0)) - stealth * sim.tuning.get_int("plots.recon_stealth_percent"),
		0, 100)


## Whether a party is seen, on the recon's own stream.
static func seen(sim: Simulation, quest: Quest, chance: int) -> bool:
	if chance <= 0:
		return false
	var rng := RandomNumberGenerator.new()
	rng.seed = ("%d|recon:%s" % [sim.rng_seed, quest.id]).hash()
	return rng.randi_range(1, 100) <= chance


## At the debrief: once, the facts learned and the exposure rolled; the
## party's words: {"plot_opening", "plot_loot", "plot_held"}.
static func settle(sim: Simulation, party: Party, quest: Quest, outcome: Dictionary, entry: Dictionary) -> Dictionary:
	var got := result(party, entry)
	var first := str(entry["band"]).is_empty()
	entry["band"] = got
	var out := {"plot_opening": "", "plot_loot": [], "plot_held": []}
	if got != SPIED:
		return out
	var slip := PlotDesk.slip_for(sim.data, str(entry["slip"]))
	var plot_id := Quest.slip_of(str(entry["slip"]))[0]
	var type := str(entry["type"])
	var members := survivors(sim, party)
	var where := Causes.place_name(sim.data, str(entry["place"]))
	var learned: Array = entry.get("learned", [])
	var spotted := bool(entry.get("spotted", false))
	if first:
		learned = []
		for each: Dictionary in found(sim, slip, type, members, party.lead_id):
			learned.append(str(each["fact"]))
			CaseNotes.learn(sim, CaseNotes.key_for(sim.data, plot_id, str(each["fact"])), CaseNotes.NOTICED, str(each["by"]),
				"reported", where)
		spotted = seen(sim, quest, seen_chance(sim, slip, members))
		if spotted:
			var world: PlotWorld = sim.plot_world
			for flag: Variant in slip.get("recon", {}).get("exposed_flags", []):
				Plots._set_flag(world, str(flag), sim.calendar.day)
			Plots._add_awareness(sim, sim.tuning.get_int("plots.recon_spotted_awareness"))
		entry["learned"] = learned
		entry["spotted"] = spotted
		Plots._event(sim, "plot_recon", {"plot": plot_id, "slip": entry["slip"], "type": type, "facts": learned,
			"spotted": spotted})
	var parts: Array[String] = []
	var deaths: Array = outcome.get("deaths", [])
	if not deaths.is_empty():
		parts.append("We lost %s." % Debrief._join_names(deaths))
	parts.append(str(WENT.get(type, "We went to %s.")) % where)
	if learned.is_empty():
		parts.append(NOTHING_MORE)
	for fact_id: Variant in learned:
		parts.append(str(CaseNotes.fact(sim.data, CaseNotes.key_for(sim.data, plot_id, str(fact_id))).get("text", "")))
	if spotted:
		parts.append(SEEN)
	out["plot_opening"] = " ".join(PackedStringArray(parts.filter(func(part: String) -> bool: return not part.strip_edges().is_empty())))
	return out
