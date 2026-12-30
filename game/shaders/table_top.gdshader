shader_type spatial;
// Old oak boards, for the table that the cards are dealt on.

uniform float wide = 2.6;
uniform vec3 pale : source_color = vec3(0.36, 0.22, 0.12);
uniform vec3 dark : source_color = vec3(0.15, 0.08, 0.04);

varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float chance(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(chance(i), chance(i + vec2(1.0, 0.0)), f.x), mix(chance(i + vec2(0.0, 1.0)), chance(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float board = floor(at.y / wide);
	float across = fract(at.y / wide);
	// Each board is from another tree.
	vec2 p = vec2(at.x + chance(vec2(board, 3.0)) * 50.0, at.y);
	float wave = noise(p * vec2(0.25, 1.1)) * 3.0;
	float rings = 0.5 + 0.5 * sin((p.y * 5.0 + wave) * 3.0);
	float fibre = noise(p * vec2(1.6, 46.0)) * 0.6 + noise(p * vec2(5.0, 120.0)) * 0.4;
	float tone = 0.45 * rings + 0.55 * fibre;
	tone = mix(tone, chance(vec2(board, 9.0)), 0.25);
	vec3 wood = mix(dark, pale, tone);
	float gap = smoothstep(0.0, 0.018, min(across, 1.0 - across));
	ALBEDO = wood * mix(0.15, 1.0, gap);
	ROUGHNESS = mix(0.75, 0.5, tone);
	SPECULAR = 0.3;
}
