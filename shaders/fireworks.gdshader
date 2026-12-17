// Fireworks over what stands (see src/world/fireworks.gd, src/world/fireworks_part.gd): each shell live now a slot of sprites -
// its flash as it bursts, its rocket, the sparks it sheds rising, and each star with the pieces of its trail - all placed from
// show time alone. A star flies from its burst under drag and gravity in closed form (Fireworks.flown), so any moment is drawn
// and none is stepped to; a trail's piece runs between where its star was two moments before. A frame hands it the shells live
// now (`shell_*`, slot by slot) and draws only their slots; nothing else changes.
// What each kind of shell is comes from data (data/shells/, Fireworks.shell_rows): its flight, its stars, how they fly out and
// where its second color shows. SLOTS, RISE, STARS, GHOSTS and SHAPES are Fireworks' constants of the same names; a sprite's
// slot and part come from INSTANCE_ID.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform, fog_disabled;

#include "res://shaders/whole_hash.gdshaderinc"

#define SLOTS 32
#define RISE 24
#define STARS 96
#define GHOSTS 4
#define SHAPES 8

uniform float show_time = 0.0;
uniform float glow = 1.8;                 // brighter than white blooms
uniform float life_spread = 0.0;          // how much a star's life varies, either way (a share; the show's)
uniform vec4 shell_site[SLOTS];           // where it is sent up from (m), when (s)
uniform vec4 shell_at[SLOTS];             // where it bursts (m), when (s)
uniform vec4 shell_form[SLOTS];           // its kind (its index among the show's shells), its number (0-1), its radius (m), its stars' life (s)
uniform vec4 shell_color[SLOTS];          // its stars' color, linear
uniform vec4 shell_color_2[SLOTS];        // its second, where its kind shows one
uniform vec4 shape_flight[SHAPES];        // each kind's drag (1/s), droop (radii/s2), trail (s between samples), crackle (share)
uniform vec4 shape_stars[SHAPES];         // each kind's stars, when they split (s, 0 never), how they fly out (0 a ball, 1 a ring) and
                                          // where its second color shows (0 nowhere, 1 every other star, 2 its trails, 3 split stars)
uniform vec4 shape_look[SHAPES];          // each kind's dimming to embers as its stars die

const int PER = 2 + RISE + STARS * GHOSTS;
const float SPARK_LIFE = 0.6;
const vec3 HOT = vec3(1.0, 0.9, 0.75);
const vec3 SPARK = vec3(1.0, 0.55, 0.2);
const vec3 EMBER = vec3(1.0, 0.42, 0.12);

varying vec3 tint;
varying vec2 corner;
varying flat int form;   // 0 a round sprite, 1 a streak from its head (corner.y 0) to its tail (1)

// A number 0..1 from [param x], in whole numbers (Fireworks._h draws the same)
float h1(float x) {
	return lcell(int(floor(x * 4096.0)), 0, 2246822519u);
}

vec3 flown(vec3 p0, vec3 v0, float age, float k, float g) {
	float e = exp(-k * age);
	float a = (1.0 - e) / k;
	return p0 + v0 * a - vec3(0.0, g, 0.0) * (age - a) / k;
}

vec3 flown_vel(vec3 v0, float age, float k, float g) {
	float e = exp(-k * age);
	return v0 * e - vec3(0.0, g, 0.0) * (1.0 - e) / k;
}

// shell s's rocket tau seconds after it was sent up: slowing as it climbs, swaying a little (Fireworks.rocket_at)
vec3 rocket(int s, float tau) {
	vec3 a = shell_site[s].xyz;
	vec3 b = shell_at[s].xyz;
	float rise = max(shell_at[s].w - shell_site[s].w, 0.05);
	float u = clamp(tau / rise, 0.0, 1.0);
	float up = 1.0 - (1.0 - u) * (1.0 - u);
	float n = shell_form[s].y * 100.0;
	float sway = 0.012 * u * (1.0 - u);
	return vec3(mix(a.x, b.x, u) + sin(tau * 9.0 + n) * sway, mix(a.y, b.y, up), mix(a.z, b.z, u) + cos(tau * 7.0 + n * 1.3) * sway);
}

vec3 sphere(float i, float n, float num) {
	float z = 1.0 - 2.0 * (i + 0.5) / n;
	float r = sqrt(max(0.0, 1.0 - z * z));
	float phi = i * 2.39996323 + num * 6.2831853;
	vec3 d = vec3(r * cos(phi), z, r * sin(phi));
	d += (vec3(h1(i + num * 91.0), h1(i * 1.7 + num * 53.0), h1(i * 2.3 + num * 37.0)) - 0.5) * 0.16;
	return normalize(d);
}

vec3 ring(float i, float n, float num) {
	float tilt = (h1(num * 13.0) - 0.5) * 1.6;
	float turn = h1(num * 29.0) * 6.2831853;
	vec3 nrm = vec3(sin(tilt) * cos(turn), cos(tilt), sin(tilt) * sin(turn));
	vec3 u = normalize(cross(nrm, abs(nrm.x) < 0.9 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 0.0, 1.0)));
	vec3 w = cross(nrm, u);
	float a = 6.2831853 * (i + 0.5) / n + num * 6.2831853;
	return u * cos(a) + w * sin(a);
}

// star i of shell s (of kind `shape`), age seconds after it burst (Fireworks.star_at)
vec3 star(int s, int shape, float i, float age) {
	vec4 fl = shape_flight[shape];
	float k = fl.x;
	float radius = shell_form[s].z;
	float g = fl.y * radius;
	float num = shell_form[s].y;
	float n = shape_stars[shape].x;
	float split = shape_stars[shape].y;
	vec3 at = shell_at[s].xyz;
	if (split > 0.0) {
		// a star of a kind that splits is one of four its parent splits into
		float p = floor(i / 4.0);
		float c = i - p * 4.0;
		vec3 d = sphere(p, n / 4.0, num);
		vec3 v0 = d * radius * k * 0.95;
		if (age < split) {
			return flown(at, v0, age, k, g);
		}
		vec3 ps = flown(at, v0, split, k, g);
		vec3 vs = flown_vel(v0, split, k, g);
		vec3 u = normalize(cross(d, abs(d.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
		vec3 w = cross(d, u);
		float a = c * 1.5707963 + num * 6.2831853;
		return flown(ps, vs * 0.5 + (u * cos(a) + w * sin(a)) * radius * k * 0.55, age - split, k, g);
	}
	vec3 dir = shape_stars[shape].z > 0.5 ? ring(i, n, num) : sphere(i, n, num);
	float speed = radius * k * mix(0.9, 1.04, h1(i * 3.1 + num * 17.0));
	return flown(at, dir * speed, age, k, g);
}

void vertex() {
	int s = INSTANCE_ID / PER;
	int part = INSTANCE_ID - s * PER;
	vec2 c = VERTEX.xy;
	bool shown = false;
	vec3 head = vec3(0.0);
	vec3 tail = vec3(0.0);
	float width = 0.0;
	float bright = 0.0;
	vec3 col = vec3(0.0);
	int f = 0;
	vec4 fm = shell_form[s];
	int shape = clamp(int(fm.x + 0.5), 0, SHAPES - 1);
	float num = fm.y;
	float radius = fm.z;
	float age = show_time - shell_at[s].w;     // since it burst
	float tau = show_time - shell_site[s].w;   // since it was sent up
	vec3 c1 = shell_color[s].rgb;
	vec3 c2 = shell_color_2[s].rgb;
	if (part == 0) {
		// THE FLASH as it bursts
		if (age >= 0.0 && age < 0.22) {
			shown = true;
			head = shell_at[s].xyz;
			width = radius * mix(0.28, 0.12, age / 0.22);
			bright = 0.55 * exp(-age * 16.0);
			col = mix(HOT, c1, 0.3);
		}
	} else if (part == 1) {
		// THE ROCKET, a hot head drawing a short tail
		if (tau >= 0.0 && age < 0.0) {
			shown = true;
			f = 1;
			head = rocket(s, tau);
			tail = rocket(s, max(tau - 0.16, 0.0));
			width = radius * 0.05;
			bright = 1.1;
			col = HOT;
		}
	} else if (part < 2 + RISE) {
		// A SPARK it sheds rising, falling behind it and dying
		float j = float(part - 2);
		float rise = shell_at[s].w - shell_site[s].w;
		float born = rise * (j + h1(j * 1.3 + num * 71.0)) / float(RISE);
		float sa = tau - born;
		float life = SPARK_LIFE * mix(0.6, 1.2, h1(j * 2.9 + num * 41.0));
		if (sa >= 0.0 && sa < life) {
			vec3 p0 = rocket(s, born);
			vec3 v0 = (vec3(h1(j * 5.1 + num * 11.0), h1(j * 6.7 + num * 13.0), h1(j * 7.3 + num * 17.0)) - 0.5) * radius * 0.5
				- vec3(0.0, radius * 0.3, 0.0);
			shown = true;
			f = 1;
			head = flown(p0, v0, sa, 3.0, radius * 0.8);
			tail = flown(p0, v0, max(sa - 0.06, 0.0), 3.0, radius * 0.8);
			width = radius * 0.022;
			bright = 1.0 * (1.0 - sa / life);
			col = SPARK;
		}
	} else {
		// A STAR, or a piece of the trail behind it
		int q = part - 2 - RISE;
		int si = q / GHOSTS;
		int gi = q - si * GHOSTS;
		float i = float(si);
		float g = float(gi);
		vec4 fl = shape_flight[shape];
		float n = shape_stars[shape].x;
		float split = shape_stars[shape].y;
		int second = int(shape_stars[shape].w + 0.5);
		float ember = shape_look[shape].x;
		float life = fm.w * mix(1.0 - life_spread, 1.0 + life_spread, h1(i * 4.7 + num * 29.0));
		bool child = split > 0.0 && mod(i, 4.0) > 0.5;
		if (i < n && age >= 0.0 && age < life && !(child && age < split)) {
			float u = age / life;
			float fade = 1.0 - smoothstep(0.45, 1.0, u);
			// a dying star glitters out
			if (fl.w > 0.0 && u > 1.0 - fl.w) {
				fade *= step(0.45, h1(floor(age * 26.0) + i * 7.13 + num * 3.0)) * 1.8;
			}
			vec3 base = c1;
			if (second == 1 && mod(i, 2.0) > 0.5) {
				base = c2;
			} else if (second == 2 && gi > 0) {
				base = c2;
			} else if (second == 3 && age >= split) {
				base = c2;
			}
			if (ember > 0.0) {
				base = mix(base, base * EMBER, ember * smoothstep(0.2, 0.9, u));
			}
			col = mix(HOT, base, smoothstep(0.0, 0.3, age));
			shown = true;
			if (gi == 0) {
				head = star(s, shape, i, age);
				width = radius * 0.09;
				bright = fade * (1.0 + 0.8 * exp(-age * 10.0));
			} else {
				float dt = fl.z;
				float a0 = max(age - (g - 1.0) * dt, 0.0);
				float a1 = max(age - g * dt, 0.0);
				if (child) {
					// a split star's trail starts where it split
					a0 = max(a0, split);
					a1 = max(a1, split);
				}
				f = 1;
				head = star(s, shape, i, a0);
				tail = star(s, shape, i, a1);
				width = radius * 0.045 * (1.0 - 0.45 * (g - 1.0) / float(GHOSTS - 1));
				bright = fade * 0.9 * (1.0 - (g - 0.5) / float(GHOSTS));
			}
		}
	}
	vec3 hv = (VIEW_MATRIX * (MODEL_MATRIX * vec4(head, 1.0))).xyz;
	vec3 view;
	if (f == 1) {
		vec3 tv = (VIEW_MATRIX * (MODEL_MATRIX * vec4(tail, 1.0))).xyz;
		vec2 d = tv.xy - hv.xy;
		float len = length(d);
		vec2 dir = len > 1e-6 ? d / len : vec2(0.0, -1.0);
		vec2 side = vec2(-dir.y, dir.x);
		float along = 0.5 - c.y;
		view = mix(hv, tv, along);
		// a cap of its width at either end, so the pieces of a trail meet
		view.xy += side * c.x * width * 2.0 + dir * (along - 0.5) * width;
		corner = vec2(c.x * 2.0, along);
	} else {
		view = hv + vec3(c * width * 2.0, 0.0);
		corner = c * 2.0;
	}
	// a sprite not alive now is put behind the camera, where nothing is drawn
	VERTEX = shown ? view : vec3(0.0, 0.0, 1.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
	tint = col * bright;
	form = f;
}

void fragment() {
	float a;
	vec3 col = tint;
	float hot = max(max(col.r, col.g), col.b);
	if (form == 1) {
		float x = corner.x;
		a = exp(-x * x * 5.0) * mix(1.0, 0.35, corner.y);
		col = mix(col, vec3(hot), exp(-x * x * 30.0) * 0.25);
	} else {
		float r = length(corner);
		a = exp(-r * r * 10.0) + 0.3 * exp(-r * r * 2.2);
		a *= 1.0 - smoothstep(0.8, 1.0, r);
		col = mix(col, vec3(hot), exp(-r * r * 40.0) * 0.4);
	}
	ALBEDO = col * glow;
	ALPHA = clamp(a, 0.0, 1.0);
}
