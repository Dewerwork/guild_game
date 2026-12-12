@tool
class_name Hall3DDaylight
extends Node3D
## The daylight at one window: the sky in its panes, a soft fill light into
## the room, a faint shaft of sunlight in the air, and dust motes drifting in
## it. It sits just behind the window's frame, apart from the model slot, so
## a generated window model keeps it. The time of day sets it (apply); it is
## built here and never saved into a scene.
##
## Its origin is the middle of the bottom of the glass; the room is toward −Z.

const Palette := preload("res://prototype/hall3d/scripts/palette_v2.gd")
const ShaftShader := preload("res://prototype/hall3d/shaders/sun_shaft.gdshader")

## The glazed opening, in metres (width, height).
@export var opening := Vector2(0.94, 1.94):
	set(value):
		opening = value
		_rebuild()
## How far the fill light reaches into the room.
@export_range(1.0, 20.0, 0.1) var fill_range := 7.0:
	set(value):
		fill_range = value
		_rebuild()
## How wide the fill light's cone is, in degrees from its middle.
@export_range(10.0, 80.0, 1.0) var fill_angle := 60.0:
	set(value):
		fill_angle = value
		_rebuild()
@export_range(0, 64) var motes := 14:
	set(value):
		motes = value
		_rebuild()

var _pane: MeshInstance3D
var _fill: SpotLight3D
var _shaft: MeshInstance3D
var _motes: CPUParticles3D
var _pane_material := StandardMaterial3D.new()
var _shaft_material := ShaderMaterial.new()
var _sun := Vector3(0.0, -0.5, 0.85).normalized()
var _shaft_on := false
var _motes_on := false


func _ready() -> void:
	_rebuild()


func pane() -> MeshInstance3D:
	return _pane


func fill() -> SpotLight3D:
	return _fill


func shaft() -> MeshInstance3D:
	return _shaft


func motes_node() -> CPUParticles3D:
	return _motes


## Sets the window for a time of day. `sun` is the direction the sunlight
## travels, in the hall's space.
func apply(setup: Hall3DLighting, sun: Vector3) -> void:
	if _pane == null:
		_rebuild()
	var sky := Palette.colour(setup.window_colour)
	var bright := setup.window_brightness
	_pane_material.albedo_color = Color(sky.r * bright, sky.g * bright, sky.b * bright)
	_fill.light_color = Palette.colour(setup.window_fill_colour)
	_fill.light_energy = setup.window_fill_energy
	_fill.visible = setup.window_fill_energy > 0.001
	_sun = (global_basis.inverse() * sun).normalized()
	_shaft_on = setup.sun_energy > 0.001 and setup.shaft_strength > 0.001 and _sun.y < -0.05 and _sun.z < 0.0
	_shaft_material.set_shader_parameter("colour", Palette.colour(setup.shaft_colour))
	_shaft_material.set_shader_parameter("strength", setup.shaft_strength * minf(setup.sun_energy, 2.0) * 0.5)
	_shaft.mesh = _shaft_mesh() if _shaft_on else null
	_shaft.visible = _shaft_on
	_motes_on = setup.dust_motes and setup.sun_energy > 0.001 and _sun.y < -0.05
	_place_motes()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	for node: Node in [_pane, _fill, _shaft, _motes]:
		if node != null:
			remove_child(node)
			node.queue_free()
	_pane_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_pane_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_pane_material.disable_fog = true
	_pane = MeshInstance3D.new()
	_pane.name = "Pane"
	var quad := QuadMesh.new()
	quad.size = opening
	_pane.mesh = quad
	_pane.material_override = _pane_material
	_pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pane.position = Vector3(0.0, opening.y * 0.5, 0.0)
	add_child(_pane, false, Node.INTERNAL_MODE_BACK)

	_fill = SpotLight3D.new()
	_fill.name = "Fill"
	_fill.spot_range = fill_range
	_fill.spot_angle = fill_angle
	_fill.spot_attenuation = 1.0
	_fill.shadow_enabled = false
	_fill.position = Vector3(0.0, opening.y * 0.6, -0.3)
	_fill.rotation_degrees = Vector3(-30.0, 0.0, 0.0)
	add_child(_fill, false, Node.INTERNAL_MODE_BACK)

	_shaft_material.shader = ShaftShader
	_shaft = MeshInstance3D.new()
	_shaft.name = "Shaft"
	_shaft.material_override = _shaft_material
	_shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shaft.extra_cull_margin = 4.0
	add_child(_shaft, false, Node.INTERNAL_MODE_BACK)

	_motes = CPUParticles3D.new()
	_motes.name = "Motes"
	_motes.amount = maxi(motes, 1)
	_motes.lifetime = 9.0
	_motes.preprocess = 9.0
	_motes.randomness = 0.5
	_motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_motes.direction = Vector3(0.3, 0.2, -0.3)
	_motes.spread = 180.0
	_motes.gravity = Vector3(0.0, -0.004, 0.0)
	_motes.initial_velocity_min = 0.01
	_motes.initial_velocity_max = 0.05
	_motes.scale_amount_min = 0.7
	_motes.scale_amount_max = 1.2
	var speck := QuadMesh.new()
	speck.size = Vector2(0.024, 0.024)
	var speck_material := StandardMaterial3D.new()
	speck_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	speck_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	speck_material.albedo_color = Palette.colour("cream_3")
	speck_material.disable_fog = true
	speck.material = speck_material
	_motes.mesh = speck
	_motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_motes, false, Node.INTERNAL_MODE_BACK)
	_place_motes()


## How far the shaft runs before its top edge reaches the floor.
func _shaft_length() -> float:
	var top := global_position.y + opening.y
	return clampf(top / maxf(-(global_basis * _sun).y, 0.05), 0.5, 12.0)


## The opening swept along the sunlight: four long sides, faded toward the
## far end (uv.x) and toward their edges (uv.y).
func _shaft_mesh() -> ArrayMesh:
	var half := opening.x * 0.5
	var corners: Array[Vector3] = [
		Vector3(-half, 0.0, 0.0), Vector3(half, 0.0, 0.0),
		Vector3(half, opening.y, 0.0), Vector3(-half, opening.y, 0.0)]
	var reach := _sun * _shaft_length()
	var vertices := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for side: int in 4:
		var a := corners[side]
		var b := corners[(side + 1) % 4]
		var start := vertices.size()
		vertices.append_array([a, b, b + reach, a + reach])
		uvs.append_array([Vector2(0.0, 0.0), Vector2(0.0, 1.0), Vector2(1.0, 1.0), Vector2(1.0, 0.0)])
		indices.append_array([start, start + 1, start + 2, start, start + 2, start + 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _place_motes() -> void:
	if _motes == null:
		return
	var length := _shaft_length() if _sun.y < -0.05 else 3.0
	_motes.position = Vector3(0.0, opening.y * 0.5, 0.0) + _sun * length * 0.35
	_motes.emission_box_extents = Vector3(opening.x * 0.6, opening.y * 0.45, 0.6)
	_motes.visible = _motes_on
	_motes.emitting = _motes_on
