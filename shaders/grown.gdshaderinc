// Copies that grow from nothing where they stand (a row's routine `grow`, Routines), come once and go (`once`), or lean with a swell
// (`surge`), by the show's own clock: a render, a scrub and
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
// When a swell moves a row's copies (`surge`): how far (times its height), how fast it comes and goes (radians a second), how close
// its waves are (radians a meter), and how much each swells and draws in; and how tall the thing was made (m).
uniform vec4 copy_surge = vec4(0.0);
uniform float copy_surge_tall = 1.0;
// The thing's own foot, in the space of this mesh.
uniform vec3 grows_from = vec3(0.0);

// `v` of a copy at [model] moved by the swell: its foot still, its top the most, the wave going over the ground.
vec3 surged(vec3 v, mat4 model, float own) {
	if (copy_surge.x <= 0.0 && copy_surge.w <= 0.0) {
		return v;
	}
	vec3 foot = (model * vec4(grows_from, 1.0)).xyz;
	vec3 off = (model * vec4(v, 1.0)).xyz - foot;
	float tall = copy_surge_tall * length(model[1].xyz);
	float up = clamp(off.y / max(tall, 1e-6), 0.0, 1.3);
	float t = texelFetch(show_state, ivec2(0, 0), 0).x * copy_surge.y;
	float at = dot(foot.xz, vec2(0.86, 0.51)) * copy_surge.z;
	float across = dot(foot.xz, vec2(-0.51, 0.86)) * copy_surge.z * 0.7;
	// (the top a little after the foot, as a whip is)
	float ph = at - t - up * 0.9 + own * 1.1;
	float lean = sin(ph) + 0.3 * sin(ph * 2.3 + across + own * 6.28);
	float aside = 0.5 * sin(across - t * 0.71 + own * 6.28 - up * 0.7);
	float far = copy_surge.x * tall * pow(up, 1.5);
	vec3 to = off;
	to.xz *= 1.0 + copy_surge.w * sin(at - t * 1.3 + up * 4.0 + own * 6.28);
	to.xz += (vec2(0.86, 0.51) * lean + vec2(-0.51, 0.86) * aside) * far;
	to.y -= far * far * (lean * lean + aside * aside) / max(2.0 * tall, 1e-6);
	return v + inverse(mat3(model)) * (to - off);
}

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
