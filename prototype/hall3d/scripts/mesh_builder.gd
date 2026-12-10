@tool
extends RefCounted
## Puts a placeholder together from boxes, cylinders and spheres, in metres,
## and bakes it into one mesh with one surface per palette colour. The shapes'
## vertices are worked out here rather than read back from the renderer, so a
## placeholder builds the same way headless, in the editor and in play.

const Materials := preload("res://prototype/hall3d/scripts/materials.gd")

## Colour name -> its pieces, [vertices, normals, indices] each, in the
## order the colours were first used.
var _surfaces := {}


## A box with its centre at `centre`.
func box(colour_name: String, size: Vector3, centre: Vector3, rotation_degrees: Vector3 = Vector3.ZERO) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_add(colour_name, mesh, _xform(centre, rotation_degrees))


## A box between two corners.
func block(colour_name: String, from: Vector3, to: Vector3) -> void:
	var low := Vector3(minf(from.x, to.x), minf(from.y, to.y), minf(from.z, to.z))
	var high := Vector3(maxf(from.x, to.x), maxf(from.y, to.y), maxf(from.z, to.z))
	box(colour_name, high - low, (low + high) * 0.5)


## An upright cylinder (or a cone, with a different top radius) centred at
## `centre`. Turn it with `rotation_degrees` to lay it down.
func cylinder(colour_name: String, radius: float, height: float, centre: Vector3,
		rotation_degrees: Vector3 = Vector3.ZERO, sides: int = 10, top_radius: float = -1.0) -> void:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = radius
	mesh.top_radius = radius if top_radius < 0.0 else top_radius
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 1
	_add(colour_name, mesh, _xform(centre, rotation_degrees))


## A sphere, squashed or stretched by `stretch`.
func sphere(colour_name: String, radius: float, centre: Vector3, stretch: Vector3 = Vector3.ONE,
		hemisphere: bool = false) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius if hemisphere else radius * 2.0
	mesh.is_hemisphere = hemisphere
	mesh.radial_segments = 12
	mesh.rings = 6
	_add(colour_name, mesh, Transform3D(Basis.from_scale(stretch), centre))


## A capsule standing upright, its foot at `foot`.
func capsule(colour_name: String, radius: float, height: float, foot: Vector3) -> void:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 12
	mesh.rings = 4
	_add(colour_name, mesh, Transform3D(Basis.IDENTITY, foot + Vector3(0.0, height * 0.5, 0.0)))


func is_empty() -> bool:
	return _surfaces.is_empty()


## The finished mesh, one surface per colour, each with its palette material.
func finish() -> ArrayMesh:
	var out := ArrayMesh.new()
	for colour_name: String in _surfaces:
		var vertices := PackedVector3Array()
		var normals := PackedVector3Array()
		var indices := PackedInt32Array()
		for piece: Array in _surfaces[colour_name]:
			var start := vertices.size()
			vertices.append_array(piece[0])
			normals.append_array(piece[1])
			for index: int in (piece[2] as PackedInt32Array):
				indices.append(start + index)
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_INDEX] = indices
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		out.surface_set_material(out.get_surface_count() - 1, Materials.lit(colour_name))
		out.surface_set_name(out.get_surface_count() - 1, colour_name)
	return out


func _xform(centre: Vector3, rotation_degrees: Vector3) -> Transform3D:
	var radians := rotation_degrees * (PI / 180.0)
	return Transform3D(Basis.from_euler(radians), centre)


## Adds a shape's triangles, moved into place, to its colour's pieces.
func _add(colour_name: String, mesh: PrimitiveMesh, xform: Transform3D) -> void:
	var arrays := mesh.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var turn := xform.basis.inverse().transposed()
	for i: int in vertices.size():
		vertices[i] = xform * vertices[i]
		normals[i] = (turn * normals[i]).normalized()
	if not _surfaces.has(colour_name):
		_surfaces[colour_name] = []
	(_surfaces[colour_name] as Array).append([vertices, normals, arrays[Mesh.ARRAY_INDEX]])
