// The style filter: one full-screen pass over the hall as it is scaled up
// from 640 by 360 to 1920 by 1080. It works on whole art pixels (each 3 by 3
// screen pixels), so the grid stays exact. In order:
//   outline  draws the edges the edge pass found, in the outline colour;
//   grain    adds a little moving noise (off unless asked for);
//   dither   nudges each pixel by a 4 by 4 ordered pattern before snapping;
//   palette  snaps every pixel to the nearest colour of palette v2.
// Each part is switched and tuned from the hall root's inspector (hall3d.gd),
// which also loads the palette here from the .gpl file.
shader_type canvas_item;

const int MAX_COLOURS = 256;

uniform sampler2D edge_tex : filter_nearest, repeat_disable;
uniform vec2 art_size = vec2(640.0, 360.0);

uniform bool palette_lock = true;
uniform int palette_count = 0;
// The palette in OKLab, to compare by how different colours look, and as
// stored, to draw.
uniform vec3 palette_lab[MAX_COLOURS];
uniform vec3 palette_rgb[MAX_COLOURS];

uniform bool dither = true;
uniform float dither_strength : hint_range(0.0, 1.0) = 0.25;

uniform bool outline = true;
uniform float outline_strength : hint_range(0.0, 1.0) = 0.5;
uniform float crease_strength : hint_range(0.0, 1.0) = 0.5;
uniform vec3 outline_colour = vec3(0.09, 0.078, 0.122);

uniform bool grain = false;
uniform float grain_strength : hint_range(0.0, 1.0) = 0.2;

uniform bool show_edges = false;

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

vec3 to_oklab(vec3 srgb) {
	vec3 c = to_linear(srgb);
	float l = pow(max(0.4122214708 * c.r + 0.5363325363 * c.g + 0.0514459929 * c.b, 0.0), 1.0 / 3.0);
	float m = pow(max(0.2119034982 * c.r + 0.6806995451 * c.g + 0.1073969566 * c.b, 0.0), 1.0 / 3.0);
	float s = pow(max(0.0883024619 * c.r + 0.2817188376 * c.g + 0.6299787005 * c.b, 0.0), 1.0 / 3.0);
	return vec3(
		0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
		1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
		0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s);
}

// The 4 by 4 Bayer matrix, as a threshold from 0 to 1.
float bayer(vec2 cell) {
	int x = int(mod(cell.x, 4.0));
	int y = int(mod(cell.y, 4.0));
	int index = x + y * 4;
	float values[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return (values[index] + 0.5) / 16.0;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 cell = floor(UV * art_size);
	vec2 uv = (cell + 0.5) / art_size;
	vec3 c = texture(TEXTURE, uv).rgb;
	vec2 edge = texture(edge_tex, uv).rg;
	if (show_edges) {
		COLOR = vec4(edge, 0.0, 1.0);
	} else {
		if (outline) {
			c = mix(c, outline_colour, max(edge.r, edge.g * crease_strength) * outline_strength);
		}
		if (grain) {
			c += (hash(cell + vec2(floor(TIME * 12.0) * 17.0, 3.0)) - 0.5) * grain_strength * 0.2;
		}
		if (palette_lock && palette_count > 0) {
			if (dither) {
				c += (bayer(cell) - 0.5) * dither_strength * 0.12;
			}
			vec3 lab = to_oklab(clamp(c, 0.0, 1.0));
			float best = 1e9;
			int pick = 0;
			for (int i = 0; i < MAX_COLOURS; i++) {
				if (i >= palette_count) {
					break;
				}
				vec3 gap = lab - palette_lab[i];
				float distance_sq = dot(gap, gap);
				if (distance_sq < best) {
					best = distance_sq;
					pick = i;
				}
			}
			c = palette_rgb[pick];
		}
		COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
	}
}
