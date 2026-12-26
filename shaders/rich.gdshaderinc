// WHAT MAKES A THING'S SURFACE MORE THAN ITS COLOR, at whatever size it is seen (TieredProps; a tiers file's `rich`): color that
// wanders over it and darkens to its foot and its undersides, which its near and its far drawings share, so a hand-over changes no
// color (`toned`); and grain as fine as the frame can show, however near the eye comes (`grained`): its sizes are chosen by how much
// of the thing a pixel covers, each a third of the one before, the coarsest and the finest of them fading as the eye moves, so there
// is always another under what is seen. Whole-number hashes: the same in every drawing of a frame.
#ifndef RICH
#define RICH
#include "res://shaders/whole_hash.gdshaderinc"

uniform float rich = 0.0;
// How long the thing is, and how tall (m, as it was made).
uniform vec2 rich_span = vec2(1.0);
// From where a mesh of it stands in it to the thing.
uniform mat4 rich_in = mat4(1.0);

float rcorner(ivec3 c, uint salt) {
	return float(lhash(uint(c.x) ^ lhash(uint(c.y) ^ lhash(uint(c.z) ^ salt))) >> 8u) / 16777216.0;
}

float rnoise(vec3 p, uint salt) {
	ivec3 i = ivec3(floor(p));
	vec3 f = p - vec3(i);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(rcorner(i, salt), rcorner(i + ivec3(1, 0, 0), salt), f.x),
			mix(rcorner(i + ivec3(0, 1, 0), salt), rcorner(i + ivec3(1, 1, 0), salt), f.x), f.y),
		mix(mix(rcorner(i + ivec3(0, 0, 1), salt), rcorner(i + ivec3(1, 0, 1), salt), f.x),
			mix(rcorner(i + ivec3(0, 1, 1), salt), rcorner(i + ivec3(1, 1, 1), salt), f.x), f.y), f.z);
}

// Color `c` of a thing at `at` in it (m, as it was made), facing `up` there (its normal's height), its copy's own number `own`.
vec3 toned(vec3 c, vec3 at, float up, float own) {
	if (rich <= 0.0) {
		return c;
	}
	vec3 p = at / max(rich_span.x, 1e-9) + vec3(own * 31.0, own * 17.0, own * 53.0);
	float broad = rnoise(p * 2.6, 11u) * 0.65 + rnoise(p * 6.1, 12u) * 0.35;
	float patchy = rnoise(p * 11.0, 13u);
	// warmer here, cooler there, by the thing's own color and never a gray's
	vec3 warm = mix(vec3(0.86, 0.98, 1.16), vec3(1.14, 1.02, 0.8), smoothstep(0.25, 0.75, broad));
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	vec3 out_c = mix(vec3(l), c, 1.0 + 0.3 * (patchy - 0.35)) * warm;
	out_c *= 0.8 + 0.42 * smoothstep(0.15, 0.85, broad * 0.5 + patchy * 0.5);
	// (what is flat has no foot)
	float tall = rich_span.y / max(rich_span.x, 1e-9);
	float foot = 1.0 - smoothstep(0.0, 0.42, at.y / max(rich_span.y, 1e-9) + (broad - 0.5) * 0.22);
	float shut = foot * smoothstep(0.12, 0.45, tall) * 0.5 + max(-up, 0.0) * 0.22;
	out_c *= mix(vec3(1.0), vec3(0.62, 0.5, 0.52), shut);
	return max(mix(c, out_c, rich), vec3(0.0));
}

// Its grain at `p` (cm, as it was made), a pixel covering `px` of it: how high it stands there (cm, about the middle), and how light
// or dark (-1 to 1).
vec2 grained(vec3 p, float px) {
	float most = rich_span.x * 100.0 * 0.16;
	float at = log(max(px * 3.5, 1e-9)) / log(3.0);
	float k = floor(at);
	float in_by = at - k;
	vec2 got = vec2(0.0);
	for (int i = 0; i < 4; i++) {
		float size = pow(3.0, k + 1.0 + float(i));
		float w = i == 0 ? 1.0 - in_by : (i == 3 ? in_by : 1.0);
		w *= 1.0 - smoothstep(most * 0.5, most, size);
		if (w <= 0.0) {
			continue;
		}
		// (each size its own way round: noise read on one grid shows it)
		float turn = (k + float(i)) * 1.3;
		float c = cos(turn);
		float s = sin(turn);
		vec3 q = p;
		q.xz = vec2(q.x * c - q.z * s, q.x * s + q.z * c);
		q.xy = vec2(q.x * c - q.y * s, q.x * s + q.y * c);
		float n = rnoise(q / size, 40u + uint(int(k) + i + 64)) * 2.0 - 1.0;
		got += vec2(n * size, n) * w;
	}
	return got * vec2(1.0, 0.4);
}
#endif
