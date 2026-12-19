// What is left of somebody: light at its edges, hardly there where it is looked straight through, thinning to nothing toward its feet, and
// gone altogether for a while now and then.

// How much of it there is: `facing` how squarely its face is looked at (0-1), `up` how far up it this is (0-1), `one` its own number, `t`
// the show's clock, `ghost` how much of a ghost it is.
float ghost_there(float facing, float up, float one, float t, float ghost) {
	float edge = pow(1.0 - clamp(facing, 0.0, 1.0), 1.4);
	float feet = smoothstep(0.02, 0.42, up);
	float about = smoothstep(-0.75, -0.25, sin(t * 0.21 + one * 91.0) + 0.35 * sin(t * 0.53 + one * 37.0));
	float waver = 0.9 + 0.1 * sin(t * 2.3 + up * 9.0 + one * 50.0);
	return mix(1.0, (0.16 + 0.8 * edge) * feet * about * waver, ghost);
}

// What it is lit by: itself, its own colors nearly gone out of it.
vec3 ghost_light(vec3 c, vec3 tint, float facing, float ghost) {
	float gray = dot(c, vec3(0.3, 0.6, 0.1));
	return tint * (0.35 + 1.4 * sqrt(gray)) * (0.5 + 0.9 * pow(1.0 - clamp(facing, 0.0, 1.0), 2.0)) * ghost;
}
