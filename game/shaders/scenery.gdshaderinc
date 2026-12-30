// Shared by buildings, trees and ground. The layers are painted by
// art/scenery/paint_scenery.py. surface: red is height, green roughness, blue shade.

uniform sampler2DArray colour_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray surface_map : filter_linear_mipmap_anisotropic, repeat_enable;
// Metres between black and white in the height channel.
const float RELIEF = 0.05;
// How far each layer's height is exaggerated, as in paint_scenery.py.
const float LIFT[27] = { 3.0, 2.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 2.5, 3.0, 2.5, 1.0, 1.0, 1.0, 3.0, 1.0, 1.0, 1.0, 1.0, 1.8, 2.0, 3.0 };

// How far to stretch a step across the texture so that it spans a few texels.
// Close to the camera, one pixel's rise is lost in the rounding of the heights.
float stretch(vec2 pixel, float texels) {
	return max(1.0, texels / max(length(pixel) * float(textureSize(surface_map, 0).x), 0.001));
}

// Tilts a normal by the slope of a height in metres, without needing tangents.
vec3 bumped(vec3 normal, vec3 vertex, float rise_x, float rise_y) {
	vec3 r1 = cross(dFdy(vertex), normal);
	vec3 r2 = cross(normal, dFdx(vertex));
	float area = dot(dFdx(vertex), r1);
	return normalize(abs(area) * normal - sign(area) * (rise_x * r1 + rise_y * r2));
}
