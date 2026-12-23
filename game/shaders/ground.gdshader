shader_type spatial;
// Grass, bleached grass and bare earth. The vertex colour says how much:
// red is earth, green is bleached grass.
#include "scenery.gdshaderinc"

const float METRES = 4.0;
const float GRASS = 5.0;
const float EARTH = 6.0;
const float DRY = 11.0;
const float PLASTER = 0.0;

varying vec2 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float height_at(vec2 uv, vec3 share) {
	return dot(share, vec3(texture(surface_map, vec3(uv, GRASS)).r, texture(surface_map, vec3(uv, EARTH)).r,
			texture(surface_map, vec3(uv, DRY)).r));
}

void fragment() {
	vec2 uv = place / METRES;
	// Broad, irregular variation, so that the repeat does not show from above.
	float broad = texture(surface_map, vec3(place / 23.0, PLASTER)).r + texture(surface_map, vec3(place.yx / 9.7, PLASTER)).r;
	broad = clamp((broad - 0.32) * 3.0, -1.0, 1.0);
	vec3 grass_surface = texture(surface_map, vec3(uv, GRASS)).rgb;
	// Blades of grass stand up through the earth where the two meet.
	float edge = (grass_surface.r - 0.3) * 0.7 - broad * 0.22;
	float earth = smoothstep(0.38, 0.62, COLOR.r - edge * 0.5);
	float dry = smoothstep(0.30, 0.70, COLOR.g + edge * 0.6) * (1.0 - earth);
	vec3 share = vec3(1.0 - earth - dry, earth, dry);
	vec3 earth_surface = texture(surface_map, vec3(uv, EARTH)).rgb;
	vec3 dry_surface = texture(surface_map, vec3(uv, DRY)).rgb;
	vec3 surface = grass_surface * share.x + earth_surface * share.y + dry_surface * share.z;
	vec3 colour = texture(colour_map, vec3(uv, GRASS)).rgb * share.x + texture(colour_map, vec3(uv, EARTH)).rgb * share.y
			+ texture(colour_map, vec3(uv, DRY)).rgb * share.z;
	ALBEDO = colour * (1.0 + 0.22 * broad);
	ROUGHNESS = surface.g;
	SPECULAR = 0.2;
	AO = surface.b;
	AO_LIGHT_AFFECT = 0.4;
	float here = dot(share, vec3(grass_surface.r, earth_surface.r, dry_surface.r));
	NORMAL = bumped(NORMAL, VERTEX, (height_at(uv + dFdx(uv), share) - here) * RELIEF, (height_at(uv + dFdy(uv), share) - here) * RELIEF);
}
