class_name PlotResults
extends RefCounted
## What a plot quest's trip does to its plot, and how the party tells it
## (plot P3 brief, section 8): the facts the clerk knew when the party was
## sent; the band their trip settles, from the main tier and the slip's
## disruption condition; that band applied once, whichever way word of the
## trip comes (the debrief, the client's word, or the party marked dead);
## the debrief told in the slip's own parts, with what the party noticed;
## passing talk in the hall; and the finale's warning.
##
## Static functions taking the simulation, called from Plots, DeskVisits,
## Journeys and Simulation, so no declaration loop reaches Simulation
## (CON-7). Every call returns at once for a quest that is not a plot's, or
## without a PlotWorld, so a game without plots plays exactly as before.

## The main tier's bands (8.2): [condition met, not met].
const TIER_BANDS := {
	"triumph": ["disrupted", "hollow"],
	"clean_success": ["disrupted", "hollow"],
	"costly_success": ["costly_disrupted", "costly_hollow"],
	"retreat": ["repelled", "repelled"],
	"bad_failure": ["repelled", "repelled"],
	"disaster": ["loud_failure", "loud_failure"],
	"wipe_out": ["loud_failure", "loud_failure"],
}
const TURNED_BACK := "turned_back"
const LOUD_FAILURE := "loud_failure"
## The bands after which the slip goes back on the board, to be settled
## again by a later party (PB53). Every other band closes it.
const REOPENS: Array[String] = ["repelled", "turned_back"]
## The bands that undid the work, and those that only did the job (DEB-2).
const DISRUPTED: Array[String] = ["disrupted", "costly_disrupted"]
const HOLLOW: Array[String] = ["hollow", "costly_hollow"]
## A debrief's result when a band closed a slip that would have gone back on
## the board (PB53).
const CLOSED := "plot_closed"
## The start of a passing line's conversation key.
const PASSING := "passing:"
## The layer a disruption's tags are covered on (PB55).
const MAIN_LAYER := "main"
## What a loot piece that is not for sale is (DEB-5).
const HELD_BACK: Array[String] = ["evidence", "plot"]
## What a party's member noticed, when it is volunteered (DEB-3).
const VOLUNTEERED := "volunteered"
## The clerk's question for something a member kept back with no topic.
const ANYTHING_ELSE := "Did anyone notice anything else?"


# ---------------------------------------------------------------------------
# At dispatch (8.1)


## A party is sent on a plot quest: the plot facts the clerk knows now, which
## the clerk briefs them with (RES-3), and one attempt more.
static func note_dispatch(sim: Simulation, quest: Quest, party: Party) -> void:
	Causes.note_dispatch(sim, quest)
	Missions.note_dispatch(sim, quest, party)
	if sim.plot_world == null or not Quest.is_plot_def(quest.def_id):
		return
	var world: PlotWorld = sim.plot_world
	var entry: Dictionary = world.quests.get(quest.id, {"facts_at_dispatch": {}, "attempts": 0, "bands": {}})
	var known: Array = world.known.keys()
	known.sort()
	entry["facts_at_dispatch"][str(party.id)] = known
	entry["attempts"] = int(entry["attempts"]) + 1
	world.quests[quest.id] = entry


# ---------------------------------------------------------------------------
# The band (8.2; RES-1, RES-2, RES-4)


## The band a party's trip on a plot quest settles, or "" for any other.
static func band_for(sim: Simulation, party: Party, quest: Quest) -> String:
	if sim.plot_world == null or party.is_search():
		return ""
	var slip := PlotDesk.slip_for(sim.data, quest.def_id)
	if slip.is_empty():
		return ""
	if PlotDesk.fell_through(party):
		return PlotDesk.FELL_THROUGH
	if not party.reached_work:
		return TURNED_BACK
	var bands: Array = TIER_BANDS.get(str(party.tier.get("id", "")), [LOUD_FAILURE, LOUD_FAILURE])
	return str(bands[0]) if condition_holds(sim, party, quest, slip) else str(bands[1])


## Whether the slip's disruption condition holds for this party: every fact
## known when they were sent, every tag covered on the main layer, and the
## item brought home (RES-4: an empty condition always holds).
static func condition_holds(sim: Simulation, party: Party, quest: Quest, slip: Dictionary) -> bool:
	var disruption: Dictionary = slip["disruption"]
	var entry: Dictionary = (sim.plot_world as PlotWorld).quests.get(quest.id, {})
	var known: Array = (entry.get("facts_at_dispatch", {}) as Dictionary).get(str(party.id), [])
	var item_home := quest.retrieve and not party.loot_lost
	return condition_met(sim, party, disruption, known, Quest.slip_of(quest.def_id)[0], item_home)


## Whether a condition holds for a party (a slip's disruption or a cause's;
## RES-3, RES-4, CAU-2): every fact among those known when they were sent,
## every tag covered on the main layer (PB55), and, when it names an item,
## has_item. An empty condition always holds.
static func condition_met(sim: Simulation, party: Party, condition: Dictionary, known: Array, plot_id: String,
		has_item: bool) -> bool:
	for fact_id: Variant in condition["facts"]:
		if not known.has(CaseNotes.key_for(sim.data, plot_id, str(fact_id))):
			return false
	var members: Array[Adventurer] = []
	for member_id: String in party.member_ids:
		var adventurer := sim.find_adventurer(member_id)
		if adventurer != null:
			members.append(adventurer)
	var pools := FieldSkills.pools(members, sim.data)
	for tag: Variant in condition["tags"]:
		if Hazards.strength(str(tag), MAIN_LAYER, members, pools, sim.data) < 1:
			return false
	return str(condition["item"]).is_empty() or has_item


# ---------------------------------------------------------------------------
# Applying it (8.3; RUN-11)


## A slip resolves with a band: its flags, its track changes (only while its
## plot runs, and not when with_tracks is false), its awareness, its agents'
## status, its hall talk as passing talk from tomorrow, a tie's morale after
## a bad band (PB68), and one beat_resolved event.
static func apply_band(sim: Simulation, plot: Dictionary, beat: Dictionary, slip: Dictionary, band_id: String,
		with_tracks: bool = true) -> void:
	var world: PlotWorld = sim.plot_world
	var running := world.running
	var band: Dictionary = slip["bands"][band_id]
	var changed := apply_effects(sim, plot, beat, band, with_tracks)
	if not (DISRUPTED + HOLLOW).has(band_id) and band_id != PlotDesk.FELL_THROUGH:
		_tie_morale(sim, slip)
	if not running.is_empty() and str(running["plot"]) == str(plot["id"]):
		running["beats"][beat["id"]]["slips"][slip["id"]] = {"band": band_id, "day": sim.calendar.day}
	Plots._event(sim, "beat_resolved", {"plot": plot["id"], "beat": beat["id"], "slip": slip["id"], "band": band_id,
		"flags": (band["flags"] as Array).duplicate(), "tracks": changed, "awareness": int(band["awareness"])})
	Causes.after_band(sim, plot, beat, slip, band_id)


## What any band does to the world, a slip's or a cause's: its flags, its
## track changes (only while its plot runs, and not when with_tracks is
## false; on the beat's route when the track is the route's, else on the
## track's route in use), its awareness, its agents' status and its hall talk
## as passing talk from tomorrow. The tracks changed, by how much.
static func apply_effects(sim: Simulation, plot: Dictionary, beat: Dictionary, band: Dictionary,
		with_tracks: bool = true) -> Dictionary:
	var world: PlotWorld = sim.plot_world
	var running := world.running
	var this_plot := not running.is_empty() and str(running["plot"]) == str(plot["id"])
	for flag: Variant in band["flags"]:
		Plots._set_flag(world, str(flag), sim.calendar.day)
	var changed := {}
	if with_tracks and this_plot:
		for track_id: Variant in band["tracks"]:
			var state: Dictionary = running["tracks"][track_id]
			var route := str(beat["route"])
			if PlotContent.track_of_route(plot, route) != str(track_id):
				route = str(state["route"])
			Plots._add_to_track(state, route, int(band["tracks"][track_id]))
			changed[track_id] = int(band["tracks"][track_id])
	Plots._add_awareness(sim, int(band["awareness"]))
	for agent: Variant in band["agent_status"]:
		world.agents[str(agent)] = str(band["agent_status"][agent])
		if str(band["agent_status"][agent]) == "caught":
			PlotVisits.caught(sim, str(agent))
	for talk: Dictionary in band["hall_talk"]:
		add_passing(sim, str(talk["who"]), PlotLines.say(talk["text"], world))
	WorldEffects.from_band(sim, str(plot["id"]), band)
	return changed


## A party's band applied, once for each party sent, whichever way word of
## their trip comes first. False when it had been applied already. A band
## the slip does not write (fell_through, PB44) changes nothing.
static func _apply_once(sim: Simulation, party: Party, quest: Quest, band_id: String) -> bool:
	var world: PlotWorld = sim.plot_world
	if not world.quests.has(quest.id):
		world.quests[quest.id] = {"facts_at_dispatch": {}, "attempts": 1, "bands": {}}
	var bands: Dictionary = world.quests[quest.id]["bands"]
	if bands.has(str(party.id)):
		return false
	bands[str(party.id)] = band_id
	var slip := PlotDesk.slip_for(sim.data, quest.def_id)
	if not (slip["bands"] as Dictionary).has(band_id):
		return true
	var names := Quest.slip_of(quest.def_id)
	var plot := PlotContent.plot(sim.data, names[0])
	apply_band(sim, plot, PlotContent.beat(plot, names[1]), slip, band_id)
	return true


## Early in a debrief: the party's band (band_for), and a band that closes
## the slip (PB53) keeps it off the board it would have gone back on, and
## the debrief says so. The band, or "" for a quest that is not a plot's.
static func close_slip(sim: Simulation, party: Party, quest: Quest, outcome: Dictionary) -> String:
	var band_id := band_for(sim, party, quest)
	if band_id.is_empty() or REOPENS.has(band_id) or str(outcome["result"]) != "back_on_board":
		return band_id
	sim.board.erase(quest.id)
	quest.status = Quest.Status.FAILED
	outcome["result"] = CLOSED
	return band_id


## At the debrief, once the lead is known and before the loot is drawn: the
## band applied (if word of it has not come already), and the plot's parts
## of the report: {"plot_opening": the lead's words, "plot_observations":
## [...], "plot_loot": item ids for the haggle, "plot_held": item ids for the
## stores}, or {} for a quest that is not a plot's. An ordinary job a ripple
## surfaced on gains its line and its find (Ripples.settle).
static func settle(sim: Simulation, party: Party, quest: Quest, outcome: Dictionary, band_id: String) -> Dictionary:
	if band_id.is_empty():
		return Ripples.settle(sim, party, quest, Causes.settle(sim, party, quest, outcome))
	var applied := _apply_once(sim, party, quest, band_id)
	var slip := PlotDesk.slip_for(sim.data, quest.def_id)
	var names := Quest.slip_of(quest.def_id)
	var members: Array[Adventurer] = []
	var survivors: Array[Adventurer] = []
	for member_id: String in party.member_ids:
		var adventurer := sim.find_adventurer(member_id)
		members.append(adventurer)
		if str(party.fates.get(member_id, "")) != Outcome.FATE_DEAD:
			survivors.append(adventurer)
	var out := {"plot_opening": opening(sim, party, slip, band_id, outcome, members, names[0]),
		"plot_observations": observations(sim, party, quest, slip, names[0], survivors, band_id), "plot_loot": [],
		"plot_held": []}
	if applied and (slip["bands"] as Dictionary).has(band_id) and not party.loot_lost:
		for piece: Dictionary in slip["bands"][band_id]["loot"]:
			var item_id := PlotContent.loot_item_id(str(piece["id"]))
			(out["plot_held"] if HELD_BACK.has(str(piece["kind"])) else out["plot_loot"]).append(item_id)
	return out


## After the loot is drawn: the band's pieces for sale join the party's
## loot, and evidence and plot pieces go to the desk for the guild (DEB-5).
static func add_loot(sim: Simulation, party: Party, settled: Dictionary) -> void:
	for item_id: Variant in settled.get("plot_loot", []):
		party.loot.append(str(item_id))
	for item_id: Variant in settled.get("plot_held", []):
		sim._store(str(item_id))


## Word comes from the client for a party that did the job and never came
## home: their band is applied that morning.
static func settle_by_word(sim: Simulation, party: Party, quest: Quest) -> void:
	var band_id := band_for(sim, party, quest)
	if not band_id.is_empty():
		_apply_once(sim, party, quest, band_id)


## A party marked dead with the job not done settles as loud_failure (PB56),
## and the slip leaves the board it went back on.
static func marked_dead(sim: Simulation, party: Party, quest: Quest) -> void:
	Causes.marked_dead(sim, party, quest)
	if sim.plot_world == null or party.is_search() or PlotDesk.slip_for(sim.data, quest.def_id).is_empty():
		return
	if not _apply_once(sim, party, quest, LOUD_FAILURE):
		return
	if sim.board.has(quest.id):
		sim.board.erase(quest.id)
		quest.status = Quest.Status.FAILED


## A townsperson client's ties: each adventurer tied to them loses morale
## after a bad band (8.6; PB68).
static func _tie_morale(sim: Simulation, slip: Dictionary) -> void:
	for adventurer: Adventurer in tied_to(sim, slip):
		adventurer.shift({"morale": sim.tuning.get_int("plots.tie_morale")})


## The adventurers a slip's townsperson client has a tie to.
static func tied_to(sim: Simulation, slip: Dictionary) -> Array[Adventurer]:
	var out: Array[Adventurer] = []
	if not slip["client"] is String:
		return out
	var client: Townsperson = sim.town.get(str(slip["client"]))
	if client == null:
		return out
	for tie: Dictionary in client.ties:
		var adventurer := sim.find_adventurer(str(tie.get("to", "")))
		if adventurer != null and adventurer.on_roster and not out.has(adventurer):
			out.append(adventurer)
	return out


## The plot quest on the board whose client someone is tied to: they ask for
## that job (8.6), or "".
static func tied_quest(sim: Simulation, adventurer: Adventurer) -> String:
	if sim.plot_world == null:
		return ""
	for quest_id: String in sim.board:
		var slip := PlotDesk.slip_for(sim.data, (sim.quests[quest_id] as Quest).def_id)
		if not slip.is_empty() and tied_to(sim, slip).has(adventurer):
			return quest_id
	return ""


# ---------------------------------------------------------------------------
# The debrief in parts (8.4; DEB-1, DEB-2, DEB-7)


## The lead's opening of a plot quest's debrief, in place of the generic
## gist: a death first, the ending, the harm, the concern and what should
## happen next. "" when the party was turned back and the slip writes no
## turned_back ending: the shared lines tell it.
static func opening(sim: Simulation, party: Party, slip: Dictionary, band_id: String, outcome: Dictionary,
		members: Array[Adventurer], plot_id: String) -> String:
	var world: PlotWorld = sim.plot_world
	var words: Dictionary = slip["debrief"]
	var key := str(PlotContent.BAND_ENDING.get(band_id, "went_badly"))
	var ending := bad_ending(sim, words["endings"]["went_badly"], members) if key == "went_badly" \
		else PlotLines.say(words["endings"][key], world)
	if ending.strip_edges().is_empty():
		return ""
	var parts: Array[String] = []
	var deaths: Array = outcome.get("deaths", [])
	if not deaths.is_empty():
		parts.append("We lost %s." % Debrief._join_names(deaths))
	parts.append(ending)
	if band_id == PlotDesk.FELL_THROUGH:
		return " ".join(PackedStringArray(parts))
	var harm := harm_line(sim, party, slip, outcome, plot_id)
	if not harm.is_empty():
		parts.append(harm)
	var said := ""
	if DISRUPTED.has(band_id) or HOLLOW.has(band_id):
		said = "undone" if DISRUPTED.has(band_id) else "unfinished"
		var other := "unfinished" if said == "undone" else "undone"
		if PlotLines.is_blank(words["concern"][said]) and not PlotLines.is_blank(words["concern"][other]):
			said = other
		var concern := PlotLines.say(words["concern"][said], world)
		if not concern.strip_edges().is_empty():
			parts.append(concern)
	var next := PlotLines.say(words["next"][said if not said.is_empty() else "failure"], world)
	if not next.strip_edges().is_empty():
		parts.append(next)
	return " ".join(PackedStringArray(parts))


## Which bad ending (DEB-7; PB45): for each written temperament but any, the
## members it fits; the one fitting most, ties to the first written; when
## none fits anyone, the any entry, else the first. Words only.
static func bad_ending(sim: Simulation, entries: Array, members: Array[Adventurer]) -> String:
	var best: Dictionary = {}
	var best_count := 0
	var any: Dictionary = {}
	for entry: Dictionary in entries:
		var temperament := str(entry["temperament"])
		if temperament == "any":
			if any.is_empty():
				any = entry
			continue
		var count := 0
		for member: Adventurer in members:
			if fits(sim.tuning, member, temperament):
				count += 1
		if count > best_count:
			best = entry
			best_count = count
	if best.is_empty():
		best = any if not any.is_empty() else (entries[0] if not entries.is_empty() else {})
	return PlotLines.say(best.get("text", ""), sim.plot_world)


## Whether a member fits a temperament a bad ending is written for (8.4):
## low discipline below temperament.undisciplined_at, as Q4 counts it;
## reckless when also courage is temperament.high or more; low empathy below
## temperament.low.
static func fits(tuning: Tuning, member: Adventurer, temperament: String) -> bool:
	var undisciplined := member.temperament("discipline", tuning) < tuning.get_int("temperament.undisciplined_at")
	match temperament:
		"low_discipline":
			return undisciplined
		"reckless":
			return undisciplined and member.temperament("courage", tuning) >= tuning.get_int("temperament.high")
		"low_empathy":
			return member.temperament("empathy", tuning) < tuning.get_int("temperament.low")
	return false


## What it cost the party, in the game's own words with one of the slip's
## harm phrases, drawn on the plot stream: "Hal Dray was bitten on the arm
## by one of the dead." "" when nobody came back hurt.
static func harm_line(sim: Simulation, party: Party, slip: Dictionary, outcome: Dictionary, plot_id: String) -> String:
	return harm_words(sim, party, slip["debrief"]["harms"], outcome, plot_id)


## The harm line from a list of harm phrases (a slip's or a cause's).
static func harm_words(sim: Simulation, party: Party, harms: Array, outcome: Dictionary, plot_id: String) -> String:
	var hurt: Array = []
	for injury: Dictionary in outcome.get("injuries", []):
		if not hurt.has(str(injury["name"])):
			hurt.append(str(injury["name"]))
	if harms.is_empty() or hurt.is_empty():
		return ""
	var rng := RandomNumberGenerator.new()
	rng.seed = ("%d|plot:%s:harm:%d" % [sim.rng_seed, plot_id, party.id]).hash()
	var harm := PlotLines.say(harms[rng.randi_range(0, harms.size() - 1)], sim.plot_world)
	return "%s %s %s." % [Debrief._join_names(hurt), "was" if hurt.size() == 1 else "were", harm]


# ---------------------------------------------------------------------------
# What the party noticed (8.5; DEB-3, DEB-4)


## Each of the slip's observations as the party has it: [{"who": the member
## who says it, "text", "fact": the fact key it teaches or "", "asked": true
## when it waits for the clerk's question, "question", "told", "learned"}].
## Nothing for a party that never reached the job. An observation that names
## bands is the party's only when the trip settled one of them.
static func observations(sim: Simulation, party: Party, quest: Quest, slip: Dictionary, plot_id: String,
		survivors: Array[Adventurer], band_id: String = "") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not party.reached_work or PlotDesk.fell_through(party):
		return out
	var world: PlotWorld = sim.plot_world
	for observation: Dictionary in slip["observations"]:
		var bands: Array = observation.get("bands", [])
		if not bands.is_empty() and not bands.has(band_id):
			continue
		var who := noticer(sim, observation, survivors, party.lead_id)
		var volunteered := str(observation["mode"]) == VOLUNTEERED
		var said := {"who": party.lead_id, "text": PlotLines.say(observation["unnoticed"], world), "fact": "",
			"asked": not volunteered, "question": question(str(observation["topic"])), "told": false, "learned": false}
		if who != null:
			said["who"] = who.id
			said["text"] = temperament_line(sim.tuning, observation, who, world)
			said["fact"] = CaseNotes.key_for(sim.data, plot_id, str(observation["fact"]))
			if volunteered and not DebriefTalk.tells_true(who, sim.tuning):
				said["asked"] = true
		if bool(said["asked"]) and str(said["question"]).is_empty():
			said["question"] = ANYTHING_ELSE
		out.append(said)
	return out


## Who noticed (8.5): the member alive and back with the best rating in the
## observation's skill, at or above its level; ties to the lead, then to the
## order sent. null when nobody qualifies.
static func noticer(sim: Simulation, observation: Dictionary, survivors: Array[Adventurer], lead_id: String) -> Adventurer:
	var best: Adventurer = null
	var best_rating := int(observation["level"]) - 1
	for member: Adventurer in survivors:
		var rating := rating_in(sim.data, member, str(observation["skill"]))
		if rating > best_rating or (rating == best_rating and best != null and member.id == lead_id):
			best = member
			best_rating = rating
	return best


## A member's rating in a field skill, or an attribute's modifier.
static func rating_in(data: GameData, member: Adventurer, skill: String) -> int:
	if data.field_skills.has(skill):
		return FieldSkills.for_quest(member, skill, data)
	return Attributes.modifier(member.attribute(skill, data.tuning))


## The member's own words for an observation (PB46): bold for high courage,
## cautious for low, chatty for high sociability, reserved for low, the
## first written that fits; else its line.
static func temperament_line(tuning: Tuning, observation: Dictionary, member: Adventurer, world: PlotWorld) -> String:
	var courage := member.temperament("courage", tuning)
	var social := member.temperament("sociability", tuning)
	var fitting := {"bold": courage >= tuning.get_int("temperament.high"),
		"cautious": courage < tuning.get_int("temperament.low"),
		"chatty": social >= tuning.get_int("temperament.high"),
		"reserved": social < tuning.get_int("temperament.low")}
	for version: String in ["bold", "cautious", "chatty", "reserved"]:
		if bool(fitting[version]) and not PlotLines.is_blank(observation[version]):
			return PlotLines.say(observation[version], world)
	return PlotLines.say(observation["line"], world)


## The clerk's words for an observation's topic: "what was in the graves"
## asks "What was in the graves?".
static func question(topic: String) -> String:
	var words := topic.strip_edges()
	if words.is_empty():
		return ""
	words = words.substr(0, 1).to_upper() + words.substr(1)
	return words if words.ends_with("?") or words.ends_with(".") else words + "?"


## After the debrief's talk: each fact told that the clerk has not yet
## written down goes into the case notes, reported (a ripple's line at its
## clarity's confidence), from whoever said it.
static func heard(sim: Simulation, party: Party) -> void:
	var quest: Quest = sim.quests.get(party.quest_id)
	if quest == null:
		return
	var slip := PlotDesk.slip_for(sim.data, quest.def_id)
	var where := CaseNotes.place_words(sim.data, slip if not slip.is_empty() else sim.data.quest_def(quest.def_id))
	if where.begins_with("The "):
		where = "the " + where.substr(4)
	for said: Dictionary in party.report.get("plot_observations", []):
		if bool(said["told"]) and not bool(said["learned"]) and not str(said["fact"]).is_empty():
			said["learned"] = true
			CaseNotes.learn(sim, str(said["fact"]), CaseNotes.NOTICED, str(said["who"]),
				str(said.get("confidence", "reported")), where if where != "Not placed" else "")


# ---------------------------------------------------------------------------
# Passing talk (8.7; PB59)


## The plots' keys of view(), only once a plot has started (PB61): the
## tracking book's Field notes page (the Case notes until P11) and the
## clerk's map (ClerkMap), the strangers' talk at the counter end of the
## hall, the form for a request of the guild's own ({} until the case notes
## have a line; 10.2), and the visitors at the desk (PlotVisits.rows).
static func views(sim: Simulation) -> Dictionary:
	return {"case_notes": CaseNotes.view(sim), "clerk_map": ClerkMap.view(sim), "passing": passing_view(sim),
		"custom": Causes.form_view(sim), "visitors": PlotVisits.rows(sim), "dusk": PlotFinale.dusk(sim)}


## A stranger's line, heard in the hall from tomorrow for plots.passing_days
## days. teaches: a ripple's gossip's {"fact", "confidence", "source"},
## learned when the line is heard (plot P5 brief, 6.3).
static func add_passing(sim: Simulation, who: String, text: String, teaches: Dictionary = {}) -> void:
	if text.strip_edges().is_empty():
		return
	var day := sim.calendar.day
	var line := {"from_day": day + 1, "until_day": day + sim.tuning.get_int("plots.passing_days"), "who": who,
		"text": text, "heard": false}
	line.merge(teaches)
	(sim.plot_world as PlotWorld).passing.append(line)


## Each morning, after the runner: the running plot's hall talk for this
## plot day (EFF-7), and the case notes gone stale (FCT-6).
static func morning(sim: Simulation) -> void:
	var world: PlotWorld = sim.plot_world
	if world == null:
		return
	CaseNotes.morning(sim)
	if world.running.is_empty():
		return
	var plot := PlotContent.plot(sim.data, str(world.running["plot"]))
	var today := Plots.plot_day(sim.calendar.day, int(world.running["start_day"]))
	for talk: Dictionary in plot["hall_days"]:
		if int(talk["day"]) != today or not Plots._flags_hold(world, talk["requires"], talk["excludes"]):
			continue
		var text := PlotLines.say(talk["text"], world)
		if not text.strip_edges().is_empty():
			world.passing.append({"from_day": sim.calendar.day, "until_day": sim.calendar.day, "who": str(talk["who"]),
				"text": text, "heard": false})


## The passing lines up today and not yet heard, at most
## plots.passing_per_day, oldest first: [{"index", "who"}]. Only who says it
## shows until it is heard.
static func passing_view(sim: Simulation) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var world: PlotWorld = sim.plot_world
	if world == null:
		return out
	var day := sim.calendar.day
	for i: int in range(world.passing.size()):
		var line: Dictionary = world.passing[i]
		if bool(line["heard"]) or int(line["from_day"]) > day or int(line["until_day"]) < day:
			continue
		if out.size() >= sim.tuning.get_int("plots.passing_per_day"):
			break
		out.append({"index": i, "who": str(line["who"])})
	return out


## The clerk hears a passing line: it is marked heard and noted as
## overheard, and a ripple's teaches its fact. Its conversation key.
static func hear(sim: Simulation, index: int) -> String:
	var line: Dictionary = (sim.plot_world as PlotWorld).passing[index]
	line["heard"] = true
	var key := PASSING + str(index)
	sim.knowledge.add_overheard(sim.calendar.day, key, [], "%s: %s" % [line["who"], line["text"]], 0)
	if not str(line.get("fact", "")).is_empty():
		CaseNotes.learn(sim, str(line["fact"]), CaseNotes.OVERHEARD, str(line["source"]), str(line["confidence"]))
	return key


## A passing line heard, as a conversation view: who said it, as narration,
## and their words. {} for one not heard.
static func passing_conversation(sim: Simulation, key: String) -> Dictionary:
	var index := int(key.trim_prefix(PASSING))
	var world: PlotWorld = sim.plot_world
	if world == null or index < 0 or index >= world.passing.size() or not bool(world.passing[index]["heard"]):
		return {}
	var line: Dictionary = world.passing[index]
	return {"key": key, "player": "clerk", "choices": [], "ended": true, "end_reason": "overheard", "mood": "",
		"heading": "Overheard at the counter",
		"transcript": [{"speaker": "narrator", "name": "", "text": str(line["who"]), "index": 0},
			{"speaker": "stranger", "name": "", "text": str(line["text"]), "index": 1}]}


## Whether a passing line is up today and not yet heard.
static func up_today(sim: Simulation, index: int) -> bool:
	return passing_view(sim).any(func(row: Dictionary) -> bool: return int(row["index"]) == index)


# ---------------------------------------------------------------------------
# The finale's warning (8.8; FIN-1, FIN-2)


## The finale's night: the coming night, or as many days later as the
## warning facts the clerk knows give (FIN-1). A plot with a clock has its
## night on the clock's day, the day it fills; a warning fact only warns.
static func finale_night(sim: Simulation, plot: Dictionary) -> int:
	if (plot["tracks"] as Array).any(func(track: Dictionary) -> bool: return PlotContent.is_clock(track)):
		return sim.calendar.day
	var warnings := CaseNotes.warnings_known(sim, plot)
	return sim.calendar.day + (int(warnings[0]["warns_days"]) if not warnings.is_empty() else 0)


## The morning the finale is set, a warning fact the clerk knows brings a
## notice with its words (FIN-2). The clerk is not told the plot is ending.
static func warn(sim: Simulation, plot: Dictionary) -> void:
	var warnings := CaseNotes.warnings_known(sim, plot)
	if not warnings.is_empty():
		sim.notices.append({"type": PlotDesk.NOTICE, "title": "", "text": str(warnings[0]["text"])})
