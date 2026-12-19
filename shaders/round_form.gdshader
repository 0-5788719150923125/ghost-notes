// The face of a round form ([RoundForm]): rock, wood, laid blocks, or a ball that is a whole world with its seas, lands and clouds.
// What it is read by lies in the space of the form, so nothing is drawn out along it and there is no seam where its round closes. A
// place an opening has taken is left out: UV2's first number is how far it is from one (cm).
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://shaders/whole_hash.gdshaderinc"
#include "res://shaders/show_state.gdshaderinc"

uniform vec3 color : source_color = vec3(0.42, 0.36, 0.31);
uniform vec3 color2 : source_color = vec3(0.23, 0.2, 0.17);
uniform vec4 top : source_color = vec4(0.0);     // a: whether anything lies on it
uniform vec4 sea : source_color = vec4(0.0);     // a: whether it is a world seen whole
uniform float streaks = 0.4;
uniform float block = 0.0;       // cm
uniform float polish = 0.1;
uniform float glow = 0.0;
uniform float lump = 40.0;       // cm
uniform float around = 100.0;    // how far round it is, UV's first number over its whole round (cm)
uniform float hollow = 0.0;

varying vec3 at_w;

void vertex() {
	at_w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float deep_noise(vec3 p, uint salt) {
	float z = floor(p.y);
	float f = p.y - z;
	f = f * f * (3.0 - 2.0 * f);
	return mix(lnoise(p.xz, salt ^ lhash(uint(int(z)))), lnoise(p.xz, salt ^ lhash(uint(int(z) + 1))), f);
}

// Noise at `p`, each octave only as fine as a pixel `px` shows it: -0.5 to 0.5.
float rough_at(vec3 p, float wide, float px, uint salt) {
	float s = 0.0;
	float k = 0.5;
	for (int i = 0; i < 5; i++) {
		s += (deep_noise(p / wide, salt + uint(i) * 3u) - 0.5) * k * (1.0 - smoothstep(0.3, 1.0, px / wide));
		p = p.zxy + vec3(3.1, 7.7, 1.9) * wide;
		wide *= 0.45;
		k *= 0.6;
	}
	return s;
}

void fragment() {
	if (UV2.x < 0.0) {
		discard;
	}
	vec3 wp = at_w * 100.0;
	float px = max(length(dFdx(wp)), length(dFdy(wp)));
	vec3 up_n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	if (sea.a > 0.5) {
		vec3 d = up_n;
		float grain = px / max(around, 1.0) * 40.0;
		float warp = rough_at(d * 10.0, 7.0, grain, 401u);
		float land = rough_at(d * 10.0 + warp * 3.0, 9.0, grain, 431u) + 0.02;
		float shore = smoothstep(0.0, 0.012, land);
		float dry = smoothstep(-0.12, 0.16, rough_at(d * 10.0, 5.0, grain, 467u));
		vec3 c = mix(sea.rgb * mix(1.0, 1.9, smoothstep(-0.07, 0.0, land)), mix(color, color2, dry) * (0.8 + 1.2 * land), shore);
		float ice = smoothstep(0.86, 0.9, abs(d.y) + land * 0.25);
		c = mix(c, top.a > 0.5 ? top.rgb : vec3(0.9), ice);
		vec3 q = d * 10.0 + vec3(warp * 8.0, 0.0, warp * -6.0) + vec3(show_clock() * 0.004, 0.0, 0.0);
		float cloud = smoothstep(0.03, 0.2, rough_at(q * vec3(1.0, 2.2, 1.0), 8.0, grain, 499u));
		c = mix(c, vec3(0.94), cloud * 0.9);
		ALBEDO = c;
		ROUGHNESS = mix(mix(0.28, 0.9, shore), 1.0, max(cloud, ice));
		SPECULAR = 0.35;
	} else {
		float a = UV.x / max(around, 1.0) * TAU;
		float r = around / TAU;
		// along its length: long grain, read on the round itself so it closes
		vec3 g = vec3(cos(a) * r, UV.y * 0.09, sin(a) * r);
		float bump = rough_at(wp, max(lump * 0.5, 2.0), px, 211u);
		float grain = rough_at(g + bump * 5.0, max(lump * 0.14, 0.8), px, 251u);
		float s = mix(bump, grain, streaks);
		vec3 c = mix(color2, color, clamp(0.62 + s * 2.2, 0.0, 1.0)) * (0.86 + 0.5 * bump);
		float stands = s * mix(10.0, 5.0, streaks);
		if (block > 0.0) {
			float row_h = block * 0.5;
			float row = floor(UV.y / row_h);
			float many = max(round(around / block), 3.0);
			float x = UV.x / around * many + 0.5 * mod(row, 2.0);
			float cell = mod(floor(x), many);
			vec2 edge = min(vec2(fract(x), fract(UV.y / row_h)), 1.0 - vec2(fract(x), fract(UV.y / row_h)))
				* vec2(around / many, row_h);
			float joint = smoothstep(block * 0.015, block * 0.04, min(edge.x, edge.y));
			float seen = 1.0 - smoothstep(0.02, 0.12, px / block);
			float own = lcell(int(cell), int(row), 311u);
			c *= mix(1.0, (0.72 + 0.56 * own), seen * 0.8);
			c = mix(c, color2 * 0.6, (1.0 - joint) * seen);
			stands = stands * 0.4 + (joint * block * 0.05 + own * block * 0.02) * seen;
		}
		if (top.a > 0.5) {
			float lies = smoothstep(0.42, 0.72, up_n.y + bump * 0.9 + grain * 0.5);
			c = mix(c, top.rgb * (0.75 + 0.9 * (rough_at(wp, 3.0, px, 283u) + 0.3)), lies);
		}
		// (its edge at an opening is worn and darker)
		c *= mix(0.55, 1.0, smoothstep(0.0, max(lump * 0.06, 0.5), UV2.x));
		if (px < lump * 0.25) {
			vec3 da = dFdx(VERTEX) * 100.0;
			vec3 db = dFdy(VERTEX) * 100.0;
			vec3 q = cross(db, NORMAL);
			vec3 t = cross(NORMAL, da);
			float det = dot(da, q);
			vec3 grad = sign(det) * (dFdx(stands) * q + dFdy(stands) * t);
			NORMAL = normalize(max(abs(det), 1e-6) * NORMAL - clamp(grad, vec3(-1.5 * abs(det)), vec3(1.5 * abs(det))));
		}
		ALBEDO = hollow > 0.5 ? c : climed(clouded(c, at_w), at_w, 0.0);
		ROUGHNESS = clamp(1.0 - polish * (0.9 - 0.8 * clamp(s + 0.3, 0.0, 1.0)), 0.06, 1.0);
		SPECULAR = mix(0.2, 0.5, polish);
		EMISSION = c * glow;
	}
}
