shader_type spatial;
// Weapons and gear. Each vertex carries its colour, and alpha marks metal.

void fragment() {
	ALBEDO = pow(COLOR.rgb, vec3(2.2));
	METALLIC = COLOR.a * 0.6;
	ROUGHNESS = mix(0.85, 0.35, COLOR.a);
}
