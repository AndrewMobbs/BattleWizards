// Buildings and stones. Define OPENS for a tower that can be looked into, and
// include cut_away.gdshaderinc and tower_cut.gdshaderinc before this. Define CUT_AWAY for a wall or roof
// that is cut away, and include cut_away.gdshaderinc. UV2.x is the layer, and the vertex colour a tint.
#include "scenery.gdshaderinc"

// Each building's own limewash, timber and roof.
instance uniform vec3 wash : source_color = vec3(1.0);
// How much of the limewash has fallen from the daub, from 0 to 1.
instance uniform float worn = 0.0;
instance uniform vec3 timber : source_color = vec3(1.0);
instance uniform vec3 roofing = vec3(1.0);
// Which quarry the stone came from. Can be above 1.
instance uniform vec3 stonework = vec3(1.0);
// Where it was last struck, and how near it is to breaking, from 0 to 1.
instance uniform vec4 struck = vec4(0.0);
instance uniform vec4 struck_too = vec4(0.0);
// How black fire has left it, and whether it is still alight, from 0 to 1.
instance uniform vec2 burnt = vec2(0.0);

// How much snow has settled on whatever faces the sky.
uniform float snowfall = 0.0;

varying flat float layer;
varying vec3 place;
varying float skyward;

#include "speck.gdshaderinc"
#include "cracks.gdshaderinc"

const float PLASTER = 0.0;
const float OAK = 1.0;
const float RUBBLE = 2.0;
const float TILES = 4.0;
const float ASHLAR = 14.0;
const float CANVAS = 15.0;
const float BOARDS = 3.0;
const float FLAGS = 10.0;
const float EARTH = 6.0;
const float WEATHERED = 24.0;
const float OLD_THATCH = 25.0;

#ifdef OPENS
varying vec3 outwards;
#endif
#ifdef CUT_AWAY
// It stands whole below this height in the world.
instance uniform float cut_at = -1000.0;
#endif

void vertex() {
	layer = UV2.x;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	skyward = normalize(MODEL_NORMAL_MATRIX * NORMAL).y;
#ifdef OPENS
	outwards = normalize(MODEL_NORMAL_MATRIX * NORMAL);
#endif
}

void fragment() {
#ifdef OPENS
	// A little way in from the surface, so that it is clear which length it is on.
	if (is_cut(place - outwards * 0.01) && (IN_SHADOW_PASS || is_left_open(place, CAMERA_POSITION_WORLD, FRAGCOORD.xy, VIEWPORT_SIZE.y))) {
		discard;
	}
#endif
#ifdef CUT_AWAY
	// The shadow is that of the whole wall, so that the light doesn't change.
	if (!IN_SHADOW_PASS && place.y > cut_at && is_left_open(place, CAMERA_POSITION_WORLD, FRAGCOORD.xy, VIEWPORT_SIZE.y)) {
		discard;
	}
#endif
	vec3 at = vec3(UV, layer);
	vec3 surface = texture(surface_map, at).rgb;
	ALBEDO = texture(colour_map, at).rgb * COLOR.rgb;
	ALBEDO *= layer == PLASTER ? wash : layer == OAK || layer == WEATHERED ? timber : layer == TILES ? roofing : layer == RUBBLE || layer == ASHLAR ? stonework : vec3(1.0);
	// Weather, in patches broader than one repeat of the material. On a roof it is moss.
	vec2 broad = vec2(place.x + place.z * 0.6, place.y * 0.8 + place.z * 0.7);
	float weather = (texture(surface_map, vec3(broad / 17.0, PLASTER)).r + texture(surface_map, vec3(broad.yx / 7.3, PLASTER)).r) / LIFT[0];
	weather = clamp((weather - 0.32) * 3.0, -1.0, 1.0);
	ALBEDO *= 1.0 + 0.16 * weather;
	if (layer == PLASTER && worn > 0.0) {
		// It comes away in sheets, with a sharp edge, where the damp gets behind it.
		float loose = texture(surface_map, vec3(broad / 6.1 + 0.37, PLASTER)).r + texture(surface_map, vec3(broad.yx / 2.3, PLASTER)).r * 0.45;
		loose = (loose / LIFT[0] - 0.235) * 6.0 + worn * 0.9 - 1.0;
		float bare = smoothstep(0.0, 0.05, loose);
		vec3 daub = vec3(0.40, 0.215, 0.075) * (0.75 + 0.5 * surface.b * surface.r);
		ALBEDO = mix(ALBEDO * mix(1.0, 0.82, smoothstep(-0.22, 0.0, loose)), daub, bare * 0.92);
	}
	if (layer == TILES) {
		float moss = smoothstep(0.1, 0.9, weather + (0.5 - surface.r) * 0.8);
		ALBEDO = mix(ALBEDO, vec3(0.085, 0.092, 0.04) * (0.6 + surface.b), moss * 0.5);
	}
	if (layer == OLD_THATCH) {
		// Bleached where it dries in the wind, and mossy where it stays damp.
		ALBEDO *= mix(vec3(1.0), vec3(1.16, 1.18, 1.22), smoothstep(0.0, 0.9, -weather));
		ALBEDO = mix(ALBEDO, vec3(0.075, 0.085, 0.032) * (0.6 + surface.b), smoothstep(0.25, 1.0, weather + (0.5 - surface.r) * 0.6) * 0.55);
	}
	ROUGHNESS = surface.g;
	// Floors are indoors, where no snow falls.
	if (snowfall > 0.0 && layer != BOARDS && layer != FLAGS && layer != EARTH) {
		float settled = smoothstep(0.45, 0.68, skyward + weather * 0.22 + (surface.r - 0.5) * 0.25) * snowfall;
		ALBEDO = mix(ALBEDO, vec3(0.60, 0.65, 0.72), settled);
		ROUGHNESS = mix(ROUGHNESS, 0.75, settled);
	}
	SPECULAR = 0.3;
	if (burnt.x > 0.0) {
		// Soot in patches at first, and then charcoal all over, cracked into scales.
		float patches = (texture(surface_map, vec3(broad / 5.0, PLASTER)).r + texture(surface_map, vec3(broad.yx / 1.9, PLASTER)).r) / LIFT[0];
		patches = clamp((patches - 0.32) * 3.0, -1.0, 1.0);
		float black = smoothstep(-0.25, 0.35, burnt.x * 1.5 - 0.55 + patches * 0.45);
		ALBEDO = mix(ALBEDO, vec3(0.018, 0.015, 0.013) * (0.5 + surface.r), black * 0.94);
		ROUGHNESS = mix(ROUGHNESS, 0.95, black);
		// Embers in the cracks.
		float ember = burnt.y * black * smoothstep(0.42, 0.15, surface.r) * smoothstep(-0.1, 0.8, patches) * (0.6 + 0.4 * sin(TIME * 2.3 + place.x * 3.0 + place.y * 5.0));
		EMISSION = vec3(1.6, 0.24, 0.02) * ember;
	}
	AO = surface.b;
	AO_LIGHT_AFFECT = 0.3;
	vec2 step_x = dFdx(UV);
	vec2 step_y = dFdy(UV);
	float lift = LIFT[int(layer + 0.5)];
	// The smoother the material, the wider the step.
	float texels = 2.0 + 2.0 * lift;
	float far_x = stretch(step_x, texels);
	float far_y = stretch(step_y, texels);
	float rise_x = (texture(surface_map, vec3(UV + step_x * far_x, layer)).r - surface.r) / far_x;
	float rise_y = (texture(surface_map, vec3(UV + step_y * far_y, layer)).r - surface.r) / far_y;
	rise_x *= RELIEF / lift;
	rise_y *= RELIEF / lift;
	if (struck.w > 0.0 && layer != PLASTER && layer != OAK && layer != BOARDS && layer != CANVAS) {
		vec3 broken = cracks(place, struck);
		if (struck_too.w > 0.0) {
			broken = max(broken, cracks(place, struck_too));
		}
		// Freshly broken stone is paler than its weathered face.
		ALBEDO = mix(ALBEDO, ALBEDO * 1.25 + 0.05, broken.y);
		ALBEDO *= mix(1.0, 0.1, broken.x) * mix(1.0, 0.62, smoothstep(0.05, 0.13, broken.z));
		AO *= 1.0 - 0.8 * broken.x;
		rise_x -= dFdx(broken.z);
		rise_y -= dFdy(broken.z);
	}
	NORMAL = bumped(NORMAL, VERTEX, rise_x, rise_y);
	// The edge of a face that is seen edge on can come out as no number at all, and
	// one such pixel blooms into a great white ball.
	if (any(isnan(NORMAL)) || any(isnan(ALBEDO))) {
		ALBEDO = vec3(0.05);
		NORMAL = vec3(0.0, 0.0, 1.0);
		ROUGHNESS = 1.0;
		AO = 1.0;
	}
#ifdef OPENS
	// The inside of a wall or step that has been cut through.
	if (!FRONT_FACING) {
		ALBEDO = vec3(0.045, 0.038, 0.032);
		NORMAL = normalize(VIEW);
		ROUGHNESS = 1.0;
	}
#endif
#ifdef CUT_AWAY
	// Within the stump of a wall, below the flat top that Piece gives it.
	if (!FRONT_FACING && place.y < cut_at) {
		ALBEDO = vec3(0.0);
		EMISSION = SECTION_COLOUR;
		SPECULAR = 0.0;
	}
#endif
}
