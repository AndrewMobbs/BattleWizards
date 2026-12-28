shader_type spatial;
// One tongue of the fire on a building. It stands upright, turns to face the
// camera, and is torn into licks that run upwards. Many of them overlap.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_premul_alpha;

uniform sampler3D turbulence : filter_linear, repeat_enable;
uniform sampler2D depth_texture : hint_depth_texture, repeat_disable, filter_nearest;
// How much of it is left, from 0 to 1, as it goes out.
uniform float strength = 1.0;
varying float seed;

void vertex() {
	seed = INSTANCE_CUSTOM.r * 17.0;
	vec3 root = MODEL_MATRIX[3].xyz;
	vec3 way = CAMERA_POSITION_WORLD - root;
	vec3 side = normalize(vec3(way.z, 0.0, -way.x));
	float wide = length(MODEL_MATRIX[0].xyz);
	float tall = length(MODEL_MATRIX[1].xyz) * (0.82 + 0.18 * sin(TIME * 5.0 + seed * 6.0)) * strength;
	// Towards the camera a little, so that the wall doesn't cut it in half.
	vec3 world = root + side * VERTEX.x * wide + vec3(0.22, 1.0, 0.08) * VERTEX.y * tall + normalize(way) * 0.25;
	VERTEX = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
	MODELVIEW_MATRIX = mat4(1.0);
	MODELVIEW_NORMAL_MATRIX = mat3(1.0);
}

// As in flame.gdshader.
vec3 glow(float heat) {
	vec3 colour = mix(vec3(0.16, 0.008, 0.0), vec3(0.75, 0.07, 0.002), smoothstep(0.0, 0.35, heat));
	colour = mix(colour, vec3(1.35, 0.27, 0.008), smoothstep(0.3, 0.65, heat));
	return mix(colour, vec3(1.8, 0.78, 0.07), smoothstep(0.65, 1.0, heat));
}

void fragment() {
	float up = 1.0 - UV.y;
	float broad = texture(turbulence, vec3(UV.x * 0.35 + seed, up * 0.28 - TIME * 0.55, seed * 0.7)).r - 0.5;
	float fine = texture(turbulence, vec3(UV.x * 1.1 + seed, up * 0.7 - TIME * 1.15, seed * 1.3)).r - 0.5;
	// It sways more the higher it goes, and narrows to a point.
	float across = abs(UV.x - 0.5 + broad * 0.9 * up) * 2.0;
	float width = 0.80 * sqrt(clamp(1.0 - up, 0.0, 1.0)) * smoothstep(-0.12, 0.18, up);
	float thick = (width - across) * 2.4 + broad * 1.6 + fine * 1.9;
	thick = clamp(thick, 0.0, 1.0) * smoothstep(1.0, 0.72, up) * smoothstep(1.0, 0.8, abs(UV.x - 0.5) * 2.0);
	float heat = clamp(thick * 0.85 - up * 0.42 + fine * 1.1 + 0.12, 0.0, 1.0);
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_texture, SCREEN_UV).r, 1.0);
	float room = VERTEX.z - behind.z / behind.w;
	float cover = thick * smoothstep(0.0, 0.25, room);
	ALBEDO = glow(heat) * cover;
	ALPHA = cover * 0.8;
}
