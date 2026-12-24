shader_type spatial;
// Still water in a moat: dark, green with weed towards the edges, and barely
// stirred by the wind.
render_mode depth_draw_opaque;

varying vec3 place;

float ripple(vec2 at) {
	return sin(at.x * 2.3 + TIME * 0.7 + sin(at.y * 1.7)) + sin(at.y * 3.1 - TIME * 0.5 + sin(at.x * 2.9) * 1.2) * 0.7
			+ sin((at.x + at.y) * 6.7 + TIME * 1.1) * 0.35;
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = place.xz;
	float here = ripple(at);
	vec3 bump = normalize(vec3(here - ripple(at + vec2(0.1, 0.0)), 9.0, here - ripple(at + vec2(0.0, 0.1))));
	float drift = sin(at.x * 0.43 + sin(at.y * 0.31) * 2.0) * 0.5 + sin(at.y * 0.57 + sin(at.x * 0.71)) * 0.5;
	float flecks = sin(at.x * 9.1 + sin(at.y * 7.3) * 1.7) * sin(at.y * 8.3 + sin(at.x * 6.1) * 1.9);
	float scum = smoothstep(0.45, 1.1, drift + flecks * 0.35);
	ALBEDO = mix(vec3(0.018, 0.034, 0.026), vec3(0.036, 0.052, 0.018), scum);
	ROUGHNESS = mix(0.06, 0.55, scum);
	SPECULAR = 0.6;
	NORMAL = normalize((VIEW_MATRIX * vec4(bump, 0.0)).xyz);
}
