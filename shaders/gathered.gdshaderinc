// WHERE WHAT GROWS IS GATHERED, as src/geometry/gathered.gd works it for what stands there: x how thick (0 open ground, 1 the
// thick of it), y which heart's it is (0 to 1). A change here is made there too.
#ifndef GATHERED
#define GATHERED

#include "res://shaders/whole_hash.gdshaderinc"

vec2 gathered_near(vec2 q, uint salt, float share, float least, float most) {
	ivec2 c = ivec2(floor(q));
	vec2 best = vec2(0.0);
	for (int j = c.y - 1; j <= c.y + 1; j++) {
		for (int i = c.x - 1; i <= c.x + 1; i++) {
			if (lcell(i, j, salt) >= share) {
				continue;
			}
			vec2 off = q - vec2(float(i) + 0.5 + (lcell(i, j, salt + 1u) - 0.5) * 0.85,
				float(j) + 0.5 + (lcell(i, j, salt + 2u) - 0.5) * 0.85);
			float big = lcell(i, j, salt + 3u);
			float n = 1.0 - length(off) / mix(least, most, big * big);
			if (n > best.x) {
				best = vec2(n, lcell(i, j, salt + 4u));
			}
		}
	}
	return best;
}

vec2 gathered_at(vec2 p, float size) {
	vec2 q = p / size;
	q += (vec2(lnoise(q * 3.1, 7021u), lnoise(q * 3.1, 7023u)) - 0.5) * 0.5
		+ (vec2(lnoise(q * 9.7, 7022u), lnoise(q * 9.7, 7024u)) - 0.5) * 0.2;
	vec2 heart = gathered_near(q, 7001u, 0.75, 0.4, 1.05);
	if (heart.x <= 0.0) {
		return heart;
	}
	vec2 part = gathered_near(q * 3.3, 7009u, 0.6, 0.4, 1.2);
	return vec2(smoothstep(0.0, 0.75, heart.x * 0.9 + part.x * 0.75 * smoothstep(0.0, 0.3, heart.x) - 0.12), heart.y);
}

#endif
