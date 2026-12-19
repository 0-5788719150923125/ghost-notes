// Static ([SparkBody]): small living sparks on the ground, where and how shaders/ground_ways.gdshaderinc has them go, two to a home.
// Each is a soft bright core that quivers, a few thin arcs feeling for the ground round it, and a pool of its light on the land;
// two that come together have an arc between them while they stay. An arc is never switched on: each swells and dies away on a round
// of its own, taking a new way while it is dark, so nothing flashes. Far off only the core is left, never smaller than a point.
// VERTEX is nothing: COLOR.r says what a face is, over 8 (0 a core, 1 an arc, 2 the arc between two, 3 a pool), COLOR.g which of the
// two it is (0, 1), COLOR.b which arc, over 8; UV is across it (-1 to 1) and along it (0 to 1), on a core and a pool its corner.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://shaders/whole_hash.gdshaderinc"
#include "res://shaders/show_state.gdshaderinc"
#include "res://shaders/land_here.gdshaderinc"
#include "res://shaders/ground_ways.gdshaderinc"

uniform vec3 core_color : source_color = vec3(0.9, 0.96, 1.0);
uniform vec3 arc_color : source_color = vec3(0.3, 0.6, 1.0);
uniform float glow = 2.5;
uniform float arcs = 1.0;             // how far its arcs reach, as a share of how they are made
uniform float flicker = 0.4;          // how much its light wavers
uniform float pooled = 0.25;          // how strongly it lights the ground

const float CLOSE = 110.0;            // how far off its arcs and its pool are seen, its own lengths ([constant SparkBody.CLOSE])
const float AS_SMALL = 0.0011;        // a core's least width, a share of how far off it is

varying flat vec4 light;              // its color's strength, how white it is, what it is, unused

float on_land(vec2 p) {
	return land_at(p).x;
}

void vertex() {
	ivec4 win;
	vec3 cam = eye_cm(MAIN_CAM_INV_VIEW_MATRIX[3].xyz, win);
	VERTEX = vec3(0.0);
	light = vec4(0.0);
	vec3 aside = vec3(0.0);
	ivec2 cell;
	bool seen = cell_of(INSTANCE_ID, win, cell);
	Home h;
	bool lived = lived_in(cell, cam, h) && seen;
	int what = int(COLOR.r * 8.0 + 0.5);
	int who = int(COLOR.g + 0.5);
	if (lived && (who == 0 || meets > 0.0)) {
		Going g = going(cell, h, who);
		float first = h.own * 50.0 + float(who) * 17.0;
		float big = long_cm * mix(0.75, 1.25, pick(cell, who, 14));
		vec3 lies = land_at(g.at);
		// it quivers where it sits, and lies low as it darts
		vec2 p = g.at + vec2(lnoise(vec2(clock * 7.0, first), salt) - 0.5, lnoise(vec2(clock * 7.0, first + 9.0), salt) - 0.5) * big * 0.3;
		vec3 mid = vec3(p.x, lies.x + big * (0.34 - 0.14 * g.run), p.y);
		float far = distance(mid, cam);
		float wavers = 1.0 - flicker * 0.6 * lnoise(vec2(clock * 4.5, first + 3.0), salt);
		float strong = h.near_by * h.shown * wavers * smoothstep(0.1, 0.6, over_water(lies.x));
		float close_by = 1.0 - smoothstep(60.0, CLOSE, far / max(big, 0.1));
		if (what == 0) {
			float r = max(big * 0.34, far * AS_SMALL * 1.6);
			vec3 right = MAIN_CAM_INV_VIEW_MATRIX[0].xyz;
			vec3 up = MAIN_CAM_INV_VIEW_MATRIX[1].xyz;
			VERTEX = mid;
			aside = (right * UV.x + up * UV.y) * r;
			// (drawn larger than it is far off, it is as much fainter)
			light = vec4(strong * mix(0.55, 1.0, big * 0.34 / r), 1.0, 0.0, 0.0);
		} else if (what == 3) {
			vec2 q = g.at + UV * big * 2.6;
			VERTEX = vec3(q.x, on_land(q) + 0.035, q.y);
			light = vec4(strong * pooled * close_by, 0.0, 3.0, 0.0);
		} else if (close_by > 0.0) {
			vec3 from = mid;
			vec3 to;
			float on;
			float bow;
			int way;
			if (what == 1) {
				int arc = int(COLOR.b * 8.0 + 0.5);
				float takes = mix(0.45, 0.95, pick(cell, arc + who * 8, 3));
				float e = clock / takes + pick(cell, arc + who * 8, 4) * 10.0;
				way = int(floor(e)) * 8 + arc + who * 4;
				on = pow(sin(3.14159265 * fract(e)), 2.0) * mix(0.35, 1.0, pick(cell, way, 5)) * mix(1.0, 0.4, g.run);
				float a = 6.2831853 * pick(cell, way, 6);
				vec2 foot = g.at + vec2(cos(a), sin(a)) * big * arcs * mix(0.5, 1.5, pick(cell, way, 7));
				to = vec3(foot.x, on_land(foot) + 0.02, foot.y);
				bow = 0.16 * big;
			} else {
				Going o = going(cell, h, 1 - who);
				vec3 there = land_at(o.at);
				to = vec3(o.at.x, there.x + long_cm * 0.34, o.at.y);
				way = int(floor(clock / 0.4));
				on = g.met * mix(0.7, 1.0, lnoise(vec2(clock * 5.0, first), salt));
				bow = 0.45 * distance(from, to);
			}
			float t = UV.y;
			vec3 dir = to - from;
			float l = max(length(dir), 0.001);
			vec3 side = normalize(cross(dir / l, vec3(0.0, 1.0, 0.001)));
			vec3 lift = cross(side, dir / l);
			float held = sin(3.14159265 * t);
			float knot = t * 5.0 + float(way % 64) * 7.0 * float(what == 1 ? 1 : 0);
			vec2 kink = vec2(lnoise(vec2(knot, first + clock * 3.0), salt + 5u), lnoise(vec2(knot, first + 31.0 + clock * 3.0), salt + 6u)) - 0.5;
			vec3 at = from + dir * t + (side * kink.x + lift * kink.y) * l * 0.55 * held + vec3(0.0, bow * held, 0.0);
			vec3 wide = normalize(cross(dir / l, cam - at));
			VERTEX = at + wide * UV.x * max(big * 0.035 * (1.0 - 0.5 * t), far * AS_SMALL * 0.6);
			light = vec4(strong * on * close_by, 0.35, 1.0, 0.0);
		}
		mat3 way;
		VERTEX = laid(VERTEX, way) + aside * 0.01;
	}
}

void fragment() {
	int what = int(light.z + 0.5);
	float r = what == 1 ? abs(UV.x) : length(UV);
	float a = max(1.0 - r, 0.0);
	float in_it = what == 0 ? a * a * 0.45 + smoothstep(0.55, 1.0, a) : what == 1 ? a : a * a * a;
	ALBEDO = mix(arc_color, core_color, what == 0 ? smoothstep(0.3, 0.75, a) : light.y) * in_it * light.x * glow;
	ALPHA = 1.0;
}
