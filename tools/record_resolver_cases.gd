extends SceneTree
## Records what the resolver gives for each of tests/resolver_cases.gd's fixed
## cases, for tests/test_resolver.gd. Run it from the project folder:
##
##   godot --headless -s tools/record_resolver_cases.gd --path .
##
## It was first recorded on the code before quest resolution's Q1 moved
## resolution out of Simulation, so the test proves the move changed nothing.
## Record again only when a change to how quests are decided is intended, and
## say so in the commit, as for the golden master.

const Cases := preload("res://tests/resolver_cases.gd")
const FIXTURE := "res://tests/fixtures/resolver_cases.json"


func _init() -> void:
	var groups := {}
	for group: Dictionary in Cases.GROUPS:
		var started := Time.get_ticks_msec()
		groups[str(group["name"])] = Cases.lines(group)
		print("%s: %d cases (%.1f s)" % [group["name"], int(group["cases"]),
			float(Time.get_ticks_msec() - started) / 1000.0])
	var doc := {
		"note": "Written by tools/record_resolver_cases.gd; see that file before recording again.",
		"recorded_with": Engine.get_version_info()["string"],
		"groups": groups,
	}
	var file := FileAccess.open(FIXTURE, FileAccess.WRITE)
	if file == null:
		push_error("Cannot write %s." % FIXTURE)
		quit(1)
		return
	file.store_string(JSON.stringify(doc, "\t", false) + "\n")
	file.close()
	print("Wrote %s." % FIXTURE)
	quit()
