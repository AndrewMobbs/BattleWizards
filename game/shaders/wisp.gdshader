shader_type spatial;
// The will-o'-the-wisp: pale gold flame in the shape of a child. The bare child is
// nearly white, the smock over it is gold, and its hems and the point of its hood are
// torn into licks. The colours of the points come from marks() in art/human/build_wisp.py.
render_mode unshaded, cull_back, depth_draw_always, shadows_disabled;

uniform sampler3D turbulence : filter_linear, repeat_enable;
// How much of it has gone out, from 0 to 1.
instance uniform float gone = 0.0;

#include "faded.gdshaderinc"

varying vec3 at;
varying float loose;
varying float bare;
varying float feet;

float drift(vec3 p, float speed) {
	return texture(turbulence, p - vec3(0.0, TIME * speed, 0.0)).r;
}

void vertex() {
	at = VERTEX;
	loose = COLOR.r;
	bare = COLOR.g;
	feet = COLOR.b;
	// It wavers all over, and most where it is loose. Everything is drawn upwards.
	vec3 sway = vec3(drift(at * 0.55, 0.42), drift(at * 0.75 + 0.6, 0.60), drift(at * 0.55 + 0.3, 0.42)) - 0.5;
	VERTEX += sway * vec3(0.34, 0.30, 0.34) * loose + NORMAL * sway.y * 0.05;
	// As it goes out it is drawn up into a thread.
	VERTEX.xz *= 1.0 - 0.75 * gone * gone;
	VERTEX.y += gone * gone * (0.25 + 0.75 * at.y);
}

void fragment() {
	if (is_left_out(FRAGCOORD.xy)) {
		discard;
	}
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float broad = drift(at * vec3(0.9, 0.40, 0.9), 0.38);
	float fine = drift(at * vec3(2.4, 0.95, 2.4) + 0.37, 0.80);
	float licks = broad * 0.55 + fine * 0.45;
	// Thin at the edges, so that it is a flame and not a doll.
	float thick = smoothstep(0.0, 0.62, facing + (licks - 0.5) * 0.7);
	thick *= mix(0.88, 1.0, smoothstep(0.36, 0.60, licks));
	thick *= 1.0 - smoothstep(0.35, 1.0, loose + (0.5 - fine) * 1.5) * 0.9;
	thick *= 1.0 - feet * 0.75;
	thick *= smoothstep(gone * 1.3 - 0.3, gone * 1.3, licks);
	float heat = smoothstep(0.30, 0.68, licks) * 0.55 + facing * 0.45 - 0.12 - loose * 0.30;
	vec3 smock = mix(vec3(0.70, 0.29, 0.035), vec3(1.00, 0.66, 0.22), smoothstep(0.05, 0.80, heat));
	vec3 child = mix(vec3(0.95, 0.58, 0.19), vec3(1.06, 0.83, 0.43), smoothstep(0.05, 0.80, heat));
	ALBEDO = greyed(mix(smock, child, bare));
	ALPHA = thick * 0.92;
}
