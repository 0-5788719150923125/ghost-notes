// The water lying in a land ([Landform] `water`): one level sheet over all of it, seen wherever the land is lower - clear at its
// edge, its own color where it is deep, the sky on it the lower it is looked across, waves running over it by the show's clock
// ([ShowState]), a pale line where it meets the shore. The land's heights are handed as its grid is, closer toward the middle.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://shaders/whole_hash.gdshaderinc"
#include "res://shaders/show_state.gdshaderinc"
#include "res://shaders/swell.gdshaderinc"

uniform vec3 color : source_color = vec3(0.16, 0.32, 0.33);
uniform vec3 deep : source_color = vec3(0.04, 0.12, 0.17);
uniform float murk = 12.0;            // cm
uniform float waves = 0.35;
uniform bool torn = false;            // whether the land has craters in it, dry whatever level they reach
uniform sampler2D heights : filter_linear, repeat_disable;   // cm
uniform float reach = 60.0;           // meters from the middle to the grid's edge
uniform float wind = 3.4;
uniform float swell_level = 0.0;      // cm, where it lies still
// the sky it mirrors, at its horizon and overhead
uniform vec3 sky : source_color = vec3(0.6, 0.72, 0.85);
uniform vec3 sky_top : source_color = vec3(0.25, 0.42, 0.7);

// On a ribbon ([Ribbon]): as land.gdshader has it, the heights evenly across `strip` (m: its corner, its size), its lines along opening out
// from the middle as `open` says ([Landform])
uniform bool bent = false;
uniform vec4 strip = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec3 open = vec3(1.0, 1.0, 0.0);

varying vec3 wp;
varying vec3 at_w;
varying vec3 lies_x;
varying vec3 lies_y;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	at_w = wp;
	lies_x = vec3(1.0, 0.0, 0.0);
	lies_y = vec3(0.0, 1.0, 0.0);
	if (bent) {
		wp = CUSTOM0.xyz * 0.01;
		lies_x = mat3(MODEL_MATRIX) * TANGENT;
		lies_y = mat3(MODEL_MATRIX) * NORMAL;
	} else if (swells) {
		float by = swell_at(wp.xz * 100.0, show_clock()) * 0.01;
		wp.y += by;
		at_w = wp;
		VERTEX.y += by;
	}
}

float line_of(float at) {
	float u = sign(at) * log(1.0 + min(abs(at) / reach, 1.0) * (exp(wind) - 1.0)) / wind;
	return u * 0.5 + 0.5;
}

// How the water leans here (its rise over its run), and how much of its roughness is too fine for a pixel: trains of waves, each
// shorter than the last and running its own way about the wind's, bent by slow drifts so that no two crests lie alike. `broad` is
// how wide the water is, 0 a pond to 1 the sea: short ripples alone on the one, a swell under them on the other.
vec2 waves_at(vec2 p, float t, float px, float broad, out float unseen) {
	vec2 slope = vec2(0.0);
	unseen = 0.0;
	vec2 q = p + (vec2(lnoise(p / 31.0, 11u), lnoise(p / 31.0, 13u)) - 0.5) * 14.0
		+ (vec2(lnoise(p / 7.0, 17u), lnoise(p / 7.0, 19u)) - 0.5) * 3.4
		+ (vec2(lnoise(p / 1.9 + t * 0.05, 25u), lnoise(p / 1.9 - t * 0.04, 27u)) - 0.5) * 1.1;
	float long = 17.0;
	for (int k = 0; k < 13; k++) {
		// (the golden angle, folded to either side of the wind)
		float a = 0.6 + (fract(float(k) * 0.618) - 0.5) * mix(2.3, 4.6, smoothstep(3.0, 0.6, long));
		vec2 way = vec2(cos(a), sin(a));
		float w = 6.2832 / long;
		// steepness: the swell's is the sea's alone
		float steep = mix(smoothstep(4.0, 1.2, long), 1.0, broad) * 0.085;
		// gusts: each train comes and goes over the water
		float gust = lnoise(p / (long * 3.4) + vec2(float(k) * 3.7, t * 0.03), 23u);
		steep *= 0.1 + 1.9 * gust * gust;
		float shown = 1.0 - smoothstep(0.18, 0.5, px / long);
		float at = dot(q, way) * w - t * sqrt(9.0 * w) * 0.42 + float(k) * 1.7;
		// (crests sharper than the troughs between)
		float c = cos(at) + 0.28 * cos(at * 2.0);
		slope += way * c * steep * shown;
		unseen += steep * steep * 0.5 * (1.0 - shown);
		long *= 0.73;
	}
	return slope;
}

void fragment() {
	vec2 p = wp.xz * 100.0;
	float px = max(length(dFdx(p)), length(dFdy(p)));
	vec2 n = vec2(textureSize(heights, 0));
	float along = wp.z * 100.0;
	vec2 on = bent ? vec2((wp.x - strip.x) / strip.z, (open.z + sign(along) * log(1.0 + abs(along) / open.x) / open.y) / (n.y - 1.0)) : vec2(line_of(wp.x), line_of(wp.z));
	vec2 uv = (on * (n - 1.0) + 0.5) / n;
	float down = wp.y * 100.0 - texture(heights, uv).r;
	if (swells) {
		// (the land as its cliffs are drawn, finer than its grid)
		vec2 on_it = swell_uv(p);
		if (on_it.x > 0.0 && on_it.y > 0.0 && on_it.x < 1.0 && on_it.y < 1.0) {
			down = wp.y * 100.0 - swell_level + texture(swell_marks, on_it).b;
		}
	}
	if (torn && down < -4.0) {
		discard;       // (the land is over it, but where it is torn open)
	}
	down = max(down, 0.0);
	float t = show_clock();
	float open_by = smoothstep(6.0, 26.0, down);
	float unseen;
	vec2 g = waves_at(p, t, px, open_by, unseen) * (0.5 + waves * 2.2);
	unseen *= (0.5 + waves * 2.2) * (0.5 + waves * 2.2);
	// the swell under them, and where it is white: spilling over shoals, broken on rock and churning at its foot till the next
	float broken = 0.0;
	if (swells) {
		vec2 z = swell_turn(p, t);
		float h = swell_high(z);
		float e = max(1.5, px);
		g += clamp(vec2(swell_at(p + vec2(e, 0.0), t) - h, swell_at(p + vec2(0.0, e), t) - h) / e * 1.5, -0.7, 0.7);
		vec2 marks = texture(swell_marks, swell_uv(p)).rg;
		float since = fract(-atan(z.y, z.x) / 6.2832);
		float big = smoothstep(0.15, 1.3, length(z));
		broken = marks.r * (0.22 + 0.9 * exp(-since * 4.5)) * (0.35 + 0.65 * big) + marks.g * (0.3 + 1.0 * exp(-since * 2.6)) * (0.3 + 0.7 * big);
	}
	vec3 nrm = normalize(vec3(-g.x, 1.0, -g.y));
	vec3 y = normalize(lies_y);
	vec3 x = normalize(lies_x);
	NORMAL = normalize(mat3(VIEW_MATRIX) * (x * nrm.x + y * nrm.y + cross(x, y) * nrm.z));
	// what comes back out of it: the bed through the shallows, then its own color, then the dark of its depth - and paler through a
	// crest, where it is thin
	float in_it = 1.0 - exp(-down / murk * 2.2);
	vec3 c = mix(color * 1.25, deep, in_it);
	c *= 1.0 + clamp(dot(g, normalize(vec2(0.8, 0.5))), -0.3, 0.3) * 1.1;
	// foam where it runs up the shore, broken, a line at a time coming in
	float lap = down * 1.1 - 0.5 * sin(t * 0.5 + lnoise(p / 14.0, 29u) * 12.0) * mix(0.25, 1.0, open_by);
	float lace = lnoise(p / 1.1, 31u) * 0.6 + lnoise(p / 0.37, 37u) * 0.4;
	float shore = (1.0 - smoothstep(0.1, 0.9, lap)) * smoothstep(0.35, 0.62, lace) * 0.5
		+ (1.0 - smoothstep(0.0, 0.16, abs(lap - 1.7))) * smoothstep(0.5, 0.7, lace) * 0.3;
	float foam = shore * mix(1.0, 0.45, smoothstep(0.3, 1.2, px));
	if (broken > 0.01) {
		// (drawn out by the water under it, in strings and rags)
		vec2 q = p + (vec2(lnoise(p / 9.0 + t * 0.04, 33u), lnoise(p / 9.0 - t * 0.05, 35u)) - 0.5) * 9.0;
		float rags = lnoise(q / 4.6, 39u) * 0.42 + lnoise(q / 1.7 + t * 0.07, 43u) * 0.33 + lnoise(q / 0.6, 45u) * 0.25;
		foam = max(foam, smoothstep(0.78, 0.46, rags + 0.4 * (1.0 - min(broken, 1.0))) * min(broken * 1.5, 0.95));
	}
	c = mix(c, vec3(0.78, 0.8, 0.79), foam);
	// the sky on it: hardly any of it looked down into, all of it looked across. Rough water never mirrors the very horizon
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float look = (0.02 + 0.98 * pow(1.0 - facing, 5.0)) / (1.0 + 6.0 * unseen + 1.2 * waves);
	vec3 away = reflect(-VIEW, NORMAL);
	float up_by = clamp(dot(away, mat3(VIEW_MATRIX) * y), 0.0, 1.0);
	vec3 over = mix(sky, sky_top, pow(up_by, 0.55));
	look *= 1.0 - foam;
	// (where snow lies it is frozen from its edges in: dark ice, the snow blown over it in rough patches)
	vec2 here = clime_now(at_w);
	float ice = here.y > 0.0 ? smoothstep(0.0, 0.3, here.y * 1.15 - 0.25 * in_it - 0.55 * lnoise(p / 26.0, 141u)) : 0.0;
	if (ice > 0.0) {
		float rough = snow_rough(p, px);
		// (longer the way the wind blew it)
		float lies = lnoise(p / vec2(34.0, 15.0), 147u) * 0.5 + lnoise(p / vec2(11.0, 5.0), 149u) * 0.3 + 0.1 + rough * 0.3;
		float blown = smoothstep(0.4, 0.56, lies + (here.y - 0.6) * 0.35);
		vec3 bare = vec3(0.3, 0.42, 0.54) * (1.0 + 0.25 * rough);
		c = mix(c, mix(bare, vec3(0.74, 0.8, 0.9) * (0.95 + 0.22 * rough), blown * 0.92), ice * 0.94);
		NORMAL = normalize(mix(NORMAL, mat3(VIEW_MATRIX) * y, ice * 0.95));
	}
	look *= 1.0 - ice * 0.8;
	ALBEDO = clouded(c * (1.0 - look), wp) * night_of(here.x);
	EMISSION = over * look * 0.8 * (1.0 - 0.4 * cloud_over(wp)) * night_of(here.x);
	// (what waves are too fine to draw spread the sun's glint)
	ROUGHNESS = mix(clamp(sqrt(0.004 + unseen * 1.6) + foam * 0.6, 0.06, 0.8), 0.4, ice);
	// (a swell's faces each carry the sun: less of it from each, or a low sun burns out the whole bay)
	SPECULAR = swells ? 0.16 : 0.5;
}
