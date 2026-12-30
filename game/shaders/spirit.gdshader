shader_type spatial;
// Smoke in the shape of a person. It is thickest in the middle and thins out towards
// its edges and its feet, and drifts upwards all the time.
render_mode depth_draw_always, cull_back, specular_disabled, shadows_disabled;

uniform sampler3D turbulence : filter_linear, repeat_enable;
instance uniform vec3 tint : source_color = vec3(0.5, 0.6, 0.7);
// Whether it burns from within.
instance uniform float glow = 0.0;
// How much of it has blown away, from 0 to 1.
instance uniform float gone = 0.0;

#include "faded.gdshaderinc"

varying vec3 at;

float drift(vec3 p, float speed) {
	return texture(turbulence, p - vec3(0.0, TIME * speed, 0.0)).r;
}

void vertex() {
	at = VERTEX;
	// Its outline is never still.
	float stir = drift(VERTEX * 0.9, 0.16) - 0.5;
	VERTEX += NORMAL * stir * 0.05 + vec3(0.0, gone * gone * 0.5, 0.0) + NORMAL * gone * 0.16;
}

void fragment() {
	if (is_left_out(FRAGCOORD.xy)) {
		discard;
	}
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float broad = drift(at * vec3(0.8, 0.45, 0.8), 0.10);
	float fine = drift(at * vec3(2.6, 1.3, 2.6) + 0.37, 0.24);
	float wisps = broad * 0.6 + fine * 0.4;
	float thick = smoothstep(0.02, 0.90, facing) * mix(0.45, 1.0, smoothstep(0.30, 0.66, wisps));
	// Nothing much of it reaches the ground.
	float low = smoothstep(-0.05, 0.75, at.y + (wisps - 0.5) * 0.7);
	thick *= mix(0.12, 1.0, low);
	thick *= smoothstep(gone * 1.3 - 0.3, gone * 1.3, wisps);
	vec3 colour = mix(tint * 0.50, mix(tint, vec3(1.0), 0.10), smoothstep(0.32, 0.68, wisps));
	vec3 hot = mix(vec3(1.0, 0.16, 0.02), vec3(1.0, 0.72, 0.24), smoothstep(0.42, 0.66, fine * 0.6 + broad * 0.4));
	ALBEDO = greyed(mix(colour, vec3(0.08, 0.03, 0.02), glow));
	EMISSION = greyed(mix(colour * 0.14, hot * 1.5, glow)) * (1.0 - faded);
	ALPHA = thick * 0.82;
}
