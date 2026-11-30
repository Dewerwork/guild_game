extends SceneTree
## Plays one whole month with random legal actions and prints every weekly
## summary and the monthly summary. Run it from the project folder:
##
##   godot --headless -s tools/play_month.gd --path . -- --seed=42
##
## The seed is optional and defaults to 1. The same seed always prints the
## same month.

const RandomPlayer := preload("res://tools/random_player.gd")


func _init() -> void:
	var seed_value := 1
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--seed="):
			seed_value = int(arg.trim_prefix("--seed="))

	var data := GameData.load_default()
	var problems := data.validate()
	for problem: String in problems:
		push_error(problem)

	var sim := Simulation.new(data, seed_value)
	var player := RandomPlayer.new(seed_value)
	print("Playing a %d-day month with seed %d." % [sim.calendar.days_in_month, seed_value])
	player.play_month(sim)

	for notice: Dictionary in sim.take_notices():
		print("")
		if notice["type"] == "week_summary":
			print("\n".join(PackedStringArray(Summary.week_lines(notice["summary"]))))
		elif notice["type"] == "month_summary":
			print("\n".join(PackedStringArray(Summary.month_lines(notice["summary"]))))
	print("")
	print("Actions taken: %d" % sim.action_log.size())
	quit(0 if problems.is_empty() else 1)
