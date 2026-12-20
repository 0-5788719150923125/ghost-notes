shader_type spatial;
render_mode cull_disabled;

// A road's surface ([RoadStrips]): UV is how far a place is from its middle and along it (cm), UV2.x half its width, COLOR.r 1 on the
// kerb and the pavement, COLOR.g how far into another road that crosses it, where it has no lines of its own. Its stones are laid by
// where they are in the world, so two roads that cross are paved as one.
#include "res://shaders/whole_hash.gdshaderinc"
#include "res://shaders/show_state.gdshaderinc"

uniform vec3 color : source_color = vec3(0.4);
uniform vec3 edge_color : source_color = vec3(0.6);
uniform vec3 mark_color : source_color = vec3(0.85);
uniform float lane = 1.2;
uniform float park = 1.1;
uniform float stone = 0.32;
uniform float marks = 0.7;
// How far gone it is from courses of stone to broken rock: ruts where wheels go, holes with earth in them, grass creeping in
uniform float rough = 0.0;

varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz * 100.0;
}

// Courses of stones `size` long: how much of a joint is here, and the stone's own number
vec2 stones(vec2 p, vec2 size, float px) {
	vec2 q = p / size;
	q.x += 0.5 * mod(floor(q.y), 2.0) + 0.17 * lcell(int(floor(q.y)), 7, 5u);
	vec2 f = abs(fract(q) - 0.5) * 2.0;
	float edge = max((f.x - 1.0) * size.x, (f.y - 1.0) * size.y) * 0.5 + 0.035;
	float joint = smoothstep(-px * 0.7, px * 0.7 + 0.015, edge) * (1.0 - smoothstep(0.25, 0.8, px / size.y));
	return vec2(joint, lcell(int(floor(q.x)), int(floor(q.y)), 11u));
}

float line_at(float d, float w, float px) {
	return (1.0 - smoothstep(w * 0.5 - px * 0.5, w * 0.5 + px * 0.5, abs(d))) * min(1.0, w / max(px, 1e-4) + 0.25);
}

// Rocks `size` cm across of no one shape, broken and fallen together: how high `p` stands on its own (0 in the cracks), which it is
vec2 rubble(vec2 p, float size, uint salt) {
	p += (vec2(lnoise(p / size * 1.7, salt + 1u), lnoise(p / size * 1.7, salt + 2u)) - 0.5) * size * 0.5;
	vec2 q = p / size;
	ivec2 at = ivec2(floor(q));
	float best = 1e9;
	float second = 1e9;
	float who = 0.0;
	vec2 to = vec2(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			ivec2 k = at + ivec2(i, j);
			float own = lcell(k.x, k.y, salt);
			vec2 o = q - vec2(k) - 0.5 - (vec2(own, lcell(k.x, k.y, salt ^ 0x55AAu)) - 0.5) * 0.85;
			float d = dot(o, o);
			if (d < best) {
				second = best;
				best = d;
				who = own;
				to = o;
			} else {
				second = min(second, d);
			}
		}
	}
	// (a flat top, tilted its own way, its sides steep down to the crack)
	float edge = smoothstep(0.02, 0.3, sqrt(second) - sqrt(best));
	float tilt = dot(to, vec2(fract(who * 17.3), fract(who * 41.7)) - 0.5) * 1.3;
	return vec2(edge * (0.55 + 0.45 * fract(who * 7.9) + tilt), who);
}

// How deep the wheels have worn it `off` its middle, 0 to 1, and the holes in it
float rutted(vec2 p, float off, float half_wide, bool crosses) {
	float at = fract(off / lane + (lnoise(p / 17.0, 31u) - 0.5) * 0.35);
	float rut = smoothstep(0.2, 0.02, abs(abs(at - 0.5) - 0.24)) * step(off, half_wide - park * 0.5) * (crosses ? 0.3 : 1.0);
	float hole = smoothstep(0.66, 0.8, lnoise(p / 2.6, 33u) * 0.72 + lnoise(p / 0.8, 35u) * 0.28);
	return clamp(rut * 0.55 + hole, 0.0, 1.0);
}

// How high the rough road stands at `p` (cm), finer and finer as it is come to
float stands_at(vec2 p, float off, float half_wide, bool crosses, float px, out vec2 big, out vec2 small_one) {
	big = rubble(p, 0.62, 41u);
	small_one = rubble(p, 0.2, 43u);
	float deep = rutted(p, off, half_wide, crosses);
	float h = big.x * 0.17 * (1.0 - smoothstep(0.2, 0.6, px)) + small_one.x * 0.055 * (1.0 - smoothstep(0.07, 0.2, px));
	h += lnoise(p / 0.07, 45u) * 0.014 * (1.0 - smoothstep(0.02, 0.07, px));
	return h * (1.0 - 0.6 * deep) - deep * 0.2 + lnoise(p / 3.4, 47u) * 0.5;
}

void fragment() {
	float px = max(length(dFdx(wp)), length(dFdy(wp)));
	vec3 n = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));
	n = dot(n, VIEW) < 0.0 ? -n : n;
	bool paved = COLOR.r > 0.5;
	float worn = lnoise(wp.xz / 9.0, 21u) * 0.6 + lnoise(wp.xz / 2.3, 23u) * 0.4;
	vec3 c = paved ? edge_color : color;
	float fine = 1.0 - smoothstep(0.1, 0.5, px);
	float joint = 0.0;
	if (stone > 0.0) {
		vec2 s = paved ? stones(vec2(UV.y, UV.x), vec2(stone * 2.6, stone * 1.5), px)
			: stones(mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * wp.xz, vec2(stone, stone * 0.62), px);
		joint = s.x;
		c *= mix(1.0, 0.78 + 0.44 * s.y, fine * 0.8);
	}
	c *= 0.8 + 0.4 * worn;
	float half_wide = UV2.x;
	float off = abs(UV.x);
	if (!paved) {
		// worn smooth and darker where wheels go, dirt gathered along the kerb
		float at = fract(off / lane);
		float wheel = smoothstep(0.16, 0.0, abs(abs(at - 0.5) - 0.24)) * step(off, half_wide - park);
		c *= 1.0 - 0.16 * wheel * (1.0 - COLOR.g);
		c *= mix(1.0, 0.68, smoothstep(0.7, 0.0, half_wide - off) * (1.0 - COLOR.g));
		// its lines: a double one down the middle, broken ones between lanes, one along where cars stand, with its bays
		float count = max(1.0, floor((half_wide - park) / lane + 0.05));
		float m = line_at(off - 0.07, 0.06, px);
		float k = round(off / lane);
		if (k >= 1.0 && k < count - 0.5) {
			m = max(m, line_at(off - k * lane, 0.07, px) * smoothstep(0.02, -0.02, abs(fract(UV.y / 3.6) - 0.5) - 0.22));
		}
		if (park > 0.0) {
			float bay = half_wide - park;
			m = max(m, line_at(off - bay, 0.06, px));
			m = max(m, line_at((fract(UV.y / 4.0) - 0.5) * 4.0, 0.06, px) * step(bay, off));
		}
		if (rough > 0.0) {
			vec2 p = wp.xz;
			vec2 big;
			vec2 small_one;
			bool crosses = COLOR.g > 0.3;
			float h = stands_at(p, off, half_wide, crosses, px, big, small_one);
			float deep = rutted(p, off, half_wide, crosses);
			float big_seen = 1.0 - smoothstep(0.25, 0.7, px);
			float small_seen = 1.0 - smoothstep(0.08, 0.22, px);
			// (from far above it is blotched still: pale where the rock is swept bare, dark where earth has gathered)
			float blotch = lnoise(p / 5.2, 49u) * 0.5 + lnoise(p / 1.5, 51u) * 0.3 + lnoise(p / 15.0, 53u) * 0.2;
			vec3 rock = color * mix(1.0, 0.5 + 1.0 * big.y, big_seen) * mix(1.0, 0.7 + 0.6 * small_one.y, small_seen) * (0.62 + 0.8 * blotch);
			vec3 earth = vec3(0.15, 0.105, 0.065) * (0.65 + 0.7 * blotch);
			float cracks = (1.0 - smoothstep(0.05, 0.3, big.x)) * big_seen * 0.85 + (1.0 - big_seen) * 0.3;
			vec3 r = mix(rock, earth, clamp(max(cracks, smoothstep(0.25, 0.7, deep + (blotch - 0.5) * 0.8)), 0.0, 1.0));
			// grass in from the sides, and down the middle where no wheel goes
			float grown = smoothstep(0.85, 0.1, half_wide - off + (blotch - 0.5) * 2.2)
				+ 0.55 * smoothstep(0.3, 0.05, off) * smoothstep(0.45, 0.7, lnoise(p / 2.1, 55u));
			vec3 turf = vec3(0.062, 0.075, 0.026) * (0.6 + 0.9 * lnoise(p / 0.16, 57u));
			r = mix(r, turf, clamp(grown, 0.0, 1.0) * (0.45 + 0.55 * (1.0 - big.x * big_seen)) * (1.0 - COLOR.g));
			c = mix(c, r, smoothstep(0.0, 0.4, rough));
			joint *= 1.0 - smoothstep(0.0, 0.3, rough);
			// what stands of it catches the light
			float e = max(px, 0.012);
			vec2 a;
			vec2 b;
			float hx = stands_at(p + vec2(e, 0.0), off, half_wide, crosses, px, a, b) - h;
			float hz = stands_at(p + vec2(0.0, e), off, half_wide, crosses, px, a, b) - h;
			vec3 up = normalize(vec3(-hx / e, 1.0, -hz / e) * vec3(rough * 1.7, 1.0, rough * 1.7));
			n = normalize(n + mat3(VIEW_MATRIX) * (up - vec3(0.0, 1.0, 0.0)));
			AO = mix(1.0, 0.55 + 0.45 * clamp(big.x * 1.6, 0.0, 1.0), rough * big_seen);
			worn = mix(worn, 1.0, rough);
		}
		float left = marks * (1.0 - smoothstep(0.15, 0.6, rough)) * (0.55 + 0.45 * smoothstep(0.25, 0.6, worn)) * (1.0 - smoothstep(0.0, 0.5, COLOR.g));
		c = mix(c, mark_color, m * left);
	}
	c *= 1.0 - 0.5 * joint;
	NORMAL = normalize(n + vec3(0.0, -0.25, 0.0) * joint * fine);
	ALBEDO = climed(clouded(c, wp * 0.01), wp * 0.01, paved ? 0.9 : 0.6);
	ROUGHNESS = mix(0.62, 0.9, worn);
	SPECULAR = 0.35;
}
