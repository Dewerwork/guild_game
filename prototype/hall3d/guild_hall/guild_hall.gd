@tool
extends Node3D
## A reusable environment. Visibility controls do not remove collision.
##
## The hall's models are coloured by their vertex colours. Godot's glTF import
## leaves those off on each file's first material, which would show most of the
## hall plain white, so _ready turns them on (see _use_vertex_colours).

@export var show_front_wall: bool = false:
	set(value):
		show_front_wall = value
		_apply_view()
@export var show_right_wall: bool = false:
	set(value):
		show_right_wall = value
		_apply_view()
@export var show_roof: bool = false:
	set(value):
		show_roof = value
		_apply_view()
@export var show_trusses: bool = false:
	set(value):
		show_trusses = value
		_apply_view()
@export var doors_open: bool = false:
	set(value):
		doors_open = value
		_apply_doors()


func _ready() -> void:
	_use_vertex_colours()
	_apply_view()
	_apply_doors()


func _apply_view() -> void:
	if not is_node_ready():
		return
	$NavigationRegion/Architecture/FrontWall.visible = show_front_wall
	$NavigationRegion/Architecture/RightWall.visible = show_right_wall
	$NavigationRegion/Architecture/Roof.visible = show_roof
	$NavigationRegion/Architecture/Trusses.visible = show_trusses


func _apply_doors() -> void:
	if not is_node_ready():
		return
	$NavigationRegion/Architecture/FrontWall/DoorLeft.rotation_degrees.y = -90.0 if doors_open else 0.0
	$NavigationRegion/Architecture/FrontWall/DoorRight.rotation_degrees.y = 90.0 if doors_open else 0.0


func set_cutaway(enabled: bool) -> void:
	show_front_wall = not enabled
	show_right_wall = not enabled
	show_roof = not enabled
	show_trusses = not enabled


func set_doors_open(enabled: bool) -> void:
	doors_open = enabled


## Colours every surface that has vertex colours by them (glTF's COLOR_0).
func _use_vertex_colours() -> void:
	for node: Node in find_children("*", "MeshInstance3D", true, false):
		var mesh := (node as MeshInstance3D).mesh
		if mesh == null:
			continue
		for surface: int in mesh.get_surface_count():
			var material := mesh.surface_get_material(surface) as BaseMaterial3D
			if material != null and (mesh.surface_get_format(surface) & Mesh.ARRAY_FORMAT_COLOR) != 0:
				material.vertex_color_use_as_albedo = true
