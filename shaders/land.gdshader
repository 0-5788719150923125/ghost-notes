// The land a distribution stands on, painted ([Landform] `paint`): the ground mottled in broad patches, rock where it is steep, its
// heights their own color, the lanes worn through it and a patchwork of fields - each read by where a point is in the world, so
// none of it repeats or ends at a tile's edge. The fields are the same patchwork `Layouts` lays its hedges along ([Tiles]
// `parcel`), both in whole numbers. What is finer than a pixel is left out: the far land is its colors alone.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://shaders/whole_hash.gdshaderinc"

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
const float PARCEL_STRAY = 0.7;

varying vec3 wp;     // cm
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz * 100.0;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

// Noise about `size` cm across, fading to its middle where a pixel is larger than it.
float patches(vec2 p, float size, float px, uint salt) {
	return mix(lnoise(p / size, salt), 0.5, smoothstep(0.25, 0.9, px / size));
}

// Rock about `size` cm across as it is broken: read across and up a face, never from above, which would smear it down a cliff.
float crags(float size, float px, uint salt) {
	float side = abs(wn.x) / max(abs(wn.x) + abs(wn.z), 0.001);
	vec2 lean = vec2(0.0, wp.y * 0.6 + wp.x * 0.35 + wp.z * 0.2);
	return mix(patches(vec2(wp.x, 0.0) + lean, size, px, salt), patches(vec2(wp.z, 0.0) + lean, size, px, salt ^ 0x77u), side);
}

void fragment() {
	vec2 p = wp.xz;
	float px = max(length(dFdx(wp)), length(dFdy(wp)));
	float broad = lnoise(p / 160.0, 41u) * 0.55 + lnoise(p / 47.0 + vec2(3.1), 43u) * 0.45;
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
	c = mix(c, rock * (0.7 + 0.6 * fine) * (0.5 + 0.8 * broken), crag);
	// (snow lies where it can: on ledges, and off the faces that are sheer)
	float up = smoothstep(high_from * 0.85, high_from * 1.2, wp.y + (broad - 0.5) * high_from * 0.35)
		* (1.0 - crag * 0.95 * smoothstep(0.75, 0.3, broken));
	c = mix(c, high * (0.9 + 0.15 * fine), up);
	// the lanes, over it all
	if (lanes_rect.z > 0.0) {
		vec2 uv = (p * 0.01 - lanes_rect.xy) / lanes_rect.zw;
		if (uv.x > 0.0 && uv.y > 0.0 && uv.x < 1.0 && uv.y < 1.0) {
			float off = texture(lanes, uv).r + (fine - 0.5) * 2.2 * worn + (patches(p, 2.6, px, 61u) - 0.5) * 1.1 * worn;
			float on = 1.0 - smoothstep(-0.25 - px, 0.15 + worn * 0.5 + px, off);
			vec3 earth = path * (0.78 + 0.42 * fine);
			c = mix(c, earth, on * mix(1.0, 0.82, worn));
		}
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.12;
}
