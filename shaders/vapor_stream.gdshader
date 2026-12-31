// A river of glowing vapor ([VaporStream]): bands wound round one line, each turned to the camera and torn along its length by noise that
// runs with it. VERTEX is a point of the line and NORMAL its way there; CUSTOM0 a strand's own: where it begins round the line, how far
// out it goes, how wide it is (both in the river's width), its number. UV.x is how far along (in widths), UV.y across; COLOR how far
// along of all of it, whether it is a broad faint one, and two numbers of its own.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float wide = 20.0;
uniform float winds = 30.0;
uniform float speed = 3.0;
uniform float clock = 0.0;
uniform float bright = 1.0;
uniform float lies_flat = 1.0;              // how high it is for how wide
uniform float glows = 1.0;             // how much of its length is alight at a time (1 all of it)
uniform float pulses = 0.0;            // how strongly light goes along it in slow pulses
uniform vec3 tint : source_color = vec3(0.5, 0.2, 1.0);
uniform vec3 heart : source_color = vec3(0.9, 0.7, 1.0);

varying float thin;

float h1(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1.0, 0.0)), f.x), mix(h1(i + vec2(0.0, 1.0)), h1(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	vec3 way = normalize(NORMAL);
	vec3 a = normalize(cross(way, abs(way.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
	vec3 b = cross(way, a) * lies_flat;
	float turn = CUSTOM0.x + COLOR.r * winds - clock * speed * 0.35;
	float along = UV.x - clock * speed;
	// (it wanders off its own round, and the whole of it sways)
	float out_by = CUSTOM0.y * (0.7 + 0.6 * noise(vec2(along * 0.16, CUSTOM0.w * 7.0)));
	vec3 w = VERTEX + (a * cos(turn) + b * sin(turn)) * out_by * wide;
	w += (a * (noise(vec2(along * 0.05, 3.0)) - 0.5) + b * (noise(vec2(along * 0.05, 9.0)) - 0.5)) * wide * 1.4;
	vec3 to = CAMERA_POSITION_WORLD - w;
	float far = length(to);
	vec3 side = cross(way, to / max(far, 1e-6));
	side = length(side) > 0.02 ? normalize(side) : a;
	float px = far * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	float r = CUSTOM0.z * wide * 0.5;
	float seen = max(r, px * 4.0);
	thin = r / seen;
	VERTEX = w + side * (UV.y * 2.0 - 1.0) * seen;
}

void fragment() {
	float x = UV.y * 2.0 - 1.0;
	float along = UV.x - clock * speed;
	float own = COLOR.a * 41.0 + COLOR.b * 17.0;
	// long wisps, finer ones in them
	float n = noise(vec2(along * 0.32 + own, x * 1.3 + own)) * 0.6 + noise(vec2(along * 1.1 + own * 2.0, x * 3.1 - own)) * 0.4;
	float torn = smoothstep(0.32, 0.78, n);
	float soft = pow(max(1.0 - x * x, 0.0), mix(1.6, 2.4, COLOR.g));
	float core = exp(-x * x * 9.0) * (1.0 - COLOR.g);
	float ends = smoothstep(0.0, 0.06, COLOR.r) * smoothstep(1.0, 0.94, COLOR.r);
	float o = soft * mix(0.12, 1.0, torn) * mix(0.42, 0.14, COLOR.g) + core * torn * 0.9;
	vec3 c = mix(tint, heart, clamp(core * torn * 0.8 + torn * torn * 0.12, 0.0, 1.0));
	if (glows < 0.999) {
		// (what is alight goes slower than the vapor does, and each stretch comes up and dies in its own time)
		float at = UV.x * 0.19 - clock * speed * 0.03;
		float lit = noise(vec2(at, clock * 0.11)) * 0.62 + noise(vec2(at * 2.7 + 5.0, clock * 0.23 + COLOR.b * 0.8)) * 0.38;
		lit = smoothstep(1.0 - glows * 0.75 - 0.12, 1.0 - glows * 0.75 + 0.14, lit + 0.12);
		c = mix(mix(c, vec3(dot(c, vec3(0.3, 0.5, 0.2))), 0.12) * 0.22, c * 1.25, lit);
	}
	if (pulses > 0.0) {
		// (one every five seconds or so, some stronger, six widths apart and never quite even)
		float beat = clock * 0.19 - UV.x * 0.16 + noise(vec2(UV.x * 0.21, clock * 0.05)) * 0.9;
		float wave = 0.5 + 0.5 * cos(6.2831853 * beat);
		c *= mix(1.0, 0.12 + 1.9 * wave * wave * wave * (0.6 + 0.7 * noise(vec2(floor(beat + 0.5) * 3.7, 1.5))), pulses);
	}
	ALBEDO = c * o * ends * bright * thin;
}
