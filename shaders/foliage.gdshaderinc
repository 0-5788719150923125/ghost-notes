// LEAVES DRAWN AT THE SIZE OF THE PICTURE'S OWN PIXELS, for whatever draws a mass of them ([Crown]: prop.gdshader near,
// far_prop.gdshader farther off). The geometry is only sheets, each a twig; what is on one is worked here, at the pixel: a sheet
// seen large has many small leaves and one seen small a few, so a leaf is never much over a few pixels until it is as small as
// a leaf is, and no triangle is spent on one. They are laid in the sheet's own plane, so they stay on the tree as the camera goes.
//
// Include after whole_hash.gdshaderinc. A sheet's point `p`: across it (0 its twig, SHEET_ACROSS its edge) and along it (0 its foot,
// 1 its tip); `own` its whole number, its leaves needles where that is NEEDLES or more; `px` how much of its length a pixel is.
#ifndef FOLIAGE
#define FOLIAGE

// ([constant Crown.NEEDLES], past [constant Crown.SPRAY])
const float NEEDLES = 32.0;
const float SHEET_ACROSS = 0.36;
// The least pixels from one leaf to the next, and the fewest and most of them along a sheet.
const float LEAF_PX = 4.0;
const float LEAVES_FEW = 5.0;
const float LEAVES_MOST = 20.0;

struct Leaf {
	float there;   // 1 where there is one
	float tone;    // 0 a dark one to 1 a light one
	float rib;     // 1 on its midrib
	vec2 tilt;     // which way it is turned off its sheet, -1 to 1
};

// How wide a sheet is at `y` along it, as a share of its widest.
float sheet_wide(float y) {
	return sin(3.14159 * pow(clamp(y, 0.0, 1.0), 0.72));
}

// ...and how much of that its leaves reach to on the side `right` (-1 or 1) of it: side twigs with gaps between, no two sheets'
// alike, so a large sheet is never itself the shape of a leaf.
float sheet_lobes(float y, float right, uint own) {
	vec3 r = vec3(uvec3(own, own >> 8u, own >> 16u) & uvec3(255u)) / 255.0;
	float many = 13.0 + 9.0 * r.x;
	return 0.62 + 0.38 * sin(y * many + right * (0.8 + 1.5 * r.y) + r.z * 6.283) * smoothstep(0.0, 0.2, y);
}

// The leaves of one size, `n` of them along the sheet, those whose own share lies from `from` to `to`; the nearest is kept. Not
// `bound`, they go on past the sheet's edge, lying every way.
void leaf_layer(bool bound, vec2 p, float n, uint own, float from, float to, float px, inout float over, inout Leaf leaf) {
	vec2 q = p * n;
	ivec2 base = ivec2(floor(q - 0.5));
	for (int k = 0; k < 4; k++) {
		ivec2 i = base + ivec2(k & 1, k >> 1);
		uint h = lhash(lhash(uint(i.x + 64) ^ own) ^ uint(i.y + 64) ^ uint(n * 8.0));
		float share = float(h & 255u) / 256.0;
		if (share < from || share >= to) {
			continue;
		}
		vec4 r = vec4(uvec4(h >> 8u, h >> 14u, h >> 20u, h >> 26u) & uvec4(63u)) / 63.0;
		vec2 mid = vec2(i) + 0.5 + (r.xy - 0.5) * 0.5;
		float up = mid.y / n;
		if (bound && (up < 0.04 || up > 1.0 - 0.6 / n || abs(mid.x) / n > max(SHEET_ACROSS * sheet_wide(up) * sheet_lobes(up, sign(mid.x), own) - 0.3 / n, 0.3 / n))) {
			continue;
		}
		// outward from the twig and on toward its tip, each its own way
		float a = bound ? sign(mid.x) * 0.75 + (r.z - 0.5) * 1.7 : r.z * 6.283;
		vec2 way = vec2(sin(a), cos(a));
		vec2 d = q - mid;
		float t = dot(d, way) / 0.74;
		float b = dot(d, vec2(way.y, -way.x));
		float wide = 0.4 * (1.0 - t * t) * (1.0 - 0.35 * t);
		if (abs(t) < 1.0 && abs(b) < wide + px * n * 0.25 && r.w + share * 0.01 > over) {
			over = r.w + share * 0.01;
			leaf.there = 1.0;
			leaf.tone = r.w * 0.75 + 0.25 * smoothstep(-0.25, 0.25, b);
			leaf.rib = 1.0 - smoothstep(0.02, 0.07, abs(b));
			leaf.tilt = r.zx * 2.0 - 1.0;
		}
	}
}

// How far out the needles reach at `at` along a twig (in needles), a pixel `px` of them wide: 0 between two to 1 at one.
float fringe_of(float at, float px) {
	return mix(abs(fract(at) - 0.5) * 2.0, 0.5, smoothstep(0.25, 0.7, px));
}

// A bough's: twigs in pairs off its stem, each fringed with needles.
Leaf needles_at(vec2 p, uint own, float px) {
	Leaf leaf = Leaf(0.0, 0.5, 0.0, vec2(0.0));
	float right = step(0.0, p.x);
	float x = abs(p.x);
	const float MANY = 12.0;
	// (the bough's own bend, so its twigs are not ruled)
	float bend = float(own & 255u) / 255.0 - 0.5;
	// back along the twig through here to where it leaves the stem
	float foot = (p.y - x * (0.8 + 1.1 * x + 0.3 * bend * (right * 2.0 - 1.0))) * MANY + 0.5 * right;
	float k = floor(foot);
	float from = (k + 0.5 - 0.5 * right) / MANY;
	uint h = lhash(lhash(uint(int(k) + 64) ^ own) ^ uint(right));
	vec3 r = vec3(uvec3(h, h >> 8u, h >> 16u) & uvec3(255u)) / 255.0;
	float long = SHEET_ACROSS * 0.96 * pow(clamp(1.0 - from, 0.0, 1.0), 0.7) * smoothstep(-0.06, 0.12, from) * (0.5 + 0.5 * r.x);
	float out_by = x / max(long, 0.001);
	float off = abs(fract(foot) - 0.5 - (r.y - 0.5) * 0.36);
	// its needles, finer ones as they are seen larger, gone to their average where a pixel is wider than one
	float fine = fringe_of(x * 130.0 + off * 4.0 + r.z * 7.0, px * 130.0);
	float fringe = mix(fine, fringe_of(x * 46.0 + off * 1.4 + r.z, px * 46.0), smoothstep(0.004, 0.008, px));
	float wide = 0.5 * (1.0 - 0.75 * out_by * out_by) * (0.62 + 0.6 * fringe);
	float stem = step(x, 0.012 + px * 0.3) * step(p.y, 0.97);
	float twig = step(out_by, 1.0) * step(off, wide + px * MANY * 0.2) * step(-0.02, from) * step(from, 0.97);
	leaf.there = max(stem, twig);
	leaf.tone = clamp(0.2 + 0.35 * r.z + 0.45 * out_by + 0.3 * (fringe - 0.5), 0.0, 1.0);
	leaf.rib = 0.0;
	leaf.tilt = vec2((right * 2.0 - 1.0) * 0.5 + (r.x - 0.5), r.y - 0.5);
	return leaf;
}

// As many leaves along a sheet's length as its pixels hold, each giving way to smaller ones by itself as it is seen larger.
Leaf leaves_at(bool bound, vec2 p, uint own, float px) {
	float size = log2(clamp(1.0 / (max(px, 1e-5) * LEAF_PX), LEAVES_FEW, LEAVES_MOST) / LEAVES_FEW);
	float n = LEAVES_FEW * exp2(floor(size));
	float f = fract(size) * 1.5;
	Leaf leaf = Leaf(0.0, 0.5, 0.0, vec2(0.0));
	float over = -1.0;
	leaf_layer(bound, p, n, own, max(f - 0.5, 0.0), 2.0, px, over, leaf);
	if (f > 0.0) {
		leaf_layer(bound, p, n * 2.0, own, -1.0, f, px, over, leaf);
	}
	return leaf;
}

// The leaves over the middle of a mass, behind its sheets: at `at`, in sheets' lengths, on a surface facing `n` (both the thing's
// own space). Gone to their average where a pixel is wider than they are.
Leaf leaf_behind(vec3 at, vec3 n, float px) {
	vec3 a = abs(n);
	vec2 p = a.y > max(a.x, a.z) ? at.xz : (a.x > a.z ? at.zy : at.xy);
	Leaf leaf = leaves_at(false, p, a.y > max(a.x, a.z) ? 11u : (a.x > a.z ? 23u : 37u), px);
	float small = smoothstep(0.07, 0.14, px);
	leaf.tone = leaf.there > 0.5 ? mix(leaf.tone, 0.4, small) : 0.4 * small;
	leaf.tilt *= 1.0 - small;
	return leaf;
}

// What is on a sheet at `p`.
Leaf leaf_at(vec2 p, float own, float px) {
	uint whole = lhash(uint(own) * 7919u);
	Leaf leaf;
	if (own >= NEEDLES) {
		leaf = needles_at(p, whole, px);
	} else {
		leaf = leaves_at(true, p, whole, px);
	}
	// what is too small to see cut is the sheet's own outline
	float small = smoothstep(0.07, 0.14, px);
	if (small > 0.0) {
		float whole_there = step(abs(p.x), SHEET_ACROSS * sheet_wide(p.y) * 0.8);
		leaf.there = small > 0.5 ? whole_there : leaf.there;
		leaf.tone = mix(leaf.tone, 0.5, small);
		leaf.tilt *= 1.0 - small;
	}
	leaf.rib *= 1.0 - smoothstep(0.01, 0.02, px);
	return leaf;
}

// How a leaf at `up` along its sheet is shaded: its own tone, and dark at the foot, which is in among the others.
float leaf_shade(Leaf leaf, float up) {
	return (0.5 + 0.75 * leaf.tone) * mix(0.42, 1.15, smoothstep(0.0, 0.75, up)) * (1.0 + 0.3 * leaf.rib);
}

// ...and its color: the youngest, at the tips, yellower.
vec3 leaf_hue(Leaf leaf, float up) {
	return mix(vec3(0.94, 1.0, 1.04), vec3(1.14, 1.04, 0.74), smoothstep(0.45, 1.0, leaf.tone) * smoothstep(0.3, 1.0, up));
}

#endif
