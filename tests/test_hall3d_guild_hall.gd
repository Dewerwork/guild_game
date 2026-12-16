extends GutTest
## The guild hall model in the 3D look test (prototype/hall3d/
## hall3d_guild_hall.tscn): the scene loads with every wall and the roof up,
## the model is coloured and at real size, the desk camera looks out over the
## counter, every window and flame lights the room, no piece of the hall asks
## for more lights than the renderer gives it, and the staging marks are filled
## in, clear of the furniture and saved. Runs headless, so it checks what is
## built, not how it looks.

const SCENE := "res://prototype/hall3d/hall3d_guild_hall.tscn"
const MESHES := "res://prototype/hall3d/guild_hall/meshes/"
const MarksExport := preload("res://prototype/hall3d/scripts/marks_export.gd")
const GROUPS: Array[String] = ["Room", "Lights", "Marks", "StandIns"]
## The renderer lights a mesh with at most this many omni lights, and as many
## spot lights again.
const LIGHTS_PER_MESH := 8


func _hall() -> Node3D:
	var hall := (load(SCENE) as PackedScene).instantiate() as Node3D
	add_child_autofree(hall)
	return hall


func _room(hall: Node) -> Hall3DWholeHall:
	return hall.get_node("Room") as Hall3DWholeHall


## The hall's collision boxes in the look test's space, by the name of the
## piece they belong to; the floor is left out.
func _furniture(hall: Node) -> Dictionary:
	var out := {}
	for node: Node in hall.find_children("*", "CollisionShape3D", true, false):
		var shape := node as CollisionShape3D
		if not shape.shape is BoxShape3D or str(shape.get_path()).contains("Foundation"):
			continue
		var size := (shape.shape as BoxShape3D).size
		out[str(shape.get_parent().get_parent().name)] = shape.global_transform * AABB(-size / 2.0, size)
	return out


func _floor(hall: Node) -> AABB:
	var shape := hall.find_child("Foundation", true, false).find_child("Shape", true, false) as CollisionShape3D
	var size := (shape.shape as BoxShape3D).size
	return shape.global_transform * AABB(-size / 2.0, size)


func test_the_guild_hall_loads_with_every_wall_up() -> void:
	var hall := _hall()
	for group: String in GROUPS:
		assert_true(hall.has_node(group), "the scene has a %s group" % group)
	var guild := hall.get_node("Room/GuildHall")
	for setting: String in ["show_front_wall", "show_right_wall", "show_roof", "show_trusses"]:
		assert_true(guild.get(setting), "%s: the clerk sees the whole room, not the cutaway" % setting)
	var own := guild.get_node("LocalLights") as Node3D
	assert_false(own.visible, "the hall's own lights are off: the look test lights it")
	assert_eq(hall.get_node("StandIns").get_children().filter(func(n: Node) -> bool: return n is Hall3DStandIn).size(), 6,
		"six stand-in figures")


func test_every_mesh_of_the_hall_loads() -> void:
	var files := Array(DirAccess.get_files_at(MESHES)).filter(func(f: String) -> bool: return f.ends_with(".glb"))
	assert_eq(files.size(), 47, "the hall comes as 47 meshes")
	for file: String in files:
		assert_not_null(load(MESHES + file) as PackedScene, "%s loads" % file)


func test_the_hall_is_coloured_by_its_vertex_colours() -> void:
	# Godot's glTF import leaves the first material of each file plain white.
	var hall := _hall()
	var coloured := 0
	for node: Node in hall.get_node("Room").find_children("*", "MeshInstance3D", true, false):
		var mesh := (node as MeshInstance3D).mesh
		if mesh == null:
			continue
		for surface: int in mesh.get_surface_count():
			var material := mesh.surface_get_material(surface) as BaseMaterial3D
			if material != null and (mesh.surface_get_format(surface) & Mesh.ARRAY_FORMAT_COLOR) != 0:
				coloured += 1
				assert_true(material.vertex_color_use_as_albedo, "%s, surface %d: coloured by its vertices" % [node.name, surface])
	assert_gt(coloured, 90, "most of the hall is vertex coloured")


func test_the_hall_is_at_real_size() -> void:
	var hall := _hall()
	assert_almost_eq(_floor(hall).end.y, 0.0, 0.01, "the floor is at 0")
	var boxes := _furniture(hall)
	for table: String in ["Table01", "Table02", "Table03"]:
		assert_almost_eq((boxes[table] as AABB).end.y, 0.75, 0.05, "%s is table height" % table)
	assert_almost_eq((boxes["MainCounter"] as AABB).end.y, 1.0, 0.08, "the counter is counter height")
	assert_almost_eq((boxes["DoorLeft"] as AABB).size.y, 2.1, 0.15, "the doors are door height")


func test_the_desk_camera_looks_out_over_the_counter() -> void:
	var hall := _hall()
	await wait_process_frames(1)
	var camera := hall.call("desk_camera") as Camera3D
	var boxes := _furniture(hall)
	var room := _floor(hall)
	var eye := camera.global_position
	assert_true(eye.x > room.position.x and eye.x < room.end.x and eye.z > room.position.z and eye.z < room.end.z,
		"the camera is inside the hall (%s)" % eye)
	assert_almost_eq(eye.y, 1.3, 0.1, "at seated eye height")
	assert_true((boxes["ClerkChair"] as AABB).grow(0.3).has_point(Vector3(eye.x, 0.5, eye.z)), "above the clerk's chair")
	var counter := boxes["MainCounter"] as AABB
	var top := Vector3(eye.x, counter.end.y, counter.get_center().z)
	assert_false(camera.is_position_behind(top), "the counter is in front of the clerk")
	assert_gt(camera.unproject_position(top).y, 180.0, "the counter is in the lower half of the picture")
	var door := (boxes["DoorLeft"] as AABB).merge(boxes["DoorRight"] as AABB)
	var middle := camera.unproject_position(door.get_center())
	assert_true(Rect2(0, 0, 640, 360).has_point(middle), "the door is in the picture (%s)" % middle)


func test_every_window_lets_in_daylight_and_no_glass_is_drawn() -> void:
	var hall := _hall()
	var room := _room(hall)
	var windows := room.windows()
	assert_eq(windows.size(), 9, "nine windows")
	assert_eq(room.daylights().size(), windows.size(), "a daylight at each")
	for daylight: Hall3DDaylight in room.daylights():
		assert_almost_eq(daylight.opening.y, 1.3, 0.1, "%s: a window's height" % daylight.name)
	var to_room := room.global_transform.affine_inverse()
	for node: Node in room.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if not mi.is_visible_in_tree() or mi.mesh == null:
			continue
		for surface: int in mi.mesh.get_surface_count():
			var material := mi.mesh.surface_get_material(surface)
			if material == null or material.resource_name != room.glass_material:
				continue
			var xform := to_room * mi.global_transform
			var vertices: PackedVector3Array = mi.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
			var in_window := 0
			for vertex: Vector3 in vertices:
				for window: AABB in windows:
					in_window += 1 if window.grow(0.02).has_point(xform * vertex) else 0
			assert_eq(in_window, 0, "%s: no window glass is drawn, so the sky shows" % mi.name)


func test_every_flame_lights_the_hall() -> void:
	var hall := _hall()
	var room := _room(hall)
	var flames := room.flames()
	var lights := room.flickers()
	assert_eq(lights.size(), flames.size(), "a light for every flame")
	assert_gt(lights.size(), 10, "the hearth, chandelier, sconces and candles")
	var hearths := lights.filter(func(f: Hall3DFlicker) -> bool: return f.kind == "hearth")
	assert_eq(hearths.size(), 1, "one hearth")
	if hearths.size() == 1:
		assert_true((hearths[0] as Hall3DFlicker).shadows, "the hearth casts shadows")
	var seeds := {}
	for i: int in lights.size():
		var light := lights[i]
		var box: AABB = flames[i]["box"]
		assert_true(box.grow(0.1).has_point(light.position), "%s sits at its flame" % light.name)
		assert_false(seeds.has(light.seed_used()), "%s: its own seed" % light.name)
		seeds[light.seed_used()] = true


func test_each_time_of_day_sets_the_light() -> void:
	var hall := _hall()
	var room := _room(hall)
	var sun := hall.get_node("Lights/Sun") as DirectionalLight3D
	hall.set("time_of_day", 1)
	assert_true(sun.visible, "the sun shines by day")
	for daylight: Hall3DDaylight in room.daylights():
		var sky := (daylight.pane().material_override as StandardMaterial3D).albedo_color
		assert_gt(sky.get_luminance(), 0.5, "%s is bright by day" % daylight.name)
	hall.set("time_of_day", 3)
	assert_false(sun.visible, "no sun at night")
	for daylight: Hall3DDaylight in room.daylights():
		var sky := (daylight.pane().material_override as StandardMaterial3D).albedo_color
		assert_lt(sky.get_luminance(), 0.25, "%s is dark at night" % daylight.name)
	var night: Hall3DLighting = hall.get("night")
	for flame: Hall3DFlicker in room.flickers():
		var want := night.hearth if flame.kind == "hearth" else night.candles
		assert_almost_eq(flame.energy_scale, want, 0.0001, "%s burns as night says" % flame.name)


func test_no_piece_of_the_hall_takes_more_lights_than_it_can_show() -> void:
	# A mesh shows only its first eight omni lights (and eight spot lights), so
	# the big pieces are cut into tiles and the lights kept short enough.
	var hall := _hall()
	await wait_process_frames(1)
	for time: int in [1, 3]:
		hall.set("time_of_day", time)
		var omnis: Array[AABB] = []
		var spots: Array[AABB] = []
		for node: Node in hall.find_children("*", "Light3D", true, false):
			var light := node as Light3D
			if not light.is_visible_in_tree():
				continue
			if light is OmniLight3D:
				omnis.append(light.global_transform * light.get_aabb())
			elif light is SpotLight3D:
				spots.append(light.global_transform * light.get_aabb())
		assert_gt(omnis.size(), LIGHTS_PER_MESH, "time %d: more lights in the hall than one mesh can take" % time)
		for group: String in ["Room", "StandIns"]:
			for node: Node in hall.get_node(group).find_children("*", "MeshInstance3D", true, false):
				var mi := node as MeshInstance3D
				if not mi.is_visible_in_tree() or mi.mesh == null:
					continue
				var box := mi.global_transform * mi.get_aabb()
				var o := omnis.filter(func(b: AABB) -> bool: return b.intersects(box)).size()
				var s := spots.filter(func(b: AABB) -> bool: return b.intersects(box)).size()
				assert_lte(o, LIGHTS_PER_MESH, "time %d, %s: %d omni lights reach it" % [time, mi.name, o])
				assert_lte(s, LIGHTS_PER_MESH, "time %d, %s: %d spot lights reach it" % [time, mi.name, s])


func test_a_long_triangle_is_cut_at_the_tile_borders() -> void:
	# One triangle 5 m long over 2 m cells: every piece inside one cell, the
	# area kept, the colours blended along the cut.
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(0.5, 0.5, 0.5), Vector3(5.5, 0.5, 0.5), Vector3(0.5, 1.5, 0.5)])
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK])
	arrays[Mesh.ARRAY_COLOR] = PackedColorArray([Color.BLACK, Color.WHITE, Color.BLACK])
	var slicer := Hall3DWholeHall.Slicer.new(arrays, Transform3D.IDENTITY, 2.0)
	var cells := slicer.by_cell()
	var out := slicer.arrays()
	var vertices: PackedVector3Array = out[Mesh.ARRAY_VERTEX]
	var colours: PackedColorArray = out[Mesh.ARRAY_COLOR]
	assert_eq(cells.keys().size(), 3, "it spans three cells")
	var area := 0.0
	for cell: Vector3i in cells:
		var triangles: Array = cells[cell]
		var bounds := AABB(Vector3(cell) * 2.0, Vector3.ONE * 2.0).grow(0.0001)
		for t: int in range(0, triangles.size(), 3):
			var a := vertices[triangles[t]]
			var b := vertices[triangles[t + 1]]
			var c := vertices[triangles[t + 2]]
			area += (b - a).cross(c - a).length() / 2.0
			for p: Vector3 in [a, b, c]:
				assert_true(bounds.has_point(p), "cell %s: %s is inside it" % [cell, p])
	assert_almost_eq(area, 2.5, 0.0001, "no area is lost or doubled")
	for i: int in vertices.size():
		if is_equal_approx(vertices[i].y, 0.5):
			assert_almost_eq(colours[i].r, (vertices[i].x - 0.5) / 5.0, 0.0001, "%s: the colour blends along the edge" % vertices[i])


func test_every_mark_is_filled_in_and_clear_of_the_furniture() -> void:
	var hall := _hall()
	var boxes := _furniture(hall)
	var marks := MarksExport.marks_in(hall)
	assert_gt(marks.size(), 30, "the hall has its staging marks")
	var ids := {}
	var uses := {}
	for mark: Hall3DMark in marks:
		assert_eq(mark.missing_fields(), [] as Array[String], "%s: every field is filled in" % mark.name)
		assert_false(ids.has(mark.id), "%s: its id is its own" % mark.id)
		ids[mark.id] = true
		uses[mark.use] = true
		assert_eq(Hall3DMark.facing_for_yaw(mark.rotation_degrees.y), mark.facing, "%s: it is turned the way it faces" % mark.id)
		if mark.pose == "sit":
			continue
		var p := mark.global_position
		var body := AABB(p + Vector3(-0.2, 0.3, -0.2), Vector3(0.4, 1.2, 0.4))
		for piece: String in boxes:
			assert_false((boxes[piece] as AABB).intersects(body), "%s: someone there stands clear of %s" % [mark.id, piece])
	for use: String in ["seat", "wall", "queue", "talk", "door", "board"]:
		assert_true(uses.has(use), "some mark is for %s" % use)


func test_the_stand_ins_stand_on_marks() -> void:
	var hall := _hall()
	var uses := {}
	for node: Node in hall.get_node("StandIns").get_children():
		var person := node as Hall3DStandIn
		var mark := person.get_node_or_null(person.mark) as Hall3DMark
		assert_not_null(mark, "%s stands on a mark" % person.name)
		if mark == null:
			continue
		assert_true(person.global_position.distance_to(mark.global_position) < 0.001, "%s is on %s" % [person.name, mark.id])
		uses[mark.use] = true
	for use: String in ["seat", "queue", "talk", "door"]:
		assert_true(uses.has(use), "someone is at a %s mark" % use)


func test_the_marks_file_matches_the_hall() -> void:
	var hall := _hall()
	await wait_process_frames(1)
	var path: String = hall.get("marks_file")
	assert_ne(path, MarksExport.PATH, "the guild hall keeps its own marks file")
	var now := MarksExport.project(hall, hall.call("desk_camera") as Camera3D)
	var shown := {}
	for row: Dictionary in now["marks"]:
		shown[row["id"]] = row["in_picture"]
	for id: String in ["counter_talk", "counter_queue_1", "counter_wait_1", "door", "wall_back_1"]:
		assert_true(shown.get(id, false), "%s: someone there shows in the picture" % id)
	var file := FileAccess.get_file_as_string(path)
	assert_false(file.is_empty(), "%s is there" % path)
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
