class_name PlotContent
extends RefCounted
## The villain and the plots (plot build brief, stage P1), read from
## data/villains/ (one villain, one file) and data/plots/<id>/, each plot a
## folder of:
##
##   plot.json            the plot: start, deadline, tracks, routes, stages, tells, agents
##   facts.json           plot-scope facts: {"format", "plot", "facts", "draft"}
##   beats/<id>.json      one beat each, with its own facts and its slips or visit
##   ripples/<id>.json    one ripple each
##   finale.json          the finale: {"format", "plot", "parts", "waves", "helpers", "results"}
##
## A loaded plot is its plot.json record with "facts" (facts.json's list),
## "facts_file" (facts.json itself), "beats", "ripples" (each in file-name
## order) and "finale" added (LOADED_KEYS). Plots are
## kept in id order. Every record is made read-only once loaded: a running
## plot keeps its state in PlotWorld (P2), never in its content.
##
## SHAPES says what each record holds, field by field, in the order the
## workbench writes them (EXP-4); PlotChecks checks records against it and
## docs/content/ shows them. Every file carries "format" (EXP-3); every
## record may carry "writer" (the workbench's notes, never read by the rules;
## EXP-5) and each file "draft" (true while it awaits David).

const VILLAINS_DIR := "res://data/villains"
const PLOTS_DIR := "res://data/plots"
## The format of the files this game reads (EXP-3).
const FORMAT := 1
## The files in every plot folder, beside its beats/ and ripples/ folders.
const PLOT_FILES: Array[String] = ["plot.json", "facts.json", "finale.json"]
const PLOT_FOLDERS: Array[String] = ["beats", "ripples"]
## The eight bands every slip has, in order (RES-1, RES-2), and the ninth it
## may have (PB44).
const BANDS: Array[String] = ["disrupted", "costly_disrupted", "hollow", "costly_hollow", "repelled", "loud_failure",
	"turned_back", "ignored"]
const OPTIONAL_BANDS: Array[String] = ["fell_through"]
## The ways a debrief can open (part one of a debrief), and the bands each
## speaks for. A slip needs NEEDED_ENDINGS; fell_through only when it can fall
## through (RES-5), and turned_back is optional (DEB-1).
const ENDINGS: Array[String] = ["done", "driven_off", "went_badly", "fell_through", "turned_back"]
const NEEDED_ENDINGS: Array[String] = ["done", "driven_off", "went_badly"]
const BAND_ENDING := {"disrupted": "done", "costly_disrupted": "done", "hollow": "done", "costly_hollow": "done",
	"repelled": "driven_off", "loud_failure": "went_badly", "turned_back": "turned_back", "fell_through": "fell_through"}
## The temperaments a went_badly ending can be written for (DEB-7).
const TEMPERAMENTS: Array[String] = ["low_discipline", "reckless", "low_empathy", "any"]
## The patience a slip's client names (INT-8; PB47).
const PATIENCE: Array[String] = ["desperate", "urgent", "ordinary", "brisk"]
## What a band may set an agent to (RUN-11). The villain is never caught (VIS-7; PB65).
const AGENT_STATUSES: Array[String] = ["caught", "dead", "gone", "active"]
## The two bands of a cause (CAU-1).
const CAUSE_BANDS: Array[String] = ["done", "failed"]
## Fields a record used to have, each with what the checks say when one is
## still there (PB48).
const RETIRED := {"slip": {"reward": "the slip has a reward, which is retired; a plot quest pays the going rate for its claimed rank."}}
## The start of the item id of a piece a band brings back (DEB-5).
const LOOT_PREFIX := "plot_loot:"
## How a piece a band brings back looks in the stores.
const LOOT_PICTURE: Array[String] = ["bundle", "STONE_2", "STONE_3"]
const LOOT_CATEGORY := "relics"
## Where the region map's places are (FCT-4a): a slip's, a fact's and a
## cause's region_place names one.
const REGION_MAP := "res://data/region/map.json"
## Where a ripple can surface (RIP-5), and what each must attach to (RIP-4).
const SURFACES := {"debrief_line": "quest", "interview_question": "quest", "loot": "quest", "gossip": "hall",
	"notice": "morning"}
## What each surface's clarity holds (plot P5 brief, 6.3; PB94): the field
## words alone fill ("" when it must be an object), the fields an object must
## have, and those it may have. Checked by S38.
const SURFACE_SHAPES := {
	"debrief_line": {"words": "text", "needs": ["text"], "takes": ["text"]},
	"interview_question": {"words": "", "needs": ["topic", "prompt", "answer"], "takes": ["topic", "prompt", "answer"]},
	"loot": {"words": "name", "needs": ["name"], "takes": ["name", "value"]},
	"gossip": {"words": "text", "needs": ["text"], "takes": ["who", "text"]},
	"notice": {"words": "text", "needs": ["text"], "takes": ["title", "text"]},
}
## A ripple's three clarities, least first, and how sure each makes the
## clerk of its fact (RIP-3, RIP-6).
const CLARITIES: Array[String] = ["faint", "clear", "plain"]
const CLARITY_CONFIDENCE := {"faint": "hearsay", "clear": "likely", "plain": "reported"}
## The start of a ripple's find's loot id: "ripple:<plot>:<ripple>:<clarity>".
const RIPPLE_LOOT := "ripple:"
## The loot id's start of a piece dropped in a chase (plot P6 brief, 6.3;
## PB110): "chase:<plot>:<beat>:<result index>".
const CHASE_LOOT := "chase:"
## Fields a file may have beside its shape, and a record anywhere.
const FILE_EXTRAS: Array[String] = ["draft", "writer"]
const RECORD_EXTRAS: Array[String] = ["writer"]

## Each record's fields, in order, and what each holds:
##   id       lower case letters, digits and underscores, not empty
##   ref      an id, or "" for none
##   refs     a list of ids
##   name     words, not empty;  text: words, or ""
##   texts    a list of words
##   line     a line: words, or {"text", "variants"} (PlotLines; VAR-1)
##   lines    a list of lines
##   int, int0, int1    a whole number; from 0; from 1
##   pct      a whole number from 0 to 100;  change: from -100 to 100
##   bool, rank (a rank letter), range ([first, last], whole numbers from 0)
##   changes  {track id: a whole number}
##   rumours  {tag: words} (a slip's rumours)
##   ranges   a list of ranges (a plot's pool days)
##   statuses {agent id: a status} (a band's agent_status)
##   list     a list, reserved for a later stage
##   content  words, or an object, not empty (a ripple's clarity)
##   client   a townsperson's id, or {"name", "about"}
##   enum:a|b one of these words ("" among them when it may be empty)
##   shape:x  an object of shape x;  list:x  a list of them;  map:x  {key: x}
##   bands    all eight bands, and fell_through if written, each of shape band
##   cause    an object of shape cause, or {} for none
##   cause_bands  {"done", "failed"}, each of shape band
##   surfaces {surface: clarity}, at least one
##   visit    an object of shape visit, or {} for none
const SHAPES := {
	"villain": {"format": "int1", "id": "id", "name": "name", "short_name": "name", "figure": "name",
		"facts": "list:fact", "agents": "list:agent", "awareness": "shape:awareness",
		"villain_lessons": "list:villain_lesson", "hunt": "shape:hunt"},
	"agent": {"id": "id", "name": "name", "short_name": "name", "figure": "name", "facts": "list:fact",
		"if_caught": "shape:if_caught", "returns": "bool"},
	"if_caught": {"facts": "refs", "scene": "list:line"},
	"awareness": {"reactions": "list:reaction"},
	"reaction": {"level": "pct", "text": "name"},
	"agent_reaction": {"level": "pct", "text": "name", "hall_talk": "list:hall_line", "effects": "list:effect"},
	"villain_lesson": {"id": "id", "after_results": "refs", "requires": "refs", "excludes": "refs", "sets": "refs",
		"text": "text"},
	"hunt": {"needs": "refs", "plot": "ref"},
	"fact": {"id": "id", "text": "name", "kind": "enum:key|supporting|thread", "lands": "enum:map|notes|both",
		"place": "ref", "region_place": "ref", "stale_after": "ref", "warns_days": "int0"},
	"plot": {"format": "int1", "id": "id", "name": "name", "start": "shape:start", "deadline_day": "int0",
		"tracks": "list:track", "stages": "list:stage", "tells": "refs", "agents": "refs", "pool": "ranges",
		"withdraws": "refs", "hall_days": "list:hall_day"},
	"hall_day": {"day": "int0", "who": "text", "text": "line", "requires": "refs", "excludes": "refs"},
	"start": {"after": "ref", "gap_days": "int0", "requires": "refs", "excludes": "refs", "answers_lessons": "refs",
		"modifiers": "list:modifier"},
	"modifier": {"result": "ref", "flags": "refs", "awareness_at_least": "pct", "days": "int", "worse_percent": "pct"},
	"track": {"id": "id", "name": "name", "threshold": "int1", "routes": "list:route"},
	"route": {"id": "id", "name": "name", "blocked_by": "refs", "growth": "int0", "fallback": "bool"},
	"stage": {"id": "id", "name": "name", "from_pct": "pct", "ripple_cap": "int0", "world": "text", "effects": "list:effect",
		"hall_mood": "texts"},
	"facts_file": {"format": "int1", "plot": "id", "facts": "list:fact"},
	"beat": {"format": "int1", "id": "id", "kind": "enum:quest|visit", "entry": "enum:posted|observed|ripple|",
		"appear": "shape:appear", "window_days": "int0", "route": "ref", "variant_group": "ref", "priority": "int",
		"requires": "refs", "excludes": "refs", "facts": "list:fact", "slips": "list:slip", "visit": "visit"},
	"appear": {"days": "range", "after_flag": "ref", "at_progress_pct": "pct"},
	"slip": {"id": "id", "client": "client", "title": "name", "client_text": "line", "claimed_rank": "rank",
		"party_asked": "int1", "place": "ref", "region_place": "ref", "place_text": "text", "deadline_days": "int0",
		"distance_days": "int0", "fell_through": "shape:fell_through", "rumours": "rumours", "truth": "shape:truth",
		"disruption": "shape:disruption", "interview": "shape:interview", "recon": "shape:recon",
		"observations": "list:observation", "debrief": "shape:debrief", "cause": "cause", "bands": "bands"},
	"fell_through": {"chance": "pct", "requires": "refs"},
	"truth": {"rank": "rank", "tags": "refs", "visible_tags": "refs", "road": "ref", "return_tags": "refs",
		"retrieve": "bool", "work_days": "int1", "party_min": "int1", "party_max": "int1", "hazards": "list:hazard"},
	"hazard": {"tag": "id", "layer": "enum:main|travel|return", "revealed_by": "ref"},
	"disruption": {"facts": "refs", "tags": "refs", "item": "text"},
	"interview": {"patience": "enum:desperate|urgent|ordinary|brisk", "questions": "list:question"},
	"question": {"id": "id", "topic": "text", "prompt": "name", "cost": "int0", "after_mode": "enum:any|all",
		"after_nodes": "refs", "after_facts": "refs", "answer": "line", "warm": "line", "pressing": "line",
		"reveals": "ref", "conf": "enum:hearsay|likely|reported|confirmed|", "lie": "bool", "truth": "line",
		"truth_fact": "ref", "gives_pressing": "bool", "gives_fact": "ref"},
	"recon": {"exposure": "pct", "exposed_flags": "refs", "days": "shape:recon_days", "checks": "list:recon_check"},
	"recon_days": {"scout": "int0", "watch": "int0", "ask_around": "int0", "sample": "int0", "follow": "int0"},
	"recon_check": {"type": "enum:scout|watch|ask_around|sample|follow", "fact": "id", "skill": "id", "level": "int0"},
	"observation": {"fact": "id", "skill": "id", "level": "int0", "mode": "enum:volunteered|asked", "topic": "text",
		"line": "line", "unnoticed": "line", "bold": "line", "cautious": "line", "chatty": "line", "reserved": "line",
		"bands": "refs"},
	"debrief": {"endings": "shape:endings", "harms": "lines", "concern": "shape:concern", "next": "shape:next",
		"ignored": "shape:ignored"},
	"endings": {"done": "line", "driven_off": "line", "went_badly": "list:bad_ending", "fell_through": "line",
		"turned_back": "line"},
	"bad_ending": {"temperament": "enum:low_discipline|reckless|low_empathy|any", "text": "line"},
	"concern": {"unfinished": "line", "undone": "line"},
	"next": {"unfinished": "line", "undone": "line", "failure": "line"},
	"ignored": {"where": "enum:notice|hall", "who": "text", "text": "line"},
	"cause": {"place": "ref", "region_place": "ref", "rank": "rank", "tags": "refs", "distance_days": "int0",
		"road": "ref", "condition": "shape:disruption", "facts": "refs", "closes_on": "refs",
		"endings": "shape:cause_endings", "harms": "lines", "next": "shape:cause_next", "bands": "cause_bands"},
	"cause_endings": {"done": "line", "driven_off": "line", "went_badly": "list:bad_ending"},
	"cause_next": {"done": "line", "failure": "line"},
	"band": {"flags": "refs", "tracks": "changes", "awareness": "change", "standing": "list:standing", "world": "text",
		"effects": "list:effect", "aftermath": "text", "loot": "list:loot", "hall_talk": "list:hall_line",
		"agent_status": "statuses"},
	"hall_line": {"who": "text", "text": "line"},
	"effect": {"kind": "enum:road|price|mix|posting|notice"},
	"standing": {"group": "text", "by": "int"},
	"variants": {"text": "text", "variants": "list:variant"},
	"variant": {"requires": "refs", "excludes": "refs", "text": "text"},
	"loot": {"id": "id", "name": "name", "kind": "enum:normal|evidence|plot", "fact": "ref", "value": "int0"},
	"visit": {"visitor": "id", "when": "shape:when", "scene": "list:line", "exit": "shape:exit"},
	"when": {"awareness_at_least": "pct", "flags": "refs"},
	"line": {"id": "id", "speaker": "enum:visitor|clerk|narration", "text": "name", "choices": "list:choice",
		"next": "ref"},
	"choice": {"text": "name", "reveals": "ref", "flags": "refs", "next": "ref"},
	"exit": {"text": "name", "let_go": "shape:let_go", "chase": "shape:chase"},
	"let_go": {"text": "name", "flags": "refs"},
	"chase": {"tests": "list:chase_test", "flags": "refs", "results": "list:chase_result"},
	"chase_test": {"skill": "id", "level": "int0"},
	"chase_result": {"min_margin": "int", "text": "name", "harm": "enum:hurt|badly_hurt|dead|", "fact": "ref",
		"item": "text", "flags": "refs", "tracks": "changes", "agent_status": "enum:caught|dead|gone|"},
	"ripple": {"format": "int1", "id": "id", "route": "id", "progress": "range", "requires": "refs",
		"excludes": "refs", "weight": "int1", "max_times": "int0", "cooldown_days": "int0", "attach": "shape:attach",
		"fact": "id", "track_nudge": "changes", "surfaces": "surfaces"},
	"attach": {"to": "enum:quest|hall|morning", "tags": "refs", "place": "ref", "road": "ref", "client": "ref"},
	"clarity": {"faint": "content", "clear": "content", "plain": "content"},
	"finale": {"format": "int1", "plot": "id", "parts": "list:part", "waves": "list:wave", "helpers": "list:helper",
		"results": "list:result"},
	"helper": {"id": "id", "name": "name", "requires": "refs", "suits": "refs", "once": "bool", "worse_without": "refs"},
	"entry": {"forewarned": "list:entry_line", "surprise": "list:entry_line"},
	"entry_line": {"speaker": "enum:master|sergeant|narration", "text": "name"},
	"part": {"id": "id", "name": "name", "track": "id", "wave": "id", "place": "id", "rank": "rank",
		"tags": "refs", "hazards": "list:part_hazard", "revealed_by": "refs", "removed_by": "refs",
		"weakened_by": "refs", "by_route": "map:route_shape", "results": "shape:part_results"},
	"part_hazard": {"tag": "id", "revealed_by": "ref"},
	"route_shape": {"rank_shift": "int", "add_tags": "refs", "remove_tags": "refs"},
	"part_results": {"won": "line", "costly": "line", "lost": "line", "disaster": "line"},
	"wave": {"id": "id", "name": "name", "text": "line"},
	"result": {"id": "id", "name": "name", "max_places_lost": "int0", "text": "line", "flags": "refs",
		"awareness": "change"},
}
## The kinds of world effect (plot P10 brief; EFF-1 to EFF-6), a
## standing's group for the whole town, and the most a standing moves.
const EFFECT_ROAD := "road"
const EFFECT_PRICE := "price"
const EFFECT_MIX := "mix"
const EFFECT_POSTING := "posting"
const EFFECT_NOTICE := "notice"
const STANDING_TOWN := "town"
const STANDING_MOST := 5
## Where a fact lands (FCT-4): in the field notes, on the clerk's map, or
## both (plot P11 brief).
const LANDS_NOTES := "notes"
const LANDS_MAP := "map"
const LANDS_BOTH := "both"
## Fields a shape may leave out (plot P7 brief, PB131): checked like any field
## when written, and read with a default when not.
const OPTIONAL := {
	"finale": {"master": "text", "sergeant": "text", "runner": "text", "figure": "text", "entry": "shape:entry"},
	"part": {"defence": "enum:won|costly|lost|disaster", "worse_by": "refs", "unknown": "text"},
	"wave": {"hall": "text"},
	"result": {"agent_status": "statuses", "ending": "enum:caught|killed|escaped"},
	"agent": {"reactions": "list:agent_reaction"},
	"effect": {"road": "text", "danger": "int", "item": "text", "item_kind": "text", "percent": "int", "tag": "text",
		"place": "text", "weight": "int", "quest": "text", "days": "int0", "text": "line"},
}
## What each shape is called in a message when it is one of a list.
const LABELS := {
	"fact": "fact", "agent": "agent", "reaction": "awareness reaction", "agent_reaction": "awareness reaction",
	"villain_lesson": "villain lesson",
	"modifier": "start modifier", "track": "track", "route": "route", "stage": "stage", "slip": "slip",
	"hazard": "hazard", "question": "question", "recon_check": "recon check", "observation": "observation",
	"loot": "loot", "line": "scene line", "choice": "choice", "chase_test": "chase test",
	"chase_result": "chase result", "part": "part", "part_hazard": "hazard", "wave": "wave",
	"result": "result", "helper": "helper", "entry_line": "entry line", "hall_day": "hall talk", "bad_ending": "went_badly", "hall_line": "hall talk",
	"variant": "variant", "effect": "effect", "standing": "standing",
}
## The keys a loaded plot gains beside its plot.json fields.
const LOADED_KEYS: Array[String] = ["facts", "facts_file", "beats", "ripples", "finale"]
## The shape of each file.
const FILE_SHAPES := {"villain": "villain", "plot.json": "plot", "facts.json": "facts_file", "finale.json": "finale",
	"beats": "beat", "ripples": "ripple"}

static var _region_maps := {}


## Whether a track is a clock (DES-4a; PB67): its only route is its fallback.
## A clock grows each morning, not each week, and fixes the plot's night.
static func is_clock(track: Dictionary) -> bool:
	var routes: Array = track.get("routes", [])
	return routes.size() == 1 and routes[0] is Dictionary and bool((routes[0] as Dictionary).get("fallback", false))


## Reads the villain and the plots: {"villains", "plots", "problems"}.
## problems is what reading found (a file that is not JSON, a format this
## game does not read, a file not named by its id, a plot folder missing a
## file); GameData.validate reports them.
static func read(villain_dir: String = VILLAINS_DIR, plot_dir: String = PLOTS_DIR) -> Dictionary:
	var problems: Array[String] = []
	var villains: Array[Dictionary] = []
	var too_new := false
	for file_name: String in _json_files(villain_dir):
		var path := villain_dir.path_join(file_name)
		var record: Variant = _read_object(path, problems)
		if record == null:
			continue
		var format := _format_problem(path, record, problems)
		if format == "newer":
			too_new = true
			continue
		_named_by_id(path, file_name, record, "villain", problems)
		villains.append(record)
	var plots: Array[Dictionary] = []
	var folders: Array = Array(DirAccess.get_directories_at(plot_dir)) if DirAccess.dir_exists_absolute(plot_dir) else []
	folders.sort()
	for folder: String in folders:
		var plot := _read_plot(plot_dir.path_join(folder), folder, problems)
		if not plot.is_empty():
			plots.append(plot)
	if too_new and not plots.is_empty():
		problems.append("The villain's file is newer than this game reads, so every plot is left out until the game is updated.")
		plots.clear()
	plots.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a.get("id", "")) < str(b.get("id", "")))
	return {"villains": freeze(villains), "plots": freeze(plots), "problems": problems}


## Makes a value read-only all the way down, and returns it.
static func freeze(value: Variant) -> Variant:
	if value is Dictionary:
		for key: Variant in value:
			freeze(value[key])
		(value as Dictionary).make_read_only()
	elif value is Array:
		for item: Variant in value:
			freeze(item)
		(value as Array).make_read_only()
	return value


## The plot in one folder, with its parts under it, or {} if it cannot be
## played (a file missing, unreadable, or of a newer format).
static func _read_plot(folder_path: String, folder: String, problems: Array[String]) -> Dictionary:
	var where := "data/plots/%s/" % folder if folder_path.begins_with(PLOTS_DIR) else folder_path + "/"
	var whole := true
	var parts := {}
	for file_name: String in DirAccess.get_files_at(folder_path):
		if not PLOT_FILES.has(file_name):
			problems.append("%s%s is not a plot file; a plot folder holds plot.json, facts.json, finale.json, beats/ and ripples/." % [where, file_name])
	for sub: String in DirAccess.get_directories_at(folder_path):
		if not PLOT_FOLDERS.has(sub):
			problems.append("%s%s/ is not a plot folder; a plot folder holds plot.json, facts.json, finale.json, beats/ and ripples/." % [where, sub])
	for file_name: String in PLOT_FILES:
		var path := folder_path.path_join(file_name)
		if not FileAccess.file_exists(path):
			problems.append("%s has no %s; every plot folder holds plot.json, facts.json and finale.json." % [where, file_name])
			whole = false
			continue
		var record: Variant = _read_object(path, problems, where + file_name)
		if record == null or _format_problem(where + file_name, record, problems, folder) != "":
			whole = false
			continue
		parts[file_name] = record
	for sub: String in PLOT_FOLDERS:
		parts[sub] = []
		for file_name: String in _json_files(folder_path.path_join(sub)):
			var label := "%s%s/%s" % [where, sub, file_name]
			var record: Variant = _read_object(folder_path.path_join(sub).path_join(file_name), problems, label)
			if record == null or _format_problem(label, record, problems, folder) != "":
				whole = false
				continue
			_named_by_id(label, file_name, record, sub.trim_suffix("s"), problems)
			(parts[sub] as Array).append(record)
	if not whole:
		return {}
	var plot: Dictionary = (parts["plot.json"] as Dictionary).duplicate()
	if str(plot.get("id", "")) != folder:
		problems.append("%splot.json holds the plot \"%s\"; name the folder by the plot's id (data/plots/%s/)." % [where,
			plot.get("id", ""), plot.get("id", "")])
	for file_name: String in ["facts.json", "finale.json"]:
		var named := str((parts[file_name] as Dictionary).get("plot", ""))
		if named != str(plot.get("id", "")):
			problems.append("%s%s says it belongs to the plot \"%s\"; it sits in %s's folder." % [where, file_name, named,
				plot.get("id", "")])
	var facts: Variant = (parts["facts.json"] as Dictionary).get("facts", [])
	plot["facts"] = facts if facts is Array else []
	plot["facts_file"] = parts["facts.json"]
	plot["beats"] = parts["beats"]
	plot["ripples"] = parts["ripples"]
	plot["finale"] = parts["finale.json"]
	return plot


## "" when the file's format is one this game reads; "missing" or "newer"
## when not, with the problem added.
static func _format_problem(label: String, record: Dictionary, problems: Array[String], plot: String = "") -> String:
	var format: Variant = record.get("format")
	if not (format is float or format is int) or not is_equal_approx(float(format), roundf(float(format))) or float(format) < 1:
		problems.append("%s has no \"format\"; every villain and plot file carries \"format\": %d." % [_short(label), FORMAT])
		return "missing"
	if int(format) > FORMAT:
		if plot.is_empty():
			problems.append("%s is format %d, and this game reads format %d." % [_short(label), int(format), FORMAT])
		else:
			problems.append("%s is format %d, and this game reads format %d; the plot %s is left out until the game is updated." % [
				_short(label), int(format), FORMAT, plot])
		return "newer"
	return ""


static func _named_by_id(label: String, file_name: String, record: Dictionary, kind: String,
		problems: Array[String]) -> void:
	var id := str(record.get("id", ""))
	if file_name.get_basename() != id:
		problems.append("%s holds the %s \"%s\"; name each file by the id inside it (%s.json)." % [_short(label), kind, id, id])


## A file's JSON object, or null with a problem.
static func _read_object(path: String, problems: Array[String], label: String = "") -> Variant:
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		problems.append("%s is not a JSON object; export it again or mend it by hand." % _short(label if not label.is_empty() else path))
		return null
	return json.data


static func _json_files(dir: String) -> Array:
	if not DirAccess.dir_exists_absolute(dir):
		return []
	var out: Array = []
	for file_name: String in DirAccess.get_files_at(dir):
		if file_name.ends_with(".json"):
			out.append(file_name)
	out.sort()
	return out


static func _short(path: String) -> String:
	return path.trim_prefix("res://")


# ---------------------------------------------------------------------------
# Lookups


## The plot with this id, or {}.
static func plot(data: GameData, id: String) -> Dictionary:
	for one: Dictionary in data.plots:
		if str(one.get("id", "")) == id:
			return one
	return {}


## The villain, or {} if there is none.
static func villain(data: GameData) -> Dictionary:
	return data.villains[0] if not data.villains.is_empty() else {}


## The villain's agent with this id, or {}.
static func agent(data: GameData, id: String) -> Dictionary:
	for one: Variant in villain(data).get("agents", []):
		if one is Dictionary and str((one as Dictionary).get("id", "")) == id:
			return one
	return {}


## The villain's or an agent's record, by id: whoever visits. {} for neither.
static func visitor(data: GameData, id: String) -> Dictionary:
	var the_villain := villain(data)
	if not the_villain.is_empty() and str(the_villain.get("id", "")) == id:
		return the_villain
	return agent(data, id)


## The hunt's plot (VIL-4), or "" when the villain has none.
static func hunt_plot(data: GameData) -> String:
	var hunt: Variant = villain(data).get("hunt", {})
	return str((hunt as Dictionary).get("plot", "")) if hunt is Dictionary else ""


## The plot that starts the game: the one with no start.after that is not
## the hunt. "" if there is none, or more than one (PlotChecks says so).
static func first_plot(data: GameData) -> String:
	var hunt := hunt_plot(data)
	var found: Array[String] = []
	for one: Dictionary in data.plots:
		var start: Variant = one.get("start", {})
		if start is Dictionary and str((start as Dictionary).get("after", "")).is_empty() and str(one.get("id", "")) != hunt:
			found.append(str(one.get("id", "")))
	return found[0] if found.size() == 1 else ""


## Every fact a plot's content may name: its own, its beats', the villain's
## and the villain's agents' (PB4). fact id -> fact.
static func facts_in_scope(data: GameData, plot_record: Dictionary) -> Dictionary:
	var out := {}
	var lists: Array = [plot_record.get("facts", [])]
	for beat: Variant in plot_record.get("beats", []):
		if beat is Dictionary:
			lists.append((beat as Dictionary).get("facts", []))
	var the_villain := villain(data)
	lists.append(the_villain.get("facts", []))
	for agent: Variant in the_villain.get("agents", []):
		if agent is Dictionary:
			lists.append((agent as Dictionary).get("facts", []))
	for list: Variant in lists:
		if not list is Array:
			continue
		for fact: Variant in list:
			if fact is Dictionary and not out.has(str((fact as Dictionary).get("id", ""))):
				out[str(fact["id"])] = fact
	return out


## A plot's track with this id, or {}.
static func track(plot_record: Dictionary, id: String) -> Dictionary:
	for one: Variant in plot_record.get("tracks", []):
		if one is Dictionary and str((one as Dictionary).get("id", "")) == id:
			return one
	return {}


## The track a route belongs to, or "".
static func track_of_route(plot_record: Dictionary, route: String) -> String:
	for one: Variant in plot_record.get("tracks", []):
		if not one is Dictionary:
			continue
		for each: Variant in (one as Dictionary).get("routes", []):
			if each is Dictionary and str((each as Dictionary).get("id", "")) == route:
				return str(one.get("id", ""))
	return ""


## A plot's beat with this id, or {}.
static func beat(plot_record: Dictionary, id: String) -> Dictionary:
	for one: Variant in plot_record.get("beats", []):
		if one is Dictionary and str((one as Dictionary).get("id", "")) == id:
			return one
	return {}


## A fact's key in the clerk's case notes (plot P3 brief, 9.1): "plot/fact"
## for a plot's own facts and its beats', "villain/fact" for the villain's
## and the agents'.
static func fact_key(data: GameData, plot_id: String, fact_id: String) -> String:
	var record := plot(data, plot_id)
	var lists: Array = [record.get("facts", [])]
	for each: Dictionary in record.get("beats", []):
		lists.append(each.get("facts", []))
	for list: Array in lists:
		for one: Dictionary in list:
			if str(one["id"]) == fact_id:
				return "%s/%s" % [plot_id, fact_id]
	return "villain/%s" % fact_id


## The item id of a piece a band brings back.
static func loot_item_id(loot_id: String) -> String:
	return LOOT_PREFIX + loot_id


## The item a piece a band brings back is, by its item id, or {}: named and
## valued as its band writes it, with "plot_kind" (normal, evidence or plot)
## and "plot_fact", the key of the fact appraising it teaches, or "".
static func loot_item(data: GameData, item_id: String) -> Dictionary:
	var loot_id := item_id.trim_prefix(LOOT_PREFIX)
	if loot_id.begins_with(RIPPLE_LOOT):
		return _ripple_find(data, item_id, loot_id)
	if loot_id.begins_with(CHASE_LOOT):
		return _chase_find(data, item_id, loot_id)
	for one: Dictionary in data.plots:
		for each: Dictionary in one.get("beats", []):
			for slip: Dictionary in each.get("slips", []):
				for band: Variant in (slip.get("bands", {}) as Dictionary).values():
					for piece: Dictionary in (band as Dictionary).get("loot", []):
						if str(piece["id"]) == loot_id:
							var fact_id := str(piece.get("fact", ""))
							return {"id": item_id, "picture": LOOT_PICTURE.duplicate(), "name": str(piece["name"]),
								"kind": "loot", "category": LOOT_CATEGORY, "value": int(piece.get("value", 0)),
								"helps": [], "bonus": 0, "soak": 0, "description": "", "plot_kind": str(piece["kind"]),
								"plot_fact": fact_key(data, str(one["id"]), fact_id) if not fact_id.is_empty() else ""}
	return {}


## A ripple's find (plot P5 brief, 6.3): evidence, named and valued as its
## loot surface writes it at that clarity, whose appraisal teaches the
## ripple's fact at the clarity's confidence ("plot_confidence"; PB95).
static func _ripple_find(data: GameData, item_id: String, loot_id: String) -> Dictionary:
	var names := loot_id.trim_prefix(RIPPLE_LOOT).split(":")
	if names.size() != 3:
		return {}
	var found := ripple_surface(ripple(data, names[0], names[1]), "loot", names[2])
	if found.is_empty():
		return {}
	var fact_id := str(ripple(data, names[0], names[1]).get("fact", ""))
	return {"id": item_id, "picture": LOOT_PICTURE.duplicate(), "name": str(found.get("name", "")), "kind": "loot",
		"category": LOOT_CATEGORY, "value": int(found.get("value", 0)), "helps": [], "bonus": 0, "soak": 0,
		"description": "", "plot_kind": "evidence",
		"plot_fact": fact_key(data, names[0], fact_id) if not fact_id.is_empty() else "",
		"plot_confidence": str(CLARITY_CONFIDENCE.get(names[2], "hearsay"))}


## A piece dropped in a chase (plot P6 brief, 6.3; PB110): evidence named
## by the result's item text, worth nothing, whose appraisal teaches the
## result's fact (confirmed, as any plot piece's).
static func _chase_find(data: GameData, item_id: String, loot_id: String) -> Dictionary:
	var names := loot_id.trim_prefix(CHASE_LOOT).split(":")
	if names.size() != 3 or not names[2].is_valid_int():
		return {}
	var the_beat := beat(plot(data, names[0]), names[1])
	var chase: Variant = ((the_beat.get("visit", {}) as Dictionary).get("exit", {}) as Dictionary).get("chase", {})
	var results: Array = (chase as Dictionary).get("results", []) if chase is Dictionary else []
	var index := int(names[2])
	if index < 0 or index >= results.size() or str((results[index] as Dictionary).get("item", "")).strip_edges().is_empty():
		return {}
	var result: Dictionary = results[index]
	var fact_id := str(result.get("fact", ""))
	return {"id": item_id, "picture": LOOT_PICTURE.duplicate(), "name": str(result["item"]), "kind": "loot",
		"category": LOOT_CATEGORY, "value": 0, "helps": [], "bonus": 0, "soak": 0, "description": "",
		"plot_kind": "evidence", "plot_fact": fact_key(data, names[0], fact_id) if not fact_id.is_empty() else ""}


## The item id of a piece dropped in a chase.
static func chase_find_id(plot_id: String, beat_id: String, result_index: int) -> String:
	return loot_item_id("%s%s:%s:%d" % [CHASE_LOOT, plot_id, beat_id, result_index])


## The item id of a ripple's find at a clarity.
static func ripple_find_id(plot_id: String, ripple_id: String, clarity: String) -> String:
	return loot_item_id("%s%s:%s:%s" % [RIPPLE_LOOT, plot_id, ripple_id, clarity])


## A plot's ripple with this id, or {}.
static func ripple(data: GameData, plot_id: String, ripple_id: String) -> Dictionary:
	for one: Variant in plot(data, plot_id).get("ripples", []):
		if one is Dictionary and str((one as Dictionary).get("id", "")) == ripple_id:
			return one
	return {}


## What a ripple says on one surface at one clarity, as an object of its
## shape's fields (PB94): words fill the shape's words field. {} when the
## ripple has no such surface, or nothing usable is written there.
static func ripple_surface(ripple_record: Dictionary, surface: String, clarity: String) -> Dictionary:
	var shape: Dictionary = SURFACE_SHAPES.get(surface, {})
	var written: Variant = (ripple_record.get("surfaces", {}) as Dictionary).get(surface)
	if shape.is_empty() or not written is Dictionary:
		return {}
	var content: Variant = (written as Dictionary).get(clarity)
	if content is String:
		if str(shape["words"]).is_empty() or (content as String).strip_edges().is_empty():
			return {}
		return {str(shape["words"]): content}
	if content is Dictionary:
		var out := {}
		for field: Variant in shape["takes"]:
			if (content as Dictionary).has(field):
				out[field] = content[field]
		for field: Variant in shape["needs"]:
			if str(out.get(field, "")).strip_edges().is_empty():
				return {}
		return out
	return {}


## The region map's places (FCT-4a): id -> its name. {} when there is no
## map.
static func region_places(path: String = REGION_MAP) -> Dictionary:
	var out := {}
	var places: Dictionary = region_map(path)["places"]
	for id: String in places:
		out[id] = str(places[id]["name"])
	return out


## What the plots read of the region map (FCT-4a; plot P11 brief, 6.1): the
## guild's cell, {"x", "y"}, and each place by id, {"name", "x", "y",
## "survey": what the old survey says of it (RGN-3)}. Read once; no places
## when there is no map. The rest of the map waits for its own stages (M1).
static func region_map(path: String = REGION_MAP) -> Dictionary:
	if _region_maps.has(path):
		return _region_maps[path]
	var out := {"guild": {"x": 0, "y": 0}, "places": {}}
	var doc: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if doc is Dictionary:
		var guild: Variant = (doc as Dictionary).get("guild")
		if guild is Dictionary:
			out["guild"] = {"x": int((guild as Dictionary).get("x", 0)), "y": int((guild as Dictionary).get("y", 0))}
		if (doc as Dictionary).get("places") is Array:
			for place: Variant in doc["places"]:
				if place is Dictionary:
					var record := place as Dictionary
					out["places"][str(record.get("id", ""))] = {"name": str(record.get("name", "")),
						"x": int(record.get("x", 0)), "y": int(record.get("y", 0)), "survey": str(record.get("survey_text", ""))}
	_region_maps[path] = out
	return out
