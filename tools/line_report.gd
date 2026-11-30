extends RefCounted
## The line report for a played campaign (AUT-3): which lines were never
## said, which were heard again too soon, and how much of what each of the
## cast said came from the generic fallbacks rather than their own lines.
## Reads Simulation.line_log, which the game keeps for tools only.

## Kinds of line that answer the clerk, for the fallback share.
const ANSWERS: Array[String] = ["answer", "opener", "decline"]


## Repeats of the same line and variant, by the same person, fewer than
## within_days apart. forced: only repeats where every line that fitted had
## been heard that week (which the 7-day rule allows), or only those where it
## had not (which it does not).
static func repeats(said_log: Array[Dictionary], within_days: int, forced: bool) -> Array[Dictionary]:
	var last := {}
	var out: Array[Dictionary] = []
	for entry: Dictionary in said_log:
		var key := "%s|%s#%d" % [entry["speaker"], entry["line"], entry["variant"]]
		if last.has(key) and int(entry["day"]) - int(last[key]) < within_days and bool(entry.get("forced", false)) == forced:
			out.append({"day": entry["day"], "speaker": entry["speaker"], "line": entry["line"], "variant": entry["variant"],
				"before": last[key]})
		last[key] = entry["day"]
	return out


## Person id -> {"answers", "fallbacks"} for each member of the cast who said anything.
static func fallback_shares(sim: Simulation) -> Dictionary:
	var cast := {}
	for adventurer: Adventurer in sim.adventurers:
		if adventurer.arrives_day > 0:
			cast[adventurer.id] = {"answers": 0, "fallbacks": 0}
	for entry: Dictionary in sim.line_log:
		if not cast.has(entry["speaker"]) or not ANSWERS.has(str(entry["kind"])):
			continue
		cast[entry["speaker"]]["answers"] += 1
		if str(entry["line"]).begins_with("generic."):
			cast[entry["speaker"]]["fallbacks"] += 1
	return cast


## The report, in lines of text.
static func build(sim: Simulation) -> Array[String]:
	var out: Array[String] = []
	var said_log := sim.line_log
	out.append("LINE REPORT")
	out.append("Lines said in chats: %d." % said_log.size())

	var shares := fallback_shares(sim)
	var answers := 0
	var fallbacks := 0
	var rows: Array[String] = []
	var ids := shares.keys()
	ids.sort()
	for id: Variant in ids:
		var row: Dictionary = shares[id]
		answers += int(row["answers"])
		fallbacks += int(row["fallbacks"])
		if int(row["answers"]) > 0:
			rows.append("  %s: %d%% (%d of %d)" % [sim.find_adventurer(str(id)).name,
				roundi(100.0 * row["fallbacks"] / row["answers"]), row["fallbacks"], row["answers"]])
	out.append("The cast's answers from fallbacks: %s" % (
		"%d%% (%d of %d)" % [roundi(100.0 * fallbacks / answers), fallbacks, answers] if answers > 0 else "none said"))
	out.append_array(rows)

	var too_soon := repeats(said_log, 7, false)
	var allowed := repeats(said_log, 7, true)
	out.append("Heard again within 7 days: %d (and %d where every line that fitted had been heard that week)." % [
		too_soon.size(), allowed.size()])
	for entry: Dictionary in too_soon.slice(0, 10):
		out.append("  day %d, %s: %s#%d, last heard day %d" % [entry["day"], entry["speaker"], entry["line"], entry["variant"], entry["before"]])
	out.append("Heard again within 28 days: %d." % (repeats(said_log, 28, false).size() + repeats(said_log, 28, true).size()))

	var used := {}
	for entry: Dictionary in said_log:
		used[str(entry["line"])] = true
	var unused := {"generic": [], "sheet": [], "voice": []}
	var totals := {"generic": 0, "sheet": 0, "voice": 0}
	var every: Array[Dictionary] = sim.line_bank.lines.duplicate()
	for adventurer: Adventurer in sim.adventurers:
		every.append_array(LineBank.voice_lines_of(adventurer))
	for line: Dictionary in every:
		var source := str(line["source"])
		totals[source] += 1
		if not used.has(str(line["id"])):
			(unused[source] as Array).append(str(line["id"]))
	out.append("Never said: %d of %d generic lines, %d of %d lines from sheets, %d of %d voice lines." % [
		(unused["generic"] as Array).size(), totals["generic"], (unused["sheet"] as Array).size(), totals["sheet"],
		(unused["voice"] as Array).size(), totals["voice"]])
	if not (unused["sheet"] as Array).is_empty():
		out.append("  From sheets: " + ", ".join(PackedStringArray((unused["sheet"] as Array).slice(0, 20))) +
			(" ..." if (unused["sheet"] as Array).size() > 20 else ""))
	return out
