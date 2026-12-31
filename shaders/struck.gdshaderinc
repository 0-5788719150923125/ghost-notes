// WHAT A DIE STRIKES into a flat round thing - a coin, a medal, a token, a seal - every one of them its own (Props.TEXTURES
// `struck`, `struck_ring`): a device in the middle (a sun, a ship, a head, a fish, a cross...), a ring of letters round it or
// none, a border at its edge, turned and set a little off its middle as a hand-struck one is, some with a small punched mark, some
// rubbed nearly smooth, some dark with dirt. Drawn by distance, so a line is as sharp as the pixel it is seen by. Everything is
// told by one number of the copy's own (`own`), the two faces each their own way.

float struck_seg(vec2 p, vec2 a, vec2 b) {
	vec2 ab = b - a;
	return length(p - a - ab * clamp(dot(p - a, ab) / max(dot(ab, ab), 1e-6), 0.0, 1.0));
}

vec2 struck_turn(vec2 p, float a) {
	float c = cos(a);
	float s = sin(a);
	return vec2(c * p.x - s * p.y, s * p.x + c * p.y);
}

// 0 in the middle of each of `n` equal shares of the way round, 1 between two
float struck_share(float a, float n) {
	return abs(fract(a * n / 6.2831853 + 0.5) - 0.5) * 2.0;
}

// A letter of no alphabet in -1..1 each way: a few strokes of the eight there are, by its number
float struck_letter(vec2 p, float s) {
	float d = 9.0;
	int bits = int(s * 255.0) | (s < 0.5 ? 1 : 8);
	if ((bits & 1) != 0) { d = min(d, struck_seg(p, vec2(-0.6, -0.9), vec2(-0.6, 0.9))); }
	if ((bits & 2) != 0) { d = min(d, struck_seg(p, vec2(0.6, -0.9), vec2(0.6, 0.9))); }
	if ((bits & 4) != 0) { d = min(d, struck_seg(p, vec2(-0.6, 0.9), vec2(0.6, 0.9))); }
	if ((bits & 8) != 0) { d = min(d, struck_seg(p, vec2(0.0, -0.9), vec2(0.0, 0.9))); }
	if ((bits & 16) != 0) { d = min(d, struck_seg(p, vec2(-0.6, 0.0), vec2(0.6, 0.0))); }
	if ((bits & 32) != 0) { d = min(d, struck_seg(p, vec2(-0.6, 0.9), vec2(0.6, -0.9))); }
	if ((bits & 64) != 0) { d = min(d, struck_seg(p, vec2(-0.6, -0.9), vec2(0.6, -0.9))); }
	if ((bits & 128) != 0) { d = min(d, struck_seg(p, vec2(0.6, 0.0), vec2(-0.6, -0.9))); }
	return d - 0.24;
}

// The device numbered `k` in a circle 1 across its half, y up: how far p is outside it (negative within)
float struck_device(int k, vec2 p, float s) {
	float r = length(p);
	float a = atan(p.y, p.x);
	if (k == 0) {
		// a sun
		float share = struck_share(a, 8.0 + floor(s * 9.0));
		return min(max((r - mix(1.0, 0.45, share)) * 0.6, 0.44 - r), r - 0.35);
	}
	if (k == 1) {
		// a star of five to eight points, a boss at its middle
		float n = 5.0 + floor(s * 3.99);
		float d = (r - mix(0.98, 0.42, struck_share(a - 1.5708, n))) * 0.6;
		return max(d, 0.03 - abs(r - 0.24));
	}
	if (k == 2) {
		// a crescent and a star
		vec2 q = p - vec2(0.42, 0.0);
		float star = (length(q) - mix(0.36, 0.14, struck_share(atan(q.y, q.x), 5.0))) * 0.6;
		return min(max(r - 0.9, 0.7 - length(p - vec2(0.3, 0.0))), star);
	}
	if (k == 3) {
		// a flared cross, a pellet in each quarter
		vec2 q = abs(p);
		vec2 b = q.x > q.y ? q : q.yx;
		return min(max(b.y - 0.07 - (0.1 + 0.2 * s) * b.x, b.x - 0.9), length(q - 0.5) - 0.12);
	}
	if (k == 4) {
		// a ship under sail
		float hull = max(length(p - vec2(0.0, 0.3)) - 0.98, p.y + 0.4);
		float mast = min(struck_seg(p, vec2(0.0, -0.45), vec2(0.0, 0.95)), struck_seg(p, vec2(0.5, -0.45), vec2(0.5, 0.6))) - 0.025;
		float main_ = max(max(length(p - vec2(-0.75, 0.25)) - 0.95, 0.6 - length(p - vec2(-0.95, 0.25))), abs(p.y - 0.25) - 0.52);
		vec2 f = (p - vec2(0.48, 0.0)) * 1.5;
		float fore = max(max(length(f - vec2(-0.55, 0.1)) - 0.85, 0.6 - length(f - vec2(-0.75, 0.1))), abs(f.y - 0.1) - 0.5) / 1.5;
		float sea = abs(p.y + 0.82 + 0.045 * sin(p.x * 14.0)) - 0.025;
		return min(min(hull, mast), min(min(main_, fore), max(sea, r - 0.95)));
	}
	if (k == 5) {
		// a fish
		vec2 q = p - vec2(-0.15, 0.0);
		float body = max(length(q - vec2(0.0, 0.62)), length(q + vec2(0.0, 0.62))) - 0.96;
		float tail = max(max(abs(p.y) - (p.x - 0.36) * 0.85, p.x - 0.92), 0.4 - p.x);
		float scales = abs(fract(r * 6.0) - 0.5) * 0.12 - 0.012;
		float fish = max(min(body, tail), 0.06 - length(p - vec2(-0.56, 0.06)));
		return max(fish, -max(scales, abs(p.x) - 0.32));
	}
	if (k == 6) {
		// an anchor
		float d = min(abs(length(p - vec2(0.0, 0.76)) - 0.13) - 0.045, struck_seg(p, vec2(0.0, 0.62), vec2(0.0, -0.8)) - 0.06);
		d = min(d, struck_seg(p, vec2(-0.36, 0.42), vec2(0.36, 0.42)) - 0.055);
		d = min(d, max(abs(length(p - vec2(0.0, -0.1)) - 0.68) - 0.065, p.y + 0.3));
		vec2 q = vec2(abs(p.x), p.y) - vec2(0.62, -0.3);
		return min(d, max(abs(q.x) * 1.2 + q.y - 0.16, -q.y - 0.14));
	}
	if (k == 7) {
		// a trident
		vec2 q = vec2(abs(p.x), p.y);
		float d = struck_seg(p, vec2(0.0, -0.95), vec2(0.0, 0.8)) - 0.055;
		d = min(d, max(abs(length(p - vec2(0.0, 0.35)) - 0.44) - 0.055, p.y - 0.35));
		d = min(d, struck_seg(q, vec2(0.44, 0.35), vec2(0.44, 0.68)) - 0.055);
		float tips = min(abs(q.x - 0.44) * 1.6 + p.y - 0.9, abs(p.x) * 1.6 + p.y - 1.02);
		return min(d, max(tips, 0.62 - p.y) * 0.7);
	}
	if (k == 8) {
		// an open eye
		float lid = max(length(p - vec2(0.0, 0.5)), length(p + vec2(0.0, 0.5))) - 1.02;
		float d = min(abs(lid) - 0.05, max(length(p) - 0.3, 0.1 - length(p - vec2(0.06, 0.05))));
		float rays = max(max((struck_share(a, 18.0) - 0.4) * r * 0.17, r - 0.98), 0.12 - lid);
		return min(d, rays);
	}
	if (k == 9) {
		// a branching tree, or a coral
		vec2 q = p + vec2(0.0, 0.95);
		float d = 9.0;
		float by = 1.0;
		for (int i = 0; i < 5; i++) {
			d = min(d, (struck_seg(q, vec2(0.0), vec2(0.0, 0.62)) - 0.075) * by);
			q.y -= 0.62;
			q.x = abs(q.x);
			q = struck_turn(q, 0.5 + 0.25 * s) / 0.76;
			by *= 0.76;
		}
		return max(d, r - 0.98);
	}
	if (k == 10) {
		// a spiral shell
		float turn = fract(log(max(r, 0.02)) * 1.35 + a / 6.2831853);
		float ribs = abs(fract(a * 3.8 + log(max(r, 0.02)) * 2.0) - 0.5) * 0.16 * r - 0.01;
		return max(max((abs(turn - 0.5) - 0.36) * r * 0.74, r - 0.93), -max(ribs, 0.3 - r));
	}
	if (k == 11) {
		// a crown
		float x = abs(p.x);
		float peak = abs(fract(p.x * 1.72 + 0.5) - 0.5) * 2.0;
		float body = max(max(p.y - mix(0.52, -0.06, peak), -0.62 - p.y), x - 0.74 - 0.12 * p.y) * 0.6;
		float gems = length(vec2(fract(p.x * 1.72 + 0.5) - 0.5, (p.y - 0.64) * 1.72)) / 1.72 - 0.085;
		float d = min(body, max(gems, x - 0.9));
		float bands = min(abs(p.y + 0.22), abs(p.y + 0.46)) - 0.02;
		return max(d, -max(bands, x - 0.7));
	}
	if (k == 12) {
		// a head in profile, crowned with leaves or with points
		float skull = length((p - vec2(-0.08, 0.24)) * vec2(1.0, 0.95)) - 0.42;
		float face = max(max(p.x - 0.36 + 0.12 * abs(p.y - 0.02), abs(p.y - 0.06) - 0.42), -0.1 - p.x);
		float nose = max(max(p.x * 0.9 + p.y * 0.5 - 0.54, -0.02 - p.y + 0.02), 0.2 - p.x);
		float chin = length(p - vec2(0.18, -0.26)) - 0.17;
		float neck = max(max(abs(p.x + 0.14 + 0.1 * p.y) - 0.24, p.y), -0.72 - p.y);
		float bust = max(length((p - vec2(-0.12, -1.12)) * vec2(0.85, 1.0)) - 0.52, -0.92 - p.y);
		float d = min(min(min(skull, face), min(nose, chin)), min(neck, bust));
		vec2 c = p - vec2(-0.08, 0.24);
		float ca = atan(c.y, c.x);
		float leaves = abs(length(c) - 0.45) - 0.11 * (1.0 - struck_share(ca + (s < 0.5 ? length(c) * 2.0 : 0.0), 15.0));
		d = min(d, max(leaves, -dot(c, vec2(-0.35, 1.0))));
		return max(max(d, 0.035 - length(p - vec2(0.17, 0.17))), 0.016 - abs(length(c) - 0.32) - 0.5 * max(0.0, p.x));
	}
	if (k == 13) {
		// eight arms that coil
		float arms = struck_share(a + 0.5 * sin(r * 7.0 + s * 6.0) * r, 8.0);
		float d = max((arms - mix(0.78, 0.3, r)) * r * 0.36, r - 0.97);
		d = min(d, length(p - vec2(0.0, 0.08)) - 0.33);
		return max(d, 0.06 - length(vec2(abs(p.x) - 0.12, p.y - 0.06)));
	}
	if (k == 14) {
		// a rosette
		float n = 5.0 + floor(s * 4.99);
		float petal = (r - (0.3 + 0.65 * sqrt(max(1.0 - struck_share(a, n), 0.0)))) * 0.6;
		return min(max(petal, 0.25 - r), r - 0.17);
	}
	if (k == 15) {
		// a knot with no end
		float n = 3.0 + floor(s * 2.99);
		float w = 0.24 * cos(a * n);
		return min(min(abs(r - 0.62 - w), abs(r - 0.62 + w)) - 0.07, abs(r - 0.2) - 0.05);
	}
	if (k == 16) {
		// a shield in quarters
		float d = max(max(abs(p.x) - 0.66, p.y - 0.8), length(p - vec2(-sign(p.x) * 0.3, 0.2)) - 1.12);
		float inner = d + 0.09;
		vec2 q = floor(p * (s < 0.5 ? 1.0 : 3.2) + vec2(0.0, 0.1));
		bool filled = mod(q.x + q.y, 2.0) < 0.5;
		return filled ? d : max(d, -inner);
	}
	if (k == 17) {
		// six letters in two lines
		vec2 q = p * vec2(1.75, 1.35);
		vec2 c = clamp(floor(q + vec2(1.5, 1.0)), vec2(0.0), vec2(2.0, 1.0));
		vec2 u = (q - (c - vec2(1.0, 0.5))) * 2.6;
		return struck_letter(u, hash3(vec3(c, s * 61.0))) / 4.2;
	}
	// a wheel
	float n = 4.0 + floor(s * 5.0);
	float spokes = max(sin(struck_share(a, n) * 1.5708) * r * 3.0 / n - 0.05, r - 0.85);
	return min(min(abs(r - 0.85) - 0.09, r - 0.2), spokes);
}

// What stands round a hole: how far p is outside it, `a` and `r` its way round and out
float struck_round(int k, vec2 p, float s) {
	float r = length(p);
	float a = atan(p.y, p.x);
	if (k == 0) {
		// four great letters
		vec2 q = abs(p.x) > abs(p.y) ? vec2(p.y * -sign(p.x), abs(p.x)) : vec2(p.x * sign(p.y), abs(p.y));
		float which = abs(p.x) > abs(p.y) ? (p.x > 0.0 ? 1.0 : 3.0) : (p.y > 0.0 ? 5.0 : 7.0);
		return struck_letter((q - vec2(0.0, 0.66)) * 6.2, hash3(vec3(which, s * 61.0, 4.0))) / 6.2;
	}
	if (k == 1) {
		// petals
		float share = struck_share(a, 6.0 + floor(s * 7.0));
		return max((r - mix(0.88, 0.5, share * share)) * 0.7, 0.5 - r);
	}
	if (k == 2) {
		// a wreath
		return abs(r - 0.68) - 0.16 * (1.0 - struck_share(a + (r - 0.68) * 1.8, 18.0));
	}
	if (k == 3) {
		// pellets, great and small
		float n = 8.0 + 2.0 * floor(s * 3.0);
		float big = length(vec2(struck_share(a, n) * r * 3.1416 / n, r - 0.68)) - 0.11;
		return min(big, length(vec2(struck_share(a + 3.1416 / n, n) * r * 3.1416 / n, r - 0.78)) - 0.045);
	}
	// waves running round
	float n = 7.0 + floor(s * 5.0);
	return min(abs(r - 0.7 - 0.09 * sin(a * n)), abs(r - 0.58 - 0.05 * sin(a * n + 1.0))) - 0.035;
}

// The struck face at p (its middle 0, its edge 1 away) of the copy numbered `own`, a pixel `px` of those across, one with a hole
// or not: as texture_at says a surface
vec3 struck(vec2 p, float own, float px, bool pierced) {
	vec3 k = vec3(own * 917.3, own * 311.7 + 3.0, 5.0);
	vec2 off = (vec2(hash3(k), hash3(k + 1.7)) - 0.5) * 0.17 * hash3(k + 2.9);
	vec2 q = struck_turn(p - off, hash3(k + 4.1) * 6.2831853);
	float r = length(q);
	float a = atan(q.y, q.x);
	float s = hash3(k + 5.3);
	float lettered = step(hash3(k + 6.7), pierced ? 0.0 : 0.72);
	float wide = lettered > 0.5 ? 0.6 : 0.8;
	float d = pierced ? min(struck_round(int(hash3(k + 7.9) * 4.999), q, s), abs(length(p) - 0.42) - 0.04)
		: struck_device(int(hash3(k + 7.9) * 18.999), q / wide, s) * wide;
	if (lettered > 0.5) {
		// the letters stand round it with their feet to the middle, a word ended here and there
		float n = 15.0 + floor(hash3(k + 8.3) * 9.0);
		float at = a * n / 6.2831853;
		vec2 u = vec2((fract(at) - 0.5) * 6.2831853 / n * 0.79 / 0.065, (r - 0.79) / 0.065);
		float word = hash3(k + vec3(mod(floor(at), n), 9.1, 0.0));
		d = min(d, word < 0.16 ? (length(u) - 0.5) * 0.065 : struck_letter(vec2(-u.x, u.y), fract(word * 7.31)) * 0.065);
		d = min(d, hash3(k + 10.7) < 0.4 ? abs(r - 0.665) - 0.012 : 9.0);
	}
	// the border: beads, a rope, two lines or one broad one
	float edge = hash3(k + 11.9);
	float m = 44.0 + floor(edge * 90.0);
	float border = edge < 0.35 ? length(vec2(struck_share(a, m) * 2.86 / m, r - 0.91)) - 0.025
		: (edge < 0.55 ? max(abs(r - 0.91) - 0.035, (0.45 - struck_share(a + (r - 0.91) * 2.0, m)) * 0.06)
		: (edge < 0.8 ? min(abs(r - 0.895), abs(r - 0.945)) - 0.012 : 0.9 - length(p)));
	d = min(d, border);
	// rubbed: some all over, every one in places
	float worn = mix(0.3, 1.0, sqrt(hash3(k + 12.1))) * (0.55 + 0.45 * smoothstep(0.25, 0.6, vnoise(vec3(p * 2.3, own * 71.0))));
	float soft = max(0.035, px);
	float raised = smoothstep(px * 0.5, -soft, d) * worn;
	float foot = (1.0 - smoothstep(0.0, 0.05 + px, abs(d))) * worn;
	float high = 0.5 + 0.5 * raised - 0.16 * foot;
	// a small mark punched into some of them, later
	float punched = step(hash3(k + 13.3), 0.16);
	vec2 at_ = p - struck_turn(vec2(0.46, 0.0), hash3(k + 14.9) * 6.2831853);
	float in_it = smoothstep(0.17 + px, 0.17 - px, length(at_)) * punched * (pierced ? 0.0 : 1.0);
	float stamp = smoothstep(px, -px, struck_device(int(hash3(k + 15.1) * 3.999), at_ / 0.13, s) * 0.13);
	high = mix(high, 0.12 + 0.35 * stamp, in_it);
	// dirt lies at the foot of what stands up, and all over some
	float dirty = hash3(k + 16.3);
	float grime = clamp(foot * (0.35 + 0.65 * dirty) + in_it * (1.0 - stamp) * 0.7
		+ smoothstep(0.5, 0.95, dirty) * (1.0 - raised) * 0.55 * vnoise(vec3(p * 3.1, own * 37.0)), 0.0, 1.0);
	return vec3(high, (dirty - 0.5) * 0.16 - 0.08 * raised + 0.12 * grime, grime);
}

// The edge of one: reeded, or plain, at `turn` round it (radians)
vec3 struck_edge(float turn, float own, float px) {
	float n = 70.0 + floor(hash3(vec3(own * 917.3, 2.0, 9.0)) * 60.0);
	float reeds = step(hash3(vec3(own * 311.7, 6.0, 3.0)), 0.6) * (1.0 - smoothstep(0.25, 0.9, px * n / 6.2831853));
	float up = struck_share(turn, n);
	return vec3(0.75 - 0.45 * reeds * up, 0.0, 0.5 * reeds * up);
}
