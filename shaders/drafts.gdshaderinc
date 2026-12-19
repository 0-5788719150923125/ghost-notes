// Drafts crossing a place, for what hangs in its air (cloud_flakes.gdshader, cloud_fall.gdshader): long swells, middling ones and here
// and there a short flurry, each a wave travelling downwind at a pace of its own, bent by the others - so one stretch drifts while the
// next is calm, two meet and cross, and none begins or ends everywhere at once. What is told is how far the air has shifted a thing,
// never a speed: it eases out of one draft into the next.

// How far the air at `w` (m, the world's) has shifted what hangs in it by `t` (s), `down` the way the wind goes (a unit): along it,
// across it and up, each about -1 to 1.
vec3 draft_at(vec3 w, vec3 down, float t) {
	float s = dot(w, down);
	float bent = sin(dot(w, vec3(0.9, 0.6, -1.1)) + t * 0.05) + 0.6 * sin(dot(w, vec3(-1.7, 0.8, 0.7)) - t * 0.083 + 1.9);
	float turned = sin(dot(w, vec3(1.3, -1.5, 1.8)) + t * 0.071 + 0.8 * bent);
	// (where it blows at all just now, and where a flurry does)
	float blows = smoothstep(-0.7, 0.9, sin(dot(w, vec3(1.1, -0.5, 0.8)) - t * 0.061 + bent) + 0.4 * turned);
	float flurry = smoothstep(0.45, 1.2, sin(dot(w, vec3(-0.8, 1.2, 1.5)) - t * 0.13 + 1.3 * turned) + 0.35 * bent);
	float swell = sin(s * 1.1 - t * 0.16 + 1.5 * bent);
	float middling = sin(s * 2.2 - t * 0.29 + 1.8 * turned + 1.0);
	float quick = sin(s * 4.2 - t * 0.6 + 2.0 * bent + turned);
	float along = blows * (0.72 * swell + 0.28 * middling) + 0.13 * flurry * quick;
	// eddies between two streams: to one side and then the other
	float across = mix(0.35, 1.0, blows) * (0.6 * sin(s * 1.7 - t * 0.27 + 2.0 * turned) + 0.3 * cos(s * 3.3 - t * 0.36 + 1.6 * bent));
	float up = blows * 0.6 * cos(s * 2.2 - t * 0.27 + 1.4 * turned) + 0.4 * flurry;
	return vec3(along, across, up);
}
