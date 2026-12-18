// What a whole scene of copies is told of the moment, once a frame for all of it ([ShowState]): a picture three pixels wide that
// every material of the scene reads - the show's clock, and the clouds whose shadows drift over the land. One picture written a
// frame, however many materials there are. Black (none handed): no clock, no clouds. Include it after whole_hash.gdshaderinc.
//   0: the clock (s), how dark a cloud's shadow is, how much of the sky they cover, how soft their edges are
//   1: how far they have drifted (x, z, in shadows), how far the sun's slant carries one aside for each meter of height (x, z)
//   2: how far across one is (m), which clouds (a whole number), how high the land's water lies (m), how much of the show is gone
uniform sampler2D show_state : filter_nearest, repeat_disable, hint_default_black;

float show_clock() {
	return texelFetch(show_state, ivec2(0, 0), 0).x;
}

// How much of the sun a cloud keeps off the place `w` (meters), 0 to 1 of its darkness.
float cloud_over(vec3 w) {
	vec4 a = texelFetch(show_state, ivec2(0, 0), 0);
	if (a.y <= 0.0) {
		return 0.0;
	}
	vec4 b = texelFetch(show_state, ivec2(1, 0), 0);
	vec4 c = texelFetch(show_state, ivec2(2, 0), 0);
	vec2 p = (w.xz - b.zw * w.y) / max(c.x, 0.01) + b.xy;
	uint salt = uint(c.y);
	float s = 0.0;
	float k = 0.5;
	for (int i = 0; i < 4; i++) {
		s += k * lnoise(p, salt + uint(i) * 1013u);
		p = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6)) * p + vec2(5.3, 1.7);
		k *= 0.5;
	}
	float from = mix(0.78, 0.3, a.z);
	return smoothstep(from, from + mix(0.07, 0.3, a.w), s / 0.94) * a.y;
}

// How far a copy's lights are on by now, 0 to 1, its own number `own`: each comes on at a moment of its own between the two shares of
// the show `wakes` (lights that are on throughout: both 0), catching before it holds.
float woken(vec2 wakes, float own) {
	if (wakes.y <= 0.0) {
		return 1.0;
	}
	float gone = texelFetch(show_state, ivec2(2, 0), 0).w - mix(wakes.x, wakes.y, lpick(3, own));
	float on = smoothstep(0.0, 0.008, gone);
	return on * mix(step(0.35, fract(gone * 620.0)), 1.0, smoothstep(0.002, 0.005, gone));
}

// A color in what light the clouds leave it: the sky still lights the shade, cooler than the sun does.
vec3 clouded(vec3 c, vec3 w) {
	return c * mix(vec3(1.0), vec3(0.3, 0.35, 0.46), cloud_over(w));
}
