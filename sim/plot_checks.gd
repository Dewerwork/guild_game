class_name PlotChecks
extends RefCounted
## Checks the villain and the plots (plot build brief, sections 7 to 9), in
## plain words for whoever wrote them, and lists what is not wrong but waits
## (section 8). GameData.validate and GameData.warnings call these.
##
## Each problem starts with where it is: "Plot barrow_rising, beat
## hollin_graves, slip graves: ...". The checks repeat the workbench's
## (LOD-2), so a hand-edited file is caught too.

const ID_PATTERN := "^[a-z0-9_]+$"
const FLAG_SOURCES := "a flag is set by a band, a visit, a chase, a recon, a finale result or a villain lesson"

static var _id_regex: RegEx


# ---------------------------------------------------------------------------
# Problems


## Every problem with the villain and the plots.
static func validate(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	if data.villains.is_empty() and data.plots.is_empty():
		return problems
	if data.villains.size() > 1:
		problems.append("data/villains/ holds %d villains; there is one villain (DES-2)." % data.villains.size())
	if data.villains.is_empty():
		problems.append("There are plots in data/plots/ but no villain in data/villains/.")
	var flags_set := _flags_set(data)
	for villain: Dictionary in data.villains:
		problems.append_array(_villain_problems(data, villain, flags_set))
	for plot: Dictionary in data.plots:
		problems.append_array(_plot_problems(data, plot, flags_set))
	problems.append_array(_chain_problems(data))
	problems.append_array(_key_fact_problems(data))
	problems.append_array(name_problems(data))
	if problems.is_empty():
		problems.append_array(_visit_graph_problems(data))
		problems.append_array(_finale_graph_problems(data))
	return problems


## S39 (plot P6 brief, 8): the graph made from the visit scenes passes the
## dialog checks, which catches a scene's text with {braces} the game would
## try to fill. Only once the scenes themselves are sound.
static func _visit_graph_problems(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	var nodes := PlotVisits.graph_nodes(data)
	if nodes.is_empty():
		return problems
	var graph := DialogScript.from_dict({"start": "rest", "hub": "rest", "player": "clerk", "nodes": nodes},
		PlotVisits.GRAPH)
	for problem: String in graph.validate(VisitTalk.SPEC):
		problems.append("The visit scenes: %s" % problem)
	return problems


## S40 (plot P7 brief, 8): the graph made from the finales passes the dialog
## checks against the night's context, once the finales are sound.
static func _finale_graph_problems(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	var nodes := PlotFinale.graph_nodes(data)
	if nodes.is_empty():
		return problems
	var graph := DialogScript.from_dict({"start": "rest", "hub": "rest", "player": "clerk", "nodes": nodes},
		PlotFinale.GRAPH)
	for problem: String in graph.validate(FinaleTalk.SPEC):
		problems.append("The finale's night: %s" % problem)
	return problems


static func _villain_problems(data: GameData, villain: Dictionary, flags_set: Dictionary) -> Array[String]:
	var problems: Array[String] = []
	var where := "Villain %s" % _s(villain, "id")
	_shape(where, villain, "villain", data, problems, PlotContent.FILE_EXTRAS)
	var facts := {}
	_note_facts(where, "the villain", _a(villain, "facts"), facts, problems)
	for agent: Variant in _a(villain, "agents"):
		_note_facts(where, "agent %s" % _s(agent, "id"), _a(agent, "facts"), facts, problems)
	_unique(where, "agent", _a(villain, "agents"), problems)
	_unique(where, "villain lesson", _a(villain, "villain_lessons"), problems)
	var every_fact := _every_fact(data)
	for agent: Variant in _a(villain, "agents"):
		var at := "%s, agent %s" % [where, _s(agent, "id")]
		for fact: Variant in _a(_o(agent, "if_caught"), "facts"):
			if not facts.has(str(fact)):
				problems.append("%s: if_caught names the fact %s, which is not one of the villain's or its agents' facts." % [at, fact])
		problems.append_array(_scene_problems(at + ", if_caught", _a(_o(agent, "if_caught"), "scene"), facts))
		_level_problems(at, _a(agent, "reactions"), problems)
		for reaction: Variant in _a(agent, "reactions"):
			_effect_problems(data, "%s, awareness reaction %d" % [at, _n(reaction, "level")], _a(reaction, "effects"), problems)
	for fact: Variant in _a(_o(villain, "hunt"), "needs"):
		if not every_fact.has(str(fact)):
			problems.append("%s: the hunt needs the fact %s, which is not a fact of the villain or any plot." % [where, fact])
	var hunt_plot := _s(_o(villain, "hunt"), "plot")
	if not hunt_plot.is_empty() and PlotContent.plot(data, hunt_plot).is_empty():
		problems.append("%s: the hunt is the plot %s, which is not a plot in data/plots/." % [where, hunt_plot])
	_level_problems(where, _a(_o(villain, "awareness"), "reactions"), problems)
	var results := _every_result(data)
	for lesson: Variant in _a(villain, "villain_lessons"):
		var at := "%s, villain lesson %s" % [where, _s(lesson, "id")]
		for result: Variant in _a(lesson, "after_results"):
			if not results.has(str(result)):
				problems.append("%s: after_results names %s, which is not a finale result of any plot." % [at, result])
		_flags_read(where, "villain lesson %s requires" % _s(lesson, "id"), _a(lesson, "requires"), flags_set, problems)
		_flags_read(where, "villain lesson %s excludes" % _s(lesson, "id"), _a(lesson, "excludes"), flags_set, problems)
	return problems


## Awareness reactions, the villain's or an agent's: each at a level from 1
## to 100, and no two at one level.
static func _level_problems(where: String, reactions: Array, problems: Array[String]) -> void:
	var levels := {}
	for reaction: Variant in reactions:
		var level := _n(reaction, "level")
		if level < 1:
			problems.append("%s: an awareness reaction is at level %d; levels run from 1 to 100." % [where, level])
		elif levels.has(level):
			problems.append("%s: two awareness reactions are at level %d." % [where, level])
		levels[level] = true


static func _plot_problems(data: GameData, plot: Dictionary, flags_set: Dictionary) -> Array[String]:
	var problems: Array[String] = []
	var plot_id := _s(plot, "id")
	var where := "Plot %s" % plot_id
	var extras: Array[String] = PlotContent.FILE_EXTRAS.duplicate()
	extras.append_array(PlotContent.LOADED_KEYS)
	_shape(where, plot, "plot", data, problems, extras)
	_shape(where + ", facts.json", plot.get("facts_file", {}), "facts_file", data, problems, PlotContent.FILE_EXTRAS)
	for beat: Variant in _a(plot, "beats"):
		_shape("%s, beat %s" % [where, _s(beat, "id")], beat, "beat", data, problems, PlotContent.FILE_EXTRAS)
	for ripple: Variant in _a(plot, "ripples"):
		_shape("%s, ripple %s" % [where, _s(ripple, "id")], ripple, "ripple", data, problems, PlotContent.FILE_EXTRAS)
	_shape(where + ", finale", plot.get("finale", {}), "finale", data, problems, PlotContent.FILE_EXTRAS)
	# Facts and their scope (PB4).
	var facts := {}
	_note_facts(where, "the villain", _a(PlotContent.villain(data), "facts"), facts, [])
	for agent: Variant in _a(PlotContent.villain(data), "agents"):
		_note_facts(where, "agent %s" % _s(agent, "id"), _a(agent, "facts"), facts, [])
	_note_facts(where, "facts.json", _a(plot, "facts"), facts, problems)
	for beat: Variant in _a(plot, "beats"):
		_note_facts(where, "beat %s" % _s(beat, "id"), _a(beat, "facts"), facts, problems)
	for pair: Array in _fact_lists(plot):
		for fact: Variant in pair[1]:
			if fact is Dictionary:
				problems.append_array(_fact_problems("%s, %s" % [where, pair[0]], fact, data, flags_set))
	for fact: Variant in _a(plot, "tells"):
		_fact_ref(where, "tells", str(fact), facts, problems)
	problems.append_array(_pool_problems(data, where, plot, flags_set))
	# Tracks, routes and stages.
	var routes := {}
	_unique(where, "track", _a(plot, "tracks"), problems)
	for track: Variant in _a(plot, "tracks"):
		_unique(where, "route", _a(track, "routes"), problems, routes)
		problems.append_array(_track_problems(where, plot, track, flags_set))
	_unique(where, "stage", _a(plot, "stages"), problems)
	problems.append_array(_stage_problems(where, _a(plot, "stages")))
	for stage: Variant in _a(plot, "stages"):
		_effect_problems(data, "%s, stage %s" % [where, _s(stage, "id")], _a(stage, "effects"), problems)
	var start := _o(plot, "start")
	_flags_read(where, "start requires", _a(start, "requires"), flags_set, problems)
	_flags_read(where, "start excludes", _a(start, "excludes"), flags_set, problems)
	var lessons := {}
	for lesson: Variant in _a(PlotContent.villain(data), "villain_lessons"):
		lessons[_s(lesson, "id")] = true
	for lesson: Variant in _a(start, "answers_lessons"):
		if not lessons.has(str(lesson)):
			problems.append("%s: answers_lessons names %s, which is not one of the villain's lessons." % [where, lesson])
	var agents := {}
	for agent: Variant in _a(PlotContent.villain(data), "agents"):
		agents[_s(agent, "id")] = true
	for agent: Variant in _a(plot, "agents"):
		if not agents.has(str(agent)):
			problems.append("%s: agents names %s, which is not one of the villain's agents." % [where, agent])
	# Beats, ripples and the finale.
	var groups := {}
	for beat: Variant in _a(plot, "beats"):
		if beat is Dictionary:
			problems.append_array(_beat_problems(data, where, plot, beat, facts, flags_set))
			var group := _s(beat, "variant_group")
			if not group.is_empty():
				var priority := _n(beat, "priority")
				var key := "%s|%d" % [group, priority]
				if groups.has(key):
					problems.append("%s: beats %s and %s share the variant group %s and the priority %d; give them different priorities." % [
						where, groups[key], _s(beat, "id"), group, priority])
				else:
					groups[key] = _s(beat, "id")
	for ripple: Variant in _a(plot, "ripples"):
		if ripple is Dictionary:
			problems.append_array(_ripple_problems(data, where, plot, ripple, facts, flags_set))
	if plot.get("finale") is Dictionary:
		problems.append_array(_finale_problems(data, where, plot, plot["finale"], facts, flags_set))
	for site: Array in _line_sites(plot):
		problems.append_array(_line_problems(site[0], site[1], site[2], flags_set))
	return problems


## The ordinary pool and the hall during a plot (S29 to S31; RUN-13, EFF-7).
static func _pool_problems(data: GameData, where: String, plot: Dictionary, flags_set: Dictionary) -> Array[String]:
	var problems: Array[String] = []
	var ranges: Array = _a(plot, "pool").filter(func(days: Variant) -> bool: return days is Array and days.size() == 2)
	for days: Array in ranges:
		if _num(days[0]) > _num(days[1]):
			problems.append("%s: pool range [%d, %d] runs backwards." % [where, _num(days[0]), _num(days[1])])
		elif _num(days[0]) < 1:
			problems.append("%s: pool range [%d, %d] starts on day %d; plot days start at 1." % [where, _num(days[0]),
				_num(days[1]), _num(days[0])])
	for i: int in ranges.size():
		for j: int in range(i + 1, ranges.size()):
			var a: Array = ranges[i]
			var b: Array = ranges[j]
			if _num(a[0]) <= _num(a[1]) and _num(b[0]) <= _num(b[1]) and _num(a[0]) <= _num(b[1]) and _num(b[0]) <= _num(a[1]):
				problems.append("%s: pool ranges [%d, %d] and [%d, %d] overlap." % [where, _num(a[0]), _num(a[1]), _num(b[0]),
					_num(b[1])])
	for quest: Variant in _a(plot, "withdraws"):
		if data.quest_def(str(quest)).is_empty():
			problems.append("%s: withdraws %s, which is not a quest in data/quests/." % [where, quest])
	for talk: Variant in _a(plot, "hall_days"):
		var day := _n(talk, "day")
		if day < 1:
			problems.append("%s: hall talk on day %d; plot days start at 1." % [where, day])
		if _s(talk, "who").strip_edges().is_empty():
			problems.append("%s: hall talk on day %d has no who; say who is heard, as \"A carter, at the counter\"." % [where, day])
		if PlotLines.is_blank(_line(talk, "text")):
			problems.append("%s: hall talk on day %d has no line." % [where, day])
		_flags_read(where, "hall talk on day %d requires" % day, _a(talk, "requires"), flags_set, problems)
		_flags_read(where, "hall talk on day %d excludes" % day, _a(talk, "excludes"), flags_set, problems)
	return problems


## Every line of a plot with where it is: [where, label, line] (S19).
static func _line_sites(plot: Dictionary) -> Array:
	var out: Array = []
	var where := "Plot %s" % _s(plot, "id")
	for talk: Variant in _a(plot, "hall_days"):
		out.append([where, "hall talk on day %d" % _n(talk, "day"), _line(talk, "text")])
	for beat: Variant in _a(plot, "beats"):
		for slip: Variant in _a(beat, "slips"):
			var at := "%s, beat %s, slip %s" % [where, _s(beat, "id"), _s(slip, "id")]
			out.append([at, "client_text", _line(slip, "client_text")])
			for question: Variant in _a(_o(slip, "interview"), "questions"):
				for field: String in ["answer", "warm", "pressing", "truth"]:
					out.append([at, "question %s %s" % [_s(question, "id"), field], _line(question, field)])
			for i: int in _a(slip, "observations").size():
				var observation: Variant = _a(slip, "observations")[i]
				for field: String in ["line", "unnoticed", "bold", "cautious", "chatty", "reserved"]:
					out.append([at, "observation %d %s" % [i + 1, field], _line(observation, field)])
			var debrief := _o(slip, "debrief")
			_debrief_sites(out, at, "", _o(debrief, "endings"), _a(debrief, "harms"), {
				"concern": _o(debrief, "concern"), "next": _o(debrief, "next")})
			out.append([at, "the ignored line", _line(_o(debrief, "ignored"), "text")])
			_hall_talk_sites(out, at, "the %s band's", _o(slip, "bands"))
			var cause := _o(slip, "cause")
			if not cause.is_empty():
				_debrief_sites(out, at, "cause ", _o(cause, "endings"), _a(cause, "harms"), {"next": _o(cause, "next")})
				_hall_talk_sites(out, at, "the cause's %s band's", _o(cause, "bands"))
	var finale := _o(plot, "finale")
	for part: Variant in _a(finale, "parts"):
		for result: Variant in _o(part, "results"):
			out.append([where + ", finale", "part %s's %s result" % [_s(part, "id"), result],
				_line(_o(part, "results"), str(result))])
	for wave: Variant in _a(finale, "waves"):
		out.append([where + ", finale", "wave %s" % _s(wave, "id"), _line(wave, "text")])
	for result: Variant in _a(finale, "results"):
		out.append([where + ", finale", "result %s" % _s(result, "id"), _line(result, "text")])
	return out


static func _debrief_sites(out: Array, at: String, prefix: String, endings: Dictionary, harms: Array,
		groups: Dictionary) -> void:
	for ending: Variant in endings:
		if endings[ending] is Array:
			for entry: Variant in endings[ending]:
				out.append([at, "%sending %s %s" % [prefix, ending, _s(entry, "temperament")], _line(entry, "text")])
		else:
			out.append([at, "%sending %s" % [prefix, ending], endings[ending]])
	for i: int in harms.size():
		out.append([at, "%sharm %d" % [prefix, i + 1], harms[i]])
	for group: String in groups:
		for field: Variant in groups[group]:
			out.append([at, "%s%s %s" % [prefix, group, field], groups[group][field]])


static func _hall_talk_sites(out: Array, at: String, label: String, bands: Dictionary) -> void:
	for band: Variant in bands:
		var talk := _a(bands[band], "hall_talk")
		for i: int in talk.size():
			out.append([at, (label % band) + " hall talk %d" % (i + 1), _line(talk[i], "text")])


## Whether a slip question is a lie.
static func _lies(question: Variant) -> bool:
	return question is Dictionary and bool((question as Dictionary).get("lie", false))


## The fields only a lie may have that a question sets: truth, truth_fact,
## gives_pressing and gives_fact (S37).
static func _lie_fields(question: Variant) -> Array[String]:
	var out: Array[String] = []
	if not PlotLines.is_blank(_line(question, "truth")):
		out.append("truth")
	for field: String in ["truth_fact", "gives_fact"]:
		if not _s(question, field).is_empty():
			out.append(field)
	if question is Dictionary and bool((question as Dictionary).get("gives_pressing", false)):
		out.append("gives_pressing")
	return out


## A line's variants: each says something and is chosen by a flag (S19), and
## the flags it reads are set somewhere (R12).
static func _line_problems(where: String, label: String, line: Variant, flags_set: Dictionary) -> Array[String]:
	var problems: Array[String] = []
	if not line is Dictionary:
		return problems
	for variant: Variant in _a(line, "variants"):
		if not variant is Dictionary:
			continue
		if _a(variant, "requires").is_empty() and _a(variant, "excludes").is_empty():
			problems.append("%s, %s: a variant needs requires or excludes; without either it would always be said." % [where, label])
		if _s(variant, "text").strip_edges().is_empty():
			problems.append("%s, %s: a variant has no text." % [where, label])
	_flags_read(where, "%s has a variant that reads" % label, PlotLines.flags(line), flags_set, problems)
	return problems


## A line field of a record, as written (a string or an object), or "".
static func _line(record: Variant, key: String) -> Variant:
	if record is Dictionary and ((record as Dictionary).get(key) is String or (record as Dictionary).get(key) is Dictionary):
		return record[key]
	return ""


## Each plot fact list with where it is: [label, facts].
static func _fact_lists(plot: Dictionary) -> Array:
	var out: Array = [["facts.json", _a(plot, "facts")]]
	for beat: Variant in _a(plot, "beats"):
		out.append(["beat %s" % _s(beat, "id"), _a(beat, "facts")])
	return out


static func _fact_problems(where: String, fact: Dictionary, data: GameData, flags_set: Dictionary) -> Array[String]:
	var problems: Array[String] = []
	var id := _s(fact, "id")
	var place := _s(fact, "place")
	# A marker needs somewhere on the map (P11, PB163): a region place, or a
	# town place, on the guild's cell.
	if [PlotContent.LANDS_MAP, PlotContent.LANDS_BOTH].has(_s(fact, "lands")) and place.is_empty() \
			and _s(fact, "region_place").is_empty():
		problems.append("%s: the fact %s lands on the map but has no place." % [where, id])
	if not place.is_empty() and data.place_def(place).is_empty():
		problems.append("%s: the fact %s is at %s, which is not a place in data/places/." % [where, id, place])
	var region_place := _s(fact, "region_place")
	if not region_place.is_empty() and not PlotContent.region_places().has(region_place):
		problems.append("%s: the fact %s's region_place %s is not a place on the region map." % [where, id, region_place])
	var stale := _s(fact, "stale_after")
	if not stale.is_empty():
		_flags_read(where, "the fact %s goes stale after" % id, [stale], flags_set, problems)
	return problems


static func _track_problems(where: String, plot: Dictionary, track: Variant, flags_set: Dictionary) -> Array[String]:
	var problems: Array[String] = []
	var track_id := _s(track, "id")
	var at := "%s, track %s" % [where, track_id]
	var routes := _a(track, "routes")
	if routes.is_empty():
		problems.append("%s has no routes; a track needs at least its fallback." % at)
		return problems
	var fallbacks: Array = routes.filter(func(route: Variant) -> bool: return route is Dictionary and bool(route.get("fallback", false)))
	if fallbacks.size() != 1:
		problems.append("%s has %d fallback routes; it needs exactly one." % [at, fallbacks.size()])
	for route: Variant in routes:
		_flags_read(where, "route %s is blocked by" % _s(route, "id"), _a(route, "blocked_by"), flags_set, problems)
	if fallbacks.size() == 1:
		var fallback: Dictionary = fallbacks[0]
		if routes.back() != fallback or not _a(fallback, "blocked_by").is_empty():
			problems.append("%s: the fallback route, %s, must come last and be blocked by nothing." % [at, _s(fallback, "id")])
		if not _can_fill(plot, track_id, fallback):
			problems.append("%s: the fallback route, %s, has no way to fill; give it growth, or a beat or ripple on it that adds to %s." % [
				at, _s(fallback, "id"), track_id])
	return problems


## Whether a fallback route can fill its track: growth of its own, or a beat
## or ripple on it that adds to the track (DES-4).
static func _can_fill(plot: Dictionary, track_id: String, fallback: Dictionary) -> bool:
	if _n(fallback, "growth") > 0:
		return true
	var route := _s(fallback, "id")
	for beat: Variant in _a(plot, "beats"):
		if _s(beat, "route") != route:
			continue
		for slip: Variant in _a(beat, "slips"):
			for band: Variant in _o(slip, "bands").values():
				if _n(_o(band, "tracks"), track_id) > 0:
					return true
	for ripple: Variant in _a(plot, "ripples"):
		if _s(ripple, "route") == route and _n(_o(ripple, "track_nudge"), track_id) > 0:
			return true
	return false


static func _stage_problems(where: String, stages: Array) -> Array[String]:
	var problems: Array[String] = []
	if stages.is_empty():
		problems.append("%s has no stages; a plot needs at least one, from 0." % where)
		return problems
	if _n(stages[0], "from_pct") != 0:
		problems.append("%s: the first stage, %s, starts at %d; the first stage starts at 0." % [where, _s(stages[0], "id"),
			_n(stages[0], "from_pct")])
	for i: int in range(1, stages.size()):
		if _n(stages[i], "from_pct") <= _n(stages[i - 1], "from_pct"):
			problems.append("%s: stage %s starts at %d, no later than the stage before it; each stage starts later than the last." % [
				where, _s(stages[i], "id"), _n(stages[i], "from_pct")])
	return problems


static func _beat_problems(data: GameData, where: String, plot: Dictionary, beat: Dictionary, facts: Dictionary,
		flags_set: Dictionary) -> Array[String]:
	var problems: Array[String] = []
	var beat_id := _s(beat, "id")
	var at := "%s, beat %s" % [where, beat_id]
	var kind := _s(beat, "kind")
	var entry := _s(beat, "entry")
	var slips := _a(beat, "slips")
	var visit := _o(beat, "visit")
	if kind == "quest":
		if entry.is_empty():
			problems.append("%s: a quest beat needs an entry: posted, observed or ripple." % at)
		elif entry == "ripple" and not slips.is_empty():
			problems.append("%s: a beat with ripple entry has no slips; its facts are found through ripples and visits." % at)
		elif entry != "ripple":
			if slips.is_empty():
				problems.append("%s: a quest beat that is posted or observed needs at least one slip." % at)
			if _n(beat, "window_days") < 1:
				problems.append("%s: window_days is %d; a quest beat that is posted or observed needs a window of at least 1 day." % [
					at, _n(beat, "window_days")])
		if not visit.is_empty():
			problems.append("%s: only a visit beat has a visit; leave it {}." % at)
	elif kind == "visit":
		if not entry.is_empty():
			problems.append("%s: a visit beat has no entry; leave it \"\"." % at)
		if not slips.is_empty():
			problems.append("%s: a visit beat has no slips." % at)
		if visit.is_empty():
			problems.append("%s: a visit beat needs a visit." % at)
	var appear := _o(beat, "appear")
	var flag := _s(appear, "after_flag")
	if not flag.is_empty() and _n(appear, "at_progress_pct") > 0:
		problems.append("%s appears both after a flag and at a progress; give it one anchor or none." % at)
	if not flag.is_empty():
		_flags_read(where, "beat %s appears after" % beat_id, [flag], flags_set, problems)
	_flags_read(where, "beat %s requires" % beat_id, _a(beat, "requires"), flags_set, problems)
	_flags_read(where, "beat %s excludes" % beat_id, _a(beat, "excludes"), flags_set, problems)
	var route := _s(beat, "route")
	if not route.is_empty() and PlotContent.track_of_route(plot, route).is_empty():
		problems.append("%s: route %s is not a route of this plot." % [at, route])
	_unique(at, "slip", slips, problems)
	for slip: Variant in slips:
		if slip is Dictionary:
			problems.append_array(_slip_problems(data, at, plot, slip, facts, flags_set))
	if kind == "visit" and not visit.is_empty():
		problems.append_array(_visit_problems(data, where, beat_id, plot, visit, facts))
	return problems


static func _slip_problems(data: GameData, beat_where: String, plot: Dictionary, slip: Dictionary,
		facts: Dictionary, flags_set: Dictionary) -> Array[String]:
	var problems: Array[String] = []
	var at := "%s, slip %s" % [beat_where, _s(slip, "id")]
	var client: Variant = slip.get("client")
	if client is String and not (client as String).is_empty() and data.townsperson_def(client).is_empty() \
			and data.staff_def(client).is_empty():
		problems.append("%s: the client %s is not in data/townsfolk/ or data/staff/; give an id, or {\"name\", \"about\"} for someone seen only once." % [
			at, client])
	var place := _s(slip, "place")
	if not place.is_empty() and data.place_def(place).is_empty():
		problems.append("%s: the place %s is not in data/places/." % [at, place])
	var region_place := _s(slip, "region_place")
	if not region_place.is_empty() and not PlotContent.region_places().has(region_place):
		problems.append("%s: region_place %s is not a place on the region map." % [at, region_place])
	var fell := _o(slip, "fell_through")
	_flags_read(at, "fell_through requires", _a(fell, "requires"), flags_set, problems)
	var truth := _o(slip, "truth")
	var road := _s(truth, "road")
	if not road.is_empty() and data.road_def(road).is_empty():
		problems.append("%s: the road %s is not in data/roads/." % [at, road])
	var true_tags := _a(truth, "tags")
	_tags(data, at, "the true tags", true_tags, problems)
	_tags(data, at, "visible_tags", _a(truth, "visible_tags"), problems)
	_tags(data, at, "return_tags", _a(truth, "return_tags"), problems)
	_tags(data, at, "the disruption", _a(_o(slip, "disruption"), "tags"), problems)
	_tags(data, at, "the rumours", _o(slip, "rumours").keys(), problems)
	var hazard_tags := {}
	for hazard: Variant in _a(truth, "hazards"):
		var tag := _s(hazard, "tag")
		hazard_tags[tag] = true
		_tags(data, at, "a hazard", [tag], problems)
		if not true_tags.has(tag):
			problems.append("%s: the hazard %s is not one of the true tags." % [at, tag])
		var revealed := _s(hazard, "revealed_by")
		if not revealed.is_empty():
			_fact_ref(at, "the hazard %s" % tag, revealed, facts, problems)
	for tag: Variant in _a(truth, "visible_tags"):
		if hazard_tags.has(str(tag)):
			problems.append("%s: %s is both a visible tag and a hazard." % [at, tag])
		elif not true_tags.has(tag):
			problems.append("%s: %s is a visible tag but not one of the true tags." % [at, tag])
	if _n(truth, "party_min") > _n(truth, "party_max"):
		problems.append("%s: party_min is more than party_max." % at)
	var most := data.tuning.get_int("party.max_size")
	for field: String in ["party_min", "party_max"]:
		if _n(truth, field) > most:
			problems.append("%s: %s is %d; a party is at most %d." % [at, field, _n(truth, field), most])
	if _n(slip, "party_asked") > most:
		problems.append("%s: party_asked is %d; a party is at most %d." % [at, _n(slip, "party_asked"), most])
	if truth.get("puzzle") is Dictionary:
		problems.append_array(Puzzle.validate_block(at, truth["puzzle"], data))
	for fact: Variant in _a(_o(slip, "disruption"), "facts"):
		_fact_ref(at, "disruption", str(fact), facts, problems)
	var questions := _a(_o(slip, "interview"), "questions")
	_unique(at, "question", questions, problems)
	var question_ids := {}
	for question: Variant in questions:
		question_ids[_s(question, "id")] = true
	for question: Variant in questions:
		var what := "question %s" % _s(question, "id")
		for node: Variant in _a(question, "after_nodes"):
			if not question_ids.has(str(node)):
				problems.append("%s, %s: after_nodes names %s, which is not a question of this slip." % [at, what, node])
		for fact: Variant in _a(question, "after_facts"):
			_fact_ref(at, what, str(fact), facts, problems)
		for field: String in ["reveals", "truth_fact", "gives_fact"]:
			if not _s(question, field).is_empty():
				_fact_ref(at, what, _s(question, field), facts, problems)
	# The interview (plot P4 brief, 7.7): S33 to S35.
	var stuck := _questions_stuck(questions)
	for question: Variant in questions:
		var what := "%s, question %s" % [at, _s(question, "id")]
		if _s(question, "topic").strip_edges().is_empty():
			problems.append("%s: the topic is empty; it is said as \"You ask {topic}.\", so write it to follow \"ask\", as \"what he saw\"." % what)
		if stuck.has(_s(question, "id")):
			problems.append("%s: it opens only after itself (%s); it could never be asked." % [what,
				", ".join(PackedStringArray(stuck[_s(question, "id")]))])
		if _s(question, "conf").is_empty():
			if not _s(question, "reveals").is_empty():
				problems.append("%s: it reveals %s but has no conf; it is %s." % [what, _s(question, "reveals"), _and(CaseNotes.LEVELS, "or")])
			elif _lies(question) and not _s(question, "truth_fact").is_empty():
				problems.append("%s: its truth gives %s but has no conf; it is %s." % [what, _s(question, "truth_fact"), _and(CaseNotes.LEVELS, "or")])
		# Lies (plot P4 brief, 8.1): S36 and S37.
		var gives := _lie_fields(question)
		if _lies(question):
			if PlotLines.is_blank(_line(question, "truth")):
				problems.append("%s: the client lies, but has no truth to give; write what they say when they give way." % what)
			if not gives.has("gives_pressing") and not gives.has("gives_fact"):
				problems.append("%s: the client lies, but nothing gets the truth; set gives_pressing, or gives_fact for a fact that makes them give way." % what)
			if not _s(question, "reveals").is_empty():
				problems.append("%s: a lie teaches nothing; put the fact its truth gives in truth_fact." % what)
		elif gives.has("truth"):
			problems.append("%s: it has a truth but isn't a lie; set lie, or clear the truth." % what)
		elif not gives.is_empty():
			problems.append("%s: it has %s but isn't a lie; set lie, or clear %s." % [what, _and(gives),
				"it" if gives.size() == 1 else "them"])
	var recon := _o(slip, "recon")
	for i: int in _a(recon, "checks").size():
		var check: Variant = _a(recon, "checks")[i]
		_fact_ref(at, "recon check %d" % (i + 1), _s(check, "fact"), facts, problems)
		_skill(data, at, "recon check %d" % (i + 1), _s(check, "skill"), problems)
	for i: int in _a(slip, "observations").size():
		var observation: Variant = _a(slip, "observations")[i]
		_fact_ref(at, "observation %d" % (i + 1), _s(observation, "fact"), facts, problems)
		_skill(data, at, "observation %d" % (i + 1), _s(observation, "skill"), problems)
		if _s(observation, "mode") == "asked" and _s(observation, "topic").is_empty():
			problems.append("%s: observation %d is asked about, so it needs a topic." % [at, i + 1])
		for band: Variant in _a(observation, "bands"):
			if not _o(slip, "bands").has(band):
				problems.append("%s: observation %d waits for the %s band, which the slip doesn't have; it is one of %s." % [
					at, i + 1, band, ", ".join(PackedStringArray(_o(slip, "bands").keys()))])
		if PlotLines.is_blank(_line(observation, "line")):
			problems.append("%s: observation %d has no line." % [at, i + 1])
		if PlotLines.is_blank(_line(observation, "unnoticed")):
			problems.append("%s: the observation on %s has no unnoticed line; say what a party without %s would tell, without the clue." % [
				at, _s(observation, "fact"), _s(observation, "skill")])
	var debrief := _o(slip, "debrief")
	var endings := _o(debrief, "endings")
	_ending_problems(at, "the debrief", endings, PlotContent.NEEDED_ENDINGS, problems)
	if (_n(fell, "chance") > 0 or not _a(fell, "requires").is_empty()) and PlotLines.is_blank(_line(endings, "fell_through")):
		problems.append("%s: it can fall through (%s) but has no fell_through ending." % [at,
			"chance %d" % _n(fell, "chance") if _n(fell, "chance") > 0 else "when %s %s set" % [
				_and(_a(fell, "requires")), "is" if _a(fell, "requires").size() == 1 else "are"]])
	var harms := _a(debrief, "harms")
	if harms.size() < 2 or harms.size() > 3:
		problems.append("%s: the debrief has %d harms; it needs two or three ways this job hurts people." % [at, harms.size()])
	_harm_problems(at, "the debrief", harms, problems)
	var ignored := _o(debrief, "ignored")
	if PlotLines.is_blank(_line(ignored, "text")):
		problems.append("%s: the ignored line has no text; say what the player hears when nobody takes the job." % at)
	if _s(ignored, "where") == "hall" and _s(ignored, "who").strip_edges().is_empty():
		problems.append("%s: the ignored line is said in the hall and needs a who." % at)
	var disruption := _o(slip, "disruption")
	var has_condition := not (_a(disruption, "facts").is_empty() and _a(disruption, "tags").is_empty() and _s(disruption, "item").is_empty())
	var concern := _o(debrief, "concern")
	var next := _o(debrief, "next")
	var said: Array[String] = []
	for which: String in ["unfinished", "undone"]:
		if not PlotLines.is_blank(_line(concern, which)):
			said.append(which)
	if has_condition:
		for which: String in ["unfinished", "undone"]:
			if not said.has(which):
				problems.append("%s: the debrief's concern has no %s line, and the slip has a disruption condition; it needs both: unfinished for a job done with the cause left, undone for the cause dealt with." % [at, which])
	elif said.is_empty():
		problems.append("%s: the debrief has no concern; with no disruption condition it needs one: unfinished if nothing at this job can reach the cause, undone if every success undoes the villain's work." % at)
	elif said.size() == 2:
		problems.append("%s: the debrief has both concerns, and the slip has no disruption condition to choose between them; write unfinished or undone, not both." % at)
	for which: String in ["unfinished", "undone"]:
		if said.has(which) and PlotLines.is_blank(_line(next, which)):
			problems.append("%s: the debrief's next has no %s line to go with that concern; it says what the party thinks should happen now." % [at, which])
		elif not said.has(which) and not PlotLines.is_blank(_line(next, which)) and not (has_condition or said.is_empty()):
			problems.append("%s: the debrief's next has an %s line, and no %s concern to go with it; it would never be said." % [at, which, which])
	if PlotLines.is_blank(_line(next, "failure")):
		problems.append("%s: the debrief's next has no failure line; it says what the party thinks should happen now." % at)
	var bands := _o(slip, "bands")
	var band_names: Array[String] = PlotContent.BANDS.duplicate()
	band_names.append_array(PlotContent.OPTIONAL_BANDS)
	for band_name: String in band_names:
		if not bands.get(band_name) is Dictionary:
			continue
		if band_name == "ignored" and _s(bands[band_name], "aftermath").is_empty():
			problems.append("%s: the ignored band has no aftermath; it needs one." % at)
		_band_problems(data, at, "the %s band" % band_name, bands[band_name], plot, facts, problems)
	var cause := _o(slip, "cause")
	if not cause.is_empty():
		if not has_condition:
			problems.append("%s: the slip has a cause but no disruption condition; a cause stays open only after a job comes back hollow, which needs a condition." % at)
		_cause_problems(data, at, cause, plot, facts, flags_set, problems)
	return problems


## The endings a debrief needs, and its went_badly list (S21).
static func _ending_problems(at: String, what: String, endings: Dictionary, needed: Array[String],
		problems: Array[String]) -> void:
	for ending: String in needed:
		var value: Variant = endings.get(ending)
		if (value is Array and (value as Array).is_empty()) or (not value is Array and PlotLines.is_blank(_line(endings, ending))):
			problems.append("%s: %s has no %s ending; it needs %s." % [at, what, ending, _and(Array(needed))])
	var seen := {}
	for entry: Variant in _a(endings, "went_badly"):
		var temperament := _s(entry, "temperament")
		if int(seen.get(temperament, 0)) == 1:
			problems.append("%s: went_badly names %s twice; each temperament once." % [at, temperament])
		seen[temperament] = int(seen.get(temperament, 0)) + 1
		if PlotLines.is_blank(_line(entry, "text")):
			problems.append("%s: the went_badly ending for %s has no text." % [at, temperament])


static func _harm_problems(at: String, what: String, harms: Array, problems: Array[String]) -> void:
	for i: int in harms.size():
		for text: String in PlotLines.texts(harms[i]):
			var harm := text.strip_edges()
			if harm.is_empty():
				problems.append("%s: harm %d of %s is empty." % [at, i + 1, what])
				break
			elif harm.ends_with("."):
				problems.append("%s: harm %d of %s ends in a full stop; it is dropped into a sentence, so leave the stop off." % [
					at, i + 1, what])
				break


## A band's tracks, loot, agents and hall talk (S28).
## Whether a list of effects has a price, which waits for the market.
static func _prices(effects: Array) -> bool:
	return effects.any(func(effect: Variant) -> bool: return _s(effect, "kind") == PlotContent.EFFECT_PRICE)


## World effects (plot P10 brief, 7): what each kind needs, and what it
## names is in the game.
static func _effect_problems(data: GameData, at: String, effects: Array, problems: Array[String]) -> void:
	for i: int in effects.size():
		var effect: Variant = effects[i]
		var what := "%s, effect %d" % [at, i + 1]
		match _s(effect, "kind"):
			PlotContent.EFFECT_ROAD:
				if data.road_def(_s(effect, "road")).is_empty():
					problems.append("%s raises the road %s, which is not a road in data/roads/." % [what, _shown(_s(effect, "road"))])
				if _n(effect, "danger") == 0:
					problems.append("%s: a road effect needs a danger, in ranks up or down." % what)
			PlotContent.EFFECT_PRICE:
				if _s(effect, "item").is_empty() and _s(effect, "item_kind").is_empty():
					problems.append("%s: a price effect needs an item or an item_kind." % what)
				if _n(effect, "percent") == 0:
					problems.append("%s: a price effect needs a percent." % what)
			PlotContent.EFFECT_MIX:
				if _s(effect, "tag").is_empty() and _s(effect, "place").is_empty():
					problems.append("%s: a mix effect needs a tag or a place." % what)
				if _n(effect, "weight") == 0:
					problems.append("%s: a mix effect needs a weight." % what)
			PlotContent.EFFECT_POSTING:
				if data.quest_def(_s(effect, "quest")).is_empty():
					problems.append("%s posts the quest %s, which is not a quest in data/quests/." % [what, _shown(_s(effect, "quest"))])
			PlotContent.EFFECT_NOTICE:
				if PlotLines.is_blank((effect as Dictionary).get("text", "") if effect is Dictionary else ""):
					problems.append("%s: a notice effect needs a text." % what)


## A band's standing (EFF-4): a group the town has, moved 1 to 5 either way.
static func _standing_problems(data: GameData, at: String, standings: Array, problems: Array[String]) -> void:
	for i: int in standings.size():
		var standing: Variant = standings[i]
		var what := "%s, standing %d" % [at, i + 1]
		var group := _s(standing, "group")
		var known := group == PlotContent.STANDING_TOWN or not data.place_def(group).is_empty() or \
			data.townsfolk.any(func(person: Dictionary) -> bool: return str(person.get("id", "")) == group)
		if not known:
			problems.append("%s names the group %s; a group is town, a place or a townsperson." % [what, _shown(group)])
		var by := _n(standing, "by")
		if by == 0 or absi(by) > PlotContent.STANDING_MOST:
			problems.append("%s: by should be from 1 to %d, up or down." % [what, PlotContent.STANDING_MOST])


static func _band_problems(data: GameData, at: String, label: String, band: Dictionary, plot: Dictionary,
		facts: Dictionary, problems: Array[String]) -> void:
	_effect_problems(data, "%s, %s" % [at, label], _a(band, "effects"), problems)
	_standing_problems(data, "%s, %s" % [at, label], _a(band, "standing"), problems)
	for track_id: Variant in _o(band, "tracks"):
		if PlotContent.track(plot, str(track_id)).is_empty():
			problems.append("%s: %s changes the track %s, which is not a track of this plot." % [at, label, track_id])
	for loot: Variant in _a(band, "loot"):
		if not _s(loot, "fact").is_empty():
			_fact_ref("%s, %s" % [at, label], "loot %s" % _s(loot, "id"), _s(loot, "fact"), facts, problems)
	var villain_id := _s(PlotContent.villain(data), "id")
	var statuses := _o(band, "agent_status")
	for agent: Variant in statuses:
		var status: Variant = statuses[agent]
		if str(agent) == villain_id:
			problems.append("%s: %s sets the status of the villain, %s; agent_status is for this plot's agents, and the villain is never caught (VIS-7)." % [
				at, label, agent])
		elif not _a(plot, "agents").has(agent):
			problems.append("%s: %s sets the status of %s, who is not one of this plot's agents." % [at, label, agent])
		if not status is String or not PlotContent.AGENT_STATUSES.has(status):
			problems.append("%s: %s sets %s to %s; it is %s." % [at, label, agent, status if status is String else _shown(status),
				_and(Array(PlotContent.AGENT_STATUSES), "or")])
	for i: int in _a(band, "hall_talk").size():
		var talk: Variant = _a(band, "hall_talk")[i]
		if _s(talk, "who").strip_edges().is_empty():
			problems.append("%s: %s's hall talk %d has no who." % [at, label, i + 1])
		if PlotLines.is_blank(_line(talk, "text")):
			problems.append("%s: %s's hall talk %d has no line." % [at, label, i + 1])


## A cause is whole (S32; CAU-1).
static func _cause_problems(data: GameData, at: String, cause: Dictionary, plot: Dictionary, facts: Dictionary,
		flags_set: Dictionary, problems: Array[String]) -> void:
	var place := _s(cause, "place")
	if place.is_empty():
		problems.append("%s: the cause has no place." % at)
	elif data.place_def(place).is_empty():
		problems.append("%s: the cause is at %s, which is not a place in data/places/." % [at, place])
	var region_place := _s(cause, "region_place")
	if not region_place.is_empty() and not PlotContent.region_places().has(region_place):
		problems.append("%s: the cause's region_place %s is not a place on the region map." % [at, region_place])
	var road := _s(cause, "road")
	if not road.is_empty() and data.road_def(road).is_empty():
		problems.append("%s: the cause's road %s is not in data/roads/." % [at, road])
	_tags(data, at, "the cause", _a(cause, "tags"), problems)
	_tags(data, at, "the cause's condition", _a(_o(cause, "condition"), "tags"), problems)
	for fact: Variant in _a(_o(cause, "condition"), "facts"):
		_fact_ref(at, "the cause's condition", str(fact), facts, problems)
	for fact: Variant in _a(cause, "facts"):
		_fact_ref(at, "the cause", str(fact), facts, problems)
	_flags_read(at, "the cause closes on", _a(cause, "closes_on"), flags_set, problems)
	var endings := _o(cause, "endings")
	for ending: String in ["done", "driven_off", "went_badly"]:
		var value: Variant = endings.get(ending)
		if (value is Array and (value as Array).is_empty()) or (not value is Array and PlotLines.is_blank(_line(endings, ending))):
			problems.append("%s: the cause has no %s ending." % [at, ending])
	_ending_problems(at, "the cause", {"went_badly": _a(endings, "went_badly")}, [] as Array[String], problems)
	var harms := _a(cause, "harms")
	if harms.is_empty():
		problems.append("%s: the cause has no harms; it needs at least one way dealing with it hurts people." % at)
	_harm_problems(at, "the cause", harms, problems)
	for which: String in ["done", "failure"]:
		if PlotLines.is_blank(_line(_o(cause, "next"), which)):
			problems.append("%s: the cause's next has no %s line." % [at, which])
	for band_name: String in PlotContent.CAUSE_BANDS:
		if _o(cause, "bands").get(band_name) is Dictionary:
			_band_problems(data, at, "the cause's %s band" % band_name, _o(cause, "bands")[band_name], plot, facts, problems)


static func _visit_problems(data: GameData, where: String, beat_id: String, plot: Dictionary, visit: Dictionary,
		facts: Dictionary) -> Array[String]:
	var problems: Array[String] = []
	var at := "%s, beat %s" % [where, beat_id]
	var villain_id := _s(PlotContent.villain(data), "id")
	var visitor := _s(visit, "visitor")
	if visitor != villain_id and not _a(plot, "agents").has(visitor):
		problems.append("%s: the visitor %s is not the villain or one of this plot's agents." % [at, visitor])
	_flags_read(where, "beat %s's visit waits for" % beat_id, _a(_o(visit, "when"), "flags"), _flags_set(data), problems)
	if _a(visit, "scene").is_empty():
		problems.append("%s: the visit's scene has no lines." % at)
	problems.append_array(_scene_problems(at, _a(visit, "scene"), facts))
	var chase := _o(_o(visit, "exit"), "chase")
	for test: Variant in _a(chase, "tests"):
		_skill(data, at, "the chase", _s(test, "skill"), problems)
	var results := _a(chase, "results")
	if results.is_empty():
		problems.append("%s: the visit's chase has no results; a chase needs at least one." % at)
	for i: int in results.size():
		var result: Variant = results[i]
		if i > 0 and _n(result, "min_margin") > _n(results[i - 1], "min_margin"):
			problems.append("%s: the chase results must go best first, by min_margin from highest to lowest." % at)
		if not _s(result, "fact").is_empty():
			_fact_ref(at, "chase result %d" % (i + 1), _s(result, "fact"), facts, problems)
		for track_id: Variant in _o(result, "tracks"):
			if PlotContent.track(plot, str(track_id)).is_empty():
				problems.append("%s: chase result %d changes the track %s, which is not a track of this plot." % [at, i + 1, track_id])
		if not _s(result, "agent_status").is_empty() and visitor == villain_id:
			problems.append("%s: chase result %d sets an agent's status, but the visitor is the villain, who is never caught at a visit (VIS-7)." % [
				at, i + 1])
	return problems


## A scene's lines: each next names a line, and a run of lines without
## choices never goes round in a loop (R11, S10).
static func _scene_problems(at: String, lines: Array, facts: Dictionary) -> Array[String]:
	var problems: Array[String] = []
	_unique(at, "scene line", lines, problems)
	var by_id := {}
	for line: Variant in lines:
		by_id[_s(line, "id")] = line
	for line: Variant in lines:
		var next := _s(line, "next")
		if not next.is_empty() and not by_id.has(next):
			problems.append("%s: scene line %s goes on to %s, which is not a line of the scene." % [at, _s(line, "id"), next])
		for i: int in _a(line, "choices").size():
			var choice: Variant = _a(line, "choices")[i]
			var choice_next := _s(choice, "next")
			if not choice_next.is_empty() and not by_id.has(choice_next):
				problems.append("%s: scene line %s's choice %d goes on to %s, which is not a line of the scene." % [at, _s(line, "id"),
					i + 1, choice_next])
			if not _s(choice, "reveals").is_empty():
				_fact_ref(at, "scene line %s's choice %d" % [_s(line, "id"), i + 1], _s(choice, "reveals"), facts, problems)
	for line: Variant in lines:
		var seen := {}
		var on: Variant = line
		while on is Dictionary and _a(on, "choices").is_empty() and not _s(on, "next").is_empty() and not seen.has(_s(on, "id")):
			seen[_s(on, "id")] = true
			on = by_id.get(_s(on, "next"))
		if on is Dictionary and _a(on, "choices").is_empty() and seen.has(_s(on, "id")):
			problems.append("%s: the scene lines from %s go round in a loop with no choice to leave it." % [at, _s(line, "id")])
			break
	return problems


static func _ripple_problems(data: GameData, where: String, plot: Dictionary, ripple: Dictionary, facts: Dictionary,
		flags_set: Dictionary) -> Array[String]:
	var problems: Array[String] = []
	var at := "%s, ripple %s" % [where, _s(ripple, "id")]
	var route := _s(ripple, "route")
	if not route.is_empty() and PlotContent.track_of_route(plot, route).is_empty():
		problems.append("%s: route %s is not a route of this plot." % [at, route])
	if not _s(ripple, "fact").is_empty():
		_fact_ref(at, "the ripple", _s(ripple, "fact"), facts, problems)
	var progress := _a(ripple, "progress")
	if progress.size() == 2 and _num(progress[1]) > 100:
		problems.append("%s: progress runs past 100." % at)
	_flags_read(where, "ripple %s requires" % _s(ripple, "id"), _a(ripple, "requires"), flags_set, problems)
	_flags_read(where, "ripple %s excludes" % _s(ripple, "id"), _a(ripple, "excludes"), flags_set, problems)
	for track_id: Variant in _o(ripple, "track_nudge"):
		if PlotContent.track(plot, str(track_id)).is_empty():
			problems.append("%s: track_nudge changes the track %s, which is not a track of this plot." % [at, track_id])
	var attach := _o(ripple, "attach")
	_tags(data, at, "attach", _a(attach, "tags"), problems)
	if not _s(attach, "place").is_empty() and data.place_def(_s(attach, "place")).is_empty():
		problems.append("%s: attach names the place %s, which is not in data/places/." % [at, _s(attach, "place")])
	if not _s(attach, "road").is_empty() and data.road_def(_s(attach, "road")).is_empty():
		problems.append("%s: attach names the road %s, which is not in data/roads/." % [at, _s(attach, "road")])
	if not _s(attach, "client").is_empty() and data.townsperson_def(_s(attach, "client")).is_empty():
		problems.append("%s: attach names the client %s, who is not in data/townsfolk/." % [at, _s(attach, "client")])
	for surface: Variant in _o(ripple, "surfaces"):
		var needs: String = PlotContent.SURFACES.get(str(surface), "")
		if not needs.is_empty() and needs != _s(attach, "to"):
			problems.append("%s: the %s surface needs attach.to %s; it attaches to %s." % [at, surface, needs, _s(attach, "to")])
		problems.append_array(_surface_problems(at, str(surface), _o(_o(ripple, "surfaces"), str(surface))))
	return problems


## Each clarity of a ripple's surface in the surface's own shape (S38;
## plot P5 brief, 6.3): words only where the shape takes words, and an
## object with the fields it needs and none it doesn't take. An empty or
## missing clarity is the shape check's to report.
static func _surface_problems(at: String, surface: String, clarities: Dictionary) -> Array[String]:
	var problems: Array[String] = []
	var shape: Dictionary = PlotContent.SURFACE_SHAPES.get(surface, {})
	if shape.is_empty():
		return problems
	var where := "%s, the %s surface" % [at, surface]
	for clarity: String in PlotContent.CLARITIES:
		var content: Variant = clarities.get(clarity)
		if content is String and not (content as String).strip_edges().is_empty() and str(shape["words"]).is_empty():
			problems.append("%s: %s should be an object with %s." % [where, clarity, _and(shape["needs"])])
		elif content is Dictionary and not (content as Dictionary).is_empty():
			for field: Variant in shape["needs"]:
				var value: Variant = content.get(field)
				if not value is String or (value as String).strip_edges().is_empty():
					problems.append("%s: %s has no %s." % [where, clarity, field])
			for field: Variant in content:
				if not (shape["takes"] as Array).has(field):
					problems.append("%s: %s has %s, which the %s surface doesn't take; it takes %s." % [where, clarity,
						field, surface, _and(shape["takes"])])
			if content.has("value") and (not (content["value"] is int or content["value"] is float) or _num(content["value"]) < 0):
				problems.append("%s: %s's value should be a number of copper, 0 or more." % [where, clarity])
	return problems


static func _finale_problems(data: GameData, where: String, plot: Dictionary, finale: Dictionary, facts: Dictionary,
		flags_set: Dictionary) -> Array[String]:
	var problems: Array[String] = []
	var at := where + ", finale"
	var parts := _a(finale, "parts")
	var waves := {}
	for wave: Variant in _a(finale, "waves"):
		waves[_s(wave, "id")] = true
	if parts.is_empty():
		problems.append("%s has no parts; a finale needs at least one." % at)
	if waves.is_empty():
		problems.append("%s has no waves; a finale needs at least one." % at)
	_unique(at, "part", parts, problems)
	_unique(at, "wave", _a(finale, "waves"), problems)
	_unique(at, "result", _a(finale, "results"), problems)
	var town := _s(data.home_place(), "id")
	var places := {}
	for part: Variant in parts:
		var part_at := "%s, part %s" % [at, _s(part, "id")]
		var track_id := _s(part, "track")
		if not track_id.is_empty() and PlotContent.track(plot, track_id).is_empty():
			problems.append("%s: the track %s is not a track of this plot." % [part_at, track_id])
		if not _s(part, "wave").is_empty() and not waves.has(_s(part, "wave")):
			problems.append("%s: the wave %s is not one of the finale's waves." % [part_at, _s(part, "wave")])
		var place := _s(part, "place")
		if not place.is_empty():
			places[place] = true
			if data.place_def(place).is_empty():
				problems.append("%s: the place %s is not in data/places/." % [part_at, place])
			elif not Places.lies_in(data, place, town) or str(data.place_def(place).get("kind", "")) == "wild":
				problems.append("%s: the place %s is not in the town; finale parts strike places in town." % [part_at, place])
		_tags(data, part_at, "its tags", _a(part, "tags"), problems)
		for hazard: Variant in _a(part, "hazards"):
			_tags(data, part_at, "a hazard", [_s(hazard, "tag")], problems)
			if not _s(hazard, "revealed_by").is_empty():
				_fact_ref(part_at, "the hazard %s" % _s(hazard, "tag"), _s(hazard, "revealed_by"), facts, problems)
		for fact: Variant in _a(part, "revealed_by"):
			_fact_ref(part_at, "revealed_by", str(fact), facts, problems)
		_flags_read(where, "finale part %s is removed by" % _s(part, "id"), _a(part, "removed_by"), flags_set, problems)
		_flags_read(where, "finale part %s is weakened by" % _s(part, "id"), _a(part, "weakened_by"), flags_set, problems)
		_flags_read(where, "finale part %s is made worse by" % _s(part, "id"), _a(part, "worse_by"), flags_set, problems)
		var track := PlotContent.track(plot, track_id)
		var its_routes := {}
		for route: Variant in _a(track, "routes"):
			its_routes[_s(route, "id")] = true
		for route: Variant in _o(part, "by_route"):
			if not its_routes.has(str(route)):
				problems.append("%s: by_route names %s, which is not a route of its track, %s." % [part_at, route, track_id])
			var shape := _o(_o(part, "by_route"), str(route))
			_tags(data, part_at, "by_route %s" % route, _a(shape, "add_tags") + _a(shape, "remove_tags"), problems)
		var results := _o(part, "results")
		for result: String in ["won", "costly", "lost", "disaster"]:
			if PlotLines.is_blank(_line(results, result)):
				problems.append("%s has no text for the result %s." % [part_at, result])
	_unique(at, "helper", _a(finale, "helpers"), problems)
	var part_ids := {}
	for part: Variant in parts:
		part_ids[_s(part, "id")] = true
	for helper: Variant in _a(finale, "helpers"):
		var helper_at := "%s, helper %s" % [at, _s(helper, "id")]
		for part: Variant in _a(helper, "suits"):
			if not part_ids.has(str(part)):
				problems.append("%s: suits %s, which is not a part of this finale." % [helper_at, part])
		_flags_read(where, "finale helper %s requires" % _s(helper, "id"), _a(helper, "requires"), flags_set, problems)
		_flags_read(where, "finale helper %s is worse without" % _s(helper, "id"), _a(helper, "worse_without"), flags_set,
			problems)
	var results := _a(finale, "results")
	if results.is_empty():
		problems.append("%s has no results; a finale needs at least one." % at)
	for result: Variant in results:
		if PlotLines.is_blank(_line(result, "text")):
			problems.append("%s, result %s has no text." % [at, _s(result, "id")])
		if (result as Dictionary).has("agent_status"):
			_band_problems(data, at, "result %s" % _s(result, "id"), {"agent_status": _o(result, "agent_status")}, plot,
				facts, problems)
		if (result as Dictionary).has("ending") and _s(plot, "id") != PlotContent.hunt_plot(data):
			problems.append("%s, result %s: an ending is for the hunt's results, and this plot is not the hunt." % [at,
				_s(result, "id")])
	if not results.is_empty() and _n(results.back(), "max_places_lost") < places.size():
		problems.append("%s: the last result, %s, allows %d %s lost, but the finale can take %d; the last result must cover them all." % [
			at, _s(results.back(), "id"), _n(results.back(), "max_places_lost"),
			"place" if _n(results.back(), "max_places_lost") == 1 else "places", places.size()])
	return problems


## The plots' chain: one first plot, no loops, the hunt following nothing,
## and modifiers naming results of the plot they follow (S15, S16, R10).
static func _chain_problems(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	var hunt := _s(_o(PlotContent.villain(data), "hunt"), "plot")
	var firsts: Array[String] = []
	for plot: Dictionary in data.plots:
		var id := _s(plot, "id")
		var start := _o(plot, "start")
		var after := _s(start, "after")
		if after.is_empty():
			if id != hunt:
				firsts.append(id)
		elif id == hunt:
			problems.append("Plot %s is the hunt, so it follows no plot; leave start.after empty." % id)
		elif after == id:
			problems.append("Plot %s follows itself." % id)
		elif PlotContent.plot(data, after).is_empty():
			problems.append("Plot %s: start.after names %s, which is not a plot." % [id, after])
		var results := {}
		for result: Variant in _a(_o(PlotContent.plot(data, after), "finale"), "results"):
			results[_s(result, "id")] = true
		for i: int in _a(start, "modifiers").size():
			var modifier: Variant = _a(start, "modifiers")[i]
			var result := _s(modifier, "result")
			if result.is_empty() and _a(modifier, "flags").is_empty() and _n(modifier, "awareness_at_least") == 0:
				problems.append("Plot %s: a start modifier has no result, flags or awareness to wait for; put its days in gap_days." % id)
			if not result.is_empty() and not results.has(result):
				problems.append("Plot %s: a start modifier names the result %s, which is not a result of %s's finale." % [id, result,
					after if not after.is_empty() else "the plot before"])
			_flags_read("Plot %s" % id, "a start modifier waits for", _a(modifier, "flags"), _flags_set(data), problems)
	if not data.plots.is_empty() and firsts.is_empty():
		problems.append("No plot starts the game: one plot needs no start.after.")
	elif firsts.size() > 1:
		problems.append("Plots %s %s start the game (no start.after); only one may." % [_and(firsts),
			"both" if firsts.size() == 2 else "all"])
	elif firsts.size() == 1 and not _a(_o(PlotContent.plot(data, firsts[0]), "start"), "requires").is_empty():
		problems.append("Plot %s starts the game, so nothing can have set the flags it requires; leave start.requires empty." % firsts[0])
	# Loops: follow each plot's start.after back; a plot met twice is a loop.
	var reported := {}
	for plot: Dictionary in data.plots:
		var seen: Array[String] = []
		var at := _s(plot, "id")
		while not at.is_empty() and not seen.has(at):
			seen.append(at)
			at = _s(_o(PlotContent.plot(data, at), "start"), "after")
		if not at.is_empty() and seen.has(at) and seen.size() > 1 and seen[0] == at:
			var loop := seen.duplicate()
			loop.sort()
			if not reported.has(str(loop)):
				reported[str(loop)] = true
				problems.append("Plots %s follow each other round a loop." % _and(loop))
	return problems


## Each key fact needs at least two ways to be found (S6; PB36).
static func _key_fact_problems(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	var ways := _ways(data)
	var lists: Array = [["Villain %s" % _s(PlotContent.villain(data), "id"), _a(PlotContent.villain(data), "facts")]]
	for agent: Variant in _a(PlotContent.villain(data), "agents"):
		lists.append(["Villain %s" % _s(PlotContent.villain(data), "id"), _a(agent, "facts")])
	for plot: Dictionary in data.plots:
		for pair: Array in _fact_lists(plot):
			lists.append(["Plot %s" % _s(plot, "id"), pair[1]])
	for pair: Array in lists:
		for fact: Variant in pair[1]:
			if _s(fact, "kind") != "key":
				continue
			var found: Array = ways.get(_s(fact, "id"), [])
			if found.size() < 2:
				problems.append("%s: the key fact %s can be found %s; a key fact needs at least two." % [pair[0], _s(fact, "id"),
					"no way" if found.is_empty() else "only one way (%s)" % found[0]])
	return problems


## fact id -> the distinct ways it can be found, each a label.
static func _ways(data: GameData) -> Dictionary:
	var out := {}
	var add := func(fact: String, way: String) -> void:
		if fact.is_empty():
			return
		var list: Array = out.get(fact, [])
		if not list.has(way):
			list.append(way)
		out[fact] = list
	for plot: Dictionary in data.plots:
		for beat: Variant in _a(plot, "beats"):
			var beat_at := "beat %s" % _s(beat, "id")
			for slip: Variant in _a(beat, "slips"):
				var at := "%s, slip %s" % [beat_at, _s(slip, "id")]
				for question: Variant in _a(_o(slip, "interview"), "questions"):
					for field: String in ["reveals", "truth_fact"]:
						add.call(_s(question, field), at + ", the interview")
				for check: Variant in _a(_o(slip, "recon"), "checks"):
					add.call(_s(check, "fact"), at + ", recon")
				for observation: Variant in _a(slip, "observations"):
					add.call(_s(observation, "fact"), at + ", an observation")
				for band: Variant in _o(slip, "bands").values():
					for loot: Variant in _a(band, "loot"):
						add.call(_s(loot, "fact"), at + ", loot")
				var cause := _o(slip, "cause")
				for fact: Variant in _a(cause, "facts"):
					add.call(str(fact), at + ", its cause")
				for band: Variant in _o(cause, "bands").values():
					for loot: Variant in _a(band, "loot"):
						add.call(_s(loot, "fact"), at + ", its cause's loot")
			var visit := _o(beat, "visit")
			for line: Variant in _a(visit, "scene"):
				for choice: Variant in _a(line, "choices"):
					add.call(_s(choice, "reveals"), beat_at + ", the visit")
			for result: Variant in _a(_o(_o(visit, "exit"), "chase"), "results"):
				add.call(_s(result, "fact"), beat_at + ", the chase")
		for ripple: Variant in _a(plot, "ripples"):
			add.call(_s(ripple, "fact"), "ripple %s" % _s(ripple, "id"))
	for agent: Variant in _a(PlotContent.villain(data), "agents"):
		for fact: Variant in _a(_o(agent, "if_caught"), "facts"):
			add.call(str(fact), "agent %s, if caught" % _s(agent, "id"))
		for line: Variant in _a(_o(agent, "if_caught"), "scene"):
			for choice: Variant in _a(line, "choices"):
				add.call(_s(choice, "reveals"), "agent %s, if caught" % _s(agent, "id"))
	return out


# ---------------------------------------------------------------------------
# Names (NAM-2)


## Problems with the villain's and agents' names: a full name, short name or
## id that is someone's in the game already, or each other's.
static func name_problems(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	var people := _people(data)
	for villain: Dictionary in data.villains:
		var where := "Villain %s" % _s(villain, "id")
		var ours := {}
		var schemers: Array = [villain]
		schemers.append_array(_a(villain, "agents"))
		for schemer: Variant in schemers:
			var who := where if schemer == villain else "%s: the agent %s" % [where, _s(schemer, "id")]
			for pair: Array in [["name", "is named"], ["short_name", "is called"]]:
				var name := _s(schemer, pair[0]).to_lower()
				if name.is_empty():
					continue
				if people.has(name):
					problems.append("%s %s \"%s\", which is the name of %s; a villain or agent needs a name of their own." % [
						who, pair[1], _s(schemer, pair[0]), people[name]])
				elif ours.has(name) and ours[name] != _s(schemer, "id"):
					problems.append("%s %s \"%s\", as %s is; the villain and each agent need names of their own." % [
						who, pair[1], _s(schemer, pair[0]), ours[name]])
				ours[name] = _s(schemer, "id")
			var id := _s(schemer, "id")
			if people.has("id:" + id):
				problems.append("%s has the id %s, which is the id of %s; give them an id of their own." % [who, id, people["id:" + id]])
	return problems


## Lower-cased names ("id:" + id for ids) -> who has them.
static func _people(data: GameData) -> Dictionary:
	var out := {}
	var cast := {}
	for pair: Variant in data.record_files.get("cast", []):
		cast[str(pair[1])] = str(pair[0])
	for adventurer: Dictionary in data.adventurers:
		var id := _s(adventurer, "id")
		var who := "an adventurer (data/cast/%s.json)" % cast[id] if cast.has(id) else "an adventurer (data/adventurers.json)"
		_note_person(out, adventurer, who)
	var staff: Array = data.staff_defs.duplicate()
	staff.append_array(data.onboarding.get("staff", []))
	for record: Variant in staff:
		_note_person(out, record, "a member of staff (data/staff/%s.json)" % _s(record, "id"))
	for record: Dictionary in data.townsfolk:
		_note_person(out, record, "a townsperson (data/townsfolk/%s.json)" % _s(record, "id"))
	for desk: Variant in _a(data.desks, "desks"):
		_note_person(out, desk, "another desk's clerk (data/desks.json)")
	return out


static func _note_person(out: Dictionary, record: Variant, who: String) -> void:
	for field: String in ["name", "short_name"]:
		var name := _s(record, field).to_lower()
		if not name.is_empty() and not out.has(name):
			out[name] = who
	if not _s(record, "id").is_empty() and not out.has("id:" + _s(record, "id")):
		out["id:" + _s(record, "id")] = who


## Family names (the last word of a name) people in the game have, and the
## names the town is filled with: lower-cased -> where.
static func _family_names(data: GameData) -> Dictionary:
	var out := {}
	var people := _people(data)
	for name: String in people:
		if not name.begins_with("id:") and name.split(" ").size() > 1:
			var family := name.split(" ")[-1]
			if not out.has(family):
				out[family] = "that of " + people[name]
	for family: Variant in _a(data.desks, "family_names"):
		if not out.has(str(family).to_lower()):
			out[str(family).to_lower()] = "one of the desks' family names (data/desks.json)"
	var peoples := _o(data.town_names, "peoples")
	for people_name: Variant in peoples:
		for family: Variant in _a(peoples[people_name], "family"):
			if not out.has(str(family).to_lower()):
				out[str(family).to_lower()] = "one of the town's family names (data/town/names.json)"
	return out


# ---------------------------------------------------------------------------
# Warnings (LOD-3, drafts)


## What is not wrong but waits for a system not built yet, or for David.
static func warnings(data: GameData) -> Array[String]:
	var out: Array[String] = []
	var families := _family_names(data)
	for villain: Dictionary in data.villains:
		var schemers: Array = [villain]
		schemers.append_array(_a(villain, "agents"))
		for schemer: Variant in schemers:
			var words := _s(schemer, "name").split(" ")
			if words.size() < 2:
				continue
			var family := words[-1].to_lower()
			if families.has(family):
				out.append("Villain %s: %s family name, %s, is also %s; fine if they are kin, confusing if not." % [
					_s(villain, "id"), "the villain's" if schemer == villain else "the agent %s's" % _s(schemer, "id"), words[-1],
					families[family]])
		if bool(villain.get("draft", false)):
			out.append("Draft: villain %s." % _s(villain, "id"))
		for agent: Variant in _a(villain, "agents"):
			if _a(agent, "reactions").any(func(reaction: Variant) -> bool: return _prices(_a(reaction, "effects"))):
				out.append("Waiting: villain %s, agent %s has price effects, which wait for a hook in the market." % [
					_s(villain, "id"), _s(agent, "id")])
	for plot: Dictionary in data.plots:
		out.append_array(_plot_warnings(plot))
	return out


static func _plot_warnings(plot: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var id := _s(plot, "id")
	var effects := false
	var silent: Array[String] = []
	var unsaid: Array[String] = []
	for beat: Variant in _a(plot, "beats"):
		for slip: Variant in _a(beat, "slips"):
			# PB82: a lie that gives way when pressed never says its pressing line.
			for question: Variant in _a(_o(slip, "interview"), "questions"):
				if _lies(question) and bool((question as Dictionary).get("gives_pressing", false)) \
						and not PlotLines.is_blank(_line(question, "pressing")):
					unsaid.append("Plot %s, beat %s, slip %s, question %s: the pressing line is never said; pressed, the client gives the truth." % [
						id, _s(beat, "id"), _s(slip, "id"), _s(question, "id")])
			if not _a(slip, "observations").any(func(observation: Variant) -> bool: return _s(observation, "mode") == "asked"):
				silent.append("Plot %s, beat %s, slip %s: the party has nothing to answer when asked." % [id, _s(beat, "id"),
					_s(slip, "id")])
			for band: Variant in _o(slip, "bands").values():
				effects = effects or _prices(_a(band, "effects"))
	for stage: Variant in _a(plot, "stages"):
		effects = effects or _prices(_a(stage, "effects"))
	out.append_array(silent)
	out.append_array(unsaid)
	var ripples := _a(plot, "ripples").size()
	if ripples > 0 and not _a(plot, "stages").any(func(stage: Variant) -> bool: return _n(stage, "ripple_cap") > 0):
		out.append("Plot %s has %s, but no stage places any: every ripple_cap is 0." % [id,
			"1 ripple" if ripples == 1 else "%d ripples" % ripples])
	out.append_array(_clock_warnings(plot))
	if effects:
		out.append("Waiting: plot %s has price effects, which wait for a hook in the market." % id)
	for track: Variant in _a(plot, "tracks"):
		var routes := _a(track, "routes")
		var last: Variant = routes.back() if not routes.is_empty() else null
		if last is Dictionary and bool(last.get("fallback", false)) and _n(last, "growth") == 0:
			out.append("Plot %s, track %s: the fallback route has no growth, so once its beats have run the plot may never reach its finale." % [
				id, _s(track, "id")])
	var files: Array = [plot, plot.get("facts_file", {}), plot.get("finale", {})]
	files.append_array(_a(plot, "beats"))
	files.append_array(_a(plot, "ripples"))
	var drafts := files.filter(func(file: Variant) -> bool: return file is Dictionary and bool(file.get("draft", false))).size()
	if drafts > 0:
		out.append("Draft: plot %s (%d of its %d files)." % [id, drafts, files.size()])
	return out


## A clock track (DES-4a; PB67): a track whose only route is its fallback.
## It fills on the plot's night whatever is done, so nothing should change it.
static func _clock_warnings(plot: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var id := _s(plot, "id")
	for track: Variant in _a(plot, "tracks"):
		var routes := _a(track, "routes")
		if routes.size() != 1 or not routes[0] is Dictionary or not bool(routes[0].get("fallback", false)):
			continue
		var track_id := _s(track, "id")
		var by: Array[String] = []
		for beat: Variant in _a(plot, "beats"):
			for slip: Variant in _a(beat, "slips"):
				var bands := _o(slip, "bands")
				for band: Variant in bands:
					if _o(bands[band], "tracks").has(track_id):
						by.append("the %s band of slip %s" % [band, _s(slip, "id")])
				var cause_bands := _o(_o(slip, "cause"), "bands")
				for band: Variant in cause_bands:
					if _o(cause_bands[band], "tracks").has(track_id):
						by.append("the cause's %s band of slip %s" % [band, _s(slip, "id")])
			for result: Variant in _a(_o(_o(_o(beat, "visit"), "exit"), "chase"), "results"):
				if _o(result, "tracks").has(track_id):
					by.append("the chase of beat %s" % _s(beat, "id"))
		for ripple: Variant in _a(plot, "ripples"):
			if _o(ripple, "track_nudge").has(track_id):
				by.append("ripple %s" % _s(ripple, "id"))
		for what: String in by:
			out.append("Plot %s, track %s is a clock (its only route is its fallback), and %s changes it; a clock fills on the plot's night whatever is done." % [
				id, track_id, what])
	return out


# ---------------------------------------------------------------------------
# Shapes


## Checks a record against its shape in PlotContent.SHAPES.
static func _shape(where: String, record: Variant, shape: String, data: GameData, problems: Array[String],
		extras: Array[String] = PlotContent.RECORD_EXTRAS) -> void:
	var fields: Dictionary = PlotContent.SHAPES[shape]
	var optional: Dictionary = PlotContent.OPTIONAL.get(shape, {})
	if not record is Dictionary:
		problems.append("%s is not an object." % where)
		return
	for field: String in fields:
		if not (record as Dictionary).has(field):
			problems.append("%s needs %s, %s." % [where, field, _describe(fields[field])])
		else:
			_value(where, field, record[field], fields[field], data, problems)
	for field: String in optional:
		if (record as Dictionary).has(field):
			_value(where, field, record[field], optional[field], data, problems)
	var retired: Dictionary = PlotContent.RETIRED.get(shape, {})
	for field: Variant in record:
		if retired.has(field):
			problems.append("%s: %s" % [where, retired[field]])
		elif not fields.has(field) and not optional.has(field) and not extras.has(str(field)):
			var known: Array = fields.keys() + optional.keys()
			known.append_array(extras.filter(func(extra: String) -> bool: return not PlotContent.LOADED_KEYS.has(extra)))
			problems.append("%s has an unknown field, %s; the fields are %s." % [where, field, ", ".join(PackedStringArray(known))])
	if (record as Dictionary).has("draft") and not record["draft"] is bool:
		problems.append("%s: draft should be true or false." % where)
	if (record as Dictionary).has("writer") and not record["writer"] is Dictionary:
		problems.append("%s: writer should be an object of the workbench's notes." % where)


static func _value(where: String, field: String, value: Variant, spec: String, data: GameData,
		problems: Array[String]) -> void:
	if spec.begins_with("shape:"):
		if value is Dictionary:
			_shape("%s, %s" % [where, field.replace("_", " ")], value, spec.trim_prefix("shape:"), data, problems)
		else:
			problems.append("%s: %s should be %s." % [where, field, _describe(spec)])
		return
	if spec.begins_with("list:"):
		if not value is Array:
			problems.append("%s: %s should be %s." % [where, field, _describe(spec)])
			return
		var shape := spec.trim_prefix("list:")
		for i: int in (value as Array).size():
			var item: Variant = value[i]
			var id := _s(item, "id")
			_shape("%s, %s %s" % [where, PlotContent.LABELS.get(shape, shape), id if not id.is_empty() else str(i + 1)],
				item, shape, data, problems)
		return
	if spec.begins_with("map:"):
		if not value is Dictionary:
			problems.append("%s: %s should be %s." % [where, field, _describe(spec)])
			return
		for key: Variant in value:
			_shape("%s, %s %s" % [where, field.replace("_", " "), key], value[key], spec.trim_prefix("map:"), data, problems)
		return
	if spec.begins_with("enum:"):
		var options := spec.trim_prefix("enum:").split("|")
		if not value is String or not options.has(value):
			problems.append("%s: %s is %s; it is %s." % [where, field, _shown(value), _options(options)])
		return
	match spec:
		"id":
			if not value is String or not _is_id(value):
				problems.append("%s: %s %s must be lower case letters, digits and underscores." % [where, field, _shown(value)])
		"ref":
			if not value is String or (not (value as String).is_empty() and not _is_id(value)):
				problems.append("%s: %s %s must be an id (lower case letters, digits and underscores), or \"\" for none." % [where, field,
					_shown(value)])
		"refs":
			if not value is Array:
				problems.append("%s: %s should be %s." % [where, field, _describe(spec)])
				return
			for item: Variant in value:
				if not item is String or not _is_id(item):
					problems.append("%s: %s names %s, which is not an id (lower case letters, digits and underscores)." % [where, field,
						_shown(item)])
		"name":
			if not value is String or (value as String).strip_edges().is_empty():
				problems.append("%s: %s should be %s." % [where, field, _describe(spec)])
		"text":
			if not value is String:
				problems.append("%s: %s should be %s." % [where, field, _describe(spec)])
		"texts":
			if not value is Array or (value as Array).any(func(item: Variant) -> bool: return not item is String):
				problems.append("%s: %s should be %s." % [where, field, _describe(spec)])
		"line":
			if value is Dictionary:
				_shape("%s, %s" % [where, field.replace("_", " ")], value, "variants", data, problems)
			elif not value is String:
				problems.append("%s: %s should be %s." % [where, field, _describe(spec)])
		"lines":
			if not value is Array:
				problems.append("%s: %s should be %s." % [where, field, _describe(spec)])
				return
			for i: int in (value as Array).size():
				_value(where, "%s %d" % [field, i + 1], value[i], "line", data, problems)
		"int", "int0", "int1", "pct", "change":
			var low: float = {"int": -INF, "int0": 0.0, "int1": 1.0, "pct": 0.0, "change": -100.0}[spec]
			var high: float = {"int": INF, "int0": INF, "int1": INF, "pct": 100.0, "change": 100.0}[spec]
			if not _is_whole(value) or float(value) < low or float(value) > high:
				problems.append("%s: %s should be %s." % [where, field, _describe(spec)])
		"bool":
			if not value is bool:
				problems.append("%s: %s should be %s." % [where, field, _describe(spec)])
		"rank":
			if not value is String or not data.ranks.has(value):
				problems.append("%s: %s %s is not a rank; the ranks are %s." % [where, field, _shown(value),
					_and(Array(data.ranks))])
		"range":
			if not value is Array or (value as Array).size() != 2 or not _is_whole(value[0]) or not _is_whole(value[1]) \
					or float(value[0]) < 0 or float(value[0]) > float(value[1]):
				problems.append("%s: %s should be %s." % [where, field, _describe(spec)])
		"changes":
			if not value is Dictionary or (value as Dictionary).values().any(func(n: Variant) -> bool: return not _is_whole(n)):
				problems.append("%s: %s should be %s." % [where, field, _describe(spec)])
		"rumours":
			if not value is Dictionary or (value as Dictionary).values().any(func(line: Variant) -> bool: return not line is String):
				problems.append("%s: %s should be %s." % [where, field, _describe(spec)])
		"ranges":
			if not value is Array or (value as Array).any(func(days: Variant) -> bool:
					return not days is Array or (days as Array).size() != 2 or not _is_whole(days[0]) or not _is_whole(days[1])):
				problems.append("%s: %s should be %s." % [where, field, _describe(spec)])
		"statuses":
			if not value is Dictionary:
				problems.append("%s: %s should be %s." % [where, field, _describe(spec)])
		"cause":
			if not value is Dictionary:
				problems.append("%s: %s should be %s." % [where, field, _describe(spec)])
			elif not (value as Dictionary).is_empty():
				_shape(where + ", cause", value, "cause", data, problems)
		"cause_bands":
			if not value is Dictionary:
				problems.append("%s: %s should be %s." % [where, field, _describe(spec)])
				return
			for band: String in PlotContent.CAUSE_BANDS:
				if not (value as Dictionary).has(band):
					problems.append("%s needs the %s band; a cause has two: done and failed." % [where, band])
				else:
					_shape("%s, the %s band" % [where, band], value[band], "band", data, problems)
			for band: Variant in value:
				if not PlotContent.CAUSE_BANDS.has(str(band)):
					problems.append("%s has a band called %s; a cause's bands are done and failed." % [where, band])
		"list":
			if not value is Array:
				problems.append("%s: %s should be %s." % [where, field, _describe(spec)])
		"content":
			if not ((value is String and not (value as String).strip_edges().is_empty())
					or (value is Dictionary and not (value as Dictionary).is_empty())):
				problems.append("%s: %s should be %s." % [where, field, _describe(spec)])
		"client":
			if value is String:
				if not _is_id(value):
					problems.append("%s: client should be %s." % [where, _describe(spec)])
			elif not value is Dictionary or _s(value, "name").is_empty() or _s(value, "about").is_empty() \
					or (value as Dictionary).size() != 2:
				problems.append("%s: client should be %s." % [where, _describe(spec)])
		"bands":
			if not value is Dictionary:
				problems.append("%s: %s should be %s." % [where, field, _describe(spec)])
				return
			for band: String in PlotContent.BANDS:
				if not (value as Dictionary).has(band):
					problems.append("%s needs the %s band; a slip has all eight: %s." % [where, band, _and(Array(PlotContent.BANDS))])
				else:
					_shape("%s, the %s band" % [where, band], value[band], "band", data, problems)
			for band: Variant in value:
				if PlotContent.OPTIONAL_BANDS.has(str(band)):
					_shape("%s, the %s band" % [where, band], value[band], "band", data, problems)
				elif not PlotContent.BANDS.has(str(band)):
					problems.append("%s has a band called %s; the bands are %s." % [where, band,
						_and(Array(PlotContent.BANDS + PlotContent.OPTIONAL_BANDS))])
		"surfaces":
			if not value is Dictionary or (value as Dictionary).is_empty():
				problems.append("%s: %s should be %s." % [where, field, _describe(spec)])
				return
			for surface: Variant in value:
				if not PlotContent.SURFACES.has(str(surface)):
					problems.append("%s has a surface called %s; the surfaces are %s." % [where, surface,
						_and(PlotContent.SURFACES.keys())])
				else:
					_shape("%s, the %s surface" % [where, surface], value[surface], "clarity", data, problems)
		"visit":
			if not value is Dictionary:
				problems.append("%s: %s should be %s." % [where, field, _describe(spec)])
			elif not (value as Dictionary).is_empty():
				_shape(where + ", visit", value, "visit", data, problems)
		_:
			push_error("PlotChecks: no check for the spec %s." % spec)


## What a spec asks for, in words.
static func _describe(spec: String) -> String:
	if spec.begins_with("enum:"):
		return "one of " + _options(spec.trim_prefix("enum:").split("|"))
	if spec.begins_with("shape:") or spec.begins_with("map:"):
		return "an object"
	if spec.begins_with("list:"):
		return "a list"
	return {
		"id": "an id: lower case letters, digits and underscores",
		"ref": "an id, or \"\" for none",
		"refs": "a list of ids",
		"name": "words, not empty",
		"text": "words, or \"\"",
		"texts": "a list of words",
		"line": "words, or {\"text\", \"variants\"}",
		"lines": "a list of lines, each words or {\"text\", \"variants\"}",
		"int": "a whole number",
		"int0": "a whole number from 0",
		"int1": "a whole number from 1",
		"pct": "a whole number from 0 to 100",
		"change": "a whole number from -100 to 100",
		"bool": "true or false",
		"rank": "a rank letter",
		"range": "[first, last], whole numbers from 0, first no more than last",
		"changes": "an object of track ids and whole numbers",
		"rumours": "an object of tags and lines",
		"ranges": "a list of [first, last] days",
		"statuses": "an object of agent ids and statuses",
		"cause": "an object, or {} for none",
		"cause_bands": "an object with the bands done and failed",
		"list": "a list",
		"content": "words or an object, not empty",
		"client": "a townsperson's id, or {\"name\", \"about\"} for someone passing through",
		"bands": "an object with all eight bands, and fell_through if written",
		"surfaces": "an object of one or more surfaces",
		"visit": "an object, or {} for none",
	}.get(spec, spec)


static func _options(options: PackedStringArray) -> String:
	var words: Array = []
	var none := false
	for option: String in options:
		if option.is_empty():
			none = true
		else:
			words.append(option)
	return _and(words, "or") + (", or \"\" for none" if none else "")


static func _shown(value: Variant) -> String:
	return "\"%s\"" % value if value is String else JSON.stringify(value)


# ---------------------------------------------------------------------------
# References


## Every flag set anywhere in the content (R2): flag -> true.
static func _flags_set(data: GameData) -> Dictionary:
	var out := {}
	var note := func(list: Array) -> void:
		for flag: Variant in list:
			out[str(flag)] = true
	for villain: Dictionary in data.villains:
		for lesson: Variant in _a(villain, "villain_lessons"):
			note.call(_a(lesson, "sets"))
		for agent: Variant in _a(villain, "agents"):
			for line: Variant in _a(_o(agent, "if_caught"), "scene"):
				for choice: Variant in _a(line, "choices"):
					note.call(_a(choice, "flags"))
	for plot: Dictionary in data.plots:
		for beat: Variant in _a(plot, "beats"):
			for slip: Variant in _a(beat, "slips"):
				note.call(_a(_o(slip, "recon"), "exposed_flags"))
				for band: Variant in _o(slip, "bands").values():
					note.call(_a(band, "flags"))
				for band: Variant in _o(_o(slip, "cause"), "bands").values():
					note.call(_a(band, "flags"))
			var visit := _o(beat, "visit")
			for line: Variant in _a(visit, "scene"):
				for choice: Variant in _a(line, "choices"):
					note.call(_a(choice, "flags"))
			var exit := _o(visit, "exit")
			note.call(_a(_o(exit, "let_go"), "flags"))
			note.call(_a(_o(exit, "chase"), "flags"))
			for result: Variant in _a(_o(exit, "chase"), "results"):
				note.call(_a(result, "flags"))
		for result: Variant in _a(_o(plot, "finale"), "results"):
			note.call(_a(result, "flags"))
	return out


static func _flags_read(where: String, what: String, flags: Array, flags_set: Dictionary, problems: Array[String]) -> void:
	for flag: Variant in flags:
		if not flags_set.has(str(flag)):
			problems.append("%s: %s the flag %s, which nothing sets; %s." % [where, what, flag, FLAG_SOURCES])


## Notes each fact's id against those already seen, as a problem when one
## repeats (F12). seen: id -> where it was first.
static func _note_facts(where: String, source: String, facts: Array, seen: Dictionary, problems: Array) -> void:
	for fact: Variant in facts:
		var id := _s(fact, "id")
		if id.is_empty():
			continue
		if seen.has(id):
			problems.append("%s: the fact id %s is used twice (%s and %s)." % [where, id, seen[id]["source"], source])
		else:
			seen[id] = {"source": source, "fact": fact}


static func _fact_ref(where: String, what: String, fact: String, facts: Dictionary, problems: Array[String]) -> void:
	if not facts.has(fact):
		problems.append("%s: %s names the fact %s, which is not a fact of this plot or its villain." % [where, what, fact])


static func _tags(data: GameData, where: String, what: String, tags: Array, problems: Array[String]) -> void:
	for tag: Variant in tags:
		if not data.tags.has(str(tag)):
			problems.append("%s: %s names the tag %s, which is not a tag in data/classes.json." % [where, what, tag])


static func _skill(data: GameData, where: String, what: String, skill: String, problems: Array[String]) -> void:
	if not data.field_skills.has(skill) and not Attributes.NAMES.has(skill):
		problems.append("%s: %s tests %s, which is not a field skill or an attribute." % [where, what, skill])


static func _unique(where: String, kind: String, items: Array, problems: Array[String], seen: Dictionary = {}) -> void:
	for item: Variant in items:
		var id := _s(item, "id")
		if id.is_empty():
			continue
		if seen.has(id):
			problems.append("%s: the %s id %s is used twice." % [where, kind, id])
		seen[id] = true


static func _every_fact(data: GameData) -> Dictionary:
	var out := {}
	var villain := PlotContent.villain(data)
	for fact: Variant in _a(villain, "facts"):
		out[_s(fact, "id")] = true
	for agent: Variant in _a(villain, "agents"):
		for fact: Variant in _a(agent, "facts"):
			out[_s(fact, "id")] = true
	for plot: Dictionary in data.plots:
		for pair: Array in _fact_lists(plot):
			for fact: Variant in pair[1]:
				out[_s(fact, "id")] = true
	return out


static func _every_result(data: GameData) -> Dictionary:
	var out := {}
	for plot: Dictionary in data.plots:
		for result: Variant in _a(_o(plot, "finale"), "results"):
			out[_s(result, "id")] = true
	return out


# ---------------------------------------------------------------------------
# Safe reading: content may be any shape until it is checked.


static func _a(record: Variant, key: String) -> Array:
	return record[key] if record is Dictionary and (record as Dictionary).get(key) is Array else []


static func _o(record: Variant, key: String) -> Dictionary:
	return record[key] if record is Dictionary and (record as Dictionary).get(key) is Dictionary else {}


static func _s(record: Variant, key: String) -> String:
	return record[key] if record is Dictionary and (record as Dictionary).get(key) is String else ""


static func _n(record: Variant, key: String) -> int:
	return _num((record as Dictionary).get(key)) if record is Dictionary else 0


static func _num(value: Variant) -> int:
	return int(value) if value is float or value is int else 0


static func _is_whole(value: Variant) -> bool:
	return (value is int) or (value is float and is_equal_approx(value, roundf(value)))


static func _is_id(value: String) -> bool:
	if _id_regex == null:
		_id_regex = RegEx.create_from_string(ID_PATTERN)
	return _id_regex.search(value) != null


## The questions of a slip that wait on themselves, directly or through
## others, so that nothing could ever open them (S34): id -> the loop, from it
## round to the question that waits on it. A question that names a fact can
## always be opened by the fact (after_mode any).
static func _questions_stuck(questions: Array) -> Dictionary:
	var by_id := {}
	for question: Variant in questions:
		by_id[_s(question, "id")] = question
	var can := {}
	var grew := true
	while grew:
		grew = false
		for id: Variant in by_id:
			if can.has(id):
				continue
			var question: Variant = by_id[id]
			var nodes := _a(question, "after_nodes").filter(func(node: Variant) -> bool: return by_id.has(str(node)))
			var opens := nodes.is_empty()
			if not opens and _s(question, "after_mode") == "all":
				opens = nodes.all(func(node: Variant) -> bool: return can.has(str(node)))
			elif not opens:
				opens = not _a(question, "after_facts").is_empty() or nodes.any(func(node: Variant) -> bool: return can.has(str(node)))
			if opens:
				can[id] = true
				grew = true
	var out := {}
	for id: Variant in by_id:
		if can.has(id):
			continue
		var loop := _loop_back(by_id, can, str(id))
		if not loop.is_empty():
			out[id] = loop
	return out


## The shortest way from a question through the questions it waits on back
## to itself, among those that can't open: [it, ..., the one that waits on it].
static func _loop_back(by_id: Dictionary, can: Dictionary, start: String) -> Array[String]:
	var came_from := {}
	var queue: Array[String] = [start]
	while not queue.is_empty():
		var here: String = queue.pop_front()
		for node: Variant in _a(by_id[here], "after_nodes"):
			var next := str(node)
			if next == start:
				var path: Array[String] = [here]
				while path[0] != start:
					path.push_front(str(came_from[path[0]]))
				return path
			if by_id.has(next) and not can.has(next) and not came_from.has(next):
				came_from[next] = here
				queue.append(next)
	return []


## "a, b and c".
static func _and(words: Array, last: String = "and") -> String:
	if words.size() <= 1:
		return "".join(PackedStringArray(words.map(func(word: Variant) -> String: return str(word))))
	var all := PackedStringArray(words.map(func(word: Variant) -> String: return str(word)))
	return "%s %s %s" % [", ".join(all.slice(0, all.size() - 1)), last, all[all.size() - 1]]
