class_name Causes
extends RefCounted
## Causes and the first custom quest (plot P3 brief, section 10; CAU-1 to
## CAU-5): a slip that came back hollow leaves its cause open at its place,
## until the cause's closes_on flags are set or a party deals with it; and
## the clerk may send a party to a place of their own choosing, a request of
## the guild's own, to go and look or to deal with whatever is there. With
## missions on (regional map M9, Missions), a request may go to a marker on
## the clerk's map instead.
##
## A request is a Quest whose def_id is "custom:<n>". What it was written
## for (its place, its kind, the day and the cause open there then) is kept
## in PlotWorld.custom, so the quest is rebuilt from it on load; nothing new
## is saved on the Quest (PB49). It is written onto the desk, free, and sent
## from there as any slip is, with the same offer, checks and kit; the desk
## budget pays custom.fee_per_day for each day out when it is sent. No client
## pays, and it counts toward the quota when the party comes back having
## done it.
##
## A recon (plot P9 brief) is a request aimed at a plot job on the board,
## with kind "recon": Recon writes it, makes its quest and settles it, and
## each step here hands it over.
##
## Static functions taking the simulation, as Plots' are (CON-7). Nothing
## here runs without a PlotWorld, and nothing is offered until the case
## notes have a line (PB61).

## Where a request's def_id begins.
const PREFIX := "custom:"
## The two kinds of request.
const LOOK := "look"
const DEAL := "deal"
const KINDS: Array[String] = [LOOK, DEAL]
## The bands after which a slip's cause stays open (CAU-1).
const OPENS: Array[String] = ["hollow", "costly_hollow"]
## How a cause closed: dealt with by a party, or gone on its flags (CAU-3).
const DEALT := "dealt"
const GONE := "gone"
## The main tiers that count as doing the job.
const SUCCESSES: Array[String] = ["triumph", "clean_success", "costly_success"]
## The debrief's result for a request: nobody pays.
const RESULT := "own_request"
## What a party says when there was nothing for them there.
const NOTHING_SEEN := "Nothing out of the ordinary out there."
const NOTHING_TO_DEAL := "We found nothing there that wanted dealing with."
const NOTHING_LEFT := "There was nothing there to find."
## The rank of a request with no cause behind it.
const PLAIN_RANK := "F"
## The kind of request, as the form and the slip say it.
const KIND_WORDS := {LOOK: "Go and look", DEAL: "Deal with it"}


# ---------------------------------------------------------------------------
# A cause (10.1)


## A cause's key: "plot:beat:slip".
static func key(plot_id: String, beat_id: String, slip_id: String) -> String:
	return "%s:%s:%s" % [plot_id, beat_id, slip_id]


## The cause a key names, or {}.
static func cause(data: GameData, cause_key: String) -> Dictionary:
	if cause_key.is_empty():
		return {}
	return PlotDesk.slip_for(data, Quest.PLOT_PREFIX + cause_key).get("cause", {})


## After a slip's band is applied: a hollow one leaves the slip's cause open,
## once, unless its closes_on flags are already set.
static func after_band(sim: Simulation, plot: Dictionary, beat: Dictionary, slip: Dictionary, band_id: String) -> void:
	var written: Dictionary = slip["cause"]
	if not OPENS.has(band_id) or written.is_empty():
		return
	var world: PlotWorld = sim.plot_world
	var cause_key := key(str(plot["id"]), str(beat["id"]), str(slip["id"]))
	if world.causes.has(cause_key) or _closes(world, written):
		return
	world.causes[cause_key] = {"opened": sim.calendar.day, "closed": "", "closed_day": -1}
	Plots._event(sim, "cause_opened", {"plot": plot["id"], "cause": cause_key})


## Whether a cause is open now.
static func is_open(sim: Simulation, cause_key: String) -> bool:
	var world: PlotWorld = sim.plot_world
	if world == null or not world.causes.has(cause_key):
		return false
	return str(world.causes[cause_key]["closed"]).is_empty() and not _closes(world, cause(sim.data, cause_key))


## The open cause at a place, or "".
static func open_at(sim: Simulation, place: String) -> String:
	var world: PlotWorld = sim.plot_world
	if world == null:
		return ""
	var keys: Array = world.causes.keys()
	keys.sort()
	for cause_key: Variant in keys:
		if is_open(sim, str(cause_key)) and place_of(cause(sim.data, str(cause_key))) == place:
			return str(cause_key)
	return ""


## Each morning: a cause whose closes_on flags are set is gone (CAU-3), a
## request nobody was sent on yesterday is taken off the desk, and word of
## thanks may come for a mission (Missions.morning).
static func morning(sim: Simulation) -> void:
	var world: PlotWorld = sim.plot_world
	if world == null:
		return
	for cause_key: Variant in world.causes:
		if str(world.causes[cause_key]["closed"]).is_empty() and _closes(world, cause(sim.data, str(cause_key))):
			_close(sim, str(cause_key), GONE)
	for quest_id: Variant in world.custom:
		var quest: Quest = sim.quests.get(str(quest_id))
		if quest == null or quest.status != Quest.Status.POSTED or quest.arrived_day >= sim.calendar.day:
			continue
		sim.desk_slips.erase(quest.id)
		sim.board.erase(quest.id)
		quest.status = Quest.Status.EXPIRED
		sim._log("Nobody was sent on \"%s\", and the request was torn up." % quest.title)
	Missions.morning(sim)


static func _closes(world: PlotWorld, written: Dictionary) -> bool:
	return (written.get("closes_on", []) as Array).any(func(flag: Variant) -> bool: return world.has_flag(str(flag)))


static func _close(sim: Simulation, cause_key: String, how: String) -> void:
	var entry: Dictionary = (sim.plot_world as PlotWorld).causes[cause_key]
	entry["closed"] = how
	entry["closed_day"] = sim.calendar.day
	Plots._event(sim, "cause_closed", {"plot": cause_key.split(":")[0], "cause": cause_key, "how": how})


# ---------------------------------------------------------------------------
# The form (10.2)


## Where something is, as the form names it: its region_place, else its
## place in town.
static func place_of(record: Dictionary) -> String:
	var region := str(record.get("region_place", ""))
	return region if not region.is_empty() else str(record.get("place", ""))


## A place's name: the region map's, else the town place's, else "".
static func place_name(data: GameData, place: String) -> String:
	var named := str(PlotContent.region_places().get(place, ""))
	if named.is_empty():
		named = str(data.place_def(place).get("name", ""))
	return named


## The form, as view()["custom"]: {"places": [{"place", "name"}], by name,
## "kinds": [{"kind", "name"}], "fee_per_day", "jobs": the plot jobs on the
## board to find out more about (Recon.jobs)}, or {} until the case notes
## have a line (PB61). The places are those named on the case notes page or
## on a plot slip the clerk has seen; nothing marks where a cause is (CAU-4).
## With missions on (regional map M9), the markers on the clerk's map follow
## them, "marker:<id>", and the roads the desk has heard of, "road:<id>",
## with patrol it among the kinds (Missions.rows), and the form is there
## once the map has one or a road is heard of.
static func form_view(sim: Simulation) -> Dictionary:
	var world: PlotWorld = sim.plot_world
	var markers: Array[Dictionary] = []
	if world != null:
		markers = Missions.rows(sim)
	if world == null or (world.known.is_empty() and markers.is_empty()):
		return {}
	var places := {}
	for fact_key: Variant in world.known:
		_offer(sim.data, places, CaseNotes.fact(sim.data, str(fact_key)))
	for quest: Quest in sim.quests.values():
		if Quest.is_plot_def(quest.def_id):
			_offer(sim.data, places, PlotDesk.slip_for(sim.data, quest.def_id))
	var rows: Array[Dictionary] = []
	for place: Variant in places:
		rows.append({"place": str(place), "name": str(places[place])})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return str(a["name"]) < str(b["name"]) or (str(a["name"]) == str(b["name"]) and str(a["place"]) < str(b["place"])))
	rows.append_array(markers)
	var kinds: Array[Dictionary] = []
	for kind: String in KINDS:
		kinds.append({"kind": kind, "name": str(KIND_WORDS[kind])})
	kinds.append_array(Missions.kinds(markers))
	return {"places": rows, "kinds": kinds, "fee_per_day": sim.tuning.get_int("custom.fee_per_day"),
		"jobs": Recon.jobs(sim)}


static func _offer(data: GameData, places: Dictionary, record: Dictionary) -> void:
	var place := place_of(record)
	var named := place_name(data, place) if not place.is_empty() else ""
	if not named.is_empty():
		places[place] = named


## Writes a request onto the desk (CAU-5), as Simulation.write_request: done
## with {"quest_id"}, or refused. Free. A recon names a job on the board in
## place of a place, and its kind of recon (Recon.write).
static func write(sim: Simulation, place: String, kind: String) -> Dictionary:
	if sim.campaign_over:
		return sim._refuse(Simulation.CAMPAIGN_OVER)
	var form := form_view(sim)
	if form.is_empty():
		return sim._refuse("There is nothing in the case notes to send anyone after.")
	if Recon.types().has(kind):
		return Recon.write(sim, place, kind)
	if not KINDS.has(kind) and not Missions.patrols(sim.tuning, kind):
		return sim._refuse("Ring go and look, or deal with it.")
	if not (form["places"] as Array).any(func(row: Dictionary) -> bool: return str(row["place"]) == place):
		return sim._refuse("Name a place from the case notes or a slip.")
	if place.begins_with(Missions.ROAD) or kind == Missions.PATROL:
		return Missions.write_patrol(sim, place, kind)
	if place.begins_with(Missions.PREFIX):
		return Missions.write(sim, place, kind)
	var world: PlotWorld = sim.plot_world
	var quest_id := "%s%d" % [PREFIX, world.custom.size() + 1]
	var entry := {"place": place, "kind": kind, "day": sim.calendar.day, "cause": open_at(sim, place), "known": [],
		"band": ""}
	world.custom[quest_id] = entry
	var quest := quest_for(sim.data, quest_id, entry)
	quest.status = Quest.Status.POSTED
	sim.quests[quest_id] = quest
	sim.desk_slips.append(quest_id)
	sim._log("Wrote a request of the guild's own: \"%s\"." % quest.title)
	return sim._done({"quest_id": quest_id})


## Whether a def_id is a request's.
static func is_request(def_id: String) -> bool:
	return def_id.begins_with(PREFIX)


## A request as a quest (10.2): with an open cause at its place when it was
## written, the cause's rank, tags (hidden, as the clerk cannot know them),
## distance and road; without one, an F-rank job at the distance of a slip
## set there. With the map on, the distance is the map's to a place on it
## (regional map MB6). One day's work. Nobody pays.
static func quest_for(data: GameData, quest_id: String, entry: Dictionary) -> Quest:
	if Recon.is_recon(entry):
		return Recon.quest_for(data, quest_id, entry)
	var quest := Quest.new()
	quest.def_id = quest_id
	quest.id = quest_id
	var place := str(entry["place"])
	var written := cause(data, str(entry["cause"]))
	quest.title = "%s: %s" % [KIND_WORDS.get(str(entry["kind"]), ""), place_name(data, place)]
	quest.client_text = "A request of the guild's own, to %s at %s." % [
		"go and look at what is there" if str(entry["kind"]) == LOOK else "deal with whatever is there",
		place_name(data, place)]
	quest.claimed_rank = data.rank_value(PLAIN_RANK)
	quest.true_rank = data.rank_value(str(written.get("rank", PLAIN_RANK)))
	for tag: Variant in written.get("tags", []):
		quest.hidden_hazards.append(str(tag))
	var region_place := place if Region.map().has_place(place) else str(written.get("region_place", ""))
	quest.region_place = region_place
	quest.distance_days = Routes.distance_days(data, region_place, "",
		int(written["distance_days"]) if not written.is_empty() else distance_to(data, place))
	quest.road = str(written.get("road", ""))
	quest.work_days = 1
	quest.party_size = 1
	quest.reward = 0
	quest.deadline_days = -1
	quest.arrived_day = int(entry["day"])
	quest.client_name = "The guild"
	quest.client_about = "a request of its own"
	Missions.shape(data, quest, entry)
	return quest


## The distance to a place: that of the first plot slip set there, else 1.
static func distance_to(data: GameData, place: String) -> int:
	for plot: Dictionary in data.plots:
		for beat: Dictionary in plot.get("beats", []):
			for slip: Dictionary in beat.get("slips", []):
				if place_of(slip) == place:
					return maxi(1, int(slip["distance_days"]))
	return 1


## A request's quest on load: bare until after_load fills it from PlotWorld,
## which is read after the quests.
static func loaded_quest(def_id: String) -> Quest:
	var quest := Quest.new()
	quest.def_id = def_id
	quest.id = def_id
	return quest


## After a save is read: each request's quest filled in as it was written. A
## request whose entry is missing is dropped.
static func after_load(sim: Simulation) -> void:
	var world: PlotWorld = sim.plot_world
	for quest_id: Variant in sim.quests.keys():
		var quest: Quest = sim.quests[quest_id]
		if not is_request(quest.def_id):
			continue
		if world == null or not world.custom.has(quest.def_id):
			sim.quests.erase(quest_id)
			continue
		var made := quest_for(sim.data, quest.def_id, world.custom[quest.def_id])
		for field: Variant in Quest.SAVE_SKIP:
			if Quest.SAVE_SKIP[field] == SaveState.FROM_DATA:
				quest.set(str(field), made.get(str(field)))


## What sending a party on a request costs (David, 9 December): the fee a
## day for the whole party, for the days out. 0 for any other quest.
static func fee(sim: Simulation, quest: Quest) -> int:
	if not is_request(quest.def_id):
		return 0
	var days := Outcome.expected_return_day(0, quest.distance_days, quest.work_days)
	return sim.tuning.get_int("custom.fee_per_day") * days


## A party is sent on a request: the fee paid from the desk budget, and the
## plot facts the clerk knows now, which they are briefed with.
static func note_dispatch(sim: Simulation, quest: Quest) -> void:
	if not is_request(quest.def_id) or sim.plot_world == null:
		return
	var cost := fee(sim, quest)
	sim.money.spend(cost)
	sim._current_week().spending += cost
	var known: Array = (sim.plot_world as PlotWorld).known.keys()
	known.sort()
	(sim.plot_world as PlotWorld).custom[quest.id]["known"] = known


# ---------------------------------------------------------------------------
# Its result (10.3)


## What a party's trip on a request comes to: "done" or "failed" (deal with
## it, at a cause, by its condition and the main tier), "looked" (go and look
## at a cause, and got there), "nothing" (no cause there to look at or deal
## with), "gone" (the cause closed before they could get to it), or
## "turned_back". "" for any other quest.
static func result(sim: Simulation, party: Party, quest: Quest) -> String:
	if not is_request(quest.def_id) or sim.plot_world == null:
		return ""
	var entry: Dictionary = (sim.plot_world as PlotWorld).custom.get(quest.id, {})
	if entry.is_empty():
		return ""
	if Recon.is_recon(entry):
		return Recon.result(party, entry)
	if not str(entry["band"]).is_empty():
		return str(entry["band"])
	if not party.reached_work:
		return "turned_back"
	var cause_key := str(entry["cause"])
	if cause_key.is_empty() and Missions.is_mission(entry):
		return Missions.result(sim, party, entry)
	if cause_key.is_empty():
		return "nothing"
	if not is_open(sim, cause_key):
		return "gone"
	if str(entry["kind"]) == LOOK:
		return "looked"
	var written := cause(sim.data, cause_key)
	var has_item := str(written["condition"]["item"]).is_empty() or party.kit.has(str(written["condition"]["item"])) \
		or party.kit.has(PlotContent.loot_item_id(str(written["condition"]["item"])))
	var met := PlotResults.condition_met(sim, party, written["condition"], entry["known"], cause_key.split(":")[0],
		has_item)
	return "done" if met and SUCCESSES.has(str(party.tier.get("id", ""))) else "failed"


## Whether a request's party did what they were sent for, which counts
## toward the quota: dealt with the cause, or got there and looked (a recon
## as well; PB149).
static func did_it(sim: Simulation, party: Party, quest: Quest) -> bool:
	var got := result(sim, party, quest)
	if got == "done":
		return true
	if got == Recon.SPIED:
		return SUCCESSES.has(str(party.tier.get("id", "")))
	return str((sim.plot_world as PlotWorld).custom[quest.id]["kind"]) == LOOK and ["looked", "nothing", "gone"].has(got) \
		and SUCCESSES.has(str(party.tier.get("id", "")))


## Early in the debrief, in place of the client's settling: the request is
## closed, done or failed, and never goes back on the board. Done, it counts
## toward the quota; with missions on, failed too (CUS-7).
static func settle_request(sim: Simulation, party: Party, quest: Quest, outcome: Dictionary) -> void:
	var week := sim._current_week()
	if did_it(sim, party, quest):
		quest.status = Quest.Status.COMPLETED
		week.completed += 1
	else:
		quest.status = Quest.Status.FAILED
		# With missions on, it counts toward the quota all the same (CUS-7).
		if Missions.counts_anyway(sim, quest):
			week.completed += 1
		else:
			week.failed += 1
	outcome["result"] = RESULT


## Once the lead is known: the band applied once (deal with it, at an open
## cause), the cause closed when dealt with, its facts learned when looked
## at, and the lead's opening for the debrief: {"plot_opening", "plot_loot",
## "plot_held"}, or {} for any other quest.
static func settle(sim: Simulation, party: Party, quest: Quest, outcome: Dictionary) -> Dictionary:
	var got := result(sim, party, quest)
	if got.is_empty():
		return {}
	var entry: Dictionary = (sim.plot_world as PlotWorld).custom[quest.id]
	if Recon.is_recon(entry):
		return Recon.settle(sim, party, quest, outcome, entry)
	var first := str(entry["band"]).is_empty()
	entry["band"] = got
	if Missions.is_mission(entry) and str(entry["cause"]).is_empty():
		return Missions.settle(sim, party, outcome, entry, got, first)
	var cause_key := str(entry["cause"])
	var written := cause(sim.data, cause_key)
	var plot_id := cause_key.split(":")[0] if not cause_key.is_empty() else ""
	var out := {"plot_opening": "", "plot_loot": [], "plot_held": []}
	if first and (got == "done" or got == "failed"):
		_apply(sim, cause_key, got)
		if got == "done":
			_close(sim, cause_key, DEALT)
		if not party.loot_lost:
			for piece: Dictionary in written["bands"][got]["loot"]:
				var item_id := PlotContent.loot_item_id(str(piece["id"]))
				(out["plot_held"] if PlotResults.HELD_BACK.has(str(piece["kind"])) else out["plot_loot"]).append(item_id)
	var home := party.member_ids.any(func(id: String) -> bool: return str(party.fates.get(id, "")) != Outcome.FATE_DEAD)
	if first and got == "looked" and home:
		var where := place_name(sim.data, str(entry["place"]))
		for fact_id: Variant in written["facts"]:
			CaseNotes.learn(sim, CaseNotes.key_for(sim.data, plot_id, str(fact_id)), CaseNotes.NOTICED, party.lead_id,
				"reported", where)
	var parts: Array[String] = []
	var deaths: Array = outcome.get("deaths", [])
	if not deaths.is_empty():
		parts.append("We lost %s." % Debrief._join_names(deaths))
	var world: PlotWorld = sim.plot_world
	match got:
		"turned_back":
			return out
		"nothing":
			parts.append(NOTHING_SEEN if str(entry["kind"]) == LOOK else NOTHING_TO_DEAL)
		"gone":
			parts.append(NOTHING_LEFT)
		"looked":
			parts.append(PlotLines.say(written["endings"]["done"], world))
		"done", "failed":
			var members: Array[Adventurer] = []
			for member_id: String in party.member_ids:
				members.append(sim.find_adventurer(member_id))
			var tier := str(party.tier.get("id", ""))
			if got == "done":
				parts.append(PlotLines.say(written["endings"]["done"], world))
			elif tier in ["disaster", "wipe_out"]:
				parts.append(PlotResults.bad_ending(sim, written["endings"]["went_badly"], members))
			else:
				parts.append(PlotLines.say(written["endings"]["driven_off"], world))
			var harm := PlotResults.harm_words(sim, party, written["harms"], outcome, plot_id)
			if not harm.is_empty():
				parts.append(harm)
			parts.append(PlotLines.say(written["next"]["done" if got == "done" else "failure"], world))
	out["plot_opening"] = " ".join(PackedStringArray(parts.filter(func(part: String) -> bool:
		return not part.strip_edges().is_empty())))
	return out


## A party sent on a request is marked dead: sent to deal with a cause, its
## failed band applies, once.
static func marked_dead(sim: Simulation, party: Party, quest: Quest) -> void:
	if sim.plot_world == null or not is_request(quest.def_id):
		return
	var entry: Dictionary = (sim.plot_world as PlotWorld).custom.get(quest.id, {})
	if entry.is_empty() or not str(entry["band"]).is_empty():
		return
	var cause_key := str(entry["cause"])
	entry["band"] = "failed" if str(entry["kind"]) == DEAL and is_open(sim, cause_key) else "turned_back"
	if str(entry["band"]) == "failed":
		_apply(sim, cause_key, "failed")


## A cause's band applied to its plot's world (RUN-11).
static func _apply(sim: Simulation, cause_key: String, band_id: String) -> void:
	var names := cause_key.split(":")
	var plot := PlotContent.plot(sim.data, names[0])
	var beat := PlotContent.beat(plot, names[1])
	PlotResults.apply_effects(sim, plot, beat, cause(sim.data, cause_key)["bands"][band_id])
