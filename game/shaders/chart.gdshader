shader_type canvas_item;
// Ink and watercolour on old paper: grain, blotches, a crease down the middle
// and darker edges. Everything on the county map is drawn through it.

uniform vec2 sheet = vec2(1200.0, 900.0);

// In the units the map is laid out in, whatever size the window is.
varying vec2 place;

float speck(vec2 at) {
	return fract(sin(dot(at, vec2(127.1, 311.7))) * 43758.5453);
}

float cloud(vec2 at) {
	vec2 cell = floor(at);
	vec2 part = smoothstep(0.0, 1.0, at - cell);
	return mix(mix(speck(cell), speck(cell + vec2(1.0, 0.0)), part.x), mix(speck(cell + vec2(0.0, 1.0)), speck(cell + vec2(1.0, 1.0)), part.x), part.y);
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 at = place;
	vec2 on = at / sheet;
	float grain = cloud(at * vec2(0.9, 0.35)) * 0.5 + cloud(at * 0.6) * 0.5;
	float blotch = cloud(at * 0.011) * 0.6 + cloud(at * 0.031 + 7.0) * 0.4;
	float crease = exp(-abs(on.x - 0.5) * sheet.x * 0.35) * 0.10 - exp(-abs(on.x - 0.503) * sheet.x * 0.5) * 0.06;
	vec2 edge = min(on, 1.0 - on) * sheet;
	float worn = exp(-min(edge.x, edge.y) / 46.0);
	float shade = 1.0 + (grain - 0.5) * 0.10 + (blotch - 0.5) * 0.16 - crease;
	COLOR.rgb *= shade * mix(vec3(1.0), vec3(0.74, 0.62, 0.45), worn * 0.75);
}
