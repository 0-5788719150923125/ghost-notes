// How what a cloud sheds spreads as it comes down ([CumulusBand], cloud_fall.gdshader and cloud_flakes.gdshader): as wide as its cloud
// at the top, `fan` meters wider each way at the ground, the ground itself curving up by `bend` (1/m) along a band, and nothing past
// the band's own walls (`walls`, how far off they are to the left and the right, m). Rain has no fan.
instance uniform float fan = 0.0;
instance uniform float bend = 0.0;
instance uniform vec2 walls = vec2(-1000.0, 1000.0);

// Half as wide and half as long as it is at height `h` (0 the ground, 1 the top), in a box `size` (m).
vec2 half_at(float h, vec3 size) {
	float k = 1.0 - clamp(h, 0.0, 1.0);
	return max(size.xz * 0.5 - fan * (1.0 - k * sqrt(k)), vec2(0.01));
}

// How much of it is left `x` meters aside of its middle: none past a wall.
float within_walls(float x) {
	return smoothstep(walls.x, walls.x + 0.25, x) * (1.0 - smoothstep(walls.y - 0.25, walls.y, x));
}
