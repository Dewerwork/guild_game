extends SceneTree
## The transcript report (dialog direction, stage 0): plays the same eight
## campaigns of four months that the dialog audit read (seeds 3, 7, 11 and
## 21 to 25), each with the random player and with the curious player
## (tools/curious_player.gd), listens in on every exchange in the hall that
## can be overheard, and writes down every line said: in chats, at the desk,
## overheard, and in the story notices. Then it reports, by category of line,
## how much was heard, how much came round three times or more in one
## campaign, how much came from the generic bank, and how much of what is
## written was ever heard; and, for the curious player, when each person
## runs out of fresh lines.
##
##   godot --headless -s tools/transcript_dump.gd --path . -- --report=docs/dialog/transcripts-D0.md
##
## Options, after the "--":
##   --players=random,curious   which players (both by default)
##   --seeds=3,7,11,21,22,23,24,25
##   --months=4
##   --jobs=N                   campaigns played at once (the processors, up to 8)
##   --out=DIR                  where each campaign's transcript goes (a folder
##                              outside the project: user://transcripts by default)
##   --report=PATH              writes the report there too (res:// or a path)
##   --label=TEXT               names the report ("D0 baseline")
##   --report-only              builds the report from the transcripts in --out
##   --one=PLAYER:SEED          plays one campaign (what each process runs)
##
## Every campaign's whole transcript is kept in --out as PLAYER_SEED.txt, to
## be read and graded by hand as the audit was, beside PLAYER_SEED.json.

const RandomPlayer := preload("res://tools/random_player.gd")
const CuriousPlayer := preload("res://tools/curious_player.gd")

const SEEDS: Array[int] = [3, 7, 11, 21, 22, 23, 24, 25]
const PLAYERS: Array[String] = ["random", "curious"]
const MONTHS := 4
const MAX_JOBS := 8
const DEFAULT_OUT := "user://transcripts"

## The audit's categories (the Sheet's "By category"), then the new kinds of
## line the dialog stages add.
const CATEGORIES: Array[String] = [
	"Overheard: gossip", "Gossip, rumours & honesty", "Asides & stage directions",
	"Answers: people & relationships", "Answers: quests", "Kit & pay offers", "Traders",
	"Answers: about themselves", "Clerk's lines", "Overheard: generic scenes", "Openers (what's on their mind)",
	"Debrief", "Work, requests & refusals", "Greetings, goodbyes & excuses", "Overheard: written pair scenes",
	"Quest intake (clients)", "Sign-up", "Staff talk", "Story scenes", "Farewells & last words", "Promises",
	"Advice", "Kin at the desk", "Plot visitors",
	"Replies to what's on their mind", "Plain filler", "Stances", "Links", "Hall glimpses",
	"Turning points", "Questions for the clerk",
]
## A person's chat lines in a window of this many days, of which more than
## half heard before in the campaign, means they have run dry.
const DRY_WINDOW := 14
const DRY_LINES_AT_LEAST := 6

var _dir := ""
var _lines: Array = []
var _meta: Dictionary = {}
var _sim: Simulation = null


func _init() -> void:
	_dir = ProjectSettings.globalize_path("res://")
	quit(_main(OS.get_cmdline_user_args()))


func _main(args: PackedStringArray) -> int:
	var options := _parse(args)
	DirAccess.make_dir_recursive_absolute(_abs(options["out"]))
	if not str(options["one"]).is_empty():
		return _play_one(options)
	if not bool(options["report_only"]):
		var code := _play_all(options)
		if code != 0:
			return code
	var report := build_report(options)
	var path := _abs(options["out"]).path_join("report.md")
	_write(path, report)
	print("The report is in %s." % path)
	if not str(options["report"]).is_empty():
		_write(_abs(options["report"]), report)
		print("And in %s." % options["report"])
	return 0


func _parse(args: PackedStringArray) -> Dictionary:
	var options := {"players": PLAYERS.duplicate(), "seeds": SEEDS.duplicate(), "months": MONTHS,
		"jobs": mini(OS.get_processor_count(), MAX_JOBS), "out": DEFAULT_OUT, "report": "", "label": "",
		"report_only": false, "one": ""}
	for arg: String in args:
		var value := arg.get_slice("=", 1) if arg.contains("=") else ""
		if arg.begins_with("--players="):
			options["players"] = Array(value.split(",", false))
		elif arg.begins_with("--seeds="):
			var seeds: Array = []
			for part: String in value.split(",", false):
				seeds.append(int(part))
			options["seeds"] = seeds
		elif arg.begins_with("--months="):
			options["months"] = int(value)
		elif arg.begins_with("--jobs="):
			options["jobs"] = maxi(1, int(value))
		elif arg.begins_with("--out="):
			options["out"] = value
		elif arg.begins_with("--report="):
			options["report"] = value
		elif arg.begins_with("--label="):
			options["label"] = value
		elif arg == "--report-only":
			options["report_only"] = true
		elif arg.begins_with("--one="):
			options["one"] = value
	return options


func _abs(path: String) -> String:
	if path.begins_with("res://") or path.begins_with("user://"):
		return ProjectSettings.globalize_path(path)
	return path if path.is_absolute_path() else _dir.path_join(path)


func _write(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


# --- Playing every campaign, a process each ---------------------------------------


func _play_all(options: Dictionary) -> int:
	var queue: Array[String] = []
	for player: Variant in options["players"]:
		for seed_value: Variant in options["seeds"]:
			queue.append("%s:%d" % [player, int(seed_value)])
	var running: Array[Dictionary] = []
	var started := Time.get_ticks_msec()
	var failed: Array[String] = []
	print("Playing %d campaigns of %d months, %d at once." % [queue.size(), options["months"], options["jobs"]])
	while not queue.is_empty() or not running.is_empty():
		while not queue.is_empty() and running.size() < int(options["jobs"]):
			running.append(_start(queue.pop_front(), options))
		OS.delay_msec(200)
		for job: Dictionary in running.duplicate():
			_drain(job)
			if OS.is_process_running(int(job["pid"])):
				continue
			_drain(job)
			(job["log"] as FileAccess).close()
			var code := OS.get_process_exit_code(int(job["pid"]))
			running.erase(job)
			print("  %s done after %ds%s." % [job["one"], (Time.get_ticks_msec() - started) / 1000,
				"" if code == 0 else ", and FAILED (see %s)" % job["log_path"]])
			if code != 0:
				failed.append(str(job["one"]))
	if not failed.is_empty():
		print("Campaigns that failed: %s" % ", ".join(PackedStringArray(failed)))
		return 1
	return 0


func _start(one: String, options: Dictionary) -> Dictionary:
	var log_path := _abs(options["out"]).path_join(one.replace(":", "_") + ".log")
	var args := PackedStringArray(["--headless", "--path", _dir, "-s", "res://tools/transcript_dump.gd", "--",
		"--one=" + one, "--months=%d" % int(options["months"]), "--out=" + _abs(options["out"])])
	var process: Dictionary = OS.execute_with_pipe(OS.get_executable_path(), args, false)
	return {"one": one, "pid": int(process.get("pid", -1)), "stdio": process.get("stdio"), "stderr": process.get("stderr"),
		"log": FileAccess.open(log_path, FileAccess.WRITE), "log_path": log_path}


func _drain(job: Dictionary) -> void:
	for key: String in ["stdio", "stderr"]:
		var pipe: FileAccess = job[key]
		if pipe == null:
			continue
		while true:
			var chunk := pipe.get_buffer(65536)
			if chunk.is_empty():
				break
			(job["log"] as FileAccess).store_buffer(chunk)


# --- One campaign -----------------------------------------------------------------


func _play_one(options: Dictionary) -> int:
	var player_name := str(options["one"]).get_slice(":", 0)
	var seed_value := int(str(options["one"]).get_slice(":", 1))
	var data := GameData.load_default()
	data.tuning = data.tuning.with_overrides({"calendar.months_in_campaign": int(options["months"])})
	_sim = Simulation.new(data, seed_value, true)
	_index_lines(_sim)
	var player: RefCounted = CuriousPlayer.new(seed_value) if player_name == "curious" else RandomPlayer.new(seed_value)
	Conversation.listener = _heard
	player.set("on_day_end", _day_end)
	var notices_seen := 0
	while not _sim.campaign_over:
		player.call("play_day", _sim)
		notices_seen = _notices(notices_seen)
	Conversation.listener = Callable()
	var people := {}
	for adventurer: Adventurer in _sim.adventurers:
		people[adventurer.id] = {"name": adventurer.name, "own": _own_lines(adventurer), "cast": _is_cast(data, adventurer.id)}
	var base := _abs(options["out"]).path_join("%s_%d" % [player_name, seed_value])
	var record := {"player": player_name, "seed": seed_value, "months": int(options["months"]), "days": _sim.calendar.day,
		"commit": _commit(), "lines": _lines, "people": people, "written": _written(_sim),
		"misremembered": _misremembered(_sim), "turned": _turned(_sim), "asked_clerk": _asked_clerk(_sim)}
	_write(base + ".json", JSON.stringify(record))
	_write(base + ".txt", _readable(record))
	return 0


## A line said in any conversation.
func _heard(key: String, entry: Dictionary) -> void:
	if _sim == null:
		return
	var speaker := str(entry.get("speaker", ""))
	var player := speaker == "clerk"
	var who := ""
	if key.begins_with("adventurer:") and speaker == "adventurer":
		who = key.trim_prefix("adventurer:")
	var line_id := str(entry.get("line_id", ""))
	var category := "Clerk's lines" if player else _category(key, line_id)
	var source := _source_of(line_id)
	_add(key, category, who if not who.is_empty() else speaker, str(entry.get("name", "")), str(entry.get("text", "")),
		line_id, source)
	var aside := str(entry.get("aside", ""))
	if not aside.is_empty():
		_add(key, "Asides & stage directions", who if not who.is_empty() else speaker, str(entry.get("name", "")), aside,
			line_id + "#aside" if not line_id.is_empty() else "", source)


func _add(key: String, category: String, who: String, name: String, text: String, line_id: String, source: String) -> void:
	if text.strip_edges().is_empty():
		return
	_lines.append({"d": _sim.calendar.day, "k": key, "c": category, "w": who, "n": name, "t": text, "id": line_id, "src": source})


## Before each day ends: every exchange in the hall that can be overheard is
## listened in on, and what was overheard today is written down.
func _day_end(sim: Simulation) -> void:
	var day := sim.calendar.day
	for row: Dictionary in sim.view()["overheard"]:
		if int(row["day"]) == day and not bool(row.get("read", false)):
			sim.overhear(day, int(row["index"]))
	for index: int in range(sim.hall_exchanges.size()):
		var record: Dictionary = sim.overheard.get(Simulation.overheard_key(day, index), {})
		if record.is_empty():
			continue
		var exchange_id := str(record.get("exchange_id", ""))
		var category := "Overheard: gossip" if str(record["interaction"]) == Gossip.EXCHANGE \
			else ("Overheard: written pair scenes" if _meta.get(exchange_id, {}).get("source", "") == "sheet" else "Overheard: generic scenes")
		# A glimpse (dialog D5): one line of narration, counted by its line.
		var glimpse := exchange_id.begins_with("glimpse.")
		if glimpse:
			category = "Hall glimpses"
			exchange_id = exchange_id.get_slice("#", 0)
		for line: Dictionary in record["lines"]:
			# A narrated line (a half-heard rumour) counts as the teller's, the one at "a".
			var who := str(record["b"]) if str(line.get("speaker", "")) == "b" else str(record["a"])
			var source := "exchange_generic" if glimpse else "exchange_" + str(_meta.get(exchange_id, {}).get("source", ""))
			_add("overheard:%d:%d" % [day, index], category, who, str(line.get("name", "")), str(line.get("text", "")),
				exchange_id, source)
			if not str(line.get("aside", "")).is_empty():
				_add("overheard:%d:%d" % [day, index], "Asides & stage directions", who, str(line.get("name", "")),
					str(line["aside"]), exchange_id + "#aside", source)


## Notices that carry lines (a story scene with no choices, a word from the staff).
func _notices(seen: int) -> int:
	var notices: Array = _sim.notices
	if notices.size() < seen:
		seen = 0
	for i: int in range(seen, notices.size()):
		var notice: Dictionary = notices[i]
		var category := "Story scenes" if str(notice.get("type", "")) == "story" else "Staff talk"
		if category == "Story scenes" and _is_turn(str(notice.get("id", "")), "", str(notice.get("title", ""))):
			category = "Turning points"
		for line: Variant in notice.get("lines", []):
			if line is Dictionary:
				_add("notice:" + str(notice.get("type", "")), category, str(notice.get("id", "")),
					str((line as Dictionary).get("name", "")), str((line as Dictionary).get("text", "")), "", "notice")
	return notices.size()


# --- What each line is ---------------------------------------------------------------


## Line id -> {"kind", "topic", "source"}, for the line bank's lines, the
## exchanges and the backstory facts.
func _index_lines(sim: Simulation) -> void:
	for line: Dictionary in sim.line_bank.lines:
		_meta[str(line["id"])] = {"kind": str(line["kind"]), "topic": str(line["topic"]), "source": str(line["source"])}
	for adventurer: Adventurer in sim.adventurers:
		for line: Dictionary in LineBank.voice_lines_of(adventurer):
			_meta[str(line["id"])] = {"kind": str(line["kind"]), "topic": str(line["topic"]), "source": "voice"}
		for fact: Dictionary in adventurer.facts:
			_meta[str(fact["id"])] = {"kind": "answer", "topic": "yourself", "source": "fact"}
	for exchange: Dictionary in sim.exchange_bank.exchanges:
		_meta[str(exchange["id"])] = {"kind": "exchange", "topic": str(exchange["interaction"]), "source": str(exchange["source"])}


## Where a line came from: "generic" for the shared bank and the default
## voice, "sheet" or "voice" for a person's own, "fact" for their backstory,
## "" for a line of a graph.
func _source_of(line_id: String) -> String:
	if line_id.is_empty():
		return ""
	if line_id.begins_with("generic."):
		return "generic"
	return str(_meta.get(line_id, {}).get("source", ""))


static func category_of_line(kind: String, topic: String) -> String:
	match kind:
		"opener":
			return "Openers (what's on their mind)"
		"greeting", "goodbye", "excuse", "not_today":
			return "Greetings, goodbyes & excuses"
		"rumour", "shifty", "overheard":
			return "Gossip, rumours & honesty"
		"aside":
			return "Asides & stage directions"
		"wont_go":
			return "Work, requests & refusals"
		"reply":
			return "Replies to what's on their mind"
		"plain":
			return "Plain filler"
		"stance", "fact":
			return "Stances"
		"link":
			return "Links"
		"glimpse", "fragment":
			return "Hall glimpses"
		"turning":
			return "Turning points"
		"question":
			return "Questions for the clerk"
	var head := topic.get_slice(".", 0)
	match head:
		"keeping", "yourself":
			return "Answers: about themselves"
		"work":
			return "Answers: people & relationships" if topic in ["work.with", "work.not_with"] else "Work, requests & refusals"
		"person", "mediate":
			return "Answers: people & relationships"
		"quest":
			return "Answers: quests"
		"promise":
			return "Promises"
		"advice":
			return "Advice"
		"dodge":
			return "Answers: people & relationships" if topic == "dodge.relationship" else "Answers: about themselves"
	return "Gossip, rumours & honesty"


func _category(key: String, line_id: String) -> String:
	var prefix := key.get_slice(":", 0)
	match prefix:
		"adventurer":
			if line_id.is_empty():
				return "Kit & pay offers"
			var meta: Dictionary = _meta.get(line_id, {})
			if meta.is_empty():
				return "Gossip, rumours & honesty"
			return category_of_line(str(meta["kind"]), str(meta["topic"]))
		"request":
			if _sim != null and str(_sim.request_kinds.get(key.trim_prefix("request:"), "")) == "farewell":
				return "Farewells & last words"
			return "Work, requests & refusals"
		"story":
			var teller := _sim.find_adventurer(key.trim_prefix("story:")) if _sim != null else null
			return "Turning points" if teller != null and _is_turn(teller.id, teller.story_beat, "") else "Story scenes"
		"debrief":
			return "Debrief"
		"intake":
			return "Quest intake (clients)"
		"sign_up":
			return "Sign-up"
		"trade":
			return "Traders"
		"staff":
			return "Staff talk"
		"kin":
			return "Kin at the desk"
		"visit", "passing":
			return "Plot visitors"
	return "Story scenes"


## How many lines are written of each category, by id: the line bank (with
## every voice), the backstory facts and the exchanges.
## How much misremembering there was (Misremember): at the end, the
## memories people held of something they were at, and how many had
## drifted; and the versions of something someone was at that they told the
## clerk, or passed on to others, other than as it was.
func _misremembered(sim: Simulation) -> Dictionary:
	var memories := 0
	var drifted := 0
	for adventurer: Adventurer in sim.adventurers:
		for memory: Dictionary in adventurer.memories:
			var event := sim.events.find(int(memory["event"]))
			if Gossip.is_heard(memory) or event.is_empty():
				continue
			memories += 1
			if not Misremember.changes(sim, adventurer, event).is_empty():
				drifted += 1
	var told_clerk := 0
	var passed_on := 0
	for row: Dictionary in sim.beliefs.rows:
		var event := sim.events.find(int(row["event"]))
		if str(row["how"]) != "gossip" or (row["changes"] as Dictionary).is_empty() or event.is_empty() \
				or not (event["people"] as Dictionary).has(str(row["from"])):
			continue
		if str(row["knower"]) == EventLog.CLERK:
			told_clerk += 1
		else:
			passed_on += 1
	return {"memories": memories, "drifted": drifted, "told_clerk": told_clerk, "passed_on": passed_on}


func _written(sim: Simulation) -> Dictionary:
	var out := {}
	var seen := {}
	var add := func(category: String, id: String) -> void:
		if seen.has(id):
			return
		seen[id] = true
		if not out.has(category):
			out[category] = []
		(out[category] as Array).append(id)
	for line: Dictionary in sim.line_bank.lines:
		add.call(category_of_line(str(line["kind"]), str(line["topic"])), str(line["id"]))
	for adventurer: Adventurer in sim.adventurers:
		for line: Dictionary in LineBank.voice_lines_of(adventurer):
			add.call(category_of_line(str(line["kind"]), str(line["topic"])), str(line["id"]))
		for fact: Dictionary in adventurer.facts:
			add.call("Answers: about themselves", str(fact["id"]))
	for exchange: Dictionary in sim.exchange_bank.exchanges:
		var category := "Overheard: gossip" if str(exchange["interaction"]) == Gossip.EXCHANGE \
			else ("Overheard: written pair scenes" if str(exchange["source"]) == "sheet" else "Overheard: generic scenes")
		add.call(category, str(exchange["id"]))
	for record: Dictionary in sim.data.glimpses:
		for i: int in range((record.get("lines", []) as Array).size()):
			add.call("Hall glimpses", "glimpse.%s.%d" % [record["id"], i])
	return out


## Whether a story beat of theirs, by its id or its title, is a turning point (Turns).
func _is_turn(who_id: String, beat_id: String, title: String) -> bool:
	for turn: Dictionary in _sim.data.turns:
		if str(turn["who"]) == who_id and (str(turn["id"]) == beat_id or (not title.is_empty() and str(turn["title"]) == title)):
			return true
	return false


## The questions asked of the clerk (Questions), by whom, when, and what
## the clerk answered, and whether it came back, in day order.
func _asked_clerk(sim: Simulation) -> Array:
	var out: Array = []
	for adventurer: Adventurer in sim.adventurers:
		for id: Variant in adventurer.asked_clerk:
			var entry: Dictionary = adventurer.asked_clerk[id]
			out.append({"who": adventurer.id, "id": str(id), "day": int(entry["day"]), "answer": str(entry["answer"]),
				"later": int(entry["later"])})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["day"]) < int(b["day"]))
	return out


## The turning points that came (Turns), by whom and when, in day order.
func _turned(sim: Simulation) -> Array:
	var out: Array = []
	for adventurer: Adventurer in sim.adventurers:
		for id: Variant in adventurer.turned:
			out.append({"who": adventurer.id, "id": str(id), "day": int(adventurer.turned[id])})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["day"]) < int(b["day"]))
	return out


func _own_lines(adventurer: Adventurer) -> int:
	return (adventurer.sheet.get("lines", []) as Array).size()


func _is_cast(data: GameData, id: String) -> bool:
	return FileAccess.file_exists("res://data/cast/%s.json" % id)


## The commit the campaigns were played at, and whether files it tracks had
## changes not yet committed (a stage's report is made before its commit).
func _commit() -> String:
	var output: Array = []
	OS.execute("git", PackedStringArray(["-C", _dir, "rev-parse", "--short", "HEAD"]), output, false)
	var commit := str(output[0]).strip_edges() if not output.is_empty() else ""
	var changes: Array = []
	OS.execute("git", PackedStringArray(["-C", _dir, "status", "--porcelain", "--untracked-files=no"]), changes, false)
	if not commit.is_empty() and not changes.is_empty() and not str(changes[0]).strip_edges().is_empty():
		commit += " with changes not yet committed"
	return commit


func _readable(record: Dictionary) -> String:
	var out := PackedStringArray()
	out.append("Transcript: the %s player, seed %d, %d months, %d days, at %s." % [record["player"], record["seed"],
		record["months"], record["days"], record["commit"]])
	var last_key := ""
	var last_day := -1
	for line: Dictionary in record["lines"]:
		if int(line["d"]) != last_day:
			last_day = int(line["d"])
			out.append("")
			out.append("=== Day %d" % last_day)
			last_key = ""
		if str(line["k"]) != last_key:
			last_key = str(line["k"])
			out.append("--- %s" % last_key)
		var tag := str(line["c"]) + ("; " + str(line["id"]) if not str(line["id"]).is_empty() else "")
		out.append("%s: %s    [%s]" % [line["n"] if not str(line["n"]).is_empty() else line["w"], line["t"], tag])
	return "\n".join(out) + "\n"


# --- The report -----------------------------------------------------------------------


func build_report(options: Dictionary) -> String:
	var runs: Array[Dictionary] = []
	for player: Variant in options["players"]:
		for seed_value: Variant in options["seeds"]:
			var path := _abs(options["out"]).path_join("%s_%d.json" % [player, int(seed_value)])
			if not FileAccess.file_exists(path):
				continue
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			if parsed is Dictionary:
				runs.append(parsed)
	var out := PackedStringArray()
	var label := str(options["label"])
	out.append("# Transcript report%s" % (": " + label if not label.is_empty() else ""))
	out.append("")
	if runs.is_empty():
		out.append("No transcripts were found in %s." % options["out"])
		return "\n".join(out) + "\n"
	var seeds := PackedStringArray()
	for seed_value: Variant in options["seeds"]:
		seeds.append(str(int(seed_value)))
	out.append(("Made by `tools/transcript_dump.gd` at commit %s: %d campaigns of %d months, as the dialog audit read " +
		"(seeds %s), each played by the random player and by the curious player (`tools/curious_player.gd`), " +
		"every exchange that could be overheard listened in on. Every line said is counted: in chats, at the desk, " +
		"overheard, and in story notices. A line \"heard 3+ times\" is one whose words came up three times or " +
		"more in the same campaign. \"Generic\" is the shared bank: `data/lines/generic.json`, the default voice " +
		"and `data/lines/exchanges.json`. Whether a line is bad or clunky is not counted here: that is graded " +
		"by hand, from the transcripts the tool keeps.") % [str(runs[0].get("commit", "")), seeds.size(),
		int(runs[0].get("months", MONTHS)), ", ".join(seeds)])
	out.append("")
	out.append_array(_category_table(runs, options))
	out.append_array(_dry_table(runs, "curious"))
	out.append_array(_dry_table(runs, "random"))
	out.append_array(_repeated(runs, "curious"))
	out.append_array(_misremembering_table(runs))
	out.append_array(_turns_table(runs))
	out.append_array(_questions_table(runs))
	return "\n".join(out) + "\n"


## The questions asked of the clerk, by player, over the campaigns: how many
## were asked, answered, met with silence and came back later, and how many
## different ones were asked (dialog D7 on; earlier transcripts have none).
func _questions_table(runs: Array[Dictionary]) -> PackedStringArray:
	var out := PackedStringArray()
	var sums := {}
	var which := {}
	for run: Dictionary in runs:
		if not run.has("asked_clerk"):
			continue
		var player := str(run["player"])
		if not sums.has(player):
			sums[player] = {"asked": 0, "answered": 0, "silence": 0, "later": 0}
			which[player] = {}
		for entry: Dictionary in run["asked_clerk"]:
			sums[player]["asked"] += 1
			sums[player]["answered" if not str(entry["answer"]).is_empty() else "silence"] += 1
			sums[player]["later"] += 1 if int(entry["later"]) >= 0 else 0
			which[player][str(entry["id"])] = true
	if sums.is_empty():
		return out
	out.append("## Questions for the clerk")
	out.append("")
	out.append("Summed over the campaigns: the questions people asked the clerk (`Questions`, `data/questions/`), " +
		"what the clerk did with them, and the answers that came back in a later chat.")
	out.append("")
	out.append("| | Random | Curious |")
	out.append("| --- | ---: | ---: |")
	var labels := {"asked": "Questions asked", "answered": "Answered", "silence": "Met with silence (or left)",
		"later": "Answers that came back later", "different": "Different questions asked"}
	for field: String in ["asked", "answered", "silence", "later", "different"]:
		var row := PackedStringArray([labels[field]])
		for player: String in PLAYERS:
			var value := (which.get(player, {}) as Dictionary).size() if field == "different" \
				else int((sums.get(player, {}) as Dictionary).get(field, 0))
			row.append(str(value))
		out.append("| " + " | ".join(row) + " |")
	out.append("")
	return out


## The turning points that came, by player, over the campaigns, and the lines
## said afterwards in their new words (dialog D6 on; earlier transcripts
## have none).
func _turns_table(runs: Array[Dictionary]) -> PackedStringArray:
	var out := PackedStringArray()
	var sums := {}
	var which := {}
	for run: Dictionary in runs:
		if not run.has("turned"):
			continue
		var player := str(run["player"])
		if not sums.has(player):
			sums[player] = {"came": 0, "new_words": 0}
		sums[player]["came"] += (run["turned"] as Array).size()
		for turn: Dictionary in run["turned"]:
			var counts: Dictionary = which.get(str(turn["id"]), {})
			counts[player] = int(counts.get(player, 0)) + 1
			which[str(turn["id"])] = counts
		for line: Dictionary in run["lines"]:
			if str(line["id"]).contains("@"):
				sums[player]["new_words"] += 1
	if sums.is_empty():
		return out
	out.append("## Turning points")
	out.append("")
	out.append("Summed over the campaigns: the turning points that came (`Turns`, `data/turns/`), and the lines said " +
		"afterwards in their new words, in place of the lines they replaced.")
	out.append("")
	out.append("| | Random | Curious |")
	out.append("| --- | ---: | ---: |")
	var labels := {"came": "Turning points that came", "new_words": "Lines said in their new words"}
	for field: String in ["came", "new_words"]:
		var row := PackedStringArray([labels[field]])
		for player: String in PLAYERS:
			row.append(str(int((sums.get(player, {}) as Dictionary).get(field, 0))))
		out.append("| " + " | ".join(row) + " |")
	out.append("")
	if not which.is_empty():
		var ids := which.keys()
		ids.sort()
		out.append("Campaigns each came in (random, curious):")
		out.append("")
		for id: Variant in ids:
			var counts: Dictionary = which[id]
			out.append("- `%s`: %d, %d" % [id, int(counts.get("random", 0)), int(counts.get("curious", 0))])
		out.append("")
	return out


## How much people misremembered, by player, over the campaigns (from the
## misremembering pull request on; earlier transcripts have none).
func _misremembering_table(runs: Array[Dictionary]) -> PackedStringArray:
	var out := PackedStringArray()
	var sums := {}
	for run: Dictionary in runs:
		if not run.has("misremembered"):
			continue
		var player := str(run["player"])
		if not sums.has(player):
			sums[player] = {"memories": 0, "drifted": 0, "told_clerk": 0, "passed_on": 0}
		for field: Variant in sums[player]:
			sums[player][field] += int((run["misremembered"] as Dictionary).get(field, 0))
	if sums.is_empty():
		return out
	out.append("## Misremembering")
	out.append("")
	out.append("Summed over the campaigns: the memories people held at the end of something they were at, and how many " +
		"had drifted with them (`Misremember`); and the accounts of something someone was at that they told the clerk, " +
		"or passed on to someone else, in a version other than how it went.")
	out.append("")
	out.append("| | Random | Curious |")
	out.append("| --- | ---: | ---: |")
	var labels := {"memories": "Memories of something they were at", "drifted": "Drifted with them",
		"told_clerk": "Told the clerk in their version", "passed_on": "Passed on in their version"}
	for field: String in ["memories", "drifted", "told_clerk", "passed_on"]:
		var row := PackedStringArray([labels[field]])
		for player: String in PLAYERS:
			row.append(str(int((sums.get(player, {}) as Dictionary).get(field, 0))))
		out.append("| " + " | ".join(row) + " |")
	out.append("")
	return out


func _category_table(runs: Array[Dictionary], options: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	out.append("## By category")
	out.append("")
	out.append("| Category | Random: heard | 3+ times | generic | Curious: heard | 3+ times | generic | Written | Written heard |")
	out.append("| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |")
	var stats := {}
	var heard_ids := {}
	var written := {}
	for run: Dictionary in runs:
		var player := str(run["player"])
		var counts := {}
		for line: Dictionary in run["lines"]:
			counts[str(line["t"])] = int(counts.get(str(line["t"]), 0)) + 1
		for line: Dictionary in run["lines"]:
			var category := str(line["c"])
			var key := "%s|%s" % [player, category]
			if not stats.has(key):
				stats[key] = {"heard": 0, "thrice": 0, "generic": 0}
			stats[key]["heard"] += 1
			if int(counts[str(line["t"])]) >= 3:
				stats[key]["thrice"] += 1
			if str(line["src"]) in ["generic", "exchange_generic"] or str(line["id"]).begins_with("generic."):
				stats[key]["generic"] += 1
			if not str(line["id"]).is_empty():
				heard_ids[str(line["id"]).trim_suffix("#aside")] = true
		for category: Variant in run.get("written", {}):
			if not written.has(category):
				written[category] = {}
			for id: Variant in run["written"][category]:
				written[category][str(id)] = true
	var totals := {}
	for category: String in CATEGORIES:
		var row := PackedStringArray([category])
		var any := false
		for player: String in PLAYERS:
			var cell: Dictionary = stats.get("%s|%s" % [player, category], {"heard": 0, "thrice": 0, "generic": 0})
			var heard := int(cell["heard"])
			any = any or heard > 0
			row.append(str(heard))
			row.append(_percent(int(cell["thrice"]), heard))
			row.append(_percent(int(cell["generic"]), heard) if category != "Clerk's lines" else "")
			if not totals.has(player):
				totals[player] = {"heard": 0, "thrice": 0, "generic": 0}
			for field: String in ["heard", "thrice", "generic"]:
				totals[player][field] += int(cell[field])
		var ids: Dictionary = written.get(category, {})
		var heard_of := 0
		for id: Variant in ids:
			if heard_ids.has(str(id)):
				heard_of += 1
		row.append(str(ids.size()) if not ids.is_empty() else "")
		row.append(_percent(heard_of, ids.size()) if not ids.is_empty() else "")
		any = any or not ids.is_empty()
		if any:
			out.append("| " + " | ".join(row) + " |")
	var total_row := PackedStringArray(["**All lines**"])
	for player: String in PLAYERS:
		var cell: Dictionary = totals.get(player, {"heard": 0, "thrice": 0, "generic": 0})
		total_row.append_array([str(cell["heard"]), _percent(int(cell["thrice"]), int(cell["heard"])),
			_percent(int(cell["generic"]), int(cell["heard"]))])
	total_row.append_array(["", ""])
	out.append("| " + " | ".join(total_row) + " |")
	out.append("")
	return out


## For one player: each person they chatted with, their chat lines heard
## over the campaigns, how many were fresh (words not heard from them before
## in that campaign), fresh lines by month, and the day they ran dry.
func _dry_table(runs: Array[Dictionary], player: String) -> PackedStringArray:
	var out := PackedStringArray()
	var people := {}
	var names := {}
	var own := {}
	var cast := {}
	var played := 0
	for run: Dictionary in runs:
		if str(run["player"]) != player:
			continue
		played += 1
		var by_person := {}
		for line: Dictionary in run["lines"]:
			if not str(line["k"]).begins_with("adventurer:") or str(line["w"]).is_empty() or str(line["w"]) == "clerk" \
					or str(line["c"]) == "Asides & stage directions":
				continue
			var who := str(line["w"])
			if not by_person.has(who):
				by_person[who] = []
			(by_person[who] as Array).append(line)
		for who: Variant in by_person:
			var info: Dictionary = (run["people"] as Dictionary).get(who, {})
			names[who] = str(info.get("name", who))
			own[who] = int(info.get("own", 0))
			cast[who] = bool(info.get("cast", false))
			if not people.has(who):
				people[who] = {"heard": 0, "fresh": 0, "months": [0, 0, 0, 0, 0, 0, 0, 0], "dry": [], "runs": 0}
			var row: Dictionary = people[who]
			row["runs"] += 1
			var said := {}
			var window: Array = []
			var dry_day := -1
			for line: Dictionary in by_person[who]:
				var day := int(line["d"])
				var fresh := not said.has(str(line["t"]))
				said[str(line["t"])] = true
				row["heard"] += 1
				if fresh:
					row["fresh"] += 1
					var month := clampi(floori((day - 1) / 28.0), 0, 7)
					row["months"][month] += 1
				window.append({"d": day, "fresh": fresh})
				while not window.is_empty() and day - int(window[0]["d"]) >= DRY_WINDOW:
					window.pop_front()
				if dry_day < 0 and window.size() >= DRY_LINES_AT_LEAST:
					var repeats := window.filter(func(entry: Dictionary) -> bool: return not entry["fresh"]).size()
					if repeats * 2 > window.size():
						dry_day = day
			(row["dry"] as Array).append(dry_day)
	if people.is_empty():
		return out
	out.append("## Running dry: the %s player" % player)
	out.append("")
	out.append(("Each person's lines in chats over the %d campaigns: heard, fresh (words not heard from them before in " +
		"that campaign), fresh lines by month, and the day they ran dry: the first day on which more than half of their " +
		"lines in the %d days before were ones heard already (at least %d lines), as the median over the campaigns " +
		"where it happened, with how many of the campaigns that was.") % [played, DRY_WINDOW, DRY_LINES_AT_LEAST])
	out.append("")
	out.append("| Person | Own lines | Heard | Fresh | Fresh, months 1 / 2 / 3 / 4 | Ran dry (day) |")
	out.append("| --- | ---: | ---: | ---: | --- | --- |")
	var ids := people.keys()
	ids.sort_custom(func(a: Variant, b: Variant) -> bool:
		if bool(cast.get(a, false)) != bool(cast.get(b, false)):
			return bool(cast.get(a, false))
		return int(people[a]["heard"]) > int(people[b]["heard"]))
	for who: Variant in ids:
		var row: Dictionary = people[who]
		var days: Array = (row["dry"] as Array).filter(func(day: int) -> bool: return day >= 0)
		days.sort()
		var dry := "never" if days.is_empty() else "%d (%d of %d)" % [days[floori(days.size() / 2.0)], days.size(), int(row["runs"])]
		var months := PackedStringArray()
		for m: int in range(4):
			months.append(str(row["months"][m]))
		out.append("| %s%s | %d | %d | %s | %s | %s |" % [names[who], "" if cast.get(who, false) else " (generated)", own[who],
			row["heard"], _percent(int(row["fresh"]), int(row["heard"])), " / ".join(months), dry])
	out.append("")
	return out


## The lines heard most often in one campaign, by this player.
func _repeated(runs: Array[Dictionary], player: String) -> PackedStringArray:
	var out := PackedStringArray()
	var most := {}
	for run: Dictionary in runs:
		if str(run["player"]) != player:
			continue
		var counts := {}
		for line: Dictionary in run["lines"]:
			if str(line["c"]) == "Clerk's lines":
				continue
			var key := "%s|%s" % [line["c"], line["t"]]
			counts[key] = int(counts.get(key, 0)) + 1
		for key: Variant in counts:
			most[key] = maxi(int(most.get(key, 0)), int(counts[key]))
	if most.is_empty():
		return out
	var keys := most.keys()
	keys.sort_custom(func(a: Variant, b: Variant) -> bool: return int(most[a]) > int(most[b]) if most[a] != most[b] else str(a) < str(b))
	out.append("## Said most often in one campaign: the %s player" % player)
	out.append("")
	out.append("| Times | Category | Line |")
	out.append("| ---: | --- | --- |")
	for key: Variant in keys.slice(0, 25):
		out.append("| %d | %s | %s |" % [most[key], str(key).get_slice("|", 0), str(key).get_slice("|", 1).replace("|", "/")])
	out.append("")
	return out


static func _percent(part: int, whole: int) -> String:
	return "" if whole <= 0 else "%d%%" % roundi(100.0 * part / whole)
