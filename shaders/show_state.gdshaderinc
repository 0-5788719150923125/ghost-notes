// What a whole scene of copies is told of the moment, once a frame for all of it ([ShowState]): a picture nine pixels wide that
// every material of the scene reads - the show's clock, the clouds whose shadows drift over the land, and the wind. One picture written a
// frame, however many materials there are. Black (none handed): no clock, no clouds. Include it after whole_hash.gdshaderinc.
//   0: the clock (s), how dark a cloud's shadow is, how much of the sky they cover, how soft their edges are
//   1: how far they have drifted (x, z, in shadows), how far the sun's slant carries one aside for each meter of height (x, z)
//   2: how far across one is (m), which clouds (a whole number), how high the land's water lies (m), how much of the show is gone
//   3: the wind (its way over the ground, x and z, as long as it blows hard: 0 to 1), 1 where a scene has one (cloth_wind.gdshaderinc)
//   4: how far each of four bells has swung (rad)
//   5: how far the sun's own slant carries a shadow for each meter of height (x, z), how far off its shadow maps reach (m)
//   6: how much light the sun gives beside what the sky does (rgb)
//   7: where what stands gives way (x, z in the world, m), how far round (m), how far it has given way (0 to 1; 0 nowhere)
//   8: the height the sky's light begins to fail at going down (m), the height it is gone by, how much of it fails now (0 to 1), and how
//      much of what is afloat is not there now (0 to 1, [Ebb])
#include "res://shaders/climes.gdshaderinc"

#include "res://shaders/sky_reaches.gdshaderinc"

// The place `v` and normal `n` of a hung thing (its own space) swung about the line along x through `hung.xyz`, as far as that of the
// four bells its copy's own number `own` picks has.
void swing_by(vec4 hung, float own, inout vec3 v, inout vec3 n) {
	if (hung.w <= 0.0) {
		return;
	}
	// (picked by a mask: an index worked out here is more than some drivers' compilers take)
	vec4 all = texelFetch(show_state, ivec2(4, 0), 0);
	float k = clamp(own, 0.0, 0.999) * 4.0;
	float a = k < 1.0 ? all.x : (k < 2.0 ? all.y : (k < 3.0 ? all.z : all.w));
	mat2 m = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	v.yz = m * (v.yz - hung.yz) + hung.yz;
	n.yz = m * n.yz;
}

// How high everything stands seen from above (m, [FarShade]), over a rectangle of the world (m: its corner, its size); none: no width
uniform sampler2D stands_map : filter_linear_mipmap, repeat_disable;
uniform vec4 stands_rect = vec4(0.0);

float show_clock() {
	return texelFetch(show_state, ivec2(0, 0), 0).x;
}

// How much of the sun a cloud keeps off the place `w` (meters), 0 to 1 of its darkness.
float cloud_over(vec3 w) {
	vec4 a = texelFetch(show_state, ivec2(0, 0), 0);
	if (a.y <= 0.0) {
		return 0.0;
	}
	vec4 b = texelFetch(show_state, ivec2(1, 0), 0);
	vec4 c = texelFetch(show_state, ivec2(2, 0), 0);
	vec2 p = (w.xz - b.zw * w.y) / max(c.x, 0.01) + b.xy;
	uint salt = uint(c.y);
	float s = 0.0;
	float k = 0.5;
	for (int i = 0; i < 4; i++) {
		s += k * lnoise(p, salt + uint(i) * 1013u);
		p = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6)) * p + vec2(5.3, 1.7);
		k *= 0.5;
	}
	float from = mix(0.78, 0.3, a.z);
	return smoothstep(from, from + mix(0.07, 0.3, a.w), s / 0.94) * a.y;
}

// How far a copy's lights are on by now, 0 to 1, its own number `own`: each comes on at a moment of its own between the two shares of
// the show `wakes` (lights that are on throughout: both 0), catching before it holds.
float woken(vec2 wakes, float own) {
	if (wakes.y <= 0.0) {
		return 1.0;
	}
	float gone = texelFetch(show_state, ivec2(2, 0), 0).w - mix(wakes.x, wakes.y, lpick(3, own));
	float on = smoothstep(0.0, 0.008, gone);
	return on * mix(step(0.35, fract(gone * 620.0)), 1.0, smoothstep(0.002, 0.005, gone));
}

// How dark it is at `w` (m, the world's) and how much snow lies there by now.
vec2 clime_now(vec3 w) {
	vec4 k = clime_told(w);
	float gone = texelFetch(show_state, ivec2(2, 0), 0).w;
	return vec2(k.r, max(k.g, k.b * smoothstep(k.a, k.a + 0.03, gone)));
}

// How rough lying snow is at `p` (cm), -1 to 1: hummocks, what the wind scoured between them, and grain, each only as fine as a pixel
// `px` (cm) shows it.
float snow_rough(vec2 p, float px) {
	float s = 0.0;
	float wide = 11.0;
	float k = 0.5;
	mat2 turn = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	for (int i = 0; i < 5; i++) {
		s += (lnoise(p / wide, 151u + uint(i) * 2u) - 0.5) * k * (1.0 - smoothstep(0.3, 1.0, px / wide));
		p = turn * p;
		wide *= 0.41;
		k *= 0.78;
	}
	return clamp(s * 1.5, -1.0, 1.0);
}

// A color `c` at `w` (m, the world's) as its clime has it ([Climes]): snow lying where the surface faces up (`lies`, 1 level to 0 sheer),
// in patches where there is little, `more` of it than elsewhere, and the night over it.
vec3 climed_on(vec3 c, vec3 w, float lies, float more) {
	vec2 k = clime_now(w);
	if (k.y > 0.0) {
		vec2 p = vec2(w.x + w.y * 0.7, w.z - w.y * 0.6) * 100.0;
		float px = max(length(dFdx(w)), length(dFdy(w))) * 100.0;
		// (most of it in patches narrower than a roof, down to a tile of one: none is all white beside one all bare)
		float n = 0.0;
		float wide = 12.0;
		// (no name a shader that includes this has a uniform by: the engine writes to that instead)
		float patch_part = 0.09;
		for (int i = 0; i < 5; i++) {
			n += mix(lnoise(p / wide, 131u + uint(i) * 2u) - 0.5, 0.0, smoothstep(0.3, 1.0, px / wide)) * patch_part;
			p = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p;
			wide *= 0.4;
			patch_part = i == 0 ? 0.25 : patch_part * 0.85;
		}
		n = clamp(0.5 + n * 1.7, 0.0, 1.0);
		float deep = smoothstep(0.0, 0.11, (k.y * 1.35 + more) * smoothstep(0.25, 0.8, lies) - n * 0.75 * (1.1 - k.y * 0.6) - 0.02);
		c = mix(c, vec3(0.74, 0.8, 0.9) * (0.97 + 0.22 * snow_rough(p, px)), deep);
	}
	return c * night_of(k.x);
}

vec3 climed(vec3 c, vec3 w, float lies) {
	return climed_on(c, w, lies, 0.0);
}

// ...on a built thing: nobody walks there, so it keeps more, and a roof as steep as roofs are holds it.
vec3 climed_built(vec3 c, vec3 w, float lies) {
	return climed_on(c, w, min(lies * 1.5, 1.0), 0.06);
}

// How much of the sun what stands between it and `w` (m) keeps off it, 0 to 1, where the sun's own shadow maps no longer say: the
// more of it the farther off it is (`off`, m before the camera), a patch sooner, another later.
float far_shade(vec3 w, float off) {
	vec4 s = texelFetch(show_state, ivec2(5, 0), 0);
	if (stands_rect.z <= 0.0 || s.z <= 0.0 || off < s.z * 0.25) {
		return 0.0;
	}
	float scattered = lnoise(w.xz / 0.9, 171u) * 0.6 + lnoise(w.xz / 0.21, 173u) * 0.4;
	float from = s.z * (0.3 + 0.35 * scattered);
	float mine = smoothstep(from, from + s.z * 0.35, off);
	float run = length(s.xy);
	if (mine <= 0.0 || run < 0.01) {
		return 0.0;
	}
	vec2 way = s.xy / run;
	float px = stands_rect.z / float(textureSize(stands_map, 0).x);
	float shade = 0.0;
	float d = px * 2.2;
	for (int i = 0; i < 14; i++) {
		vec2 uv = (w.xz + way * d - stands_rect.xy) / stands_rect.zw;
		if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) {
			break;
		}
		// (the farther along, the more of the ground each look has to speak for)
		float top_there = textureLod(stands_map, uv, log2(max(d * 0.28 / px, 1.0))).r;
		shade = max(shade, smoothstep(0.0, 0.006 + d * 0.045, top_there - w.y - d / run));
		d *= 1.5;
	}
	return shade * mine;
}

// A color in what light the clouds and what stands far off leave it: the sky still lights the shade, cooler than the sun does. `off`
// is how far before the camera it is (m), `faces` the way it faces in the world.
vec3 clouded_from(vec3 c, vec3 w, float off, vec3 faces) {
	c *= mix(vec3(1.0), vec3(0.3, 0.35, 0.46), cloud_over(w)) * sky_reaches(w.y);
	float shade = far_shade(w, off);
	if (shade > 0.0) {
		vec2 s = texelFetch(show_state, ivec2(5, 0), 0).xy;
		float falls = max(dot(faces, normalize(vec3(s.x, 1.0, s.y))), 0.0);
		c *= mix(vec3(1.0), 1.0 / (1.0 + texelFetch(show_state, ivec2(6, 0), 0).rgb * falls), shade);
	}
	return c;
}
#define clouded(c, w) clouded_from(c, w, -VERTEX.z, normalize(mat3(INV_VIEW_MATRIX) * NORMAL))
