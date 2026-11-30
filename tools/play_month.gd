extends SceneTree
## Plays the campaign with random legal actions and prints every weekly,
## monthly and campaign summary. Run it from the project folder:
##
##   godot --headless -s tools/play_month.gd --path . -- --seed=42 --months=3
##
## The seed is optional and defaults to 1. --months overrides the campaign's
## length from tuning.json. --lines adds the line report: lines never said,
## lines heard again too soon, and how much of the cast's talk came from the
## fallbacks. The same seed always prints the same campaign.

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
	print("Actions taken: %d" % sim.action_log.size())
	if lines:
		print("")
		print("\n".join(PackedStringArray(LineReport.build(sim))))
	quit(0 if problems.is_empty() else 1)
