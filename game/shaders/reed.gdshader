shader_type spatial;
// Reeds and sedge in a swamp. Each blade bends in the wind from its foot up.
render_mode cull_disabled;

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	float bend = UV.y * UV.y;
	float gust = sin(TIME * 1.3 + at.x * 0.7 + at.z * 0.5) + 0.4 * sin(TIME * 3.1 + at.x * 2.0);
	VERTEX.x += bend * gust * 0.05;
	VERTEX.z += bend * gust * 0.03;
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.7));
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.85;
	SPECULAR = 0.15;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	BACKLIGHT = vec3(0.10, 0.12, 0.03);
}
