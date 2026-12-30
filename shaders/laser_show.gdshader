// Figures drawn on the ground in laser light ([LaserShow]). Each beam (its number UV2.x, where it leaves from CUSTOM0) has a stroke of
// the figure: UV.x along it. UV2.y 0 is its line on the ground, UV.y across it; 1 is the sheet of light between it and where it
// leaves from, UV.y from there to the ground.
//
// A stroke's points are worked out here from the figure it leaves and the one it comes to (`leaves`, `comes`: the figure's number, its
// count, how far it is turned, how large) and how far between them it is; then the whole figure is where its dance has it (`goes`:
// how far off its place, `turns`: how far round, `swells`: how large, each way).
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float wide = 10.0;
uniform float line = 0.12;
uniform float over = 0.1;
uniform float beams = 12.0;
uniform float bright = 1.0;
uniform float sheets = 0.35;
uniform float clock = 0.0;
uniform vec4 leaves[14];
uniform vec4 comes[14];
uniform float gone_over[14];
uniform vec2 goes[14];
uniform float turns[14];
uniform vec2 swells[14];

varying vec3 lit;
varying vec3 at;
varying float halo;

const float TURN = 6.2831853;

vec2 ray(float a) {
	return vec2(cos(a), sin(a));
}

// Point `s` (0 to 1) along beam `b`'s stroke of figure `f`, in a circle of radius 1
vec2 stroke(vec4 f, float b, float s) {
	int kind = int(f.x + 0.5);
	float n = f.y;
	float i = floor(b * beams);
	float u = (i + s) / beams;          // along the whole figure, where it is one line
	vec2 p;
	if (kind == 0) {
		// rings, one in another
		float ring = mod(i, n);
		float each = ceil(beams / n);
		p = ray((floor(i / n) + s) / each * TURN + ring) * (ring + 1.0) / n;
	} else if (kind == 1) {
		// a rose
		float a = u * TURN;
		p = ray(a) * mix(0.32, 1.0, 0.5 + 0.5 * cos(a * n));
	} else if (kind == 2) {
		// a star: each beam a straight side, from one of its points to one across it
		float m = floor(n * 0.5 - 0.01);
		float k = mod(i, n);
		p = mix(ray(k / n * TURN), ray((k + m) / n * TURN), s);
	} else if (kind == 3) {
		// rays out of the middle
		p = ray(b * TURN) * mix(0.18, 1.0, s);
	} else if (kind == 4) {
		// a grid
		float half_n = floor(beams * 0.5);
		float k = (mod(i, half_n) + 0.5) / half_n * 2.0 - 1.0;
		vec2 q = vec2(k, s * 2.0 - 1.0) * 0.86;
		p = i < half_n ? q : q.yx;
	} else if (kind == 5) {
		// arms winding out
		float arm = mod(i, n);
		float each = ceil(beams / n);
		float r = (floor(i / n) + s) / each;
		p = ray(arm / n * TURN + r * 4.2) * mix(0.06, 1.0, r);
	} else if (kind == 6) {
		// waves side by side
		float k = (i + 0.5) / beams * 2.0 - 1.0;
		p = vec2(s * 2.0 - 1.0, k + 0.12 * sin((s * n + k * 0.5) * TURN)) * 0.88;
	} else if (kind == 7) {
		// circles through each other's middles
		float k = mod(i, 6.0);
		float ring = floor(i / 6.0);
		p = ray(k / 6.0 * TURN) * mix(0.5, 0.25, mod(ring, 2.0)) + ray(s * TURN) * mix(0.5, 0.25, mod(ring, 2.0));
	} else if (kind == 8) {
		// six-sided cells round one
		float k = mod(i, 7.0);
		vec2 c = k < 0.5 ? vec2(0.0) : ray((k - 0.5) / 6.0 * TURN) * 0.62;
		float side = s * 6.0;
		vec2 v0 = ray(floor(side) / 6.0 * TURN);
		vec2 v1 = ray((floor(side) + 1.0) / 6.0 * TURN);
		p = c + mix(v0, v1, fract(side)) * 0.33;
	} else if (kind == 9) {
		// a knot
		float a = u * TURN;
		p = vec2(sin(a * n + 0.4), sin(a * (n + 1.0))) * 0.92;
	} else if (kind == 10) {
		// a fish
		float a = u * TURN;
		p = vec2(cos(a) - sin(a) * sin(a) * 0.7071, cos(a) * sin(a)) * 0.82;
	} else {
		// a web: rings of straight sides, and what holds them
		float half_n = floor(beams * 0.5);
		if (i < half_n) {
			p = ray((i + 0.5) / half_n * TURN) * s;
		} else {
			float r = mod(i, 3.0);
			float side = s * n;
			p = mix(ray(floor(side) / n * TURN), ray((floor(side) + 1.0) / n * TURN), fract(side)) * (r + 1.0) / 3.0;
		}
	}
	return mat2(ray(f.z), vec2(-sin(f.z), cos(f.z))) * p * f.w;
}

vec2 drawn(int f, float b, float s, float own) {
	float k = gone_over[f];
	// (its beams set off one after another, and swing round as they go)
	float mine = smoothstep(0.0, 1.0, clamp(k * 1.5 - own * 0.5, 0.0, 1.0));
	vec2 p = mix(stroke(leaves[f], b, s), stroke(comes[f], b, s), mine);
	float a = sin(mine * 3.14159) * 0.55;
	a += turns[f];
	return mat2(ray(a), vec2(-sin(a), cos(a))) * p * swells[f];
}

void vertex() {
	int f = int(CUSTOM1.x + 0.5);
	float s = UV.x;
	float own = UV2.x;
	vec2 p = drawn(f, own, s, own);
	float large = wide * CUSTOM1.w;
	vec3 w = VERTEX + vec3(p.x * large + goes[f].x, over, p.y * large + goes[f].y);
	lit = COLOR.rgb * COLOR.rgb;
	halo = 1.0;
	if (UV2.y < 0.5) {
		vec2 along = drawn(f, own, min(s + 0.01, 1.0), own) - drawn(f, own, max(s - 0.01, 0.0), own);
		vec2 across = length(along) > 1e-6 ? normalize(vec2(-along.y, along.x)) : vec2(1.0, 0.0);
		float far = distance(w, CAMERA_POSITION_WORLD);
		float px = far * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
		// (eight times as wide as the line, for the glow round it)
		float r = max(line * 0.5, px * 1.3);
		halo = line * 0.5 / r;
		w.xz += across * (UV.y * 2.0 - 1.0) * r * 8.0;
	} else {
		w = mix(CUSTOM0.xyz, w, UV.y);
	}
	// (many far figures lie one over another: each is fainter the farther it is)
	halo *= clamp(1.7 - distance(w, CAMERA_POSITION_WORLD) / (wide * 9.0), 0.06, 1.0);
	at = w;
	VERTEX = w;
}

float grain(vec3 p) {
	return 0.5 + 0.5 * sin(p.x * 3.1 + sin(p.y * 2.3 + clock * 0.6) * 1.7) * sin(p.z * 2.7 + sin(p.x * 1.9 - clock * 0.4) * 1.3);
}

void fragment() {
	float o;
	// (a sample at an edge lies a little past it, far past it on a sheet seen edge on: held to what is drawn)
	vec2 q = clamp(UV, 0.0, 1.0);
	float dim = clamp(halo, 0.0, 1.0);
	vec3 own = clamp(lit, 0.0, 1.0);
	if (UV2.y < 0.5) {
		float x = (q.y * 2.0 - 1.0) * 8.0;
		o = (exp(-x * x * 1.6) * 3.2 + exp(-abs(x) * 0.9) * 0.22) * dim;
		// what draws it runs along it
		o *= 0.86 + 0.14 * sin(q.x * 34.0 - clock * 26.0);
		vec3 hot = mix(own, vec3(1.0), exp(-x * x * 5.0) * 0.45);
		ALBEDO = hot * o * bright;
	} else {
		float edge = min(q.x, 1.0 - q.x);
		o = exp(-edge * 46.0) * 0.5 + 0.10;
		o *= mix(0.5, 1.0, grain(at / max(line * 14.0, 1e-5)));
		o *= mix(1.0, 0.55, q.y) * smoothstep(0.0, 0.03, q.y);
		ALBEDO = own * o * sheets * bright * 0.35 * dim;
	}
}
