// Small creatures on the ground round the camera ([GroundLife], [CritterBody]), each where shaders/ground_ways.gdshaderinc puts it:
// here it goes by bounds or walks, sits up as it stops and looks round.
// VERTEX is in lengths of it, its feet at 0 and its nose toward +z; COLOR.r its slot over 8, COLOR.g its shade, COLOR.b which part
// it is over 8 (0 body, 1 head, 2 fore leg, 3 hind leg, 4 tail, 5 a hair it swims by). UV2 is on a leg its step's phase and how far down it is, on the
// tail how far along; UV how far along the body and round it.
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

#include "res://shaders/whole_hash.gdshaderinc"
#include "res://shaders/show_state.gdshaderinc"
#include "res://shaders/land_here.gdshaderinc"
#include "res://shaders/ground_ways.gdshaderinc"

uniform float bounds_by = 1.0;        // 1 goes by bounds, 0 walks
uniform float sits = 0.5;             // how many of its stops it sits up in
uniform float stride = 1.2;           // how far a step takes it (its lengths)
uniform vec2 hips = vec2(-0.15, 0.2);   // forward and up, as its neck and its tail's root
uniform vec2 neck = vec2(0.2, 0.28);
uniform vec2 tail_at = vec2(-0.3, 0.2);
uniform float gloss = 0.0;            // 0 fur, 1 shell
uniform float glassy = 0.0;           // 1 a drop of jelly lit through: its edge bright, what is in it showing
uniform float lash = 0.0;             // how far its tail whips from side to side as it swims (its lengths)
uniform vec3 back_color : source_color = vec3(0.4, 0.2, 0.08);
uniform vec3 other_color : source_color = vec3(0.8, 0.7, 0.55);

varying vec3 at_w;
varying flat float own;

vec2 pitched(vec2 zy, vec2 pin, float a) {
	vec2 d = zy - pin;
	return pin + vec2(d.x * cos(a) - d.y * sin(a), d.y * cos(a) + d.x * sin(a));
}

void vertex() {
	ivec4 win;
	vec3 cam = eye_cm(MAIN_CAM_INV_VIEW_MATRIX[3].xyz, win);
	vec3 v = VERTEX;
	vec3 n = NORMAL;
	VERTEX = vec3(0.0);
	ivec2 cell;
	bool seen = cell_of(INSTANCE_ID, win, cell);
	Home h;
	bool lived = lived_in(cell, cam, h) && seen;
	own = h.own;
	if (lived) {
		Going g = going(cell, h, 0);
		// looking round: a quick turn of the head, held
		float glance = clock / 0.85 + h.own * 31.0;
		int look_at = int(floor(glance));
		float look = (mix(pick(cell, look_at - 1, 11), pick(cell, look_at, 11), smoothstep(0.0, 0.2, fract(glance))) - 0.5) * 2.2 * g.stopped;
		float up = g.stopped * step(pick(cell, g.k, 12), sits);
		float phase = 6.2831853 * g.gone / (stride * long_cm);

		int part = int(COLOR.b * 8.0 + 0.5);
		if (part == 1) {
			float c = cos(look);
			float s = sin(look);
			v.xz = vec2(c * v.x + s * (v.z - neck.x), c * (v.z - neck.x) - s * v.x + neck.x);
			n.xz = vec2(c * n.x + s * n.z, c * n.z - s * n.x);
			// (its nose level again as it sits up)
			v.zy = pitched(v.zy, neck, -up * 0.6);
			n.zy = pitched(n.zy, vec2(0.0), -up * 0.6);
		} else if (part == 2 || part == 3) {
			v.z += stride * 0.22 * sin(phase + UV2.x) * UV2.y * g.run;
			v.y += 0.09 * max(cos(phase + UV2.x), 0.0) * UV2.y * g.run;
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
		float tip = bounds_by * g.run * 0.26 * sin(phase);
		v.zy = pitched(v.zy, vec2(0.0, 0.15), tip);
		n.zy = pitched(n.zy, vec2(0.0), tip);
		v.y += bounds_by * g.run * 0.16 * max(sin(phase + 0.9), 0.0);

		v *= long_cm * mix(0.85, 1.15, pick(cell, 0, 14)) * h.near_by * mix(0.6, 1.0, h.shown);
		v.y -= (1.0 - h.shown) * long_cm * 0.7;
		float c = cos(g.yaw);
		float s = sin(g.yaw);
		v.xz = vec2(c * v.x + s * v.z, c * v.z - s * v.x);
		n.xz = vec2(c * n.x + s * n.z, c * n.z - s * n.x);
		vec2 p = g.at;
		vec3 lies = land_at(p);
		v.y += lies.x + dot(lies.yz, v.xz);
		mat3 way;
		VERTEX = laid(vec3(p.x + v.x, v.y, p.y + v.z), way);
		NORMAL = normalize(way * n);
	}
	at_w = VERTEX;
}

void fragment() {
	int slot = int(COLOR.r * 8.0 + 0.5);
	if (dot(NORMAL, VIEW) < 0.0) {
		NORMAL = -NORMAL;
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
		EMISSION = c * 0.3 * glassy;
		ROUGHNESS = 0.18;
		SPECULAR = 0.6;
	} else if (slot == 2) {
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
	ALBEDO = climed(clouded(c * COLOR.g, at_w), (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, 0.0);
}
