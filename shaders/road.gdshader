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
		float left = marks * (0.55 + 0.45 * smoothstep(0.25, 0.6, worn)) * (1.0 - smoothstep(0.0, 0.5, COLOR.g));
		c = mix(c, mark_color, m * left);
	}
	c *= 1.0 - 0.5 * joint;
	NORMAL = normalize(n + vec3(0.0, -0.25, 0.0) * joint * fine);
	ALBEDO = climed(clouded(c, wp * 0.01), wp * 0.01, paved ? 0.9 : 0.6);
	ROUGHNESS = mix(0.62, 0.9, worn);
	SPECULAR = 0.35;
}
