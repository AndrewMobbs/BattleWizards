shader_type spatial;
// A falcon made of wind, with the crow's mesh. UV.x is how far out along the
// wing a point is, or 0 on the body. It beats its wings, then folds them.
render_mode cull_disabled, shadows_disabled, blend_mix;

instance uniform float fold = 0.0;
instance uniform float show = 1.0;

varying vec3 place;

void vertex() {
	place = VERTEX;
	if (UV.x > 0.0) {
		float side = sign(VERTEX.x);
		float out_by = abs(VERTEX.x) - 0.04;
		// Long and narrow, where a crow's wing is broad.
		VERTEX.z = mix(VERTEX.z, VERTEX.z * 0.8 + out_by * 0.30, 1.0);
		float beat = 0.75 * sin(TIME * 21.0) * (1.0 - fold) + 0.12;
		float outer = max(out_by - 0.20, 0.0);
		// Folded, the wing swings back along the body.
		float swing = fold * 1.05;
		vec2 flat_out = vec2(out_by * cos(swing) * mix(1.12, 0.62, fold), VERTEX.z + out_by * sin(swing) * 0.85);
		VERTEX = vec3((0.04 + flat_out.x * cos(beat)) * side, VERTEX.y + flat_out.x * sin(beat) + outer * beat * 0.5, flat_out.y);
		NORMAL = normalize(vec3(-sin(beat) * side, cos(beat), 0.0));
	}
}

void fragment() {
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0);
	// A peregrine: slate above, barred, with a dark hood and dark wingtips.
	float bars = smoothstep(-0.3, 0.5, sin(UV.x > 0.0 ? place.z * 75.0 : place.z * 55.0));
	vec3 slate = mix(vec3(0.13, 0.16, 0.20), vec3(0.34, 0.39, 0.45), bars);
	float dark = UV.x > 0.0 ? smoothstep(0.55, 1.0, UV.x) : smoothstep(-0.10, -0.17, place.z);
	ALBEDO = mix(slate, vec3(0.05, 0.06, 0.08), dark * 0.8);
	EMISSION = vec3(0.10, 0.15, 0.20) * (0.25 + rim);
	ROUGHNESS = 0.7;
	ALPHA = mix(0.72, 0.95, rim) * show;
}
