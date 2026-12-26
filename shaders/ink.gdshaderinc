// The ink a 3D world is drawn in (src/render/ink_sheet.gd), a sheet over the whole frame reading only the depth behind it:
// heavy contours laid on what is behind a thing's edge, fine lines at its creases, and the paper's own coordinates for the
// hatching (ink_hatched.gdshader). One over the depth runs straight across the screen over any flat thing however it lies, so
// what bends is a crease and what jumps is an edge, and no normals are drawn for it.
//
// A THING GOING FROM ONE DRAWING TO THE NEXT (handed_over.gdshaderinc) IS POINTS OF TWO, one a hair nearer than the other: it bends
// to and fro at every point, which is no crease ([ink_bends]) and no slope to lay hatching by ([ink_slope]).
//
// Widths are in pixels of a frame 1080 across its short side, so a frame of any size is drawn alike. WHAT IS FINE IS LEFT BARE:
// an edge counts by how far behind it the next thing is, in its own pixels, and by whether there is a body behind the edge as
// wide as a few lines (a blade of grass, a leaf has none); and a small thing, or one crowded by another, is drawn with a lighter
// hand than a large one alone: far things are drawn thinner, and a wood or a town seen from over it never closes up black.
// Lines swell and taper by a noise held in the world, and go with the world's haze (`haze`: begins, ends, curve, most).

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest, repeat_disable;
uniform vec3 ink : source_color = vec3(0.06, 0.05, 0.05);
uniform float contours = 0.0;
uniform vec4 haze = vec4(0.0, 1e6, 1.0, 0.0);
// The suns hung in the world ([LensFlare]'s): each one's middle and its radius (m). None is inked.
#define SUNS_MOST 12
uniform int suns = 0;
uniform vec4 sun_at[SUNS_MOST];

const int AXES = 8;
// The sky's quad stands just short of the farthest depth.
const float SKY = 3e-7;

// One over the distance ahead at uv, 0 the sky.
float ink_near(vec2 uv, mat4 inv_proj) {
	float d = textureLod(depth_tex, uv, 0.0).r;
	return d < SKY ? 0.0 : inv_proj[2][3] * d + inv_proj[3][3];
}

// A slow noise at p (-1..1) about `size` across on the screen, its two sizes crossing as the eye comes nearer.
float ink_swell(vec3 p, float size) {
	float l = log2(max(size, 1e-7));
	float k = fract(l);
	float w = exp2(-floor(l)) * 6.28318;
	vec3 a = p * w;
	vec3 b = a * 0.5;
	float n0 = sin(dot(a, vec3(0.61, 0.43, 0.67)) + 1.3 * sin(dot(a, vec3(-0.37, 0.59, 0.31))));
	float n1 = sin(dot(b, vec3(0.61, 0.43, 0.67)) + 1.3 * sin(dot(b, vec3(-0.37, 0.59, 0.31))));
	return mix(n0, n1, k);
}

// 1 at a sun's face, 0 elsewhere.
float ink_burns(vec3 p) {
	for (int i = 0; i < min(suns, SUNS_MOST); i++) {
		if (distance(p, sun_at[i].xyz) < sun_at[i].w * 1.08) {
			return 1.0;
		}
	}
	return 0.0;
}

// How much of a thing the haze hides at distance d.
float ink_haze(float d) {
	return pow(smoothstep(haze.x, haze.y, d), haze.z) * haze.w;
}

// What bends about uv, `by` a step (uv): x how much of it bends one way - 1 along a crease, which is a ridge or a groove, 0 where
// points of two drawings lie among each other - and y how much what is there bends taken five points at a time, for a step.
vec2 ink_bends(vec2 uv, vec2 by, mat4 inv_proj) {
	float at[25];
	for (int i = 0; i < 25; i++) {
		at[i] = ink_near(uv + vec2(float(i % 5 - 2), float(i / 5 - 2)) * by, inv_proj);
	}
	float sum = 0.0;
	float all = 0.0;
	for (int y = 1; y < 4; y++) {
		for (int x = 1; x < 4; x++) {
			int i = y * 5 + x;
			float bends = at[i - 1] + at[i + 1] + at[i - 5] + at[i + 5] - 4.0 * at[i];
			sum += bends;
			all += abs(bends);
		}
	}
	float across = 0.0;
	float down = 0.0;
	for (int i = 0; i < 5; i++) {
		across += at[i * 5] + at[i * 5 + 4] - 2.0 * at[i * 5 + 2];
		down += at[i] + at[20 + i] - 2.0 * at[10 + i];
	}
	return vec2(abs(sum) / max(all, 1e-12), max(abs(across), abs(down)) / 10.0);
}

// How one over the distance goes a pixel along `one` (uv) from uv, where it is c: over a few pixels where what is there goes on
// so far, else the lesser of the two steps away from here, a step over an edge being another thing's.
float ink_slope(vec2 uv, vec2 one, mat4 inv_proj, float c, float px_angle) {
	float ahead = ink_near(uv + one, inv_proj) - c;
	float behind = c - ink_near(uv - one, inv_proj);
	float close_by = abs(ahead) < abs(behind) ? ahead : behind;
	float sum = 0.0;
	float bend = 0.0;
	for (int i = 3; i < 6; i++) {
		float a = ink_near(uv + one * float(i), inv_proj);
		float b = ink_near(uv - one * float(i), inv_proj);
		sum += (a - b) / (2.0 * float(i));
		bend = max(bend, abs(a + b - 2.0 * c));
	}
	return mix(sum / 3.0, close_by, smoothstep(3.0, 7.0, bend / (c * px_angle)));
}

// The lines at uv: how much of it is ink. c is one over its distance, px_angle how wide a pixel is at a distance of one.
float ink_lines(vec2 uv, vec2 size, mat4 inv_proj, mat4 inv_view, float c, float px_angle) {
	float unit = min(size.x, size.y) / 1080.0;
	float wide = max(mix(2.0, 12.0, contours) * unit, 1.0);
	float sum = 0.0;
	float calm = 0.0;
	float nearest = c;
	vec2 near_uv = uv;
	for (int i = 0; i < AXES; i++) {
		float a = (float(i) + 0.25) * PI / float(AXES);
		vec2 way = vec2(cos(a), sin(a)) / size;
		vec2 inner = way * wide * 0.36;
		vec2 middle = way * wide * 0.7;
		vec2 past = way * (wide * 2.4 + 1.5 * unit);
		vec4 at = vec4(ink_near(uv + inner, inv_proj), ink_near(uv + way * wide, inv_proj),
			ink_near(uv - inner, inv_proj), ink_near(uv - way * wide, inv_proj));
		vec2 amid = vec2(ink_near(uv + middle, inv_proj), ink_near(uv - middle, inv_proj));
		vec2 off = vec2(ink_near(uv + past, inv_proj), ink_near(uv - past, inv_proj));
		// what a flat thing would be at each, from the other side of here
		vec4 flat_at = max(2.0 * c - at.zwxy, vec4(c));
		vec4 gap = (at / max(flat_at, vec4(1e-6)) - 1.0) / px_angle;
		vec4 edge = smoothstep(vec4(wide * 3.0), vec4(wide * 16.0), gap);
		vec2 edge_amid = smoothstep(vec2(wide * 3.0), vec2(wide * 16.0),
			(amid / max(max(2.0 * c - amid.yx, vec2(c)), vec2(1e-6)) - 1.0) / px_angle);
		// (a thing lying away from the eye comes nearer fast along it and is a body still: that way counts a fifth)
		vec2 from = off / max(at.yw, vec2(1e-6)) - 1.0;
		vec2 body = 1.0 - smoothstep(vec2(wide * 5.0), vec2(wide * 18.0), max(-from, from * 0.2) / px_angle);
		// a small thing is drawn with a lighter hand than a large one, and where one thing crowds another both are
		vec2 far_by = way * min(wide * 5.0, 34.0 * unit + wide);
		vec2 beyond = vec2(ink_near(uv + far_by, inv_proj), ink_near(uv - far_by, inv_proj));
		from = beyond / max(at.yw, vec2(1e-6)) - 1.0;
		vec2 large = 1.0 - smoothstep(vec2(wide * 10.0), vec2(wide * 40.0), max(-from, from * 0.2) / px_angle);
		vec2 alone = 1.0 - smoothstep(vec2(wide * 3.0), vec2(wide * 16.0), (off.yx / max(c, 1e-6) - 1.0) / px_angle);
		vec2 hand = mix(vec2(0.12), mix(vec2(0.5), vec2(1.0), large * mix(vec2(0.6), vec2(1.0), alone)), body);
		sum += dot(edge, hand.xxyy) + dot(edge_amid, hand);
		if (at.y > nearest) {
			nearest = at.y;
			near_uv = uv + way * wide;
		}
		if (at.w > nearest) {
			nearest = at.w;
			near_uv = uv - way * wide;
		}
		calm += 1.0 - smoothstep(wide * 4.0, wide * 12.0, abs(off.x + off.y - 2.0 * c) / max(c, 1e-6) / px_angle);
	}
	sum /= float(AXES) * 6.0;
	calm /= float(AXES);
	// the pen leans and lifts, as the edge lies in the world
	vec4 v = inv_proj * vec4(near_uv * 2.0 - 1.0, 0.5, 1.0);
	vec3 ray = v.xyz / -v.z;
	vec3 p = (inv_view * vec4(ray / max(nearest, 1e-6), 1.0)).xyz;
	float swell = ink_swell(p, 90.0 * unit * px_angle / max(nearest, 1e-6));
	float least = 0.10 + 0.055 * swell;
	float line = smoothstep(least, least + 0.13, sum) * (1.0 - ink_haze(length(ray) / max(nearest, 1e-6)));
	// (what burns is drawn by its own light, with no line round it)
	line *= 1.0 - smoothstep(1.0, 1.8, dot(textureLod(screen_tex, near_uv, 0.0).rgb, vec3(0.299, 0.587, 0.114)));
	line *= 1.0 - ink_burns(p);
	if (c <= 0.0) {
		return line;
	}
	vec4 here = inv_proj * vec4(uv * 2.0 - 1.0, 0.5, 1.0);
	if (ink_burns((inv_view * vec4(here.xyz / (-here.z * c), 1.0)).xyz) > 0.0) {
		return 0.0;
	}
	// creases: how sharply what is here bends, a pen's point across
	float point = max(1.1 * unit, 1.0);
	vec2 dx = vec2(point / size.x, 0.0);
	vec2 dy = vec2(0.0, point / size.y);
	vec4 by = vec4(ink_near(uv + dx, inv_proj), ink_near(uv - dx, inv_proj), ink_near(uv + dy, inv_proj), ink_near(uv - dy, inv_proj));
	vec2 bend = abs(vec2(by.x + by.y, by.z + by.w) - 2.0 * c) / (c * px_angle * point);
	// the thing's own last pixel, part what is behind it, is the line's too
	float rim = c / max(min(min(by.x, by.y), min(by.z, by.w)), 1e-6) - 1.0;
	rim = smoothstep(wide * 3.0, wide * 16.0, rim / px_angle) * smoothstep(0.05, 0.3, calm) * smoothstep(0.0, 0.15, contours);
	float b = max(bend.x, bend.y);
	float crease = smoothstep(0.35, 0.9, b) * (1.0 - smoothstep(6.0, 14.0, b)) * smoothstep(0.3, 0.8, calm);
	if (crease > 0.0) {
		vec2 bends = ink_bends(uv, vec2(dx.x, dy.y), inv_proj);
		crease *= mix(smoothstep(0.45, 1.0, bends.y / (c * px_angle * point)), 1.0, smoothstep(0.3, 0.6, bends.x));
	}
	return max(max(line, rim * 0.9 * (1.0 - ink_haze(length(ray) / c))), crease * 0.85 * min(contours * 2.5, 1.0) * (1.0 - ink_haze(length(ray) / c)));
}
