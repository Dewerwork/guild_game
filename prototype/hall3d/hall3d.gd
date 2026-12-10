@tool
extends Node3D
## The guild hall in 3D, seen from the clerk's desk: a stand-alone look test,
## not part of the game. In hall3d.tscn every prop is a placeholder until a
## generated model is dropped into models/; hall3d_guild_hall.tscn shows the
## whole guild hall model in guild_hall/ instead (see
## docs/prototype/hall3d-readme.md).
##
## This root holds everything to tune: the time of day and its four light
## setups, the desk camera, the style filter, and the editing helpers. The
## picture (display.gd) is built here and never saved into the scene; switch
## the editor to its 2D view to watch it while you arrange the hall in 3D.
##
## In play: 1 to 4 pick the time of day; P, D, O and G switch the palette
## lock, dither, outline and grain; E shows the edges the outline pass found.

const Display := preload("res://prototype/hall3d/scripts/display.gd")
const Palette := preload("res://prototype/hall3d/scripts/palette_v2.gd")
const Materials := preload("res://prototype/hall3d/scripts/materials.gd")
const MarksExport := preload("res://prototype/hall3d/scripts/marks_export.gd")

const TIMES: Array[String] = ["morning", "day", "evening", "night"]

## Which light setup the hall shows. At night the windows are dark and the
## hearth and candles carry the room.
@export_enum("Morning", "Day", "Evening", "Night") var time_of_day: int = 1:
	set(value):
		time_of_day = clampi(value, 0, 3)
		apply_light()

@export_group("Light setups")
@export var morning: Hall3DLighting:
	set(value):
		morning = _watch(morning, value)
@export var day: Hall3DLighting:
	set(value):
		day = _watch(day, value)
@export var evening: Hall3DLighting:
	set(value):
		evening = _watch(evening, value)
@export var night: Hall3DLighting:
	set(value):
		night = _watch(night, value)

@export_group("Camera")
## Where the clerk's eyes are, in metres. The hall's floor is y 0; the desk
## looks down −Z.
@export var camera_position := Vector3(0.0, 1.2, 0.0):
	set(value):
		camera_position = value
		_apply_camera()
## Tilt, turn and roll, in degrees. Keep them at 0 for a true one-point
## perspective and use the lens shift to move the eye line instead.
@export var camera_angle := Vector3.ZERO:
	set(value):
		camera_angle = value
		_apply_camera()
## The camera's vertical field of view, in degrees.
@export_range(10.0, 100.0, 0.1) var camera_fov := 40.0:
	set(value):
		camera_fov = value
		_apply_camera()
## Slides the picture without turning the camera, so upright lines stay
## upright. y raises the eye line (the vanishing point) toward the top of the
## picture: 0 leaves it halfway down, 0.2 puts it 40% of the way down (the
## back wall's middle then sits about a third of the way down), 0.33 a third.
## x slides it sideways.
@export var lens_shift := Vector2(0.0, 0.2):
	set(value):
		lens_shift = value
		_apply_camera()

@export_group("Style filter")
## Snap every pixel to the nearest colour of palette v2.
@export var palette_lock := true:
	set(value):
		palette_lock = value
		_apply_filter()
## Ramps the palette lock may not snap to (wood, sky, arcane...), for when a
## colour turns up where it should not.
@export var excluded_ramps := PackedStringArray():
	set(value):
		excluded_ramps = value
		_apply_filter()
## Ordered dithering while snapping, so gradients break into a fine pattern
## rather than hard bands.
@export var dither := true:
	set(value):
		dither = value
		_apply_filter()
@export_range(0.0, 1.0, 0.01) var dither_strength := 0.2:
	set(value):
		dither_strength = value
		_apply_filter()
## Lines in the outline colour (palette "outline", #17141f) where the depth
## jumps (silhouettes) and where surfaces fold (creases).
@export var outline := true:
	set(value):
		outline = value
		_apply_filter()
@export_range(0.0, 1.0, 0.01) var outline_strength := 0.6:
	set(value):
		outline_strength = value
		_apply_filter()
## How strong creases are, next to silhouettes.
@export_range(0.0, 1.0, 0.01) var crease_strength := 0.35:
	set(value):
		crease_strength = value
		_apply_filter()
## How big a jump in depth makes a silhouette, as a share of the distance.
## Lower draws more lines.
@export_range(0.001, 0.3, 0.001) var silhouette_threshold := 0.03:
	set(value):
		silhouette_threshold = value
		_apply_filter()
## How sharp a fold makes a crease, in degrees. Lower draws more lines.
@export_range(5.0, 90.0, 0.5) var crease_angle := 50.0:
	set(value):
		crease_angle = value
		_apply_filter()
## Subtle moving film grain.
@export var grain := false:
	set(value):
		grain = value
		_apply_filter()
@export_range(0.0, 1.0, 0.01) var grain_strength := 0.2:
	set(value):
		grain_strength = value
		_apply_filter()
## Shows only what the outline pass found: red silhouettes, green creases.
@export var show_edges := false:
	set(value):
		show_edges = value
		_apply_filter()

@export_group("Editing")
## Props, marks and stand-ins snap to their grid while moved in the editor.
@export var snap_in_editor := true:
	set(value):
		snap_in_editor = value
		Hall3DProp.snapping = value
		Hall3DMark.snapping = value
## Marks show their arrow and id in the editor's 3D view.
@export var show_marks := true:
	set(value):
		show_marks = value
		Hall3DMark.show_in_editor = value
		for mark: Hall3DMark in MarksExport.marks_in(self):
			mark._redraw()
## Where Export marks writes the marks (each scene has its own file).
@export_file("*.json") var marks_file := MarksExport.PATH
## Writes every mark's place on the 640 by 360 picture to the marks file.
@export_tool_button("Export marks", "Save") var export_marks_button := export_marks
## Reads the palette and every model in models/ again.
@export_tool_button("Reload models and palette", "Reload") var reload_button := reload

var display: Display

var _environment := Environment.new()


func _ready() -> void:
	Hall3DProp.snapping = snap_in_editor
	Hall3DMark.snapping = snap_in_editor
	Hall3DMark.show_in_editor = show_marks
	display = Display.new()
	add_child(display, false, Node.INTERNAL_MODE_BACK)
	display.set_environment(_environment)
	_apply_camera()
	_apply_filter()
	apply_light()
	if Engine.is_editor_hint():
		var editor: Object = Engine.get_singleton("EditorInterface")
		if editor != null:
			var files: Object = editor.call("get_resource_filesystem")
			if files != null and not files.is_connected("filesystem_changed", _on_files_changed):
				files.connect("filesystem_changed", _on_files_changed)


func _unhandled_key_input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or not event.is_pressed() or event.is_echo():
		return
	match (event as InputEventKey).keycode:
		KEY_1, KEY_2, KEY_3, KEY_4:
			time_of_day = (event as InputEventKey).keycode - KEY_1
		KEY_P:
			palette_lock = not palette_lock
		KEY_D:
			dither = not dither
		KEY_O:
			outline = not outline
		KEY_G:
			grain = not grain
		KEY_E:
			show_edges = not show_edges


## The camera the picture is drawn from.
func desk_camera() -> Camera3D:
	return display.art_camera if display != null else null


func setup() -> Hall3DLighting:
	return [morning, day, evening, night][time_of_day]


func export_marks() -> void:
	var error := MarksExport.write(self, desk_camera(), marks_file)
	if error == OK:
		print("Hall 3D: wrote %d marks to %s" % [MarksExport.marks_in(self).size(), marks_file])
	else:
		push_error("Hall 3D: could not write %s (%s)" % [marks_file, error_string(error)])


func reload() -> void:
	Palette.reload()
	Materials.reload()
	Hall3DProp._placeholders.clear()
	for node: Node in find_children("*", "Node3D", true, false):
		if node is Hall3DProp:
			(node as Hall3DProp).reload()
		elif node is Hall3DStandIn:
			(node as Hall3DStandIn)._rebuild()
	_apply_filter()
	apply_light()


## Sets the sun, the room's ambient light, the windows, the hearth and the
## candles for the time of day.
func apply_light() -> void:
	if not is_inside_tree():
		return
	var now := setup()
	if now == null:
		return
	var sun := get_node_or_null("Lights/Sun") as DirectionalLight3D
	if sun != null:
		sun.basis = now.sun_basis()
		sun.light_color = Palette.colour(now.sun_colour)
		sun.light_energy = now.sun_energy
		sun.visible = now.sun_energy > 0.001
	var bounce := get_node_or_null("Lights/Bounce") as OmniLight3D
	if bounce != null:
		bounce.light_color = Palette.colour(now.bounce_colour)
		bounce.light_energy = now.bounce_energy
		bounce.visible = now.bounce_energy > 0.001
	_environment.background_mode = Environment.BG_COLOR
	_environment.background_color = Palette.colour("charcoal_0")
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_environment.ambient_light_color = Palette.colour(now.ambient_colour)
	_environment.ambient_light_energy = now.ambient_energy
	_environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	_environment.tonemap_exposure = now.exposure
	_environment.tonemap_white = 4.0
	var direction := now.sun_direction()
	for node: Node in find_children("*", "Node3D", true, false):
		if node is Hall3DDaylight:
			(node as Hall3DDaylight).apply(now, direction)
		elif node is Hall3DFlicker:
			var flame := node as Hall3DFlicker
			flame.energy_scale = now.hearth if flame.kind == "hearth" else now.candles


func _apply_camera() -> void:
	if display != null:
		display.set_camera(camera_position, camera_angle, camera_fov, lens_shift)


func _apply_filter() -> void:
	if display == null:
		return
	display.set_palette(excluded_ramps)
	display.set_filter("palette_lock", palette_lock)
	display.set_filter("dither", dither)
	display.set_filter("dither_strength", dither_strength)
	display.set_filter("outline", outline)
	display.set_filter("outline_strength", outline_strength)
	display.set_filter("crease_strength", crease_strength)
	display.set_filter("grain", grain)
	display.set_filter("grain_strength", grain_strength)
	display.set_filter("show_edges", show_edges)
	display.set_edges(silhouette_threshold, crease_angle)


## Follows edits to a light setup, so the hall changes as you type.
func _watch(old: Hall3DLighting, new: Hall3DLighting) -> Hall3DLighting:
	if old != null and old.changed.is_connected(apply_light):
		old.changed.disconnect(apply_light)
	if new != null and not new.changed.is_connected(apply_light):
		new.changed.connect(apply_light)
	apply_light.call_deferred()
	return new


## A model dropped into (or taken out of) models/ shows up without reopening
## the scene.
func _on_files_changed() -> void:
	for node: Node in find_children("*", "Node3D", true, false):
		if node is Hall3DProp:
			var prop := node as Hall3DProp
			var there := FileAccess.file_exists(prop.model_file())
			if there or prop.source == "model":
				prop.reload()
