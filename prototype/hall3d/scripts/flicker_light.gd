@tool
class_name Hall3DFlicker
extends Node3D
## A flame and its light: the hearth's fire or a candle. Its brightness and
## colour wander with noise, and each flame has its own seed, so no two pulse
## in step. The light and flame are built here and never saved into a scene.
##
## The time of day scales it (energy_scale): candles by the setup's "Candles",
## the hearth by its "Hearth".

const Palette := preload("res://prototype/hall3d/scripts/palette_v2.gd")

## Which of the time of day's multipliers applies.
@export_enum("candle", "hearth") var kind := "candle":
	set(value):
		kind = value
		_rebuild()
## The light's colour when it burns low, and when it flares.
@export var colour := "fire_2":
	set(value):
		colour = value
		_rebuild()
@export var hot_colour := "fire_3":
	set(value):
		hot_colour = value
		_rebuild()
@export_range(0.0, 16.0, 0.05) var energy := 1.0
@export_range(0.1, 20.0, 0.05) var light_range := 2.5:
	set(value):
		light_range = value
		_rebuild()
## How much the brightness wanders, as a share of it.
@export_range(0.0, 1.0, 0.01) var flicker := 0.25
## How fast it wanders.
@export_range(0.1, 30.0, 0.1) var speed := 6.0
## 0 takes a seed from the node's place in the scene, so copies differ.
@export var noise_seed := 0:
	set(value):
		noise_seed = value
		_rebuild()
@export var shadows := false:
	set(value):
		shadows = value
		_rebuild()

@export_group("Flame")
## The size of one flame, in metres (width, height).
@export var flame_size := Vector2(0.018, 0.04):
	set(value):
		flame_size = value
		_rebuild()
@export_range(0, 12) var flames := 1:
	set(value):
		flames = value
		_rebuild()
## How far apart a fire's flames spread, side to side, in metres.
@export_range(0.0, 2.0, 0.01) var flame_spread := 0.0:
	set(value):
		flame_spread = value
		_rebuild()

## Set by the time of day: 0 puts the flame out.
var energy_scale := 1.0:
	set(value):
		energy_scale = value
		_update()

var _light: OmniLight3D
var _flames: Array[MeshInstance3D] = []
var _noise := FastNoiseLite.new()
var _time := 0.0


func _ready() -> void:
	_rebuild()


func _process(delta: float) -> void:
	_time += delta
	_update()


## The seed this flame's noise uses.
func seed_used() -> int:
	if noise_seed != 0:
		return noise_seed
	return hash(str(get_path())) & 0x7fffffff


func light() -> OmniLight3D:
	return _light


func _rebuild() -> void:
	if not is_inside_tree():
		return
	var old: Array[Node] = []
	old.append_array(_flames)
	if _light != null:
		old.append(_light)
	for node: Node in old:
		remove_child(node)
		node.queue_free()
	_flames.clear()
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = 1.0
	_noise.fractal_octaves = 2
	_noise.seed = seed_used()
	_time = float(seed_used() % 1000)
	_light = OmniLight3D.new()
	_light.name = "Light"
	_light.omni_range = light_range
	_light.omni_attenuation = 1.2
	_light.shadow_enabled = shadows
	_light.shadow_bias = 0.08
	_light.position = Vector3(0.0, flame_size.y, 0.0)
	add_child(_light, false, Node.INTERNAL_MODE_BACK)
	var colours := ["fire_1", "fire_2", "fire_3", "fire_4"] if kind == "hearth" else ["fire_3"]
	for i: int in flames:
		var flame := MeshInstance3D.new()
		var bigness := 1.0 if kind == "candle" else lerpf(1.0, 0.45, float(i % 4) / 3.0)
		flame.mesh = _teardrop(flame_size * bigness)
		flame.material_override = _flame_material(colours[i % colours.size()])
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var across := 0.0 if flames <= 1 else lerpf(-0.5, 0.5, float(i) / float(flames - 1)) * flame_spread
		# Hotter flames sit in front so the core shows through.
		flame.position = Vector3(across, 0.0, -0.01 * (i % 4))
		add_child(flame, false, Node.INTERNAL_MODE_BACK)
		_flames.append(flame)
	if flames > 0 and kind == "candle":
		var core := MeshInstance3D.new()
		core.mesh = _teardrop(flame_size * Vector2(0.5, 0.55))
		core.material_override = _flame_material("fire_4")
		core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		core.position = Vector3(0.0, 0.0, -0.002)
		add_child(core, false, Node.INTERNAL_MODE_BACK)
		_flames.append(core)
	_update()


func _update() -> void:
	if _light == null:
		return
	var n := _noise.get_noise_1d(_time * speed)
	var heat := 0.5 + 0.5 * _noise.get_noise_1d(_time * speed * 0.7 + 400.0)
	var lit := energy_scale > 0.001
	_light.visible = lit
	_light.light_energy = maxf(0.0, energy * energy_scale * (1.0 + flicker * n))
	_light.light_color = Palette.colour(colour).lerp(Palette.colour(hot_colour), clampf(heat, 0.0, 1.0))
	for i: int in _flames.size():
		var flame := _flames[i]
		flame.visible = lit
		var own := _noise.get_noise_1d(_time * speed * 1.3 + 50.0 * (i + 1))
		flame.scale = Vector3(1.0 + 0.15 * own, 1.0 + 0.35 * own + 0.2 * n, 1.0)


## A flat flame shape standing on its base: round below, pointed on top.
static func _teardrop(size: Vector2) -> ArrayMesh:
	var outline: Array[Vector2] = [
		Vector2(0.0, 0.0), Vector2(0.3, 0.05), Vector2(0.48, 0.2), Vector2(0.46, 0.4),
		Vector2(0.3, 0.62), Vector2(0.12, 0.84), Vector2(0.0, 1.0),
	]
	var points := PackedVector3Array()
	for p: Vector2 in outline:
		points.append(Vector3(p.x * size.x, p.y * size.y, 0.0))
	for k: int in range(outline.size() - 2, 0, -1):
		points.append(Vector3(-outline[k].x * size.x, outline[k].y * size.y, 0.0))
	var centre := Vector3(0.0, 0.3 * size.y, 0.0)
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	for k: int in points.size():
		vertices.append_array([centre, points[k], points[(k + 1) % points.size()]])
		normals.append_array([Vector3.BACK, Vector3.BACK, Vector3.BACK])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _flame_material(colour_name: String) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = Palette.colour(colour_name)
	material.disable_fog = true
	return material
