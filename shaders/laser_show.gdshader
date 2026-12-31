// Figures drawn on the ground in laser light ([LaserShow]). Each beam (UV2.x of its layer, CUSTOM0: where it leaves from, and the
// layer) has a stroke, UV.x the point of it. UV2.y 0 is its line on the ground, UV.y across it; 1 is the sheet of light between it and
// where it leaves from, UV.y from there to the ground.
//
// A stroke's points are read from `figures` (a row a stroke, in a circle of radius 1): those of the one it leaves and of the one it
// goes to, as its layer's step has them (`steps`: the two rows, when, how long that takes). Then its layer maps the disc onto itself,
// swirls and ripples it, turns it and lays it on the ground (`layers`, five of each: LaserShow.Score's `pose`), each stroke a little
// later than the one before it.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D figures : filter_nearest, repeat_disable;
uniform sampler2D steps : filter_nearest, repeat_disable;
uniform sampler2D ground : filter_nearest, repeat_disable;
uniform vec4 layers[60];
uniform vec2 nows[12];              // the step each layer is in, and the time in it
uniform float wide = 10.0;
uniform float reach = 100.0;        // how long the line they lie along is (m)
uniform float line = 0.09;
uniform float beams = 36.0;
uniform float bright = 1.0;
uniform float sheets = 0.2;
uniform float clock = 0.0;

varying vec3 lit;
varying vec3 at;
varying float halo;
varying float runs;
varying float thick;

const float TURN = 6.2831853;

vec2 turned(vec2 p, float a) {
	return vec2(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a));
}

vec2 times(vec2 a, vec2 b) {
	return vec2(a.x * b.x - a.y * b.y, a.x * b.y + a.y * b.x);
}

vec3 on_ground(vec2 q) {
	ivec2 size = textureSize(ground, 0);
	vec2 k = clamp(vec2(q.x * 0.5 + 0.5, q.y), vec2(0.0), vec2(1.0)) * vec2(size - 1);
	ivec2 c = min(ivec2(k), size - 2);
	vec2 f = k - vec2(c);
	return mix(mix(texelFetch(ground, c, 0).xyz, texelFetch(ground, c + ivec2(1, 0), 0).xyz, f.x),
		mix(texelFetch(ground, c + ivec2(0, 1), 0).xyz, texelFetch(ground, c + ivec2(1, 1), 0).xyz, f.x), f.y);
}

// Where point `i` of stroke `b` of layer `l` is, its step `told`
vec3 drawn(int l, float b, int i, vec4 told) {
	float gone = clamp((nows[l].y - told.z) / max(told.w, 0.01), 0.0, 1.0);
	gone = gone * gone * gone * (gone * (gone * 6.0 - 15.0) + 10.0);
	vec2 p0 = texelFetch(figures, ivec2(i, int(told.x + 0.5)), 0).xy;
	vec2 p1 = texelFetch(figures, ivec2(i, int(told.y + 0.5)), 0).xy;
	// (it swings over, and out a little, rather than going straight)
	vec2 p = turned(mix(p0, p1, gone), sin(gone * 3.14159) * 0.6) * (1.0 + 0.25 * sin(gone * 3.14159));
	vec4 lies = layers[l * 5];
	vec4 turns = layers[l * 5 + 1];
	vec4 maps = layers[l * 5 + 2];
	vec4 waves = layers[l * 5 + 3];
	vec4 roams = layers[l * 5 + 4];
	float t = clock - roams.w * b / beams;
	// the disc mapped onto itself: a point of it carried to its middle, straight lines to circles
	vec2 a = maps.x * vec2(sin(maps.y * t + maps.w), cos(maps.z * t + maps.w * 1.7));
	p = min(1.0, 1.0 / max(length(p), 1e-4)) * p;
	vec2 under = vec2(1.0, 0.0) + times(vec2(a.x, -a.y), p);
	p = times(p + a, vec2(under.x, -under.y)) / max(dot(under, under), 0.02);
	p = turned(p, waves.w * sin(t * 0.21 + maps.w) * (1.0 - min(length(p), 1.0)));
	p += waves.x * vec2(sin(waves.y * p.y + waves.z * t), sin(waves.y * p.x - waves.z * 0.8 * t));
	p = turned(p, turns.y + turns.x * t) * (1.0 + turns.w * sin(turns.z * t + turns.y));
	float x = lies.y + p.x * lies.z;
	// (held inside the street, pressed together at its sides)
	x /= pow(1.0 + pow(abs(x), 6.0), 1.0 / 6.0);
	float z = lies.x * reach + (p.y * lies.z * lies.w + roams.x * sin(roams.y * clock + roams.z)) * wide;
	return on_ground(vec2(x, z / reach));
}

void vertex() {
	int l = int(CUSTOM0.w + 0.5);
	int i = int(UV.x + 0.5);
	int points = textureSize(figures, 0).x;
	float b = floor(UV2.x + 0.5);
	vec4 told = texelFetch(steps, ivec2(l * int(beams + 0.5) + int(b), int(nows[l].x + 0.5)), 0);
	vec3 w = drawn(l, b, i, told);
	// (a beam is as bright whatever it draws, so a long stroke is fainter than a short one)
	float far_over = 0.0;
	vec3 was = drawn(l, b, 0, told);
	for (int k = 1; k <= 4; k++) {
		vec3 is = drawn(l, b, k * (points - 1) / 4, told);
		far_over += distance(is, was);
		was = is;
	}
	thick = clamp(0.9 * wide / max(far_over + 0.35 * wide, 0.001), 0.3, 1.5);
	lit = COLOR.rgb * COLOR.rgb;
	halo = 1.0;
	runs = (b + UV.x / float(points - 1)) / beams;
	float far = distance(w, CAMERA_POSITION_WORLD);
	if (UV2.y < 0.5) {
		vec2 along = (drawn(l, b, min(i + 1, points - 1), told) - drawn(l, b, max(i - 1, 0), told)).xz / wide;
		vec2 across = length(along) > 1e-6 ? normalize(vec2(-along.y, along.x)) : vec2(1.0, 0.0);
		float px = far * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
		// (six times as wide as the line, for the glow round it)
		float r = max(line * 0.5, px * 1.1);
		halo = line * 0.5 / r;
		w.xz += across * (UV.y * 2.0 - 1.0) * r * 6.0;
		w.y += line * 0.8;
	} else {
		w = mix(CUSTOM0.xyz, w, UV.y);
	}
	// (many far figures lie one over another: each is fainter the farther it is)
	halo *= clamp(1.6 - far / (wide * 9.0), 0.08, 1.0);
	at = w;
	VERTEX = w;
}

float grain(vec3 p) {
	return 0.5 + 0.5 * sin(p.x * 3.1 + sin(p.y * 2.3 + clock * 0.6) * 1.7) * sin(p.z * 2.7 + sin(p.x * 1.9 - clock * 0.4) * 1.3);
}

void fragment() {
	// (a sample at an edge lies a little past it, far past it on a sheet seen edge on: held to what is drawn)
	float across = clamp(UV.y, 0.0, 1.0);
	float dim = clamp(halo, 0.0, 1.0) * thick;
	vec3 own = clamp(lit, 0.0, 1.0);
	// light runs through the figure as it is drawn
	float pulse = 0.62 + 0.38 * sin(runs * TURN * 2.0 - clock * 1.1);
	float o;
	if (UV2.y < 0.5) {
		float x = (across * 2.0 - 1.0) * 6.0;
		o = (exp(-x * x * 1.6) * 3.0 + exp(-abs(x) * 1.1) * 0.2) * dim * pulse;
		vec3 hot = mix(own, vec3(1.0), exp(-x * x * 5.0) * 0.16);
		ALBEDO = hot * o * bright;
	} else {
		float s = fract(clamp(runs, 0.0, 0.99999) * beams);
		float edge = min(s, 1.0 - s);
		o = exp(-edge * 46.0) * 0.5 + 0.10;
		o *= mix(0.5, 1.0, grain(at / max(line * 18.0, 1e-5)));
		// (brightest where it leaves, so what sends it is seen)
		o *= mix(1.0, 0.55, across) + 3.0 * exp(-across * 22.0);
		ALBEDO = own * o * sheets * bright * 0.35 * dim * pulse;
	}
}
