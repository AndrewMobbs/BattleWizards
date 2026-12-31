shader_type spatial;
// The sea along a shore. The vertex colour's red holds the depth of the water in
// metres: it is clear and green over the sand, and breaks in lines of foam.
render_mode depth_draw_opaque;

// 1 for a lake, which has no surf.
instance uniform float calm = 0.0;
// Metres a second that a river carries its ripples.
instance uniform vec2 current = vec2(0.0);
// How much of its rise a flood has yet to make or has lost again, from 0 to 1. The
// vertex colour's blue holds that rise in metres, and is 0 for all other water.
instance uniform float ebb = 0.0;

varying vec3 place;
varying float deep;
// How much of it shows, from the green, where a river runs into a lake or the sea.
varying float strength;
// 1 on top of the water, and 0 down the side of it at the edge of the map.
varying float top;

#include "speck.gdshaderinc"

// Turns each layer of waves a different way, so that no grid shows.
vec2 turned(vec2 at, float angle) {
	return mat2(vec2(cos(angle), sin(angle)), vec2(-sin(angle), cos(angle))) * at;
}

float cloud(vec2 at) {
	vec2 cell = floor(at);
	vec2 part = at - cell;
	part = part * part * part * (part * (part * 6.0 - 15.0) + 10.0);
	return mix(mix(speck(cell), speck(cell + vec2(1.0, 0.0)), part.x), mix(speck(cell + vec2(0.0, 1.0)), speck(cell + vec2(1.0, 1.0)), part.x), part.y);
}

float swell(vec2 at) {
	return cloud(turned(at, 0.5) * 0.55 + TIME * vec2(0.22, 0.10)) * 1.0 + cloud(turned(at, 1.3) * 1.5 - TIME * vec2(0.18, 0.31)) * 0.45
			+ cloud(turned(at, 2.2) * 4.1 + TIME * vec2(0.5, 0.4)) * 0.16;
}

void vertex() {
	VERTEX.y -= COLOR.b * ebb;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	deep = COLOR.r * 3.0 - 0.2 - COLOR.b * ebb;
	strength = COLOR.g;
	top = step(0.5, NORMAL.y);
}

void fragment() {
	vec2 at = place.xz - current * TIME;
	float here = swell(at);
	vec3 bump = normalize(vec3(here - swell(at + vec2(0.12, 0.0)), 0.42 + calm * 0.9, here - swell(at + vec2(0.0, 0.12))));
	float ragged = cloud(turned(at, 0.8) * 0.7) * 0.55 + cloud(turned(at, 1.9) * 2.6) * 0.28 + cloud(turned(at, 2.7) * 9.0) * 0.17;
	// Waves come in towards the shore, and each leaves a thin edge of foam.
	float wave = fract(deep * 1.15 + TIME * 0.10 + ragged * 0.55);
	float breaking = smoothstep(0.80, 0.97, wave) * (1.0 - smoothstep(0.35, 1.25, deep));
	float edge = (1.0 - smoothstep(0.0, 0.05, abs(deep - 0.03 - (ragged - 0.5) * 0.16))) * smoothstep(0.32, 0.55, ragged);
	float foam = clamp(breaking * smoothstep(0.30, 0.62, ragged) + edge * 0.8, 0.0, 1.0);
	foam *= (1.0 - calm) * top;
	vec3 water = mix(vec3(0.060, 0.115, 0.105), vec3(0.016, 0.045, 0.060), smoothstep(0.2, 1.9, deep));
	water = mix(water, vec3(0.018, 0.030, 0.026), calm * 0.75);
	// A stream or a ford is too shallow to hide its bed, and would look dry from
	// above if it weren't tinted more, with riffles where it runs over the stones.
	float running = step(0.01, length(current));
	float shallow = running * smoothstep(0.03, 0.16, deep) * (1.0 - smoothstep(0.45, 1.0, deep)) * top;
	vec2 down = running > 0.0 ? normalize(current) : vec2(1.0, 0.0);
	vec2 streak = vec2(dot(at, down) * 0.9, dot(at, vec2(-down.y, down.x)) * 3.4);
	float riffle = smoothstep(0.56, 0.80, cloud(streak + (ragged - 0.5) * 1.6) * 0.7 + cloud(streak * 2.7) * 0.3) * shallow;
	water = mix(water, vec3(0.050, 0.095, 0.105), shallow);
	foam = max(foam, riffle * 0.30);
	ALBEDO = mix(water, vec3(0.70, 0.75, 0.75), foam);
	// Seen at a slant there is more water to look through. It hides the end of the bed.
	float through = deep / max(0.15, dot(VIEW, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz));
	ALPHA = max(max(max(smoothstep(-0.05, 1.1, deep) * 0.95, shallow * 0.62), smoothstep(0.6, 2.4, through)), foam * 0.85) * smoothstep(-0.06, 0.02, deep) * strength;
	ROUGHNESS = mix(0.8, mix(0.10, 0.8, foam), top);
	SPECULAR = 0.5;
	NORMAL = mix(NORMAL, normalize((VIEW_MATRIX * vec4(bump, 0.0)).xyz), top);
}
