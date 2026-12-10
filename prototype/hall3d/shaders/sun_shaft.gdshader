// A faint shaft of sunlight in the air, from a window toward the floor.
// Added on top of what is behind it, fading toward its far end (UV.x) and
// toward its edges (UV.y). Set by window_light.gd from the time of day.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform vec3 colour : source_color = vec3(1.0, 0.95, 0.85);
uniform float strength = 0.1;

void fragment() {
	float along = UV.x;
	float edge = sin(UV.y * PI);
	float fade = (1.0 - along) * smoothstep(0.0, 0.12, along) * edge;
	ALBEDO = colour * strength * fade;
}
