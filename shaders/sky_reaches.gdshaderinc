// The moment's picture (show_state.gdshaderinc has its rows) and how much of the sky's light it lets down to a height: all a
// shader needs that asks nothing else of it.
uniform sampler2D show_state : filter_nearest, repeat_disable, hint_default_black;

// What is left of the sky's light at height `y` (m): all of it above where it begins to fail, none in the deep.
float sky_reaches(float y) {
	if (textureSize(show_state, 0).x < 9) {
		return 1.0;
	}
	vec4 d = texelFetch(show_state, ivec2(8, 0), 0);
	return 1.0 - d.z * smoothstep(d.x, min(d.y, d.x - 1e-4), y);
}
