@tool
class_name Hall3DWholeHall
extends Node3D
## A whole hall made in another tool (the guild hall in guild_hall/), fitted
## to the look test. Put the hall's scene under this node, turned and scaled as
## it needs. This node then:
##
## - takes the glass out of the hall's windows, so the sky panes show through
##   them and sunlight comes in (it finds a window as a flat, wide piece of the
##   glass material);
## - puts out the hall's own lights, as the look test lights it by the time of
##   day;
## - puts a window daylight (Hall3DDaylight) in each window, and a flickering
##   light (Hall3DFlicker) at each flame, found by the flame material: flames
##   close together share one light, and a flame with embers by it is a hearth;
## - cuts the hall's big pieces (floor, walls, roof) into tiles, cutting the
##   triangles at the tiles' borders, because the Compatibility renderer lights
##   each piece by at most eight omni lights and eight spot lights, and a wall
##   in one piece would lose most of the hall's.
##
## What it adds is built here, from the hall as it stands, and never saved:
## move a table in the hall's own scene and its candle's light follows.

const Daylight := preload("res://prototype/hall3d/scripts/window_light.gd")
const Flicker := preload("res://prototype/hall3d/scripts/flicker_light.gd")

## The hall model's material names for window glass, flames and embers.
@export var glass_material := "Glazed":
	set(value):
		glass_material = value
		_refresh()
@export var flame_material := "flame":
	set(value):
		flame_material = value
		_refresh()
@export var ember_material := "ember":
	set(value):
		ember_material = value
		_refresh()
## Takes the glass out of the windows (bottles and the like keep theirs).
@export var clear_window_glass := true:
	set(value):
		clear_window_glass = value
		_refresh()
## Shows the lights the hall came with (a node called LocalLights).
@export var own_lights := false:
	set(value):
		own_lights = value
		_refresh()
@export var window_light := true:
	set(value):
		window_light = value
		_refresh()
@export var flame_light := true:
	set(value):
		flame_light = value
		_refresh()

@export_group("Flames")
## One candle's light. Flames that share a light make it brighter and reach
## further, by the square root of how many. The range is kept short so that no
## tile is reached by more than eight lights: the test checks it.
@export_range(0.0, 8.0, 0.05) var candle_energy := 0.45:
	set(value):
		candle_energy = value
		_refresh()
@export_range(0.5, 10.0, 0.05) var candle_range := 2.0:
	set(value):
		candle_range = value
		_refresh()
@export_range(0.0, 16.0, 0.05) var hearth_energy := 2.6:
	set(value):
		hearth_energy = value
		_refresh()
@export_range(1.0, 20.0, 0.1) var hearth_range := 7.0:
	set(value):
		hearth_range = value
		_refresh()
## Flames closer than this (metres) share one light: a chandelier's candles,
## or the tongues of a fire.
@export_range(0.05, 2.0, 0.05) var flame_merge := 0.6:
	set(value):
		flame_merge = value
		_refresh()

@export_group("Windows")
@export_range(1.0, 20.0, 0.1) var window_fill_range := 4.0:
	set(value):
		window_fill_range = value
		_refresh()
## How wide each window's fill light is, in degrees from its middle. Narrow
## enough that no piece of the hall is lit by more than eight of them.
@export_range(10.0, 80.0, 1.0) var window_fill_angle := 35.0:
	set(value):
		window_fill_angle = value
		_refresh()
@export_range(0, 64) var window_motes := 12:
	set(value):
		window_motes = value
		_refresh()

@export_group("Tiles")
## The size of the tiles the big pieces are cut into, in metres. 0 leaves
## them whole.
@export_range(0.0, 8.0, 0.1) var tile_size := 2.0:
	set(value):
		tile_size = value
		_refresh()

var _added: Array[Node] = []
var _hidden: Array[MeshInstance3D] = []
var _windows: Array[AABB] = []
var _flames: Array[Dictionary] = []


func _ready() -> void:
	rebuild()


## The windows found, as boxes in this node's space.
func windows() -> Array[AABB]:
	return _windows


## The flames found: each a Dictionary with "at" (this node's space), "count"
## (flames sharing the light) and "kind" (candle or hearth).
func flames() -> Array[Dictionary]:
	return _flames


func daylights() -> Array[Hall3DDaylight]:
	var out: Array[Hall3DDaylight] = []
	for node: Node in _added:
		if node is Hall3DDaylight:
			out.append(node as Hall3DDaylight)
	return out


func flickers() -> Array[Hall3DFlicker]:
	var out: Array[Hall3DFlicker] = []
	for node: Node in _added:
		if node is Hall3DFlicker:
			out.append(node as Hall3DFlicker)
	return out


## The pieces drawn in place of the hall's own: its big pieces cut into tiles,
## and anything with window glass taken out.
func tiles() -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for node: Node in _added:
		if node is MeshInstance3D:
			out.append(node as MeshInstance3D)
	return out


func rebuild() -> void:
	_clear()
	if not is_inside_tree():
		return
	for node: Node in find_children("LocalLights", "", true, false):
		if node is Node3D:
			(node as Node3D).visible = own_lights
	var meshes: Array[MeshInstance3D] = []
	for node: Node in find_children("*", "MeshInstance3D", true, false):
		if not _added.has(node):
			meshes.append(node as MeshInstance3D)
	var to_here := global_transform.affine_inverse()
	var embers: Array[AABB] = []
	var flame_points: Array[AABB] = []
	var window_surfaces := {}
	for mi: MeshInstance3D in meshes:
		if mi.mesh == null:
			continue
		var xform := to_here * mi.global_transform
		for surface: int in mi.mesh.get_surface_count():
			var material_name := _material_name(mi, surface)
			if material_name == ember_material:
				embers.append_array(_clusters(mi.mesh, surface, xform, 0.3))
			elif material_name == flame_material:
				flame_points.append_array(_clusters(mi.mesh, surface, xform, 0.05))
			elif material_name == glass_material:
				# A window's glass can be a pane and an arch apart from it.
				var panes := _clusters(mi.mesh, surface, xform, 1.0)
				var all_windows := not panes.is_empty()
				for pane: AABB in panes:
					if _is_window(pane):
						_windows.append(pane)
					else:
						all_windows = false
				if all_windows:
					window_surfaces[mi] = window_surfaces.get(mi, []) + [surface]
	_find_flames(flame_points, embers)
	for mi: MeshInstance3D in meshes:
		# A piece the hall's own switches hide (a cutaway wall, the roof) is
		# cut too: its tiles sit beside it, so they show when it would.
		if not mi.visible or mi.mesh == null:
			continue
		var skip: Array = window_surfaces.get(mi, []) if clear_window_glass else []
		var big := tile_size > 0.0 and _longest_side(to_here * mi.global_transform * mi.get_aabb()) > tile_size * 1.5
		if big or not skip.is_empty():
			_cut(mi, skip)
	if window_light:
		_add_daylights()
	if flame_light:
		_add_flickers()
	var hall := _look_test()
	if hall != null:
		hall.call("apply_light")


func _refresh() -> void:
	if is_node_ready():
		rebuild()


func _clear() -> void:
	for node: Node in _added:
		if is_instance_valid(node):
			node.get_parent().remove_child(node)
			node.free()
	_added.clear()
	for mi: MeshInstance3D in _hidden:
		if is_instance_valid(mi):
			mi.visible = true
	_hidden.clear()
	_windows.clear()
	_flames.clear()


func _look_test() -> Node:
	var node := get_parent()
	while node != null:
		if node.has_method("apply_light") and node.has_method("desk_camera"):
			return node
		node = node.get_parent()
	return null


static func _material_name(mi: MeshInstance3D, surface: int) -> String:
	var material := mi.get_surface_override_material(surface)
	if material == null:
		material = mi.mesh.surface_get_material(surface)
	return material.resource_name if material != null else ""


static func _longest_side(box: AABB) -> float:
	return maxf(box.size.x, maxf(box.size.y, box.size.z))


## A pane of window glass: flat across the wall, and wide and tall enough to
## see through.
static func _is_window(box: AABB) -> bool:
	var thin := minf(box.size.x, box.size.z)
	var across := maxf(box.size.x, box.size.z)
	return thin < 0.15 and across > 0.4 and box.size.y > 0.4


## A surface's vertices, in `xform`'s space, gathered into boxes: points
## within `gap` of a box join it.
static func _clusters(mesh: Mesh, surface: int, xform: Transform3D, gap: float) -> Array[AABB]:
	var boxes: Array[AABB] = []
	var vertices: PackedVector3Array = mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
	for vertex: Vector3 in vertices:
		var p := xform * vertex
		var placed := false
		for i: int in boxes.size():
			if boxes[i].grow(gap).has_point(p):
				boxes[i] = boxes[i].expand(p)
				placed = true
				break
		if not placed:
			boxes.append(AABB(p, Vector3.ZERO))
	return _merge(boxes, gap)


static func _merge(boxes: Array[AABB], gap: float) -> Array[AABB]:
	var out: Array[AABB] = boxes.duplicate()
	var merged := true
	while merged:
		merged = false
		for i: int in out.size():
			for j: int in range(i + 1, out.size()):
				if out[i].grow(gap).intersects(out[j]):
					out[i] = out[i].merge(out[j])
					out.remove_at(j)
					merged = true
					break
			if merged:
				break
	return out


## Gathers the flames into lights: flames within flame_merge of each other
## share one.
func _find_flames(points: Array[AABB], embers: Array[AABB]) -> void:
	for box: AABB in _merge(points, flame_merge):
		var count := 0
		for flame: AABB in points:
			if box.encloses(flame):
				count += 1
		var kind := "candle"
		for ember: AABB in embers:
			if ember.grow(0.3).intersects(box):
				kind = "hearth"
		var at := box.get_center()
		at.y = box.position.y
		_flames.append({"at": at, "count": maxi(count, 1), "kind": kind, "box": box})


func _add_daylights() -> void:
	var middle := Vector3.ZERO
	for pane: AABB in _windows:
		middle += pane.get_center()
	if not _windows.is_empty():
		middle /= _windows.size()
	for i: int in _windows.size():
		var pane := _windows[i]
		var centre := pane.get_center()
		var across_x := pane.size.x >= pane.size.z
		var inward := Vector3(0.0, 0.0, signf(middle.z - centre.z)) if across_x else Vector3(signf(middle.x - centre.x), 0.0, 0.0)
		var daylight := Daylight.new()
		daylight.name = "Window%d" % (i + 1)
		daylight.opening = Vector2(pane.size.x if across_x else pane.size.z, pane.size.y)
		daylight.fill_range = window_fill_range
		daylight.fill_angle = window_fill_angle
		daylight.motes = window_motes
		daylight.transform = Transform3D(Basis.looking_at(inward, Vector3.UP), Vector3(centre.x, pane.position.y, centre.z))
		_add(daylight)


func _add_flickers() -> void:
	for i: int in _flames.size():
		var flame := _flames[i]
		var hearth: bool = flame["kind"] == "hearth"
		var count: int = flame["count"]
		var light := Flicker.new()
		light.name = ("Hearth%d" if hearth else "Flame%d") % (i + 1)
		light.position = flame["at"]
		light.kind = "hearth" if hearth else "candle"
		light.flames = 0
		if hearth:
			light.colour = "fire_1"
			light.hot_colour = "fire_2"
			light.energy = hearth_energy
			light.light_range = hearth_range
			light.flicker = 0.2
			light.speed = 4.0
			light.shadows = true
		else:
			light.colour = "fire_2"
			light.hot_colour = "fire_3"
			light.energy = candle_energy * sqrt(float(count))
			light.light_range = candle_range * (1.0 + 0.25 * (sqrt(float(count)) - 1.0))
			light.flicker = 0.3
			light.speed = 7.0
		_add(light)


func _add(node: Node3D) -> void:
	add_child(node)
	_added.append(node)


## Draws `mi` as tiles of about tile_size, leaving out the surfaces in `skip`,
## and hides `mi` itself. The tiles sit beside it, so the hall's switches that
## hide its parts hide them too.
func _cut(mi: MeshInstance3D, skip: Array) -> void:
	var size := tile_size if tile_size > 0.0 else 1000.0
	var to_here := global_transform.affine_inverse() * mi.global_transform
	var cells := {}
	for surface: int in mi.mesh.get_surface_count():
		if skip.has(surface):
			continue
		var split := Slicer.new(mi.mesh.surface_get_arrays(surface), to_here, size)
		var by_cell := split.by_cell()
		var arrays := split.arrays()
		var material := mi.get_surface_override_material(surface)
		if material == null:
			material = mi.mesh.surface_get_material(surface)
		for cell: Vector3i in by_cell:
			if not cells.has(cell):
				cells[cell] = ArrayMesh.new()
			_add_surface(cells[cell] as ArrayMesh, arrays, PackedInt32Array(by_cell[cell]), material)
	var n := 0
	for cell: Vector3i in cells:
		n += 1
		var tile := MeshInstance3D.new()
		tile.name = "%sTile%d" % [mi.name, n]
		tile.mesh = cells[cell]
		tile.transform = mi.transform
		tile.cast_shadow = mi.cast_shadow
		tile.layers = mi.layers
		mi.get_parent().add_child(tile)
		_added.append(tile)
	mi.visible = false
	_hidden.append(mi)


## Adds to `mesh` the triangles of `arrays` listed in `triangles` (three
## vertex indices each), with every vertex attribute it has.
static func _add_surface(mesh: ArrayMesh, arrays: Array, triangles: PackedInt32Array, material: Material) -> void:
	var remap := {}
	var order := PackedInt32Array()
	var indices := PackedInt32Array()
	indices.resize(triangles.size())
	for i: int in triangles.size():
		var old := triangles[i]
		if not remap.has(old):
			remap[old] = order.size()
			order.append(old)
		indices[i] = remap[old]
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = _pick_vector3(arrays[Mesh.ARRAY_VERTEX], order)
	if arrays[Mesh.ARRAY_NORMAL] != null:
		out[Mesh.ARRAY_NORMAL] = _pick_vector3(arrays[Mesh.ARRAY_NORMAL], order)
	if arrays[Mesh.ARRAY_TANGENT] != null:
		var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
		var picked := PackedFloat32Array()
		picked.resize(order.size() * 4)
		for i: int in order.size():
			for k: int in 4:
				picked[i * 4 + k] = tangents[order[i] * 4 + k]
		out[Mesh.ARRAY_TANGENT] = picked
	if arrays[Mesh.ARRAY_COLOR] != null:
		var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		var picked := PackedColorArray()
		picked.resize(order.size())
		for i: int in order.size():
			picked[i] = colours[order[i]]
		out[Mesh.ARRAY_COLOR] = picked
	for slot: int in [Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
		if arrays[slot] != null:
			var uvs: PackedVector2Array = arrays[slot]
			var picked := PackedVector2Array()
			picked.resize(order.size())
			for i: int in order.size():
				picked[i] = uvs[order[i]]
			out[slot] = picked
	out[Mesh.ARRAY_INDEX] = indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	mesh.surface_set_material(mesh.get_surface_count() - 1, material)


static func _pick_vector3(source: PackedVector3Array, order: PackedInt32Array) -> PackedVector3Array:
	var picked := PackedVector3Array()
	picked.resize(order.size())
	for i: int in order.size():
		picked[i] = source[order[i]]
	return picked


## Sorts one surface's triangles into grid cells, cutting the triangles that
## cross a cell's border along it, so every cell's piece stays inside the cell.
## (A wall is often a few long triangles: sorted whole, every piece would still
## be as long as the wall, and a light reaches a piece by its bounds.)
class Slicer:
	const EPSILON := 0.001

	var _size: float
	var _vertices: PackedVector3Array
	var _here := PackedVector3Array()
	var _normals: PackedVector3Array
	var _tangents: PackedFloat32Array
	var _colours: PackedColorArray
	var _uvs: PackedVector2Array
	var _uv2s: PackedVector2Array
	var _indices: PackedInt32Array
	var _source: Array

	func _init(arrays: Array, to_here: Transform3D, size: float) -> void:
		_source = arrays
		_size = size
		_vertices = arrays[Mesh.ARRAY_VERTEX]
		_normals = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
		_tangents = arrays[Mesh.ARRAY_TANGENT] if arrays[Mesh.ARRAY_TANGENT] != null else PackedFloat32Array()
		_colours = arrays[Mesh.ARRAY_COLOR] if arrays[Mesh.ARRAY_COLOR] != null else PackedColorArray()
		_uvs = arrays[Mesh.ARRAY_TEX_UV] if arrays[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
		_uv2s = arrays[Mesh.ARRAY_TEX_UV2] if arrays[Mesh.ARRAY_TEX_UV2] != null else PackedVector2Array()
		_indices = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(_vertices.size()))
		_here.resize(_vertices.size())
		for i: int in _vertices.size():
			_here[i] = to_here * _vertices[i]

	## {cell: Array of vertex indices, three to a triangle}.
	func by_cell() -> Dictionary:
		var out := {}
		for t: int in range(0, _indices.size() - 2, 3):
			var triangle := [_indices[t], _indices[t + 1], _indices[t + 2]]
			for piece: Array in _slice(triangle):
				var cell := _cell_of(piece)
				if not out.has(cell):
					out[cell] = []
				for k: int in range(1, piece.size() - 1):
					(out[cell] as Array).append_array([piece[0], piece[k], piece[k + 1]])
		return out

	## The surface's arrays with the vertices the cuts made.
	func arrays() -> Array:
		var out := _source.duplicate()
		out[Mesh.ARRAY_VERTEX] = _vertices
		if not _normals.is_empty():
			out[Mesh.ARRAY_NORMAL] = _normals
		if not _tangents.is_empty():
			out[Mesh.ARRAY_TANGENT] = _tangents
		if not _colours.is_empty():
			out[Mesh.ARRAY_COLOR] = _colours
		if not _uvs.is_empty():
			out[Mesh.ARRAY_TEX_UV] = _uvs
		if not _uv2s.is_empty():
			out[Mesh.ARRAY_TEX_UV2] = _uv2s
		return out

	## The triangle cut along every grid plane it crosses: convex pieces, each
	## inside one cell.
	func _slice(triangle: Array) -> Array:
		var pieces := [triangle]
		for axis: int in 3:
			var low := INF
			var high := -INF
			for i: int in triangle:
				low = minf(low, _here[i][axis])
				high = maxf(high, _here[i][axis])
			var first := floori((low + EPSILON) / _size) + 1
			var last := floori((high - EPSILON) / _size)
			for plane: int in range(first, last + 1):
				var cut := []
				for piece: Array in pieces:
					cut.append_array(_split(piece, axis, plane * _size))
				pieces = cut
		return pieces

	## `piece` cut by the plane where `axis` equals `at`: the parts on each
	## side that have area.
	func _split(piece: Array, axis: int, at: float) -> Array:
		var below := []
		var above := []
		for k: int in piece.size():
			var a: int = piece[k]
			var b: int = piece[(k + 1) % piece.size()]
			var da: float = _here[a][axis] - at
			var db: float = _here[b][axis] - at
			if da <= 0.0:
				below.append(a)
			if da >= 0.0:
				above.append(a)
			if (da < 0.0 and db > 0.0) or (da > 0.0 and db < 0.0):
				var middle := _between(a, b, da / (da - db))
				below.append(middle)
				above.append(middle)
		var out := []
		for part: Array in [below, above]:
			if part.size() >= 3:
				out.append(part)
		return out

	## A new vertex `t` of the way from `a` to `b`.
	func _between(a: int, b: int, t: float) -> int:
		_vertices.append(_vertices[a].lerp(_vertices[b], t))
		_here.append(_here[a].lerp(_here[b], t))
		if not _normals.is_empty():
			_normals.append(_normals[a].lerp(_normals[b], t).normalized())
		if not _tangents.is_empty():
			var ta := Vector3(_tangents[a * 4], _tangents[a * 4 + 1], _tangents[a * 4 + 2])
			var tb := Vector3(_tangents[b * 4], _tangents[b * 4 + 1], _tangents[b * 4 + 2])
			var tangent := ta.lerp(tb, t).normalized()
			_tangents.append_array([tangent.x, tangent.y, tangent.z, _tangents[a * 4 + 3]])
		if not _colours.is_empty():
			_colours.append(_colours[a].lerp(_colours[b], t))
		if not _uvs.is_empty():
			_uvs.append(_uvs[a].lerp(_uvs[b], t))
		if not _uv2s.is_empty():
			_uv2s.append(_uv2s[a].lerp(_uv2s[b], t))
		return _vertices.size() - 1

	func _cell_of(piece: Array) -> Vector3i:
		var middle := Vector3.ZERO
		for i: int in piece:
			middle += _here[i]
		middle /= piece.size()
		return Vector3i(floori(middle.x / _size), floori(middle.y / _size), floori(middle.z / _size))
