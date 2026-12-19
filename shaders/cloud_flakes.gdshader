// The flakes coming down within the snow a cloud sheds ([CumulusBand], cloud_fall.gdshader): each a soft dot with a place of its own in
// the column under its cloud, sinking to the ground there and begun again at the cloud, so it snows under the clouds and nowhere else.
// FARTHER OFF THEY FALL SLOWER: each flake falls at one pace all its life, and an eye sees, at each distance, those whose pace is that
// distance's - so none leaps as the eye moves, as it would were its pace worked from where the eye is. They slant down the place's one
// wind (`blow`, what its flags stream in), and gusts of it cross the place, each
// over a stretch of it alone (`gust`): there the flakes are swept aside, held up and eddy, and between them they all but drop; and
// they come thick here and thin there (`thick_at`). They spread as they sink (snow_fan.gdshaderinc), slow near the ground and hang
// over it, wandering.
// The node's box is the column's. On the show's clock (`clock`), never TIME.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://shaders/whole_hash.gdshaderinc"
#include "res://shaders/band_drift.gdshaderinc"
#include "res://shaders/climes.gdshaderinc"
#include "res://shaders/snow_fan.gdshaderinc"

uniform float clock = 0.0;
uniform vec3 light = vec3(0.5);       // linear
// The wind over the ground (x and z, as long as it blows hard: 0 to 1), as [ShowState] tells the cloth.
uniform vec2 blow = vec2(-0.45, 0.16);

instance uniform float own = 0.0;
instance uniform float fade = 1.0;

// How fast they fall close by and far off (m/s), and how far off each is (m).
const vec2 PACE = vec2(0.042, 0.009);
const vec2 AWAY = vec2(0.8, 5.0);
// How far a gust of a full wind sweeps them aside, how far it carries them on the way down, and how far a gust holds them up (m).
const float SWEPT = 0.42;
const float CARRIED = 0.5;
const float HELD = 0.05;
// How slowly they sink by the ground, a share of their pace on the whole, and how far they wander there (m).
const float HOVER = 0.28;
const float WANDER = 0.16;

varying vec2 q;
varying float shows;
varying flat vec3 lit;

// How hard it gusts at `w` (0 still to 1): stretches of it a meter or two wide, crossing the place.
float gust(vec3 w) {
	float a = sin(dot(w, vec3(2.3, 0.7, 1.1)) - clock * 0.46 + 1.7 * sin(dot(w, vec3(-0.6, 0.4, 1.3)) + clock * 0.13));
	float b = sin(dot(w, vec3(-0.9, 1.1, 2.6)) - clock * 0.29 + 4.0);
	return smoothstep(-0.1, 1.3, a + b * 0.7);
}

// How thick they come at `w`, 0.15 to 1: curtains of them, drifting slowly.
float thick_at(vec3 w) {
	float a = sin(dot(w, vec3(3.1, 0.5, -1.9)) - clock * 0.17) + sin(dot(w, vec3(1.2, -0.4, 4.3)) + clock * 0.11 + 2.0);
	return mix(0.15, 1.0, smoothstep(-1.0, 1.0, a));
}

void vertex() {
	uint mine = lhash(uint(INSTANCE_ID) * 2u + uint(own * 65535.0) * 8191u + 7u);
	uint more = lhash(mine);
	float a = float(mine & 1023u) / 1023.0 * 6.2832;
	float out_to = sqrt(float((mine >> 10u) & 1023u) / 1023.0) * 0.94;
	float big = float(more & 255u) / 255.0;
	float turn = float((more >> 8u) & 255u) / 40.6;
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	float kept = float(lhash(more) & 1023u) / 1023.0;
	float far = float((more >> 16u) & 1023u) / 1023.0;
	float pace = PACE.x * pow(PACE.y / PACE.x, far) * mix(0.8, 1.2, big);
	float y = fract(float((mine >> 20u) & 1023u) / 1023.0 - clock * pace / max(size.y, 0.01));
	float life = y;
	y *= mix(HOVER, 1.0, y);
	float low = 1.0 - smoothstep(0.0, 0.4, y);
	vec2 room = half_at(y, size) * out_to;
	// (leaning as the column does, over ground that curves up)
	vec2 on = vec2(cos(a) * room.x - (1.0 - y) * 0.16 * (size.x - 2.0 * fan), sin(a) * room.y);
	vec3 p = vec3(on.x / size.x, y - 0.5 + bend * on.y * on.y / size.y, on.y / size.z);
	vec3 mid = MODEL_MATRIX[3].xyz;
	float whole = 1.0;
	if (band) {
		mid += normalize(MODEL_MATRIX[2].xyz) * strayed(own, whole);
	}
	vec3 at = mid + mat3(MODEL_MATRIX) * p;
	float blows = gust(at);
	// each sways at a rate and a width of its own, wider and quicker in a gust, and a slow flake more slowly
	float sway = mix(0.25, 0.8, kept) * mix(1.0, 0.45, far);
	vec2 aside = vec2(sin(clock * sway + turn), cos(clock * sway * 0.83 + turn * 1.7)) * mix(0.006, 0.02, kept) * (1.0 + blows);
	aside += blow * (SWEPT * blows * mix(0.6, 1.0, kept) + CARRIED * (1.0 - y));
	aside += vec2(sin(clock * 0.13 + turn * 2.3 + at.z * 2.0), cos(clock * 0.11 + turn * 3.1 + at.x * 2.0)) * WANDER * low * kept;
	float bob = 0.02 * low * sin(clock * 0.21 + turn * 5.0);
	p += vec3(aside.x, HELD * blows * kept + bob, aside.y) / max(size, vec3(0.01));
	vec3 w = mid + mat3(MODEL_MATRIX) * p;
	lit = light * night_of(clime_at(w).x * 0.6);
	float off = distance(w, CAMERA_POSITION_WORLD);
	// (out of the cloud softly, gone as they settle, and none hanging against the lens)
	shows = fade * whole * within_walls(p.x * size.x) * smoothstep(0.0, 0.22, life) * (1.0 - smoothstep(0.68, 0.82, y)) * smoothstep(0.5, 1.1, off);
	float there = clamp(log(off / AWAY.x) / log(AWAY.y / AWAY.x), 0.0, 1.0);
	shows *= 1.0 - smoothstep(0.2, 0.4, abs(far - there));
	shows *= smoothstep(-0.15, 0.15, thick_at(at) - kept);
	// (one smaller than a pixel is a pixel, as much fainter)
	float r = mix(0.0028, 0.0055, big);
	float px = off * 2.0 / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);
	float seen = max(r, px * 0.75);
	shows *= r / seen;
	q = UV * 2.0 - 1.0;
	w += (INV_VIEW_MATRIX[0].xyz * q.x + INV_VIEW_MATRIX[1].xyz * q.y) * seen * step(0.01, shows);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}

void fragment() {
	float a = (1.0 - smoothstep(0.3, 1.0, length(q))) * shows * 0.9;
	if (a < 0.004) {
		discard;
	}
	ALBEDO = lit;
	ALPHA = a;
}
