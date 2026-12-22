// Copies that grow from nothing where they stand (a row's routine `grow`, Routines), or come once and go (`once`), by the show's own clock: a render, a scrub and
// the live show agree. Include it after show_state.gdshaderinc; in vertex(), before the copy is handed over.

// When a row's copies grow (from, to, how long each takes, all shares of the show; how much they go from the lowest up), and the
// lowest and highest any stands (m).
uniform vec4 copy_grows = vec4(0.0);
uniform vec2 copy_rise = vec2(0.0, 1.0);
// When a row's copies come once (Routines' `once`): the share of the show it begins to rise at, how long rising and sinking each
// take and how long it stays (shares), how far below it starts (times its height); how far it drifts (times its height), and the
// mesh's height.
uniform vec4 copy_once = vec4(0.0);
uniform vec2 copy_once_goes = vec2(0.0, 1.0);
// The thing's own foot, in the space of this mesh.
uniform vec3 grows_from = vec3(0.0);

// `v` of a copy at [model] as far as it has grown by now, its own number `own`.
vec3 grown(vec3 v, mat4 model, float own) {
	if (copy_once.y > 0.0) {
		float t = texelFetch(show_state, ivec2(2, 0), 0).w;
		float sinks = copy_once.x + copy_once.y + copy_once.z;
		float up = smoothstep(copy_once.x, copy_once.x + copy_once.y, t) * (1.0 - smoothstep(sinks, sinks + copy_once.y, t));
		if (up <= 0.0) {
			return grows_from;
		}
		float gone = clamp((t - copy_once.x) / (2.0 * copy_once.y + copy_once.z), 0.0, 1.0);
		v += vec3((gone - 0.5) * copy_once_goes.x, -(1.0 - up) * copy_once.w, 0.0) * copy_once_goes.y;
	}
	if (copy_grows.y <= 0.0) {
		return v;
	}
	float at = (model * vec4(grows_from, 1.0)).y;
	float turn = mix(lpick(5, own), clamp((at - copy_rise.x) / max(copy_rise.y - copy_rise.x, 1e-3), 0.0, 1.0), copy_grows.w);
	float gone = texelFetch(show_state, ivec2(2, 0), 0).w - mix(copy_grows.x, copy_grows.y, turn);
	return grows_from + (v - grows_from) * smoothstep(0.0, max(copy_grows.z, 1e-4), gone);
}
