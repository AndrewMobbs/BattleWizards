shader_type spatial;
// The sea along a shore. The vertex colour's red holds the depth of the water in
// metres: it is clear and green over the sand, and breaks in lines of foam.
render_mode depth_draw_opaque;

// 1 for a lake, which has no surf.
instance uniform float calm = 0.0;

varying vec3 place;
varying float deep;

float speck(vec2 at) {
	return fract(sin(dot(at, vec2(127.1, 311.7))) * 43758.5453);
}

float cloud(vec2 at) {
	vec2 cell = floor(at);
	vec2 part = smoothstep(0.0, 1.0, at - cell);
	return mix(mix(speck(cell), speck(cell + vec2(1.0, 0.0)), part.x), mix(speck(cell + vec2(0.0, 1.0)), speck(cell + vec2(1.0, 1.0)), part.x), part.y);
}

float swell(vec2 at) {
	return cloud(at * 0.55 + TIME * vec2(0.22, 0.10)) * 1.0 + cloud(at * 1.5 - TIME * vec2(0.18, 0.31)) * 0.45
			+ cloud(at * 4.1 + TIME * vec2(0.5, 0.4)) * 0.16;
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	deep = COLOR.r * 3.0 - 0.2;
}

void fragment() {
	vec2 at = place.xz;
	float here = swell(at);
	vec3 bump = normalize(vec3(here - swell(at + vec2(0.12, 0.0)), 0.42 + calm * 0.9, here - swell(at + vec2(0.0, 0.12))));
	float ragged = cloud(at * 0.7) * 0.55 + cloud(at * 2.6) * 0.28 + cloud(at * 9.0) * 0.17;
	// Waves come in towards the shore, and each leaves a thin edge of foam.
	float wave = fract(deep * 1.15 + TIME * 0.10 + ragged * 0.55);
	float breaking = smoothstep(0.80, 0.97, wave) * (1.0 - smoothstep(0.35, 1.25, deep));
	float edge = (1.0 - smoothstep(0.0, 0.05, abs(deep - 0.03 - (ragged - 0.5) * 0.16))) * smoothstep(0.32, 0.55, ragged);
	float foam = clamp(breaking * smoothstep(0.30, 0.62, ragged) + edge * 0.8, 0.0, 1.0);
	foam *= 1.0 - calm;
	vec3 water = mix(vec3(0.060, 0.115, 0.105), vec3(0.016, 0.045, 0.060), smoothstep(0.2, 1.9, deep));
	water = mix(water, vec3(0.018, 0.030, 0.026), calm * 0.75);
	ALBEDO = mix(water, vec3(0.70, 0.75, 0.75), foam);
	ALPHA = max(smoothstep(-0.05, 1.1, deep) * 0.95, foam * 0.85) * smoothstep(-0.06, 0.02, deep);
	ROUGHNESS = mix(0.10, 0.8, foam);
	SPECULAR = 0.5;
	NORMAL = normalize((VIEW_MATRIX * vec4(bump, 0.0)).xyz);
}
