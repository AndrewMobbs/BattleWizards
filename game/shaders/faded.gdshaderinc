// Someone who was seen earlier in the turn but is out of sight now is drawn grey
// and half see-through. Leaving out pixels in a fine pattern does that without
// blending, so the far side of a sleeve never shows through the near one, and no
// new shader has to be prepared in the middle of a move.

// From 0, in plain sight, to 1.
instance uniform float faded = 0.0;
// The share of pixels that is left out at most.
const float SEE_THROUGH = 0.36;

bool is_left_out(vec2 pixel) {
	float pattern = fract(52.9829189 * fract(dot(floor(pixel), vec2(0.06711056, 0.00583715))));
	return pattern < faded * SEE_THROUGH;
}

vec3 greyed(vec3 colour) {
	float light = dot(colour, vec3(0.2126, 0.7152, 0.0722));
	return mix(colour, vec3(light * 1.2) + vec3(0.13, 0.145, 0.16), faded * 0.92);
}
