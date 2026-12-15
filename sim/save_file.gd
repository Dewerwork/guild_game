class_name SaveFile
extends RefCounted
## A saved campaign as a file (architecture 2.7): a short header anyone can
## read, then the game's state (Simulation.snapshot()) and the screen's, as
## Godot's own binary values, compressed. Never a resource, which could
## carry a script.
##
##   "GUILDSAVE"            9 bytes
##   header length          4 bytes
##   header                 JSON: version, seed, day, fingerprint, raw_size,
##                          sha256 (of the body as stored)
##   body                   {"game": ..., "screen": ...}, var_to_bytes,
##                          Zstandard
##
## The fingerprint says which content the save was made with. Content that
## has changed since loads with a warning; content the save uses that is no
## longer there refuses the load, naming what is missing. A save from an
## older version of this format is brought up to date one version at a time
## (STEPS); one from a newer version is refused.

const MAGIC := "GUILDSAVE"
## The version of this format. Add a step to steps() whenever it changes.
const VERSION := 17
const PATH := "user://campaign.save"
const CHANGED_CONTENT := "The game's content has changed since this was saved. It will load, but edited numbers and rules apply from here on, so things may not go as they would have."


## A campaign as bytes. game is Simulation.snapshot(); screen is whatever the
## screen keeps (its layout, unread notices); fingerprint is of the content.
static func pack(game: Dictionary, screen: Dictionary, content_fingerprint: String) -> PackedByteArray:
	var raw := var_to_bytes({"game": game, "screen": screen})
	var body := raw.compress(FileAccess.COMPRESSION_ZSTD)
	var header := JSON.stringify({"version": VERSION, "seed": str(game.get("rng_seed", 0)),
		"day": int((game.get("calendar", {}) as Dictionary).get("day", 0)), "fingerprint": content_fingerprint,
		"raw_size": raw.size(), "sha256": _sha256(body)}).to_utf8_buffer()
	var out := MAGIC.to_ascii_buffer()
	var length := PackedByteArray()
	length.resize(4)
	length.encode_u32(0, header.size())
	out.append_array(length)
	out.append_array(header)
	out.append_array(body)
	return out


## The header of a save: {"ok": true, "version", "seed", "day",
## "fingerprint", ...}, or {"ok": false, "error": why, in plain words}.
static func header_of(bytes: PackedByteArray) -> Dictionary:
	var start := MAGIC.length() + 4
	if bytes.size() < start or bytes.slice(0, MAGIC.length()).get_string_from_ascii() != MAGIC:
		return {"ok": false, "error": "This is not a saved campaign."}
	var length := bytes.decode_u32(MAGIC.length())
	if start + length > bytes.size():
		return {"ok": false, "error": "The saved campaign is damaged: it is cut short."}
	var json := JSON.new()
	if json.parse(bytes.slice(start, start + length).get_string_from_utf8()) != OK or not json.data is Dictionary:
		return {"ok": false, "error": "The saved campaign is damaged: its first lines cannot be read."}
	var header: Dictionary = json.data
	header["ok"] = true
	header["version"] = int(header.get("version", 0))
	header["day"] = int(header.get("day", 0))
	header["body_at"] = start + length
	return header


## A campaign from bytes: {"ok": true, "game", "screen", "header",
## "warning"}, or {"ok": false, "error"}. warning is "" unless the content's
## fingerprint differs from the one given.
static func unpack(bytes: PackedByteArray, content_fingerprint: String) -> Dictionary:
	var header := header_of(bytes)
	if not header["ok"]:
		return header
	if int(header["version"]) > VERSION:
		return {"ok": false, "error": "This campaign was saved by a newer version of the game (save format %d; this game reads up to %d)." % [
			header["version"], VERSION]}
	var body := bytes.slice(int(header["body_at"]))
	if _sha256(body) != str(header.get("sha256", "")):
		return {"ok": false, "error": "The saved campaign is damaged: what it holds does not match its own tally."}
	var raw := body.decompress(int(header.get("raw_size", 0)), FileAccess.COMPRESSION_ZSTD)
	var value: Variant = bytes_to_var(raw)
	if not value is Dictionary or not (value as Dictionary).get("game") is Dictionary:
		return {"ok": false, "error": "The saved campaign is damaged: it holds no game."}
	var upgraded := upgrade(value, int(header["version"]), VERSION, steps())
	if not upgraded["ok"]:
		return upgraded
	var saved: Dictionary = upgraded["saved"]
	return {"ok": true, "game": saved["game"], "screen": saved.get("screen", {}), "header": header,
		"warning": "" if str(header.get("fingerprint", "")) == content_fingerprint else CHANGED_CONTENT}


## The steps that bring an older save up to date: version -> a function
## taking and returning {"game", "screen"} at the next version.
static func steps() -> Dictionary:
	return {1: _from_1, 2: _from_2, 3: _from_3, 4: _from_4, 5: _from_5, 6: _from_6, 7: _from_7, 8: _from_8,
		9: _from_9, 10: _from_10, 11: _from_11, 12: _from_12, 13: _from_13, 14: _from_14, 15: _from_15,
		16: _from_16}


## Version 1 kept copies of what the Journal and the runs already hold: the
## yard log (once for the guild, once on each file), who was asked to make up
## with whom, the exchanges overheard, and the days each person was tested.
## Version 2 looks them up instead. Version 1 also left the result out of the
## clerk's file line for an exam ("sat the D exam: {result}."); it is filled
## here from the exam's event.
static func _from_1(saved: Dictionary) -> Dictionary:
	var game: Dictionary = saved["game"]
	for gone: String in ["yard_log", "mediated_on", "heard_exchanges"]:
		game.erase(gone)
	for adventurer: Dictionary in game.get("adventurers", []):
		adventurer.erase("yard_log")
		adventurer.erase("test_days")
	var events: Array = (game.get("events", {}) as Dictionary).get("events", [])
	for entry: Dictionary in (game.get("knowledge", {}) as Dictionary).get("entries", []):
		if not str(entry.get("words", "")).contains("{result}"):
			continue
		for event_id: Variant in entry.get("events", []):
			if int(event_id) >= 1 and int(event_id) <= events.size():
				var facts: Dictionary = (events[int(event_id) - 1] as Dictionary).get("facts", {})
				entry["words"] = str(entry["words"]).replace("{result}", str(facts.get("result", "")))
	return saved


## Version 2 kept an adventurer's story flags as story_flags. Everyone's are
## flags now (Person).
static func _from_2(saved: Dictionary) -> Dictionary:
	for adventurer: Dictionary in (saved["game"] as Dictionary).get("adventurers", []):
		if adventurer.has("story_flags"):
			adventurer["flags"] = adventurer["story_flags"]
			adventurer.erase("story_flags")
	return saved


## Version 3 kept on each event whether the clerk knew of it when it was
## written. That is the clerk's knowledge to answer (ClerkKnowledge), and it
## went stale when the clerk heard of the event later, so it is dropped.
static func _from_3(saved: Dictionary) -> Dictionary:
	for event: Dictionary in ((saved["game"] as Dictionary).get("events", {}) as Dictionary).get("events", []):
		event.erase("clerk_knows")
	return saved


## Version 4 kept the clerk's side inside the truth: each condition said
## whether it was on the clerk's file (known) and whether the file could name
## it (named), and each memory whether the clerk had been told of it. All
## three are the clerk's knowledge now, and each condition says whose it is
## (holder). An exam on file no longer repeats its hidden margin, nor a
## reading the true rank it was taken at; nothing read either.
static func _from_4(saved: Dictionary) -> Dictionary:
	var game: Dictionary = saved["game"]
	var knowledge: Dictionary = game.get("knowledge", {})
	var on_file: Dictionary = knowledge.get("conditions_on_file", {})
	var unnamed: Dictionary = knowledge.get("conditions_unnamed", {})
	for adventurer: Dictionary in game.get("adventurers", []):
		var holder := str(adventurer.get("id", ""))
		for cond: Dictionary in adventurer.get("conditions", []):
			cond["holder"] = holder
			for pair: Array in [["known", true, on_file], ["named", false, unnamed]]:
				if cond.has(pair[0]) and bool(cond[pair[0]]) == bool(pair[1]):
					if not (pair[2] as Dictionary).has(holder):
						(pair[2] as Dictionary)[holder] = {}
					(pair[2] as Dictionary)[holder][int(cond["uid"])] = true
				cond.erase(pair[0])
		var told := {}
		for memory: Dictionary in adventurer.get("memories", []):
			if bool(memory.get("told_clerk", false)):
				told[int(memory["event"])] = true
			memory.erase("told_clerk")
		if not told.is_empty():
			var all_told: Dictionary = knowledge.get("memories_told", {})
			all_told[holder] = told
			knowledge["memories_told"] = all_told
		for exam: Dictionary in adventurer.get("exams", []):
			exam.erase("margin")
		for reading: Dictionary in adventurer.get("readings", []):
			reading.erase("rank_at")
	knowledge["conditions_on_file"] = on_file
	knowledge["conditions_unnamed"] = unnamed
	game["knowledge"] = knowledge
	return saved


## Version 5 had no beliefs. Hall news is rebuilt from the Journal: everyone
## an event lists as in the hall knows of it by hearsay, from that day. What
## a party shaded at a debrief before the save is not rebuilt: who said it
## was not kept. The truth and what was said are still on the party.
static func _from_5(saved: Dictionary) -> Dictionary:
	var game: Dictionary = saved["game"]
	var rows: Array = []
	for event: Dictionary in (game.get("events", {}) as Dictionary).get("events", []):
		for id: Variant in event["people"]:
			if str(event["people"][id]) == "in_hall":
				rows.append({"knower": str(id), "event": int(event["id"]), "how": "hearsay", "from": "",
					"day": int(event["day"]), "changes": {}, "truth": {}})
	game["beliefs"] = {"rows": rows, "unreal": []}
	return saved


## Version 6 had no fading losses on people and no marks against the clerk:
## nobody had caught the clerk out, so nothing is owed and nothing counted.
static func _from_6(saved: Dictionary) -> Dictionary:
	var game: Dictionary = saved["game"]
	for record: Variant in game.get("adventurers", []):
		(record as Dictionary)["owed_back"] = {}
	for record: Variant in (game.get("staff", {}) as Dictionary).values():
		(record as Dictionary)["owed_back"] = {}
	game["marks_against"] = 0
	return saved


## Version 7 had no career: no reviews yet, so no good reviews counted toward a
## promotion and no warnings standing. The rank is as it was.
static func _from_7(saved: Dictionary) -> Dictionary:
	var game: Dictionary = saved["game"]
	game["good_reviews"] = 0
	game["warnings"] = 0
	game["reviews"] = []
	return saved


## Version 8 had no town. Nothing is added here: a save with no town gains,
## on the load, the town a new campaign on its seed has (Simulation.from_save,
## TownMaker), and its ties' feelings with it.
static func _from_8(saved: Dictionary) -> Dictionary:
	return saved


## Where the names changed after a save was written are listed, old and new,
## with the texts that keep an old name.
const RENAMED_PATH := "res://data/renamed.json"


## Version 9 kept the names of before 3 December (data/renamed.json), as ids
## and in words already written: the staff record and every key, action and
## run that names the Warden, and the papers she signed. Each is renamed where
## it stands, keys in their order.
static func _from_9(saved: Dictionary) -> Dictionary:
	var table: Dictionary = GameData.read_json(RENAMED_PATH)["from_9"]
	return _renamed(saved, table["renamed"], table["kept"])


## A saved value with each [old, new] pair applied to every key and string in
## it, in order, leaving the kept texts alone. Changed in place so that typed
## arrays and dictionaries keep their types.
static func _renamed(value: Variant, pairs: Array, kept: Array) -> Variant:
	match typeof(value):
		TYPE_STRING:
			return _renamed_text(value, pairs, kept)
		TYPE_STRING_NAME:
			return StringName(_renamed_text(str(value), pairs, kept))
		TYPE_DICTIONARY:
			var dict: Dictionary = value
			var keys := dict.keys()
			var values := dict.values()
			dict.clear()
			for i: int in keys.size():
				dict[_renamed(keys[i], pairs, kept)] = _renamed(values[i], pairs, kept)
			return dict
		TYPE_ARRAY:
			var list: Array = value
			for i: int in list.size():
				list[i] = _renamed(list[i], pairs, kept)
			return list
		TYPE_PACKED_STRING_ARRAY:
			var strings: PackedStringArray = value
			for i: int in strings.size():
				strings[i] = _renamed_text(strings[i], pairs, kept)
			return strings
	return value


static func _renamed_text(text: String, pairs: Array, kept: Array) -> String:
	var touched := false
	for pair: Array in pairs:
		if text.contains(str(pair[0])):
			touched = true
			break
	if not touched:
		return text
	var out := text
	for i: int in kept.size():
		out = out.replace(str(kept[i]), "\u0001%d\u0001" % i)
	for pair: Array in pairs:
		out = out.replace(str(pair[0]), str(pair[1]))
	for i: int in kept.size():
		out = out.replace("\u0001%d\u0001" % i, str(kept[i]))
	return out


## Version 10 had no clients as people: nobody at the desk greeted the clerk
## by how their last job went.
static func _from_10(saved: Dictionary) -> Dictionary:
	var quests: Dictionary = (saved["game"] as Dictionary).get("quests", {})
	for key: Variant in quests:
		(quests[key] as Dictionary)["client_greeting"] = ""
	return saved


## Version 11 had no downtime (town-build-brief 9.8): nobody had a third of
## a day's training or rest put by, tended their kit or owed anyone in town.
## Tastes are left out, so each keeps those on their sheet, as an adventurer
## in a new campaign does.
static func _from_11(saved: Dictionary) -> Dictionary:
	var game: Dictionary = saved["game"]
	for adventurer: Dictionary in game.get("adventurers", []):
		adventurer["town_thirds"] = {}
		adventurer["kit_tended_day"] = 0
		adventurer["debts"] = []
	for group: String in ["staff", "town"]:
		for record: Variant in (game.get(group, {}) as Dictionary).values():
			(record as Dictionary)["debts"] = []
	return saved


## Version 12 had no advice (town-build-brief 11): nobody holds any.
static func _from_12(saved: Dictionary) -> Dictionary:
	for adventurer: Dictionary in (saved["game"] as Dictionary).get("adventurers", []):
		adventurer["advice"] = {}
	return saved


## Version 13 had nobody come to the desk about a death (town-build-brief 12).
static func _from_13(saved: Dictionary) -> Dictionary:
	(saved["game"] as Dictionary)["kin_visits"] = {}
	return saved


## Version 14 kept no town's figure at a month's end (town-build-brief 13.5).
static func _from_14(saved: Dictionary) -> Dictionary:
	(saved["game"] as Dictionary)["town_figures"] = []
	return saved


## Version 15 had no plots (plot build brief, 11.6): no plot has started and
## no place has fallen, which is what a save with neither holds.
static func _from_15(saved: Dictionary) -> Dictionary:
	return saved


## Version 16 had no skill levels and no clerk's view of them (dispatch
## puzzle brief, K0): an adventurer loads from their sheet, which gives both,
## and a field the save lacks keeps what the sheet gave.
static func _from_16(saved: Dictionary) -> Dictionary:
	return saved


## Runs a save through each step from one version to another.
static func upgrade(saved: Dictionary, from: int, to: int, with_steps: Dictionary) -> Dictionary:
	var out := saved
	for version: int in range(from, to):
		if not with_steps.has(version):
			return {"ok": false, "error": "This campaign was saved in an old format (%d) that this game can no longer read." % version}
		out = (with_steps[version] as Callable).call(out)
	return {"ok": true, "saved": out}


## What a saved game uses that the content no longer has, in plain words;
## empty when it can be loaded.
static func missing(game: Dictionary, data: GameData) -> Array[String]:
	var out: Array[String] = []
	PlotVisits.ready(data)  # a visitor's talk is in a graph made from the content
	for record: Dictionary in game.get("adventurers", []):
		var id := str(record.get("id", ""))
		var from := str(record.get("sheet_from", ""))
		if from.is_empty() and data.adventurer_def(id).is_empty():
			out.append("the adventurer %s" % id)
		elif not from.is_empty() and str((data.staff_def(from).get("returning", {}) as Dictionary).get("id", "")) != id:
			out.append("the adventurer %s, from %s's record" % [id, from])
		for cond: Dictionary in record.get("conditions", []):
			if data.condition_def(str(cond.get("id", ""))).is_empty():
				out.append("the condition %s, which %s has" % [cond.get("id", ""), id])
	var quests: Dictionary = game.get("quests", {})
	for key: Variant in quests:
		var def_id := str((quests[key] as Dictionary).get("def_id", ""))
		# A plot job is its slip; a request of the guild's own is the save's own.
		if Causes.is_request(def_id) or (Quest.is_plot_def(def_id) and not PlotDesk.slip_for(data, def_id).is_empty()):
			continue
		if data.quest_def(def_id).is_empty():
			out.append("the quest %s" % (quests[key] as Dictionary).get("def_id", key))
	var staff: Dictionary = game.get("staff", {})
	for key: Variant in staff:
		if not (staff[key] as Dictionary).has("record") and data.staff_def(str(key)).is_empty():
			out.append("the member of staff %s" % key)
	var town: Dictionary = game.get("town", {})
	for key: Variant in town:
		if ((town[key] as Dictionary).get("made", {}) as Dictionary).is_empty() and data.townsperson_def(str(key)).is_empty():
			out.append("the townsperson %s" % key)
	for record: Dictionary in game.get("traders", []):
		if data.trader_def(str(record.get("id", ""))).is_empty():
			out.append("the tradesperson %s" % record.get("id", ""))
		for row: Dictionary in record.get("stock", []):
			if data.item_def(str(row.get("item", ""))).is_empty():
				out.append("the item %s, which a tradesperson brought" % row.get("item", ""))
	for row: Dictionary in game.get("armoury", []):
		if data.item_def(str(row.get("item", ""))).is_empty():
			out.append("the item %s, in the stores" % row.get("item", ""))
	for row: Dictionary in game.get("furnishings", []):
		if not data.furnishings.has(str(row.get("id", ""))):
			out.append("the furnishing %s" % row.get("id", ""))
	for id: Variant in game.get("fixtures_bought", []):
		if not data.fixtures.has(str(id)):
			out.append("the fixture %s" % id)
	for record: Dictionary in game.get("runs", []):
		var kind := str(record.get("kind", ""))
		var format := str(record.get("format_id", ""))
		if kind == "test" and not format.is_empty() and data.test_format(format).is_empty():
			out.append("the test %s" % format)
	var conversations: Dictionary = game.get("conversations", {})
	for key: Variant in conversations:
		var record: Dictionary = conversations[key]
		var graph: DialogScript = data.dialogs.get(str(record.get("graph_id", "")))
		var node := str(record.get("node_id", ""))
		if graph == null:
			out.append("the conversation %s" % record.get("graph_id", ""))
		elif not bool(record.get("ended", false)) and not node.is_empty() and not graph.nodes.has(node):
			out.append("the part of the %s conversation that %s had reached (%s)" % [graph.id, key, node])
	var unique: Array[String] = []
	for what: String in out:
		if not unique.has(what):
			unique.append(what)
	return unique


## A fingerprint of the content: every file under a folder, by name and what
## it holds. Two folders with the same files give the same fingerprint.
static func fingerprint(dir: String = GameData.DATA_DIR) -> String:
	var lines: Array[String] = []
	_fingerprint_dir(dir, "", lines)
	lines.sort()
	return "\n".join(PackedStringArray(lines)).sha256_text()


static func _fingerprint_dir(dir: String, prefix: String, lines: Array[String]) -> void:
	for file_name: String in DirAccess.get_files_at(dir):
		if file_name.ends_with(".json"):
			lines.append("%s%s %s" % [prefix, file_name, FileAccess.get_sha256(dir.path_join(file_name))])
	for sub: String in DirAccess.get_directories_at(dir):
		_fingerprint_dir(dir.path_join(sub), "%s%s/" % [prefix, sub], lines)


## Writes a save where path says, by way of a second file, so that a crash
## half way leaves the old save whole. Returns "" or what went wrong.
static func write(path: String, bytes: PackedByteArray) -> String:
	var part := path + ".part"
	var file := FileAccess.open(part, FileAccess.WRITE)
	if file == null:
		return "The campaign could not be saved: the file could not be opened (%s)." % error_string(FileAccess.get_open_error())
	file.store_buffer(bytes)
	file.close()
	if DirAccess.rename_absolute(part, path) != OK:
		return "The campaign could not be saved: the file could not be put in place."
	return ""


## The bytes of the save at path, or empty if there is none.
static func read(path: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else PackedByteArray()


static func _sha256(bytes: PackedByteArray) -> String:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(bytes)
	return context.finish().hex_encode()
