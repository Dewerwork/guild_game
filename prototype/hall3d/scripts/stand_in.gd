@tool
class_name Hall3DStandIn
extends Node3D
## A stand-in person, only to judge scale and readability through the filter:
## a capsule body and a sphere head, about 1.7 m tall standing, in palette
## colours. Two small eyes show which way they face (−Z, as marks do).
##
## Set `mark` to stand them on a staging mark: they take its place, facing and
## pose (sitting or standing) whenever the scene opens or the mark is set.

const MeshBuilder := preload("res://prototype/hall3d/scripts/mesh_builder.gd")

## The mark to stand on. Empty leaves them where they are put.
@export var mark: NodePath:
	set(value):
		mark = value
		if is_inside_tree():
			go_to_mark()
@export_enum("stand", "sit") var pose: String = "stand":
	set(value):
		pose = value
		_rebuild()
@export_range(1.2, 2.2, 0.01) var height := 1.7:
	set(value):
		height = value
		_rebuild()
## The colour ramp of their clothes (red, blue, green, mustard, violet, teal...).
@export var cloth := "red":
	set(value):
		cloth = value
		_rebuild()
## The skin ramp: skin1 to skin6.
@export var skin := "skin2":
	set(value):
		skin = value
		_rebuild()

var _body: MeshInstance3D


func _ready() -> void:
	go_to_mark()
	_rebuild()
	if Engine.is_editor_hint():
		set_notify_local_transform(true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_LOCAL_TRANSFORM_CHANGED and Engine.is_editor_hint() and Hall3DMark.snapping:
		var to := position.snapped(Vector3(0.05, 0.05, 0.05))
		if not to.is_equal_approx(position):
			position = to


func go_to_mark() -> void:
	if mark.is_empty():
		return
	var target := get_node_or_null(mark) as Hall3DMark
	if target == null:
		return
	global_position = target.global_position
	global_rotation = Vector3(0.0, target.global_rotation.y, 0.0)
	var seated := "sit" if target.pose == "sit" else "stand"
	if seated != pose:
		pose = seated


func _rebuild() -> void:
	if not is_inside_tree():
		return
	if _body != null:
		remove_child(_body)
		_body.queue_free()
	var b := MeshBuilder.new()
	var head := 0.12 * height / 1.7
	if pose == "sit":
		# Sat on a bench 0.45 m high, thighs forward under the table.
		var hips := 0.45
		var torso := height * 0.42
		b.capsule(cloth + "_2", 0.2, torso, Vector3(0.0, hips - 0.04, 0.0))
		b.box(cloth + "_1", Vector3(0.34, 0.14, 0.42), Vector3(0.0, hips + 0.05, -0.18))
		b.box(cloth + "_1", Vector3(0.3, hips, 0.13), Vector3(0.0, hips * 0.5, -0.36))
		_head(b, Vector3(0.0, hips - 0.04 + torso + head * 0.9, 0.0), head)
	else:
		var torso := height - head * 2.1
		b.capsule(cloth + "_2", 0.21, torso, Vector3.ZERO)
		_head(b, Vector3(0.0, height - head, 0.0), head)
	_body = MeshInstance3D.new()
	_body.name = "Figure"
	_body.mesh = b.finish()
	add_child(_body, false, Node.INTERNAL_MODE_BACK)


func _head(b: MeshBuilder, centre: Vector3, radius: float) -> void:
	b.sphere(skin + "_main", radius, centre)
	for side: float in [-1.0, 1.0]:
		var eye := Vector3(side * 0.38 * radius, 0.08 * radius, -0.92 * radius)
		b.box("eyes", Vector3(0.026, 0.034, 0.03), centre + eye)
