shader_type spatial;
// A crow in flight. UV.x is how far out along the wing a point is, or 0 on the
// body. The wings bend at the shoulder and wrist, with spells of gliding.
render_mode cull_disabled;

instance uniform float phase = 0.0;
// 1 for a crow that never stops to glide.
instance uniform float frenzy = 0.0;

const float SHOULDER = 0.04;
const float ARM = 0.27;

void vertex() {
	float beat = TIME * 13.0 + phase * 7.0;
	float effort = smoothstep(-0.35, 0.25, sin(TIME * 0.8 + phase * 2.3));
	effort = max(effort, frenzy);
	float arm = mix(0.16 + 0.03 * sin(TIME * 2.0 + phase), 0.12 + 0.62 * sin(beat), effort);
	float hand = mix(0.02, 0.10 + 0.85 * sin(beat - 1.0), effort);
	if (UV.x > 0.0) {
		float side = sign(VERTEX.x);
		float out_by = abs(VERTEX.x) - SHOULDER;
		float inner = min(out_by, ARM);
		float outer = max(out_by - ARM, 0.0);
		float bend = out_by > ARM ? hand : arm;
		vec2 at = vec2(SHOULDER, 0.0) + inner * vec2(cos(arm), sin(arm)) + outer * vec2(cos(hand), sin(hand));
		// The hand sweeps back a little on the way up.
		VERTEX.z += outer * 0.45 * effort * max(cos(beat - 1.0), 0.0);
		VERTEX.x = at.x * side;
		VERTEX.y += at.y;
		NORMAL = normalize(vec3(-sin(bend) * side, cos(bend), 0.0));
	} else {
		VERTEX.y -= effort * 0.02 * sin(beat);
	}
}

void fragment() {
	// A blue sheen where the light catches the feathers.
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 3.0);
	ALBEDO = COLOR.rgb + vec3(0.012, 0.018, 0.035) * rim;
	ROUGHNESS = 0.6;
	SPECULAR = 0.22;
}
