shader_type spatial;
// A thin line of disturbed air behind something fast. It trails along +z and
// turns its face to the camera.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

instance uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 0.4);
instance uniform float width = 0.04;
instance uniform float reach = 1.0;

void vertex() {
	vec3 eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	float back = VERTEX.z * reach;
	vec3 side = normalize(cross(vec3(0.0, 0.0, 1.0), eye - vec3(0.0, 0.0, back)) + vec3(0.0001));
	UV = vec2(VERTEX.z, VERTEX.x * 2.0);
	VERTEX = vec3(0.0, 0.0, back) + side * VERTEX.x * width;
}

void fragment() {
	ALBEDO = tint.rgb;
	ALPHA = tint.a * (1.0 - UV.x) * (1.0 - abs(UV.y)) * smoothstep(0.08, 0.45, UV.x);
}
