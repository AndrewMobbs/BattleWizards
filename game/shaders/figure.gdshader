shader_type spatial;
// Colours are stored in the model. Alpha marks cloth that takes the class colour.

instance uniform vec3 cloth : source_color = vec3(0.5);

void fragment() {
	ALBEDO = COLOR.rgb * mix(vec3(1.0), cloth, COLOR.a);
	ROUGHNESS = 0.88;
	SPECULAR = 0.3;
}
