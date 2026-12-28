// How a wall or roof that is cut away to look inside is still hinted at: thin
// slanting strokes in its own colours, like the hatching in an engraving. They
// are laid on the screen and not on the wall, so that several walls behind each
// other are no denser than one.

// The strokes' distance apart, for a picture 1080 dots high.
const float STROKE_GAP = 10.0;
const float STROKE_SHARE = 0.13;

// The feet of those who have to be seen inside. Nothing is drawn over them.
uniform vec3 seen[32];
uniform int seen_count = 0;
const vec3 LINE_COLOUR = vec3(0.78, 0.55, 0.25);
// Where a wall is cut through, which is as pale as fresh wood or stone.
const vec3 SECTION_COLOUR = LINE_COLOUR * 0.6;
const float CLEAR = 1.0;

bool is_over_someone(vec3 world, vec3 eye) {
	for (int i = 0; i < seen_count; i++) {
		// From the feet to the name above the head.
		vec3 body = seen[i] + vec3(0.0, 1.3, 0.0);
		vec3 way = normalize(eye - body);
		float along = dot(world - body, way);
		if (along > 0.0 && distance(world, body + way * along) < CLEAR) {
			return true;
		}
	}
	return false;
}

bool is_between_strokes(vec2 dot_at, float picture_height) {
	float gap = max(4.0, STROKE_GAP * picture_height / 1080.0);
	return fract((dot_at.x + dot_at.y) / (gap * 1.4142)) > STROKE_SHARE;
}

// Whether nothing at all is drawn at a point of what is cut away.
bool is_left_open(vec3 world, vec3 eye, vec2 dot_at, float picture_height) {
	return is_between_strokes(dot_at, picture_height) || is_over_someone(world, eye);
}
