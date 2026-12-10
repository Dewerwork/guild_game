@tool
class_name Hall3DMark
extends Marker3D
## A staging mark: a place in the hall where someone can be, with what the
## staging needs to know about it. Its position is the floor under the
## person (their feet, or the seat's middle for someone sitting).
##
## The fields follow the brief's list from the staging requirements (MRK-1).
## That document is not in the repository, so the values each field allows
## here are this prototype's own; see docs/prototype/hall3d-readme.md.
##
## facing turns the mark, and turning the mark in the editor sets facing, to
## the nearest of eight directions. In the editor a mark shows an arrow and
## its id; the desk camera never sees them.

const Palette := preload("res://prototype/hall3d/scripts/palette_v2.gd")

const POSES: Array[String] = ["stand", "sit", "lean"]
## Which way the person looks, as seen from the desk: front is toward the
## desk, back is toward the back wall, left and right are the picture's.
const FACINGS: Array[String] = ["front", "front_right", "right", "back_right", "back", "back_left", "left", "front_left"]
const USES: Array[String] = ["seat", "wall", "queue", "talk", "wait", "door", "board", "hallway"]
## Which band of the 2D picture someone here is drawn in, back to front:
## along the back wall, sat behind a table (the table hides their legs), sat
## in front of one, standing on the open floor, or at the counter (hidden
## below the waist).
const LAYERS: Array[String] = ["back", "behind_table", "before_table", "floor", "counter"]
## The turn about the vertical for each facing, in degrees: a mark looks down
## its own −Z, and the desk looks down the hall's −Z.
const YAWS := {
	"front": 180.0, "front_right": -135.0, "right": -90.0, "back_right": -45.0,
	"back": 0.0, "back_left": 45.0, "left": 90.0, "front_left": 135.0,
}
const USE_COLOURS := {
	"seat": "green_3", "wall": "blue_3", "queue": "mustard_3", "talk": "red_3",
	"wait": "rose_3", "door": "teal_3", "board": "cork_3", "hallway": "violet_3",
}
const EDITOR_LAYER := 1 << 19

## Whether marks snap to a 5 cm grid and eight turns while moved in the editor.
static var snapping := true
## Whether marks show their arrows and ids in the editor.
static var show_in_editor := true

@export var id := "":
	set(value):
		id = value
		_redraw()
@export_enum("stand", "sit", "lean") var pose: String = "stand"
@export_enum("front", "front_right", "right", "back_right", "back", "back_left", "left", "front_left")
var facing: String = "front":
	set(value):
		facing = value
		if is_inside_tree():
			_turn_to_facing()
@export_enum("seat", "wall", "queue", "talk", "wait", "door", "board", "hallway") var use: String = "wall":
	set(value):
		use = value
		_redraw()
## Which marks belong together: a table's seats share one, as do the
## counter's places.
@export var group := ""
@export_enum("back", "behind_table", "before_table", "floor", "counter") var layer: String = "floor"

var _gizmo: Node3D


func _ready() -> void:
	_turn_to_facing()
	_redraw()
	if Engine.is_editor_hint():
		set_notify_local_transform(true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_LOCAL_TRANSFORM_CHANGED and Engine.is_editor_hint() and snapping:
		_snap()


## Every field that must be filled, and whether it is.
func missing_fields() -> Array[String]:
	var out: Array[String] = []
	if id.strip_edges().is_empty():
		out.append("id")
	if not POSES.has(pose):
		out.append("pose")
	if not FACINGS.has(facing):
		out.append("facing")
	if not USES.has(use):
		out.append("use")
	if group.strip_edges().is_empty():
		out.append("group")
	if not LAYERS.has(layer):
		out.append("layer")
	return out


## The facing nearest the way the mark is turned.
static func facing_for_yaw(yaw_degrees: float) -> String:
	var best := "front"
	var gap := 1000.0
	for name: String in YAWS:
		var d := absf(wrapf(yaw_degrees - float(YAWS[name]), -180.0, 180.0))
		if d < gap:
			gap = d
			best = name
	return best


func _turn_to_facing() -> void:
	var want := deg_to_rad(float(YAWS.get(facing, 180.0)))
	if not is_equal_approx(wrapf(rotation.y - want, -PI, PI), 0.0):
		rotation = Vector3(0.0, want, 0.0)


func _snap() -> void:
	var to := position.snapped(Vector3(0.05, 0.05, 0.05))
	if not to.is_equal_approx(position):
		position = to
	var turned := facing_for_yaw(rad_to_deg(rotation.y))
	if turned != facing:
		facing = turned
		notify_property_list_changed()
	else:
		_turn_to_facing()


## The editor's arrow, disc and label, on the layer the desk camera leaves out.
func _redraw() -> void:
	if not is_inside_tree():
		return
	if _gizmo != null:
		remove_child(_gizmo)
		_gizmo.queue_free()
		_gizmo = null
	if not (Engine.is_editor_hint() and show_in_editor):
		return
	_gizmo = Node3D.new()
	_gizmo.name = "Gizmo"
	add_child(_gizmo, false, Node.INTERNAL_MODE_BACK)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Palette.colour(str(USE_COLOURS.get(use, "cream_3")))
	material.no_depth_test = true
	var disc := CylinderMesh.new()
	disc.top_radius = 0.18
	disc.bottom_radius = 0.18
	disc.height = 0.01
	disc.radial_segments = 16
	_gizmo.add_child(_shape(disc, material, Vector3(0.0, 0.01, 0.0), Vector3.ZERO))
	var arrow := CylinderMesh.new()
	arrow.top_radius = 0.0
	arrow.bottom_radius = 0.09
	arrow.height = 0.3
	arrow.radial_segments = 3
	_gizmo.add_child(_shape(arrow, material, Vector3(0.0, 0.03, -0.25), Vector3(-90.0, 0.0, 0.0)))
	var label := Label3D.new()
	label.text = id
	label.font_size = 24
	label.pixel_size = 0.004
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.modulate = material.albedo_color
	label.outline_modulate = Palette.colour("outline")
	label.position = Vector3(0.0, 0.35, 0.0)
	label.layers = EDITOR_LAYER
	_gizmo.add_child(label)


func _shape(mesh: Mesh, material: Material, at: Vector3, turn: Vector3) -> MeshInstance3D:
	var shape := MeshInstance3D.new()
	shape.mesh = mesh
	shape.material_override = material
	shape.position = at
	shape.rotation_degrees = turn
	shape.layers = EDITOR_LAYER
	shape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return shape
