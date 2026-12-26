// Small creatures on the ground ([GroundLife], [CritterBody]), each where it was walked ahead of time (shaders/ground_tracks.gdshaderinc)
// or, of a kind too many for that, where shaders/ground_ways.gdshaderinc puts it: here it goes by bounds or walks, sits up as it
// stops and looks round, feeds, cleans itself, flies.
//
// A FOOT IS PUT DOWN AND STAYS: while it is down it goes back under the body as far as the body has stepped on, then swings ahead.
// VERTEX is in lengths of it, its feet at 0 and its nose toward +z; COLOR.r its slot over 8, COLOR.g its shade, COLOR.a 0 on its first pair of legs, COLOR.b which part
// it is over 8 (0 body, 1 head, 2 fore leg, 3 hind leg, 4 tail, 5 a hair it swims by, 6 a wing). UV2 is on a leg its step's phase and how far down it is, on the
// tail how far along, on a feeler which side it is and how far along, on a wing the same; UV how far along the body and round it.
//
// With CLEAR defined it is one that is seen through (ground_life_clear.gdshader): blended over what is behind it, never cut out.
#include "res://shaders/whole_hash.gdshaderinc"
#include "res://shaders/show_state.gdshaderinc"
#include "res://shaders/land_here.gdshaderinc"
#include "res://shaders/ground_ways.gdshaderinc"
#include "res://shaders/ground_tracks.gdshaderinc"

uniform float bounds_by = 1.0;        // 1 goes by bounds, 0 walks
uniform float sits = 0.5;             // how many of its stops it sits up in
uniform float stride = 1.2;           // how far a step takes it (its lengths)
uniform vec2 hips = vec2(-0.15, 0.2);   // forward and up, as its neck and its tail's root
uniform vec2 neck = vec2(0.2, 0.28);
uniform vec2 tail_at = vec2(-0.3, 0.2);
uniform float gloss = 0.0;            // 0 fur, 1 shell
uniform float glassy = 0.0;           // 1 a drop of jelly lit through: its edge bright, what is in it showing
uniform vec2 wing_at = vec2(0.1, 0.2);   // forward and aside, its wings' roots
uniform float lash = 0.0;             // how far its tail whips from side to side as it swims (its lengths)
uniform float swims = 0.0;            // 1 off the ground it swims: its legs kick and trail (a stride a kick)
uniform vec4 fore_leg[3];             // its right fore and hind leg as built: hip, knee, foot, and how thick
uniform vec4 hind_leg[3];
uniform vec3 back_color : source_color = vec3(0.4, 0.2, 0.08);
uniform vec3 other_color : source_color = vec3(0.8, 0.7, 0.55);

varying vec3 at_w;
varying flat float own;
varying flat float left;              // how many of its points are drawn, 0 to 1

vec2 pitched(vec2 zy, vec2 pin, float a) {
	vec2 d = zy - pin;
	return pin + vec2(d.x * cos(a) - d.y * sin(a), d.y * cos(a) + d.x * sin(a));
}

vec3 swung(vec3 d, vec3 from, vec3 to) {
	vec3 w = cross(from, to);
	return d + cross(w, d) + cross(w, cross(w, d)) / max(1.0 + dot(from, to), 0.05);
}

// A point of a leg `u` of the way down it as its foot is held `to` from its hip (its right leg's), its knee outward.
vec3 stroked(vec3 v, inout vec3 n, vec4 leg[3], float u, vec3 to) {
	vec3 side = vec3(v.x < 0.0 ? -1.0 : 1.0, 1.0, 1.0);
	v *= side;
	n *= side;
	vec3 upper = leg[1].xyz - leg[0].xyz;
	vec3 lower = leg[2].xyz - leg[1].xyz;
	float a = length(upper);
	float b = length(lower);
	float d = clamp(length(to), abs(a - b) + 0.001, (a + b) * 0.999);
	vec3 way = normalize(to);
	float along = (d * d + a * a - b * b) / (2.0 * d);
	vec3 aside = normalize(vec3(1.0, 0.0, 0.0) - way * way.x);
	vec3 knee = leg[0].xyz + way * along + aside * sqrt(max(a * a - along * along, 0.0));
	vec3 foot = leg[0].xyz + way * d;
	bool high = u < 0.451;
	float part_down = high ? u / 0.45 : (u - 0.45) / 0.55;
	vec3 off = v - (high ? mix(leg[0].xyz, leg[1].xyz, part_down) : mix(leg[1].xyz, leg[2].xyz, part_down));
	vec3 was = high ? upper / a : lower / b;
	vec3 now = high ? (knee - leg[0].xyz) / a : (foot - knee) / b;
	// (its toes point on down the leg, long and webbed)
	if (u > 0.99 && off.z > leg[0].w) {
		off = was * leg[0].w * 3.0 + vec3((off.x) * 4.0, 0.0, 0.0);
	}
	v = (high ? mix(leg[0].xyz, knee, part_down) : mix(knee, foot, part_down)) + swung(off, was, now);
	n = swung(n, was, now) * side;
	return v * side;
}

void vertex() {
	ivec4 win;
	vec3 cam = eye_cm(MAIN_CAM_INV_VIEW_MATRIX[3].xyz, win);
	vec3 v = VERTEX;
	vec3 n = NORMAL;
	VERTEX = vec3(0.0);
	ivec2 cell;
	Home h;
	Track k;
	k.over = 0.0;
	k.busy = 0.0;
	k.flying = 0.0;
	k.bank = 0.0;
	k.climbs = 0.0;
	bool lived;
	if (tracked) {
		cell = ivec2(INSTANCE_ID, 7919);
		lived = track_of(INSTANCE_ID, cam, h, k);
	} else {
		bool seen = cell_of(INSTANCE_ID, win, cell);
		lived = lived_in(cell, cam, h) && seen;
	}
	own = h.own;
	left = h.near_by;
	if (lived) {
		Going g;
		if (tracked) {
			g = k.going;
		} else {
			g = going(cell, h, 0);
		}
		// looking round: a quick turn of the head, held (a jelly body has no neck: its front is one with the rest)
		float glance = clock / 0.85 + h.own * 31.0;
		int look_at = int(floor(glance));
		float look = (mix(pick(cell, look_at - 1, 11), pick(cell, look_at, 11), smoothstep(0.0, 0.2, fract(glance))) - 0.5) * 2.2 * g.stopped * (1.0 - abs(k.busy) * 0.7) * (1.0 - flows);
		float feeds = clamp(k.busy, 0.0, 1.0);
		float cleans = clamp(-k.busy, 0.0, 1.0);
		float up = g.stopped * step(pick(cell, g.k, 12), sits);
		float phase = 6.2831853 * g.gone / (stride * long_cm);
		float swim = swims * k.flying;

		int part = int(COLOR.b * 8.0 + 0.5);
		// (its first pair of legs, by where their hips are)
		bool front = COLOR.a < 0.5;
		if (part == 1) {
			float c = cos(look);
			float s = sin(look);
			v.xz = vec2(c * v.x + s * (v.z - neck.x), c * (v.z - neck.x) - s * v.x + neck.x);
			n.xz = vec2(c * n.x + s * n.z, c * n.z - s * n.x);
			// (its nose level again as it sits up, down and nibbling as it feeds)
			float nod = -up * 0.6 - feeds * (0.32 + 0.1 * sin(clock * 13.0 + h.own * 40.0) * step(0.35, pick(cell, look_at, 13)));
			v.zy = pitched(v.zy, neck, nod);
			n.zy = pitched(n.zy, vec2(0.0), nod);
			// its feelers tap before it, each in its own time
			float tap = sin(clock * (6.0 + 5.0 * g.run) + UV2.x * 1.9 + h.own * 40.0);
			v.y += UV2.y * 0.05 * tap;
			v.x += UV2.y * 0.03 * UV2.x * sin(clock * 2.3 + UV2.x + h.own * 30.0);
		} else if ((part == 2 || part == 3) && swim > 0.0) {
			// a kick: its legs drawn up, thrust out and back together, and trailed straight behind it as it glides, its arms along it
			float fold = 0.5 + 0.5 * sin(phase);
			float bulge = sin(fold * 3.14159265);
			vec3 stands = v;
			vec3 stood = n;
			if (front) {
				float whole = length(fore_leg[1].xyz - fore_leg[0].xyz) + length(fore_leg[2].xyz - fore_leg[1].xyz);
				v = stroked(v, n, fore_leg, UV2.y, whole * (mix(vec3(0.2, -0.2, -0.9), vec3(0.3, -0.15, 0.6), fold) + vec3(0.45 * bulge, 0.0, 0.0)));
			} else {
				float whole = length(hind_leg[1].xyz - hind_leg[0].xyz) + length(hind_leg[2].xyz - hind_leg[1].xyz);
				v = stroked(v, n, hind_leg, UV2.y, whole * (mix(vec3(0.06, -0.02, -0.98), vec3(0.18, -0.02, -0.14), fold) + vec3(0.16 * bulge, 0.0, 0.0)));
			}
			v = mix(stands, v, swim);
			n = mix(stood, n, swim);
		} else if (part == 2 || part == 3) {
			if (bounds_by > 0.5) {
				v.z += stride * 0.22 * sin(phase + UV2.x) * UV2.y * g.run;
				v.y += 0.09 * max(cos(phase + UV2.x), 0.0) * UV2.y * g.run;
			} else {
				const float DOWN = 0.62;
				float at = fract((phase + UV2.x) / 6.2831853);
				float swing = clamp((at - DOWN) / (1.0 - DOWN), 0.0, 1.0);
				float ahead = at < DOWN ? 0.5 - at / DOWN : -0.5 + smoothstep(0.0, 1.0, swing);
				v.z += stride * DOWN * ahead * UV2.y * (1.0 - k.flying);
				v.y += 0.11 * sin(swing * 3.14159265) * UV2.y * (1.0 - k.flying);
			}
			// in the air they hang, drawn in; one cleaning itself rubs its fore feet together before its face
			v.y -= k.flying * 0.05 * UV2.y;
			v.x *= 1.0 - k.flying * 0.35 * UV2.y;
			if (front) {
				float rub = sin(clock * 21.0 + h.own * 30.0);
				v.x *= 1.0 - cleans * 0.82 * UV2.y;
				v.y += cleans * (0.09 + 0.02 * rub * sign(v.x)) * UV2.y;
				v.z += cleans * (0.1 + 0.035 * rub * sign(v.x)) * UV2.y;
			}
			if (part == 2) {
				v.y += up * 0.09 * UV2.y;
				v.z -= up * 0.04 * UV2.y;
			}
		} else if (part == 4) {
			float lay = g.run * 0.75 * bounds_by;
			v.zy = pitched(v.zy, tail_at, lay);
			n.zy = pitched(n.zy, vec2(0.0), lay);
			float flick = sin(clock * 1.7 + h.own * 40.0) * 0.06 + g.stopped * 0.07 * sin(clock * 17.0) * step(0.72, pick(cell, look_at, 13));
			v.x += flick * UV2.x * UV2.x + lash * sin(clock * 11.0 - UV2.x * 9.0 + h.own * 40.0) * UV2.x;
			v.z -= flick * 0.8 * UV2.x * UV2.x;
		}
		if (part == 6) {
			// folded back along its body at rest, spread and a blur in the air
			vec2 root = vec2(UV2.x * wing_at.y, wing_at.x);
			vec2 d = v.xz - root;
			float back = UV2.x * mix(1.3, 0.25, k.flying);
			d = vec2(cos(back) * d.x + sin(back) * d.y, cos(back) * d.y - sin(back) * d.x);
			v.xz = root + d;
			v.y += UV2.y * k.flying * 0.42 * sin(clock * 1130.0 + h.own * 60.0);
			n = vec3(0.0, 1.0, 0.0);
		}
		if (part == 5) {
			// (they beat in waves down its length)
			v.z += UV2.y * 0.05 * sin(clock * 9.0 - UV2.x);
		} else if (glassy > 0.0 && part != 2 && part != 3) {
			v.x += 0.025 * sin(clock * 1.3 + v.z * 5.0 + h.own * 40.0);
			v.y *= 1.0 + 0.05 * sin(clock * 0.9 + v.z * 3.0 + h.own * 20.0);
		}
		// sitting up: all before its hips rises about them
		if (part < 3) {
			float lean = up * 0.95 * (part == 0 ? smoothstep(hips.x - 0.1, hips.x + 0.12, v.z) : 1.0);
			v.zy = pitched(v.zy, hips, lean);
			n.zy = pitched(n.zy, vec2(0.0), lean);
		}
		// (it bounds on the ground alone)
		float leaps = bounds_by * g.run * (1.0 - k.flying);
		float tip = leaps * 0.26 * sin(phase);
		v.zy = pitched(v.zy, vec2(0.0, 0.15), tip);
		n.zy = pitched(n.zy, vec2(0.0), tip);
		v.y += leaps * 0.16 * max(sin(phase + 0.9), 0.0);
		// (its body rides a little as its legs take turns; flying it banks into a turn and lifts its nose)
		if (part < 2 || part == 4) {
			v.y += (1.0 - bounds_by) * g.run * 0.012 * sin(phase * 2.0);
			v.x += (1.0 - bounds_by) * g.run * 0.014 * sin(phase);
		}
		if (k.flying > 0.0) {
			// (a swimmer points the way it goes)
			float lift = mix(k.flying * clamp(k.climbs * 0.5 + 0.12, -0.4, 0.8), atan(k.climbs), swim);
			v.zy = pitched(v.zy, vec2(0.0, 0.15), lift);
			n.zy = pitched(n.zy, vec2(0.0), lift);
			v.xy = pitched(v.xy, vec2(0.0, 0.15), k.bank);
			n.xy = pitched(n.xy, vec2(0.0), k.bank);
		}
		else {
			// (on its legs it bends into a turn, head and tail to the inside: k.bank is how hard it is turning)
			float bow = k.bank * 1.6 * (1.0 - flows);
			v.x += bow * v.z * v.z;
			n.x -= bow * 2.0 * v.z * n.z;
			n = normalize(n);
		}

		// (a jelly body draws in as it turns, as broad again as it is shorter, and lies bowed from its front to its back)
		vec2 flowed = vec2(0.0);
		float faced = g.yaw;
		if (flows > 0.0 && k.flying <= 0.0) {
			vec4 lies_so = tracked ? jelly_track(INSTANCE_ID) : jelly_way(cell, h);
			float short_by = 1.0 - 0.4 * flows * lies_so.w;
			lies_so.yz *= flows;
			vec3 slice = bowed(lies_so, v.z);
			faced = lies_so.x + slice.z;
			flowed = slice.xy * short_by;
			// (what lies inside the bend is pressed together and never past the middle of it, so it makes no corner)
			float aside = v.x / sqrt(short_by);
			float bends = 2.0 * mix(-lies_so.z, lies_so.y, smoothstep(-0.35, 0.35, v.z)) / short_by;
			v = vec3(aside / (1.0 + max(bends * aside, 0.0) * 1.5), v.y / sqrt(short_by), 0.0);
			n = normalize(n * vec3(sqrt(short_by), sqrt(short_by), 1.0 / short_by));
		}
		float big = long_cm * mix(0.85, 1.15, pick(cell, 0, 14));
		v *= big;
		flowed *= big;
		float c = cos(faced);
		float s = sin(faced);
		v.xz = vec2(c * v.x + s * v.z, c * v.z - s * v.x) + flowed;
		n.xz = vec2(c * n.x + s * n.z, c * n.z - s * n.x);
		vec2 p = g.at;
		vec3 lies = land_at(p);
		v.y += lies.x + k.over + dot(lies.yz, v.xz) * (1.0 - smoothstep(0.0, long_cm * 0.1, k.over));
		mat3 way;
		VERTEX = laid(vec3(p.x + v.x, v.y, p.y + v.z), way);
		NORMAL = normalize(way * n);
	}
	at_w = VERTEX;
}

void fragment() {
#ifndef CLEAR
	if (left < 1.0 && fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))) >= left) {
		discard;
	}
#endif
	int slot = int(COLOR.r * 8.0 + 0.5);
	if (dot(NORMAL, VIEW) < 0.0) {
		NORMAL = -NORMAL;
	}
	if (slot == 4) {
		// a wing: seen through by leaving out every other point, veined, shining
		if ((int(FRAGCOORD.x) + int(FRAGCOORD.y)) % 2 == 0) {
			discard;
		}
		ALBEDO = mix(other_color, vec3(0.75, 0.8, 0.85), 0.7) * (0.55 + 0.45 * smoothstep(0.02, 0.09, abs(fract(UV.y * 4.0) - 0.5)));
		ROUGHNESS = 0.2;
		SPECULAR = 0.7;
	}
	vec3 c = slot == 1 ? other_color : slot == 2 ? vec3(0.015) : slot == 3 ? other_color * 0.75 : back_color;
	c *= mix(0.8, 1.2, own);
	if (glassy > 0.0 && slot != 2) {
		// lit from behind, as under a microscope: thin at its edge and bright there, grains and a dark heart in the middle
		float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		float bits = smoothstep(0.58, 0.8, lnoise(vec2(UV.y * 11.0, UV.x * 9.0) + own * 30.0, 67u));
		float heart = slot == 0 || slot == 1 ? 1.0 - smoothstep(0.1, 0.17, distance(vec2(UV.x, facing), vec2(0.55, 1.0))) : 0.0;
		vec3 jelly = mix(back_color * 0.5, back_color * 1.3 + 0.05, pow(1.0 - facing, 1.6));
		jelly = mix(jelly, other_color, bits * 0.55 * facing);
		c = mix(jelly, other_color * 0.45, heart * 0.8) * mix(0.8, 1.2, own);
#ifdef CLEAR
		// (what is behind it is seen through the middle of it, less at its edge, where the jelly is looked along, and where there
		// is something in it)
		float rim = smoothstep(0.55, 0.95, 1.0 - facing);
		c = mix(c, other_color * 0.6, rim * 0.6);
		float thick = mix(0.3, 0.92, pow(1.0 - facing, 1.2));
		thick = max(thick, max(heart * 0.62, bits * 0.42 * facing));
		ALPHA = mix(1.0, slot == 5 || slot == 1 ? thick * 0.8 : thick, glassy) * left;
		EMISSION = c * 0.12 * glassy;
#else
		EMISSION = c * 0.3 * glassy;
#endif
		ROUGHNESS = 0.18;
		SPECULAR = 0.6;
	} else if (slot == 2) {
#ifdef CLEAR
		ALPHA = 0.8 * left;
#endif
		ROUGHNESS = 0.1;
		SPECULAR = 0.6;
	} else if (gloss > 0.5 && slot == 0) {
		// a shell: ridges down it, its color turning as it is seen aslant
		float ridge = 0.5 + 0.5 * cos(UV.y * 6.2831853 * 9.0);
		c = mix(c, c.gbr * 1.5 + 0.02, 0.55 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0)) * mix(0.75, 1.1, ridge);
		ROUGHNESS = 0.22;
		SPECULAR = 0.75;
	} else if (gloss > 0.5) {
		ROUGHNESS = 0.45;
		SPECULAR = 0.5;
	} else {
		c *= 0.72 + 0.5 * lnoise(vec2(UV.y * 34.0, UV.x * 12.0), 61u);
		ROUGHNESS = 0.9;
		SPECULAR = 0.15;
		BACKLIGHT = c * 0.2;
	}
	if (slot != 4) {
		ALBEDO = climed(clouded(c * COLOR.g, at_w), (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, 0.0);
	}
}
