extends SceneTree
## Converts plot 1, The Drive, from its prose drafts into the files the game
## loads (plot P3 brief, section 18; docs/design/the-drive-records.md).
## Run it from the project folder:
##
##   godot --headless -s tools/convert_drive.gd --path .
##   godot --headless -s tools/convert_drive.gd --path . -- --check
##   godot --headless -s tools/convert_drive.gd --path . -- --validate
##
## It reads the drafts in docs/plots/the_drive/drafts/ (copies of the
## project's, the source of every word the player reads) and the sidecar,
## tools/the_drive/sidecar.json (ids, numbers, flags, facts, clients), and
## writes data/villains/lazar_scarle.json and data/plots/the_drive/. Every
## record is written whole, keys in the order of PlotContent.SHAPES, with a
## two-space indent and a final newline (EXP-4), so running it twice changes
## no file. --check writes nothing and fails if any file would change.
## --validate then loads the game's data and prints GameData.validate() and
## its warnings.
##
## Two rules keep what the files can't hold yet out of them, and each prints
## what it did: a key fact with fewer than two ways is written as supporting;
## and a flag that nothing sets is left out of the lists that read it (finale
## parts, beats, causes, lessons, dated hall talk). An answer only a party with
## one result can give is named under the job's observation_bands, by its
## topic, with a band or a BAND_GROUPS name. A job's "puzzle", where the
## default one (sim/puzzle.gd) would not do, is written as its slip's
## truth.puzzle (dispatch puzzle brief, K-5).

const SIDECAR := "res://tools/the_drive/sidecar.json"
const DRAFTS := "res://docs/plots/the_drive/drafts/"
const VILLAIN_DIR := "res://data/villains/"
const PLOT_DIR := "res://data/plots/the_drive/"
const SKILLS := {"animal handling": "animal_handling", "perception": "perception", "survival": "survival",
	"lore": "lore", "medicine": "medicine", "persuasion": "persuasion"}
const TEMPERS := {"low discipline": "low_discipline", "reckless": "reckless", "low empathy": "low_empathy",
	"any": "any"}
const ENDING_KEYS := {"Done": "done", "Driven off": "driven_off", "Went badly": "went_badly",
	"Fell through": "fell_through", "Turned back": "turned_back"}
## Names the sidecar may use for several bands at once (a job's "bands"):
## the job done, the job done with the condition met, the job not done,
## every band a party came back from, and every band.
const BAND_GROUPS := {
	"done": ["disrupted", "costly_disrupted", "hollow", "costly_hollow"],
	"took_him": ["disrupted", "costly_disrupted"],
	"not_done": ["repelled", "loud_failure", "turned_back", "ignored", "fell_through"],
	"answered": ["disrupted", "costly_disrupted", "hollow", "costly_hollow", "repelled", "loud_failure", "turned_back"],
	"every": ["disrupted", "costly_disrupted", "hollow", "costly_hollow", "repelled", "loud_failure", "turned_back",
		"ignored", "fell_through"],
}

var _drafts := {}
var _notes: Array[String] = []
var _problems: Array[String] = []


func _init() -> void:
	var check := false
	var validate := false
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--check":
			check = true
		elif arg == "--validate":
			validate = true
	var side: Dictionary = _read_json(SIDECAR)
	var files := _build(side)
	if not _problems.is_empty():
		for problem: String in _problems:
			printerr("PROBLEM: " + problem)
		quit(1)
		return
	for note: String in _notes:
		print("note: " + note)
	var changed := _write(files, check)
	print("%d files, %d %s." % [files.size(), changed, "would change" if check else "changed"])
	var code := 1 if check and changed > 0 else 0
	if validate:
		var data := GameData.load_default()
		var problems := data.validate()
		for problem: String in problems:
			print("validate: " + problem)
		for warning: String in data.warnings():
			print("warning: " + warning)
		print("GameData.validate(): %d problems." % problems.size())
		if not problems.is_empty():
			code = 1
	quit(code)


# ---------------------------------------------------------------- building

func _build(side: Dictionary) -> Dictionary:
	var ignored := _ignored_lines(str(side["ignored_lines"]))
	var beats: Array[Dictionary] = []
	for job: Dictionary in side["jobs"]:
		var parsed := _parse_job(job)
		if parsed.is_empty():
			continue
		beats.append(_beat(job, parsed, ignored, side))
	var finale := _finale(side["finale"])
	var villain: Dictionary = side["villain"].duplicate(true)
	var plot: Dictionary = side["plot"].duplicate(true)
	# Which flags the converted content sets, and which facts it can find and how.
	var flags_set := {}
	var ways := {}
	for beat: Dictionary in beats:
		for slip: Dictionary in beat["slips"]:
			for band: Dictionary in (slip["bands"] as Dictionary).values():
				_note_band(band, flags_set, ways)
			if not (slip["cause"] as Dictionary).is_empty():
				for band: Dictionary in (slip["cause"]["bands"] as Dictionary).values():
					_note_band(band, flags_set, ways)
			for question: Dictionary in slip["interview"]["questions"]:
				_way(ways, str(question["reveals"]), "interview " + str(slip["id"]))
				_way(ways, str(question.get("truth_fact", "")), "interview " + str(slip["id"]))
			for observation: Dictionary in slip["observations"]:
				_way(ways, str(observation["fact"]), "observation " + str(slip["id"]))
	for result: Dictionary in finale["results"]:
		for flag: Variant in result["flags"]:
			flags_set[str(flag)] = true
	for lesson: Dictionary in villain["villain_lessons"]:
		for flag: Variant in lesson["sets"]:
			flags_set[str(flag)] = true
	for agent: Dictionary in villain["agents"]:
		for fact: Variant in agent["if_caught"]["facts"]:
			_way(ways, str(fact), "agent caught")
	# Flags nothing converted yet sets are left out, and said.
	for part: Dictionary in finale["parts"]:
		for field: String in ["removed_by", "weakened_by"]:
			part[field] = _known_flags(part[field], flags_set, "finale part %s %s" % [part["id"], field])
	for beat: Dictionary in beats:
		for field: String in ["requires", "excludes"]:
			beat[field] = _known_flags(beat[field], flags_set, "beat %s %s" % [beat["id"], field])
		for slip: Dictionary in beat["slips"]:
			slip["fell_through"]["requires"] = _known_flags(slip["fell_through"]["requires"], flags_set,
				"slip %s fell_through" % slip["id"])
			if not (slip["cause"] as Dictionary).is_empty():
				slip["cause"]["closes_on"] = _known_flags(slip["cause"]["closes_on"], flags_set,
					"cause of %s closes_on" % slip["id"])
	for lesson: Dictionary in villain["villain_lessons"]:
		for field: String in ["requires", "excludes"]:
			lesson[field] = _known_flags(lesson.get(field, []), flags_set, "lesson %s %s" % [lesson["id"], field])
	# The facts: every fact the content names, by scope.
	var named := {}
	for fact: Variant in plot["tells"]:
		named[str(fact)] = true
	for fact: String in ways:
		named[fact] = true
	for part: Dictionary in finale["parts"]:
		for fact: Variant in part["revealed_by"]:
			named[str(fact)] = true
		for hazard: Dictionary in part["hazards"]:
			named[str(hazard["revealed_by"])] = true
	for beat: Dictionary in beats:
		for slip: Dictionary in beat["slips"]:
			for fact: Variant in slip["disruption"]["facts"]:
				named[str(fact)] = true
			if not (slip["cause"] as Dictionary).is_empty():
				for fact: Variant in slip["cause"]["facts"]:
					named[str(fact)] = true
	var by_scope := {}
	for fact: Dictionary in side["facts"]:
		var id := str(fact["id"])
		if not named.has(id):
			continue
		var kind := str(fact["kind"])
		var found: Array = ways.get(id, [])
		if kind == "key" and _distinct(found) < 2:
			_notes.append("key fact %s has %d way(s); written as supporting until it has a second." % [
				id, _distinct(found)])
			kind = "supporting"
		var record := _fill("fact", {"id": id, "text": fact["text"], "kind": kind, "lands": "notes",
			"place": fact.get("place", ""), "region_place": fact.get("region_place", ""),
			"warns_days": fact.get("warns_days", 0), "writer": {"unlocks": ""}})
		var scope := str(fact["scope"])
		if not by_scope.has(scope):
			by_scope[scope] = []
		by_scope[scope].append(record)
	for id: String in named:
		if not side["facts"].any(func(f: Dictionary) -> bool: return str(f["id"]) == id):
			_problems.append("the content names the fact %s, which the sidecar doesn't have." % id)
	for beat: Dictionary in beats:
		beat["facts"] = by_scope.get(str(beat["id"]), [])
	villain["facts"] = by_scope.get("villain", [])
	for agent: Dictionary in villain["agents"]:
		agent["facts"] = by_scope.get(str(agent["id"]), [])
	villain["format"] = 1
	villain["draft"] = true
	plot["format"] = 1
	plot["draft"] = true
	plot["hall_days"] = _hall_days(side.get("hall_days", {}))
	for day: Dictionary in plot["hall_days"]:
		day["requires"] = _known_flags(day["requires"], flags_set, "hall talk on day %d" % day["day"])
	var files := {}
	files[VILLAIN_DIR + str(villain["id"]) + ".json"] = _fill("villain", villain)
	files[PLOT_DIR + "plot.json"] = _fill("plot", plot)
	files[PLOT_DIR + "facts.json"] = _fill("facts_file", {"format": 1, "plot": plot["id"],
		"facts": by_scope.get("plot", []), "draft": true})
	files[PLOT_DIR + "finale.json"] = _fill("finale", finale)
	for beat: Dictionary in beats:
		files[PLOT_DIR + "beats/" + str(beat["id"]) + ".json"] = _fill("beat", beat)
	return files


func _note_band(band: Dictionary, flags_set: Dictionary, ways: Dictionary) -> void:
	for flag: Variant in band["flags"]:
		flags_set[str(flag)] = true
	for item: Dictionary in band["loot"]:
		_way(ways, str(item["fact"]), "loot " + str(item["id"]))


func _way(ways: Dictionary, fact: String, how: String) -> void:
	if fact.is_empty():
		return
	if not ways.has(fact):
		ways[fact] = []
	ways[fact].append(how)


## Ways counted once each, as the check counts them (a way of finding, by its
## source: one interview, one observation, one loot item, one capture).
func _distinct(found: Array) -> int:
	var seen := {}
	for how: Variant in found:
		seen[str(how)] = true
	return seen.size()


func _known_flags(flags: Array, flags_set: Dictionary, where: String) -> Array:
	var out := []
	for flag: Variant in flags:
		if flags_set.has(str(flag)):
			out.append(str(flag))
		else:
			_notes.append("%s: left out %s, which nothing converted yet sets." % [where, flag])
	return out


func _beat(job: Dictionary, parsed: Dictionary, ignored: Dictionary, side: Dictionary) -> Dictionary:
	var id := str(job["id"])
	var appear: Array = job["appear"]
	var party: Array = job["party"]
	var tags: Array = (job["tags"] as Array) + (job["hidden"] as Array)
	var hazards: Array = []
	for tag: Variant in job["hidden"]:
		hazards.append({"tag": tag, "layer": "main", "revealed_by": ""})
	var fell := int(job.get("fell_through", 0))
	var fell_requires: Array = job.get("fell_through_requires", [])
	var can_fall := fell > 0 or not fell_requires.is_empty()
	var endings: Dictionary = parsed["endings"]
	if can_fall and str(endings.get("fell_through", "")).is_empty():
		_problems.append("%s can fall through but its draft has no Fell through ending." % id)
	var questions: Array = []
	var asked: Dictionary = job.get("questions", {})
	for question: Dictionary in parsed["questions"]:
		var topic := str(question["topic"])
		var meta: Dictionary = asked.get(topic.to_lower(), {})
		var record := {"id": _slug(topic), "topic": topic, "prompt": question["title"], "cost": 1,
			"after_mode": "any", "after_nodes": [], "answer": question["text"],
			"reveals": meta.get("reveals", ""), "conf": meta.get("conf", ""), "truth_fact": meta.get("truth_fact", "")}
		if not str(record["truth_fact"]).is_empty() and not question["lies"]:
			_problems.append("%s: the sidecar gives \"%s\" a truth, but the client doesn't lie there." % [id, topic])
		if not str(question["after"]).is_empty():
			record["after_nodes"] = [_slug(_topic(str(question["after"])))]
		if question["lies"]:
			# The draft's "Press him." is the truth, said when asked pressingly;
			# the lie's own pressing line would never be said (PB82).
			record["lie"] = true
			record["truth"] = question["press"]
			record["pressing"] = ""
			record["gives_pressing"] = true
		questions.append(record)
	for topic: String in asked:
		if not parsed["questions"].any(func(q: Dictionary) -> bool: return str(q["topic"]).to_lower() == topic):
			_problems.append("%s: the sidecar names the question \"%s\", which the draft doesn't ask." % [id, topic])
	var observations: Array = []
	var noticed: Dictionary = job.get("observations", {})
	var waits: Dictionary = job.get("observation_bands", {})
	for topic: String in waits:
		if not parsed["observations"].any(func(o: Dictionary) -> bool: return str(o["topic"]).to_lower() == topic):
			_problems.append("%s: the sidecar's observation_bands name \"%s\", which the draft doesn't have." % [id, topic])
	for observation: Dictionary in parsed["observations"]:
		var topic := str(observation["topic"])
		var bands: Array = []
		if waits.has(topic.to_lower()):
			var group := str(waits[topic.to_lower()])
			bands = BAND_GROUPS.get(group, [group]).duplicate()
		if not noticed.has(topic.to_lower()):
			_problems.append("%s: the draft's answer \"%s\" has no fact in the sidecar." % [id, topic])
		observations.append({"fact": noticed.get(topic.to_lower(), ""), "skill": observation["skill"],
			"level": observation["level"], "mode": "asked", "topic": topic, "line": observation["text"],
			"unnoticed": observation["unnoticed"], "bands": bands})
	for topic: String in noticed:
		if not parsed["observations"].any(func(o: Dictionary) -> bool: return str(o["topic"]).to_lower() == topic):
			_problems.append("%s: the sidecar names the observation \"%s\", which the draft doesn't have." % [id, topic])
	var concern: Dictionary = parsed["concern"]
	var next: Dictionary = parsed["next"]
	if not str(concern.get("undone", "")).is_empty() and str(next.get("undone", "")).is_empty():
		next["undone"] = next.get("unfinished", "")
	var ignored_text := _ignored_for(id, job, next, ignored, parsed)
	var hall: Array = parsed["hall"]
	var bands := {}
	var band_names: Array = PlotContent.BANDS.duplicate()
	if can_fall:
		band_names.append("fell_through")
	var stone := str(job.get("stone_flag", ""))
	var loot := []
	if not stone.is_empty():
		loot = [{"id": "red_stone_" + id.get_slice("_", 1), "name": job.get("stone_item", "A red stone, boxed"),
			"kind": "plot", "fact": "red_stone_draws_creatures", "value": 0}]
	var extra_bands := _band_extras(id, job.get("bands", {}), band_names)
	for name: String in band_names:
		var band := {"flags": [], "awareness": 0, "loot": [], "hall_talk": [], "aftermath": ""}
		if name != "fell_through" and name != "ignored":
			band["hall_talk"] = hall.duplicate(true)
		if job.has("met_flag"):
			band["flags"].append(job["met_flag"])
		if not stone.is_empty() and (name == "disrupted" or name == "costly_disrupted"):
			band["flags"].append(stone)
			band["awareness"] = 5
			band["loot"] = loot.duplicate(true)
		if name == "ignored":
			band["aftermath"] = ignored_text
		var more: Dictionary = extra_bands.get(name, {})
		for flag: Variant in more.get("flags", []):
			if not band["flags"].has(flag):
				band["flags"].append(flag)
		for item: Variant in more.get("loot", []):
			band["loot"].append(item)
		if more.has("awareness"):
			band["awareness"] = more["awareness"]
		if more.has("agent_status"):
			band["agent_status"] = more["agent_status"]
		bands[name] = _fill("band", band)
	var disruption: Dictionary = job.get("disruption", {})
	var cause := {}
	if job.has("cause"):
		var spec: Dictionary = job["cause"]
		if str(concern.get("undone", "")).is_empty():
			_problems.append("%s has a cause but its draft has no \"They got to the cause\" line." % id)
		cause = {"place": job["place"], "region_place": job["region_place"], "rank": spec["rank"], "tags": tags,
			"distance_days": spec["distance"], "road": spec["road"], "condition": disruption,
			"facts": spec["facts"], "closes_on": spec["closes_on"],
			"endings": {"done": str(spec["opening"]) + " " + str(concern.get("undone", "")),
				"driven_off": endings["driven_off"], "went_badly": endings["went_badly"]},
			"harms": parsed["harms"], "next": {"done": next.get("undone", ""), "failure": next.get("failure", "")},
			"bands": {"done": _fill("band", {"flags": [stone], "awareness": 5, "loot": loot}),
				"failed": _fill("band", {})}}
	var slip := {
		"id": id, "client": job["client"], "title": parsed["title"], "client_text": _client_text(job, parsed),
		"claimed_rank": job["claimed"], "party_asked": party[0], "place": job["place"],
		"region_place": job["region_place"], "place_text": job["place_text"], "deadline_days": job["deadline"],
		"distance_days": job["distance"], "fell_through": {"chance": fell, "requires": fell_requires},
		"truth": {"rank": job["rank"], "tags": tags, "road": job["road"], "work_days": job["work"],
			"party_min": party[1], "party_max": party[2], "hazards": hazards},
		"disruption": {"facts": disruption.get("facts", []), "tags": disruption.get("tags", []), "item": ""},
		"interview": {"patience": parsed["patience"], "questions": questions},
		"observations": observations,
		"debrief": {"endings": endings, "harms": parsed["harms"], "concern": concern, "next": next,
			"ignored": {"where": "notice", "who": "", "text": ignored_text}},
		"cause": cause, "bands": bands, "writer": {"voice": parsed["voice"]},
	}
	if job.has("puzzle"):
		# A job's own dispatch puzzle (K-5): written where the default would not do.
		slip["truth"]["puzzle"] = job["puzzle"]
	return {"format": 1, "id": id, "kind": "quest", "entry": "posted",
		"appear": {"days": [appear[0], appear[0]], "after_flag": "", "at_progress_pct": 0},
		"window_days": int(appear[1]) - int(appear[0]) + 1, "requires": job.get("requires", []),
		"excludes": job.get("excludes", []), "facts": [], "slips": [slip], "visit": {}, "draft": true,
		"writer": {"purpose": parsed["going_on"], "notes": "From %s, section %d." % [job["draft"], int(job["number"])],
			"stage": "", "loudness": ""}}


## The sidecar's band additions by band: a key is a band or a BAND_GROUPS
## name; flags and loot add up, awareness and agent status are the last said.
func _band_extras(id: String, spec: Dictionary, band_names: Array) -> Dictionary:
	var out := {}
	for key: String in spec:
		var names: Array = BAND_GROUPS.get(key, [key])
		if not BAND_GROUPS.has(key) and not band_names.has(key):
			_problems.append("%s: the sidecar's bands name %s, which is not a band of this slip." % [id, key])
			continue
		for name: Variant in names:
			if not band_names.has(name):
				continue
			if not out.has(name):
				out[name] = {"flags": [], "loot": []}
			var more: Dictionary = spec[key]
			out[name]["flags"].append_array(more.get("flags", []))
			out[name]["loot"].append_array(more.get("loot", []))
			for field: String in ["awareness", "agent_status"]:
				if more.has(field):
					out[name][field] = more[field]
	return out


func _client_text(job: Dictionary, parsed: Dictionary) -> Variant:
	if not job.has("client_variant"):
		return parsed["client_text"]
	return {"text": parsed["client_text"], "variants": [job["client_variant"]]}


# ---------------------------------------------------------------- ignored lines

func _ignored_lines(path: String) -> Dictionary:
	var out := {}
	var text := FileAccess.get_file_as_string("res://" + path)
	var row := RegEx.create_from_string("^\\| (m\\d_[a-z_]+|w\\d\\d) \\| (.+) \\|$")
	for line: String in text.split("\n"):
		var found := row.search(line)
		if found:
			out[found.get_string(1)] = found.get_string(2)
	return out


## A wave job without a written line takes the shared pattern: where, what,
## and one sentence of its own, from what should happen after a failure
## (`"from": "failure"`, the default) or from the client's opening speech
## (`"from": "client"`).
func _ignored_for(id: String, job: Dictionary, next: Dictionary, ignored: Dictionary, parsed: Dictionary) -> String:
	var key := id if id.begins_with("m") else id.get_slice("_", 0)
	if ignored.has(key):
		return ignored[key]
	if not job.has("ignored"):
		_problems.append("%s has no written ignored line and no pattern in the sidecar." % id)
		return ""
	var pattern: Dictionary = job["ignored"]
	var source := str(parsed["client_text"]) if str(pattern.get("from", "failure")) == "client" \
		else str(next.get("failure", ""))
	var sentences := _sentences(source)
	var index := int(pattern["sentence"]) - 1
	if index < 0 or index >= sentences.size():
		_problems.append("%s: its %s has no sentence %d." % [id, pattern.get("from", "failure"), index + 1])
		return ""
	return "Word from %s: nobody came about %s. %s" % [pattern["where"], pattern["about"], sentences[index]]


func _sentences(text: String) -> Array[String]:
	var out: Array[String] = []
	var regex := RegEx.create_from_string("[^.!?]+[.!?]+")
	for found: RegExMatch in regex.search_all(text):
		out.append(found.get_string().strip_edges())
	return out


# ---------------------------------------------------------------- parsing a job

func _draft(name: String) -> PackedStringArray:
	if not _drafts.has(name):
		var path := DRAFTS + name
		if not FileAccess.file_exists(path):
			_problems.append("no draft %s in %s." % [name, DRAFTS])
			_drafts[name] = PackedStringArray()
		else:
			_drafts[name] = FileAccess.get_file_as_string(path).split("\n")
	return _drafts[name]


## The lines of one numbered job: from its "## N. Title" to the next heading
## of the same or a higher level, or a rule.
func _section(lines: PackedStringArray, number: int) -> Array[String]:
	var out: Array[String] = []
	var inside := false
	var head := "## %d. " % number
	for line: String in lines:
		if line.begins_with(head):
			inside = true
			out.append(line)
			continue
		if inside and (line.begins_with("## ") or line.begins_with("# ") or line == "---"):
			break
		if inside:
			out.append(line)
	return out


func _parse_job(job: Dictionary) -> Dictionary:
	var lines := _section(_draft(str(job["draft"])), int(job["number"]))
	if lines.is_empty():
		_problems.append("%s: no section %d in %s." % [job["id"], job["number"], job["draft"]])
		return {}
	var out := {"title": "", "voice": "", "patience": "", "going_on": "",
		"client_text": "", "questions": [], "observations": [], "endings": {"done": "", "driven_off": "",
		"went_badly": [], "fell_through": "", "turned_back": ""}, "harms": [], "concern": {}, "next": {},
		"hall": []}
	out["title"] = lines[0].substr(lines[0].find(". ") + 2).strip_edges()
	var phase := "interview"
	var blocks: Array = []
	var block: Array = []
	var block_phase := ""
	var ending := RegEx.create_from_string("^- \\*\\*(Done|Driven off|Went badly|Fell through|Turned back):\\*\\* \"(.*)\"(?: \\*Temperament: (.+?)\\.\\*)?$")
	var labelled := RegEx.create_from_string("^- \\*\\*(.+?):\\*\\* \"(.*)\"$")
	for raw: String in lines.slice(1):
		var line := raw.strip_edges(false, true)
		if line.begins_with(">"):
			var body := line.substr(1).strip_edges()
			if _is_title(body) and not block.is_empty():
				blocks.append([block_phase, block])
				block = []
			if block.is_empty():
				block_phase = phase
			block.append(body)
			continue
		if not block.is_empty():
			blocks.append([block_phase, block])
			block = []
		if line.begins_with("*Voice:"):
			out["voice"] = line.trim_prefix("*Voice:").trim_suffix("*").strip_edges()
		elif line.begins_with("*Patience:"):
			out["patience"] = line.trim_prefix("*Patience:").trim_suffix(".*").strip_edges()
		elif line.begins_with("**What is really going on.**"):
			out["going_on"] = line.trim_prefix("**What is really going on.**").strip_edges()
		elif line == "### Interview":
			phase = "interview"
		elif line == "**How it ended**":
			phase = "endings"
		elif line == "**Ways this job hurts people**":
			phase = "harms"
		elif line == "**What is wrong**":
			phase = "concern"
		elif line == "**Answers when asked**":
			phase = "answers"
		elif line == "**What should happen next**":
			phase = "next"
		elif line == "### Hall talk":
			phase = "hall"
		elif phase == "endings" and line.begins_with("- "):
			var found := ending.search(line)
			if not found:
				_problems.append("%s: can't read the ending: %s" % [job["id"], line])
				continue
			var key: String = ENDING_KEYS[found.get_string(1)]
			if key == "went_badly":
				var temper := found.get_string(3).to_lower()
				if not TEMPERS.has(temper):
					_problems.append("%s: went badly has no temperament we know: %s" % [job["id"], temper])
				out["endings"]["went_badly"].append({"temperament": TEMPERS.get(temper, "any"),
					"text": found.get_string(2)})
			else:
				out["endings"][key] = found.get_string(2)
		elif phase == "harms" and line.begins_with("- "):
			out["harms"].append(line.substr(2).strip_edges())
		elif phase == "concern" and line.begins_with("- "):
			var found := labelled.search(line)
			if found and found.get_string(1) == "They only did the job":
				out["concern"]["unfinished"] = found.get_string(2)
			elif found and found.get_string(1) == "They got to the cause":
				out["concern"]["undone"] = found.get_string(2)
			else:
				_problems.append("%s: can't read the concern: %s" % [job["id"], line])
		elif phase == "concern" and line.begins_with("\""):
			out["concern"]["unfinished"] = _unquote(line)
		elif phase == "next" and line.begins_with("- "):
			var found := labelled.search(line)
			if not found:
				_problems.append("%s: can't read what should happen next: %s" % [job["id"], line])
				continue
			var label := found.get_string(1)
			if label.begins_with("After the job is done"):
				out["next"]["unfinished"] = found.get_string(2)
			elif label == "After the cause is dealt with":
				out["next"]["undone"] = found.get_string(2)
			elif label == "After it fails":
				out["next"]["failure"] = found.get_string(2)
			else:
				_problems.append("%s: what should happen next has a label we don't know: %s" % [job["id"], label])
	if not block.is_empty():
		blocks.append([block_phase, block])
	for entry: Array in blocks:
		_read_block(job, out, str(entry[0]), entry[1])
	if str(out["patience"]).is_empty():
		_problems.append("%s has no patience." % job["id"])
	if str(out["client_text"]).is_empty():
		_problems.append("%s has no opening speech." % job["id"])
	return out


func _is_title(body: String) -> bool:
	return body.begins_with("**") and not body.begins_with("**Press him.**") \
		and not body.begins_with("**Sergeant Brew answers.**")


func _read_block(job: Dictionary, out: Dictionary, phase: String, block: Array) -> void:
	var head := RegEx.create_from_string("^\\*\\*(.+?)\\*\\*\\s*(.*)$")
	var found := head.search(str(block[0]))
	if not found:
		_problems.append("%s: a quoted block with no title: %s" % [job["id"], block[0]])
		return
	var title := found.get_string(1).strip_edges()
	var note := found.get_string(2).strip_edges()
	var text := ""
	var unnoticed := ""
	var press := ""
	var pressing := false
	for body: String in block.slice(1):
		if body.begins_with("*(Nobody in the party has it.)*"):
			unnoticed = _unquote(body.trim_prefix("*(Nobody in the party has it.)*"))
		elif body == "**Press him.**":
			pressing = true
		elif pressing:
			press = _join(press, _unquote(body))
		else:
			text = _join(text, _unquote(body))
	if phase == "interview":
		if title.ends_with("comes to the desk."):
			out["client_text"] = text
			return
		if not title.begins_with("Ask "):
			_problems.append("%s: an interview block that isn't a question: %s" % [job["id"], title])
			return
		var after := ""
		var opens := RegEx.create_from_string("Opens after \"([^\"]+)\"").search(note)
		if opens:
			after = opens.get_string(1)
		out["questions"].append({"title": title, "topic": _topic(title), "text": text, "after": after,
			"lies": note.contains("lies."), "press": press})
	elif phase == "concern" or phase == "answers":
		var skill := RegEx.create_from_string("([A-Z][a-z]+(?: handling)?) (\\d)\\.\\)").search(note)
		if not skill:
			_problems.append("%s: the answer \"%s\" names no skill." % [job["id"], title])
			return
		if unnoticed.is_empty():
			_problems.append("%s: the answer \"%s\" has no line for a party without the skill." % [job["id"], title])
		out["observations"].append({"topic": _topic(title), "skill": SKILLS.get(skill.get_string(1).to_lower(), ""),
			"level": int(skill.get_string(2)), "text": text, "unnoticed": unnoticed})
	elif phase == "hall":
		out["hall"].append({"who": title.trim_suffix("."), "text": text})
	else:
		_problems.append("%s: a quoted block where none belongs (%s): %s" % [job["id"], phase, title])


## "Ask about the dog." -> "about the dog"
func _topic(title: String) -> String:
	return title.trim_prefix("Ask ").trim_suffix(".").strip_edges()


func _slug(text: String) -> String:
	var out := ""
	for c: String in text.to_lower():
		out += c if (c >= "a" and c <= "z") or (c >= "0" and c <= "9") else "_"
	while out.contains("__"):
		out = out.replace("__", "_")
	return out.trim_prefix("_").trim_suffix("_")


func _unquote(text: String) -> String:
	var out := text.strip_edges()
	if out.begins_with("\""):
		out = out.substr(1)
	if out.ends_with("\""):
		out = out.substr(0, out.length() - 1)
	return out


func _join(a: String, b: String) -> String:
	return b if a.is_empty() else a + " " + b


# ---------------------------------------------------------------- dated hall talk

## The plot's hall talk for set days (records, 1.4): each "> **Day N. Who.**"
## and the line under it in the draft's section, with the sidecar's
## requires by day.
func _hall_days(spec: Dictionary) -> Array:
	var out := []
	if spec.is_empty():
		return out
	var head := RegEx.create_from_string("^> \\*\\*Day (\\d+)\\. (.+?)\\.\\*\\*$")
	var inside := false
	var day := {}
	for line: String in _draft(str(spec["draft"])):
		if line == "## " + str(spec["section"]):
			inside = true
			continue
		if inside and (line.begins_with("## ") or line == "---"):
			break
		if not inside:
			continue
		var found := head.search(line)
		if found:
			day = {"day": int(found.get_string(1)), "who": found.get_string(2), "text": "",
				"requires": (spec.get("requires", {}) as Dictionary).get(found.get_string(1), []), "excludes": []}
			out.append(day)
		elif not day.is_empty() and line.begins_with("> \""):
			day["text"] = _unquote(line.substr(1))
	if out.is_empty():
		_problems.append("no hall talk for set days in %s, section %s." % [spec["draft"], spec["section"]])
	return out.map(func(d: Dictionary) -> Dictionary: return _fill("hall_day", d))


# ---------------------------------------------------------------- the finale

func _finale(spec: Dictionary) -> Dictionary:
	var lines := _draft(str(spec["draft"]))
	var whole := "\n".join(lines)
	var waves := []
	for wave: Dictionary in spec["waves"]:
		if not whole.contains(str(wave["text_from"])):
			_problems.append("finale: the wave line \"%s\" isn't in the draft." % wave["text_from"])
		waves.append({"id": wave["id"], "name": wave["name"], "text": wave["text_from"]})
	var parts := []
	var report := RegEx.create_from_string("^- \\*\\*(Won|Costly|Lost|Disaster):\\*\\* \"(.*)\"$")
	for part: Dictionary in spec["parts"]:
		var results := {}
		var inside := false
		for line: String in lines:
			if line == "#### " + str(part["heading"]):
				inside = true
				continue
			if inside and (line.begins_with("#### ") or line.begins_with("### ")):
				break
			if inside:
				var found := report.search(line)
				if found:
					results[found.get_string(1).to_lower()] = found.get_string(2)
		if results.size() != 4:
			_problems.append("finale: part \"%s\" has %d reports in the draft, not four." % [part["heading"], results.size()])
		var record: Dictionary = part.duplicate(true)
		record.erase("heading")
		record["name"] = part["heading"]
		record["track"] = "the_night"
		record["results"] = results
		parts.append(record)
	var results_out := []
	for result: Dictionary in spec["results"]:
		var text := ""
		var inside := false
		var said := []
		for line: String in lines:
			if line == "**" + str(result["heading"]) + "**":
				inside = true
				continue
			if inside and not line.begins_with(">"):
				if not said.is_empty():
					break
				continue
			if inside:
				var body := line.substr(1).strip_edges()
				if not body.begins_with("**"):
					said.append(body)
		if said.size() != 2:
			_problems.append("finale: result \"%s\" should be a scene and the guild master's words." % result["heading"])
		else:
			text = "%s %s" % [said[0], said[1]]
		var record: Dictionary = result.duplicate(true)
		record.erase("heading")
		record["text"] = text
		results_out.append(record)
	var out := {"format": 1, "plot": "the_drive", "parts": parts, "waves": waves, "helpers": [],
		"results": results_out, "draft": true}
	# Who brings the night and who reports it (plot P7 brief, PB131).
	for role: String in ["master", "sergeant", "runner"]:
		if spec.has(role):
			out[role] = str(spec[role])
	return out


# ---------------------------------------------------------------- records

## A record of a shape, every field in PlotContent.SHAPES order, defaults for
## what the value leaves out, numbers as whole numbers.
func _fill(shape: String, value: Dictionary) -> Dictionary:
	var spec: Dictionary = PlotContent.SHAPES[shape]
	var out := {}
	for key: String in spec:
		out[key] = _typed(str(spec[key]), value.get(key))
	var optional: Dictionary = PlotContent.OPTIONAL.get(shape, {})
	for key: String in optional:
		if value.has(key):
			out[key] = _typed(str(optional[key]), value[key])
	for extra: String in PlotContent.FILE_EXTRAS:
		if value.has(extra):
			out[extra] = value[extra]
	return out


func _typed(kind: String, value: Variant) -> Variant:
	if kind.begins_with("shape:"):
		return _fill(kind.substr(6), value if value is Dictionary else {})
	if kind.begins_with("list:"):
		var sub := kind.substr(5)
		var out := []
		for item: Variant in (value if value is Array else []):
			out.append(_fill(sub, item) if item is Dictionary and PlotContent.SHAPES.has(sub) else _plain(item))
		return out
	if kind.begins_with("enum:"):
		var options := kind.substr(5).split("|")
		if value == null:
			return "" if options.has("") else options[0]
		return str(value)
	if kind.begins_with("map:"):
		var out := {}
		for key: Variant in (value if value is Dictionary else {}):
			out[key] = _fill(kind.substr(4), value[key])
		return out
	match kind:
		"int0", "int", "pct", "change":
			return 0 if value == null else int(value)
		"int1":
			return 1 if value == null else int(value)
		"bool":
			return false if value == null else bool(value)
		"refs", "texts", "lines", "list", "ranges":
			return [] if value == null else _plain(value)
		"range":
			return [0, 0] if value == null else _plain(value)
		"bands", "cause_bands":
			var out := {}
			for key: Variant in (value if value is Dictionary else {}):
				out[key] = _fill("band", value[key])
			return out
		"cause":
			return {} if value == null or (value as Dictionary).is_empty() else _fill("cause", value)
		"visit", "rumours", "statuses", "changes":
			return {} if value == null else _plain(value)
		"client", "line":
			return "" if value == null else _plain(value)
	return "" if value == null else str(value)


## JSON numbers come in as floats; whole ones go out as ints.
func _plain(value: Variant) -> Variant:
	if value is float and value == floorf(value):
		return int(value)
	if value is Array:
		return (value as Array).map(func(item: Variant) -> Variant: return _plain(item))
	if value is Dictionary:
		var out := {}
		for key: Variant in value:
			out[key] = _plain(value[key])
		return out
	return value


# ---------------------------------------------------------------- files

func _write(files: Dictionary, check: bool) -> int:
	var changed := 0
	var wanted := {}
	for path: String in files:
		wanted[path] = true
		var text := JSON.stringify(files[path], "  ", false) + "\n"
		var old := FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""
		if old == text:
			continue
		changed += 1
		print(("would write " if check else "wrote ") + path)
		if not check:
			DirAccess.make_dir_recursive_absolute(path.get_base_dir())
			var file := FileAccess.open(path, FileAccess.WRITE)
			file.store_string(text)
			file.close()
	var beats := PLOT_DIR + "beats/"
	if DirAccess.dir_exists_absolute(beats):
		for name: String in DirAccess.get_files_at(beats):
			var path := beats + name
			if name.ends_with(".json") and not wanted.has(path):
				changed += 1
				print(("would remove " if check else "removed ") + path)
				if not check:
					DirAccess.remove_absolute(path)
	return changed


func _read_json(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		_problems.append("can't read %s." % path)
		return {}
	return parsed
