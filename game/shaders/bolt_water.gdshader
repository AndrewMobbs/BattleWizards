shader_type spatial;
// A rope of seawater thrown in an arc. UV.x is the distance along it in metres,
// UV.y which side, and NORMAL the way it runs. Only the part between the tail
// and the head is there.
render_mode cull_disabled, shadows_disabled;

uniform sampler3D turbulence : filter_linear, repeat_enable;
uniform float head = 0.0;
uniform float tail = 0.0;
uniform vec3 deep = vec3(0.030, 0.085, 0.085);
uniform vec3 foam_colour = vec3(0.50, 0.58, 0.57);

const float HALF = 0.34;

varying vec3 side_way;

void vertex() {
	vec3 to_eye = normalize(CAMERA_POSITION_WORLD - VERTEX);
	side_way = normalize(cross(NORMAL, to_eye) + vec3(0.0001));
	VERTEX += side_way * (UV.y - 0.5) * 2.0 * HALF;
	NORMAL = to_eye;
}

void fragment() {
	float back = head - UV.x;
	float front = UV.x - tail;
	float across = (UV.y - 0.5) * 2.0 * HALF;
	// It snakes, and twists like a rope.
	across += (texture(turbulence, vec3(UV.x * 0.22, TIME * 0.35, 0.1)).r - 0.5) * 0.42;
	float n = texture(turbulence, vec3(UV.x * 0.8 - TIME * 1.6, across * 1.6, 0.5)).r - 0.5;
	float fine = texture(turbulence, vec3(UV.x * 2.6 - TIME * 3.4, across * 5.0 + UV.x, 0.8)).r - 0.5;
	float girth = 0.055 + 0.10 * smoothstep(1.6, 0.1, back) + 0.03 * sin(UV.x * 5.0 - TIME * 14.0);
	girth *= smoothstep(-0.02, 0.22, back) * smoothstep(0.0, 1.4, front);
	float out_by = abs(across + n * 0.09) / max(girth, 0.001);
	float solid = 1.0 - smoothstep(0.75, 1.0, out_by + fine * 0.8);
	// Spray torn off along both edges.
	float spray = 0.55 * smoothstep(0.10, 0.34, fine + 0.06) * (1.0 - smoothstep(1.0, 2.5, out_by)) * step(0.01, girth);
	if (max(solid, spray) < 0.05) {
		discard;
	}
	float foam = clamp(smoothstep(0.5, 1.1, out_by) * 0.35 + smoothstep(0.0, 0.42, fine + n * 0.6) * 0.55 + spray * 0.4, 0.0, 1.0);
	foam = max(foam, 0.55 * smoothstep(0.6, 0.0, back));
	ALBEDO = mix(deep, foam_colour, foam);
	ALPHA = max(solid * mix(0.66, 0.88, foam), spray * 0.75);
	float turn = clamp(across / max(girth, 0.02), -0.95, 0.95) + fine * 0.8;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(side_way, 0.0)).xyz * turn);
	ROUGHNESS = mix(0.06, 0.6, foam);
	SPECULAR = 0.7;
}
