shader_type spatial;
// A tongue of flame in flight. It is a strip that trails behind its node along
// +z and always turns its face to the camera. UV.x runs from tip to tail.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_premul_alpha;

uniform sampler3D turbulence : filter_linear, repeat_enable;
// How much of it there is behind the tip, in metres.
instance uniform float reach = 1.0;
instance uniform float fade = 1.0;
instance uniform float seed = 0.0;
// 1 for the cold green light of the Foe's school.
instance uniform float witch = 0.0;

const float HALF = 0.42;
const float NOSE = 0.22;

vec3 glow(float heat) {
	vec3 colour = mix(vec3(0.16, 0.008, 0.0), vec3(0.85, 0.09, 0.003), smoothstep(0.0, 0.35, heat));
	colour = mix(colour, vec3(1.7, 0.42, 0.015), smoothstep(0.3, 0.65, heat));
	return mix(colour, vec3(2.6, 1.55, 0.35), smoothstep(0.65, 1.0, heat));
}

vec3 grave_light(float heat) {
	vec3 colour = mix(vec3(0.005, 0.02, 0.012), vec3(0.03, 0.16, 0.05), smoothstep(0.0, 0.35, heat));
	colour = mix(colour, vec3(0.22, 0.62, 0.12), smoothstep(0.3, 0.7, heat));
	return mix(colour, vec3(1.0, 1.5, 0.62), smoothstep(0.7, 1.0, heat));
}

void vertex() {
	vec3 eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	float back = UV.x * (reach + NOSE) - NOSE;
	vec3 side = normalize(cross(vec3(0.0, 0.0, 1.0), eye - vec3(0.0, 0.0, back)) + vec3(0.0001));
	VERTEX = vec3(0.0, 0.0, back) + side * (UV.y - 0.5) * 2.0 * HALF;
}

void fragment() {
	float back = UV.x * (reach + NOSE) - NOSE;
	float across = (UV.y - 0.5) * 2.0 * HALF;
	float share = clamp(back / reach, 0.0, 1.0);
	// The air tears at it more the further back it is.
	float slow = texture(turbulence, vec3(back * 0.32 - TIME * 1.7, seed, 0.2)).r - 0.5;
	across += slow * 0.75 * smoothstep(0.0, 0.7, share);
	float n = texture(turbulence, vec3(back * 0.55 - TIME * 2.6, across * 0.9, seed + 0.4)).r;
	float fine = texture(turbulence, vec3(back * 1.7 - TIME * 5.0, across * 2.8, seed + 0.7)).r;
	// Narrow at the very front, widest a little behind it, and torn all along.
	float girth = mix(0.10, 0.045, share) + 0.13 * sin(pow(share, 0.75) * 3.1) + n * 0.10 - 0.05;
	float round_nose = back < 0.0 ? sqrt(max(0.0, 1.0 - pow(back / NOSE, 2.0))) : 1.0;
	float out_by = abs(across) / max(girth * round_nose, 0.001);
	float thick = 1.05 - out_by * 0.75 - share * share * 0.85 + (n - 0.5) * 3.6 * (0.5 + share) + (fine - 0.5) * 2.8 * (0.55 + share);
	thick = smoothstep(0.05, 0.75, thick) * step(0.001, round_nose);
	float heat = clamp(0.98 - share * 0.80 - out_by * 0.42 + (fine - 0.5) * 2.4, 0.0, 1.0);
	ALBEDO = mix(glow(heat), grave_light(heat), witch) * thick * fade;
	ALPHA = thick * fade * mix(0.85, 0.5, share);
}
