// Worked out in whole numbers. The usual trick with a sine comes out differently
// on each side of a cell on some graphics cards, and fills water with squares.
float speck(vec2 at) {
	uvec2 n = uvec2(ivec2(at)) * uvec2(1597334677u, 3812015801u);
	uint mixed = (n.x ^ n.y) * 1597334677u;
	mixed ^= mixed >> 15u;
	mixed *= 2246822519u;
	mixed ^= mixed >> 13u;
	return float(mixed >> 8u) / 16777215.0;
}
