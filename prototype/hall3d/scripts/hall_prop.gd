@tool
class_name Hall3DProp
extends Node3D
## One prop in the 3D hall, with a model slot.
##
## If prototype/hall3d/models/<prop_name>.glb exists, the prop shows that
## model, fitted to the prop's real-world size (prop_specs.gd). If not, it
## builds a placeholder from simple shapes at that size, in palette v2. This
## happens in the editor as well as in play, so the hall always looks as it
## will. Nothing in the slot is saved into a scene: it is rebuilt each time.
##
## The "Imported model" settings fix a model that comes in turned, too big or
## off centre, without touching the file.

## How a model is made the prop's size. AUTO uses the prop's own way
## (prop_specs.gd): STRETCH for room pieces that must line up, BOX for most
## things. NONE shows the model as it comes, moved only by the fixes below.
enum Fit { AUTO, STRETCH, BOX, HEIGHT, WIDTH, NONE }

const Specs := preload("res://prototype/hall3d/scripts/prop_specs.gd")
const MODELS_DIR := "res://prototype/hall3d/models/"

## Where models are looked for. The test points this at its own folder.
static var models_dir := MODELS_DIR
## Whether props snap to their grid while being moved in the editor. The
## hall's root sets this from its "Snap in editor" setting.
static var snapping := true

## Placeholder meshes, by prop name and ramp, shared by every copy.
static var _placeholders := {}
## Models read straight from a .glb that the editor has not imported yet, by
## path, with the file's time, so a changed file is read again.
static var _raw_models := {}

## The file name in models/ without .glb: table for models/table.glb.
@export var prop_name := "":
	set(value):
		prop_name = value
		_refresh()

@export_group("Imported model")
@export_enum("Auto", "Stretch", "Box", "Height", "Width", "None") var fit: int = Fit.AUTO:
	set(value):
		fit = value
		_refresh()
## Turns the model before it is fitted. Many generators face +Z: try Y 180.
@export var model_rotation_degrees := Vector3.ZERO:
	set(value):
		model_rotation_degrees = value
		_refresh()
## Scales the model after it is fitted.
@export var model_scale := Vector3.ONE:
	set(value):
		model_scale = value
		_refresh()
## Moves the model after it is fitted, in metres.
@export var model_offset := Vector3.ZERO:
	set(value):
		model_offset = value
		_refresh()
## Shows the placeholder even when a model is there, to compare the two.
@export var use_placeholder := false:
	set(value):
		use_placeholder = value
		_refresh()
@export_tool_button("Reload model", "Reload") var reload_button := reload

@export_group("Placeholder")
## The colour ramp of a placeholder that comes in colours (coats, hats).
@export var placeholder_ramp := "":
	set(value):
		placeholder_ramp = value
		_refresh()

@export_group("Snapping")
## The grid this prop snaps to while moved in the editor, in metres. 0 uses
## the prop's own step: 0.5 for room pieces, 0.1 for furniture, 0.01 for
## clutter and for things fixed to a wall (windows, doors, posts, the quest
## board, the coat pegs).
@export_range(0.0, 2.0, 0.005) var grid_step := 0.0

## What the slot shows: "model", "placeholder", or "" when the prop has no
## name or spec.
var source := ""
## The model file shown, when source is "model".
var model_path := ""

var _slot: Node3D


func _ready() -> void:
	rebuild()
	if Engine.is_editor_hint():
		set_notify_local_transform(true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_LOCAL_TRANSFORM_CHANGED and Engine.is_editor_hint() and snapping:
		_snap()


## Looks for the model again and rebuilds the slot.
func reload() -> void:
	_forget_raw_model(model_file())
	rebuild()


## Drops every model read straight from a .glb, so each is read again.
static func forget_raw_models() -> void:
	for path: String in _raw_models.keys():
		_forget_raw_model(path)


static func _forget_raw_model(path: String) -> void:
	if _raw_models.has(path):
		(_raw_models[path]["scene"] as Node).free()
		_raw_models.erase(path)


func model_file() -> String:
	return models_dir.path_join(prop_name + ".glb")


## The node holding the model or placeholder, or null before it is built.
func slot() -> Node3D:
	return _slot


func rebuild() -> void:
	if _slot != null:
		remove_child(_slot)
		_slot.free()
	_slot = Node3D.new()
	_slot.name = "Model"
	add_child(_slot, false, Node.INTERNAL_MODE_FRONT)
	source = ""
	model_path = ""
	var model: Node3D = null if use_placeholder else _load_model()
	if model != null:
		_place(model)
		source = "model"
		model_path = model_file()
		return
	var mesh := _placeholder()
	if mesh != null:
		var shape := MeshInstance3D.new()
		shape.name = "Placeholder"
		shape.mesh = mesh
		_slot.add_child(shape)
		source = "placeholder"


## The bounding box of what the slot shows, in the prop's own space.
func bounds() -> AABB:
	if _slot == null:
		return AABB()
	return _bounds_of(_slot, _slot.transform)


func _refresh() -> void:
	if is_inside_tree():
		rebuild()


func _placeholder() -> ArrayMesh:
	var key := prop_name + "/" + placeholder_ramp
	if not _placeholders.has(key):
		_placeholders[key] = Specs.placeholder(prop_name, placeholder_ramp)
	return _placeholders[key]


func _load_model() -> Node3D:
	if prop_name.is_empty():
		return null
	var path := model_file()
	var model: Node3D = null
	if ResourceLoader.exists(path):
		var scene := load(path) as PackedScene
		if scene != null:
			model = scene.instantiate() as Node3D
	if model == null and FileAccess.file_exists(path):
		model = _raw_model(path)
	if model != null:
		use_vertex_colours(model)
	return model


## Colours a model by its vertex colours where it has them. A glTF file's
## vertex colours (COLOR_0) tint its base colour, but Godot's glTF import
## leaves them off on the file's first material, so a model coloured that way
## (as the guild hall's are) comes in mostly white.
static func use_vertex_colours(model: Node) -> void:
	var meshes: Array[Node] = model.find_children("*", "MeshInstance3D", true, false)
	if model is MeshInstance3D:
		meshes.append(model)
	for node: Node in meshes:
		var mesh := (node as MeshInstance3D).mesh
		if mesh == null:
			continue
		for surface: int in mesh.get_surface_count():
			var material := mesh.surface_get_material(surface) as BaseMaterial3D
			if material != null and (mesh.surface_get_format(surface) & Mesh.ARRAY_FORMAT_COLOR) != 0:
				material.vertex_color_use_as_albedo = true


## A .glb read with GLTFDocument, for a file the editor has not imported (or
## a run without the editor's import, as in the headless test).
func _raw_model(path: String) -> Node3D:
	var stamp := FileAccess.get_modified_time(path)
	var cached: Dictionary = _raw_models.get(path, {})
	if cached.is_empty() or int(cached["time"]) != stamp:
		_forget_raw_model(path)
		var document := GLTFDocument.new()
		var state := GLTFState.new()
		if document.append_from_file(path, state) != OK:
			push_warning("Hall 3D: could not read %s; showing the placeholder" % path)
			return null
		cached = {"time": stamp, "scene": document.generate_scene(state)}
		_raw_models[path] = cached
	return (cached["scene"] as Node).duplicate() as Node3D


## Puts a model in the slot: turned and scaled by the fixes, fitted to the
## prop's size, set on the prop's origin by its align point, then moved.
func _place(model: Node3D) -> void:
	var pivot := Node3D.new()
	pivot.name = "Fit"
	_slot.add_child(pivot)
	pivot.add_child(model)
	var turn := Basis.from_euler(model_rotation_degrees * (PI / 180.0))
	pivot.transform = Transform3D(turn * Basis.from_scale(model_scale), Vector3.ZERO)
	var mode: int = fit
	if mode == Fit.AUTO:
		mode = {"stretch": Fit.STRETCH, "height": Fit.HEIGHT, "width": Fit.WIDTH}.get(
			str(Specs.spec(prop_name).get("fit", "box")), Fit.BOX)
	if mode == Fit.NONE:
		pivot.position = model_offset
		return
	var box := _bounds_of(model, pivot.transform * model.transform)
	var factor := _fit_factor(mode, box.size, Specs.size_of(prop_name))
	pivot.transform = Transform3D(Basis.from_scale(factor), Vector3.ZERO) * pivot.transform
	var fitted := AABB(box.position * factor, box.size * factor)
	pivot.position -= fitted.position + fitted.size * Specs.align_of(prop_name)
	pivot.position += model_offset


static func _fit_factor(mode: int, have: Vector3, want: Vector3) -> Vector3:
	var ratio := Vector3(
		want.x / have.x if have.x > 0.0001 else 1.0,
		want.y / have.y if have.y > 0.0001 else 1.0,
		want.z / have.z if have.z > 0.0001 else 1.0)
	match mode:
		Fit.STRETCH:
			return ratio
		Fit.HEIGHT:
			return Vector3.ONE * ratio.y
		Fit.WIDTH:
			return Vector3.ONE * ratio.x
	var least := minf(ratio.x, minf(ratio.y, ratio.z))
	return Vector3.ONE * least


## The box round every visible shape under `node`, moved by `xform`.
static func _bounds_of(node: Node, xform: Transform3D) -> AABB:
	var out := AABB()
	var found := false
	if node is VisualInstance3D and not (node is Light3D):
		var box := xform * (node as VisualInstance3D).get_aabb()
		out = box
		found = box.size != Vector3.ZERO
	for child: Node in node.get_children(true):
		if child is Node3D:
			var inner := _bounds_of(child, xform * (child as Node3D).transform)
			if inner.size == Vector3.ZERO:
				continue
			out = out.merge(inner) if found else inner
			found = true
	return out


## Keeps a prop on its grid while it is moved in the editor: x and z on the
## grid, height on a finer one, and its turn about the vertical in steps.
func _snap() -> void:
	var rules := Specs.snapping_of(prop_name)
	var step: float = grid_step if grid_step > 0.0 else float(rules["grid"])
	var rise := minf(step, 0.05)
	var to := Vector3(snappedf(position.x, step), snappedf(position.y, rise), snappedf(position.z, step))
	var turn := deg_to_rad(float(rules["turn"]))
	var yaw := snappedf(rotation.y, turn)
	if not to.is_equal_approx(position):
		position = to
	if not is_equal_approx(yaw, rotation.y):
		rotation.y = yaw
