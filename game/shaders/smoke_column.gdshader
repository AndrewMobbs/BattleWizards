shader_type spatial;
// One puff of the smoke that goes up from a burning building. Each rises from
// where it began, swells, leans with the wind and thins out, and then begins again.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform sampler2D depth_texture : hint_depth_texture, repeat_disable, filter_nearest;
uniform float tall = 9.0;
// How much of it is left, from 0 to 1, as the fire dies down.
uniform float density = 1.0;
varying float seed;
varying float age;

#include "speck.gdshaderinc"

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(speck(i), speck(i + vec2(1, 0)), f.x), mix(speck(i + vec2(0, 1)), speck(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	seed = INSTANCE_CUSTOM.r * 53.0;
	age = fract(TIME * 0.17 + INSTANCE_CUSTOM.r);
	float size = length(MODEL_MATRIX[0].xyz) * mix(0.45, 1.75, sqrt(age));
	vec3 way = vec3(0.42, 1.0, 0.17) * tall * age;
	way.xz *= age + 0.25;
	way.xz += 0.5 * vec2(sin(age * 5.0 + seed), cos(age * 4.0 + seed * 1.7)) * age;
	VERTEX = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz + way, 1.0)).xyz + vec3(VERTEX.xy * size, 0.0);
	MODELVIEW_MATRIX = mat4(1.0);
	MODELVIEW_NORMAL_MATRIX = mat3(1.0);
}

void fragment() {
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_texture, SCREEN_UV).r, 1.0);
	float room = VERTEX.z - behind.z / behind.w;
	vec2 cloud = UV * 2.6 + vec2(seed, seed * 1.7 + TIME * 0.12);
	float thick = noise(cloud) * 0.6 + noise(cloud * 2.4) * 0.4;
	float edge = 1.0 - smoothstep(0.2, 1.0, length(UV - 0.5) * 2.0 + (thick - 0.5) * 0.5);
	vec3 colour = mix(vec3(0.035, 0.030, 0.028), vec3(0.125, 0.115, 0.108), thick * (1.0 - 0.55 * UV.y) + age * 0.2);
	// Lit from below by the fire.
	ALBEDO = colour + vec3(0.55, 0.13, 0.02) * (1.0 - smoothstep(0.0, 0.16, age)) * UV.y;
	if (edge <= 0.02) {
		discard;
	}
	ALPHA = edge * mix(0.3, 1.0, thick) * smoothstep(0.0, 0.10, age) * (1.0 - smoothstep(0.5, 1.0, age)) * 0.9 * density * smoothstep(0.0, 0.8, room);
}
