extends SceneTree
## Writes prototype/hall3d/hall3d_marks.json from the command line: the same
## as the hall root's "Export marks" button in the editor. Works headless:
##   godot --headless --path . -s res://prototype/hall3d/tools/export_marks.gd

const HallScene := preload("res://prototype/hall3d/hall3d.tscn")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var hall := HallScene.instantiate()
	root.add_child(hall)
	# One frame so the camera has its place and lens before projecting.
	await process_frame
	hall.call("export_marks")
	quit()
