// What hangs over a ribbon ([CumulusBand]) as it drifts: each cloud goes to and fro no farther than `stray` along the band from its
// own place, out at one end as it comes in at the other, faded out at both, all of it worked from how far the air has gone (`run`).
// The same for a cloud and for what falls from it.
uniform bool band = false;
uniform float run = 0.0;              // m
uniform float stray = 0.6;            // m

// How far along from its place it is now (m); [member whole] how much of it shows there
float strayed(float own, out float whole) {
	float u = fract(own + run / (stray * 2.0));
	whole = smoothstep(0.0, 0.16, u) * (1.0 - smoothstep(0.84, 1.0, u));
	return (u * 2.0 - 1.0) * stray;
}

// How much of a thing shows to an eye at `eye` (from its box's middle, in halves of the box): none to an eye in it or close
// by, so nobody sits in white.
float clear_of(vec3 eye) {
	return smoothstep(1.7, 3.6, length(eye));
}
