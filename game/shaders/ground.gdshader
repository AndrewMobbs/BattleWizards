shader_type spatial;
// Grass, bleached grass and bare earth. The vertex colour says how much:
// red is earth, green is bleached grass, blue is cobbles.
#include "scenery.gdshaderinc"

const float METRES = 4.0;
const float GRASS = 5.0;
const float EARTH = 6.0;
const float DRY = 11.0;
const float COBBLES = 12.0;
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
	broad /= LIFT[0];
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
	vec3 stones = texture(surface_map, vec3(uv, COBBLES)).rgb;
	// Dirt lies between the stones, and covers them towards the edge.
	float paved = smoothstep(0.35, 0.60, COLOR.b + (stones.r - 0.35) * 0.5 - broad * 0.12);
	colour = mix(colour, texture(colour_map, vec3(uv, COBBLES)).rgb, paved);
	surface = mix(surface, stones, paved);
	ALBEDO = colour * (1.0 + 0.22 * broad);
	ROUGHNESS = surface.g;
	SPECULAR = 0.2;
	AO = surface.b;
	AO_LIGHT_AFFECT = 0.4;
	float here = dot(share, vec3(grass_surface.r, earth_surface.r, dry_surface.r));
	float far_x = stretch(dFdx(uv), 3.0);
	float far_y = stretch(dFdy(uv), 3.0);
	vec2 at_x = uv + dFdx(uv) * far_x;
	vec2 at_y = uv + dFdy(uv) * far_y;
	float rise_x = mix(height_at(at_x, share) - here, texture(surface_map, vec3(at_x, COBBLES)).r - stones.r, paved) / far_x;
	float rise_y = mix(height_at(at_y, share) - here, texture(surface_map, vec3(at_y, COBBLES)).r - stones.r, paved) / far_y;
	NORMAL = bumped(NORMAL, VERTEX, rise_x * RELIEF, rise_y * RELIEF);
}
