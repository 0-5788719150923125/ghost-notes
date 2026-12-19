shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, skip_vertex_transform;

// One of a great bird's feathers ([RaptorCoat]): a copy's transform and colors are its numbers, not where it stands - where it
// grows, the way it lies and faces, how long, how wide, how far down the body - and it is laid, bent and blown here. The air runs
// down the bird from its head: each feather ripples toward its tip as the ones before it just did, more where gusts pass.

#include "res://shaders/agent_spine.gdshaderinc"
#include "res://shaders/agent_wings.gdshaderinc"
#include "res://shaders/whole_hash.gdshaderinc"

uniform vec3 body_color : source_color = vec3(0.29, 0.2, 0.13);
uniform vec3 belly_color : source_color = vec3(0.4, 0.3, 0.2);
uniform vec3 flight_color : source_color = vec3(0.14, 0.1, 0.07);
uniform vec3 crown_color : source_color = vec3(0.69, 0.48, 0.23);
uniform vec3 horn_color : source_color = vec3(0.85, 0.65, 0.2);
uniform float glow = 0.0;

varying vec2 on;
varying flat float slot;
varying flat float shade;
varying flat float own;
varying flat float long_wide;
varying flat float winged;

void vertex() {
	vec3 root = MODEL_MATRIX[0].xyz;
	vec3 way = MODEL_MATRIX[1].xyz;
	vec3 up = MODEL_MATRIX[2].xyz;
	float len = MODEL_MATRIX[3].x;
	float wide = MODEL_MATRIX[3].y;
	float u = MODEL_MATRIX[3].z;
	float curl = INSTANCE_CUSTOM.x;
	float point = INSTANCE_CUSTOM.z;
	own = INSTANCE_CUSTOM.y;
	slot = COLOR.r * 8.0;
	shade = COLOR.g;
	winged = COLOR.b;
	float flow = COLOR.a;
	on = UV;
	long_wide = len / max(wide, 1e-4);
	float t = UV.y;
	vec3 side = normalize(cross(way, up));
	// a rounded vane, or one drawn to a point
	float broad = smoothstep(0.0, 0.22, t + 0.07) * sqrt(max(1.0 - pow(t, 7.0), 0.0)) * (1.0 - 0.22 * t);
	float narrow = smoothstep(0.0, 0.3, t + 0.1) * (1.0 - pow(t, 2.2));
	float w = wide * 0.5 * mix(broad, narrow, point);
	// the air: ripples running back along the bird and out along each feather, in gusts
	float down = u + abs(root.x) * 0.6 - root.z;
	float gust = 0.45 + 0.55 * smoothstep(-0.2, 0.9, sin(clock * 1.9 - down * 5.0) * 0.6 + sin(clock * 3.1 - down * 8.0 + 1.7) * 0.4);
	float run = clock * 8.5 - down * 24.0 - t * 2.8;
	float blown = flow * len * t * t * gust;
	vec3 p = root + way * len * t + side * UV.x * w - up * abs(UV.x) * w * 0.28;
	p += up * (curl * t * t + blown * (0.30 * sin(run + own * 1.6) + 0.16 * sin(run * 1.7 + own * 6.28) + 0.12));
	p += side * blown * 0.34 * sin(run * 0.63 + own * 6.28);
	vec3 n = normalize(up + side * UV.x * 0.45 - way * blown / max(len, 1e-4) * cos(run + own * 1.6) * 0.9);
	float beat = mix(0.05, 0.85, effort * effort);
	if (COLOR.b > 0.5) {
		vec3 q = wing_bent(p, wave.x, beat, 0.85, 0.11, -0.04);
		vec3 along = wing_bent(p + vec3(0.004, 0.0, 0.0), wave.x, beat, 0.85, 0.11, -0.04) - q;
		along = normalize(vec3(along.xy, 0.0) + vec3(1e-6, 0.0, 0.0));
		n = along * n.x + vec3(-along.y, along.x, 0.0) * n.y + vec3(0.0, 0.0, n.z);
		p = q;
	} else {
		// what lies along the body bends as it does
		float back = u - p.z;
		u = clamp(back, 0.0, 1.0);
		p.z = u - back;
	}
	vec3 at;
	vec3 rt;
	vec3 lift;
	vec3 fw;
	spine_at(u, at, rt, lift, fw);
	at += vec3(0.0, 1.0, 0.0) * size * 0.03 * beat * -sin(wave.x - 0.5);
	VERTEX = (VIEW_MATRIX * vec4(at + (rt * p.x + lift * p.y + fw * p.z) * size, 1.0)).xyz;
	NORMAL = normalize(mat3(VIEW_MATRIX) * (rt * n.x + lift * n.y + fw * n.z));
}

void fragment() {
	int s = int(slot + 0.5);
	vec3 n = normalize(NORMAL);
	if (dot(n, VIEW) < 0.0) {
		n = -n;
	}
	float a = abs(on.x);
	vec3 c = s == 0 ? body_color : s == 1 ? belly_color : s == 2 ? flight_color : crown_color;
	// its barbs run out and toward the tip, parted here and there where the wind has torn it
	float barb = on.y * long_wide * 0.5 - a * 0.55;
	float px = fwidth(barb);
	float fine = 1.0 - smoothstep(0.02, 0.07, px);
	float comb = sin(barb * 95.0);
	float part = lnoise(vec2(barb * 5.0 + own * 40.0, sign(on.x) * 3.0 + own * 9.0), 61u);
	float torn = smoothstep(0.72, 0.86, part) * smoothstep(0.35, 0.95, a);
	if (torn > 0.5 && px < 0.12) {
		discard;
	}
	// darker down its middle and pale at its edge and root, a long one barred across
	float edge = smoothstep(0.55, 1.0, max(a, smoothstep(0.55, 1.0, on.y)));
	float bars = smoothstep(0.35, 0.65, lnoise(vec2(on.y * 9.0 + own * 5.0, a * 1.5), 51u));
	if (s == 2) {
		c *= 0.75 + 0.55 * bars * (1.0 - on.y);
		c *= mix(1.0, 1.35, edge * 0.5);
	} else if (s == 5) {
		c = mix(c * 0.62, c * 1.3 + 0.02, smoothstep(0.15, 0.9, on.y) * 0.6 + edge * 0.4);
	} else {
		c = mix(c * 0.72, c * 1.45 + vec3(0.03, 0.02, 0.01), edge * 0.75);
		c *= 0.92 + 0.16 * bars;
	}
	float shaft = (1.0 - smoothstep(0.02, 0.07, a)) * (1.0 - on.y * 0.7);
	c = mix(c, c * 1.8 + 0.04, shaft * 0.6);
	c *= 1.0 + 0.13 * comb * fine;
	c *= mix(0.55, 1.0, smoothstep(0.0, 0.35, on.y));      // (its root in the shade of the one before it)
	NORMAL = normalize(n + (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz * 0.06 * comb * fine);
	ALBEDO = c * shade;
	ROUGHNESS = s == 2 ? 0.5 : 0.62;
	SPECULAR = 0.45;
	RIM = 0.35;
	RIM_TINT = 0.6;
	BACKLIGHT = c * (s == 2 ? 0.5 : 0.3);
	EMISSION = c * glow * 0.3;
}
