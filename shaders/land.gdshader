// The land a distribution stands on, painted ([Landform] `paint`): the ground mottled in broad patches, rock where it is steep, its
// heights their own color, the lanes worn through it and a patchwork of fields - each read by where a point is in the world, so
// none of it repeats or ends at a tile's edge. The fields are the same patchwork `Layouts` lays its hedges along ([Tiles]
// `parcel`), both in whole numbers. What is finer than a pixel is left out: the far land is its colors alone.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://shaders/whole_hash.gdshaderinc"
#include "res://shaders/show_state.gdshaderinc"
#include "res://shaders/gathered.gdshaderinc"

uniform vec3 ground : source_color = vec3(0.3, 0.4, 0.2);
uniform vec3 ground2 : source_color = vec3(0.35, 0.4, 0.22);
uniform vec3 rock : source_color = vec3(0.4, 0.39, 0.37);
uniform vec3 high : source_color = vec3(0.9);
uniform vec3 path : source_color = vec3(0.5, 0.42, 0.3);
uniform vec3 field : source_color = vec3(0.7, 0.6, 0.3);
uniform vec3 field2 : source_color = vec3(0.45, 0.5, 0.25);
uniform vec3 field3 : source_color = vec3(0.4, 0.3, 0.2);
uniform float steep = 0.75;
uniform float high_from = 4000.0;     // cm
uniform float worn = 0.4;
uniform float field_size = 0.0;       // cm, 0 none
uniform float field_from = 120.0;
uniform float field_to = 1500.0;
uniform float field_share = 0.7;
uniform float furrows = 0.5;
uniform int field_salt = 1;
// How far each place is from a lane's edge (cm, below 0 on it), over a rectangle of the world (meters: its corner, its size)
uniform sampler2D lanes : filter_linear, repeat_disable;
uniform vec4 lanes_rect = vec4(0.0);
// ...and the same over all of the country they go on into, coarser
uniform sampler2D lanes_far : filter_linear, repeat_disable;
uniform vec4 lanes_far_rect = vec4(0.0);
// How much of them shows on this mesh: 0 a piece of land hung over the ground they cross.
instance uniform float trodden = 1.0;
// How thickly things stand over each place (0 to 1), over a rectangle of the world (meters): what grows or is built close shades the
// ground and litters it
uniform sampler2D cover : filter_linear, repeat_disable;
uniform vec4 cover_rect = vec4(0.0);
uniform float shade_under = 0.0;
uniform float grain = 0.0;             // how grainy it is from close by, 0 smooth
uniform float pores = 0.0;             // how full of round holes what is cut steep is, 0 cracked as rock is
uniform sampler2D grounds : filter_linear, repeat_disable;          // the ground people made ([Aprons]): which, and how surely
uniform sampler2D grounds_kind : filter_nearest, repeat_disable;    // (the same picture)
uniform vec4 grounds_rect = vec4(0.0);
uniform vec3 litter : source_color = vec3(0.16, 0.13, 0.08);
uniform float lush = 0.0;             // how rough with growth the open ground is, 0 mown
uniform vec3 growth : source_color = vec3(0.12, 0.17, 0.06);
uniform bool wet = false;             // whether water lies in it, at the level it is told (ShowState)
uniform vec3 shore : source_color = vec3(0.42, 0.37, 0.27);
const float PARCEL_STRAY = 0.7;

// Laid on a ribbon ([Ribbon]): where a point is and the way it faces are those of the level ground it was bent from (CUSTOM0, cm,
// and CUSTOM1), and what is worked level is turned to how the ribbon lies there
uniform bool bent = false;
uniform float broad_size = 160.0;     // cm
uniform float gather = 90.0;          // cm: how far apart the stands are that what grows is gathered in

varying vec3 wp;     // cm
varying vec3 wn;
varying vec3 at_w;   // where it is (m), bent or not
varying vec3 lies_x;
varying vec3 lies_y;

vec3 laid(vec3 n) {
	if (!bent) {
		return n;
	}
	vec3 y = normalize(lies_y);
	vec3 x = normalize(lies_x);
	return x * n.x + y * n.y + cross(x, y) * n.z;
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz * 100.0;
	at_w = wp * 0.01;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	if (bent) {
		wp = CUSTOM0.xyz;
		lies_x = mat3(MODEL_MATRIX) * TANGENT;
		// (its up, from how the ground faces now and faced when it was level)
		vec3 f = CUSTOM1.xyz;
		vec3 q = wn - lies_x * f.x;
		vec3 ahead = cross(lies_x, q);
		lies_y = normalize(q * f.y - ahead * f.z);
		wn = f;
	}
}

// Noise about `size` cm across, fading to its middle where a pixel is larger than it.
float patches(vec2 p, float size, float px, uint salt) {
	return mix(lnoise(p / size, salt), 0.5, smoothstep(0.25, 0.9, px / size));
}

// Patches about `size` cm across with crumbled edges: each finer layer turned on the one before and all of it drawn aside, so what is
// cut from it at a level has no grid's corners in it, however near it is seen.
float crumbled(vec2 p, float size, float px, uint salt) {
	vec2 q = p / size;
	q += (vec2(lnoise(q * 1.3, salt + 11u), lnoise(q * 1.3 + vec2(7.3), salt + 12u)) - 0.5) * 1.1;
	float each = px / size;
	float sum = 0.0;
	float weight = 0.5;
	for (uint k = 0u; k < 5u; k++) {
		sum += (patches(q, 1.0, each, salt + k) - 0.5) * weight;
		q = mat2(vec2(1.72, 1.29), vec2(-1.29, 1.72)) * q;
		each *= 2.15;
		weight *= 0.62;
	}
	return 0.5 + sum;
}

// Noise through the land's whole depth: the same on a face however it stands, so nothing is drawn out along one.
float lnoise3(vec3 p, uint salt) {
	vec3 i = floor(p);
	vec3 f = p - i;
	float z = f.z * f.z * (3.0 - 2.0 * f.z);
	int k = int(i.z);
	vec2 q = i.xy + f.xy;
	return mix(lnoise(q, salt ^ lhash(uint(k))), lnoise(q, salt ^ lhash(uint(k + 1))), z);
}

// Rock about `size` cm across as it is broken, read by where it is in the level land and how high.
float crags(float size, float px, uint salt) {
	float far = smoothstep(0.25, 0.9, px / size);
	return far >= 1.0 ? 0.5 : mix(lnoise3(wp / size, salt), 0.5, far);
}

// Rock as it is split and gullied at the size of what is built under it: sharp ridges about `size` cm apart, 1 along each, gone to
// their middle where a pixel is larger than they are.
float ridged(vec3 at, float size, float px, uint salt) {
	float gone = smoothstep(0.3, 0.95, px / size);
	if (gone >= 1.0) {
		return 0.42;
	}
	float n = 1.0 - abs(lnoise3(at / size, salt) * 2.0 - 1.0);
	return mix(n * n, 0.42, gone);
}

float ridges(float size, float px, uint salt) {
	return ridged(wp, size, px, salt);
}

// How high a rough ground stands here (cm), for its light: tussocks and clods, finer as it is seen nearer.
float rough_of(vec2 p, float px) {
	// (each size laid at an angle of its own and bent: noise read on one grid shows it, as rows, where the light is low)
	p += (vec2(lnoise(p / 3.1, 139u), lnoise(p / 3.1, 141u)) - 0.5) * 2.6;
	vec2 a = vec2(p.x * 0.809 - p.y * 0.588, p.x * 0.588 + p.y * 0.809);
	vec2 b = vec2(p.x * 0.342 - p.y * 0.94, p.x * 0.94 + p.y * 0.342);
	return (patches(a, 2.4, px, 91u) + patches(b, 1.7, px, 92u) * 0.7) * 0.55 + patches(b, 0.8, px, 93u) * 0.4
		+ patches(a, 0.27, px, 95u) * 0.16
		+ (px < 0.1 ? patches(b, 0.09, px, 96u) * 0.06 + patches(a, 0.035, px, 98u) * 0.022 : 0.0);
}

// ...and on down past what an eye can see, each size as rough as the one before it: those a pixel tells and no larger than the frame
float finer(vec2 a, vec2 b, float px) {
	float h = 0.0;
	float size = 0.0076;
	for (uint k = 0u; k < 6u; k++) {
		if (px < size * 0.9 && px > size * 0.0012) {
			h += patches((k & 1u) == 0u ? b : a, size, px, 191u + k * 2u) * size * 0.7;
		}
		size *= 0.38;
	}
	return h;
}

// How high the crumbs of grainy ground stand at `p` (cm), for its light: each size laid at an angle of its own.
float grit_of(vec2 p, float px) {
	vec2 a = vec2(p.x * 0.809 - p.y * 0.588, p.x * 0.588 + p.y * 0.809);
	vec2 b = vec2(p.x * 0.342 - p.y * 0.94, p.x * 0.94 + p.y * 0.342);
	return patches(a, 1.5, px, 181u) * 0.3 + patches(b, 0.42, px, 183u) * 0.17 + patches(a, 0.15, px, 185u) * 0.09
		+ patches(b, 0.055, px, 187u) * 0.035 + (px < 0.02 ? patches(a, 0.02, px, 189u) * 0.012 + finer(a, b, px) : 0.0);
}

// The round holes a cut face goes through at `at` (cm), about `size` apart: how deep in one it is (0 out of all, 1 at a hole's own
// middle), and which way out of it lies.
vec4 holes_at(vec3 at, float size, uint salt) {
	vec3 q = at / size;
	ivec3 low = ivec3(floor(q - 0.5));
	vec4 got = vec4(0.0);
	for (int k = 0; k < 8; k++) {
		ivec3 c = low + ivec3(k & 1, (k >> 1) & 1, k >> 2);
		uint own = salt ^ lhash(uint(c.z) + 7u);
		float r = 0.12 + 0.36 * lcell(c.x, c.y, own);
		vec3 off = q - (vec3(c) + 0.5 + (vec3(lcell(c.x, c.y, own ^ 11u), lcell(c.x, c.y, own ^ 23u), lcell(c.x, c.y, own ^ 37u)) - 0.5) * 0.3);
		float deep = 1.0 - length(off) / r;
		if (deep > got.w && lcell(c.x, c.y, own ^ 53u) < pores) {
			got = vec4(off / r, deep);
		}
	}
	return got;
}

// A rock's beds at `at` (cm), one on another: x its bed's own number, y how closed the seam is there (0 in one). They are thick
// and thin, they bend, and a seam runs a little way and closes: one at an even step all round a rock is a wall's courses.
vec2 beds_at(vec3 at) {
	float y = at.y + (lnoise3(at / 26.0, 125u) - 0.5) * 11.0 + (lnoise3(at / 9.0, 129u) - 0.5) * 3.6;
	float bed = y / 3.6 + (lnoise(vec2(y / 8.0, 0.5), 131u) - 0.5) * 1.3;
	float shut = min(fract(bed), 1.0 - fract(bed));
	// (both sides of a seam that has closed are one rock)
	float open = smoothstep(0.5, 0.74, lnoise3(at / vec3(15.0, 7.0, 15.0), 133u));
	return vec2(mix(0.5, lcell(int(floor(bed)), 0, 127u), open), mix(1.0, smoothstep(0.0, 0.12, shut), open));
}

// Rock on down past its smallest crack, as far as a pixel tells: x how it is split there (0..1, its middle where nothing is told),
// y how high that stands (cm). A great land made small has a cliff's boulders in its last crack, and an eye may be a yard from it.
vec2 shattered(vec3 at, float px) {
	vec2 got = vec2(0.0);
	float weight = 0.0;
	float size = 0.085;
	for (uint k = 0u; k < 5u; k++) {
		if (px > size * 0.9) {
			break;
		}
		// (each size turned on the one before: noise read on one grid shows it)
		at = mat3(vec3(0.8, 0.36, -0.48), vec3(-0.6, 0.48, -0.64), vec3(0.0, 0.8, 0.6)) * at;
		float r = ridged(at, size, px, 231u + k * 2u);
		// (sharp along some of it and worn along the rest)
		float sharp = smoothstep(0.3, 0.7, lnoise3(at / (size * 5.0), 241u + k * 2u));
		r = mix(0.42, r, 0.35 + 0.65 * sharp);
		got += vec2(r - 0.42, r * size * 0.55);
		weight += 1.0;
		size *= 0.34;
	}
	return vec2(0.5 + got.x / max(sqrt(weight), 1.0), got.y);
}

// How high a rock face seen from close by stands at `at` (cm), for its light: split, cracked and pitted, its beds one on another.
float split_at(vec3 at, float px) {
	float out_by = (ridged(at, 4.2, px, 115u) * 1.5 + ridged(at, 1.6, px, 117u) * 0.6);
	float near_by = 1.0 - smoothstep(0.12, 0.6, px);
	if (near_by > 0.0) {
		vec2 bed = beds_at(at);
		out_by += (ridged(at, 0.6, px, 119u) * 0.3 + ridged(at, 0.22, px, 123u) * 0.11 + bed.y * (0.25 + 0.5 * bed.x)) * near_by;
		if (px < 0.07) {
			// (...its beds in thin leaves of their own)
			vec2 leaf = beds_at(at * 14.0 + vec3(31.0));
			out_by += shattered(at, px).y + leaf.y * (0.02 + 0.045 * leaf.x) * (1.0 - smoothstep(0.02, 0.07, px));
		}
	}
	return out_by;
}

float lane_at(vec2 p, float fine, float px, out float earth_in) {
	vec2 uv = (p * 0.01 - lanes_rect.xy) / max(lanes_rect.zw, vec2(1e-4));
	bool near = lanes_rect.z > 0.0 && uv.x > 0.0 && uv.y > 0.0 && uv.x < 1.0 && uv.y < 1.0;
	vec2 far_uv = (p * 0.01 - lanes_far_rect.xy) / max(lanes_far_rect.zw, vec2(1e-4));
	earth_in = 0.0;
	float off;
	if (near) {
		off = texture(lanes, uv).r;
	} else if (lanes_far_rect.z > 0.0 && far_uv.x > 0.0 && far_uv.y > 0.0 && far_uv.x < 1.0 && far_uv.y < 1.0) {
		off = texture(lanes_far, far_uv).r;
	} else {
		return 0.0;
	}
	off += (fine - 0.5) * 2.2 * worn + (patches(p, 2.6, px, 61u) - 0.5) * 1.1 * worn;
	return 1.0 - smoothstep(-0.25 - px, 0.15 + worn * 0.5 + px, off);
}

// Stones `size` cm apart of no one shape: how far from the edge of its own `p` is (0 on it), and the number of it
float stones(vec2 p, float size, uint salt, out float who) {
	vec2 q = p / size;
	ivec2 at = ivec2(floor(q));
	float best = 1e9;
	float second = 1e9;
	who = 0.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			ivec2 k = at + ivec2(i, j);
			float own = lcell(k.x, k.y, salt);
			float d = distance(q, vec2(k) + 0.5 + (vec2(own, lcell(k.x, k.y, salt ^ 0x55AAu)) - 0.5) * 0.75);
			if (d < best) {
				second = best;
				best = d;
				who = own;
			} else {
				second = min(second, d);
			}
		}
	}
	return second - best;
}

// The ground people made at `p` laid over `c`, and how much of it there is
float made_ground(vec2 p, float px, float fine, inout vec3 c) {
	vec2 uv = (p * 0.01 - grounds_rect.xy) / max(grounds_rect.zw, vec2(1e-4));
	if (grounds_rect.z <= 0.0 || uv.x <= 0.0 || uv.y <= 0.0 || uv.x >= 1.0 || uv.y >= 1.0) {
		return 0.0;
	}
	float sure = texture(grounds, uv).g;
	if (sure < 0.02) {
		return 0.0;
	}
	// (which it is told only where it is: the nearest pixel that knows)
	int kind = int(texture(grounds_kind, uv).r * 255.0 / 30.0 + 0.5);
	vec2 one = 1.0 / vec2(textureSize(grounds, 0));
	for (int k = 0; k < 4 && kind == 0; k++) {
		kind = int(texture(grounds_kind, uv + one * vec2(k < 2 ? -1.0 : 1.0, (k & 1) == 0 ? -1.0 : 1.0)).r * 255.0 / 30.0 + 0.5);
	}
	bool laid_flat = kind == 3 || kind == 4 || kind == 7;
	float ragged = laid_flat ? 0.06 : 0.75;
	float at_edge = sure + (patches(p, 2.3, px, 141u) * 0.6 + patches(p, 0.6, px, 143u) * 0.4 - 0.5) * ragged;
	float on = smoothstep(0.5 - (laid_flat ? 0.08 : 0.16), 0.5 + (laid_flat ? 0.08 : 0.16), at_edge);
	float stain = patches(p, 4.6, px, 145u) * 0.6 + patches(p, 1.1, px, 147u) * 0.4;
	float grit = patches(p, 0.11, px, 149u);
	vec3 g;
	float who;
	if (kind == 2) {
		float e = stones(p, 0.14, 151u, who);
		float seen = 1.0 - smoothstep(0.05, 0.14, px);
		g = vec3(0.36, 0.33, 0.28) * (0.8 + 0.35 * stain) * mix(1.0, (0.55 + 0.9 * who) * mix(0.45, 1.0, smoothstep(0.0, 0.22, e)), seen);
	} else if (kind == 3) {
		g = vec3(0.34, 0.335, 0.32) * (0.72 + 0.45 * stain) * (0.93 + 0.14 * grit);
		vec2 slab = abs(fract(p / 3.2) - 0.5) * 3.2;
		float joint = smoothstep(0.05 + px, 0.0, 1.6 - max(slab.x, slab.y));
		float tint = lcell(int(floor(p.x / 3.2)), int(floor(p.y / 3.2)), 153u);
		g *= (0.9 + 0.2 * tint) * (1.0 - 0.55 * joint);
	} else if (kind == 4) {
		g = vec3(0.06, 0.06, 0.063) * (0.75 + 0.6 * stain) * (0.8 + 0.4 * grit);
		float e = stones(p + (stain - 0.5) * 1.6, 3.4, 155u, who);
		g *= mix(1.0, 0.5, smoothstep(0.03 + px * 0.3, 0.0, e) * step(0.45, stain)) * (0.85 + 0.3 * step(0.8, who));
	} else if (kind == 5) {
		float e = stones(p, 0.95, 157u, who);
		float seam = smoothstep(0.02, 0.1 + px * 0.6, e);
		g = mix(path * 0.4, vec3(0.3, 0.285, 0.26) * (0.65 + 0.7 * who) * (0.8 + 0.4 * stain), mix(seam, 0.85, smoothstep(0.3, 0.9, px)));
	} else if (kind == 6) {
		float rake = sin((p.x * 0.8 + p.y * 0.6 + (stain - 0.5) * 3.0) * 9.0) * (1.0 - smoothstep(0.06, 0.25, px));
		g = vec3(0.27, 0.19, 0.115) * (0.72 + 0.5 * stain) * (1.0 + 0.08 * rake) * (0.92 + 0.16 * grit);
	} else if (kind == 7) {
		// mown up and down, the grass laid one way and then the other, each blade of it short
		float lay = dot(p, vec2(0.86, 0.51)) / 7.5;
		float stripe = smoothstep(-0.12 - px * 0.1, 0.12 + px * 0.1, sin(lay * 3.14159)) * (1.0 - smoothstep(2.0, 7.0, px));
		float blades = patches(p * vec2(1.0, 2.6), 0.13, px * 2.0, 159u);
		g = mix(vec3(0.05, 0.115, 0.022), vec3(0.085, 0.165, 0.036), stripe) * (0.82 + 0.36 * stain) * (0.8 + 0.4 * blades);
	} else {
		g = mix(path, vec3(0.2, 0.145, 0.095), 0.5) * (0.6 + 0.5 * stain) * (0.8 + 0.4 * fine) * (0.9 + 0.2 * grit);
	}
	c = mix(c, g, on);
	return on;
}

void fragment() {
	vec2 p = wp.xz;
	float px = max(length(dFdx(wp)), length(dFdy(wp)));
	float broad = lnoise(p / broad_size, 41u) * 0.55 + lnoise(p / (broad_size * 0.294) + vec2(3.1), 43u) * 0.45;
	float fine = patches(p, 5.0, px, 47u) * 0.5 + patches(p, 1.3, px, 53u) * 0.3 + patches(p, 0.35, px, 59u) * 0.2;
	vec3 c = mix(ground, ground2, smoothstep(0.3, 0.7, broad));
	c *= 0.82 + 0.36 * fine;
	float slope = length(wn.xz) / max(wn.y, 0.01);
	float away = length(p);
	// the fields
	if (field_size > 0.0 && away < field_to * 1.15 && away > field_from * 0.7) {
		vec2 q = p / field_size;
		ivec2 at = ivec2(floor(q));
		float best = 1e9;
		float second = 1e9;
		ivec2 who = at;
		for (int j = -1; j <= 1; j++) {
			for (int i = -1; i <= 1; i++) {
				ivec2 k = at + ivec2(i, j);
				vec2 o = vec2(k) + 0.5 + (vec2(lcell(k.x, k.y, uint(field_salt)), lcell(k.x, k.y, uint(field_salt) ^ 0x55AAu)) - 0.5)
					* PARCEL_STRAY;
				float d = distance(q, o);
				if (d < best) {
					second = best;
					best = d;
					who = k;
				} else {
					second = min(second, d);
				}
			}
		}
		float own = lcell(who.x, who.y, uint(field_salt) ^ 0x1357u);
		float kind = lcell(who.x, who.y, uint(field_salt) ^ 0x2468u);
		vec2 mid = (vec2(who) + 0.5) * field_size;
		float reach = smoothstep(field_from * 0.8, field_from * 1.1, length(mid)) * (1.0 - smoothstep(field_to * 0.75, field_to, length(mid)));
		float there = step(1.0 - field_share * reach, own) * (1.0 - smoothstep(steep * 0.35, steep * 0.7, slope));
		vec3 f = kind < 0.36 ? field : (kind < 0.7 ? field2 : field3);
		f *= 0.86 + 0.28 * fract(kind * 31.7);
		float a = own * 3.14159 * 7.0;
		// ...some of them worked in strips, each its own crop
		float across = dot(p, vec2(cos(a), sin(a))) / (field_size * 0.17);
		float strip_of = lcell(int(floor(across)), who.x * 31 + who.y, uint(field_salt) ^ 0x3579u);
		vec3 crop = strip_of < 0.36 ? field : (strip_of < 0.7 ? field2 : field3);
		f = mix(f, crop * (0.86 + 0.28 * fract(strip_of * 17.3)), step(0.55, fract(own * 13.7)) * 0.85
			* (1.0 - smoothstep(0.3, 1.0, px / (field_size * 0.17))));
		float row = dot(p, vec2(cos(a), sin(a))) / 0.85;
		f *= 1.0 + (abs(fract(row) - 0.5) * 2.0 - 0.5) * 0.5 * furrows * (1.0 - smoothstep(0.15, 0.6, px / 0.85));
		f *= 0.88 + 0.24 * fine;
		// a strip of the ground left along each field's edge
		float strip = smoothstep(0.012, 0.03, (second - best) * 0.5);
		c = mix(c, f, there * strip);
	}
	float crag = smoothstep(steep * 0.7, steep * 1.15, slope + (fine - 0.5) * 0.3);
	float broken = 0.5;
	if (crag > 0.0) {
		broken = crags(230.0, px, 71u) * 0.45 + crags(75.0, px, 73u) * 0.33 + crags(24.0, px, 79u) * 0.22;
		broken = smoothstep(0.25, 0.75, broken);
	}
	// ...split finely, the more the higher it stands. (a face seen aslant is as fine as it is across, not as it is along)
	float craggy = max(crag, smoothstep(high_from * 0.6, high_from * 1.1, wp.y) * 0.8);
	float cut = 0.42;
	float stands = 0.0;
	float much_split = 0.0;
	float rpx = px;
	if (craggy > 0.02) {
		rpx = sqrt(px * max(min(length(dFdx(wp)), length(dFdy(wp))), px * 0.1));
		float r1 = ridges(30.0, rpx, 111u);
		float r2 = ridges(11.0, rpx, 113u);
		float r3 = ridges(4.2, rpx, 115u);
		float r4 = ridges(1.6, rpx, 117u);
		cut = r1 * 0.3 + r2 * 0.32 + r3 * 0.24 + r4 * 0.14;
		much_split = craggy * mix(0.6, 1.25, smoothstep(0.0, high_from, wp.y));
		stands = r1 * 6.0 + r2 * 3.4;
		// ...and from close by cracked and pitted, its beds lying one on another, each its own hardness and its own gray
		float near_by = craggy * (1.0 - smoothstep(0.12, 0.6, rpx));
		if (near_by > 0.0) {
			float r5 = ridges(0.6, rpx, 119u);
			float r6 = ridges(0.22, rpx, 123u);
			vec2 bed = beds_at(wp);
			cut = mix(cut, cut * 0.45 + r4 * 0.2 + r5 * 0.22 + r6 * 0.13, near_by) * mix(1.0, (0.72 + 0.5 * bed.x) * mix(0.55, 1.0, bed.y), near_by);
			if (rpx < 0.07) {
				vec2 leaf = beds_at(wp * 14.0 + vec3(31.0));
				float shown = near_by * (1.0 - smoothstep(0.02, 0.07, rpx));
				cut *= mix(1.0, (0.45 + 1.1 * shattered(wp, rpx).x) * (0.78 + 0.4 * leaf.x) * mix(0.6, 1.0, leaf.y), shown);
			}
		}
	}
	vec3 face = rock * (0.7 + 0.6 * fine) * (0.5 + 0.8 * broken) * (0.42 + 1.35 * cut);
	vec4 hole = vec4(0.0);
	if (pores > 0.0 && crag > 0.0) {
		// (three sizes, each gone where a pixel is larger than its holes)
		float size = 42.0;
		for (uint k = 0u; k < 3u; k++) {
			vec4 one = holes_at(wp, size, 211u + k * 17u) * (1.0 - smoothstep(0.1, 0.35, px / size));
			hole = one.w > hole.w ? one : hole;
			size *= 0.34;
		}
		vec3 paste = rock * (0.86 + 0.28 * fine) * (0.86 + 0.28 * broken) * mix(1.0, 0.34, smoothstep(0.0, 0.55, hole.w));
		face = mix(face, paste, min(pores * 2.0, 1.0));
		craggy *= 1.0 - min(pores * 2.0, 1.0);
		much_split *= 1.0 - min(pores * 2.0, 1.0);
	}
	c = mix(c, face, crag);
	// (snow lies where it can: on ledges, and off the faces that are sheer)
	float up = smoothstep(high_from * 0.85, high_from * 1.2, wp.y + (broad - 0.5) * high_from * 0.35)
		* (1.0 - crag * 0.95 * smoothstep(0.75, 0.3, broken));
	// (...and in the hollows between ridges, the rock showing along them)
	up *= 1.0 - craggy * 0.92 * smoothstep(0.36, 0.5, cut + (slope - steep) * 0.05);
	c = mix(c, high * (0.7 + 0.2 * fine + 0.25 * (1.0 - cut)), up);
	// what grows on open ground no one mows: rank and dark where it is gathered (the undergrowth, the trees and bushes stand there
	// too), short turf between, and no hard edge from one to the other
	float rise = 0.0;
	if (lush > 0.0) {
		float open = (1.0 - crag) * (1.0 - up);
		float thick = gathered_at(p, gather).x;
		vec3 rank = mix(c, growth * (0.75 + 0.5 * fine), 0.8);
		c = mix(c, rank, smoothstep(0.0, 0.9, thick + (fine - 0.5) * 0.5) * lush * open);
		// (dry on the open ground, a shade at a time: one color, more and less of it)
		float dry = (1.0 - thick) * smoothstep(0.35, 0.8, patches(p, 19.0, px, 83u) * 0.6 + patches(p, 6.0, px, 85u) * 0.4);
		c = mix(c, c * vec3(1.22, 1.1, 0.8), dry * lush * open);
		// ...and from close by its blades, laid every way, and here and there the earth between them, where little grows
		float close = 1.0 - smoothstep(0.04, 0.3, px);
		if (close > 0.0) {
			float lay = lnoise(p / 3.7, 87u) * 6.2832;
			vec2 along = vec2(cos(lay), sin(lay));
			vec2 q = vec2(dot(p, along), dot(p, vec2(-along.y, along.x)));
			float blades = patches(q * vec2(1.0, 4.5), 0.42, px * 3.0, 89u) * 0.55 + patches(q * vec2(1.0, 4.0), 0.16, px * 3.0, 99u) * 0.45;
			c *= mix(1.0, 0.62 + 0.76 * blades, close * open);
			float bare = smoothstep(0.7, 0.86, patches(p, 2.3, px, 103u) * 0.6 + patches(p, 0.6, px, 107u) * 0.4) * (1.0 - thick);
			c = mix(c, mix(litter, path, 0.35) * (0.6 + 0.8 * blades), bare * close * 0.5 * open);
		}
		rise = lush * (1.0 - crag) * mix(0.45, 1.0, thick);
	}
	if (grain > 0.0 && px < 0.6) {
		// crumbs lying in finer crumbs, each its own shade, dark between them
		float who;
		float bits = 0.0;
		vec2 q = p + (vec2(lnoise(p / 0.9, 171u), lnoise(p / 0.9, 173u)) - 0.5) * 0.12;
		float size = 0.62;
		float left = 1.0;
		for (uint k = 0u; k < 8u; k++) {
			// (one far larger than the frame is one shade over it all: let go)
			float seen = (1.0 - smoothstep(0.12, 0.45, px / size)) * smoothstep(0.0006, 0.002, px / size);
			if (seen > 0.0) {
				float e = stones(q, size, 175u + k * 2u, who);
				bits += ((0.5 + 0.8 * who) * mix(0.35, 1.0, smoothstep(0.0, 0.3, e)) - 0.85) * seen * left;
			}
			left *= k < 2u ? 0.75 : 0.95;
			size *= 0.27;
		}
		c *= clamp(1.0 + bits * grain, 0.2, 1.8);
		// ...and from closer than a hair is wide, what it is made of: grains of more than one color
		float close_by = 1.0 - smoothstep(0.0006, 0.004, px);
		if (close_by > 0.0) {
			c = mix(c, rock * (0.5 + 0.7 * patches(p, 0.02, px, 221u)), smoothstep(0.53, 0.64, crumbled(p, 0.05, px, 223u)) * 0.42 * close_by * grain);
			c = mix(c, ground2 * 1.6, smoothstep(0.54, 0.66, crumbled(p, 0.008, px, 235u)) * 0.45 * close_by * grain);
		}
	}
	// the shade under what stands close, and what has fallen there
	if (shade_under > 0.0 && cover_rect.z > 0.0) {
		vec2 uv = (p * 0.01 - cover_rect.xy) / cover_rect.zw;
		if (uv.x > 0.0 && uv.y > 0.0 && uv.x < 1.0 && uv.y < 1.0) {
			// (gone toward the picture's edge, sooner in one patch and later in the next: no line where it ends)
			vec2 in_by = min(uv, 1.0 - uv);
			float much = texture(cover, uv).r * smoothstep(0.0, 0.16, min(in_by.x, in_by.y) - 0.07 * patches(p, 46.0, px, 137u));
			c = mix(c, litter * (0.65 + 0.7 * fine), clamp(much * 1.1, 0.0, 0.85) * shade_under);
			AO = 1.0 - 0.55 * much * shade_under;
		}
	}
	if (wet) {
		// (bare and dark where the water has been)
		float over = wp.y - texelFetch(show_state, ivec2(2, 0), 0).z * 100.0 + (fine - 0.5) * 1.4;
		c = mix(c, shore * (0.6 + 0.5 * fine) * mix(0.55, 1.0, smoothstep(-0.2, 1.2, over)), 1.0 - smoothstep(1.0, 3.2, over));
	}
	// what people made of it round what they built
	if (grounds_rect.z > 0.0 && trodden > 0.0) {
		vec3 with = c;
		float made = made_ground(p, px, fine, with) * (1.0 - smoothstep(0.1, 0.6, crag)) * trodden;
		c = mix(c, with, made > 0.0 ? smoothstep(0.0, 0.5, made) : 0.0);
		rise *= 1.0 - made;
	}
	// the lanes, over it all
	float at_edge;
	float on = trodden * lane_at(p, fine, px, at_edge) * (1.0 - smoothstep(0.1, 0.6, crag)) * (1.0 - smoothstep(0.55, 0.9, slope));
	if (on > 0.0) {
		vec3 earth = path * (0.72 + 0.5 * fine) * (0.85 + 0.3 * patches(p, 0.5, px, 97u));
		c = mix(c, earth, on * mix(1.0, 0.82, worn));
		rise *= 1.0 - on * 0.7;
	}
	if (rise > 0.0 && px < 1.2) {
		// its roughness catches the light
		float e = max(px, 0.018);
		float h = rough_of(p, px);
		vec2 g = vec2(rough_of(p + vec2(e, 0.0), px) - h, rough_of(p + vec2(0.0, e), px) - h) / e;
		vec3 n = normalize(wn - vec3(g.x, 0.0, g.y) * rise * 0.9);
		NORMAL = normalize(mat3(VIEW_MATRIX) * laid(n));
	}
	if (grain > 0.0 && px < 0.6) {
		float e = max(px * (px < 0.002 ? 2.0 : 1.0), min(0.006, px * 3.0));
		float h = grit_of(p, px);
		vec2 g = vec2(grit_of(p + vec2(e, 0.0), px) - h, grit_of(p + vec2(0.0, e), px) - h) / e;
		vec3 n = normalize(wn - vec3(g.x, 0.0, g.y) * grain * (1.0 - crag) * 1.2);
		NORMAL = normalize(mat3(VIEW_MATRIX) * laid(n));
	}
	if (crag > 0.02) {
		vec3 n = normalize(wn + (vec3(crags(40.0, px, 101u), 0.5, crags(40.0, px, 103u)) - 0.5) * 1.1 * crag
			+ (vec3(crags(11.0, px, 105u), 0.5, crags(11.0, px, 107u)) - 0.5) * 0.7 * crag);
		// (a porous face is smooth, and bends in at each hole)
		float smooth_by = min(pores * 2.0, 1.0);
		n = normalize(mix(n, normalize(wn - hole.xyz * smoothstep(0.0, 0.2, hole.w) * 1.4), smooth_by));
		NORMAL = normalize(mat3(VIEW_MATRIX) * laid(n));
	}
	if (craggy > 0.02) {
		// its ridges catch the light: how high they stand, as it changes from pixel to pixel
		vec3 a = dFdx(VERTEX) * 100.0;
		vec3 b = dFdy(VERTEX) * 100.0;
		vec3 s = cross(b, NORMAL);
		vec3 t = cross(NORMAL, a);
		float det = dot(a, s);
		// (what is finer is read where the next pixel is, for each pixel by itself: a difference shared by four shows as squares)
		float here = split_at(wp, rpx);
		float across = (dFdx(stands) + split_at(wp + dFdx(wp), rpx) - here) * much_split;
		float down = (dFdy(stands) + split_at(wp + dFdy(wp), rpx) - here) * much_split;
		vec3 g = sign(det) * (across * s + down * t);
		NORMAL = normalize(max(abs(det), 1e-6) * NORMAL - clamp(g, vec3(-2.5 * abs(det)), vec3(2.5 * abs(det))));
	}
	// (trodden off the lanes)
	ALBEDO = climed(clouded(c, wp * 0.01), at_w, clamp(1.0 - slope * 0.55, 0.0, 1.0) * (1.0 - 0.45 * on) - crag * 0.25);
	ROUGHNESS = 1.0;
	SPECULAR = 0.12;
}
