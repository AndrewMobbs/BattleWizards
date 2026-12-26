// Cracks in stone that has been struck. They are worked out in the space of the
// world, so they run on from one piece of a wall to the next.

// Splits space into shards around scattered points. Gives how far it is to the
// edge of this shard, a number that belongs to that edge, and one for the shard.
vec3 shards(vec3 at) {
	ivec3 cell = ivec3(floor(at));
	vec4 near = vec4(0.0, 0.0, 0.0, 9.0);
	vec4 next = near;
	vec2 ids = vec2(0.0);
	for (int i = 0; i < 27; i++) {
		ivec3 here = cell + ivec3(i % 3, (i / 3) % 3, i / 9) - 1;
		vec2 key = vec2(ivec2(here.x + here.y * 157, here.z + here.y * 311));
		float id = speck(key);
		vec3 point = vec3(here) + vec3(id, speck(key + vec2(5077.0, 0.0)), speck(key + vec2(0.0, 7919.0)));
		float far = distance(point, at);
		if (far < near.w) {
			next = near;
			near = vec4(point, far);
			ids = vec2(id, ids.x);
		} else if (far < next.w) {
			next = vec4(point, far);
			ids.y = id;
		}
	}
	float edge = (next.w * next.w - near.w * near.w) / max(2.0 * distance(near.xyz, next.xyz), 0.001);
	return vec3(edge, fract((ids.x + ids.y) * 57.0), ids.x);
}

// How open a crack is here, how much of the face has been knocked off, both
// from 0 to 1, and how far the surface is set back in metres. `blow` is where
// the stone was struck, and how near it is to breaking.
vec3 cracks(vec3 at, vec4 blow) {
	float reach = 1.2 + 2.2 * blow.w;
	float from = distance(at, blow.xyz);
	if (from > reach) {
		return vec3(0.0);
	}
	float force = blow.w * (1.0 - smoothstep(0.2 * reach, reach, from));
	float wander = sin(at.y * 9.0 + 3.0 * sin(at.x * 5.0)) * sin(at.x * 7.0 + 2.0 * sin(at.z * 6.0) + at.z * 8.0);
	vec3 bent = at + 0.07 * sin(at.yzx * 5.0) + 0.01 * sin(at.zxy * 19.0);
	vec3 large = shards(bent * 1.25);
	vec3 small = shards(bent * 5.0 + 17.0);

	// The long cracks. Not every edge has given way, and they narrow and widen.
	float wide = 0.027 * force * (0.7 + 0.5 * wander) * step(large.y, 0.35 + 0.75 * force);
	float open = 1.0 - smoothstep(wide * 0.3, wide + 0.0005, large.x / 1.25);
	open *= smoothstep(0.0, 0.004, wide);
	// Finer ones between them, close to the blow.
	float fine = 0.009 * smoothstep(0.25, 0.7, force) * step(small.y, force * 0.8);
	open = max(open, 0.8 * (1.0 - smoothstep(fine * 0.3, fine + 0.0005, small.x / 5.0)) * smoothstep(0.0, 0.003, fine));

	// Where it was hit, the face is crushed, and flakes have come off around that.
	float hollow = 0.22 + 0.55 * blow.w + 0.14 * wander + 0.16 * (small.z - 0.5);
	float crushed = 1.0 - smoothstep(hollow - 0.03, hollow, from);
	float flaked = step(small.z, (force - 0.2) * 0.5);
	float lost = max(crushed, flaked);
	float sunk = 0.05 * open + 0.03 * flaked + crushed * (0.05 + 0.10 * small.z + 0.05 * (1.0 - from / hollow));
	return vec3(open * (1.0 - 0.5 * crushed), lost, sunk);
}
