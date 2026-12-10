@tool
extends RefCounted
## The materials placeholders are painted with: one per palette colour, shared.
## Matte, so the light and the style filter make the look rather than shine.
## Brass and iron catch a little light. Nothing here is saved into a scene.

const Palette := preload("res://prototype/hall3d/scripts/palette_v2.gd")

## Ramps that catch a highlight.
const SHINY := ["gold", "steel"]

static var _lit := {}
static var _glow := {}


## A lit material in a palette colour, by name.
static func lit(colour_name: String) -> StandardMaterial3D:
	if _lit.has(colour_name):
		return _lit[colour_name]
	var material := StandardMaterial3D.new()
	material.albedo_color = Palette.colour(colour_name)
	if SHINY.has(Palette.ramp_of(colour_name)):
		material.roughness = 0.35
		material.metallic_specular = 0.9
	else:
		material.roughness = 1.0
		material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	_lit[colour_name] = material
	return material


## A material that gives off its own light and is not shaded: flames, the sky
## in a window. `energy` scales the colour.
static func glow(colour_name: String, energy: float = 1.0) -> StandardMaterial3D:
	var key := "%s@%.3f" % [colour_name, energy]
	if _glow.has(key):
		return _glow[key]
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var c := Palette.colour(colour_name)
	material.albedo_color = Color(c.r * energy, c.g * energy, c.b * energy)
	material.disable_fog = true
	_glow[key] = material
	return material


## Forgets every material, so colours are read from the palette again.
static func reload() -> void:
	_lit.clear()
	_glow.clear()
