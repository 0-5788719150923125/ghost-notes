// One of many copies of a prop that go about ([Movers]): its faces in the colors they were joined with, as far_prop.gdshader draws
// them, each where the show's clock has it by now - along a line laid on the land, up off a chimney, round its own hub. What a
// copy does is in the numbers it is handed and the clock alone, so a render, a scrub and the live show see one moment.
#include "res://shaders/whole_hash.gdshaderinc"
#include "res://shaders/show_state.gdshaderinc"

// How it goes (Movers.HOWS): 0 travels, 1 rises, 2 turns, 3 roosts
uniform int how = 0;
// The lines travelled, a place every `pace` meters, one after another (world meters)
uniform sampler2D ways : filter_nearest, repeat_disable;
uniform float pace = 0.03;
// How each goes among the others, a line each ([Traffic]): how far, its pace, how far to its right, how fast that changes
uniform sampler2D others : filter_nearest, repeat_disable;
uniform float others_every = 0.5;
uniform float bob = 0.0;      // meters
uniform float flap = 0.0;     // beats a second
uniform float flap_deep = 0.6;
uniform float height = 0.06;  // meters it rises
uniform float seconds = 8.0;
uniform float grow = 2.5;
uniform vec2 drift = vec2(0.0);
uniform float rate = 0.1;     // turns a second
// Of one that roosts: how wide the ground is whose birds go up together, how far they wheel and keep apart (meters), how often and
// how long (seconds), how many peck at rest, and half its span as made (meters)
uniform float patch_wide = 0.6;
uniform float every = 45.0;
uniform float aloft = 15.0;
uniform float wheel = 0.2;
uniform float spread = 0.07;
uniform float pecks = 0.0;
uniform float half_span = 0.01;
uniform float far = 60.0;     // meters past which it is not drawn
uniform float copy_glow = 1.0;
// A figure's walk (LivingFigures.Gait): each of its `gait_bones` as three texels a moment, `gait_frames` of them to a cycle, which
// carries one of its size `gait_goes` meters
uniform sampler2D gait : filter_nearest, repeat_disable;
uniform int gait_frames = 0;
uniform float gait_goes = 1.0;
uniform float gait_tall = 1.8;
uniform float gait_from = 0.0;  // how far on in its cycle each is
#ifdef GHOST
uniform float how_ghostly = 1.0;
varying flat float its_own;
varying float up_it;
#include "res://shaders/ghostly.gdshaderinc"
#endif

varying flat vec3 tint;
varying flat vec4 own;
varying flat float shine;
varying vec3 wp;
varying flat float life;

// A point and its normal as the bones near it have them at moment `f` of the walk
void walked(inout vec3 v, inout vec3 n, float f, vec4 bones, vec4 much) {
	f = fract(f) * float(gait_frames);
	int a = int(f) % gait_frames;
	int b = (a + 1) % gait_frames;
	float k = fract(f);
	vec4 r0 = vec4(0.0);
	vec4 r1 = vec4(0.0);
	vec4 r2 = vec4(0.0);
	for (int i = 0; i < 4; i++) {
		int x = int(bones[i] + 0.5) * 3;
		r0 += much[i] * mix(texelFetch(gait, ivec2(x, a), 0), texelFetch(gait, ivec2(x, b), 0), k);
		r1 += much[i] * mix(texelFetch(gait, ivec2(x + 1, a), 0), texelFetch(gait, ivec2(x + 1, b), 0), k);
		r2 += much[i] * mix(texelFetch(gait, ivec2(x + 2, a), 0), texelFetch(gait, ivec2(x + 2, b), 0), k);
	}
	v = vec3(dot(r0, vec4(v, 1.0)), dot(r1, vec4(v, 1.0)), dot(r2, vec4(v, 1.0)));
	n = vec3(dot(r0.xyz, n), dot(r1.xyz, n), dot(r2.xyz, n));
}

vec3 way_at(float first, float count, float d, bool round) {
	float f = d / pace;
	f = round ? mod(f, count - 1.0) : clamp(f, 0.0, count - 1.001);
	float i = floor(f);
	int a = int(first + i);
	int w = textureSize(ways, 0).x;
	return mix(texelFetch(ways, ivec2(a % w, a / w), 0).xyz, texelFetch(ways, ivec2((a + 1) % w, (a + 1) / w), 0).xyz, f - i);
}

float between(float a, float va, float b, float vb, float u) {
	float u2 = u * u;
	float u3 = u2 * u;
	return a * (2.0 * u3 - 3.0 * u2 + 1.0) + va * others_every * (u3 - 2.0 * u2 + u) + b * (3.0 * u2 - 2.0 * u3) + vb * others_every * (u3 - u2);
}

// Where the one of line `who` is at `t`: how far it has gone, its pace, how far to its right it is, how fast that changes
vec4 among(int who, float t) {
	int last = textureSize(others, 0).x - 1;
	float f = clamp(t / others_every, 0.0, float(last));
	int i = min(int(f), last - 1);
	float u = f - float(i);
	vec4 a = texelFetch(others, ivec2(i, who), 0);
	vec4 b = texelFetch(others, ivec2(i + 1, who), 0);
	return vec4(between(a.x, a.y, b.x, b.y, u) + b.y * max(t - float(last) * others_every, 0.0), mix(a.y, b.y, u),
		between(a.z, a.w, b.z, b.w, u), mix(a.w, b.w, u));
}

float dice(float a, float b) {
	return lcell(int(floor(a)), int(floor(b)), 77u);
}

// Where one that sits at `home` is at `t`, its own number `mine`; `up` is how much it is in the air by then (0 it sits)
vec3 roosting(vec3 home, float mine, float t, out float up) {
	vec2 cell = floor(home.xz / patch_wide);
	float its = dice(cell.x, cell.y);
	float round_now = t / every + its;
	float turn = floor(round_now);
	float which = dice(cell.x + turn * 131.0, cell.y - turn * 57.0);
	// (the alarm runs through them from one side, each a moment behind the one before)
	vec2 middle = (cell + 0.5) * patch_wide;
	float behind = dot(home.xz - middle, vec2(cos(which * 6.283), sin(which * 6.283))) / patch_wide + 0.7 + mine * 0.5;
	float lasts = min(aloft, every * 0.8);
	float s = clamp((fract(round_now) * every - behind * 1.1) / lasts, 0.0, 1.0);
	// up first and then away, home and then down
	float high = smoothstep(0.0, 0.3, s) * (1.0 - smoothstep(0.66, 1.0, s));
	float away = smoothstep(0.04, 0.34, s) * (1.0 - smoothstep(0.62, 0.95, s));
	up = smoothstep(0.0, 0.03, s) * (1.0 - smoothstep(0.965, 1.0, s));
	float first = which * 6.28318;
	float hand = which > 0.5 ? 1.0 : -1.0;
	float gone = first + hand * 6.28318 * (lasts > 18.0 ? 2.0 : 1.0) * s;
	vec3 at = vec3(middle.x, 0.0, middle.y) + wheel * (vec3(cos(gone), 0.0, sin(gone)) - vec3(cos(first), 0.0, sin(first)));
	// its own place in the flock, which rolls through it
	float a = mine * 47.0 + s * 4.0;
	float b = fract(mine * 13.7) * 2.0 - 1.0;
	at += spread * pow(fract(mine * 29.3), 0.4) * vec3(cos(a) * sqrt(1.0 - b * b), b * 0.5, sin(a) * sqrt(1.0 - b * b));
	vec3 p = home;
	p.xz = mix(home.xz, at.xz, away);
	p.y += height * high * (0.85 + 0.15 * sin(s * 19.0)) + at.y * away;
	return p;
}

void vertex() {
	float packed = INSTANCE_CUSTOM.x;
	if (UV.x > 0.5) {
		packed = UV.x < 1.5 ? COLOR.r : (UV.x < 2.5 ? COLOR.g : (UV.x < 3.5 ? COLOR.b : COLOR.a));
	}
	own = CUSTOM0;
	vec3 srgb = vec3(floor(packed / 65536.0), mod(floor(packed / 256.0), 256.0), mod(packed, 256.0)) / 255.0;
	tint = pow(srgb, vec3(2.2));
	shine = INSTANCE_CUSTOM.y * copy_glow;
	float mine = INSTANCE_CUSTOM.z;
	float t = show_clock();
	life = 0.0;
	vec3 w;
	vec3 n;
	vec3 stood = VERTEX;
	vec3 faced = NORMAL;
#ifdef GHOST
	its_own = mine;
	up_it = VERTEX.y / gait_tall;
#endif
	if (how == 0) {
		// (the copy's transform holds its numbers, not where it stands: Movers.travelling)
		vec3 size = vec3(MODEL_MATRIX[0][0], MODEL_MATRIX[0][1], MODEL_MATRIX[0][2]);
		float side = MODEL_MATRIX[1][0];
		float speed = MODEL_MATRIX[1][1];
		bool round = MODEL_MATRIX[1][2] > 0.5;
		float lift = MODEL_MATRIX[2][0];
		float total = max(MODEL_MATRIX[2][1], 0.001);
		float count = MODEL_MATRIX[2][2];
		float first = MODEL_MATRIX[3][0];
		float d = mod(MODEL_MATRIX[3][1] + speed * t, total);
		float s = speed < 0.0 ? -1.0 : 1.0;
		float stepped = d * s;
		float leans = 0.0;
		int who = int(MODEL_MATRIX[3][2] + 0.5) - 1;
		if (who >= 0) {
			vec4 now = among(who, t);
			d = mod(MODEL_MATRIX[3][1] + s * now.x, total);
			stepped = now.x;
			side += now.z;
			leans = atan(now.w, max(now.y, 0.004));
		}
		float ends = min(0.06, total * 0.15);
		float there = round ? 1.0 : smoothstep(0.0, ends, d) * smoothstep(0.0, ends, total - d);
		if (gait_frames > 0) {
			walked(stood, faced, stepped / (gait_goes * size.y) + mine * 7.0 + gait_from, CUSTOM1, CUSTOM2);
		}
		vec3 v = stood * size * there;
		if (leans != 0.0) {
			mat2 turned = mat2(vec2(cos(leans), sin(leans)), vec2(-sin(leans), cos(leans)));
			v.xz = turned * v.xz;
			faced.xz = turned * faced.xz;
		}
		float beat = sin((t * flap + mine) * 6.28318) * step(0.001, flap) * step(0.0, sin(t * 0.35 + mine * 40.0) + 0.55);
		v.y += abs(v.x) * beat * flap_deep;
		// each part of it over its own place on the way, so what is long bends round a bend
		float at = d + v.z * s;
		vec3 p = way_at(first, count, at, round);
		vec3 ahead = way_at(first, count, at + 0.035, round) - way_at(first, count, at - 0.035, round);
		vec3 fwd = normalize(ahead + vec3(1e-6, 0.0, 0.0)) * s;
		vec3 x = normalize(cross(vec3(0.0, 1.0, 0.0), fwd));
		vec3 up = cross(fwd, x);
		w = p + x * (v.x - side) + up * v.y + vec3(0.0, lift + bob * sin(t * 1.7 + mine * 70.0), 0.0);
		n = x * faced.x / max(size.x, 1e-5) + up * faced.y / max(size.y, 1e-5) + fwd * faced.z / max(size.z, 1e-5);
	} else if (how == 1) {
		life = fract(t / seconds + mine);
		vec3 at = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		float big = mix(0.35, grow, sqrt(life)) * smoothstep(0.0, 0.08, life);
		float away = life * life;
		w = at + mat3(MODEL_MATRIX) * VERTEX * big + vec3(drift.x * away, height * life, drift.y * away)
			+ vec3(sin(t * 0.5 + mine * 31.0), 0.0, cos(t * 0.43 + mine * 17.0)) * height * 0.07 * life;
		n = mat3(MODEL_MATRIX) * NORMAL;
	} else if (how == 3) {
		vec3 home = MODEL_MATRIX[3].xyz;
		float up;
		float soon;
		vec3 p = roosting(home, mine, t, up);
		vec3 next = roosting(home, mine, t + 0.08, soon);
		float out_by = max(abs(stood.x) - half_span * 0.08, 0.0);
		float to_side = sign(stood.x);
		// folded along its back, the tips to its tail
		vec3 shut = vec3(to_side * (min(abs(stood.x), half_span * 0.08) + out_by * 0.05), stood.y - out_by * 0.03,
			stood.z * (1.0 - 0.45 * smoothstep(0.0, half_span * 0.3, out_by)) - out_by * 0.28);
		vec3 open = stood;
		open.y += out_by * sin((t * flap * (0.9 + 0.2 * mine) + mine) * 6.28318) * 0.75;
		vec3 v = mix(shut, open, up);
		vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
		// at rest it looks about, or pecks
		float beat = t * 0.45 + mine * 31.0;
		float looks = mix(dice(floor(beat), mine * 997.0), dice(floor(beat) + 1.0, mine * 997.0), smoothstep(0.82, 1.0, fract(beat)));
		float turned = (looks - 0.5) * 2.2;
		vec3 sat = mat3(MODEL_MATRIX) * vec3(sin(turned), 0.0, cos(turned));
		vec3 going = next - p;
		vec3 fwd = normalize(mix(normalize(vec3(sat.x, 0.0, sat.z) + vec3(1e-6)), normalize(going + vec3(1e-6, 0.0, 0.0)), up));
		fwd.y *= 0.6;
		float dips = step(fract(mine * 5.3), pecks) * smoothstep(0.25, 0.6, sin(t * 2.6 + mine * 60.0)) * (1.0 - up);
		// (it sits with its breast up, and tips over to peck)
		fwd = normalize(fwd + vec3(0.0, (0.55 - dips * 1.4) * (1.0 - up), 0.0));
		vec3 x = normalize(cross(vec3(0.0, 1.0, 0.0), fwd));
		vec3 over = cross(fwd, x);
		v *= size;
		w = p + x * v.x + over * v.y + fwd * v.z;
		n = x * faced.x + over * faced.y + fwd * faced.z;
	} else {
		float a = t * rate * 6.28318 * (mine < 0.5 ? 0.8 + mine * 0.4 : 1.0 + mine * 0.2) + mine * 6.28318;
		mat2 m = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
		vec3 v = vec3(m * VERTEX.xy, VERTEX.z);
		w = (MODEL_MATRIX * vec4(v, 1.0)).xyz;
		n = mat3(MODEL_MATRIX) * vec3(m * NORMAL.xy, NORMAL.z);
	}
	if (distance(w, CAMERA_POSITION_WORLD) > far) {
		w = vec3(0.0, -1000.0, 0.0);
	}
	wp = w;
	VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz;
	NORMAL = normalize(mat3(VIEW_MATRIX) * n);
}

void fragment() {
	vec3 c = pow(own.rgb, vec3(2.2)) * 0.84 * tint;
	ALBEDO = climed(clouded(c, wp), wp, 0.0);
	ROUGHNESS = 0.85;
	SPECULAR = 0.3;
	EMISSION = pow(own.rgb, vec3(2.2)) * tint * (own.a * 8.0 + shine) * 1.6;
#ifdef GHOST
	float facing = abs(dot(normalize(cross(dFdy(VERTEX), dFdx(VERTEX))), VIEW));
	ALBEDO = mix(ghost_light(pow(own.rgb, vec3(2.2)), tint, facing, 1.0) * (1.0 + shine), pow(own.rgb, vec3(2.2)) * 2.4, min(own.a * 1.2, 1.0));
	EMISSION = vec3(0.0);
	ALPHA = max(ghost_there(facing, up_it, its_own, show_clock(), how_ghostly), min(own.a, 1.0) * 0.8);
#endif
#ifdef SOFT
	// (what rises has no edge: thick where it is looked into, thinner as it goes)
	float into = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float torn = lnoise(wp.xy * 90.0 + wp.z * 60.0, 21u);
	ALPHA = pow(into, 1.6) * (0.35 + 0.65 * torn) * (1.0 - smoothstep(0.35, 1.0, life)) * smoothstep(0.0, 0.1, life) * 0.5;
#endif
}
