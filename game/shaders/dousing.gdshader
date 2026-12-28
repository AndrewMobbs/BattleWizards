shader_type spatial;
// Laid over whatever is on fire while the player aims something that could put it
// out. Embers glow at the edges of it all, and the part that would go out turns the
// colour of water, in one patch that runs from wall to roof.
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;

// Where it would land and how far it would reach. Nothing is chosen if that is 0.
uniform vec3 landing;
uniform float reach = 0.0;
// 1 if it falls from the sky, on everything above and below as well.
uniform float falls = 0.0;
varying vec3 place;

#include "speck.gdshaderinc"

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(speck(i), speck(i + vec2(1, 0)), f.x), mix(speck(i + vec2(0, 1)), speck(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = vec2(place.x + place.z * 0.7, place.y + place.z * 0.4);
	float ripple = noise(at * 2.2 + vec2(0.0, -TIME * 0.8));
	float rim = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 1.5);
	float beat = 0.72 + 0.28 * sin(TIME * 3.0);
	vec3 way = place - landing;
	way.y *= 1.0 - falls;
	float far = length(way) + (ripple - 0.5) * 0.35;
	float wet = reach > 0.0 ? 1.0 - smoothstep(reach - 0.18, reach + 0.06, far) : 0.0;
	float shore = reach > 0.0 ? smoothstep(0.30, 0.0, abs(far - reach + 0.08)) : 0.0;
	ALBEDO = mix(vec3(1.0, 0.42, 0.10), vec3(0.22, 0.62, 0.95), wet) + vec3(0.5, 0.75, 0.9) * shore;
	ALPHA = mix((0.10 + 0.40 * rim + 0.12 * ripple) * beat, 0.34 + 0.22 * ripple, wet) + 0.45 * shore;
}
