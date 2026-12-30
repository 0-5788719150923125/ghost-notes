// What every sprite of an effect shares (see src/world/effects.gd): a quad turned to the camera,
// sized in meters, at a place that is a function of SHOW TIME. A mote is POSED (the CPU put it where
// it is now: its place, its size in the custom data's w, its brightness in the color's alpha, and -
// for a speck - its velocity in the transform's first column) - or, DRIFTING (a mote that only wanders,
// as dust does), worked out here: round its home (the transform's place) along its three ways of
// wandering (the transform's columns), each two waves of its own (their speeds and phases drawn from
// the custom data's x, its speed in y) - the waves [method Effects.mote_at] wanders a posed one by -
// flickering as its look says - or ROUND THE CAMERA (`around`: a box held before the lens, its home a place in that box): it
// passes as the camera moves and comes in again at the box's other side, so the air is as full wherever the camera is, and the
// wind carries it by its draft (`air_carried`). A burst's particle FLIES: born at a
// time and place with a velocity (the transform's first column - nothing else is in it), pulled by
// gravity and slowed by the air in closed form, so any time can be asked for and none is stepped to -
// and, in a wind, CARRIED by it: slowed toward the air's own speed as it is slowed, it has gone the air's
// run since it was born (the transform's second column: how far the air had gone then) less what it has
// yet to catch up of the air's speed now.
// Included by effect_sprite.gdshader, effect_smoke.gdshader and effect_speck.gdshader, all with
// render_mode skip_vertex_transform: VERTEX is set in view space here.

#include "res://shaders/whole_hash.gdshaderinc"

uniform float show_time = 0.0;
uniform bool posed = false;
uniform bool drifting = false;
uniform float flicker = 0.0;                   // a drifting mote's flicker, as its look's
uniform vec3 gravity = vec3(0.0, -2.0, 0.0);   // m/s2
uniform float drag = 1.0;                      // 1/s
uniform float glow = 2.0;                      // brighter than white blooms
uniform int shape = 0;                         // 0 orb, 1 streak, 2 flame, 3 puff, 4 star, 5 flake, 6 speck
uniform float stretch = 0.045;                 // a streak's (or a speck's smear's) length per m/s, seconds
uniform float grow = 0.0;                      // sizes added over a life
uniform float waver = 0.0;                     // meters a second of sideways wandering
uniform float twinkle = 0.0;                   // how much its brightness flutters
uniform vec2 sharp = vec2(0.01, 1000.0);       // the depths the lens has sharp, meters along its axis
uniform float defocus = 0.0;                   // past them, a speck's blur: a share of the frame's width per 1/m
uniform vec3 air_carried = vec3(0.0);          // how far the wind has carried the air since show time 0, meters
uniform vec3 air_vel = vec3(0.0);              // the wind's velocity now, m/s (none in still air)
// drifting motes round the camera: the box before the lens they fill (half its width, half its height, how far it reaches,
// meters; none: motes in a place of the scene), how near the lens it starts, and the largest a mote is drawn (its quad, a
// share of the frame's height: one passing the lens is a mote, never a disc)
uniform vec3 around = vec3(0.0);
uniform float around_near = 0.12;
// ...and a finer air for an eye come down close to a thing: how many times smaller all of it is, and how much of it shows
uniform float around_scale = 1.0;
uniform float around_shown = 1.0;
// ...and how much of it is not there now, in a thin spell of what the air or the water carries ([Ebb])
uniform float thinned = 0.0;
const float AROUND_MOST = 0.016;

varying vec4 tint;
varying vec2 corner;
varying float fade;

void vertex() {
	vec3 pos;
	vec3 vel = vec3(0.0);
	float size;
	float hide = 0.0;
	float turn = 0.0;
	fade = 1.0;
	if (drifting) {
		float seed = INSTANCE_CUSTOM.x;
		float speed = INSTANCE_CUSTOM.y;
		vec3 home = MODEL_MATRIX[3].xyz;
		float wv[6];
		float ph[6];
		for (int k = 0; k < 6; k++) {
			wv[k] = mix(0.05, 0.3, lpick(k, seed)) * speed * 6.2831853;
			ph[k] = lpick(k + 6, seed) * 6.2831853;
		}
		float t = show_time;
		pos = home + MODEL_MATRIX[0].xyz * (0.65 * sin(wv[0] * t + ph[0]) + 0.35 * sin(wv[1] * t + ph[1]))
			+ MODEL_MATRIX[1].xyz * (0.65 * sin(wv[2] * t + ph[2]) + 0.35 * sin(wv[3] * t + ph[3]))
			+ MODEL_MATRIX[2].xyz * (0.65 * sin(wv[4] * t + ph[4]) + 0.35 * sin(wv[5] * t + ph[5]));
		size = INSTANCE_CUSTOM.w;
		fade = COLOR.a * (1.0 - flicker * 0.5 * (0.5 + 0.5 * sin(t * 11.0 + seed)) * (0.5 + 0.5 * sin(t * 6.7 + seed * 2.3)));
	} else if (posed) {
		pos = MODEL_MATRIX[3].xyz;
		vel = MODEL_MATRIX[0].xyz;
		size = INSTANCE_CUSTOM.w;
		fade = COLOR.a;
		hide = COLOR.a <= 0.002 ? 1.0 : 0.0;
	} else {
		vec3 p0 = MODEL_MATRIX[3].xyz;
		vec3 v0 = MODEL_MATRIX[0].xyz;
		float born = INSTANCE_CUSTOM.x;
		float life = max(INSTANCE_CUSTOM.y, 0.01);
		float seed = INSTANCE_CUSTOM.z;
		size = INSTANCE_CUSTOM.w;
		float age = show_time - born;
		float u = age / life;
		hide = (age < 0.0 || u > 1.0) ? 1.0 : 0.0;
		age = max(age, 0.0);
		// linear drag, in closed form: where it is and how fast it goes at this age
		float k = max(drag, 0.001);
		float e = exp(-k * age);
		pos = p0 + v0 * (1.0 - e) / k + gravity * (age - (1.0 - e) / k) / k;
		vel = v0 * e + gravity * (1.0 - e) / k;
		// THE WIND, with the same drag: the air's run since its birth, less the lag still to make up (the
		// air's speed changes over seconds, a particle catches up in a fraction of one)
		pos += air_carried - MODEL_MATRIX[1].xyz - air_vel * (1.0 - e) / k;
		vel += air_vel * (1.0 - e);
		pos += waver * age * vec3(sin(age * 6.3 + seed * 40.0), 0.4 * sin(age * 4.1 + seed * 13.0), cos(age * 5.7 + seed * 23.0));
		size *= 1.0 + grow * u;
		fade = smoothstep(0.0, 0.06, u) * (1.0 - smoothstep(0.5, 1.0, u));
		fade *= 1.0 - twinkle * 0.5 * (1.0 + sin(age * 29.0 + seed * 91.0));
		// as thick as it was born (a plume's puff, CardsWork._plume): every other layer's colors are opaque
		fade *= COLOR.a;
		turn = seed * 6.2831 + age * (seed - 0.5) * 6.0;
	}
	vec3 view;
	if (drifting && around.z > 0.0) {
		// where it is in the box, gone by as far as the camera has (and the wind): wrapped into the box, fading at its faces
		vec3 home = MODEL_MATRIX[3].xyz * around_scale;
		vec3 box = around * around_scale;
		float nearest = around_near * around_scale;
		vec3 lo = -box;
		vec3 span = vec3(2.0 * box.xy, box.z - nearest);
		view = lo + mod(home + mat3(VIEW_MATRIX) * (pos * around_scale - home + air_carried * around_scale) + VIEW_MATRIX[3].xyz - lo, span);
		float deep = -view.z;
		size *= around_scale;
		fade *= (1.0 - smoothstep(0.9, 1.0, max(abs(view.x) / box.x, abs(view.y) / box.y)))
			* smoothstep(nearest, nearest * 2.5, deep) * (1.0 - smoothstep(0.8 * box.z, box.z, deep)) * around_shown
			* smoothstep(0.0, 0.12, 1.0 - thinned - lpick(12, INSTANCE_CUSTOM.x) * 0.88);
		// (the projection's own up is turned over on some renderers: its size, never its sign)
		size = min(size, AROUND_MOST * 2.0 * deep / abs(PROJECTION_MATRIX[1][1]));
	} else {
		view = (VIEW_MATRIX * vec4(pos, 1.0)).xyz;
	}
	vec2 c = VERTEX.xy;
	if (shape == 1 || shape == 6) {
		// A STREAK lies along its motion as the camera sees it, longer the faster it goes - and a SPECK
		// smears along its motion as a camera's shutter would, thinner the further: one speck's ink
		// spread over the way it went (a little more, or a fast one would vanish)
		vec2 d = (VIEW_MATRIX * vec4(vel, 0.0)).xy;
		float len = length(d);
		vec2 dir = len > 1e-5 ? d / len : vec2(0.0, 1.0);
		vec2 side = vec2(-dir.y, dir.x);
		float sz = size;
		if (shape == 6) {
			// OUT OF FOCUS past the lens's sharp band (the table), or nearer it, as the room is: the body
			// spreads over the lens's blur at its depth and thins as it spreads - one speck's ink over the
			// disc - so a fly flown off into the room fades as the room's own detail does
			float z = max(-view.z, 0.01);
			float coc = defocus * (max(0.0, 1.0 / sharp.y - 1.0 / z) + max(0.0, 1.0 / z - 1.0 / sharp.x));
			float blur = coc * 2.0 * z / PROJECTION_MATRIX[0][0];
			float body = size / 3.0;
			sz = size + 3.0 * blur;
			fade *= (body * body) / ((body + blur) * (body + blur));
			fade *= max(sz / (sz + len * stretch), 0.5);
		}
		view.xy += dir * c.y * (sz + len * stretch) + side * c.x * sz;
	} else if (shape == 2) {
		// A FLAME stands up from its base
		view.xy += vec2(c.x * size, (c.y + 0.4) * size * 2.0);
	} else {
		float cs = cos(turn);
		float sn = sin(turn);
		view.xy += mat2(vec2(cs, sn), vec2(-sn, cs)) * (c * size);
	}
	// a sprite not alive now is put behind the camera, where nothing is drawn
	VERTEX = hide > 0.5 ? vec3(0.0, 0.0, 1.0) : view;
	NORMAL = vec3(0.0, 0.0, 1.0);
	tint = vec4(COLOR.rgb, 1.0);
	corner = UV;
}
