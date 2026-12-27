shader_type spatial;
// Weapons and gear. Each vertex carries its colour, and alpha marks metal.
// Whatever is white takes the colour of whoever wears it.
instance uniform vec3 dye = vec3(1.0);

void fragment() {
	ALBEDO = pow(COLOR.rgb, vec3(2.2)) * dye;
	METALLIC = COLOR.a * 0.6;
	ROUGHNESS = mix(0.85, 0.35, COLOR.a);
}
