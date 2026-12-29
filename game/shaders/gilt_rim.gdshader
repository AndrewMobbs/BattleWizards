shader_type canvas_item;
// A raised rim of polished gold around a button, like the edge of a plate.
// Reflections drift along it, and now and then a glint crosses.

// In pixels: the size of the whole rim, how wide the metal is, and its corners.
uniform vec2 size = vec2(158.0, 56.0);
uniform float width = 6.0;
uniform float corner = 7.0;
// Seconds, from GiltRim. With TIME, Godot would draw every frame for as long as
// the rim is shown.
uniform float moment = 0.0;
// Seconds from one glint to the next.
uniform float between = 3.5;

const vec3 SHADE = vec3(0.30, 0.17, 0.04);
const vec3 GOLD = vec3(0.80, 0.56, 0.18);
const vec3 SHINE = vec3(1.0, 0.93, 0.68);

// How far outside a rectangle with round corners.
float outside(vec2 p) {
	vec2 q = abs(p) - size * 0.5 + corner;
	return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - corner;
}

void fragment() {
	vec2 p = (UV - 0.5) * size;
	float depth = -outside(p);
	vec2 outward = normalize(vec2(
			outside(p + vec2(0.5, 0.0)) - outside(p - vec2(0.5, 0.0)),
			outside(p + vec2(0.0, 0.5)) - outside(p - vec2(0.0, 0.5))) + vec2(0.0001));

	// The metal is round in section, so it leans outward at the outer edge and
	// inward at the inner one. Light comes from the upper left.
	float across = clamp(depth / width, 0.0, 1.0) * 2.0 - 1.0;
	vec3 normal = vec3(outward * -across, sqrt(max(1.0 - across * across, 0.0)));
	float light = dot(normal, normalize(vec3(-0.45, -0.75, 0.55)));

	float along = dot(p, vec2(0.86, 0.5));
	float drift = 0.5 + 0.5 * sin(along * 0.075 - moment * 1.3 + across * 0.9);
	drift *= 0.6 + 0.4 * sin(along * 0.031 + moment * 0.7);
	float sweep = along - (fract(moment / between) * 2.0 - 1.0) * (size.x * 0.5 + size.y + 40.0);
	float glint = exp(-sweep * sweep / 180.0);

	vec3 gold = mix(SHADE, GOLD, smoothstep(-0.7, 0.5, light));
	gold = mix(gold, SHINE, smoothstep(0.55, 1.0, light) * (0.35 + 0.5 * drift));
	gold = mix(gold, SHINE, glint * (0.35 + 0.65 * normal.z));
	float metal = smoothstep(0.0, 1.0, depth) * (1.0 - smoothstep(width - 0.5, width + 0.5, depth));
	COLOR = vec4(gold, metal);
}
