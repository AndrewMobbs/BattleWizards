shader_type spatial;
// The shadow of an arm and a hand, sliding over the ground. UV.x is the
// distance along the strip in metres, and UV.y how far to one side.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform sampler3D turbulence : filter_linear, repeat_enable;
uniform float head = 0.0;
uniform float tail = 0.0;
// 0 for an open hand and 1 for a closed one.
uniform float grip = 0.0;
uniform float fade = 1.0;

float limb(vec2 p, vec2 from, vec2 to, float start, float end) {
	vec2 along = to - from;
	float share = clamp(dot(p - from, along) / dot(along, along), 0.0, 1.0);
	return length(p - from - along * share) - mix(start, end, share);
}

void fragment() {
	vec2 p = vec2(UV.y, UV.x - head) * 0.76;
	float n = texture(turbulence, vec3(UV.x * 0.45, UV.y * 0.6, TIME * 0.30)).r - 0.5;
	p.x += n * 0.30 * smoothstep(0.1, -1.6, p.y) + n * 0.05;
	// The arm, thin at the wrist, wider and torn towards the sleeve.
	float arm = abs(p.x) - (0.085 + 0.045 * smoothstep(-0.3, -2.2, p.y) + n * 0.12 * smoothstep(-0.5, -2.0, p.y));
	arm = max(arm, p.y);
	float shape = min(arm, length(p * vec2(1.0, 0.85)) - 0.17);
	for (int i = 0; i < 4; i++) {
		float spread = (float(i) - 1.5) * mix(0.34, 0.13, grip);
		vec2 way = vec2(sin(spread), cos(spread));
		float size = (0.40 - 0.05 * abs(float(i) - 1.3)) * mix(1.0, 0.62, grip);
		vec2 knuckle = way * 0.13;
		vec2 joint = knuckle + way * size * 0.55;
		// The last joints bend in, like claws.
		vec2 tip = joint + normalize(way + vec2(-sign(spread) * mix(0.15, 1.3, grip), 0.0)) * size * 0.75;
		shape = min(shape, limb(p, knuckle, joint, 0.048, 0.036));
		shape = min(shape, limb(p, joint, tip, 0.036, 0.004));
	}
	vec2 bent = vec2(0.30, 0.10) * mix(1.0, 0.8, grip);
	shape = min(shape, limb(p, vec2(0.10, -0.06), bent, 0.055, 0.038));
	shape = min(shape, limb(p, bent, bent + vec2(mix(0.10, -0.14, grip), 0.19), 0.038, 0.004));
	float dark = 1.0 - smoothstep(-0.02, 0.035, shape);
	// A dimmer edge all round, as a real shadow has.
	dark = max(dark * 0.90, 0.35 * (1.0 - smoothstep(0.0, 0.20, shape)));
	dark *= smoothstep(0.0, 1.2, UV.x - tail) * smoothstep(0.0, 0.5, UV.x) * fade;
	ALBEDO = vec3(0.006, 0.003, 0.010);
	ALPHA = dark;
}
