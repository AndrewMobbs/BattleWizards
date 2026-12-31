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
const float DRY_SAND = 26.0;

// Swamps: the two ends of each, seen from above, and how far it reaches from the
// line between them. A round one has both ends in the middle.
uniform vec4 swamps[24];
uniform float swamp_radii[24];
uniform int swamp_count = 0;

// The height of the sea. Ground just above it is wet.
uniform float tide = -1000.0;

varying vec2 place;
varying vec4 cover;
varying vec3 spot;
varying vec3 facing;

const float ROCK = 7.0;
// The highest that cobbles are in their picture, from 0 to 1.
const float HIGHEST_COBBLE = 0.76;
// Whether steep banks are bare rock, and how dark the land is.
instance uniform float cliffs = 0.0;
instance uniform vec3 blight = vec3(1.0);

#include "speck.gdshaderinc"

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(speck(i), speck(i + vec2(1, 0)), f.x), mix(speck(i + vec2(0, 1)), speck(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	place = spot.xz;
	facing = NORMAL;
	cover = vec4(UV, UV2);
}

// Spreads another material over what is there. `rise` is how much its height
// changes from one pixel to the next, across and down, which are how far `uv` in
// fragment() goes from one to the next. What stands highest shows, `ragged` says how
// much so, and `soft` how gradually one gives way to the other.
void lay(float layer, float metres, float amount, float ragged, float soft, vec2 reach, vec2 across, vec2 down, inout vec3 colour, inout vec3 surface, inout vec2 rise) {
	vec2 at = place / metres;
	vec2 at_x = at + across * METRES / metres * reach.x;
	vec2 at_y = at + down * METRES / metres * reach.y;
	if (amount < 0.02) {
		return;
	}
	vec3 over = texture(surface_map, vec3(at, layer)).rgb;
	float painted = over.r;
	// The real height, or shallow ripples would stand up through stones.
	over.r /= LIFT[int(layer)];
	float share = smoothstep(0.5 - soft, 0.5 + soft, amount + (over.r - 0.5) * ragged - (surface.r - 0.4) * ragged);
	if (share <= 0.0) {
		return;
	}
	colour = mix(colour, texture(colour_map, vec3(at, layer)).rgb, share);
	vec2 bump = vec2(texture(surface_map, vec3(at_x, layer)).r,
			texture(surface_map, vec3(at_y, layer)).r) - painted;
	rise = mix(rise, bump / reach / LIFT[int(layer)], share);
	surface = mix(surface, over, share);
}

// Adds a share of one material to the ground. Most ground is made of only one or
// two, so the pictures of the others needn't be looked up. `at_x` and `at_y` are
// a step across and down from `uv`, for the slope. All three have to be worked
// out before the choice, so that the graphics card can tell how sharp to be.
void add(float layer, float share, vec2 uv, vec2 at_x, vec2 at_y, inout vec3 colour, inout vec3 surface, inout vec2 beside) {
	if (share > 0.0) {
		surface += share * texture(surface_map, vec3(uv, layer)).rgb;
		colour += share * texture(colour_map, vec3(uv, layer)).rgb;
		beside += share * vec2(texture(surface_map, vec3(at_x, layer)).r, texture(surface_map, vec3(at_y, layer)).r);
	}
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
	vec2 across = dFdx(uv);
	vec2 down = dFdy(uv);
	float far_x = stretch(across, 3.0);
	float far_y = stretch(down, 3.0);
	vec2 at_x = uv + across * far_x;
	vec2 at_y = uv + down * far_y;
	vec3 colour = vec3(0.0);
	vec3 surface = vec3(0.0);
	// The height one step across and one step down.
	vec2 beside = vec2(0.0);
	float unpaved = 1.0;
	add(GRASS, share.x, uv, at_x, at_y, colour, surface, beside);
	add(EARTH, share.y, uv, at_x, at_y, colour, surface, beside);
	add(DRY, share.z, uv, at_x, at_y, colour, surface, beside);
	// Dirt lies between the stones, and covers them towards the edge. Even the
	// highest stone wouldn't show through where the first of these is too low.
	float laid = COLOR.b - broad * 0.12;
	if (laid + (HIGHEST_COBBLE - 0.35) * 0.5 > 0.35) {
		vec3 stones = texture(surface_map, vec3(uv, COBBLES)).rgb;
		float paved = smoothstep(0.35, 0.60, laid + (stones.r - 0.35) * 0.5);
		if (paved > 0.0) {
			colour = mix(colour, texture(colour_map, vec3(uv, COBBLES)).rgb, paved);
			surface = mix(surface, stones, paved);
			beside = mix(beside, vec2(texture(surface_map, vec3(at_x, COBBLES)).r, texture(surface_map, vec3(at_y, COBBLES)).r), paved);
		}
		unpaved = 1.0 - paved;
	}
	vec2 rise = (beside - surface.r) / vec2(far_x, far_y);
	vec2 reach = vec2(far_x, far_y);
	lay(HEATHER, 4.0, cover.w * (1.0 - earth) + broad * 0.10 * step(0.02, cover.w), 0.35, 0.12, reach, across, down, colour, surface, rise);
	// The tide leaves ripples. Above its reach the sand is loose, without a pattern.
	float sandy = cover.y + (0.08 + broad * 0.12) * step(0.02, cover.y);
	// Even below that, it leaves some of the sand smooth.
	float smooth_patches = smoothstep(0.55, 0.80, noise(place * vec2(0.55, 0.28)));
	float loose = max(smoothstep(0.18, 0.50, spot.y - tide + broad * 0.14), smooth_patches * 0.85);
	lay(SAND, 4.0, sandy * step(loose, 0.99), 0.25, 0.12, reach, across, down, colour, surface, rise);
	lay(DRY_SAND, 4.6, sandy * loose, 0.25, 0.12, reach, across, down, colour, surface, rise);
	// Each stone is either clear of the sand or under it.
	lay(SHINGLE, 3.0, cover.z + broad * 0.15 * step(0.02, cover.z), 0.55, 0.05, reach, across, down, colour, surface, rise);
	lay(SNOW, 6.0, cover.x - broad * 0.12 * step(0.02, cover.x), 0.30, 0.12, reach, across, down, colour, surface, rise);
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
		vec2 from = place - swamps[i].xy;
		vec2 stretch_of = swamps[i].zw - swamps[i].xy;
		float part = clamp(dot(from, stretch_of) / max(dot(stretch_of, stretch_of), 0.0001), 0.0, 1.0);
		wet = max(wet, 1.0 - length(from - stretch_of * part) / max(swamp_radii[i], 0.001));
	}
	float pool = 0.0;
	if (wet > 0.0) {
		float broad_lumps = noise(place * 0.9 + 4.0);
		float lumps = broad_lumps * 0.55 + noise(place * 2.3) * 0.45;
		wet = smoothstep(0.0, 0.16, wet + (lumps - 0.5) * 0.30) * unpaved;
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
		vec2 crag_x = crag + dFdx(crag) * far_x;
		vec2 crag_y = crag + dFdy(crag) * far_y;
		vec2 crag_rise = vec2(0.0);
		if (steep > 0.0) {
			vec3 crag_surface = texture(surface_map, vec3(crag, ROCK)).rgb;
			vec3 bare = texture(colour_map, vec3(crag, ROCK)).rgb * (0.40 + 0.16 * broad);
			// Beds of stone, some darker than others.
			bare *= 0.80 + 0.30 * noise(vec2(spot.y * 2.6 + sin(place.x * 0.3 + place.y * 0.2) * 0.8, 3.0));
			ALBEDO = mix(ALBEDO, bare, steep);
			ROUGHNESS = mix(ROUGHNESS, crag_surface.g, steep);
			crag_rise = vec2(texture(surface_map, vec3(crag_x, ROCK)).r,
					texture(surface_map, vec3(crag_y, ROCK)).r) - crag_surface.r;
			crag_rise *= RELIEF * 2.0 / vec2(far_x, far_y);
		}
		NORMAL = normalize(mix(NORMAL, bumped(level_normal, VERTEX, crag_rise.x, crag_rise.y), steep));
	}
}
