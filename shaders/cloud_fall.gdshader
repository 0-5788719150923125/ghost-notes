// Rain or snow falling from a cloud ([CumulusPart], [CumulusBand]), seen from far off: a soft column from the cloud's base to its own
// ground, drawn on the inside faces of the box that holds it, each pixel's line of sight followed through it as far as what is solid.
// Rain hangs in long grey streaks, snow in a slow pale drift of grains; both go down the way the box stands, whichever way that is.
// Snow spreads as it sinks and lies over the ground as a thin low haze, wider than its cloud (snow_fan.gdshaderinc).
// On the show's clock (`clock`), never TIME.
shader_type spatial;
render_mode unshaded, cull_front, depth_test_disabled, depth_draw_never, blend_mix, fog_disabled, shadows_disabled;

#include "res://shaders/band_drift.gdshaderinc"
#include "res://shaders/climes.gdshaderinc"
#include "res://shaders/snow_fan.gdshaderinc"
#include "res://shaders/drafts.gdshaderinc"

const int STEPS = 18;
// How high the haze over the ground stands (m), and how thick it is beside what falls through it.
const float LOW = 0.11;
const float HAZE = 0.55;

uniform sampler3D lattice : filter_linear, repeat_enable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform float clock = 0.0;
uniform vec3 light = vec3(0.5);       // what falls on it, linear
uniform vec3 rain : source_color = vec3(0.56, 0.62, 0.72);
uniform vec3 snow : source_color = vec3(0.95, 0.97, 1.0);
uniform vec4 fog = vec4(0.0);
// The way the wind goes on the whole over the ground, as the flakes are told it, and how far its drafts bend the column (m).
uniform vec2 blow = vec2(-0.45, 0.16);
const float BENT = 0.5;

instance uniform float own = 0.0;
instance uniform float fade = 1.0;
instance uniform float snowing = 0.0;

varying vec3 wpos;
varying flat vec3 mid;
varying flat float shows;
varying flat vec3 dims;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	mid = MODEL_MATRIX[3].xyz;
	shows = fade;
	dims = night_of(clime_at(mid).x * 0.8);
	if (band) {
		float whole;
		vec3 off = normalize(MODEL_MATRIX[2].xyz) * strayed(own, whole);
		mid += off;
		wpos += off;
		VERTEX = (inverse(MODEL_MATRIX) * vec4(wpos, 1.0)).xyz;
		shows *= whole;
	}
	// (an eye in the column itself sees through it; one over its skirt does not)
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	vec2 grown = size.xz / max(size.xz - 2.0 * fan, vec2(0.01));
	shows *= clear_of(inverse(mat3(MODEL_MATRIX)) * (CAMERA_POSITION_WORLD - mid) * vec3(2.0 * grown.x, 1.3, 2.0 * grown.y));
}

// How much thinner it is where it has spread from `core` wide and long to `room` each way from its middle.
float spread(vec2 room, vec2 core) {
	return sqrt(core.x * core.y / (4.0 * room.x * room.y));
}

void fragment() {
	if (shows <= 0.002) {
		discard;
	}
	// (the box is 1 to a side, its size the model's: `size` turns a place in it to meters along it)
	mat3 into = inverse(mat3(MODEL_MATRIX));
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	vec3 rw = normalize(wpos - CAMERA_POSITION_WORLD);
	vec3 o = into * (CAMERA_POSITION_WORLD - mid);
	vec3 rd = into * rw;
	vec3 inv = 1.0 / rd;
	vec3 ta = (-0.5 - o) * inv;
	vec3 tb = (0.5 - o) * inv;
	vec3 tmin = min(ta, tb);
	vec3 tmax = max(ta, tb);
	float t0 = max(max(max(tmin.x, tmin.y), tmin.z), 0.0);
	float t1 = min(min(tmax.x, tmax.y), tmax.z);
	vec4 view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_tex, SCREEN_UV).r, 1.0);
	t1 = min(t1, length(view.xyz / view.w));
	if (!(t1 > t0)) {
		discard;
	}
	vec2 core = max(size.xz - 2.0 * fan, vec2(0.01));
	vec3 down = normalize(mat3(MODEL_MATRIX) * (vec3(blow.x, 0.0, blow.y + 1e-4) / size));
	float ds = (t1 - t0) / float(STEPS);
	float t = t0 + ds * fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	float thick = 0.0;
	for (int i = 0; i < STEPS; i++) {
		vec3 p = o + rd * t;
		vec3 w = p * size;
		float h = p.y + 0.5 - bend * w.z * w.z / size.y;
		// (blown a little aside as it comes down)
		w.x += (1.0 - h) * 0.16 * core.x;
		// (and bent by the drafts that cross it, more the farther it has come down)
		vec3 draft = draft_at(mid + mat3(MODEL_MATRIX) * p, down, clock);
		w.xz -= (blow * draft.x + 0.6 * vec2(-blow.y, blow.x) * draft.y) * BENT * (1.0 - h);
		vec2 room = half_at(h, size);
		float out_to = h < 0.0 ? 1.0 : length(w.xz / room);
		if (out_to < 1.0) {
			vec3 m = p * size + own * 5.0;
			// shafts of it, no two as wide, and the streaks or the grains in them
			float shaft = texture(lattice, vec3(m.x, m.y * 0.15 + clock * 0.006, m.z) * 0.2).r;
			float body = smoothstep(0.1, 0.7, 1.0 - out_to + (shaft - 0.6) * 1.1) * (1.0 - smoothstep(0.8, 1.0, out_to));
			float fine = mix(texture(lattice, vec3(m.x * 1.3, m.y * 0.1 + clock * 0.035, m.z * 1.3)).g,
				texture(lattice, vec3(m.x + sin(clock * 0.2 + m.y * 6.0) * 0.02, m.y + clock * 0.02, m.z) * 1.7).g, snowing);
			float d = smoothstep(0.35, 0.85, shaft * 0.55 + fine * 0.55);
			// (thinner as it comes down, and out of nothing within the cloud)
			thick += body * d * within_walls(p.x * size.x) * (1.0 - smoothstep(0.38, 0.5, p.y)) * mix(0.3, 1.0, h) * spread(room, core) * ds;
			// (what has come down hangs there, in drifts)
			float drift = texture(lattice, vec3(m.x * 0.5 - clock * 0.004, m.y * 0.8, m.z * 0.5 + clock * 0.003)).r;
			thick += HAZE * snowing * exp(-h * size.y / LOW) * smoothstep(0.3, 0.75, drift) * (1.0 - smoothstep(0.35, 1.0, out_to))
				* within_walls(p.x * size.x) * ds;
		}
		t += ds;
	}
	float a = (1.0 - exp(-thick / max(core.x, 0.01) * mix(5.0, 7.0, snowing))) * 0.75 * shows;
	if (!(a > 0.002)) {
		discard;
	}
	vec3 c = mix(rain, snow, snowing) * light * dims;
	c = mix(fog.rgb, c, exp(-fog.a * t0));
	if (!(dot(c, vec3(1.0)) < 60.0)) {
		discard;
	}
	ALBEDO = c;
	ALPHA = a;
}
