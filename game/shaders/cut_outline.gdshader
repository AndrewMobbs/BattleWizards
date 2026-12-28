shader_type spatial;
// The lines along the edges of a wall or roof that is cut away, and the flat top
// of its stump, which has the layer SECTION.
render_mode unshaded, shadows_disabled;
#include "cut_away.gdshaderinc"

const float SECTION = 14.0;
varying vec3 place;
varying flat float layer;

void vertex() {
	layer = UV2.x;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (is_over_someone(place, CAMERA_POSITION_WORLD)) {
		discard;
	}
	ALBEDO = layer == SECTION ? SECTION_COLOUR : LINE_COLOUR;
}
