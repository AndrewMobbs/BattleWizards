shader_type spatial;
// Cards of leaves, seen from both sides and lit as one rounded crown.
render_mode cull_disabled;
#include "scenery.gdshaderinc"

varying flat float layer;

void vertex() {
	layer = UV2.x;
}

void fragment() {
	vec4 colour = texture(colour_map, vec3(UV, layer));
	ALBEDO = colour.rgb * COLOR.rgb;
	// A card seen edge on would show as a streak.
	vec3 flat_normal = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	ALPHA = colour.a * smoothstep(0.12, 0.40, abs(dot(flat_normal, VIEW)));
	ALPHA_SCISSOR_THRESHOLD = 0.4;
	ROUGHNESS = 0.8;
	SPECULAR = 0.2;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	BACKLIGHT = vec3(0.22, 0.24, 0.08);
}
