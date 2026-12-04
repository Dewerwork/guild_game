extends SceneTree
## Measures the game: how long each night and morning step, each kind of player
## action and each view() take, how much memory the simulation uses, and how
## big a save of it would be. Run it from the project folder:
##
##   godot --headless -s tools/bench.gd --path . -- [--scale] [--months=N] [--seed=N] [--out=PATH]
##
## Without --scale it plays today's content with every feature on, as the
## golden master does, for 2 months. With --scale it plays the synthetic world
## of about 100 people for a full year (tools/scale_world.gd). --out writes the
## figures as JSON too.
##
## It plays the campaign with the random player, then replays the action log
## on a fresh simulation with measuring on, so the random player's own work is
## never counted. The view is rebuilt after every action, as the screen does.
## A replay that ends differently from the play is reported as an error.

const Golden := preload("res://tools/golden.gd")
const ScaleWorld := preload("res://tools/scale_world.gd")
const RandomPlayer := preload("res://tools/random_player.gd")


func _init() -> void:
	var scale := false
	var months := -1
	var seed_value := 1234
	var out_path := ""
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--scale":
			scale = true
		elif arg.begins_with("--months="):
			months = int(arg.trim_prefix("--months="))
		elif arg.begins_with("--seed="):
			seed_value = int(arg.trim_prefix("--seed="))
		elif arg.begins_with("--out="):
			out_path = arg.trim_prefix("--out=")
	if months <= 0:
		months = ScaleWorld.MONTHS if scale else int(Golden.SETTINGS["calendar.months_in_campaign"])
	var report := measure(scale, months, seed_value)
	for line: String in lines_of(report):
		print(line)
	if not out_path.is_empty():
		var file := FileAccess.open(out_path, FileAccess.WRITE)
		file.store_string(JSON.stringify(report, "\t", true) + "\n")
		file.close()
		print("Wrote %s." % out_path)
	quit(0 if bool(report["replay_matches"]) else 1)


static func world(scale: bool, months: int) -> GameData:
	if scale:
		return ScaleWorld.data(Golden.SETTINGS, months)
	var settings: Dictionary = Golden.SETTINGS.duplicate()
	settings["calendar.months_in_campaign"] = months
	return Golden.H.content_data(settings)


## Plays, replays with measuring on, and returns every figure.
static func measure(scale: bool, months: int, seed_value: int) -> Dictionary:
	var memory_start := OS.get_static_memory_usage()
	var started := Time.get_ticks_usec()
	var played := Simulation.new(world(scale, months), seed_value)
	RandomPlayer.new(seed_value).play_campaign(played)
	var play_usec := Time.get_ticks_usec() - started
	var memory_played := OS.get_static_memory_usage()
	var action_list := played.action_log.duplicate(true)
	var played_snapshot := JSON.stringify(played.snapshot())
	var counts := _counts(played)
	played = null

	var replay := Simulation.new(world(scale, months), seed_value)
	replay.measuring = true
	var actions := {}
	var nights: Array[int] = []
	var view_total := 0
	var view_most := 0
	started = Time.get_ticks_usec()
	for action: Dictionary in action_list:
		var before := Time.get_ticks_usec()
		replay.apply_action(action)
		var spent := Time.get_ticks_usec() - before
		var action_name := str(action["action"])
		var row: Dictionary = actions.get(action_name, {"count": 0, "usec": 0, "most": 0})
		row["count"] = int(row["count"]) + 1
		row["usec"] = int(row["usec"]) + spent
		row["most"] = maxi(int(row["most"]), spent)
		actions[action_name] = row
		if action_name == "end_day":
			nights.append(spent)
		before = Time.get_ticks_usec()
		replay.view()
		spent = Time.get_ticks_usec() - before
		view_total += spent
		view_most = maxi(view_most, spent)
	var replay_usec := Time.get_ticks_usec() - started
	var memory_replayed := OS.get_static_memory_usage()

	started = Time.get_ticks_usec()
	var snapshot := replay.snapshot()
	var snapshot_usec := Time.get_ticks_usec() - started
	var bytes := var_to_bytes(snapshot)
	var replay_matches := JSON.stringify(snapshot) == played_snapshot
	if not replay_matches:
		push_error("The replay ended differently from the play.")

	return {
		"world": "scale" if scale else "today",
		"seed": seed_value,
		"months": months,
		"replay_matches": replay_matches,
		"counts": counts,
		"play_ms": play_usec / 1000,
		"replay_ms": replay_usec / 1000,
		"nights": _spread(nights),
		"nights_by_month": _by_month(nights, int(replay.calendar.days_in_month)),
		"view": {"count": action_list.size(), "mean_us": view_total / maxi(1, action_list.size()), "most_us": view_most,
			"total_ms": view_total / 1000},
		"actions": actions,
		"steps": replay.step_times.duplicate(),
		"memory_mb": {"start": _mb(memory_start), "after_play": _mb(memory_played),
			"after_replay": _mb(memory_replayed), "peak": _mb(OS.get_static_memory_peak_usage()),
			"simulation": _mb(memory_played - memory_start)},
		"save": {"snapshot_ms": snapshot_usec / 1000, "bytes": bytes.size(),
			"compressed": bytes.compress(FileAccess.COMPRESSION_ZSTD).size()},
	}


static func _counts(sim: Simulation) -> Dictionary:
	var memories := 0
	for adventurer: Adventurer in sim.adventurers:
		memories += adventurer.memories.size() + adventurer.pending_memories.size()
	return {
		"people": sim.adventurers.size(),
		"days": sim.calendar.day,
		"actions": sim.action_log.size(),
		"events": sim.events.events.size(),
		"memories": memories,
		"clerk_knows": sim.knowledge.entries.size(),
		"beliefs": sim.beliefs.rows.size(),
		"rumours": sim.beliefs.rows.filter(func(row: Dictionary) -> bool: return row["how"] == "gossip").size(),
		"pairs": sim.relations.pairs.size(),
		"runs": sim.runs.size(),
		"parties": sim.parties.size(),
	}


## Mean, median, 95th percentile and most, in milliseconds.
static func _spread(values: Array[int]) -> Dictionary:
	if values.is_empty():
		return {}
	var sorted := values.duplicate()
	sorted.sort()
	var total := 0
	for value: int in values:
		total += value
	return {"count": values.size(), "mean_ms": snappedf(float(total) / values.size() / 1000.0, 0.1),
		"median_ms": snappedf(float(sorted[sorted.size() / 2]) / 1000.0, 0.1),
		"p95_ms": snappedf(float(sorted[mini(sorted.size() - 1, int(sorted.size() * 0.95))]) / 1000.0, 0.1),
		"most_ms": snappedf(float(sorted[-1]) / 1000.0, 0.1)}


## The mean night in each month, in milliseconds, to show growth over the year.
static func _by_month(nights: Array[int], days_in_month: int) -> Array[float]:
	var out: Array[float] = []
	for start: int in range(0, nights.size(), days_in_month):
		var total := 0
		var month := nights.slice(start, start + days_in_month)
		for value: int in month:
			total += value
		out.append(snappedf(float(total) / month.size() / 1000.0, 0.1))
	return out


static func _mb(byte_count: int) -> float:
	return snappedf(float(byte_count) / 1048576.0, 0.1)


## The report as lines a person can read.
static func lines_of(report: Dictionary) -> Array[String]:
	var counts: Dictionary = report["counts"]
	var nights: Dictionary = report["nights"]
	var view: Dictionary = report["view"]
	var out: Array[String] = []
	out.append("World %s, seed %d: %d people, %d days, %d actions, %d events, %d memories, %d things the clerk knows, %d pairs, %d runs." % [
		report["world"], report["seed"], counts["people"], counts["days"], counts["actions"], counts["events"],
		counts["memories"], counts["clerk_knows"], counts["pairs"], counts["runs"]])
	out.append("Beliefs: %d, of them %d rumours passed on, %.1f a day." % [counts["beliefs"], counts.get("rumours", 0),
		float(counts.get("rumours", 0)) / maxf(1.0, float(counts["days"]))])
	out.append("Replay ends as the play did: %s." % ("yes" if report["replay_matches"] else "NO"))
	out.append("Played in %.1f s with the random player; the simulation alone took %.1f s." % [
		float(report["play_ms"]) / 1000.0, float(report["replay_ms"]) / 1000.0])
	out.append("A night (end_day, then the morning): mean %.1f ms, median %.1f, 95th percentile %.1f, most %.1f." % [
		nights.get("mean_ms", 0.0), nights.get("median_ms", 0.0), nights.get("p95_ms", 0.0), nights.get("most_ms", 0.0)])
	out.append("Mean night by month (ms): %s" % ", ".join(PackedStringArray((report["nights_by_month"] as Array).map(
		func(value: float) -> String: return "%.1f" % value))))
	out.append("view(): mean %.2f ms, most %.1f ms, over %d rebuilds (%.1f s in all)." % [
		float(view["mean_us"]) / 1000.0, float(view["most_us"]) / 1000.0, view["count"], float(view["total_ms"]) / 1000.0])
	var steps: Dictionary = report["steps"]
	var rebuilds := maxf(1.0, float(view["count"]))
	var hall_us := float(steps.get("view: hall rows", 0)) / rebuilds
	var all_us := float(steps.get("view: in all", 0)) / rebuilds
	out.append("view() per rebuild: hall rows %.2f ms, the rest %.2f ms." % [hall_us / 1000.0, (all_us - hall_us) / 1000.0])
	out.append("Slowest clock steps, in all over the campaign:")
	var step_names := steps.keys().filter(func(name: Variant) -> bool: return not str(name).begins_with("view: "))
	step_names.sort_custom(func(a: Variant, b: Variant) -> bool: return int(steps[a]) > int(steps[b]))
	for step: Variant in step_names.slice(0, 12):
		out.append("  %-32s %8.1f ms  (%.2f ms a day)" % [step, float(steps[step]) / 1000.0,
			float(steps[step]) / 1000.0 / maxf(1.0, float(counts["days"]))])
	out.append("Actions, by time spent (count, mean, most):")
	var actions: Dictionary = report["actions"]
	var action_names := actions.keys()
	action_names.sort_custom(func(a: Variant, b: Variant) -> bool:
		return int((actions[a] as Dictionary)["usec"]) > int((actions[b] as Dictionary)["usec"]))
	for action_name: Variant in action_names.slice(0, 10):
		var row: Dictionary = actions[action_name]
		out.append("  %-20s %6d  %8.2f ms  %8.1f ms" % [action_name, row["count"],
			float(row["usec"]) / float(row["count"]) / 1000.0, float(row["most"]) / 1000.0])
	var memory: Dictionary = report["memory_mb"]
	out.append("Memory (MB): at start %.1f, after the play %.1f, after the replay %.1f, peak %.1f." % [
		memory["start"], memory["after_play"], memory["after_replay"], memory["peak"]])
	out.append("  The simulation's own (after the play less at start): %.1f. At start is the engine and the scripts." % [
		memory["simulation"]])
	var save: Dictionary = report["save"]
	out.append("A save of it: snapshot %d ms, %.1f MB as bytes, %.1f MB compressed." % [save["snapshot_ms"],
		float(save["bytes"]) / 1048576.0, float(save["compressed"]) / 1048576.0])
	return out
