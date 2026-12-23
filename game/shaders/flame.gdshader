shader_type spatial;
// One tongue of a wall of flame. It turns to face the camera but stays upright.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

varying float seed;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	seed = INSTANCE_CUSTOM.r * 40.0;
	vec3 across = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	float size = length(MODEL_MATRIX[0].xyz);
	vec3 at = MODEL_MATRIX[3].xyz + across * VERTEX.x * size + vec3(0.0, VERTEX.y * size, 0.0);
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	MODELVIEW_MATRIX = mat4(1.0);
	MODELVIEW_NORMAL_MATRIX = mat3(1.0);
}

void fragment() {
	float up = 1.0 - UV.y;
	float rise = TIME * 1.9 + seed;
	float sway = (noise(vec2(up * 2.5 - rise, seed)) - 0.5) * 0.5 * up;
	float side = abs(UV.x - 0.5 + sway) * 2.0;
	float ragged = noise(vec2(UV.x * 5.0 + seed, up * 3.5 - rise * 1.6)) * 0.65 + noise(vec2(UV.x * 11.0, up * 8.0 - rise * 2.6)) * 0.35;
	float body = (1.0 - side) * 1.5 - up * 1.15 + ragged * 0.75 - 0.25;
	float heat = clamp(body, 0.0, 1.0);
	ALBEDO = mix(vec3(1.1, 0.16, 0.02), mix(vec3(1.7, 0.6, 0.08), vec3(2.2, 1.6, 0.6), smoothstep(0.5, 1.0, heat)), smoothstep(0.1, 0.55, heat));
	ALPHA = smoothstep(0.05, 0.4, heat) * 0.9 * smoothstep(0.0, 0.06, up);
}
