extends SceneTree
## The balance tool (quest resolution brief, section 6): plays the roster
## against every quest thousands of times and reports success, injury and
## death, side by side for today's rules and each new rule set. Every stage
## of quest resolution is tuned with it before it merges. Run it from the
## project folder:
##
##   godot --headless -s tools/balance.gd --path . -- --rules today
##
## Options (each may also be written --key=value):
##   --rules today,layers   rule sets to compare (tools/balance_sim.gd RULE_SETS);
##                          "puzzle" plays tools/balance_puzzle.gd's parties, and today's
##   --runs 200             rolls for each party on each quest
##   --ranks                let the party builder play anyone a rank below or above
##   --kit none,best,full   lent kit to compare: none, the best item, or one for everyone
##   --cohesion 0,20,-20    chemistry added to every party, to compare
##   --seed 1               the runs' seed
##   --name baseline        the report's file name (default: the date and the rule sets)
##
## Writes docs/balance/<name>.md and docs/balance/<name>.csv. It plays the
## game's own tuning (data/tuning.json), with each rule set's switches set.

const Balance := preload("res://tools/balance_sim.gd")
const OUT_DIR := "res://docs/balance"


func _init() -> void:
	var options := Balance.parse_options(OS.get_cmdline_user_args())
	if options.has("error"):
		push_error(str(options["error"]))
		quit(1)
		return
	var data := GameData.load_default()
	var started := Time.get_ticks_msec()
	var results := Balance.run(options, data)
	var name := str(options["name"])
	if name.is_empty():
		name = "%s-%s" % [Time.get_date_string_from_system(), "+".join(options["rules"])]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	for part: Array in [["md", Balance.report(results) + "\n"], ["csv", Balance.csv(results)]]:
		var path := "%s/%s.%s" % [OUT_DIR, name, part[0]]
		var file := FileAccess.open(path, FileAccess.WRITE)
		if file == null:
			push_error("Cannot write %s." % path)
			quit(1)
			return
		file.store_string(str(part[1]))
		file.close()
		print("Wrote %s." % path)
	var dispatches := 0
	for key: String in results["rows"]:
		if key.ends_with("|all"):
			dispatches += int(results["rows"][key]["n"])
	print("%d dispatches in %.1f s." % [dispatches, float(Time.get_ticks_msec() - started) / 1000.0])
	quit()
