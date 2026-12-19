// The land a distribution stands on, painted ([Landform] `paint`): the ground mottled in broad patches, rock where it is steep, its
// heights their own color, the lanes worn through it and a patchwork of fields - each read by where a point is in the world, so
// none of it repeats or ends at a tile's edge. The fields are the same patchwork `Layouts` lays its hedges along ([Tiles]
// `parcel`), both in whole numbers. What is finer than a pixel is left out: the far land is its colors alone.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://shaders/whole_hash.gdshaderinc"
#include "res://shaders/show_state.gdshaderinc"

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
float ridges(float size, float px, uint salt) {
	float n = 1.0 - abs(crags(size, 0.0, salt) * 2.0 - 1.0);
	return mix(n * n, 0.42, smoothstep(0.3, 0.95, px / size));
}

// How high a rough ground stands here (cm), for its light: tussocks and clods, finer as it is seen nearer.
float rough_of(vec2 p, float px) {
	return patches(p, 2.4, px, 91u) * 0.9 + patches(p, 0.8, px, 93u) * 0.4 + patches(p, 0.27, px, 95u) * 0.16
		+ (px < 0.1 ? patches(p, 0.09, px, 96u) * 0.06 + patches(p, 0.035, px, 98u) * 0.022 : 0.0);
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
	if (craggy > 0.02) {
		float rpx = sqrt(px * max(min(length(dFdx(wp)), length(dFdy(wp))), px * 0.1));
		float r1 = ridges(30.0, rpx, 111u);
		float r2 = ridges(11.0, rpx, 113u);
		float r3 = ridges(4.2, rpx, 115u);
		float r4 = ridges(1.6, rpx, 117u);
		cut = r1 * 0.3 + r2 * 0.32 + r3 * 0.24 + r4 * 0.14;
		stands = (r1 * 6.0 + r2 * 3.4 + r3 * 1.5 + r4 * 0.6) * craggy * mix(0.6, 1.25, smoothstep(0.0, high_from, wp.y));
	}
	c = mix(c, rock * (0.7 + 0.6 * fine) * (0.5 + 0.8 * broken) * (0.42 + 1.35 * cut), crag);
	// (snow lies where it can: on ledges, and off the faces that are sheer)
	float up = smoothstep(high_from * 0.85, high_from * 1.2, wp.y + (broad - 0.5) * high_from * 0.35)
		* (1.0 - crag * 0.95 * smoothstep(0.75, 0.3, broken));
	// (...and in the hollows between ridges, the rock showing along them)
	up *= 1.0 - craggy * 0.92 * smoothstep(0.36, 0.5, cut + (slope - steep) * 0.05);
	c = mix(c, high * (0.7 + 0.2 * fine + 0.25 * (1.0 - cut)), up);
	// what grows on open ground no one mows: darker clumps of it, thicker where it is broad
	float rise = 0.0;
	if (lush > 0.0) {
		float clump = smoothstep(0.42, 0.75, patches(p, 11.0, px, 83u) * 0.6 + patches(p, 3.1, px, 85u) * 0.4 + (broad - 0.5) * 0.5);
		c = mix(c, growth * (0.7 + 0.6 * fine), clump * lush * 0.8 * (1.0 - crag) * (1.0 - up));
		// ...and seen from close by, the bare earth between what stands on it, crumbled and stony
		float close = 1.0 - smoothstep(0.05, 0.22, px);
		if (close > 0.0) {
			float bare = smoothstep(0.5, 0.68, patches(p, 1.7, px, 87u) * 0.55 + patches(p, 0.45, px, 89u) * 0.45);
			float crumb = patches(p, 0.12, px, 99u) * 0.6 + patches(p, 0.04, px, 103u) * 0.4;
			vec3 soil = mix(litter, path, 0.35) * (0.55 + 0.9 * crumb);
			c *= mix(1.0, 0.72 + 0.56 * crumb, close);
			c = mix(c, soil, bare * close * 0.75 * (1.0 - crag) * (1.0 - up));
		}
		rise = lush * (1.0 - crag);
	}
	// the shade under what stands close, and what has fallen there
	if (shade_under > 0.0 && cover_rect.z > 0.0) {
		vec2 uv = (p * 0.01 - cover_rect.xy) / cover_rect.zw;
		if (uv.x > 0.0 && uv.y > 0.0 && uv.x < 1.0 && uv.y < 1.0) {
			float much = texture(cover, uv).r;
			c = mix(c, litter * (0.65 + 0.7 * fine), clamp(much * 1.1, 0.0, 0.85) * shade_under);
			AO = 1.0 - 0.55 * much * shade_under;
		}
	}
	if (wet) {
		// (bare and dark where the water has been)
		float over = wp.y - texelFetch(show_state, ivec2(2, 0), 0).z * 100.0 + (fine - 0.5) * 1.4;
		c = mix(c, shore * (0.6 + 0.5 * fine) * mix(0.55, 1.0, smoothstep(-0.2, 1.2, over)), 1.0 - smoothstep(1.0, 3.2, over));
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
	if (crag > 0.02) {
		vec3 n = normalize(wn + (vec3(crags(40.0, px, 101u), 0.5, crags(40.0, px, 103u)) - 0.5) * 1.1 * crag
			+ (vec3(crags(11.0, px, 105u), 0.5, crags(11.0, px, 107u)) - 0.5) * 0.7 * crag);
		NORMAL = normalize(mat3(VIEW_MATRIX) * laid(n));
	}
	if (craggy > 0.02) {
		// its ridges catch the light: how high they stand, as it changes from pixel to pixel
		vec3 a = dFdx(VERTEX) * 100.0;
		vec3 b = dFdy(VERTEX) * 100.0;
		vec3 s = cross(b, NORMAL);
		vec3 t = cross(NORMAL, a);
		float det = dot(a, s);
		vec3 g = sign(det) * (dFdx(stands) * s + dFdy(stands) * t);
		NORMAL = normalize(max(abs(det), 1e-6) * NORMAL - clamp(g, vec3(-2.5 * abs(det)), vec3(2.5 * abs(det))));
	}
	// (trodden off the lanes)
	ALBEDO = climed(clouded(c, wp * 0.01), at_w, clamp(1.0 - slope * 0.55, 0.0, 1.0) * (1.0 - 0.45 * on) - crag * 0.25);
	ROUGHNESS = 1.0;
	SPECULAR = 0.12;
}
