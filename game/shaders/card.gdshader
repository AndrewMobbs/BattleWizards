shader_type spatial;
render_mode world_vertex_coords;
// A playing card of stiff paper. It is bent here and never stretched: each point stays
// as far along the card as it was, and the card is rolled round a cylinder, as cardboard
// is. PlayingCard decides how much, and which way.

// The front and the back.
uniform sampler2D front : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D back : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
// Width and height of the card, and how thick it is.
uniform vec3 card = vec3(2.0, 3.0, 0.03);
// The direction in which it bends, on the card, and where along that it is held.
uniform vec2 along = vec2(0.0, 1.0);
uniform float held = 0.0;
// How far it turns in each unit of length: on both sides of there, and only past it.
uniform float bow = 0.0;
uniform float curl = 0.0;
// How much one pair of corners is raised above the other.
uniform float twist = 0.0;
// The height of whatever lies underneath, which it can't go through.
uniform float ground = -100.0;

varying flat float part;

void vertex() {
	// UV is the place on the card, and UV2 how high in its thickness and which part of it.
	vec2 p = (UV - 0.5) * card.xy;
	part = UV2.y;
	vec3 normal = mat3(transpose(MODEL_MATRIX)) * NORMAL;

	float s = dot(p, along) - held;
	float bend = bow + (s > 0.0 ? curl : 0.0);
	float turn = bend * s;
	float run = abs(bend) < 0.0001 ? s : sin(turn) / bend;
	float rise = abs(bend) < 0.0001 ? 0.5 * bend * s * s : (1.0 - cos(turn)) / bend;
	vec3 forward = vec3(along.x, 0.0, along.y);
	vec3 up = vec3(0.0, cos(turn), 0.0) - forward * sin(turn);
	vec3 slope = forward * cos(turn) + vec3(0.0, sin(turn), 0.0);
	vec3 at = vec3(p.x, 0.0, p.y) + forward * (run - s) + vec3(0.0, rise + twist * p.x * p.y, 0.0);
	normal = normal + forward * (-dot(normal, forward)) - vec3(0.0, normal.y, 0.0) + slope * dot(normal, forward) + up * normal.y;
	normal -= vec3(p.y, 0.0, p.x) * twist * normal.y;

	vec3 world = (MODEL_MATRIX * vec4(at + up * UV2.x * card.z, 1.0)).xyz;
	vec3 above = mat3(MODEL_MATRIX) * up;
	normal = normalize(mat3(MODEL_MATRIX) * normal);
	// Lying down, it keeps its thickness.
	float lowest = ground + (0.5 + UV2.x * sign(above.y)) * card.z;
	if (world.y < lowest) {
		world.y = lowest;
		if (part < 1.5) {
			normal = normalize(mix(normal, vec3(0.0, sign(normal.y), 0.0), 0.8));
		}
	}
	VERTEX = world;
	NORMAL = normal;
}

float grain(vec2 p) {
	return fract(sin(dot(floor(p), vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	if (part > 1.5) {
		// The cut edge, where the layers show.
		ALBEDO = vec3(0.70, 0.60, 0.44) * (0.75 + 0.25 * grain(UV * 90.0));
		ROUGHNESS = 0.95;
	} else {
		vec2 at = part < 0.5 ? UV : vec2(1.0 - UV.x, UV.y);
		vec3 ink = part < 0.5 ? texture(front, at).rgb : texture(back, at).rgb;
		// Handled for years: a little paler and rougher towards the edges.
		vec2 edge = min(at, 1.0 - at) * card.xy;
		float worn = 1.0 - smoothstep(0.0, 0.07, min(edge.x, edge.y));
		ALBEDO = mix(ink, vec3(0.74, 0.65, 0.49), worn * 0.45);
		ROUGHNESS = mix(0.42, 0.9, worn);
		SPECULAR = 0.35;
	}
}
