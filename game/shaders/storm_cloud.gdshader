shader_type spatial;
// One ragged puff of a small storm. The puffs circle over the place, thickest
// round the edge, so that the people under it can still be seen from above.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform sampler2D depth_texture : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 middle;
// How lit up it is from inside, from 0 to 1.
uniform float flash = 0.0;
// How much of it has gathered, from 0 to 1.
uniform float gathered = 1.0;
varying float seed;

#include "speck.gdshaderinc"

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(speck(i), speck(i + vec2(1, 0)), f.x), mix(speck(i + vec2(0, 1)), speck(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	seed = INSTANCE_CUSTOM.r * 40.0;
	float size = length(MODEL_MATRIX[0].xyz);
	float turn = TIME * 0.45;
	vec3 out_from = MODEL_MATRIX[3].xyz - middle;
	out_from.xz = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * out_from.xz * mix(1.6, 1.0, gathered);
	out_from.y += 0.25 * sin(TIME * 0.9 + seed);
	VERTEX = (VIEW_MATRIX * vec4(middle + out_from, 1.0)).xyz + vec3(VERTEX.xy * size, 0.0);
	MODELVIEW_MATRIX = mat4(1.0);
	MODELVIEW_NORMAL_MATRIX = mat3(1.0);
}

void fragment() {
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_texture, SCREEN_UV).r, 1.0);
	float room = VERTEX.z - behind.z / behind.w;
	float edge = 1.0 - smoothstep(0.15, 1.0, length(UV - 0.5) * 2.0);
	vec2 cloud = UV * 3.0 + vec2(TIME * 0.12 + seed, seed * 1.7);
	float thick = noise(cloud) * 0.6 + noise(cloud * 2.6) * 0.4;
	vec3 dark = mix(vec3(0.022, 0.030, 0.043), vec3(0.13, 0.16, 0.20), thick * (1.0 - 0.6 * UV.y));
	ALBEDO = dark + vec3(0.55, 0.65, 0.85) * flash * thick;
	ALPHA = edge * mix(0.2, 1.0, thick) * 0.92 * gathered * smoothstep(0.0, 0.8, room);
}
