shader_type spatial;
// One soft puff of a bank of fog. It faces the camera and fades where it meets
// the ground or a wall, so that no hard edge shows.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform sampler2D depth_texture : hint_depth_texture, repeat_disable, filter_nearest;
// Lanes that gusts have cleared: both ends of each, seen from above.
uniform vec4 lanes[8];
uniform int lane_count = 0;
uniform float lane_width = 1.6;
// Its colour below and above, and how thick it is. Smoke is the same, but darker.
uniform vec3 low_colour = vec3(0.60, 0.65, 0.69);
uniform vec3 high_colour = vec3(0.86, 0.88, 0.89);
uniform float density = 1.0;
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
	vec3 drift = vec3(sin(TIME * 0.23 + seed), 0.25 * sin(TIME * 0.31 + seed * 2.0), cos(TIME * 0.19 + seed)) * 0.35;
	VERTEX = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz + drift, 1.0)).xyz + vec3(VERTEX.xy * size, 0.0);
	MODELVIEW_MATRIX = mat4(1.0);
	MODELVIEW_NORMAL_MATRIX = mat3(1.0);
}

void fragment() {
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_texture, SCREEN_UV).r, 1.0);
	float room = VERTEX.z - behind.z / behind.w;
	float edge = 1.0 - smoothstep(0.25, 1.0, length(UV - 0.5) * 2.0);
	if (edge <= 0.02) {
		discard;
	}
	vec2 cloud = UV * 3.0 + vec2(TIME * 0.05 + seed, seed * 1.7);
	float thick = noise(cloud) * 0.6 + noise(cloud * 2.3) * 0.4;
	ALBEDO = mix(low_colour, high_colour, 0.35 + 0.65 * (1.0 - UV.y));
	ALPHA = edge * mix(0.25, 1.0, thick) * 0.32 * density * smoothstep(0.0, 0.8, room);
	vec2 place = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xz;
	for (int i = 0; i < lane_count; i++) {
		vec2 along = lanes[i].zw - lanes[i].xy;
		float share = clamp(dot(place - lanes[i].xy, along) / max(dot(along, along), 0.001), 0.0, 1.0);
		ALPHA *= smoothstep(lane_width * 0.7, lane_width * 1.3, distance(place, lanes[i].xy + along * share));
	}
}
