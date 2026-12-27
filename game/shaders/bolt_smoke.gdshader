shader_type spatial;
// The line of thin smoke that a bullet leaves behind it. UV.x is the distance
// along it in metres, UV.y which side, and NORMAL the way it runs. It widens
// and breaks up as it gets older.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform sampler3D turbulence : filter_linear, repeat_enable;
uniform float head = 0.0;
uniform float age : hint_range(0.0, 1.0) = 0.0;

const float HALF = 0.34;

void vertex() {
	vec3 to_eye = normalize(CAMERA_POSITION_WORLD - VERTEX);
	vec3 side = normalize(cross(NORMAL, to_eye) + vec3(0.0001));
	VERTEX += side * (UV.y - 0.5) * 2.0 * HALF + vec3(0.0, 0.22 * age, 0.0);
}

void fragment() {
	float across = (UV.y - 0.5) * 2.0 * HALF;
	// Never quite straight, even at first.
	across += (texture(turbulence, vec3(UV.x * 0.16, age * 0.25, 0.3)).r - 0.5) * mix(0.10, 0.75, age);
	float torn = texture(turbulence, vec3(UV.x * 0.45, across * 0.9, 0.6 + age * 0.3)).r;
	float fine = texture(turbulence, vec3(UV.x * 1.7, across * 4.0, 0.1 + age * 0.5)).r;
	float girth = mix(0.03, 0.20, sqrt(age)) * mix(0.6, 1.4, fine);
	float body = 1.0 - smoothstep(0.0, 1.0, abs(across) / girth);
	// Wisps with gaps between them.
	float whole = 1.0 - smoothstep(0.38, 0.62, torn) * mix(0.75, 1.0, smoothstep(0.0, 0.5, age));
	// Thickest near the gun.
	float far = mix(1.0, 0.6, smoothstep(0.0, 6.0, UV.x));
	ALBEDO = vec3(0.60, 0.58, 0.54);
	ALPHA = body * whole * far * 0.55 * (1.0 - age) * step(UV.x, head);
}
