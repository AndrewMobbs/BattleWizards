shader_type spatial;
// Grass, bleached grass and bare earth. The vertex colour says how much:
// red is earth, green is bleached grass, blue is cobbles. UV holds snow and sand,
// and UV2 shingle and heather.
#include "scenery.gdshaderinc"

const float METRES = 4.0;
const float GRASS = 5.0;
const float EARTH = 6.0;
const float DRY = 11.0;
const float COBBLES = 12.0;
const float PLASTER = 0.0;
const float SNOW = 18.0;
const float SAND = 19.0;
const float SHINGLE = 20.0;
const float HEATHER = 22.0;

// Swamps: the middle of each, seen from above, then its radius.
uniform vec3 swamps[12];
uniform int swamp_count = 0;

// The height of the sea. Ground just above it is wet.
uniform float tide = -1000.0;

varying vec2 place;
varying vec4 cover;
varying vec3 spot;
varying vec3 facing;

const float ROCK = 7.0;
// Whether steep banks are bare rock, and how dark the land is.
instance uniform float cliffs = 0.0;
instance uniform vec3 blight = vec3(1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	place = spot.xz;
	facing = NORMAL;
	cover = vec4(UV, UV2);
}

// Spreads another material over what is there. `rise` is how much its height
// changes from one pixel to the next, across and down.
void lay(float layer, float metres, float amount, float ragged, vec2 reach, inout vec3 colour, inout vec3 surface, inout vec2 rise) {
	if (amount < 0.02) {
		return;
	}
	vec2 at = place / metres;
	vec3 over = texture(surface_map, vec3(at, layer)).rgb;
	float share = smoothstep(0.38, 0.62, amount + (over.r - 0.5) * ragged - (surface.r - 0.4) * ragged);
	colour = mix(colour, texture(colour_map, vec3(at, layer)).rgb, share);
	vec2 step_x = dFdx(at) * reach.x;
	vec2 step_y = dFdy(at) * reach.y;
	vec2 bump = vec2(texture(surface_map, vec3(at + step_x, layer)).r, texture(surface_map, vec3(at + step_y, layer)).r) - over.r;
	rise = mix(rise, bump / reach / LIFT[int(layer)], share);
	surface = mix(surface, over, share);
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
	float here = dot(share, vec3(grass_surface.r, earth_surface.r, dry_surface.r));
	float far_x = stretch(dFdx(uv), 3.0);
	float far_y = stretch(dFdy(uv), 3.0);
	vec2 at_x = uv + dFdx(uv) * far_x;
	vec2 at_y = uv + dFdy(uv) * far_y;
	vec2 rise = vec2(mix(height_at(at_x, share) - here, texture(surface_map, vec3(at_x, COBBLES)).r - stones.r, paved) / far_x,
			mix(height_at(at_y, share) - here, texture(surface_map, vec3(at_y, COBBLES)).r - stones.r, paved) / far_y);
	vec2 reach = vec2(far_x, far_y);
	lay(HEATHER, 4.0, cover.w * (1.0 - earth) + broad * 0.10 * step(0.02, cover.w), 0.35, reach, colour, surface, rise);
	lay(SAND, 4.0, cover.y + broad * 0.12 * step(0.02, cover.y), 0.25, reach, colour, surface, rise);
	lay(SHINGLE, 3.0, cover.z + broad * 0.15 * step(0.02, cover.z), 0.18, reach, colour, surface, rise);
	lay(SNOW, 6.0, cover.x - broad * 0.12 * step(0.02, cover.x), 0.30, reach, colour, surface, rise);
	float snowy = smoothstep(0.38, 0.62, cover.x);
	ALBEDO = colour * (1.0 + 0.22 * broad * (1.0 - snowy * 0.8));
	ALBEDO *= 1.0 - 0.22 * snowy;
	ROUGHNESS = surface.g;
	SPECULAR = 0.2;
	AO = surface.b;
	AO_LIGHT_AFFECT = 0.4;
	float damp = 1.0 - smoothstep(tide + 0.05, tide + 0.45, spot.y + 0.15 * broad);
	ALBEDO *= 1.0 - 0.45 * damp;
	ROUGHNESS = mix(ROUGHNESS, 0.35, damp);
	// Swamp: a ragged edge of soaked ground, then mud with pools between tussocks.
	float wet = 0.0;
	for (int i = 0; i < swamp_count; i++) {
		wet = max(wet, 1.0 - distance(place, swamps[i].xy) / max(swamps[i].z, 0.001));
	}
	float pool = 0.0;
	if (wet > 0.0) {
		float broad_lumps = noise(place * 0.9 + 4.0);
		float lumps = broad_lumps * 0.55 + noise(place * 2.3) * 0.45;
		wet = smoothstep(0.0, 0.16, wet + (lumps - 0.5) * 0.30) * (1.0 - paved);
		// Cushions of moss and sedge stand out of the water, with mud round them.
		float tussock = smoothstep(0.52, 0.60, lumps + (grass_surface.r - 0.35) * 0.35);
		float shore = smoothstep(0.42, 0.52, lumps + (grass_surface.r - 0.35) * 0.35);
		pool = wet * (1.0 - shore) * smoothstep(0.45, 0.95, wet);
		vec3 mud = vec3(0.052, 0.036, 0.020) * (0.6 + 1.1 * grass_surface.r);
		vec3 moss = colour * vec3(0.42, 0.62, 0.30) + vec3(0.012, 0.022, 0.0);
		ALBEDO = mix(ALBEDO, mix(mud, moss, tussock), wet);
		// Still, peaty water with a little scum on it.
		float scum = smoothstep(0.50, 0.78, noise(place * 1.6 + 9.0) * 0.6 + noise(place * 7.0) * 0.4);
		ALBEDO = mix(ALBEDO, mix(vec3(0.020, 0.018, 0.009), vec3(0.085, 0.110, 0.025), scum), pool);
		ROUGHNESS = mix(mix(ROUGHNESS, mix(0.38, 0.8, tussock), wet), mix(0.10, 0.7, scum), pool);
		SPECULAR = mix(0.2, 0.5, max(wet * 0.5, pool));
	}
	vec3 level_normal = NORMAL;
	NORMAL = bumped(NORMAL, VERTEX, rise.x * RELIEF, rise.y * RELIEF);
	NORMAL = normalize(mix(NORMAL, level_normal, pool));
	ALBEDO *= blight;
	if (cliffs > 0.0) {
		// Rock is laid on from the side that a cliff faces, or it would be stretched.
		float steep = smoothstep(0.80, 0.62, normalize(facing).y + (grass_surface.r - 0.35) * 0.25) * cliffs;
		vec2 side = abs(facing.x) > abs(facing.z) ? spot.zy : spot.xy;
		vec2 crag = side * vec2(1.0, -1.0) / 3.1 + vec2(sin(spot.y * 0.8) * 0.06, 0.0);
		vec3 crag_surface = texture(surface_map, vec3(crag, ROCK)).rgb;
		vec3 bare = texture(colour_map, vec3(crag, ROCK)).rgb * (0.40 + 0.16 * broad);
		// Beds of stone, some darker than others.
		bare *= 0.80 + 0.30 * noise(vec2(spot.y * 2.6 + sin(place.x * 0.3 + place.y * 0.2) * 0.8, 3.0));
		ALBEDO = mix(ALBEDO, bare, steep);
		ROUGHNESS = mix(ROUGHNESS, crag_surface.g, steep);
		float crag_x = (texture(surface_map, vec3(crag + dFdx(crag) * far_x, ROCK)).r - crag_surface.r) / far_x;
		float crag_y = (texture(surface_map, vec3(crag + dFdy(crag) * far_y, ROCK)).r - crag_surface.r) / far_y;
		NORMAL = normalize(mix(NORMAL, bumped(level_normal, VERTEX, crag_x * RELIEF * 2.0, crag_y * RELIEF * 2.0), steep));
	}
}
