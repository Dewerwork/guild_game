@tool
extends RefCounted
## Projects every staging mark through the desk camera to the 640 by 360 art
## grid, and writes them to hall3d_marks.json for the 2D staging work to read.
##
## For each mark: its fields, where it is in the hall (metres), where its foot
## point lands on the art grid (screen), where the top of a head would be
## (head: 1.7 m up standing, 1.3 m sitting), how far it is from the camera,
## whether any of a figure standing (or sitting) there shows in the picture
## (in_picture), and whether its foot point does (foot_in_picture: at the
## counter the feet are hidden below the picture's edge).

const PATH := "res://prototype/hall3d/hall3d_marks.json"
const ART_SIZE := Vector2(640.0, 360.0)
const STANDING_HEAD := 1.7
const SITTING_HEAD := 1.3


## Every mark under `hall`, in scene order.
static func marks_in(hall: Node) -> Array[Hall3DMark]:
	var out: Array[Hall3DMark] = []
	for node: Node in hall.find_children("*", "Marker3D", true, false):
		if node is Hall3DMark:
			out.append(node as Hall3DMark)
	return out


static func project(hall: Node, camera: Camera3D) -> Dictionary:
	var rows: Array = []
	for mark: Hall3DMark in marks_in(hall):
		var at := mark.global_position
		var head := at + Vector3(0.0, SITTING_HEAD if mark.pose == "sit" else STANDING_HEAD, 0.0)
		var behind := camera.is_position_behind(at)
		var foot := camera.unproject_position(at)
		var top := camera.unproject_position(head)
		var grid := Rect2(Vector2.ZERO, ART_SIZE)
		var across := minf(foot.x, top.x) < ART_SIZE.x and maxf(foot.x, top.x) >= 0.0
		var down := top.y < ART_SIZE.y and foot.y >= 0.0
		rows.append({
			"id": mark.id,
			"pose": mark.pose,
			"facing": mark.facing,
			"use": mark.use,
			"group": mark.group,
			"layer": mark.layer,
			"position": [snappedf(at.x, 0.01), snappedf(at.y, 0.01), snappedf(at.z, 0.01)],
			"screen": [roundi(foot.x), roundi(foot.y)],
			"head": [roundi(top.x), roundi(top.y)],
			"distance": snappedf(camera.global_position.distance_to(at), 0.01),
			"in_picture": not behind and across and down,
			"foot_in_picture": not behind and grid.has_point(foot),
		})
	var eye := camera.global_position
	var turn := camera.global_rotation_degrees
	return {
		"about": "Staging marks of the 3D hall look test, projected to the 640 by 360 art grid "
			+ "(prototype/hall3d). Written by the hall root's Export marks button or tools/export_marks.gd.",
		"art_size": [int(ART_SIZE.x), int(ART_SIZE.y)],
		"camera": {
			"position": [snappedf(eye.x, 0.001), snappedf(eye.y, 0.001), snappedf(eye.z, 0.001)],
			"angle": [snappedf(turn.x, 0.01), snappedf(turn.y, 0.01), snappedf(turn.z, 0.01)],
		},
		"marks": rows,
	}


static func write(hall: Node, camera: Camera3D, path: String = PATH) -> Error:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(project(hall, camera), "\t", false) + "\n")
	file.close()
	return OK
