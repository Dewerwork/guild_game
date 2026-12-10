// The outline pass's first half: finds edges in the hall's depth, for the
// style filter to draw in the outline colour.
//
// The Compatibility renderer cannot hand a 2D shader the 3D depth, so this
// runs in a second 640 by 360 view of the same hall, drawn over everything by
// one quad that only that view's camera sees. The quad writes ALPHA so it
// draws with the see-through things, after the solid ones and after the depth
// has been copied for it to read. It writes silhouettes (a jump in
// depth, marked on the nearer side) to red and creases (where a surface turns
// sharply, found from normals rebuilt from depth) to green.
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
// How big a jump in depth makes a silhouette, as a share of the distance.
uniform float depth_threshold = 0.02;
// How sharp a turn makes a crease, in degrees.
uniform float crease_angle = 50.0;
// The edge camera's position: any other camera (the editor's) gets nothing.
uniform vec3 camera_position;

void vertex() {
	if (distance(CAMERA_POSITION_WORLD, camera_position) > 0.01) {
		POSITION = vec4(2.0, 2.0, 2.0, 1.0);
	} else {
		POSITION = vec4(VERTEX.xy, 0.5, 1.0);
	}
}

vec3 view_at(vec2 uv, mat4 inv_projection) {
	float depth = texture(depth_tex, uv).x;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(uv, depth) * 2.0 - 1.0;
#else
	vec3 ndc = vec3(uv * 2.0 - 1.0, depth);
#endif
	vec4 view = inv_projection * vec4(ndc, 1.0);
	return view.xyz / view.w;
}

void fragment() {
	vec2 step_size = 1.0 / VIEWPORT_SIZE;
	vec2 uv = SCREEN_UV;
	vec3 c = view_at(uv, INV_PROJECTION_MATRIX);
	vec3 l = view_at(uv - vec2(step_size.x, 0.0), INV_PROJECTION_MATRIX);
	vec3 r = view_at(uv + vec2(step_size.x, 0.0), INV_PROJECTION_MATRIX);
	vec3 u = view_at(uv + vec2(0.0, step_size.y), INV_PROJECTION_MATRIX);
	vec3 d = view_at(uv - vec2(0.0, step_size.y), INV_PROJECTION_MATRIX);

	// One over depth runs straight across any flat surface, so its bend
	// picks out real jumps without marking floors seen at a slant.
	float sc = 1.0 / max(-c.z, 0.001);
	float bend_x = sc - 0.5 * (1.0 / max(-l.z, 0.001) + 1.0 / max(-r.z, 0.001));
	float bend_y = sc - 0.5 * (1.0 / max(-u.z, 0.001) + 1.0 / max(-d.z, 0.001));
	float silhouette = step(depth_threshold, max(bend_x, bend_y) / sc);

	vec3 n_a = normalize(cross(r - c, u - c));
	vec3 n_b = normalize(cross(c - l, c - d));
	vec3 n_c = normalize(cross(r - c, c - d));
	vec3 n_d = normalize(cross(c - l, u - c));
	float turn = min(min(dot(n_a, n_b), dot(n_c, n_d)), min(dot(n_a, n_c), dot(n_b, n_d)));
	float crease = (1.0 - silhouette) * step(turn, cos(radians(crease_angle)));
	// Leave out the far side of a silhouette, where the rebuilt normals mix
	// two surfaces.
	float far_side = step(depth_threshold, max(-bend_x, -bend_y) / sc);
	crease *= 1.0 - far_side;

	// The outermost pixels have no neighbours to compare with.
	vec2 pixel = floor(uv * VIEWPORT_SIZE);
	float inside = step(1.0, min(pixel.x, pixel.y)) * step(pixel.x, VIEWPORT_SIZE.x - 2.0) * step(pixel.y, VIEWPORT_SIZE.y - 2.0);
	ALBEDO = vec3(silhouette, crease, 0.0) * inside;
	ALPHA = 1.0;
}
