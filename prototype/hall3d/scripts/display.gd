@tool
extends Node
## How the hall reaches the screen. The hall's root builds one of these and
## never saves it into the scene.
##
## The desk camera renders the hall into a 640 by 360 view (the art grid). A
## second view of the same hall, from the same camera, finds the edges in its
## depth (edge_pass.gdshader). The picture is then scaled up by exactly 3 to
## 1920 by 1080 with nearest-neighbour filtering, through the style filter
## (style_filter.gdshader).
##
## Visual layer 20 is the editor's alone (marks' arrows and labels): the
## desk camera leaves it out. Layer 22 holds the edge pass's quad.

const Palette := preload("res://prototype/hall3d/scripts/palette_v2.gd")
const EdgeShader := preload("res://prototype/hall3d/shaders/edge_pass.gdshader")
const FilterShader := preload("res://prototype/hall3d/shaders/style_filter.gdshader")

const ART_SIZE := Vector2i(640, 360)
const SCALE := 3
## Layers 1 to 19: everything but the editor's own layer 20.
const SEEN_LAYERS := (1 << 19) - 1
const EDITOR_LAYER := 1 << 19
const EDGE_LAYER := 1 << 21
const MAX_COLOURS := 256

var art_view: SubViewport
var art_camera: Camera3D
var edge_view: SubViewport
var edge_camera: Camera3D
var picture: TextureRect
var filter_material := ShaderMaterial.new()

var _edge_material := ShaderMaterial.new()
var _canvas: CanvasLayer


func _init() -> void:
	name = "Display"
	art_view = _view("ArtView")
	art_view.positional_shadow_atlas_size = 4096
	art_camera = Camera3D.new()
	art_camera.name = "DeskCamera"
	art_camera.cull_mask = SEEN_LAYERS
	art_camera.current = true
	art_view.add_child(art_camera)

	edge_view = _view("EdgeView")
	# A light that casts shadows needs somewhere to draw them, even in this
	# view, or the view stops before the edge quad (Compatibility renderer).
	edge_view.positional_shadow_atlas_size = 256
	edge_camera = Camera3D.new()
	edge_camera.name = "EdgeCamera"
	edge_camera.cull_mask = SEEN_LAYERS | EDGE_LAYER
	edge_camera.current = true
	var black := Environment.new()
	black.background_mode = Environment.BG_COLOR
	black.background_color = Color.BLACK
	black.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	black.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	edge_camera.environment = black
	edge_view.add_child(edge_camera)
	var quad := MeshInstance3D.new()
	quad.name = "EdgeQuad"
	var mesh := QuadMesh.new()
	mesh.size = Vector2(2.0, 2.0)
	quad.mesh = mesh
	_edge_material.shader = EdgeShader
	_edge_material.render_priority = Material.RENDER_PRIORITY_MAX
	quad.material_override = _edge_material
	quad.layers = EDGE_LAYER
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	quad.extra_cull_margin = 16384.0
	quad.position = Vector3(0.0, 0.0, -1.0)
	edge_camera.add_child(quad)

	_canvas = CanvasLayer.new()
	_canvas.name = "Screen"
	add_child(_canvas)
	picture = TextureRect.new()
	picture.name = "Picture"
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.stretch_mode = TextureRect.STRETCH_SCALE
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.size = Vector2(ART_SIZE * SCALE)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	filter_material.shader = FilterShader
	filter_material.set_shader_parameter("art_size", Vector2(ART_SIZE))
	picture.material = filter_material
	_canvas.add_child(picture)


func _ready() -> void:
	picture.texture = art_view.get_texture()
	filter_material.set_shader_parameter("edge_tex", edge_view.get_texture())


## Places both cameras. `angle` is in degrees (tilt, turn, roll). `shift`
## slides the picture without turning the camera, so upright lines stay
## upright: y 0.33 raises the eye line a third of the way from the middle to
## the top, showing more floor.
func set_camera(at: Vector3, angle: Vector3, fov: float, shift: Vector2) -> void:
	for camera: Camera3D in [art_camera, edge_camera]:
		camera.position = at
		camera.rotation_degrees = angle
		camera.near = 0.05
		camera.far = 80.0
		if shift == Vector2.ZERO:
			camera.projection = Camera3D.PROJECTION_PERSPECTIVE
			camera.fov = fov
		else:
			var height := 2.0 * camera.near * tan(deg_to_rad(fov) * 0.5)
			var aspect := float(ART_SIZE.x) / float(ART_SIZE.y)
			camera.projection = Camera3D.PROJECTION_FRUSTUM
			camera.size = height
			camera.frustum_offset = Vector2(shift.x * height * aspect * 0.5, -shift.y * height * 0.5)
	_edge_material.set_shader_parameter("camera_position", at)


func set_environment(environment: Environment) -> void:
	art_camera.environment = environment


## Loads the palette lock's colours: names in `excluded_ramps` are left out.
func set_palette(excluded_ramps: PackedStringArray) -> void:
	var lock := Palette.lock_set(excluded_ramps)
	var colours: PackedColorArray = lock["colours"]
	var count := mini(colours.size(), MAX_COLOURS)
	var lab := PackedVector3Array()
	var rgb := PackedVector3Array()
	for i: int in count:
		var c := colours[i]
		lab.append(Palette.to_oklab(c))
		rgb.append(Vector3(c.r, c.g, c.b))
	filter_material.set_shader_parameter("palette_count", count)
	filter_material.set_shader_parameter("palette_lab", lab)
	filter_material.set_shader_parameter("palette_rgb", rgb)
	var line := Palette.colour("outline")
	filter_material.set_shader_parameter("outline_colour", Vector3(line.r, line.g, line.b))


func set_filter(setting: String, value: Variant) -> void:
	filter_material.set_shader_parameter(setting, value)


func set_edges(depth_threshold: float, crease_angle: float) -> void:
	_edge_material.set_shader_parameter("depth_threshold", depth_threshold)
	_edge_material.set_shader_parameter("crease_angle", crease_angle)


func _view(view_name: String) -> SubViewport:
	var view := SubViewport.new()
	view.name = view_name
	view.size = ART_SIZE
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.msaa_3d = Viewport.MSAA_DISABLED
	view.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	add_child(view)
	return view
