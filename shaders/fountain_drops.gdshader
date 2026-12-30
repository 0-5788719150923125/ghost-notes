// The drops of a fountain ([Fountain]), each going by gravity alone from its nozzle and beginning again there. An instance's transform
// holds what it is told: its place the nozzle, its first column the way out (x, z) and whether it is one that leaps where others land
// (z of it), its second how fast it goes out, how fast up and how long it is in the air, its third where round its ring its nozzle is
// and how far that one beats. Custom: two numbers of its own (x, z) and when in the flight it sets off (y).
//
// It is drawn as long as it goes while a frame is open, so a fast stream is one rope and a slow one is drops.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform float clock = 0.0;
uniform float g = 9.81;
uniform float meter = 1.0;
uniform float bright = 1.0;
uniform vec3 lit : source_color = vec3(0.9, 0.98, 1.0);

varying float a;
varying vec2 q;
varying float own_lit;

void vertex() {
	vec3 from = MODEL_MATRIX[3].xyz;
	mat3 put = mat3(MODEL_MATRIX);
	vec3 way = vec3(put[0].x, 0.0, put[0].y);
	float leaps = put[0].z;
	vec3 said = put[1];
	float nozzle = put[2].x;
	float beats = put[2].y;
	float r0 = INSTANCE_CUSTOM.x;
	float r1 = INSTANCE_CUSTOM.z;
	float life = said.z;
	vec3 v = way * said.x + vec3(0.0, said.y, 0.0);
	// (a jet that beats is thrown less high, and lands nearer)
	float k = 1.0 - beats * (0.5 + 0.5 * sin(clock * 0.9 - nozzle * 12.566));
	v *= sqrt(max(k, 0.05));
	vec3 aside = vec3(way.z, 0.0, -way.x);
	float big = mix(0.010, 0.026, r1 * r1);
	float turn_of;
	if (leaps > 0.5) {
		float s = mix(0.35, 1.15, r1) * meter;
		float up = s * mix(1.4, 2.6, r0);
		life = 2.0 * up / g;
		float t0 = clock / (life * mix(1.6, 3.4, r0)) + INSTANCE_CUSTOM.y;
		float dir = fract(floor(t0) * 0.618034 + r0 * 37.7) * 6.2832;
		v = vec3(cos(dir), 0.0, sin(dir)) * s * 0.55 + vec3(0.0, up, 0.0);
		turn_of = fract(t0) * mix(1.6, 3.4, r0);
		big *= 0.55;
	} else {
		turn_of = fract(clock / life + INSTANCE_CUSTOM.y);
	}
	float t = turn_of * life;
	vec3 p = from + v * t - vec3(0.0, 0.5 * g * t * t, 0.0);
	vec3 now = v - vec3(0.0, g * t, 0.0);
	// (it comes apart as it goes: each a little off the others' way)
	float parted = turn_of * turn_of;
	p += (aside * (r0 - 0.5) + way * (r1 - 0.5) + vec3(0.0, fract(r0 * 9.7) - 0.5, 0.0)) * meter * (0.018 + 0.22 * parted) * (1.0 - leaps);
	vec3 to = CAMERA_POSITION_WORLD - p;
	float far = length(to);
	float px = far * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	float r = big * meter;
	float seen = max(r, px * 0.6);
	vec3 along = normalize(now + vec3(1e-7));
	vec3 across = normalize(cross(along, to / max(far, 1e-7)));
	float long_by = max(length(now) * 0.017, seen * 1.2);
	q = UV * 2.0 - 1.0;
	a = clamp(r / seen, 0.0, 1.0) * step(turn_of, 1.0) * smoothstep(0.0, 0.02, turn_of + leaps);
	own_lit = mix(0.55, 1.5, r0);
	p += across * q.x * seen + along * q.y * (long_by + seen) * 0.5;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}

void fragment() {
	float l = dot(q, q);
	float body = 1.0 - smoothstep(0.55, 1.0, l);
	// a bright rim under, a glint over: a drop shows the light behind it upside down
	float glint = exp(-dot(q - vec2(-0.25, -0.3), q - vec2(-0.25, -0.3)) * 9.0);
	float o = body * a;
	if (o < 0.01) {
		discard;
	}
	ALBEDO = lit * (0.55 + 1.5 * glint) * own_lit * bright;
	ALPHA = clamp(o * (0.42 + 0.55 * glint), 0.0, 1.0);
}
