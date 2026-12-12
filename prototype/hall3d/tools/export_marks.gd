extends SceneTree
## Writes each look-test scene's marks file from the command line: the same
## as the hall root's "Export marks" button in the editor. Works headless:
##   godot --headless --path . -s res://prototype/hall3d/tools/export_marks.gd
##
## --scene=res://prototype/hall3d/hall3d_guild_hall.tscn writes only that
## scene's; without it, both scenes' (hall3d_marks.json and
## hall3d_guild_hall_marks.json).

const SCENES: Array[String] = [
	"res://prototype/hall3d/hall3d.tscn",
	"res://prototype/hall3d/hall3d_guild_hall.tscn",
]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var scenes := SCENES.duplicate()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--scene="):
			scenes = [arg.trim_prefix("--scene=")]
	for path: String in scenes:
		var hall := (load(path) as PackedScene).instantiate()
		root.add_child(hall)
		# One frame so the camera has its place and lens before projecting.
		await process_frame
		hall.call("export_marks")
		hall.free()
	quit()
