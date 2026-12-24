// The sky behind a world ([SkyPart]): a quad that is always the whole frame at the farthest depth, colored by which way each pixel
// looks - from overhead to the horizon, the sun or the moon with its glow, stars, and clouds on a sheet high over the land, drawn
// larger overhead and closing up toward the horizon as clouds do. Its noise is in whole numbers (whole_hash), so a render and the
// live show draw one sky.
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, ambient_light_disabled;

#include "res://shaders/whole_hash.gdshaderinc"

uniform vec3 top : source_color = vec3(0.18, 0.43, 0.72);
uniform vec3 horizon : source_color = vec3(0.79, 0.86, 0.92);
uniform vec3 sun : source_color = vec3(1.0, 0.95, 0.85);
uniform vec3 glow : source_color = vec3(1.0, 0.89, 0.69);
uniform vec3 cloud : source_color = vec3(1.0);
uniform vec3 cloud_shade : source_color = vec3(0.55, 0.6, 0.69);
uniform vec3 to_sun = vec3(0.0, 0.5, 0.5);
uniform float light = 1.6;
uniform float sun_size = 1.2;
uniform float glow_reach = 0.4;
uniform float haze = 0.35;
uniform float clouds = 0.35;
uniform float cloud_size = 1.0;
uniform float cloud_soft = 0.5;
uniform float cloud_drift = 0.15;
uniform float stars = 0.0;
uniform float aurora = 0.0;
uniform float banks = 0.0;
uniform vec3 aurora_foot : source_color = vec3(0.27, 1.0, 0.6);
uniform vec3 aurora_crown : source_color = vec3(1.0, 0.24, 0.43);
uniform float space = 0.0;
uniform float under = 0.0;
uniform float clock = 0.0;
uniform int salt = 1;

varying vec3 looks;

void vertex() {
	// (all but the farthest depth there is, the engine's depth running backward. It writes it: what writes none is drawn with what
	// is see-through, after the lens's soft sheet has read the frame, and never shows)
	POSITION = vec4(VERTEX.xy, 1e-7, 1.0);
	vec4 far = INV_PROJECTION_MATRIX * vec4(VERTEX.xy, 1.0, 1.0);
	looks = mat3(INV_VIEW_MATRIX) * (far.xyz / far.w);
}

float heaps(vec2 p) {
	float s = 0.0;
	float a = 0.5;
	for (int k = 0; k < 5; k++) {
		s += a * lnoise(p, uint(salt) + uint(k) * 1013u);
		p = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6)) * p + vec2(5.3, 1.7);
		a *= 0.5;
	}
	return s / 0.97;
}

// How much cloud there is at a place on the sheet.
float cover(vec2 p) {
	float n = heaps(p);
	float edge = mix(0.04, 0.34, cloud_soft);
	float from = mix(0.82, 0.22, clouds);
	return smoothstep(from, from + edge, n);
}

// One sheet of the aurora the way `d`: a few curtains hung on a sheet high over the land, each a wavy band whose folds slide slowly
// along it, lit brightest at its foot and streaked upward in rays, `aurora_foot` low in it and `aurora_crown` high where it fades.
// `fine` how far off its sheet is (2 a sheet twice as high, its folds half the size), `pace` how fast it goes, `own` its own draw.
vec4 curtains(vec3 d, float over, float fine, float pace, float own) {
	vec2 p = (d.y < 0.0 ? d.zx + vec2(1.7, -0.9) : d.xz) / (over + 0.15) * fine + vec2(own * 2.3, -own * 1.1);
	float t = clock * 0.03 * pace;
	float much = 0.0;
	float lit = 0.0;
	float high = 0.0;
	for (int k = 0; k < 3; k++) {
		float fk = float(k) + own;
		float along = p.x * 1.6 + fk * 3.1;
		float bend = heaps(vec2(along * 0.6 + t * (0.6 + fk * 0.2), fk * 7.3)) - 0.5;
		float across = p.y * 1.5 - (float(k) - 1.0) * 1.1 + bend * 1.6 + sin(along * 1.3 + t * 2.0) * 0.2;
		// (a thin bright foot, its curtain fading away from it on one side only)
		float foot = across < 0.0 ? exp(-pow(across / 0.05, 2.0)) : exp(-across / 0.4);
		float rays = 0.45 + 0.55 * heaps(vec2(along * 8.0 - t * 4.0, fk * 13.0));
		float live = 0.45 + 0.55 * heaps(vec2(along * 1.5 - t * 1.4, fk * 3.0 + 11.0));
		float one = foot * rays * live * (1.0 - float(k) * 0.2);
		much += one;
		lit += one * exp(-max(across, 0.0) * 5.0) * rays;
		high += one * smoothstep(0.12, 0.7, across);
	}
	float fade = smoothstep(0.03, 0.25, over);
	// (the crown where the curtain has risen far from its foot, the foot's color burning toward white where it is lit most)
	vec3 col = mix(aurora_foot, aurora_crown, clamp(high / max(much, 1e-3), 0.0, 1.0));
	col = mix(col, mix(aurora_foot, vec3(1.0), 0.4), clamp(lit / max(much, 1e-3), 0.0, 1.0) * 0.25);
	// (the crown thinner than the foot, so a curtain reads as rays rising off a bright edge, never a wall of the crown's color)
	float thin = mix(1.0, 0.5, clamp(high / max(much, 1e-3), 0.0, 1.0));
	return vec4(col, (1.0 - exp(-much * 6.0)) * fade * thin);
}

// The aurora over `c` the way `d`, `veil` of it hidden by cloud: as the clouds are, sheets at several heights - a high one far
// off with small folds, drifting slowly and dimmer, a soft glow of the foot's color under the curtains where they gather, and the
// near curtains over both.
vec3 aurora_over(vec3 c, vec3 d, float over, float veil) {
	float seen = aurora * (1.0 - veil);
	vec4 far_off = curtains(d, over, 2.3, 0.55, 4.0);
	c = mix(c, far_off.rgb, far_off.a * seen * 0.5);
	vec2 p = (d.y < 0.0 ? d.zx + vec2(1.7, -0.9) : d.xz) / (over + 0.15);
	float gather = smoothstep(0.35, 0.8, heaps(p * 0.45 + vec2(clock * 0.006, 3.0))) * smoothstep(0.03, 0.3, over)
		* exp(-over * 1.2);
	c += aurora_foot * gather * seen * 0.09;
	vec4 near = curtains(d, over, 1.0, 1.0, 0.0);
	return mix(c, near.rgb, near.a * seen);
}

// Far banks of cloud the way `d`, heaped along the horizon (`banks`): two rows of heaps, the farther lower and lost further in the
// haze, each lit along its top from over it by the aurora's foot and the glow, dark in its body; where there is sky below, a floor
// of the same cloud under the horizon, thinning as one looks down. Their color, and how much of what is behind them they hide.
vec4 far_banks(vec3 d) {
	vec2 round_ = normalize(d.xz + vec2(1e-5));
	float y = d.y;
	vec3 out_ = vec3(0.0);
	float hid = 0.0;
	for (int k = 0; k < 2; k++) {
		float fk = float(k);
		// (the far row first, the near one over it: heaped tops, large heaps with smaller ones on them)
		float far_row = 1.0 - fk;
		float big = heaps(round_ * mix(3.5, 6.0, far_row) + vec2(fk * 9.1, 2.0));
		float small = heaps(round_ * mix(13.0, 19.0, far_row) + vec2(4.0, fk * 3.3));
		float tops = banks * mix(0.14, 0.07, far_row) * (0.25 + 0.75 * smoothstep(0.25, 0.8, big) + (small - 0.5) * 0.12);
		float edge = mix(0.02, 0.012, far_row);
		float in_it = smoothstep(tops, tops - edge, y) * step(0.002, tops) * smoothstep(-0.04, 0.0, y);
		float billow = heaps(round_ * mix(40.0, 60.0, far_row) + vec2(y * 70.0, fk * 6.0));
		float rim = smoothstep(tops - edge * 2.5, tops - edge * 0.3, y);
		vec3 body = mix(cloud_shade, horizon, mix(0.2, 0.5, far_row)) * (0.6 + 0.6 * billow);
		vec3 lit = (aurora_foot * aurora * 0.09 + aurora_crown * aurora * 0.03 + glow * 0.1) * (0.5 + 0.8 * billow);
		out_ = mix(out_, body + lit * rim, in_it);
		hid = max(hid, in_it);
	}
	// (the floor under the horizon, dark as the near row's body, thinning downward; over the horizon none, its exponent kept from
	// overflowing there, where nothing times infinity draws black)
	float floor_ = step(0.001, under) * smoothstep(0.0, -0.002, y) * exp(min(y, 0.0) * 14.0 / max(banks, 0.05)) * 0.85;
	vec3 below = mix(cloud_shade, horizon, 0.3) * (0.7 + 0.4 * heaps(round_ * 30.0 + vec2(y * 25.0, 0.0)));
	out_ = mix(out_, below, floor_ * (1.0 - hid));
	return vec4(out_, max(hid, floor_));
}

// Open space the way `d`: the dark, a far cloud across it with lanes of dust in it, fine stars every way and more of them in it.
vec3 open_space(vec3 d, vec3 s) {
	vec3 pole = normalize(vec3(0.42, 0.78, -0.46));
	float off = dot(d, pole);
	vec3 u = normalize(cross(pole, vec3(0.0, 0.0, 1.0)));
	vec2 on = vec2(atan(dot(d, cross(pole, u)), dot(d, u)), off);
	// (round it, its noise meets itself)
	vec3 q = d * 3.1;
	float n = heaps(q.xy + vec2(q.z * 1.7, q.z * 0.6));
	float n2 = heaps(q.yz * 2.1 + vec2(q.x * 1.3 + 7.0, -q.x));
	float lane = exp(-pow((off + (n - 0.5) * 0.35) * 3.4, 2.0));
	float dust = smoothstep(0.35, 0.75, n2) * exp(-pow(off * 7.0, 2.0));
	vec3 c = top + glow * lane * mix(0.02, 0.17, n * n * 1.4) * (1.0 - dust * 0.8);
	vec3 a = abs(d);
	vec3 f = a.x > a.y && a.x > a.z ? vec3(d.yz / a.x, 1.0 + step(0.0, d.x))
		: (a.y > a.z ? vec3(d.xz / a.y, 5.0 + step(0.0, d.y)) : vec3(d.xy / a.z, 3.0 + step(0.0, d.z)));
	for (int k = 0; k < 2; k++) {
		float fine = k == 0 ? 60.0 : 170.0;
		vec2 at = f.xy * fine;
		vec2 cell = floor(at);
		uint own = uint(salt) ^ (uint(f.z) * 7919u + uint(k) * 104729u);
		float h = lcell(int(cell.x), int(cell.y), own);
		vec2 to = vec2(lcell(int(cell.x), int(cell.y), own ^ 11u), lcell(int(cell.x), int(cell.y), own ^ 23u)) * 0.6 + 0.2;
		float one = step(1.0 - stars * (k == 0 ? 0.22 : 0.16 + 0.4 * lane), h);
		float px = max(length(dFdx(at)), length(dFdy(at)));
		float size = max(mix(0.04, 0.11, pow(fract(h * 91.7), 4.0)) * (k == 0 ? 1.0 : 1.3), min(px, 0.4));
		vec3 hue = mix(vec3(1.0, 0.82, 0.66), vec3(0.72, 0.84, 1.0), fract(h * 57.1));
		c += hue * one * smoothstep(size, size * 0.2, length(fract(at) - to)) * mix(0.12, k == 0 ? 2.2 : 0.7, pow(fract(h * 37.3), 5.0));
	}
	float near = max(dot(d, s), 0.0);
	c += sun * (pow(near, 900.0) * 1.2 + pow(near, 60.0) * 0.12 * glow_reach) * light;
	float r = radians(sun_size) * 0.5;
	return mix(c, sun * 6.0, smoothstep(r, r * 0.9, acos(clamp(dot(d, s), -1.0, 1.0))) * step(0.001, sun_size));
}

void fragment() {
	vec3 d = normalize(looks);
	// (with sky below as well, what is under the horizon is as what is over it, its clouds others)
	float over = d.y < 0.0 ? -d.y * under : d.y;
	float up = max(over, 0.0);
	// a low band of the horizon's color, then the sky deepening overhead
	float climb = 1.0 - exp(-up * mix(9.0, 2.2, haze));
	vec3 c = mix(horizon, top, climb);
	vec3 s = normalize(to_sun);
	float near = max(dot(d, s), 0.0);
	// the glow round the sun, and along the horizon under it
	float level = max(dot(normalize(vec3(d.x, 0.0, d.z) + vec3(1e-5)), normalize(vec3(s.x, 0.0, s.z) + vec3(1e-5))), 0.0);
	float halo = pow(near, mix(90.0, 5.0, glow_reach)) * 0.75;
	float band = pow(level, 3.0) * exp(-up * 7.0) * glow_reach * (1.0 - smoothstep(0.25, 0.9, s.y));
	c = mix(c, glow * max(light * 0.7, 0.35), clamp(halo + band * 0.8, 0.0, 0.92) * smoothstep(-0.06, 0.02, d.y));
	// stars, each in a cell of its own on the faces of a cube round the eye
	if (stars > 0.0 && d.y > 0.0) {
		vec3 a = abs(d);
		vec3 q = a.x > a.y && a.x > a.z ? vec3(d.yz / a.x, 1.0 + step(0.0, d.x))
			: (a.y > a.z ? vec3(d.xz / a.y, 3.0) : vec3(d.xy / a.z, 4.0 + step(0.0, d.z)));
		vec2 at = q.xy * 70.0;
		vec2 cell = floor(at);
		uint own = uint(salt) ^ (uint(q.z) * 7919u);
		float h = lcell(int(cell.x), int(cell.y), own);
		vec2 off = vec2(lcell(int(cell.x), int(cell.y), own ^ 11u), lcell(int(cell.x), int(cell.y), own ^ 23u)) * 0.6 + 0.2;
		float one = step(1.0 - stars * 0.5, h);
		float size = mix(0.05, 0.13, fract(h * 91.7));
		c += vec3(0.9, 0.94, 1.0) * one * smoothstep(size, size * 0.3, length(fract(at) - off)) * mix(0.25, 1.4, fract(h * 37.3))
			* smoothstep(0.02, 0.25, d.y);
	}
	// the disc
	if (sun_size > 0.0) {
		float r = radians(sun_size) * 0.5;
		float away = acos(clamp(dot(d, s), -1.0, 1.0));
		c = mix(c, sun * mix(1.2, 3.0, clamp(light, 0.0, 1.0)), smoothstep(r, r * 0.88, away) * smoothstep(-0.01, 0.01, d.y));
	}
	// the clouds: a sheet over the land, its far edge lost in the haze
	float veil = 0.0;
	if (clouds > 0.0 && over > 0.005) {
		vec2 at = (d.y < 0.0 ? d.zx + vec2(0.31, 0.17) : d.xz) / (over + 0.09) * 1.25 / cloud_size + vec2(clock * 0.004 * cloud_drift, clock * 0.0015 * cloud_drift);
		float much = cover(at);
		// lit from the sun's side: less cloud toward it is more light on it
		float shade = cover(at + normalize(s.xz + vec2(1e-5)) * 0.14);
		vec3 lit = mix(cloud, cloud_shade, clamp(much * 0.35 + shade * 0.6, 0.0, 1.0));
		lit = lit * mix(vec3(1.0), sun, 0.55) * clamp(0.16 + light * 0.62, 0.0, 1.35) + glow * pow(near, 14.0) * 0.35 * light;
		c = mix(c, lit, much * smoothstep(0.02, 0.22, over) * mix(0.95, 0.7, cloud_soft));
		veil = much * (1.0 - cloud_soft);
	}
	// the aurora, seen through thin cloud and hidden by heaped cloud, below as well where the sky is (`under`)
	if (aurora > 0.0 && over > 0.0) {
		c = aurora_over(c, d, over, veil);
	}
	// far banks of cloud along the horizon, the aurora's feet sinking into them
	if (banks > 0.0) {
		vec4 b = far_banks(d);
		c = mix(c, b.rgb, b.a);
	}
	if (space > 0.0) {
		c = mix(c, open_space(d, s), space);
	}
	ALBEDO = c;
}
