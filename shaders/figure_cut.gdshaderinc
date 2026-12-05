// A 3D figure's cuts, as a woodblock's (src/world/figure_build.gd): noise and streaks on where each vertex is at rest (CUSTOM0,
// meters), so they ride the body as it moves and never swim over it. Shared by the color pass and its ink.
float cut_hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.71, 0.113, 0.419));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float cut_noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(cut_hash(i), cut_hash(i + vec3(1, 0, 0)), f.x),
			mix(cut_hash(i + vec3(0, 1, 0)), cut_hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(cut_hash(i + vec3(0, 0, 1)), cut_hash(i + vec3(1, 0, 1)), f.x),
			mix(cut_hash(i + vec3(0, 1, 1)), cut_hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

// How much of a gouge is at [param p]: streaks [param every] meters apart along [param dir], wandering and broken.
float cut_streak(vec3 p, vec3 dir, float every) {
	float g = dot(p, dir) / every * 6.2831853 + cut_noise(p * 35.0) * 5.0;
	float s = smoothstep(0.72, 0.93, sin(g) * 0.5 + 0.5);
	return s * smoothstep(0.38, 0.62, cut_noise(p * vec3(60.0, 14.0, 60.0)));
}
