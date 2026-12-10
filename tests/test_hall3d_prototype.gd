extends GutTest
## The 3D hall look test (prototype/hall3d): the scene loads, every prop shows
## a model or a placeholder at its real size, a model dropped into the models
## folder takes the placeholder's place, every staging mark is filled in, and
## the light and filter settings reach what they drive. Runs headless, so it
## checks what is built, not how it looks.

const HallScene := preload("res://prototype/hall3d/hall3d.tscn")
const Specs := preload("res://prototype/hall3d/scripts/prop_specs.gd")
const Palette := preload("res://prototype/hall3d/scripts/palette_v2.gd")
const MarksExport := preload("res://prototype/hall3d/scripts/marks_export.gd")
const Display := preload("res://prototype/hall3d/scripts/display.gd")

const PROPS := "res://prototype/hall3d/props/"
const TEST_MODELS := "user://hall3d_test_models/"
const GROUPS: Array[String] = ["Room", "Furniture", "Clutter", "Lights", "Marks", "StandIns"]


func after_each() -> void:
	Hall3DProp.models_dir = Hall3DProp.MODELS_DIR
	Hall3DProp.forget_raw_models()
	if DirAccess.dir_exists_absolute(TEST_MODELS):
		for file: String in DirAccess.get_files_at(TEST_MODELS):
			DirAccess.remove_absolute(TEST_MODELS.path_join(file))
		DirAccess.remove_absolute(TEST_MODELS)


func _hall() -> Node3D:
	var hall := HallScene.instantiate() as Node3D
	add_child_autofree(hall)
	return hall


func _all(hall: Node, type: String) -> Array[Node]:
	return hall.find_children("*", type, true, false)


func _props(hall: Node) -> Array[Hall3DProp]:
	var out: Array[Hall3DProp] = []
	for node: Node in _all(hall, "Node3D"):
		if node is Hall3DProp:
			out.append(node as Hall3DProp)
	return out


## Writes a plain box, `size` metres, as models/<prop_name>.glb in the test's
## own models folder.
func _write_model(prop_name: String, size: Vector3) -> void:
	DirAccess.make_dir_recursive_absolute(TEST_MODELS)
	var scene := Node3D.new()
	scene.name = "Model"
	var shape := MeshInstance3D.new()
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, BoxMesh.new().get_mesh_arrays())
	shape.mesh = mesh
	shape.scale = size
	scene.add_child(shape)
	shape.owner = scene
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	assert_eq(document.append_from_scene(scene, state), OK, "the test model packs")
	assert_eq(document.write_to_filesystem(state, TEST_MODELS.path_join(prop_name + ".glb")), OK, "the test model saves")
	scene.free()


func _close(a: Vector3, b: Vector3, slack: float) -> bool:
	return absf(a.x - b.x) <= slack and absf(a.y - b.y) <= slack and absf(a.z - b.z) <= slack


func test_the_hall_loads_with_its_groups() -> void:
	var hall := _hall()
	for group: String in GROUPS:
		assert_true(hall.has_node(group), "the hall has a %s group" % group)
	assert_gt(_props(hall).size(), 100, "the hall is built from props")
	assert_eq(_all(hall.get_node("StandIns"), "Node3D").filter(func(n: Node) -> bool: return n is Hall3DStandIn).size(), 6,
		"six stand-in figures")


func test_every_prop_in_the_hall_shows_a_model_or_a_placeholder() -> void:
	var hall := _hall()
	for prop: Hall3DProp in _props(hall):
		assert_true(Specs.has(prop.prop_name), "%s: names a known prop (%s)" % [prop.name, prop.prop_name])
		assert_true(prop.source in ["model", "placeholder"], "%s: shows something (%s)" % [prop.name, prop.source])
		assert_gt(prop.bounds().size.length(), 0.0, "%s: what it shows has a size" % prop.name)


func test_every_prop_scene_builds_its_placeholder_at_its_real_size() -> void:
	for prop_name: String in Specs.names():
		var path := PROPS + prop_name + ".tscn"
		assert_true(ResourceLoader.exists(path), "%s has a scene" % prop_name)
		var prop := (load(path) as PackedScene).instantiate() as Hall3DProp
		add_child_autofree(prop)
		assert_eq(prop.prop_name, prop_name, "%s: the scene names its prop" % prop_name)
		assert_eq(prop.source, "placeholder", "%s: no model in the repo, so a placeholder" % prop_name)
		var want := Specs.size_of(prop_name)
		var box := prop.bounds()
		var slack := maxf(0.01, want.length() * 0.01)
		assert_true(_close(box.size, want, slack), "%s: placeholder is %s, the spec says %s" % [prop_name, box.size, want])
		var anchor := box.position + box.size * Specs.align_of(prop_name)
		assert_true(_close(anchor, Vector3.ZERO, slack), "%s: its align point sits on the origin (%s)" % [prop_name, anchor])


func test_a_model_in_the_models_folder_takes_the_placeholders_place() -> void:
	# Room pieces stretch to fit exactly; furniture keeps its proportions.
	_write_model("counter", Vector3(2.0, 1.0, 1.0))
	_write_model("table", Vector3(4.0, 2.0, 1.0))
	Hall3DProp.models_dir = TEST_MODELS
	var counter := (load(PROPS + "counter.tscn") as PackedScene).instantiate() as Hall3DProp
	add_child_autofree(counter)
	assert_eq(counter.source, "model", "the counter shows the model")
	assert_eq(counter.model_path, TEST_MODELS.path_join("counter.glb"))
	assert_true(_close(counter.bounds().size, Specs.size_of("counter"), 0.001), "stretched to the counter's size: %s" % counter.bounds().size)
	var table := (load(PROPS + "table.tscn") as PackedScene).instantiate() as Hall3DProp
	add_child_autofree(table)
	assert_eq(table.source, "model", "the table shows the model")
	var size := table.bounds().size
	var want := Specs.size_of("table")
	assert_almost_eq(size.x / size.y, 2.0, 0.001, "the model keeps its proportions")
	assert_true(size.x <= want.x + 0.001 and size.y <= want.y + 0.001 and size.z <= want.z + 0.001, "it fits the table's box: %s" % size)
	assert_almost_eq(table.bounds().position.y, 0.0, 0.001, "it stands on the floor")
	# The fixes: a quarter turn swaps its width and depth before the fit.
	table.fit = Hall3DProp.Fit.NONE
	table.model_rotation_degrees = Vector3(0.0, 90.0, 0.0)
	assert_true(_close(table.bounds().size, Vector3(1.0, 2.0, 4.0), 0.001), "turned and shown as it comes: %s" % table.bounds().size)
	table.use_placeholder = true
	assert_eq(table.source, "placeholder", "the placeholder can still be shown, to compare")


func test_the_whole_hall_swaps_in_a_model() -> void:
	_write_model("bell", Vector3(1.0, 1.0, 1.0))
	Hall3DProp.models_dir = TEST_MODELS
	var hall := _hall()
	var bell := hall.get_node("Clutter/OnCounter/Bell") as Hall3DProp
	assert_eq(bell.source, "model", "the bell on the counter is the model")
	assert_true(_close(bell.bounds().size, Specs.size_of("bell"), 0.001), "at the bell's size")
	var counter := hall.get_node("Furniture/Counter") as Hall3DProp
	assert_eq(counter.source, "placeholder", "props with no model keep their placeholders")


func test_every_mark_is_filled_in() -> void:
	var hall := _hall()
	var marks := MarksExport.marks_in(hall)
	assert_gt(marks.size(), 30, "the hall has its staging marks")
	var ids := {}
	var uses := {}
	for mark: Hall3DMark in marks:
		assert_eq(mark.missing_fields(), [] as Array[String], "%s: every field is filled in" % mark.name)
		assert_false(ids.has(mark.id), "%s: its id is its own" % mark.id)
		ids[mark.id] = true
		uses[mark.use] = true
		assert_true(mark.pose in Hall3DMark.POSES, "%s: a known pose (%s)" % [mark.id, mark.pose])
		assert_true(mark.facing in Hall3DMark.FACINGS, "%s: a known facing (%s)" % [mark.id, mark.facing])
		assert_true(mark.use in Hall3DMark.USES, "%s: a known use (%s)" % [mark.id, mark.use])
		assert_true(mark.layer in Hall3DMark.LAYERS, "%s: a known layer (%s)" % [mark.id, mark.layer])
		assert_eq(Hall3DMark.facing_for_yaw(mark.rotation_degrees.y), mark.facing, "%s: it is turned the way it faces" % mark.id)
	for use: String in ["seat", "wall", "queue", "talk", "door", "board"]:
		assert_true(uses.has(use), "some mark is for %s" % use)


func test_the_stand_ins_stand_on_marks() -> void:
	var hall := _hall()
	var seated := 0
	var uses := {}
	for node: Node in hall.get_node("StandIns").get_children():
		var person := node as Hall3DStandIn
		var mark := person.get_node_or_null(person.mark) as Hall3DMark
		assert_not_null(mark, "%s stands on a mark" % person.name)
		if mark == null:
			continue
		assert_true(_close(person.global_position, mark.global_position, 0.001), "%s is on %s" % [person.name, mark.id])
		assert_almost_eq(person.height, 1.7, 0.15, "%s is about 1.7 m tall" % person.name)
		seated += 1 if person.pose == "sit" else 0
		uses[mark.use] = true
	assert_gt(seated, 1, "some sit")
	assert_true(uses.has("queue") and uses.has("talk"), "one queues and one is at the counter")


func test_palette_v2_is_read_from_the_file() -> void:
	var colours := Palette.names()
	assert_eq(colours.size(), 161, "palette v2 has 161 colours")
	assert_eq(Palette.colour("outline").to_html(false), "17141f", "the outline colour")
	for colour_name: String in colours:
		var c := Palette.colour(colour_name)
		assert_false(c.r8 == 0 and c.g8 == 0 and c.b8 == 0, "%s is not pure black" % colour_name)
		assert_false(c.r8 == 255 and c.g8 == 255 and c.b8 == 255, "%s is not pure white" % colour_name)


func test_the_picture_is_640_by_360_scaled_by_3() -> void:
	var hall := _hall()
	var display: Node = hall.get("display")
	assert_eq(display.art_view.size, Vector2i(640, 360))
	assert_eq(display.picture.size, Vector2(1920, 1080))
	assert_eq(display.picture.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST)
	assert_eq(display.art_camera.cull_mask & Display.EDITOR_LAYER, 0, "the desk camera leaves out the editor's marks")


func test_the_filter_settings_reach_the_filter() -> void:
	var hall := _hall()
	var material: ShaderMaterial = hall.get("display").filter_material
	for setting: String in ["palette_lock", "dither", "outline", "grain"]:
		var was: bool = hall.get(setting)
		hall.set(setting, not was)
		assert_eq(material.get_shader_parameter(setting), not was, "%s switches" % setting)
		hall.set(setting, was)
	hall.set("outline_strength", 0.9)
	assert_almost_eq(float(material.get_shader_parameter("outline_strength")), 0.9, 0.0001, "outline strength reaches it")
	assert_eq(int(material.get_shader_parameter("palette_count")), 161, "the lock holds every colour")
	assert_false(bool(material.get_shader_parameter("grain")), "grain is off to begin with")


func test_each_time_of_day_sets_the_light() -> void:
	var hall := _hall()
	var sun := hall.get_node("Lights/Sun") as DirectionalLight3D
	var panes: Array[MeshInstance3D] = []
	for node: Node in _all(hall, "Node3D"):
		if node is Hall3DDaylight:
			panes.append((node as Hall3DDaylight).pane())
	assert_eq(panes.size(), 3, "three windows")
	hall.set("time_of_day", 1)
	assert_true(sun.visible, "the sun shines by day")
	for pane: MeshInstance3D in panes:
		var sky := (pane.material_override as StandardMaterial3D).albedo_color
		assert_gt(sky.get_luminance(), 0.5, "the windows are bright by day")
	hall.set("time_of_day", 3)
	assert_false(sun.visible, "no sun at night")
	for pane: MeshInstance3D in panes:
		var sky := (pane.material_override as StandardMaterial3D).albedo_color
		assert_lt(sky.get_luminance(), 0.25, "the windows are dark at night")
	var night: Hall3DLighting = hall.get("night")
	for node: Node in _all(hall, "Node3D"):
		if node is Hall3DFlicker:
			var flame := node as Hall3DFlicker
			var want := night.hearth if flame.kind == "hearth" else night.candles
			assert_almost_eq(flame.energy_scale, want, 0.0001, "%s burns as night says" % flame.get_parent().name)


func test_every_flame_flickers_to_its_own_seed() -> void:
	var hall := _hall()
	var seeds := {}
	var kinds := {}
	for node: Node in _all(hall, "Node3D"):
		if node is Hall3DFlicker:
			var flame := node as Hall3DFlicker
			assert_false(seeds.has(flame.seed_used()), "%s: its own seed" % flame.get_path())
			seeds[flame.seed_used()] = true
			kinds[flame.kind] = true
	assert_gt(seeds.size(), 4, "the hearth and the candles flicker")
	assert_true(kinds.has("hearth") and kinds.has("candle"))


func test_the_marks_file_matches_the_hall() -> void:
	var hall := _hall()
	await wait_process_frames(1)
	var now := MarksExport.project(hall, hall.call("desk_camera") as Camera3D)
	assert_eq(now["art_size"], [640, 360])
	for row: Dictionary in now["marks"]:
		assert_true(row["in_picture"], "%s: someone there shows in the picture" % row["id"])
	var file := FileAccess.get_file_as_string(MarksExport.PATH)
	assert_false(file.is_empty(), "hall3d_marks.json is there")
	var saved: Dictionary = JSON.parse_string(file)
	var saved_rows: Array = saved["marks"]
	var now_rows: Array = now["marks"]
	assert_eq(saved_rows.size(), now_rows.size(), "the file has every mark (export the marks again after moving them)")
	for i: int in mini(saved_rows.size(), now_rows.size()):
		var a: Dictionary = saved_rows[i]
		var b: Dictionary = now_rows[i]
		assert_eq(a["id"], b["id"], "mark %d is %s" % [i, b["id"]])
		assert_eq(Vector2(a["screen"][0], a["screen"][1]), Vector2(b["screen"][0], b["screen"][1]),
			"%s: the file has where it is now (export the marks again after moving them)" % b["id"])
