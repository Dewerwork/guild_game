class_name PlotFinale
extends RefCounted
## The finale's night (plot P7 brief): composed the morning it is set (FIN-3),
## brought to the desk by the guild master (FIN-15, FIN-16), and played wave
## by wave as a talk at the desk (FinaleTalk), the clerk choosing who goes
## where (FIN-4 to FIN-8). A part's result is its defence moved by flags, by
## the tier of the party sent and by the helpers placed; a part lost takes its
## place, and the people who live there (FIN-9, FIN-10). Dawn chooses the
## result by the places lost (FIN-12). What the clerk has not played by the
## night's day end is played out with nobody more sent (settle, from
## Plots.night).
##
## The night's state is running["night"], made when the finale is set and gone
## with the plot (PB133). The talks are keyed under PlotVisits.KEY, so
## Simulation reaches their context through PlotVisits.context.

const KEY := "visit:finale:"
const GRAPH := "plot_finale"
## The guild master's morning visit when forewarned, and the night itself.
const ENTRY := "entry"
const NIGHT := "night"
## The night's results, worst first (FIN-5).
const RESULTS: Array[String] = ["disaster", "lost", "costly", "won"]
## A part's defence when the writer gives none (PB122).
const DEFENCE := "lost"
## How far a party's tier moves its part's result (FIN-6; PB126).
const TIER_STEPS := {"triumph": 2, "clean_success": 1, "costly_success": 0, "retreat": -1, "bad_failure": -1,
	"disaster": -1, "wipe_out": -1}
## Tiers after which a party does not come back to the desk (FIN-8; PB126).
const NOT_BACK: Array[String] = ["disaster", "wipe_out"]
## What befalls someone who lives in a fallen place (PB128).
const HURT := "hurt"
const KILLED := "killed"
## How the talks end.
const HEARD := "heard"
const DAWN := "first_light"
const GONE := "gone"
## The inquiry record's kind for a death on the night (FIN-19; PB130).
const ORDER := "finale_order"
const NARRATOR := "narrator"
const RUNNER := "runner"
const MASTER := "master"
## The speakers an entry line may name, as the talk says them.
const SPEAKERS := {"master": "master", "sergeant": "sergeant", "narration": "narrator"}
## The game's own lines (drafts for David; plot P7 brief, section 11).
const LINES := {
	"master": "The guild master",
	"sergeant": "The sergeant",
	"runner": "A runner from the watch",
	"forewarned": [
		["narrator", "The guild master comes down before the shutters are open, with a sergeant of the watch behind him."],
		["master", "The watch have asked for us tonight, clerk. Whatever's been coming, it comes after dark. Keep in everyone who can stand, and send nobody out of town today. I'll be back at dusk with the sergeant and what the watch know."],
	],
	"surprise": [
		["narrator", "The bell in the square starts at dusk, and doesn't stop. The guild master comes down the stairs two at a time, with a sergeant of the watch behind him."],
		["master", "The watch need everyone we have, clerk, and they need them now. Here's what they know."],
	],
	"keep_in": "(Keep everyone in.)",
	"dusk": "(Close the shutters for the night.)",
	"back_at_dusk": "At dusk the guild master is back at the desk, with the sergeant and a list.",
	"list": "This is what they expect, in the order they expect it.",
	"known": "%s: rank %s, %s.",
	"known_bare": "%s: rank %s.",
	"to": "(Send someone to %s.)",
	"send": "(Send %s.)",
	"again": "(Send %s again.)",
	"enough": "(That's all for there.)",
	"helper": "(Put %s at %s.)",
	"wait": "(Wait for word.)",
	"back_one": "%s comes back to the desk.",
	"back_many": "%s come back to the desk.",
	"dead_at": "Dead at %s: %s.",
	"hurt_at": "Hurt at %s: %s.",
	"order": "Sent to %s on the guild master's order.",
}


# ---------------------------------------------------------------------------
# The graph (PB117)


## Puts the plot_finale graph among the dialogs, made from every plot's
## finale. Called by PlotVisits.ready, with plots on.
static func ready(data: GameData) -> void:
	var nodes := graph_nodes(data)
	if nodes.is_empty():
		return
	if data.dialogs.is_read_only():
		data.dialogs = data.dialogs.duplicate()
	data.dialogs[GRAPH] = DialogScript.from_dict({"start": "rest", "hub": "rest", "player": "clerk", "nodes": nodes},
		GRAPH)


## The graph's nodes, "<plot>/..." for each plot with a finale, and "rest",
## which nothing reaches. {} for none.
static func graph_nodes(data: GameData) -> Dictionary:
	var nodes := {}
	for plot: Dictionary in data.plots:
		var finale: Variant = plot.get("finale")
		if not finale is Dictionary or ((finale as Dictionary).get("waves", []) as Array).is_empty():
			continue
		_plot_nodes(nodes, str(plot.get("id", "")), finale)
	if not nodes.is_empty():
		nodes["rest"] = {"next": "end:" + GONE}
	return nodes


static func _plot_nodes(nodes: Dictionary, id: String, finale: Dictionary) -> void:
	var entry: Dictionary = finale.get("entry", {}) if finale.get("entry") is Dictionary else {}
	nodes[id + "/entry"] = {"say": _entry_lines(entry.get("forewarned"), LINES["forewarned"]),
		"choices": [{"id": id + "/entry/done", "text": LINES["keep_in"], "next": "end:" + HEARD}]}
	nodes[id + "/dusk"] = {"choices": [
		{"id": id + "/dusk/back", "text": LINES["dusk"], "requires": [{"forewarned": true}], "next": id + "/back"},
		{"id": id + "/dusk/bell", "text": LINES["dusk"], "requires": [{"forewarned": false}], "next": id + "/surprise"}]}
	nodes[id + "/back"] = {"say": [{"speaker": NARRATOR, "text": LINES["back_at_dusk"]}], "next": id + "/list"}
	nodes[id + "/surprise"] = {"say": _entry_lines(entry.get("surprise"), LINES["surprise"]), "next": id + "/list"}
	var waves: Array = finale.get("waves", [])
	nodes[id + "/list"] = {"say": [{"speaker": MASTER, "text": LINES["list"]}], "effects": [{"watch_list": true}],
		"next": "%s/wave/%s" % [id, (waves[0] as Dictionary).get("id", "")]}
	for i: int in waves.size():
		var wave: Dictionary = waves[i]
		var at := "%s/wave/%s" % [id, wave.get("id", "")]
		var after := "%s/wave/%s" % [id, (waves[i + 1] as Dictionary).get("id", "")] if i + 1 < waves.size() \
			else id + "/dawn"
		nodes[at] = {"say": [{"speaker": NARRATOR, "text": str(wave.get("name", ""))}], "next": at + "/plan"}
		nodes[at + "/plan"] = {"choices": [{"id": at + "/wait", "text": LINES["wait"], "effects": [{"settle_wave": true}],
			"next": at + "/after"}]}
		nodes[at + "/pick"] = {"choices": [{"id": at + "/enough", "text": LINES["enough"], "effects": [{"picked": true}],
			"next": at + "/plan"}]}
		var hall := str(wave.get("hall", ""))
		nodes[at + "/after"] = {"say": [{"speaker": NARRATOR, "text": hall}], "next": after} if not hall.is_empty() \
			else {"next": after}
	nodes[id + "/dawn"] = {"effects": [{"first_light": true}], "next": "end:" + DAWN}


## An entry scene: the writer's lines, or the drafts when none are written.
static func _entry_lines(written: Variant, drafts: Array) -> Array:
	var out: Array = []
	if written is Array and not (written as Array).is_empty():
		for line: Variant in written:
			if line is Dictionary:
				out.append({"speaker": SPEAKERS.get(str((line as Dictionary).get("speaker", "")), NARRATOR),
					"text": str((line as Dictionary).get("text", ""))})
		return out
	for line: Array in drafts:
		out.append({"speaker": line[0], "text": line[1]})
	return out


# ---------------------------------------------------------------------------
# Composing (FIN-3; PB120, PB121)


## The morning the finale is set: each part's rank and tags composed from its
## track's main source and how far the track stands over its threshold, and
## the night's state made. Forewarned is a warning fact known now (PB119).
static func compose(sim: Simulation, plot: Dictionary) -> void:
	var running: Dictionary = (sim.plot_world as PlotWorld).running
	var parts := {}
	var finale: Dictionary = plot["finale"]
	for part: Dictionary in finale["parts"]:
		var track := PlotContent.track(plot, str(part["track"]))
		var state: Dictionary = running["tracks"].get(part["track"], {})
		var shape: Dictionary = (part["by_route"] as Dictionary).get(main_source(track, state), {})
		var rank := sim.data.rank_value(str(part["rank"])) + int(shape.get("rank_shift", 0)) \
			+ overflow_steps(sim, track, state)
		var tags: Array[String] = []
		for tag: Variant in part["tags"]:
			tags.append(str(tag))
		for tag: Variant in shape.get("add_tags", []):
			if not tags.has(str(tag)):
				tags.append(str(tag))
		for tag: Variant in shape.get("remove_tags", []):
			tags.erase(str(tag))
		parts[part["id"]] = {"rank": clampi(rank, 1, sim.data.ranks.size()), "tags": tags}
	running["night"] = {"forewarned": not CaseNotes.warnings_known(sim, plot).is_empty(), "parts": parts, "wave": 0,
		"picking": "", "sent": {}, "helpers": {}, "gone_home": [], "used": [], "returned": [], "results": {}, "tiers": {},
		"lost": [], "people": {}, "ordered": [], "result": ""}


## The route that gave a track the most; on a tie, the first listed. "" when
## nothing has.
static func main_source(track: Dictionary, state: Dictionary) -> String:
	var best := ""
	var most := 0
	var by_route: Dictionary = state.get("by_route", {})
	for route: Variant in track.get("routes", []):
		var amount := int(by_route.get((route as Dictionary).get("id", ""), 0))
		if amount > most:
			most = amount
			best = str((route as Dictionary)["id"])
	return best


## One rank for each full plots.overflow_step_percent of the threshold the
## track stands over it.
static func overflow_steps(sim: Simulation, track: Dictionary, state: Dictionary) -> int:
	var threshold := int(track.get("threshold", 0))
	var step := maxi(1, threshold * sim.tuning.get_int("plots.overflow_step_percent") / 100)
	return maxi(0, int(state.get("value", 0)) - threshold) / step


# ---------------------------------------------------------------------------
# The night's day


## The running night's state, or {}.
static func night_state(sim: Simulation) -> Dictionary:
	if sim.plot_world == null:
		return {}
	return (sim.plot_world as PlotWorld).running.get("night", {})


## Whether the clerk was forewarned (PB119).
static func forewarned(sim: Simulation) -> bool:
	return bool(night_state(sim).get("forewarned", false))


static func key_for(plot_id: String, which: String) -> String:
	return "%s%s:%s" % [KEY, plot_id, which]


## Each morning, after the finale's turn: on the night's day, the night's talk
## waits for dusk, and when forewarned the guild master is at the counter.
static func morning(sim: Simulation, plot: Dictionary) -> void:
	var running: Dictionary = (sim.plot_world as PlotWorld).running
	var finale: Dictionary = running["finale"]
	if finale.is_empty() or int(finale["night"]) != sim.calendar.day:
		return
	if not running.has("night"):
		compose(sim, plot)
	var id := str(plot["id"])
	if sim.conversations.has(key_for(id, NIGHT)):
		return
	if forewarned(sim):
		_open(sim, key_for(id, ENTRY), id + "/entry")
	_open(sim, key_for(id, NIGHT), id + "/dusk")


static func _open(sim: Simulation, key: String, first: String) -> void:
	PlotVisits.ready(sim.data)
	var talk := Conversation.new(sim.data.dialogs[GRAPH], key, "%d|%s|%d" % [sim.rng_seed, key, sim.calendar.day])
	sim.conversations[key] = talk
	talk.start(sim._context_for(key), first)


## The context for the guild master's talks, or null once the night is over.
static func context(sim: Simulation, key: String, conversation: Conversation) -> Object:
	var rest := key.trim_prefix(KEY).split(":")
	var running: Dictionary = (sim.plot_world as PlotWorld).running if sim.plot_world != null else {}
	if rest.size() != 2 or running.is_empty() or str(running["plot"]) != rest[0] or not running.has("night"):
		return null
	return FinaleTalk.new(sim, rest[0], conversation)


## A name the finale gives (master, sergeant, runner), or the draft's.
static func name_of(sim: Simulation, plot_id: String, role: String) -> String:
	var written := str(PlotContent.plot(sim.data, plot_id).get("finale", {}).get(role, ""))
	return written if not written.is_empty() else str(LINES.get(role, ""))


## The guild master at the counter on the night's morning, when forewarned:
## a visitor row, as PlotVisits.rows'.
static func rows(sim: Simulation) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var row := _row(sim, ENTRY)
	if not row.is_empty():
		out.append(row)
	return out


## The night waiting for dusk: the row the end of the day opens instead of
## ending it (PB118), or {}.
static func dusk(sim: Simulation) -> Dictionary:
	return _row(sim, NIGHT)


static func _row(sim: Simulation, which: String) -> Dictionary:
	var running: Dictionary = (sim.plot_world as PlotWorld).running if sim.plot_world != null else {}
	if running.is_empty() or not running.has("night"):
		return {}
	var id := str(running["plot"])
	var talk: Conversation = sim.conversations.get(key_for(id, which))
	if talk == null or talk.ended:
		return {}
	return {"id": "finale_" + which, "key": key_for(id, which), "name": name_of(sim, id, MASTER),
		"figure": str(PlotContent.plot(sim.data, id).get("finale", {}).get("figure", ""))}


# ---------------------------------------------------------------------------
# The watch's list (FIN-3; PB123)


## Whether a part comes tonight: none of its removing flags set.
static func comes(world: PlotWorld, part: Dictionary) -> bool:
	return not (part["removed_by"] as Array).any(func(flag: Variant) -> bool: return world.has_flag(str(flag)))


## Whether the clerk knows the part: any of its revealing facts.
static func known(sim: Simulation, plot: Dictionary, part: Dictionary) -> bool:
	for fact: Variant in part["revealed_by"]:
		if CaseNotes.knows(sim, CaseNotes.key_for(sim.data, str(plot["id"]), str(fact))):
			return true
	return false


## The part's line on the watch's list: in full when known, else its unknown
## line, else its wave's text. "" when it does not show.
static func list_line(sim: Simulation, plot: Dictionary, part: Dictionary) -> String:
	if known(sim, plot, part):
		var composed: Dictionary = night_state(sim)["parts"].get(part["id"], {})
		var tags: Array[String] = []
		for tag: Variant in composed.get("tags", part["tags"]):
			tags.append(sim.data.tag_label(str(tag)))
		for hazard: Dictionary in part["hazards"]:
			var fact := str(hazard["revealed_by"])
			if not fact.is_empty() and CaseNotes.knows(sim, CaseNotes.key_for(sim.data, str(plot["id"]), fact)):
				var label := sim.data.tag_label(str(hazard["tag"]))
				if not tags.has(label):
					tags.append(label)
		var rank := sim.data.rank_letter(int(composed.get("rank", sim.data.rank_value(str(part["rank"])))))
		if tags.is_empty():
			return LINES["known_bare"] % [part["name"], rank]
		return LINES["known"] % [part["name"], rank, ", ".join(PackedStringArray(tags))]
	var unknown := str(part.get("unknown", ""))
	if not unknown.is_empty():
		return unknown
	return PlotLines.say(_wave(plot, str(part["wave"])).get("text", ""), sim.plot_world)


## Where the clerk sends someone: the part's name when known, else its place's.
static func where(sim: Simulation, plot: Dictionary, part: Dictionary) -> String:
	if known(sim, plot, part):
		return str(part["name"])
	return str(sim.data.place_def(str(part["place"])).get("name", part["place"]))


## Says the watch's list, wave by wave, a line once a wave.
static func watch_list(sim: Simulation, plot: Dictionary, say: Callable) -> void:
	var world: PlotWorld = sim.plot_world
	for wave: Dictionary in plot["finale"]["waves"]:
		var said: Array[String] = []
		for part: Dictionary in parts_of(plot, str(wave["id"])):
			if not comes(world, part):
				continue
			var line := list_line(sim, plot, part)
			if not line.is_empty() and not said.has(line):
				said.append(line)
				say.call(NARRATOR, line)


static func parts_of(plot: Dictionary, wave_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for part: Dictionary in plot["finale"]["parts"]:
		if str(part["wave"]) == wave_id:
			out.append(part)
	return out


static func _wave(plot: Dictionary, wave_id: String) -> Dictionary:
	for wave: Dictionary in plot["finale"]["waves"]:
		if str(wave["id"]) == wave_id:
			return wave
	return {}


static func _part(plot: Dictionary, part_id: String) -> Dictionary:
	for part: Dictionary in plot["finale"]["parts"]:
		if str(part["id"]) == part_id:
			return part
	return {}


## The wave the night is on, or {} once every wave is settled.
static func current_wave(sim: Simulation, plot: Dictionary) -> Dictionary:
	var waves: Array = plot["finale"]["waves"]
	var index := int(night_state(sim).get("wave", waves.size()))
	return waves[index] if index < waves.size() else {}


# ---------------------------------------------------------------------------
# Who goes where (FIN-6, FIN-7, FIN-17; PB124, PB127)


## Everyone free to go tonight: on the roster and free to join a party, and
## not sent already (those back come as their party).
static func free_to_go(sim: Simulation) -> Array[Adventurer]:
	var used: Array = night_state(sim).get("used", [])
	var out: Array[Adventurer] = []
	for adventurer: Adventurer in sim.adventurers:
		if adventurer.on_roster and adventurer.is_available() and not used.has(adventurer.id):
			out.append(adventurer)
	return out


## The parties back at the desk, each still able to go: [[ids]].
static func parties_back(sim: Simulation) -> Array:
	var out: Array = []
	for party: Variant in night_state(sim).get("returned", []):
		var able := able_of(sim, party)
		if not able.is_empty():
			out.append(able)
	return out


## Those of some ids still able to go out: on the roster and free to join a
## party.
static func able_of(sim: Simulation, ids: Variant) -> Array:
	var out: Array = []
	for id: Variant in ids:
		var adventurer := sim.find_adventurer(str(id))
		if adventurer != null and adventurer.on_roster and adventurer.is_available():
			out.append(str(id))
	return out


## The names of some adventurers, "A, B and C".
static func names_of(sim: Simulation, ids: Array) -> String:
	var names: Array[String] = []
	for id: Variant in ids:
		var adventurer := sim.find_adventurer(str(id))
		names.append(adventurer.name if adventurer != null else str(id))
	if names.size() <= 1:
		return "".join(PackedStringArray(names))
	return "%s and %s" % [", ".join(PackedStringArray(names.slice(0, names.size() - 1))), names.back()]


## The clerk's choices built for a node of the night: whom to send where and
## where to put the helpers (the plan), and who goes (the pick).
static func choices(sim: Simulation, plot: Dictionary, node_id: String) -> Array:
	var out: Array = []
	var night := night_state(sim)
	var wave := current_wave(sim, plot)
	if night.is_empty() or wave.is_empty():
		return out
	var at := "%s/wave/%s" % [plot["id"], wave["id"]]
	if node_id == at + "/plan":
		_plan_choices(sim, plot, wave, at, out)
	elif node_id == at + "/pick":
		_pick_choices(sim, at, out)
	return out


static func _plan_choices(sim: Simulation, plot: Dictionary, wave: Dictionary, at: String, out: Array) -> void:
	var world: PlotWorld = sim.plot_world
	var night := night_state(sim)
	var anyone := not free_to_go(sim).is_empty() or not parties_back(sim).is_empty()
	var open: Array[Dictionary] = []
	for part: Dictionary in parts_of(plot, str(wave["id"])):
		if comes(world, part) and not list_line(sim, plot, part).is_empty():
			open.append(part)
	for part: Dictionary in open:
		if anyone and not (night["sent"] as Dictionary).has(part["id"]):
			out.append({"id": "%s/to/%s" % [at, part["id"]], "text": LINES["to"] % where(sim, plot, part),
				"effects": [{"pick": str(part["id"])}], "next": at + "/pick"})
	for helper: Dictionary in plot["finale"].get("helpers", []):
		if not _helper_free(sim, helper):
			continue
		for part: Dictionary in open:
			var suits: Array = helper.get("suits", [])
			if suits.is_empty() or suits.has(part["id"]):
				out.append({"id": "%s/helper/%s/%s" % [at, helper["id"], part["id"]],
					"text": LINES["helper"] % [helper["name"], where(sim, plot, part)],
					"effects": [{"helper": "%s/%s" % [helper["id"], part["id"]]}], "next": at + "/plan"})


static func _pick_choices(sim: Simulation, at: String, out: Array) -> void:
	var night := night_state(sim)
	var picking := str(night.get("picking", ""))
	if picking.is_empty():
		return
	var party: Array = (night["sent"] as Dictionary).get(picking, [])
	if party.is_empty():
		for back: Variant in parties_back(sim):
			out.append({"id": "%s/again/%s" % [at, (back as Array)[0]], "text": LINES["again"] % names_of(sim, back),
				"effects": [{"again": str((back as Array)[0])}], "next": at + "/plan"})
	if party.size() >= sim.tuning.get_int("plots.finale_party_most"):
		return
	for adventurer: Adventurer in free_to_go(sim):
		out.append({"id": "%s/send/%s" % [at, adventurer.id], "text": LINES["send"] % adventurer.name,
			"effects": [{"send": adventurer.id}], "next": at + "/pick"})


## A helper the clerk can place this wave: its flags hold, it has not gone
## home, and it is not placed already this wave.
static func _helper_free(sim: Simulation, helper: Dictionary) -> bool:
	var world: PlotWorld = sim.plot_world
	var night := night_state(sim)
	if not (helper.get("requires", []) as Array).all(func(flag: Variant) -> bool: return world.has_flag(str(flag))):
		return false
	if (night["gone_home"] as Array).has(helper["id"]):
		return false
	for placed: Variant in night["helpers"].values():
		if (placed as Array).has(helper["id"]):
			return false
	return true


## The clerk chooses a part to send someone to.
static func pick(sim: Simulation, part_id: String) -> void:
	night_state(sim)["picking"] = part_id


## Someone free is sent to the part being chosen for.
static func send(sim: Simulation, adventurer_id: String) -> void:
	var night := night_state(sim)
	var picking := str(night.get("picking", ""))
	if picking.is_empty():
		return
	var sent: Dictionary = night["sent"]
	if not sent.has(picking):
		sent[picking] = []
	(sent[picking] as Array).append(adventurer_id)
	(night["used"] as Array).append(adventurer_id)


## A party back from an earlier wave is sent again, whole.
static func again(sim: Simulation, first_id: String) -> void:
	var night := night_state(sim)
	var picking := str(night.get("picking", ""))
	for back: Variant in parties_back(sim):
		if not picking.is_empty() and str((back as Array)[0]) == first_id:
			night["sent"][picking] = (back as Array).duplicate()
			break
	var left: Array = []
	for party: Variant in night["returned"]:
		if not (party as Array).has(first_id):
			left.append(party)
	night["returned"] = left
	night["picking"] = ""


## The choosing for a part is done.
static func picked(sim: Simulation) -> void:
	var night := night_state(sim)
	var picking := str(night.get("picking", ""))
	if not picking.is_empty() and ((night["sent"] as Dictionary).get(picking, []) as Array).is_empty():
		(night["sent"] as Dictionary).erase(picking)
	night["picking"] = ""


## A helper placed at a part, "<helper>/<part>", for this wave.
static func place_helper(sim: Simulation, placing: String) -> void:
	var names := placing.split("/")
	if names.size() != 2:
		return
	var helpers: Dictionary = night_state(sim)["helpers"]
	if not helpers.has(names[1]):
		helpers[names[1]] = []
	(helpers[names[1]] as Array).append(names[0])


# ---------------------------------------------------------------------------
# Settling a wave (FIN-5 to FIN-10; PB125, PB126, PB128)


## The wave the night is on is settled: each part that comes, in order, then
## the places lost fall and the wave's hall line. say(speaker, text) says the
## reports in the talk; an empty Callable says nothing.
static func settle_wave(sim: Simulation, plot: Dictionary, say: Callable) -> void:
	var night := night_state(sim)
	var wave := current_wave(sim, plot)
	if wave.is_empty():
		return
	var world: PlotWorld = sim.plot_world
	night["picking"] = ""
	var falling := {}
	for part: Dictionary in parts_of(plot, str(wave["id"])):
		if not comes(world, part):
			continue
		var result := _settle_part(sim, plot, part, say)
		var place := str(part["place"])
		if result == "disaster" or (result == "lost" and not falling.has(place)):
			falling[place] = {"part": part["id"], "disaster": result == "disaster"}
	for place: Variant in falling:
		_fall(sim, plot, str(place), str(falling[place]["part"]), bool(falling[place]["disaster"]))
	for helper: Dictionary in plot["finale"].get("helpers", []):
		var placed := false
		for at: Variant in night["helpers"].values():
			placed = placed or (at as Array).has(helper["id"])
		if placed and bool(helper.get("once", false)):
			(night["gone_home"] as Array).append(helper["id"])
	night["helpers"] = {}
	night["sent"] = {}
	night["wave"] = int(night["wave"]) + 1


## A part's result (FIN-5 to FIN-7): its defence moved by its flags, the tier
## of the party sent and the helpers placed, within disaster and won.
static func result_of(defence: String, flag_steps: int, tier: String, helper_steps: int) -> String:
	var steps := RESULTS.find(defence) if RESULTS.has(defence) else RESULTS.find(DEFENCE)
	steps += flag_steps + int(TIER_STEPS.get(tier, 0)) + helper_steps
	return RESULTS[clampi(steps, 0, RESULTS.size() - 1)]


static func _settle_part(sim: Simulation, plot: Dictionary, part: Dictionary, say: Callable) -> String:
	var world: PlotWorld = sim.plot_world
	var night := night_state(sim)
	var flag_steps := 0
	for flag: Variant in part["weakened_by"]:
		flag_steps += 1 if world.has_flag(str(flag)) else 0
	for flag: Variant in part.get("worse_by", []):
		flag_steps -= 1 if world.has_flag(str(flag)) else 0
	var members: Array[Adventurer] = []
	for id: Variant in (night["sent"] as Dictionary).get(part["id"], []):
		var adventurer := sim.find_adventurer(str(id))
		if adventurer != null and adventurer.alive and adventurer.on_roster:
			members.append(adventurer)
	var tier := ""
	if not members.is_empty():
		tier = _fight(sim, plot, part, members)
	var helper_steps := 0
	for helper_id: Variant in (night["helpers"] as Dictionary).get(part["id"], []):
		helper_steps += _helper_step(world, _helper(plot, str(helper_id)))
	var result := result_of(str(part.get("defence", DEFENCE)), flag_steps, tier, helper_steps)
	night["results"][part["id"]] = result
	night["tiers"][part["id"]] = tier
	var ids: Array = members.map(func(adventurer: Adventurer) -> String: return adventurer.id)
	if not members.is_empty() and not NOT_BACK.has(tier):
		var back := able_of(sim, ids)
		if not back.is_empty():
			(night["returned"] as Array).append(back)
			_say(say, NARRATOR, (LINES["back_one"] if back.size() == 1 else LINES["back_many"]) % names_of(sim, back))
	_say(say, RUNNER, PlotLines.say(part["results"][result], world))
	Plots._event(sim, "finale_part", {"plot": plot["id"], "part": part["id"], "sent": ids, "tier": tier,
		"result": result})
	return result


## The part fought as a quest with no road and no kit (PB125): its composed
## rank and tags, its hazards hidden; the fit, the roll and the harm on the
## plot stream. The harm is done; returns the tier's id.
static func _fight(sim: Simulation, plot: Dictionary, part: Dictionary, members: Array[Adventurer]) -> String:
	var composed: Dictionary = night_state(sim)["parts"].get(part["id"], {})
	var quest := Quest.new()
	quest.title = str(part["name"])
	quest.true_rank = int(composed.get("rank", sim.data.rank_value(str(part["rank"]))))
	quest.visible_tags.assign(composed.get("tags", part["tags"]))
	for hazard: Dictionary in part["hazards"]:
		quest.hidden_hazards.append(str(hazard["tag"]))
	quest.party_size = members.size()
	quest.work_days = 1
	quest.distance_days = 0
	var combined := Talents.combine(members, sim.data)
	var extras := sim._fit_extras(members, quest, combined)
	extras["armoury"] = []
	var fit := Fit.breakdown(Resolver.fit_members(members, sim.tuning), Resolver.fit_quest(quest), sim.data, extras)
	var rng := stream(sim, plot, "finale:%s" % part["id"])
	# A roll a test forces comes first, as for any job (Simulation._next_roll).
	var roll := int(sim.forced_rolls.pop_front()) if not sim.forced_rolls.is_empty() \
		else rng.randi_range(sim.tuning.get_int("roll.min"), sim.tuning.get_int("roll.max"))
	var tier := Outcome.tier_after_roll(sim.tuning.tiers(), Outcome.margin(int(fit["fit"]), roll), roll, sim.tuning)
	var ids: Array[String] = []
	for adventurer: Adventurer in members:
		ids.append(adventurer.id)
	var fates := Outcome.roll_harm(ids, tier, rng, Resolver.harm_weights(members, sim.tuning))
	var spared: Array[Dictionary] = []
	Resolver.apply_harm_talents(fates, spared, ids, combined, tier, quest)
	var place := where(sim, plot, part)
	for adventurer: Adventurer in members:
		var fate := str(fates.get(adventurer.id, Outcome.FATE_NONE))
		if fate == Outcome.FATE_DEAD:
			(night_state(sim)["ordered"] as Array).append(adventurer.id)
			sim.inquiry_record.append({"day": sim.calendar.day, "kind": ORDER, "who": [adventurer.id],
				"detail": LINES["order"] % place, "refs": {"plot": plot["id"], "part": part["id"]}})
		PlotVisits.harm(sim, adventurer, fate, rng, "finale:%s" % part["id"])
	return str(tier["id"])


static func _helper(plot: Dictionary, helper_id: String) -> Dictionary:
	for helper: Dictionary in plot["finale"].get("helpers", []):
		if str(helper["id"]) == helper_id:
			return helper
	return {}


## A helper's step: one better, or one worse when a flag it needs is not set.
static func _helper_step(world: PlotWorld, helper: Dictionary) -> int:
	if helper.is_empty():
		return 0
	for flag: Variant in helper.get("worse_without", []):
		if not world.has_flag(str(flag)):
			return -1
	return 1


## A place falls (FIN-9, FIN-10): marked, and each person who lives there hurt
## or killed by one draw on the plot stream, harder in a disaster.
static func _fall(sim: Simulation, plot: Dictionary, place: String, part_id: String, disaster: bool) -> void:
	var night := night_state(sim)
	if (night["lost"] as Array).has(place):
		return
	(night["lost"] as Array).append(place)
	Places.fall(sim.fallen_places, place, str(plot["id"]), sim.calendar.day)
	Plots._event(sim, "place_fell", {"plot": plot["id"], "place": place, "part": part_id})
	var rng := stream(sim, plot, "people:%s" % place)
	var killed := sim.tuning.get_int("plots.finale_disaster_killed_percent" if disaster
		else "plots.finale_killed_percent")
	var hurt := sim.tuning.get_int("plots.finale_hurt_percent")
	var ids := sim.town.keys()
	ids.sort()
	for id: Variant in ids:
		var person: Townsperson = sim.town[id]
		if person.lives_at != place:
			continue
		var draw := rng.randi_range(1, 100)
		if draw <= killed:
			night["people"][str(id)] = {"harm": KILLED, "place": place}
		elif draw <= killed + hurt:
			night["people"][str(id)] = {"harm": HURT, "place": place}


## A generator on the plot stream for one of the night's draws.
static func stream(sim: Simulation, plot: Dictionary, key: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = ("%d|plot:%s:%d:%s" % [sim.rng_seed, plot["id"],
		int((sim.plot_world as PlotWorld).running.get("start_day", 0)), key]).hash()
	return rng


static func _say(say: Callable, speaker: String, text: String) -> void:
	if say.is_valid() and not text.is_empty():
		say.call(speaker, text)


# ---------------------------------------------------------------------------
# Dawn (FIN-12, FIN-13; PB129)


## After the last wave: the result by the places lost, said with its text and
## the town's dead and hurt, and its flags, awareness and agents' statuses.
static func dawn(sim: Simulation, plot: Dictionary, say: Callable) -> void:
	var night := night_state(sim)
	if not str(night.get("result", "")).is_empty():
		return
	var world: PlotWorld = sim.plot_world
	var results: Array = plot["finale"]["results"]
	var result: Dictionary = results.back()
	for each: Dictionary in results:
		if int(each["max_places_lost"]) >= (night["lost"] as Array).size():
			result = each
			break
	night["result"] = str(result["id"])
	_say(say, NARRATOR, PlotLines.say(result["text"], world))
	for place: Variant in night["lost"]:
		var place_name := str(sim.data.place_def(str(place)).get("name", place))
		for harm: String in [KILLED, HURT]:
			var names: Array[String] = []
			var ids: Array = (night["people"] as Dictionary).keys()
			ids.sort()
			for id: Variant in ids:
				var befell: Dictionary = night["people"][id]
				if str(befell["place"]) == str(place) and str(befell["harm"]) == harm:
					var person: Townsperson = sim.town.get(str(id))
					names.append(person.name if person != null else str(id))
			if not names.is_empty():
				var listed := ", ".join(PackedStringArray(names))
				_say(say, NARRATOR, LINES["dead_at" if harm == KILLED else "hurt_at"] % [place_name, listed])
	PlotResults.apply_effects(sim, plot, {"route": ""}, {"flags": result["flags"], "tracks": {},
		"awareness": int(result["awareness"]), "agent_status": result.get("agent_status", {}), "hall_talk": []}, false)


# ---------------------------------------------------------------------------
# The night's end (PB118)


## At the night's day end (Plots.night): what the clerk has not played is
## played out with nobody more sent, dawn if it has not come, and the talks
## still open finished. {"result", "places_lost", "people"} for Plots._end.
static func settle(sim: Simulation, plot: Dictionary) -> Dictionary:
	var running: Dictionary = (sim.plot_world as PlotWorld).running
	if not running.has("night"):
		compose(sim, plot)
	var night := night_state(sim)
	while not current_wave(sim, plot).is_empty():
		settle_wave(sim, plot, Callable())
	dawn(sim, plot, Callable())
	for which: String in [ENTRY, NIGHT]:
		var talk: Conversation = sim.conversations.get(key_for(str(plot["id"]), which))
		if talk != null and not talk.ended:
			talk.finish(DAWN)
	var people := {}
	for id: Variant in night["people"]:
		people[str(id)] = (night["people"][id] as Dictionary).duplicate()
	return {"result": str(night["result"]), "places_lost": (night["lost"] as Array).duplicate(), "people": people}
