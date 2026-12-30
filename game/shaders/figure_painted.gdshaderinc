// For everyone who is painted. The textures are made by art/human/paint.py.
// surface: red is height, green roughness, alpha shade in the folds. Blue is
// metal above one half, and the soft sheen of velvet or fur below it.

#include "faded.gdshaderinc"

uniform sampler2D colour_map : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D surface_map : filter_linear_mipmap_anisotropic, repeat_disable;
// Metres of relief between black and white in the height channel.
const float RELIEF = 0.008;

#ifdef DYED
// How much each part takes its own colour: cloth, a second cloth, hair and skin.
uniform sampler2D dyes_map : filter_linear_mipmap_anisotropic, repeat_disable;
instance uniform vec3 cloth = vec3(0.4);
instance uniform vec3 second = vec3(0.4);
instance uniform vec3 hair = vec3(0.4);
// Skin is painted as it is, and this only makes it lighter or darker.
instance uniform vec3 skin = vec3(1.0);
// Whatever takes a colour is painted this grey. See art/human/villagers.py.
const float PLAIN = 0.4;
#endif

void fragment() {
	if (is_left_out(FRAGCOORD.xy)) {
		discard;
	}
	vec4 colour = texture(colour_map, UV);
#ifdef DYED
	vec4 dyes = texture(dyes_map, UV);
	colour.rgb *= mix(vec3(1.0), cloth / PLAIN, dyes.r) * mix(vec3(1.0), second / PLAIN, dyes.g)
			* mix(vec3(1.0), hair / PLAIN, dyes.b) * mix(vec3(1.0), skin, dyes.a);
#endif
	vec4 surface = texture(surface_map, UV);
	ALBEDO = colour.rgb;
	ALPHA = colour.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = surface.g;
	METALLIC = clamp(surface.b * 2.0 - 1.02, 0.0, 1.0);
	SPECULAR = 0.4;
	AO = surface.a;
	AO_LIGHT_AFFECT = 0.35;

	// Tilts the shading by the slope of the height, without needing tangents.
	vec3 across = dFdx(VERTEX);
	vec3 down = dFdy(VERTEX);
	vec2 step_x = dFdx(UV);
	vec2 step_y = dFdy(UV);
	float here = surface.r;
	float rise_x = (texture(surface_map, UV + step_x).r - here) * RELIEF;
	float rise_y = (texture(surface_map, UV + step_y).r - here) * RELIEF;
	vec3 r1 = cross(down, NORMAL);
	vec3 r2 = cross(NORMAL, across);
	float area = dot(across, r1);
	// Ignore the jump where one patch of the texture ends and another begins.
	float same_patch = step(abs(rise_x) + abs(rise_y), RELIEF * 0.35);
	vec3 slope = sign(area) * (rise_x * r1 + rise_y * r2) * same_patch;
	NORMAL = normalize(abs(area) * NORMAL - slope);

	float sheen = clamp(0.98 - surface.b * 2.0, 0.0, 1.0);
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	ALBEDO = greyed(ALBEDO * (1.0 + sheen * edge * 2.2));
}
