extends SceneTree
## Records the golden master: plays each of tools/golden.gd's campaigns and
## writes how each ended to tests/fixtures/golden_campaigns.json. Run it from
## the project folder:
##
##   godot --headless -s tools/record_golden.gd --path .
##
## Record again only when a change to what the game does is intended (a rule,
## the content, the random player), never to make a refactor's test pass, and
## say so in the commit. Prints each campaign's figures and how long it took.

const Golden := preload("res://tools/golden.gd")


func _init() -> void:
	var problems := Golden.data().validate()
	for problem: String in problems:
		push_error(problem)
	var campaigns: Array[Dictionary] = []
	for campaign: Dictionary in Golden.CAMPAIGNS:
		var started := Time.get_ticks_msec()
		var sim := Golden.play(campaign)
		var row := Golden.record(campaign, sim)
		campaigns.append(row)
		print("Seeds %d/%d: %s (%.1f s)" % [int(campaign["sim_seed"]), int(campaign["player_seed"]),
			JSON.stringify(row["headline"]), float(Time.get_ticks_msec() - started) / 1000.0])
	var doc := {
		"note": "Written by tools/record_golden.gd; see that file before recording again.",
		"recorded_with": Engine.get_version_info()["string"],
		"recorded_on": OS.get_name(),
		"settings": Golden.SETTINGS,
		"campaigns": campaigns,
	}
	var file := FileAccess.open(Golden.FIXTURE, FileAccess.WRITE)
	if file == null:
		push_error("Cannot write %s." % Golden.FIXTURE)
		quit(1)
		return
	file.store_string(JSON.stringify(doc, "\t", true) + "\n")
	file.close()
	print("Wrote %s." % Golden.FIXTURE)
	quit()
