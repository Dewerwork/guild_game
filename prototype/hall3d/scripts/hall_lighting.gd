@tool
class_name Hall3DLighting
extends Resource
## One time of day's light setup for the 3D hall. The hall's root holds four
## (morning, day, evening, night) and applies the one its "Time of day" names.
## Edit them in the root's inspector; the hall changes as you type.
##
## Colours are palette v2 names (pick from the list), so the lights stay in
## the same palette as everything else. Warmth comes from the lights; the
## ambient light that fills the shadows is a cool blue-grey.

const Palette := preload("res://prototype/hall3d/scripts/palette_v2.gd")

@export_group("Sun through the windows")
## How bright the sun is. 0 turns it off (at night).
@export_range(0.0, 8.0, 0.05) var sun_energy := 1.6:
	set(value):
		sun_energy = value
		emit_changed()
@export var sun_colour := "cream_3":
	set(value):
		sun_colour = value
		emit_changed()
## How high the sun stands, in degrees above the horizon.
@export_range(2.0, 85.0, 0.5) var sun_height := 35.0:
	set(value):
		sun_height = value
		emit_changed()
## Where it comes from, in degrees: 0 is straight in through the back wall,
## positive from the right as seen from the desk.
@export_range(-80.0, 80.0, 0.5) var sun_from := 20.0:
	set(value):
		sun_from = value
		emit_changed()

@export_group("Windows")
## The colour of the sky in the window panes.
@export var window_colour := "sky_5":
	set(value):
		window_colour = value
		emit_changed()
@export_range(0.0, 3.0, 0.05) var window_brightness := 1.0:
	set(value):
		window_brightness = value
		emit_changed()
## Soft light from each window into the room, without shadows.
@export var window_fill_colour := "sky_4":
	set(value):
		window_fill_colour = value
		emit_changed()
@export_range(0.0, 8.0, 0.05) var window_fill_energy := 0.8:
	set(value):
		window_fill_energy = value
		emit_changed()
## The faint shafts of light in the air between each window and the floor.
@export var shaft_colour := "cream_3":
	set(value):
		shaft_colour = value
		emit_changed()
@export_range(0.0, 1.0, 0.01) var shaft_strength := 0.12:
	set(value):
		shaft_strength = value
		emit_changed()
## Dust motes drifting in the window light.
@export var dust_motes := true:
	set(value):
		dust_motes = value
		emit_changed()

@export_group("Room")
## The light that fills every shadow: keep it a cool blue-grey.
@export var ambient_colour := "cgrey_2":
	set(value):
		ambient_colour = value
		emit_changed()
@export_range(0.0, 4.0, 0.01) var ambient_energy := 0.45:
	set(value):
		ambient_energy = value
		emit_changed()
## Soft light from behind the desk (the Lights/Bounce node), standing in for
## daylight and firelight bounced around the hall, so the faces turned to
## the clerk and the counter top can be read. No shadows.
@export var bounce_colour := "wgrey_4":
	set(value):
		bounce_colour = value
		emit_changed()
@export_range(0.0, 8.0, 0.05) var bounce_energy := 0.6:
	set(value):
		bounce_energy = value
		emit_changed()
## Scales the whole picture's brightness.
@export_range(0.1, 4.0, 0.01) var exposure := 1.0:
	set(value):
		exposure = value
		emit_changed()

@export_group("Fire and candles")
## Multiplies the hearth's light (its own settings are on its Fire node).
@export_range(0.0, 4.0, 0.05) var hearth := 1.0:
	set(value):
		hearth = value
		emit_changed()
## Multiplies every candle's light. 0 snuffs them.
@export_range(0.0, 4.0, 0.05) var candles := 1.0:
	set(value):
		candles = value
		emit_changed()


## The direction the sunlight travels, in the hall's space (the desk looks
## down −Z, so light coming in through the back wall travels toward +Z).
func sun_direction() -> Vector3:
	return sun_basis() * Vector3.FORWARD


## The turn a DirectionalLight3D needs to shine as this sun does.
func sun_basis() -> Basis:
	return Basis.from_euler(Vector3(deg_to_rad(-sun_height), deg_to_rad(180.0 + sun_from), 0.0))


func colour(colour_name: String) -> Color:
	return Palette.colour(colour_name)


## Colour settings offer palette v2's names in the inspector.
func _validate_property(property: Dictionary) -> void:
	if str(property["name"]).ends_with("_colour"):
		property["hint"] = PROPERTY_HINT_ENUM_SUGGESTION
		property["hint_string"] = ",".join(Palette.names())
