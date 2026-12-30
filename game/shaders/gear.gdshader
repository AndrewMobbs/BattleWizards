shader_type spatial;
// Weapons and gear. Each vertex carries its colour, and alpha marks metal.
// Whatever is white takes the colour of whoever wears it.
#include "faded.gdshaderinc"

instance uniform vec3 dye = vec3(1.0);

void fragment() {
	if (is_left_out(FRAGCOORD.xy)) {
		discard;
	}
	// With smoothed edges, the colour at the rim of a shape is guessed from beyond it,
	// and can fall below 0. pow() then gives no number at all, and the glow spreads
	// that into a white flash.
	vec4 paint = clamp(COLOR, 0.0, 1.0);
	ALBEDO = greyed(pow(paint.rgb, vec3(2.2)) * dye);
	METALLIC = paint.a * 0.6;
	ROUGHNESS = mix(0.85, 0.35, paint.a);
}
