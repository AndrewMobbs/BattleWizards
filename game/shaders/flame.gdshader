shader_type spatial;
// A wall of flame, drawn as a volume: each pixel steps through a box around
// the fire and adds up how hot it is. That keeps it one ragged mass, with
// filaments and loose licks, from any angle.
render_mode unshaded, cull_front, shadows_disabled, depth_draw_never, depth_test_disabled, blend_premul_alpha;

const int STEPS = 28;
const int MOST = 40;

uniform sampler3D turbulence : filter_linear, repeat_enable;
uniform sampler2D depth_texture : hint_depth_texture, repeat_disable, filter_nearest;
// The box in its own space: x along the fire, y up, z across.
uniform vec3 low;
uniform vec3 high;
// Height of the ground, and how strongly it burns, at each step along the line.
uniform float ground[MOST];
uniform float strength[MOST];
uniform int count = 2;
uniform float spacing = 0.25;
// How far along it the fire has got, while it spreads.
uniform float reach = 1000.0;

varying vec3 eye;
varying vec3 at;

void vertex() {
	at = VERTEX;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

// Dull red through strong orange to yellow. Large fires show very little white.
vec3 glow(float heat) {
	vec3 colour = mix(vec3(0.16, 0.008, 0.0), vec3(0.75, 0.07, 0.002), smoothstep(0.0, 0.35, heat));
	colour = mix(colour, vec3(1.35, 0.27, 0.008), smoothstep(0.3, 0.65, heat));
	return mix(colour, vec3(1.8, 0.78, 0.07), smoothstep(0.65, 1.0, heat));
}

// How thick the fire is at a point, and how hot.
vec2 fire_at(vec3 p, float time) {
	float share = clamp(p.x / spacing, 0.0, float(count - 1));
	int here = int(share);
	int next = min(here + 1, count - 1);
	float burning = mix(strength[here], strength[next], fract(share));
	float up = p.y - mix(ground[here], ground[next], fract(share));
	// It tapers off past either end.
	float past = max(-p.x, p.x - min(float(count - 1) * spacing, reach));
	burning *= 1.0 - smoothstep(-0.25, 0.35, past);
	if (up < 0.0 || burning <= 0.01) {
		return vec2(0.0);
	}
	// Broad surges make some parts leap higher than others.
	float surge = texture(turbulence, vec3(p.x * 0.11, time * 0.16, 0.3)).r;
	float height = mix(1.15, 2.9, smoothstep(0.3, 0.7, surge)) * burning;
	float rise = up / max(height, 0.01);
	// Slow eddies bend the whole flame, more so higher up.
	vec3 eddy = texture(turbulence, vec3(p.x * 0.16, up * 0.13 - time * 0.42, p.z * 0.16 + 0.5)).rgb - 0.5;
	p.x += eddy.r * 1.5 * min(up, 1.2);
	p.z += (texture(turbulence, vec3(p.x * 0.16 + 0.4, up * 0.13 - time * 0.42, p.z * 0.16)).r - 0.5) * 1.3 * min(up, 1.2);
	float across = abs(p.z) / mix(0.58, 0.32, min(rise, 1.0));
	// Nothing burns this far out, so skip the detail.
	if (rise > 1.3 || across > 2.0) {
		return vec2(0.0);
	}
	// Billows, drawn out upwards, with crinkled detail that rises faster.
	float n = texture(turbulence, vec3(p.x * 0.40, up * 0.20 - time * 0.55, p.z * 0.40)).r * 0.55
			+ texture(turbulence, vec3(p.x * 0.95, up * 0.50 - time * 1.05, p.z * 0.95 + 0.3)).r * 0.45;
	float fine = texture(turbulence, vec3(p.x * 2.3, up * 1.35 - time * 2.1, p.z * 2.3 + 0.6)).r * 0.6
			+ texture(turbulence, vec3(p.x * 4.7, up * 2.9 - time * 3.6, p.z * 4.7)).r * 0.4;
	float thick = 0.80 - across * across * 0.6 + (n - 0.5) * 3.0 + (fine - 0.5) * 1.3 - rise * 0.95;
	thick = clamp(thick, 0.0, 1.0) * smoothstep(1.3, 0.9, rise);
	float heat = clamp(0.50 + (n - 0.5) * 1.5 + (fine - 0.5) * 3.0 - rise * 0.34, 0.0, 1.0) * smoothstep(0.0, 0.45, thick);
	return vec2(thick, heat);
}

void fragment() {
	vec3 along = normalize(at - eye);
	vec3 to_low = (low - eye) / along;
	vec3 to_high = (high - eye) / along;
	vec3 nearest = min(to_low, to_high);
	vec3 furthest = max(to_low, to_high);
	float from = max(max(nearest.x, max(nearest.y, nearest.z)), 0.0);
	float to = min(furthest.x, min(furthest.y, furthest.z));
	// Stop at whatever solid thing is in the way.
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_texture, SCREEN_UV).r, 1.0);
	vec3 solid = (inverse(MODEL_MATRIX) * INV_VIEW_MATRIX * vec4(behind.xyz / behind.w, 1.0)).xyz;
	to = min(to, dot(solid - eye, along));
	if (to <= from) {
		discard;
	}
	float stride = (to - from) / float(STEPS);
	// A different start for each pixel hides the steps.
	float jitter = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	vec3 light = vec3(0.0);
	float through = 1.0;
	for (int i = 0; i < STEPS; i++) {
		vec2 fire = fire_at(eye + along * (from + (float(i) + jitter) * stride), TIME);
		if (fire.x > 0.0) {
			float thick = 1.0 - exp(-fire.x * 9.0 * stride);
			light += through * thick * glow(fire.y);
			through *= 1.0 - thick * 0.93;
			if (through < 0.03) {
				break;
			}
		}
	}
	ALBEDO = light;
	ALPHA = 1.0 - through;
}
