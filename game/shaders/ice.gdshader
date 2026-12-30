shader_type spatial;
// A frozen pool: dark ice with white cracks and blown snow. The vertex colour's
// red is the depth beneath, so the ice whitens and ends at the bank.
varying vec3 place;
varying float deep;
// How much of it shows, from the green, where one sheet meets another.
varying float strength;

#include "speck.gdshaderinc"

float cloud(vec2 at) {
	vec2 cell = floor(at);
	vec2 part = smoothstep(0.0, 1.0, at - cell);
	return mix(mix(speck(cell), speck(cell + vec2(1.0, 0.0)), part.x), mix(speck(cell + vec2(0.0, 1.0)), speck(cell + vec2(1.0, 1.0)), part.x), part.y);
}

float crack(vec2 at) {
	return 1.0 - smoothstep(0.0, 0.022, abs(cloud(at) * 0.65 + cloud(at * 2.7 + 5.0) * 0.35 - 0.5));
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	deep = COLOR.r * 3.0 - 0.2;
	strength = COLOR.g;
}

void fragment() {
	vec2 at = place.xz;
	float blown = cloud(at * 0.45) * 0.55 + cloud(at * vec2(1.1, 3.0)) * 0.28 + cloud(at * 8.0) * 0.17;
	float snow = smoothstep(0.50, 0.64, blown + (1.0 - smoothstep(0.0, 0.35, deep)) * 0.4);
	float lines = max(crack(at * 0.38), crack(at * 0.9 + 20.0) * 0.6);
	vec3 ice = mix(vec3(0.16, 0.24, 0.29), vec3(0.075, 0.135, 0.175), smoothstep(0.1, 0.6, deep));
	ALBEDO = mix(mix(ice, vec3(0.55, 0.64, 0.70), lines * 0.8), vec3(0.60, 0.65, 0.72), snow);
	ROUGHNESS = mix(0.16 + 0.2 * lines, 0.8, snow);
	SPECULAR = 0.5;
	ALPHA = smoothstep(-0.05, 0.04, deep) * strength;
}
