extends SceneTree
## Saves the 3D hall at each time of day, through the style filter, at 1920
## by 1080. It needs a real display (not --headless). On Linux without one:
##   xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --rendering-driver opengl3 -s res://prototype/hall3d/tools/screenshots.gd -- --out=/some/folder
##
## Flags: --out=DIR (default user://hall3d_shots); --times=morning,night to
## take only some; --raw also saves each without the filter (name_raw.png),
## and --edges what the outline pass found (name_edges.png); --wait=FRAMES to
## let the shadows and dust settle first (default 30); --scene=PATH for
## another look-test scene (default hall3d.tscn), and --prefix=TEXT to start
## each file name with it (guild_hall_morning.png).

const Hall := preload("res://prototype/hall3d/hall3d.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := "user://hall3d_shots"
	var times: Array[String] = Hall.TIMES.duplicate()
	var raw := false
	var edges := false
	var wait := 30
	var scene := "res://prototype/hall3d/hall3d.tscn"
	var prefix := ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--scene="):
			scene = arg.trim_prefix("--scene=")
		elif arg.begins_with("--prefix="):
			prefix = arg.trim_prefix("--prefix=")
		elif arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
		elif arg.begins_with("--times="):
			times.assign(arg.trim_prefix("--times=").split(",", false))
		elif arg.begins_with("--wait="):
			wait = int(arg.trim_prefix("--wait="))
		elif arg == "--raw":
			raw = true
		elif arg == "--edges":
			edges = true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out) if out.begins_with("user://") else out)
	root.size = Vector2i(1920, 1080)
	var hall := (load(scene) as PackedScene).instantiate() as Hall
	root.add_child(hall)
	for time: String in times:
		hall.time_of_day = Hall.TIMES.find(time)
		await _settle(wait)
		_save(out.path_join(prefix + time + ".png"))
		if raw:
			hall.palette_lock = false
			hall.outline = false
			await _settle(3)
			_save(out.path_join(prefix + time + "_raw.png"))
			hall.palette_lock = true
			hall.outline = true
		if edges:
			hall.show_edges = true
			await _settle(3)
			_save(out.path_join(prefix + time + "_edges.png"))
			hall.show_edges = false
	quit()


func _settle(frames: int) -> void:
	for i: int in frames:
		await process_frame
	await RenderingServer.frame_post_draw


func _save(path: String) -> void:
	var image := root.get_texture().get_image()
	var error := image.save_png(path)
	print("%s %s" % [path, "saved" if error == OK else error_string(error)])
