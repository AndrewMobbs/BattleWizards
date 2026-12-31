shader_type spatial;
// What burns round a will-o'-the-wisp: one upright sheet behind it that faces the
// camera, with thin licks that run up past its shoulders, and a soft glow.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_premul_alpha;

uniform sampler3D turbulence : filter_linear, repeat_enable;
uniform sampler2D depth_texture : hint_depth_texture, repeat_disable, filter_nearest;
// How much of it has gone out, from 0 to 1.
instance uniform float gone = 0.0;

varying flat float seed;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	// No two burn alike.
	seed = fract(dot(root.xz, vec2(0.37, 0.61)));
	vec3 way = CAMERA_POSITION_WORLD - root;
	vec3 side = normalize(vec3(way.z, 0.0, -way.x));
	// Leaning back with the camera, so that it isn't squashed when seen from above.
	vec3 up = normalize(cross(normalize(way), side));
	up = normalize(mix(vec3(0.0, 1.0, 0.0), up * sign(up.y), 0.5));
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0);
	vec3 world = root + side * VERTEX.x * size.x + up * VERTEX.y * size.y;
	VERTEX = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
	MODELVIEW_MATRIX = mat4(1.0);
	MODELVIEW_NORMAL_MATRIX = mat3(1.0);
}

void fragment() {
	float up = 1.0 - UV.y;
	float x = (UV.x - 0.5) * 2.0;
	float broad = texture(turbulence, vec3(UV.x * 0.45, up * 0.32 - TIME * 0.34, seed)).r - 0.5;
	float fine = texture(turbulence, vec3(UV.x * 1.5, up * 0.75 - TIME * 0.72, seed + 0.5)).r - 0.5;
	// Broad at the hem and drawn to a point far above the hood.
	float across = abs(x + broad * 0.45 * up);
	float width = 0.40 * smoothstep(0.02, 0.24, up) * sqrt(clamp(1.0 - up, 0.0, 1.0));
	float flame = clamp((width - across) * 2.4 + broad * 0.7 + fine * 2.2, 0.0, 1.0);
	flame *= smoothstep(0.95, 0.50, up) * smoothstep(0.0, 0.12, up) * smoothstep(1.0, 0.7, abs(x));
	float glow = pow(clamp(1.0 - length(vec2(x, (up - 0.42) * 2.0)), 0.0, 1.0), 2.0);
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_texture, SCREEN_UV).r, 1.0);
	float room = smoothstep(0.0, 0.25, VERTEX.z - behind.z / behind.w);
	float left = (1.0 - gone) * (1.0 - gone) * room;
	ALBEDO = (vec3(1.10, 0.62, 0.16) * flame * 0.24 + vec3(1.0, 0.62, 0.22) * glow * 0.26) * left;
	ALPHA = flame * 0.14 * left;
}
