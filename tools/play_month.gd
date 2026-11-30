extends SceneTree
## Plays the campaign with random legal actions and prints every weekly,
## monthly and campaign summary. Run it from the project folder:
##
##   godot --headless -s tools/play_month.gd --path . -- --seed=42 --months=3
##
## The seed is optional and defaults to 1. --months overrides the campaign's
## length from tuning.json. --lines adds the line report: lines never said,
## lines heard again too soon, and how much of the cast's talk came from the
## fallbacks. The same seed always prints the same campaign. After the
## summaries come the infirmary's figures and the exams: sat by rank and
## where, passed, deaths in exams, and the examiner's seats filled.

const RandomPlayer := preload("res://tools/random_player.gd")
const LineReport := preload("res://tools/line_report.gd")


func _init() -> void:
	var seed_value := 1
	var months := -1
	var lines := false
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--lines":
			lines = true
		if arg.begins_with("--seed="):
			seed_value = int(arg.trim_prefix("--seed="))
		elif arg.begins_with("--months="):
			months = int(arg.trim_prefix("--months="))

	var data := GameData.load_default()
	if months > 0:
		data.tuning = data.tuning.with_overrides({"calendar.months_in_campaign": months})
	var problems := data.validate()
	for problem: String in problems:
		push_error(problem)

	var sim := Simulation.new(data, seed_value)
	var player := RandomPlayer.new(seed_value)
	print("Playing %d months of %d days with seed %d." % [
		sim.calendar.months_in_campaign, sim.calendar.days_in_month, seed_value])
	player.play_campaign(sim)

	for notice: Dictionary in sim.take_notices():
		print("")
		if notice["type"] == "week_summary":
			print("\n".join(PackedStringArray(Summary.week_lines(notice["summary"]))))
		elif notice["type"] == "month_summary":
			print("\n".join(PackedStringArray(Summary.month_lines(notice["summary"]))))
		elif notice["type"] == "campaign_summary":
			print("\n".join(PackedStringArray(Summary.campaign_lines(notice["summary"]))))
	print("")
	var debug := sim.debug_view()
	print("Infirmary: %d bed-nights over %d days (%.1f beds a night), %d deaths in town, %d conditions hidden at debrief." % [
		int(debug["bed_nights"]), sim.calendar.day, float(debug["bed_nights"]) / float(sim.calendar.day),
		int(debug["deaths_in_town"]), int(debug["hidden_at_debrief"])])
	for line: String in exam_lines(sim):
		print(line)
	print("Actions taken: %d" % sim.action_log.size())
	if lines:
		print("")
		print("\n".join(PackedStringArray(LineReport.build(sim))))
	quit(0 if problems.is_empty() else 1)


## The exams sat by rank and venue, how many passed and died, and for each of
## the examiner's visits the seats filled, how many were yours, and who waited.
static func exam_lines(sim: Simulation) -> Array[String]:
	var by_rank := {}
	var passed := 0
	var deaths := 0
	var called := 0
	for run: TestRun in sim.runs:
		var key := "%s %s" % [sim.data.rank_letter(run.rank), run.venue]
		by_rank[key] = int(by_rank.get(key, 0)) + 1
		if run.result.is_empty():
			continue
		if bool(run.result["passed"]) and not bool(run.result["called"]):
			passed += 1
		if bool(run.result["called"]):
			called += 1
		if run.worst_harm >= 3:
			deaths += 1
	var sat := PackedStringArray()
	for letter: String in sim.data.ranks:
		for venue: String in ["guild", "away"]:
			var key := "%s %s" % [letter, venue]
			if by_rank.has(key):
				sat.append("%s %d%s" % [letter, by_rank[key], " (quarry)" if venue == "away" else ""])
	var lines: Array[String] = []
	lines.append("Exams: %d sat (%s), %d passed, %d stopped, %d deaths in exams." % [sim.runs.size(),
		", ".join(sat) if not sat.is_empty() else "none", passed, called, deaths])
	for start: Variant in sim.visits:
		var visit: Dictionary = sim.visits[start]
		var seats := 0
		var yours := 0
		for day: Variant in visit["seats"]:
			for row: Dictionary in visit["seats"][day]:
				seats += 1
				if row["desk"] == "you":
					yours += 1
		lines.append("Examiner, days %d to %d: %d seats filled, %d of them yours, %d waiting for her next visit." % [
			visit["start_day"], visit["end_day"], seats, yours, (visit["waiting"] as Array).size()])
	return lines
