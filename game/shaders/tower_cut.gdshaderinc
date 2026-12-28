// What isn't drawn of an open tower. WatchTower.is_cut works out the same thing,
// so that clicks go through whatever can't be seen.

uniform bool opened = false;
// From the world to the tower, which stands on its middle.
uniform mat4 inward;
uniform vec3 eye;
// The inside of the wall, the floor at the top, and how many lengths of wall
// go round.
uniform float room = 1.75;
// It is solid below this height, and stays whole.
uniform float foot = 0.0;
uniform float top = 6.0;
uniform float sides = 16.0;
// How far round the floor at the top reaches across the room.
uniform float landing = 1.5708;
// The feet of whoever has to be seen. All three are in the tower's own space.
uniform vec3 people[12];
uniform int crowd = 0;
// Whether to show the whole of the floor at the top, for someone up there.
uniform bool all_of_top = false;
// The inside of the battlements.
uniform float rim = 2.8;

bool is_cut(vec3 world) {
	if (!opened) {
		return false;
	}
	vec3 p = (inward * vec4(world, 1.0)).xyz;
	if (p.y < foot - 0.01) {
		return false;
	}
	float out_from_middle = length(p.xz);
	float angle = atan(p.x, p.z);
	bool on_landing = p.y > top - 0.225 && angle > 0.0 && angle < landing;
	if (out_from_middle > room - 0.03 || on_landing) {
		// Whole lengths of the wall go at once, which leaves clean ends.
		float turn = TAU / sides;
		float middle = (floor(angle / turn) + 0.5) * turn;
		vec2 way = vec2(sin(middle), cos(middle));
		if (dot(way, normalize(eye.xz)) > -0.15) {
			// The floor behind the battlements stays under anyone standing on it.
			bool stays = all_of_top;
			for (int i = 0; i < crowd; i++) {
				stays = stays || (people[i].y > top - 0.6 && dot(way, normalize(people[i].xz)) > 0.9);
			}
			if (!stays || p.y < top - 0.225 || out_from_middle > rim) {
				return true;
			}
		}
	}
	for (int i = 0; i < crowd; i++) {
		vec3 body = people[i] + vec3(0.0, 0.9, 0.0);
		vec3 way = eye - body;
		float far = length(way);
		way /= far;
		float along = dot(p - body, way);
		if (along > 0.5 && p.y > people[i].y + 0.3 && distance(p, body + way * along) < 0.75) {
			return true;
		}
	}
	return false;
}
