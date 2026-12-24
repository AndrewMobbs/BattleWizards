shader_type spatial;
// Still water in a moat: dark, green with weed towards the edges, and barely
// stirred by the wind.
render_mode depth_draw_opaque;

varying vec3 place;

float ripple(vec2 at) {
	return sin(at.x * 2.3 + TIME * 0.7 + sin(at.y * 1.7)) + sin(at.y * 3.1 - TIME * 0.5 + sin(at.x * 2.9) * 1.2) * 0.7
			+ sin((at.x + at.y) * 6.7 + TIME * 1.1) * 0.35;
}

float speck(vec2 at) {
	return fract(sin(dot(at, vec2(127.1, 311.7))) * 43758.5453);
}

float cloud(vec2 at) {
	vec2 cell = floor(at);
	vec2 part = smoothstep(0.0, 1.0, at - cell);
	return mix(mix(speck(cell), speck(cell + vec2(1.0, 0.0)), part.x), mix(speck(cell + vec2(0.0, 1.0)), speck(cell + vec2(1.0, 1.0)), part.x), part.y);
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = place.xz;
	float here = ripple(at);
	vec3 bump = normalize(vec3(here - ripple(at + vec2(0.1, 0.0)), 9.0, here - ripple(at + vec2(0.0, 0.1))));
	// Duckweed gathers in ragged patches.
	float patches = cloud(at * 0.35) * 0.55 + cloud(at * 1.3 + 9.0) * 0.25 + cloud(at * 5.0) * 0.12 + cloud(at * 14.0) * 0.08;
	float scum = smoothstep(0.56, 0.70, patches);
	ALBEDO = mix(vec3(0.018, 0.034, 0.026), vec3(0.036, 0.052, 0.018), scum);
	ROUGHNESS = mix(0.06, 0.55, scum);
	SPECULAR = 0.6;
	NORMAL = normalize((VIEW_MATRIX * vec4(bump, 0.0)).xyz);
}
